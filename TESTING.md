# Testing

This repository maintains development-specific test specifications and execution records in [GitHub Issues](https://github.com/AurelSto/local-ai-dev/issues). Shared infrastructure and inference tests belong to [homelab](https://github.com/AurelSto/homelab) and [local-ai](https://github.com/AurelSto/local-ai), respectively.

## Test coverage

| Test Case | Scope |
|---|---|
| [DEV-01](https://github.com/AurelSto/local-ai-dev/issues/1) | Development environment and setup script integrity |
| [DEV-02](https://github.com/AurelSto/local-ai-dev/issues/2) | Model setup automation failure handling |
| [DEV-03](https://github.com/AurelSto/local-ai-dev/issues/3) | IDE integration |
| [DEV-04](https://github.com/AurelSto/local-ai-dev/issues/4) | Coding model functional correctness |
| [DEV-05](https://github.com/AurelSto/local-ai-dev/issues/5) | Inline autocomplete functional correctness |
| [DEV-06](https://github.com/AurelSto/local-ai-dev/issues/6) | Standalone inference performance |
| [DEV-07](https://github.com/AurelSto/local-ai-dev/issues/7) | Concurrent inference performance |
| [DEV-08](https://github.com/AurelSto/local-ai-dev/issues/8) | Benchmark execution and evidence integrity |
| [DEV-09](https://github.com/AurelSto/local-ai-dev/issues/19) | CI secret scanning integration |

## Validation procedures

From the repository root, review the applicable test specification before running checks:

```bash
./scripts/validate-offline.sh
```

The offline validator requires Git, Bash, ShellCheck,
Python 3 and PyYAML. It checks shell syntax, static
analysis, required configuration files and JSON/YAML
parsing without requiring running AI services.

GitHub Actions executes the same validator on an
Ubuntu 24.04 runner for pushes to main, pull requests
targeting main and manual workflow dispatch.

A separate Gitleaks v8.30.1 CI job scans available Git history.

For environment-specific validation, run:

```bash
./scripts/validate.sh
```

The validator does not replace functional IDE testing. Follow [INSTALLATION.md](INSTALLATION.md) for setup and functional checks and [BENCHMARKS.md](BENCHMARKS.md) for controlled inference measurements and acceptance criteria. Benchmarks consume shared CPU and memory resources; obtain approval before running them on an active shared deployment.

## Test executions

| Execution | Result |
|---|---|
| [EX-DEV-01](https://github.com/AurelSto/local-ai-dev/issues/10) | Pass with Warning |
| [EX-DEV-02](https://github.com/AurelSto/local-ai-dev/issues/11) | Pass |
| [EX-DEV-03](https://github.com/AurelSto/local-ai-dev/issues/12) | Partial |
| [EX-DEV-04](https://github.com/AurelSto/local-ai-dev/issues/13) | Fail |
| [EX-DEV-05](https://github.com/AurelSto/local-ai-dev/issues/9) | Pass |
| [EX-DEV-06](https://github.com/AurelSto/local-ai-dev/issues/14) | Partial |
| [EX-DEV-07](https://github.com/AurelSto/local-ai-dev/issues/15) | Partial |
| [EX-DEV-08](https://github.com/AurelSto/local-ai-dev/issues/16) | Fail |
| [EX-DEV-09](https://github.com/AurelSto/local-ai-dev/issues/17) | Pass |
| [EX-DEV-10](https://github.com/AurelSto/local-ai-dev/issues/18) | Pass |
| [EX-DEV-11](https://github.com/AurelSto/local-ai-dev/issues/20) | Pass with Warning |
| [EX-DEV-12](https://github.com/AurelSto/local-ai-dev/issues/21) | Pass with Warning |

EX-DEV-01 through EX-DEV-08 represent historical outcomes.
EX-DEV-09 and EX-DEV-10 were executed on 2026-12-14,
covering ShellCheck and offline CI validation respectively.
EX-DEV-11 and EX-DEV-12 cover Gitleaks CI validation on 2026-12-26. Failed and partial executions remain part of the evidence. Historical acceptance criteria are not retroactively replaced by future thresholds.

## Recording results

Create a separate Test Execution linked to the applicable Test Cases. Record the environment, prerequisites, procedure, expected and actual results, execution date, outcome, evidence confidence and limitations. Distinguish inspected evidence from historical reports and functional correctness from performance acceptance.

Keep raw logs, private prompts, credentials and sensitive evidence outside the public repository. Publish sanitized findings only, following [SECURITY.md](SECURITY.md).

Outstanding verification includes independent clean installation, repeated benchmark statistics, and broader functional and privacy coverage. Concurrent AnythingLLM and IDE performance remains unvalidated.

Offline CI validation passed all 25 reported local checks
and all six steps of the initial GitHub Actions execution.
See [CI run 49310296392](https://github.com/AurelSto/local-ai-dev/actions/runs/49310296392).

Pull request and manual workflow triggers, negative-path
testing and application-specific configuration semantics
remain unverified.
