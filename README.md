# local-ai-dev

CPU-optimized local AI development with VS Code, Continue, Ollama and Qwen2.5-Coder. Supports interactive programming education, coding, debugging, inline editing and concurrent code completion without requiring cloud inference or a dedicated GPU.

The project reuses the native Ollama service from [local-ai](https://github.com/AurelSto/local-ai), alongside existing Docker services. Python 3.14, project-specific virtual environments, Pylance, debugpy and Git provide the development tooling.

## Reference environment

| Component | Configuration |
|---|---|
| CPU | Intel Core i5-9500, 6 cores / 6 threads |
| RAM | 32 GB DDR4 (30.25 GiB usable), upgraded from 16 GB |
| Graphics | Intel UHD 630; CPU / AVX2 baseline; T1000 8 GB temporarily removed |
| Swap | 4 GiB |
| OS | Ubuntu 26.04.1 LTS |
| Ollama | 0.40.14 |

## Development profiles

| Profile | Model alias | Threads | Context |
|---|---|---:|---:|
| Programming Tutor | `local-coder:7b` | 4 | 4096 |
| Coding and Debugging | `local-coder:7b` | 4 | 4096 |
| Autocomplete | `local-coder:1.5b` | 2 | 2048 |

Both aliases use Qwen2.5-Coder Q4_K_M weights. The tutor provides explanations, exercises and hints before solutions. The coding profile supports chat, refactoring, debugging, edit and apply operations. Autocomplete provides fill-in-the-middle suggestions with a 750 ms debounce.

Custom Modelfiles persist thread and context settings. Tutor and coding profiles share model weights. Ollama permits up to two loaded models and one parallel request per model. The service default keep-alive is 30 minutes; the reference Continue configuration requests 300 seconds.

## Performance highlights

Historical concurrent API measurements on 16 GB RAM:

| Metric | Default 6+6 threads | Optimized 4+2 threads |
|---|---:|---:|
| Coding generation | 3.35 t/s | 6.19 t/s |
| Autocomplete duration | 46.68 s | 2.12 s |

The 4+2 allocation reduces CPU contention without reserving exclusive cores. Historical IDE validation measured 5.35 t/s concurrent tutor generation and 1.61 s average successful concurrent autocomplete API latency, excluding debounce.

After the RAM upgrade, a concurrent API run recorded 5.37 t/s coding throughput, approximately 1.02 s average autocomplete duration, 20 GiB available RAM and no allocated swap. Autocomplete throughput remained below the 15 t/s target. These are workload-specific observations, not a controlled before-and-after speed comparison or a guarantee of functional correctness.

See [BENCHMARKS.md](BENCHMARKS.md) for methods, results and limitations.

## Quick start

Prerequisites: Linux, operational Ollama, VS Code, Python with pip and venv support, and Git. The original six-core, 16 GB reference environment supported the tested workloads with limited memory headroom.

From the repository root, review the setup scripts before execution:

```bash
./scripts/setup-models.sh
code --install-extension Continue.continue
```

The model script downloads the base models and creates optimized aliases. Verify their parameters:

```bash
ollama show local-coder:7b --parameters
ollama show local-coder:1.5b --parameters
```

Review and apply the Continue and VS Code templates following [INSTALLATION.md](INSTALLATION.md). Preserve existing settings. For the Python learning workspace, review and run `./scripts/setup-python.sh`. Run `./scripts/validate.sh` to check the installation; review warnings and verify IDE functionality separately.

## Repository guide

| Resource | Purpose |
|---|---|
| [Architecture](ARCHITECTURE.md) | Components, resource allocation and integration boundaries |
| [Installation](INSTALLATION.md) | Setup and configuration procedures |
| [Benchmarks](BENCHMARKS.md) | Performance evidence and reproduction |
| [Troubleshooting](TROUBLESHOOTING.md) | Diagnostics and recovery |
| [Security](SECURITY.md) | Privacy, workspace trust and publication safety |
| [Testing](TESTING.md) | Test coverage and execution evidence |
| [Changelog](CHANGELOG.md) | Implemented milestones |
| `config/` | Continue, VS Code and Ollama templates |
| `scripts/` | Model setup, Python setup and validation |
| `benchmarks/concurrent-inference.sh` | Concurrent inference benchmark |

Personal projects, credentials, model weights, configuration backups and generated benchmark results are excluded from source control.

## Security and limitations

Continue uses `http://127.0.0.1:11434`. Ollama cloud functionality, Continue anonymous telemetry and VS Code telemetry are disabled in the reference configuration. Built-in VS Code AI features are disabled and editor resource usage is reduced. Local inference does not guarantee fully offline operation.

The shared Ollama API lacks authentication by default. Restrict network access through infrastructure policies; do not expose it directly to the internet. See the [homelab security policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md).

CPU throughput, cold loading and large prompts limit responsiveness. Occasional autocomplete failures were observed; their cause remains unconfirmed. Chat and inline editing are preferred over unvalidated Agent and Plan workflows. Concurrent AnythingLLM and IDE inference remains unbenchmarked. Retune thread allocation for different hardware.

Potential improvements include GPU revalidation after reinstallation, larger models and context windows, repeated performance measurements, task-specific model selection, validated agent workflows and broader CI coverage.

## Related repositories

- [homelab](https://github.com/AurelSto/homelab): host infrastructure, networking and shared security.
- [local-ai](https://github.com/AurelSto/local-ai): Ollama, AnythingLLM and RAG infrastructure.
