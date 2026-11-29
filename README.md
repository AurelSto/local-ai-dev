# local-ai-dev

CPU-optimized local AI software development environment using VS Code, Continue, Ollama, and Qwen Coder. Designed for AI-assisted programming, interactive learning, code generation, debugging, and concurrent inline code completion on resource-constrained hardware.

Built on top of the existing [local-ai](https://github.com/AurelSto/local-ai) infrastructure, sharing a single native Ollama inference engine without introducing redundant AI services or requiring cloud-based inference APIs.

## Architecture

For the complete system topology, component interactions, and inference data flow, see the [Architecture Overview](ARCHITECTURE.md).

| Layer | Component | Deployment | Role |
|---|---|---|---|
| IDE | Visual Studio Code | Native | Software development environment |
| AI Integration | Continue | VS Code extension | AI chat, code editing, and inline completion |
| Inference Engine | Ollama | Native systemd service | Shared CPU-bound LLM inference |
| Programming Tutor | `local-coder:7b` | Local Ollama registry | Interactive programming education |
| Coding Assistant | `local-coder:7b` | Local Ollama registry | Code generation, debugging, and refactoring |
| Autocomplete | `local-coder:1.5b` | Local Ollama registry | Low-latency inline code completion |
| Language Runtime | Python 3.14 | Native | Python development and execution |
| Environment Isolation | Python venv | Project-specific | Dependency isolation |
| Language Server | Pylance | VS Code extension | IntelliSense and static analysis |
| Debugger | debugpy | VS Code extension | Breakpoints and variable inspection |
| Version Control | Git | Native | Source code management |

---

## Hardware & Performance Benchmarks

Tested on a shared homelab workstation running Ubuntu Linux, with concurrent Docker services and no dedicated GPU used for inference.

### 1. Hardware Configuration

| Component | Specification |
|---|---|
| CPU | Intel Core i5-9500 |
| CPU Architecture | 6 cores / 6 threads |
| Memory | 16 GB DDR4 |
| Usable System Memory | 14.53 GiB |
| Integrated Graphics | Intel UHD 630 |
| Dedicated GPU | None |
| Swap | 4 GiB |
| Operating System | Ubuntu 26.04.1 LTS |
| Inference Backend | Ollama 0.40.14 |
| Inference Mode | CPU / AVX2 |

### 2. Optimized Model Configuration

| Model Alias | Base Model | Quantization | CPU Threads | Context | Loaded Size |
|---|---|---|---:|---:|---:|
| `local-coder:7b` | Qwen2.5-Coder 7B | Q4_K_M | 4 | 4096 | 5.1 GB |
| `local-coder:1.5b` | Qwen2.5-Coder 1.5B | Q4_K_M | 2 | 2048 | 1.1 GB |

Custom Ollama model aliases persist inference parameters independently of the IDE configuration while reusing the original model weights.

### 3. Concurrent CPU Inference Optimization

Initial concurrent inference testing revealed significant CPU thread oversubscription. Both models independently allocated all six available CPU threads, producing twelve inference threads competing for six logical CPUs.

The optimized configuration distributes inference threads between the coding and autocomplete models using a 4+2 allocation.

| Performance Metric | Default 6+6 Threads | Optimized 4+2 Threads | Improvement |
|---|---:|---:|---:|
| Concurrent autocomplete request | 46.68 s | 2.12 s | 95.5% latency reduction |
| Coding generation speed | 3.35 t/s | 6.19 t/s | 84.8% increase |
| Coding request duration | 93.48 s | 54.31 s | 41.9% reduction |
| Autocomplete generation speed | 0.44 t/s | 11.79 t/s | ~26.8x |

> **Engineering Takeaway:** On a six-core CPU-bound platform, allocating all available CPU threads to each concurrent model significantly degrades interactive inference performance. Distributing inference threads according to workload requirements reduces resource contention and makes simultaneous AI chat and inline code completion practical without additional hardware.

Thread allocation controls inference worker counts rather than assigning exclusive physical CPU cores.

### 4. End-to-End IDE Performance

The optimized configuration was subsequently validated through actual Continue requests inside VS Code.

| Metric | Measured Result |
|---|---:|
| Standalone tutor generation | 5.83 t/s |
| Concurrent tutor generation | 5.35 t/s |
| Standalone warm autocomplete API latency | 0.79 s average |
| Concurrent successful autocomplete API latency | 1.61 s average |
| Estimated concurrent autocomplete latency with debounce | 2.36 s |
| Available RAM after concurrent workload | 2.9 GiB |
| Swap usage after concurrent workload | 2.3 GiB |
| Memory pressure after concurrent workload | 0.00% |
| Desktop and IDE responsiveness | Subjectively validated |

### 5. Memory Budgeting

| System State | Available RAM |
|---|---:|
| Idle development environment | 9.2 GiB |
| Both optimized models resident | 3.7 GiB |
| Following concurrent IDE inference | 2.9 GiB |
| Following standalone AnythingLLM inference | 3.8 GiB |

All existing Docker containers remained running during development environment validation. No additional memory limits or operating system memory management changes were required.

Benchmark results represent individual test runs and environment snapshots rather than statistically averaged measurements. Actual performance depends on prompt size, generated tokens, cache state, and competing workloads.

For detailed methodology and results, see [Performance Benchmarks](BENCHMARKS.md).

---

## AI-Assisted Development Profiles

### Programming Tutor

A learning-oriented assistant configured to explain programming concepts, provide practical examples, suggest exercises, and encourage independent problem solving.

- Beginner-friendly explanations
- Step-by-step learning
- Code comprehension
- Hints before complete solutions
- Interactive programming exercises

### Coding and Debugging

A software engineering assistant configured for practical development tasks.

- Code generation and refactoring
- Functional bug identification
- Root cause analysis
- Edge case identification
- Inline editing
- Applying suggested code changes

### Autocomplete

A lightweight model dedicated to inline code completion.

- Fill-in-the-middle code generation
- Automatic ghost-text suggestions
- Low-latency CPU inference
- Concurrent operation with the coding model
- 750 ms autocomplete debounce

The tutor and coding profiles share the same underlying model alias, avoiding redundant model residency.

---

## Design Decisions

- **Shared Inference Backend:** The development environment reuses the existing native Ollama service rather than deploying another inference server.

- **Native IDE Deployment:** VS Code and Continue run directly on the host, providing straightforward access to local source code, Python environments, terminals, and debugging tools.

- **Workload-Specific Models:** A 7B coding model handles instruction-based tasks, while a smaller 1.5B coding model handles latency-sensitive autocomplete requests.

- **Persistent CPU Optimization:** Custom Modelfiles define model-specific inference thread counts and context lengths independently of client-side request parameters.

- **Controlled Model Residency:** Ollama is configured to keep a maximum of two models loaded, with a five-minute default keep-alive period and one parallel request per model.

- **Shared Homelab Compatibility:** Existing AnythingLLM and Docker services remain unchanged. The development environment operates alongside the existing infrastructure.

- **Local Inference:** Continue communicates with Ollama through localhost. Ollama cloud functionality, Continue anonymous telemetry, and VS Code telemetry are disabled in configuration.

- **Resource-Aware Editor Configuration:** Built-in VS Code AI functionality is disabled, unnecessary visual effects are reduced, and generated dependency directories are excluded from file watching.

- **Isolated Python Development:** Project-specific virtual environments prevent development dependencies from interfering with the operating system's Python installation.

- **Configuration Separation:** Developer-specific configuration is maintained independently from the shared AI infrastructure repository.

---

## Repository Structure

    local-ai-dev/
    ├── README.md
    ├── ARCHITECTURE.md
    ├── INSTALLATION.md
    ├── BENCHMARKS.md
    ├── TROUBLESHOOTING.md
    ├── SECURITY.md
    ├── CHANGELOG.md
    ├── .gitignore
    ├── config/
    │   ├── continue/
    │   │   └── config.yaml
    │   ├── vscode/
    │   │   ├── settings.json
    │   │   └── extensions.txt
    │   └── ollama/
    │       ├── Modelfile.coder-7b
    │       └── Modelfile.coder-1.5b
    ├── scripts/
    │   ├── setup-models.sh
    │   ├── setup-python.sh
    │   └── validate.sh
    └── benchmarks/
        └── concurrent-inference.sh

The repository contains deployment documentation, reusable configuration templates, and reproducible benchmark procedures. Personal learning projects, credentials, model weights, and machine-specific configuration backups are excluded.

## Quick Start

### Prerequisites

- Linux workstation with sufficient CPU and RAM resources.
- Installed and operational Ollama service.
- Visual Studio Code.
- Python with pip and venv support.
- Git.

The recommended hardware baseline is a six-core processor with 16 GB RAM.

For shared AI backend deployment, see the [local-ai](https://github.com/AurelSto/local-ai) repository.

### Download the Coding Models

    ollama pull qwen2.5-coder:7b
    ollama pull qwen2.5-coder:1.5b

### Create Optimized Model Aliases

From the repository root:

    ollama create local-coder:7b \
      -f config/ollama/Modelfile.coder-7b

    ollama create local-coder:1.5b \
      -f config/ollama/Modelfile.coder-1.5b

### Verify the Models

    ollama show local-coder:7b --parameters
    ollama show local-coder:1.5b --parameters

### Install the IDE Integration

    code --install-extension Continue.continue

Review the supplied Continue and VS Code configuration templates before applying them to an existing installation.

For complete setup instructions, see the [Installation Guide](INSTALLATION.md).

---

## Security & Privacy

The development environment is designed for local AI inference without requiring external model inference APIs.

- Continue connects to the local Ollama API at `127.0.0.1:11434`.
- Ollama cloud functionality is disabled in configuration.
- Ollama access restrictions depend on the configured host firewall and private network policies. Effective external reachability and Tailnet access policies require independent validation.
- Credentials and machine-specific configuration data must not be committed.
- Configuration changes and model downloads should be performed through trusted sources.

The Ollama API does not provide authentication by default. When sharing the inference service with Docker containers or private network clients, administrators must restrict network access appropriately.

Local inference does not imply that every installed application is completely offline. Software updates, extension downloads, and other online application functionality may require internet access.

See the [development security policy](SECURITY.md) for IDE privacy, workspace trust, generated code safety and publication requirements. Shared infrastructure security is documented in the [homelab security policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md).

## Known Limitations

- CPU inference remains constrained by system memory bandwidth and processor performance.
- Cold model loading introduces additional response latency.
- Larger prompts and context windows increase inference processing time.
- Occasional autocomplete request failures have been observed, potentially related to request cancellation.
- Agent and Plan modes have model suitability warnings. Chat and inline editing are the preferred workflows.
- Concurrent inference involving the existing AnythingLLM model has not been performance-validated.
- The 4+2 thread allocation is hardware-specific and should be adjusted when deploying on a different CPU.

See [Troubleshooting](TROUBLESHOOTING.md) for diagnostic procedures.

---

## Hardware Constraints & Scaling Path

### Current CPU-Bound Architecture

The current implementation prioritizes usability on existing hardware without requiring a dedicated GPU. Small quantized models, bounded context windows, workload-specific thread allocation, and controlled model residency make interactive development possible within a 16 GB memory budget.

### Future Improvements

- GPU-accelerated inference
- Larger coding models
- Expanded context windows
- Automated performance regression testing and repeated-run statistical analysis
- Model selection based on task complexity
- Improved agent-based development workflows
- Integration with automated software testing and CI/CD pipelines

---

## Related Repositories

| Repository | Responsibility |
|---|---|
| [homelab](https://github.com/AurelSto/homelab) | Core self-hosted infrastructure |
| [local-ai](https://github.com/AurelSto/local-ai) | Shared AI inference, AnythingLLM, and RAG infrastructure |
| local-ai-dev | Local AI-assisted software development environment |

See [CHANGELOG.md](CHANGELOG.md) for implemented milestones and [BENCHMARKS.md](BENCHMARKS.md) for the existing automated concurrent inference benchmark.

Part of the [homelab](https://github.com/AurelSto/homelab) infrastructure.
