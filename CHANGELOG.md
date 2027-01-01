# Changelog

Implementation milestones follow the principles of [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Entries describe implemented changes and historical observations, not formal releases or publication acceptance.

## [Unreleased]

### Added

- Native VS Code and Continue integration with shared Ollama inference, dedicated tutor and coding profiles, and lightweight inline autocomplete.
- Isolated Python learning environment with execution and breakpoint debugging.
- Reusable Continue and VS Code configuration, extension inventory, optimized Ollama Modelfiles and repository exclusions.
- Model setup, Python setup and environment validation scripts, plus an automated concurrent inference benchmark.
- Architecture, installation, performance, troubleshooting and development security documentation.
- GitHub issue templates and consolidated test cases and historical executions, retaining failed and partial outcomes alongside successful results.

- Offline repository validator and GitHub Actions CI for shell syntax,
  ShellCheck, required configuration files and JSON/YAML validation.

### Changed

- Optimized coding and autocomplete inference using four and two threads respectively, bounded contexts and tuned completion settings. Shared Ollama permits two resident models and one parallel request per model.
- Preserved AnythingLLM and shared inference ownership in [local-ai](https://github.com/AurelSto/local-ai); centralized infrastructure and general security guidance in [homelab](https://github.com/AurelSto/homelab).
- December 2026: upgraded reference hardware from 16 to 32 GB RAM and evaluated coding, context scaling and autocomplete. Increased the shared service default keep-alive from five to thirty minutes; Continue's documented request setting remains 300 seconds.
- 2026-12-28: recorded NVIDIA T1000 8 GB CUDA detection and standalone inference measurements. GPU temporarily removed; revalidation pending.
- Consolidated documentation to separate current configuration, historical measurements and outstanding verification.

### Fixed

- Reduced the observed concurrent inference bottleneck through model separation and CPU thread tuning. Results are workload-specific, not universal guarantees.
- Corrected references to relocated shared security documentation.

### Security

- Configured local inference, reduced telemetry and documented workspace trust, generated code review and sensitive data exclusions.
- Migrated reference Git credentials from plaintext storage to a protected OS-backed helper; verified inspected desktop and SSH contexts. Adopted privacy-preserving Git identity and scoped secret scanning, retaining private audit and recovery evidence separately.
- 2026-12-26: implemented Gitleaks v8.30.1 CI and local pre-commit scanning across the three engineering repositories. See [shared scanning controls](https://github.com/AurelSto/homelab/blob/main/docs/security/secret-scanning.md).
- Subsequent infrastructure reviews addressed Tailnet access, external Ollama reachability and Docker isolation with documented limitations and accepted residual risks. See the [shared security policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md).

### Validation and outstanding work

Historical checks covered API and IDE integration, configuration exports, Python debugging, manual and automated benchmarks, shell syntax, repository exclusions and publication review. The environment validator reported a workspace trust warning. Post-upgrade evaluation retained functional and performance shortfalls; see [BENCHMARKS.md](BENCHMARKS.md).

On 2026-12-14, ShellCheck validation passed for all four existing
shell scripts ([EX-DEV-09](https://github.com/AurelSto/local-ai-dev/issues/17)).
The new offline validator passed all 25 reported local checks, including
five shell scripts and the CI workflow configuration.
The initial GitHub Actions execution passed all six steps in 31 seconds
([EX-DEV-10](https://github.com/AurelSto/local-ai-dev/issues/18),
[CI evidence](https://github.com/AurelSto/local-ai-dev/actions/runs/49310296392)).

Pull request and manual workflow triggers, negative-path testing
and application-specific configuration semantics remain unverified.

Outstanding work includes reboot credential persistence, additional credential recovery checks, clean installation, application-specific configuration validation, repeated statistical benchmarks and runtime privacy verification. Concurrent AnythingLLM and IDE inference remains unbenchmarked.

Each publication candidate requires fresh scoped review and secret scanning. Historical validation does not establish complete offline operation or exhaustive security assurance.

See [README.md](README.md), [ARCHITECTURE.md](ARCHITECTURE.md), [INSTALLATION.md](INSTALLATION.md), [TROUBLESHOOTING.md](TROUBLESHOOTING.md) and [SECURITY.md](SECURITY.md).
