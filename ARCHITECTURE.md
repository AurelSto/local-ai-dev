# Architecture Overview

## 1. Architectural Principles

The local AI development environment extends the existing [local-ai](https://github.com/AurelSto/local-ai) infrastructure with a dedicated software development layer.

The architecture follows six primary principles:

- Shared infrastructure instead of redundant service deployments.
- Local inference without external AI inference dependencies.
- Resource-aware execution on CPU-bound hardware.
- Workload-specific model selection.
- Separation of infrastructure and development configuration.
- Reproducible configuration with minimal host dependencies.

The development environment integrates directly with the existing native Ollama service while preserving the existing Docker-based homelab infrastructure.

---

## 2. System Topology

```mermaid
flowchart TB
    USER["Developer"]

    subgraph HOST["Linux Host - Ubuntu 26.04.1 LTS"]
        subgraph DEV["Development Environment"]
            VSCODE["Visual Studio Code"]
            CONTINUE["Continue Extension"]
            TUTOR["Programming Tutor"]
            CODER["Coding and Debugging"]
            AUTO["Inline Autocomplete"]

            VSCODE --> CONTINUE
            CONTINUE --> TUTOR
            CONTINUE --> CODER
            CONTINUE --> AUTO
        end

        subgraph RUNTIME["Python Development"]
            PYTHON["Python 3.14"]
            VENV["Virtual Environment"]
            PYLANCE["Pylance"]
            DEBUGPY["debugpy"]
            GIT["Git"]

            PYTHON --> VENV
        end

        subgraph INFERENCE["Shared Inference Layer"]
            OLLAMA["Ollama - Native systemd Service"]
            M7B["local-coder:7b"]
            M15B["local-coder:1.5b"]
            GENERAL["qwen2.5:7b"]

            OLLAMA --> M7B
            OLLAMA --> M15B
            OLLAMA --> GENERAL
        end

        subgraph DOCKER["Existing Docker Infrastructure"]
            ANYTHING["AnythingLLM"]
            RAG["Document Retrieval and Embeddings"]
            SERVICES["Other Homelab Services"]

            ANYTHING <--> RAG
        end

        TUTOR -->|"Local HTTP API"| OLLAMA
        CODER -->|"Local HTTP API"| OLLAMA
        AUTO -->|"Local HTTP API"| OLLAMA

        ANYTHING -->|"Docker Host Gateway"| OLLAMA

        VSCODE --> VENV
        VSCODE --> PYLANCE
        VSCODE --> DEBUGPY
        VSCODE --> GIT
    end

    USER --> VSCODE
    USER --> ANYTHING

    classDef dev fill:#2563eb,stroke:#1d4ed8,color:#fff
    classDef inference fill:#059669,stroke:#047857,color:#fff
    classDef docker fill:#7c3aed,stroke:#6d28d9,color:#fff
    classDef runtime fill:#d97706,stroke:#b45309,color:#fff

    class VSCODE,CONTINUE,TUTOR,CODER,AUTO dev
    class OLLAMA,M7B,M15B,GENERAL inference
    class ANYTHING,RAG,SERVICES docker
    class PYTHON,VENV,PYLANCE,DEBUGPY,GIT runtime
```

### Deployment Boundaries

| Component | Deployment Boundary | Communication |
|---|---|---|
| VS Code | Native host application | Local filesystem and processes |
| Continue | VS Code extension host | Local HTTP API |
| Ollama | Native systemd service | TCP port 11434 |
| Python | Native runtime and virtual environment | Local process execution |
| AnythingLLM | Docker container | Docker host gateway |
| Existing homelab services | Docker containers | Existing container networks |

No additional Docker container or inference backend is required for the development environment.

---

## 3. Inference Architecture

### 3.1 Logical Model Separation

The development environment provides three AI profiles backed by two optimized Ollama model aliases.

```mermaid
flowchart LR
    subgraph Profiles["Continue Profiles"]
        T["Programming Tutor"]
        C["Coding and Debugging"]
        A["Autocomplete"]
    end

    subgraph Models["Optimized Model Aliases"]
        B7["local-coder:7b"]
        B15["local-coder:1.5b"]
    end

    subgraph Base["Original Model Weights"]
        Q7["qwen2.5-coder:7b"]
        Q15["qwen2.5-coder:1.5b"]
    end

    T --> B7
    C --> B7
    A --> B15

    B7 --> Q7
    B15 --> Q15
```

The tutor and coding profiles differ in system instructions, generation settings, and supported IDE roles.

Both profiles reference the same Ollama model alias. Switching between them does not inherently require loading a separate set of model weights.

### 3.2 Model Configuration

| Parameter | Programming Tutor | Coding and Debugging | Autocomplete |
|---|---|---|---|
| Model alias | `local-coder:7b` | `local-coder:7b` | `local-coder:1.5b` |
| Provider | Ollama | Ollama | Ollama |
| Context length | 4096 | 4096 | 2048 |
| Maximum output tokens | 768 | 1024 | 128 |
| Temperature | 0.3 | 0.2 | 0.1 |
| Keep-alive | 300 s | 300 s | 300 s |
| CPU inference threads | 4 | 4 | 2 |
| Roles | Chat | Chat, edit, apply | Autocomplete |

The larger model prioritizes instruction following and code reasoning. The smaller model prioritizes low-latency fill-in-the-middle code completion.

### 3.3 Model Storage

Custom Modelfiles extend the original downloaded models with persistent inference parameters.

**Coding model:**

```dockerfile
FROM qwen2.5-coder:7b

PARAMETER num_thread 4
PARAMETER num_ctx 4096
```

**Autocomplete model:**

```dockerfile
FROM qwen2.5-coder:1.5b

PARAMETER num_thread 2
PARAMETER num_ctx 2048
```

Ollama stores model content using reusable blobs. Creating aliases with modified inference parameters does not require duplicating the underlying model weights.

---

## 4. CPU Resource Architecture

### 4.1 Hardware Constraints

The reference deployment uses an Intel Core i5-9500 processor with six physical cores and six logical CPUs.

No dedicated GPU is used for inference. Model execution therefore depends on CPU throughput, memory bandwidth, available RAM, and operating system scheduling.

### 4.2 Initial Thread Allocation

During the initial concurrent inference test, both models independently allocated six inference threads.

```mermaid
flowchart TB
    subgraph Models["Default Inference Configuration"]
        CODER["7B Coding Model"]
        AUTO["1.5B Autocomplete Model"]
    end

    CODER -->|"6 inference threads"| SCHED
    AUTO -->|"6 inference threads"| SCHED

    SCHED["Linux CPU Scheduler"]

    SCHED --> CPU["6 Physical Cores / 6 Logical CPUs"]
    CPU --> RESULT["12 inference threads competing for 6 CPUs"]

    style RESULT fill:#dc2626,stroke:#b91c1c,color:#fff
```

This configuration resulted in substantial CPU thread contention and unacceptable autocomplete latency during overlapping requests.

### 4.3 Optimized Thread Allocation

The optimized configuration assigns different inference thread counts according to workload requirements.

```mermaid
flowchart TB
    subgraph Models["Optimized Inference Configuration"]
        CODER["7B Coding Model"]
        AUTO["1.5B Autocomplete Model"]
    end

    CODER -->|"4 inference threads"| SCHED
    AUTO -->|"2 inference threads"| SCHED

    SCHED["Linux CPU Scheduler"]

    SCHED --> CPU["6 Physical Cores / 6 Logical CPUs"]
    CPU --> RESULT["6 primary inference threads across both workloads"]

    style RESULT fill:#059669,stroke:#047857,color:#fff
```

The allocation is implemented through model-specific `num_thread` parameters.

It does not use CPU affinity, CPU isolation, exclusive core reservations, or container CPU quotas. Linux remains responsible for scheduling inference workers alongside desktop applications, background processes, and Docker services.

Additional runtime and operating system threads may still exist beyond the configured inference thread counts.

### 4.4 Measured Impact

| Metric | Default 6+6 | Optimized 4+2 |
|---|---:|---:|
| Concurrent autocomplete request duration | 46.68 s | 2.12 s |
| Coding request duration | 93.48 s | 54.31 s |
| Coding generation speed | 3.35 t/s | 6.19 t/s |
| Autocomplete generation speed | 0.44 t/s | 11.79 t/s |

The optimized allocation substantially improved concurrent inference in the measured test scenario.

These results represent individual benchmark runs. Different processors and competing workloads may require different thread allocations.

For test methodology and additional measurements, see [Performance Benchmarks](BENCHMARKS.md).

---

## 5. Memory Architecture

### 5.1 Reference Memory Budget

| Resource | Capacity |
|---|---:|
| Installed RAM | 16 GB |
| Usable system RAM | 14.53 GiB |
| Swap | 4 GiB |
| Loaded coding model reported size | 5.1 GB |
| Loaded autocomplete model reported size | 1.1 GB |
| Combined reported model size | Approximately 6.2 GB |

The reported model sizes are taken from Ollama runtime observations. They should not be interpreted as exact total system memory consumption.

Actual memory requirements also include application processes, inference buffers, context allocation, operating system caches, and existing Docker workloads.

### 5.2 Memory Validation

```mermaid
flowchart LR
    IDLE["Idle Environment - 9.2 GiB Available"]
    DUAL["Both Models Resident - 3.7 GiB Available"]
    CONCURRENT["After Concurrent IDE Inference - 2.9 GiB Available"]

    IDLE -->|"Load optimized models"| DUAL
    DUAL -->|"Execute overlapping IDE requests"| CONCURRENT
```

The system maintained usable memory headroom during the tested development workloads.

Swap allocation was present, but sampled system metrics did not indicate sustained swap activity or significant memory pressure during the optimized concurrent inference benchmark.

Existing Docker services remained running throughout validation.

### 5.3 Memory Management Strategy

The architecture relies on:

- Quantized model weights.
- Bounded context windows.
- Reuse of the same model between tutor and coding profiles.
- A maximum of two simultaneously loaded models.
- Automatic model unloading after inactivity.
- Existing Linux memory management.

No manual filesystem cache clearing, swap disabling, Docker service shutdown, or custom memory limits were required.

---

## 6. Ollama Service Configuration

The shared Ollama service is managed by systemd.

The following service environment configuration was used during development environment validation:

```ini
[Service]
Environment="OLLAMA_HOST=0.0.0.0"
Environment="OLLAMA_CONTEXT_LENGTH=4096"
Environment="OLLAMA_MAX_LOADED_MODELS=2"
Environment="OLLAMA_NUM_PARALLEL=1"
Environment="OLLAMA_KEEP_ALIVE=5m"
Environment="OLLAMA_NO_CLOUD=true"
```

| Parameter | Purpose |
|---|---|
| `OLLAMA_HOST` | Supports host and permitted container clients |
| `OLLAMA_CONTEXT_LENGTH` | Default context allocation |
| `OLLAMA_MAX_LOADED_MODELS` | Limits simultaneous model residency |
| `OLLAMA_NUM_PARALLEL` | Limits parallel requests per model |
| `OLLAMA_KEEP_ALIVE` | Defines the default model idle lifetime |
| `OLLAMA_NO_CLOUD` | Disables Ollama cloud functionality |

The service configuration belongs to the shared AI infrastructure layer. This repository documents the required integration settings but does not independently deploy or automatically overwrite the existing service.

### 6.1 Model Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Unloaded

    Unloaded --> Loading: Incoming model request
    Loading --> Resident: Model initialization completed
    Resident --> Inference: Request accepted
    Inference --> Resident: Response completed
    Resident --> Unloading: Idle timeout or scheduler eviction
    Unloading --> Unloaded
```

Continue requests use a five-minute keep-alive value.

Active requests and subsequent model usage can extend residency. The Ollama scheduler may unload models earlier when another requested model requires resources.

The configured maximum of two loaded models is an upper limit, not a guarantee that two models can always remain resident.

---

## 7. AI Request Workflows

### 7.1 Programming Tutor and Coding Assistant

```mermaid
sequenceDiagram
    actor Developer
    participant IDE as VS Code
    participant Continue
    participant Ollama
    participant Model as local-coder:7b

    Developer->>IDE: Submit question or coding task
    IDE->>Continue: Forward request
    Continue->>Continue: Prepare instructions and selected context
    Continue->>Ollama: Local chat request
    Ollama->>Model: Load if required
    Ollama->>Model: Execute inference

    loop Response generation
        Model-->>Ollama: Generated tokens
        Ollama-->>Continue: Stream response
        Continue-->>IDE: Display response
    end

    IDE-->>Developer: Explanation or suggested code
```

The selected profile determines the instruction style and supported development operations.

Relevant files or selected code can be included as request context.

### 7.2 Inline Autocomplete

```mermaid
sequenceDiagram
    actor Developer
    participant IDE as VS Code
    participant Continue
    participant Ollama
    participant Model as local-coder:1.5b

    Developer->>IDE: Type source code
    IDE->>Continue: Editor change event
    Continue->>Continue: Debounce - 750 ms
    Continue->>Continue: Prepare surrounding code context
    Continue->>Ollama: Completion request
    Ollama->>Model: Execute inference
    Model-->>Ollama: Suggested completion
    Ollama-->>Continue: Generated response
    Continue-->>IDE: Display ghost text

    alt Suggestion accepted
        Developer->>IDE: Press Tab
        IDE->>IDE: Insert suggested code
    else Typing continues or suggestion rejected
        IDE->>Continue: Update or cancel request
    end
```

Autocomplete uses a smaller context window and shorter maximum output length to minimize interaction latency.

The debounce interval reduces unnecessary requests during continuous typing.

### 7.3 Concurrent Inference

```mermaid
sequenceDiagram
    actor Developer
    participant Continue
    participant Ollama
    participant Coding as 7B Model - 4 Threads
    participant Auto as 1.5B Model - 2 Threads

    Developer->>Continue: Submit tutor or coding request
    Continue->>Ollama: Chat request
    Ollama->>Coding: Start generation

    par Coding inference
        Coding-->>Ollama: Generate response tokens
        Ollama-->>Continue: Stream chat response
    and Autocomplete inference
        Developer->>Continue: Continue typing code
        Continue->>Ollama: Completion request
        Ollama->>Auto: Generate completion
        Auto-->>Ollama: Suggested code
        Ollama-->>Continue: Return completion
        Continue-->>Developer: Display inline suggestion
    end
```

Different models can process overlapping inference workloads while maintaining separate worker configurations.

This behavior was validated through direct Ollama API benchmarks and actual VS Code interactions.

---

## 8. Python Development Architecture

```mermaid
flowchart TB
    USER["Developer"]
    IDE["Visual Studio Code"]

    USER --> IDE

    subgraph TOOLING["Development Tooling"]
        CONTINUE["Continue AI Assistance"]
        PYLANCE["Pylance - Static Analysis"]
        DEBUGGER["debugpy - Debugging"]
        GIT["Git - Version Control"]
    end

    subgraph WORKSPACE["Python Learning Workspace"]
        LESSONS["lessons/"]
        EXERCISES["exercises/"]
        PROJECTS["projects/"]
        NOTES["notes/"]
        VENV[".venv/"]
    end

    IDE --> CONTINUE
    IDE --> PYLANCE
    IDE --> DEBUGGER
    IDE --> GIT

    CONTINUE <-->|"Selected source context"| WORKSPACE
    PYLANCE --> WORKSPACE
    DEBUGGER --> VENV
    VENV --> LESSONS
    VENV --> EXERCISES
    VENV --> PROJECTS
    GIT --> WORKSPACE
```

### 8.1 Environment Isolation

Each Python project can maintain an independent virtual environment.

The learning workspace uses a dedicated `.venv` directory, keeping project dependencies separate from system-managed Python packages.

VS Code uses the virtual environment interpreter for code execution and debugging.

### 8.2 Source Control

The development infrastructure repository and personal learning workspace are separate Git repositories.

The infrastructure repository contains reusable setup instructions, configuration templates, scripts, and benchmark documentation.

The learning workspace contains programming examples, exercises, and personal projects. Virtual environments and generated files are excluded from source control.

---

## 9. Existing Infrastructure Integration

### 9.1 Shared Backend

AnythingLLM continues to use the existing general-purpose `qwen2.5:7b` model.

The development environment adds two optimized coding aliases without replacing the original models or introducing additional inference services.

| Client | Model | Inference Threads | Context |
|---|---|---:|---:|
| Continue Tutor | `local-coder:7b` | 4 | 4096 |
| Continue Coding | `local-coder:7b` | 4 | 4096 |
| Continue Autocomplete | `local-coder:1.5b` | 2 | 2048 |
| AnythingLLM | `qwen2.5:7b` | 6 observed | 4096 |

### 9.2 Infrastructure Compatibility

The following components remained operational during development environment validation:

- Existing native Ollama installation.
- AnythingLLM and its existing persistent storage.
- Existing Docker networks.
- Existing document management services.
- Existing photo management services.
- Existing monitoring services.
- Existing host firewall configuration.

AnythingLLM was independently validated after completing the IDE integration.

Simultaneous inference across AnythingLLM and Continue was not benchmarked. Such workloads may introduce additional CPU contention or model eviction.

### 9.3 Repository Responsibilities

```mermaid
flowchart TB
    HOMELAB["homelab - Core Infrastructure"]

    HOMELAB --> AI["local-ai"]
    AI --> DEV["local-ai-dev"]

    AI --> BACKEND["Shared Ollama Service and AnythingLLM"]
    DEV --> IDE["IDE Configuration and Coding Models"]
    DEV --> BENCHMARKS["Development Performance Benchmarks"]
    DEV --> PYTHON["Python Environment Templates"]

    IDE -->|"Uses shared backend"| BACKEND
```

The repository relationship represents architectural dependencies rather than Git submodules or mandatory repository nesting.

- `homelab` owns host infrastructure, networking, container operations and shared security guidance.
- `local-ai` owns the shared Ollama service, AnythingLLM and RAG deployment documentation.
- `local-ai-dev` owns IDE integration, coding models, development workflows, development-specific security and performance validation.

General Git credential management, identity privacy, secret scanning and shared security validation are maintained in the homelab repository.

---

## 10. Network Architecture and Security

```mermaid
flowchart LR
    subgraph Host["Linux Host"]
        CONTINUE["Continue"]
        OLLAMA["Ollama API - TCP 11434"]
        FIREWALL["Host Firewall"]

        CONTINUE -->|"127.0.0.1:11434"| OLLAMA
        FIREWALL --> OLLAMA
    end

    subgraph Docker["Docker Network"]
        ANYTHING["AnythingLLM"]
    end

    ANYTHING -->|"host.docker.internal:11434"| FIREWALL

    PRIVATE["Private Network Clients"] -->|"Policy Controlled Access"| FIREWALL
    EXTERNAL["Other External Clients"] -.->|"Denied Unless Explicitly Permitted"| FIREWALL
```

The diagram represents the intended network access policy, not an independently verified external reachability test.

### 10.1 Local Development Access

Continue communicates with Ollama through:

```text
http://127.0.0.1:11434
```

The development workflow does not require exposing the inference API to the local network or public internet.

### 10.2 Container Access

AnythingLLM communicates with the shared host service through:

```text
http://host.docker.internal:11434
```

The reference deployment uses the Docker host gateway mapping and an explicit UFW allowance for the AnythingLLM subnet to reach port `11434`. The host also has a general allowance for `tailscale0`.

### 10.3 Security Boundaries

Ollama is intentionally bound to all host interfaces to support the existing shared infrastructure.

Because the API does not provide authentication by default, access must be controlled through network policies, firewall rules, or an appropriately authenticated proxy.

Binding to all interfaces must not be interpreted as authorization for unrestricted external access.

Private network access was permitted at the host firewall level in the reference deployment. External reachability, effective Tailnet ACLs or grants, Docker isolation, reverse proxies and tunnel configurations require separate security validation.

See the [shared AI architecture](https://github.com/AurelSto/local-ai/blob/main/ARCHITECTURE.md) and [infrastructure security policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md).

Machine-specific addresses, credentials, host identifiers, and private network configurations are excluded from this repository.

---

## 11. Privacy and Telemetry

The development environment is designed to process AI inference requests locally.

The reference configuration disables:

- Ollama cloud functionality.
- Continue anonymous telemetry.
- VS Code telemetry.
- VS Code built-in AI functionality.

The Continue profiles use a localhost Ollama endpoint.

This configuration reduces dependency on external AI services but does not constitute a complete offline or privacy audit of every installed application and extension.

Software updates, extension downloads, version control operations, and other application features may still access external services.

---

## 12. Operational Validation

| Validation Area | Status |
|---|---|
| Native Ollama service | Validated |
| Continue programming tutor | Validated |
| Continue coding and debugging | Validated |
| Inline code editing | Validated |
| Applying suggested code changes | Validated |
| Inline autocomplete | Validated |
| Dual-model residency | Validated |
| Concurrent direct API inference | Validated |
| Concurrent IDE inference | Validated |
| Python virtual environment | Validated |
| Python script execution | Validated |
| Breakpoint debugging | Validated |
| Local Git repository | Validated |
| Existing Docker service operation | Observed operational |
| Standalone AnythingLLM inference | Validated |
| Host and container API connectivity | Validated |
| Concurrent AnythingLLM and IDE inference | Not benchmarked |
| Agent and Plan workflows | Not validated |
| Full external network exposure | Not independently audited |
| Long-duration workload stability | Not benchmarked |
| Reference Git credential storage | Validated with limitations |
| Reboot credential persistence | Deferred |
| Complete clean installation | Not independently reproduced |

Validation results describe the reference environment at the time of testing. They are not guarantees for future installations or software versions. The Git credential checks do not establish isolation between processes running under the same user account.

See [Security Validation](https://github.com/AurelSto/homelab/blob/main/docs/security/security-validation.md) for shared validation coverage and limitations.

---

## 13. Architectural Trade-offs

| Decision | Benefit | Trade-off |
|---|---|---|
| CPU-only inference | No additional hardware investment | Lower generation throughput |
| Shared Ollama service | Reduced infrastructure duplication | Shared resource contention |
| Two-model architecture | Responsive autocomplete alongside coding | Additional memory consumption |
| 4+2 thread allocation | Improved concurrent inference | Hardware-specific tuning |
| Bounded context windows | Predictable memory requirements | Limited large-codebase context |
| Five-minute keep-alive | Automatic memory reclamation | Cold-start delay after inactivity |
| Native IDE installation | Direct host development integration | Less deployment isolation |
| Separate repositories | Clear ownership and maintainability | Cross-repository documentation dependencies |

---

## 14. Future Architectural Evolution

The current architecture can evolve without replacing the development tooling.

```mermaid
flowchart LR
    CURRENT["CPU-Only Local Inference"]
    GPU["GPU-Accelerated Inference"]
    MODELS["Larger Coding Models"]
    CONTEXT["Expanded Context Windows"]
    AGENT["Validated Agent Workflows"]

    CURRENT --> GPU
    GPU --> MODELS
    MODELS --> CONTEXT
    CONTEXT --> AGENT
```

Potential improvements include:

- GPU acceleration through a compatible inference backend.
- Hardware-specific model and thread configurations.
- Automated performance regression benchmarks and repeated-run statistical analysis, building on the existing concurrent inference benchmark.
- Larger context windows where memory capacity permits.
- Improved repository-aware AI assistance.
- Validated tool-calling and agent workflows.
- Integration with automated software testing pipelines.

The existing Continue-to-Ollama interface provides a stable architectural boundary for future infrastructure changes, subject to compatibility with future software versions.

---

## Related Documentation

- [Repository Overview](README.md)
- [Installation Guide](INSTALLATION.md)
- [Performance Benchmarks](BENCHMARKS.md)
- [Troubleshooting](TROUBLESHOOTING.md)
- [Development Security Policy](SECURITY.md)
- [Changelog](CHANGELOG.md)
- [Shared AI Infrastructure](https://github.com/AurelSto/local-ai)
- [Homelab Infrastructure](https://github.com/AurelSto/homelab)
