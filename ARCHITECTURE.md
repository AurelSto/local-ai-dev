# Architecture Overview

The development layer extends the existing [local-ai](https://github.com/AurelSto/local-ai) infrastructure with native VS Code, Continue and Python tooling. It prioritizes local inference, shared infrastructure, workload-specific models, resource-aware execution and reproducible configuration without deploying another inference backend.

## 1. System topology

```mermaid
flowchart TB
    subgraph Host[Ubuntu Linux host]
        IDE[VS Code] --> C[Continue]
        IDE --> P[Python virtual environment / Pylance / debugpy / Git]
        C --> T[Tutor and coding profiles]
        C --> A[Autocomplete profile]
        T -->|Local HTTP API| O[Native Ollama systemd service]
        A -->|Local HTTP API| O
        O --> M7[local-coder:7b]
        O --> M15[local-coder:1.5b]
        O --> G[qwen2.5:7b]
        subgraph Docker[Existing Docker infrastructure]
            L[AnythingLLM] <--> R[Retrieval and embeddings]
            S[Other homelab services]
        end
        L -->|Docker host gateway| O
    end
```

VS Code and its extension host access local files and processes. Ollama provides the shared HTTP API on TCP 11434. AnythingLLM retains its existing container, persistent storage and general-purpose model. Other homelab services remain independently deployed.

## 2. Models and request workflows

| Parameter | Tutor | Coding | Autocomplete |
|---|---|---|---|
| Alias | `local-coder:7b` | `local-coder:7b` | `local-coder:1.5b` |
| Context | 4096 | 4096 | 2048 |
| Output limit | 768 | 1024 | 128 |
| Temperature | 0.3 | 0.2 | 0.1 |
| Inference threads | 4 | 4 | 2 |
| Continue keep-alive (s) | 300 | 300 | 300 |
| Roles | Chat | Chat, edit, apply | Autocomplete |

Tutor and coding profiles share one model but use different instructions and generation settings. The smaller model handles latency-sensitive fill-in-the-middle completion. Persistent model parameters are defined in `config/ollama/Modelfile.coder-7b` and `config/ollama/Modelfile.coder-1.5b`, extending the corresponding Qwen2.5-Coder base models. Aliases reuse weight blobs rather than duplicating the underlying weights.

Chat requests include profile instructions and selected source context; generated tokens stream back into the IDE. Suggested edits are reviewed before application. Autocomplete prepares surrounding code after a 750 ms debounce, with a 1024-token prompt budget. Suggestions appear as ghost text and can be accepted with Tab. Continued typing can update or cancel requests.

Different models can handle overlapping requests. The following diagram describes the logical workflow, not guaranteed scheduling or latency.

```mermaid
sequenceDiagram
    participant C as Continue
    participant O as Ollama
    participant B as 7B / 4 threads
    participant A as 1.5B / 2 threads
    C->>O: Chat request
    O->>B: Generate
    par Coding
        B-->>O: Response tokens
        O-->>C: Stream response
    and Autocomplete
        C->>O: Completion request
        O->>A: Complete code
        A-->>O: Suggestion
        O-->>C: Ghost text content
    end
```

## 3. CPU and memory architecture

The reference host uses an Intel Core i5-9500 with six physical cores and six logical CPUs, CPU inference as the reference baseline and 4 GiB swap. Installed RAM increased from 16 GB (14.53 GiB usable) to 32 GB (approximately 30.25 GiB usable) in December 2026.

The NVIDIA T1000 8 GB was recognized as a CUDA device on 2026-12-28 and is temporarily removed. See [GPU screening](BENCHMARKS.md#december-28-gpu-screening).

The original 6+6 inference thread allocation oversubscribed the CPU. Reducing this to 4+2 improved historical concurrent autocomplete API latency from 46.68 to 2.12 seconds and coding throughput from 3.35 to 6.19 tokens/s. This is model-specific thread tuning, not CPU affinity, isolation, exclusive core allocation or a container quota. Additional runtime threads and background processes remain scheduled by Linux.

| Resource observation | Value |
|---|---:|
| Loaded 7B model | 5.1 GB |
| Loaded 1.5B model | 1.1 GB |
| Historical idle available RAM | 9.2 GiB |
| Historical dual-model available RAM | 3.7 GiB |
| Historical post-IDE workload available RAM | 2.9 GiB |
| Post-upgrade concurrent API available RAM | 20 GiB |
| Post-upgrade concurrent API swap allocation | 0 GiB |

Reported model sizes exclude other system memory requirements. The RAM upgrade improved observed headroom, but differing workloads prevent attributing throughput changes to RAM alone. Quantized models, bounded contexts, shared weights and automatic unloading limit resource demand. Swap remains enabled with swappiness 60; allocated swap alone does not demonstrate active contention. Larger contexts fit in memory but long-input correctness and latency remain limiting factors. Retain the 4096/2048 defaults. See [benchmarks](BENCHMARKS.md) for measurements and acceptance criteria.

## 4. Shared service and model lifecycle

The service configuration is owned by [local-ai](https://github.com/AurelSto/local-ai), not automatically overwritten by this repository.

| Setting | Current reference value |
|---|---|
| `OLLAMA_HOST` | `0.0.0.0` |
| `OLLAMA_CONTEXT_LENGTH` | `4096` |
| `OLLAMA_MAX_LOADED_MODELS` | `2` |
| `OLLAMA_NUM_PARALLEL` | `1` |
| `OLLAMA_KEEP_ALIVE` | `30m` |
| `OLLAMA_NO_CLOUD` | `true` |

The default service keep-alive changed from five to thirty minutes on December 3. A local API smoke request confirmed successful inference and scheduled expiry; actual unloading was not observed. Continue's documented 300-second request-level setting can override the service default. Requests load models as needed, extend residency and may trigger eviction when another model requires resources. Two loaded models is an upper limit, not a residency guarantee.

AnythingLLM uses `qwen2.5:7b`, a 4096-token configured limit and historically six observed inference threads. Simultaneous AnythingLLM and IDE inference is unvalidated and may cause CPU contention or eviction. Historical standalone functionality was accepted; December inspection confirmed configuration and health, not renewed application-level inference.

## 5. Development workspace and ownership

Python projects use independent virtual environments. VS Code selects the workspace `.venv` interpreter for execution and debugging, with Pylance for analysis and debugpy for breakpoints. The separate learning repository contains `lessons/`, `exercises/`, `projects/` and `notes/`; virtual environments and generated files are excluded from Git.

| Repository | Responsibility |
|---|---|
| [homelab](https://github.com/AurelSto/homelab) | Hardware, OS, networking, Docker, backups, shared security and Git credential guidance |
| [local-ai](https://github.com/AurelSto/local-ai) | Ollama service, general models, AnythingLLM and retrieval infrastructure |
| local-ai-dev | IDE integration, coding aliases, Python setup, development security and benchmarks |

These are architectural dependencies, not Git submodules or mandatory repository nesting.

## 6. Network and privacy boundaries

Continue uses `http://127.0.0.1:11434`; AnythingLLM uses `http://host.docker.internal:11434`. The shared service listens on all interfaces and has no default API authentication. UFW permits the required Docker subnet and has a general `tailscale0` allowance. The restricted Tailnet policy does not grant direct remote Ollama access. Historical denied Tailnet and external IPv4 probes timed out; this is not exhaustive exposure or Docker isolation validation.

Ollama cloud functionality, Continue anonymous telemetry, VS Code telemetry and built-in AI features are disabled in the reference configuration. Local inference does not imply a fully offline environment: updates, extensions and Git operations can access external services. Machine-specific addresses and credentials are excluded from public documentation.

See [development security](SECURITY.md), [shared AI architecture](https://github.com/AurelSto/local-ai/blob/main/ARCHITECTURE.md) and [infrastructure security](https://github.com/AurelSto/homelab/blob/main/SECURITY.md).

## 7. Validation and evolution

Historical validation covered tutor, coding, edit/apply, autocomplete, overlapping API and IDE requests, Python execution/debugging, Git and standalone AnythingLLM. Container status was observed, not exhaustively functionally tested. December API results include partial functional outcomes and a missed concurrent autocomplete throughput target; no new IDE validation was performed. Agent/Plan workflows, clean installation, long-duration inference, reboot credential persistence and comprehensive exposure testing remain unvalidated or deferred. Shared credential checks do not prove same-user process isolation.

The CPU baseline favors simplicity over inference throughput; bounded contexts keep resource use more predictable. Longer residency reduces potential cold starts at the cost of retained memory. Native IDE tooling provides direct host integration with less isolation than a separate environment.

Future options include GPU revalidation after reinstallation, larger models, hardware-specific tuning, repeated performance measurements, selective repository context, validated agent workflows and broader automated application testing. None is a prerequisite for the historical accepted workflow.

See [installation](INSTALLATION.md), [troubleshooting](TROUBLESHOOTING.md), [repository overview](README.md) and [changelog](CHANGELOG.md).
