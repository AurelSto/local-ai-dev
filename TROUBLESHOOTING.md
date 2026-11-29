# Troubleshooting

Practical troubleshooting guidance for the local AI
development environment.

This guide focuses on observed installation, inference,
configuration and integration issues rather than
repeating the complete installation procedure.

For detailed configuration instructions, refer to
[INSTALLATION.md](INSTALLATION.md).

For performance measurements and engineering analysis,
refer to [BENCHMARKS.md](BENCHMARKS.md).

---

## 1. Quick Diagnostics

Before changing any configuration, establish the
current system state.

Run the centralized validation script from the
repository root:

```bash
./scripts/validate.sh
```

The validator reports successful checks, warnings
and failures.

Warnings require review but do not necessarily
indicate a broken installation.

Useful diagnostic commands:

| Command | Purpose |
|---|---|
| `systemctl is-active ollama` | Check inference service |
| `ollama list` | List installed models |
| `ollama ps` | Inspect resident models |
| `free -h` | Inspect memory availability |
| `vmstat 1 10` | Monitor resource activity |
| `cat /proc/pressure/memory` | Inspect memory pressure |
| `code --list-extensions --show-versions` | Inspect IDE extensions |
| `docker ps` | Inspect container status |
| `git status --short` | Inspect repository state |

Inspect recent Ollama service logs:

```bash
journalctl -u ollama -n 100 --no-pager
```

Prefer read-only diagnostics before restarting
services, reinstalling software or changing
system-wide settings.

---

## 2. Ollama and Model Issues

### Ollama API Unavailable

**Symptom:** Continue cannot communicate with Ollama,
or inference requests fail with connection errors.

**Possible cause:** The service is stopped or the
configured API endpoint is incorrect.

```bash
systemctl is-active ollama
curl -fsS http://127.0.0.1:11434/api/version
ss -ltn 'sport = :11434'
```

Verify the endpoint in the Continue configuration.

If the service is stopped, inspect its journal
before attempting to start it:

```bash
sudo systemctl start ollama
```

Starting or restarting a shared Ollama service
can affect other applications.

### Optimized Model Not Found

**Symptom:** Continue reports that a configured
model does not exist.

Check the registered models:

```bash
ollama list
ollama show local-coder:7b --parameters
ollama show local-coder:1.5b --parameters
```

Expected optimized parameters:

| Model | Threads | Context |
|---|---:|---:|
| local-coder:7b | 4 | 4096 |
| local-coder:1.5b | 2 | 2048 |

If the optimized models are missing, review and run:

```bash
./scripts/setup-models.sh
```

This operation may download model data and recreate
the optimized model aliases.

### Models Do Not Remain Loaded Together

**Symptom:** Switching between coding and autocomplete
causes repeated model loading.

Inspect model residency and service configuration:

```bash
ollama ps
systemctl show ollama --property=Environment
```

The validated configuration permits two resident
models with one parallel request per model.

Review the model residency and service configuration
sections in [ARCHITECTURE.md](ARCHITECTURE.md).

Do not increase model residency limits without
evaluating available memory.

---

## 3. Performance and Resource Issues

### Slow Concurrent Autocomplete

**Symptom:** Autocomplete becomes extremely slow while
the coding model generates a response.

**Confirmed cause in the tested baseline:** CPU
oversubscription caused by two models requesting
six inference threads each on a six-core processor.

Use the optimized four-thread coding model and
two-thread autocomplete model.

Monitor system activity:

```bash
vmstat 1 10
```

Inspect the runnable task count, CPU utilization,
I/O wait and swap activity.

For controlled reproduction, run:

```bash
./benchmarks/concurrent-inference.sh compare
```

Close the IDE and confirm that no unrelated inference
workloads are running before starting the benchmark.

The benchmark creates substantial CPU and memory
load and may affect other inference clients.

Observed automated results:

| Metric | Baseline | Optimized |
|---|---:|---:|
| Coding throughput | 3.27 t/s | 6.24 t/s |
| Autocomplete API duration | 46.06 s | 2.08 s |

These measurements are specific to the tested
hardware and workload.

### Slow First Response

**Symptom:** The first inference request is
significantly slower than subsequent requests.

**Possible cause:** Cold model loading.

Check model residency:

```bash
ollama ps
```

Compare the API response's load duration with
its generation duration.

Allow the model to load before assessing warm
inference performance.

Increasing keep-alive durations reduces repeated
loading but retains model memory for longer.

### High Swap Allocation

**Symptom:** Swap remains allocated even when
available RAM appears sufficient.

Allocated swap alone does not demonstrate active
memory pressure.

```bash
free -h
vmstat 1 10
cat /proc/pressure/memory
```

Ignore the initial historical vmstat report when
assessing current interval activity.

Investigate sustained swap-in or swap-out activity,
persistent memory pressure and reduced available RAM.

Close unnecessary applications and avoid additional
resident models when memory becomes constrained.

Do not disable swap or clear filesystem caches
as a routine troubleshooting measure.

### Memory Remains Allocated After Inference

Ollama retains models according to their
configured keep-alive duration.

Inspect residency using:

```bash
ollama ps
```

Allow unused models to expire naturally.

If immediate unloading is necessary, and no client
is using the affected models:

```bash
ollama stop local-coder:7b
ollama stop local-coder:1.5b
```

Repeat the memory and residency checks afterward.

---

## 4. VS Code and Continue Issues

### Continue Configuration Not Applied

**Symptom:** Incorrect models, completion settings
or interaction profiles appear in the IDE.

Compare the active configuration with the
repository template:

```bash
diff -u config/continue/config.yaml \
    "$HOME/.continue/config.yaml"
```

Inspect differences before replacing the active file.

Preserve a backup of existing settings and follow
the configuration procedure in
[INSTALLATION.md](INSTALLATION.md).

Reload the VS Code window after configuration changes.

### Unwanted Model Reasoning

**Symptom:** Responses contain lengthy reasoning,
thinking markers or excessive generated content.

During the original evaluation, disabling thinking
for Qwen3 did not reliably eliminate reasoning output.

The validated configuration instead uses
Qwen2.5-Coder models.

Select the appropriate Continue profile:

- Programming Tutor for learning.
- Coding and Debugging for implementation.
- Autocomplete for inline suggestions.

Avoid increasing generation limits as a
workaround for unnecessarily verbose answers.

### Missing Autocomplete Suggestions

Verify that Continue is installed and enabled.

Check that autocomplete is enabled through the IDE
and that the configured model is local-coder:1.5b.

```bash
code --list-extensions --show-versions
ollama show local-coder:1.5b --parameters
```

Open a Python file and begin typing a simple
function or expression.

Wait for the inline suggestion and accept it
using Tab.

The presence of an autocomplete setting alone
does not prove functional completion behavior.

### Autocomplete Request Failures

Occasional HTTP 500 responses were observed during
the original cold autocomplete evaluation.

A definitive root cause was not established.

Inspect the Ollama journal and model residency.
Allow the model to warm up and repeat the operation.

Repeated failures require investigation rather than
being dismissed as normal behavior.

### Excessive IDE Resource Consumption

Check the running VS Code processes:

```bash
code --status
```

Close unnecessary editor windows and inspect
background extensions.

The validated configuration disables built-in
VS Code AI features while retaining Continue:

```json
{
    "chat.disableAIFeatures": true
}
```

This setting is part of the repository template.
Review application behavior after changes.

### Workspace Trust Warning

The validator warns when untrusted files are
configured to open without the expected prompt.

Review Workspace Trust in VS Code settings and
restore a more restrictive policy where appropriate.

The permissive setting is intentionally excluded
from the repository template.

Do not disable workspace security protections
merely to eliminate validation warnings.

---

## 5. Python Environment Issues

### Incorrect Python Interpreter

**Symptom:** Packages or Python versions differ
between terminal execution and the IDE.

From the Python learning workspace:

```bash
python3 --version
.venv/bin/python --version
.venv/bin/python -m pip --version
```

Use the VS Code command palette:

`Python: Select Interpreter`

Select the interpreter within the workspace's
`.venv` directory.

Using its explicit executable path avoids
ambiguity caused by shell activation state.

### Missing or Broken Virtual Environment

Use the repository setup script to create
a missing Python learning environment:

```bash
./scripts/setup-python.sh
```

The script preserves existing workspace content
and refuses to overwrite a broken virtual environment.

For a damaged environment, first preserve any
required dependency information and back up the
existing environment before rebuilding it.

Do not delete the complete learning workspace.

### Python Debugging Does Not Start

Confirm that the Python and Python Debugger
extensions are installed and enabled.

Select the correct interpreter, open a Python
file, add a breakpoint and start debugging.

Review the Python and debugger output channels
if execution fails.

---

## 6. Infrastructure and Connectivity

### AnythingLLM Cannot Reach Ollama

When AnythingLLM runs inside a Docker container,
its localhost address refers to the container,
not the host operating system.

The validated integration uses a configured
host gateway:

`http://host.docker.internal:11434`

Verify container status:

```bash
docker ps
docker logs --tail 100 anythingllm
```

Confirm that the configured host gateway resolves
inside the container and that network policy permits
access to the Ollama service.

Do not replace the shared service configuration
with a standalone localhost-only configuration
without considering existing container clients.

See [ARCHITECTURE.md](ARCHITECTURE.md).

### Competing Inference Workloads

AnythingLLM and Continue share the same
inference service and hardware resources.

Concurrent requests may compete for CPU time,
model residency and available memory.

Inspect active models:

```bash
ollama ps
```

Avoid simultaneous heavy workloads when consistent
IDE responsiveness is required.

Concurrent AnythingLLM and IDE inference was not
independently benchmarked.

### Network Exposure

Inspect listening sockets:

```bash
ss -ltn 'sport = :11434'
sudo ufw status verbose
```

Binding Ollama to all interfaces does not itself
provide authentication or access restrictions.

Review firewall rules, container connectivity,
VPN access and reverse proxy configuration.

Do not expose the unauthenticated Ollama API
directly to the public internet.

Local connectivity checks do not establish
whether the API is externally accessible.

---

## 7. Automation and Repository Issues

### Script Permission or Syntax Errors

Inspect script permissions and syntax:

```bash
ls -l scripts/
bash -n scripts/setup-models.sh
bash -n scripts/setup-python.sh
bash -n scripts/validate.sh
bash -n benchmarks/concurrent-inference.sh
```

Restore executable permissions where necessary:

```bash
chmod +x scripts/*.sh
chmod +x benchmarks/concurrent-inference.sh
```

Execute the scripts using Bash rather than
sourcing them into another shell.

### Model Setup Fails Partway Through

The model setup script stops when a required
operation fails.

Previously completed downloads or model creation
operations may remain in place.

Inspect the error output and registered models
before retrying.

The script does not provide transactional rollback.

### Validation Reports Warnings

The validator returns:

| Exit code | Meaning |
|---|---|
| 0 | No failed checks |
| 1 | One or more failed checks |

Review the reported warnings individually.

Configuration differences and extension version
changes may be intentional.

A successful validation result does not replace
functional IDE and application testing.

### Benchmark Results Missing

Inspect the generated results directory:

```bash
find benchmarks/results -maxdepth 2 -type f
```

The benchmark requires confirmation before
creating its results directory.

Inspect the execution output and available
artifacts if a benchmark terminates prematurely.

Generated results are intentionally excluded
from Git:

```bash
git check-ignore -v benchmarks/results/test.json
```

### Commands Suddenly Become Unavailable in Zsh

Zsh treats `path` as a special array linked
to the PATH environment variable.

Using `path` as an ordinary loop variable can
accidentally overwrite executable search paths.

Use descriptive names such as `file_to_check`
and run maintenance scripts in a separate
Bash process.

Inspect the current PATH:

```bash
echo "$PATH"
command -v git
```

If PATH was overwritten, recover the original
value from a known-good session or saved
configuration before continuing.

### GitHub Push Returns HTTP 403

**Symptom:** Reading the remote repository succeeds,
but pushing changes returns a permission error.

Verify the remote configuration privately. Remote URLs
may contain embedded credentials; do not publish raw
remote output. If a credential is embedded in a URL,
remove it securely and review possible exposure before
continuing.

```bash
git remote -v
git ls-remote --heads origin
```

Successful remote reads do not establish permission
to push changes.

For fine-grained Personal Access Tokens, verify
that the target repository is included and
Contents permission allows writing.

Update the existing token permissions where
appropriate rather than unnecessarily regenerating it.

Do not publish tokens or saved credential files.

### Git Credential Helper or Keyring Failure

**Symptom:** Git repeatedly requests authentication,
or credential retrieval fails in a desktop or SSH session.

Inspect the configured credential helper privately:

```bash
git config --show-origin --get-all credential.helper
```

Review the helper executable, desktop keyring state,
session D-Bus availability and repository-specific
credential configuration.

Do not print credential retrieval output, enable
authentication tracing in shared logs, or erase stored
credentials as an initial diagnostic action.

Do not fall back to plaintext credential storage merely
to bypass a keyring or session problem.

See [Git Credential Management](https://github.com/AurelSto/homelab/blob/main/docs/security/git-credential-management.md)
for controlled diagnostics, migration and recovery.

Credential retrieval after reboot must be validated
separately from an already unlocked desktop session.

### Recovery Principles

- Preserve working configurations before editing.
- Change one configuration variable at a time.
- Avoid unnecessary shared service restarts.
- Verify functionality after each change.
- Keep credentials and generated raw logs local.
- Record reproducible failures and their resolutions.

---

## Related Documentation

- [Repository Overview](README.md)
- [Architecture Overview](ARCHITECTURE.md)
- [Installation Guide](INSTALLATION.md)
- [Performance Benchmarks](BENCHMARKS.md)
- [Development Security Policy](SECURITY.md)
- [Changelog](CHANGELOG.md)
- [Shared AI Infrastructure](https://github.com/AurelSto/local-ai)
- [Git Credential Management](https://github.com/AurelSto/homelab/blob/main/docs/security/git-credential-management.md)
