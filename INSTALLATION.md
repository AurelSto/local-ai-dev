# Installation Guide

Install and validate a native Linux development environment using Ollama, Visual Studio Code, Continue and an isolated Python workspace. For design decisions see [ARCHITECTURE.md](ARCHITECTURE.md); for measured performance see [BENCHMARKS.md](BENCHMARKS.md).

## 1. Requirements and deployment choices

The reference workstation uses Ubuntu 26.04.1 LTS, x86-64, Intel Core i5-9500 (six cores and six threads), 32 GB installed RAM (approximately 30.25 GiB usable), 4 GiB swap and CPU inference without a dedicated GPU. Historical installation and benchmark results were obtained with 16 GB installed RAM (14.53 GiB usable). Six CPU cores, 16 GB RAM and at least 10 GB free storage are practical reference planning values, not universal minimum requirements. Allow additional headroom for other applications and model downloads.

Historical software versions: Ollama 0.40.14, VS Code 1.147.0, Continue 2.0.0, Python 3.14.4, Git 2.53.0 and pip 25.1.1. These are reference versions, not a dependency lock. Validate compatibility when using newer releases.

Choose either a standalone workstation with a loopback-only Ollama API or an existing shared inference service. Preserve existing models, service overrides and dependent application connectivity. This repository does not install a second inference service or automatically change firewall, Docker, kernel, CPU governor or swap settings.

Inspect resources and install missing prerequisites on Ubuntu:

```bash
cat /etc/os-release
uname -m
lscpu
nproc
free -h
swapon --show
df -h /
sudo apt update
sudo apt install curl wget ca-certificates git python3 python3-venv procps
python3 -c 'import venv; print("venv available")'
```

Check the model filesystem separately if it differs from the root filesystem. Internet access is needed for initial software and model downloads. Importing `venv` alone does not establish successful environment creation.

## 2. Repository setup

For a new checkout:

```bash
mkdir -p ~/projects
cd ~/projects
git clone https://github.com/AurelSto/local-ai-dev.git
cd local-ai-dev
```

For an existing checkout, review `git status --short` before updating. Run subsequent repository-relative commands from its root.

Configuration templates are under `config/ollama/`, `config/continue/` and `config/vscode/`. They are not activated by cloning. Review the scripts before running them; if executable permissions were lost, restore them with:

```bash
chmod +x scripts/setup-models.sh scripts/setup-python.sh scripts/validate.sh benchmarks/concurrent-inference.sh
```

## 3. Ollama installation and service configuration

Preserve an existing working installation. Check:

```bash
command -v ollama
ollama --version
systemctl --no-pager status ollama
curl -fsS http://127.0.0.1:11434/api/version
ollama list
ollama ps
```

For a new installation, consult [official Linux instructions](https://docs.ollama.com/linux). Download and inspect the installer before executing it:

```bash
curl -fL https://ollama.com/install.sh -o /tmp/ollama-install.sh
less /tmp/ollama-install.sh
sh /tmp/ollama-install.sh
```

The installer may request administrative privileges and create a service. If installed but inactive, start it with `sudo systemctl start ollama`. Inspect failures with `journalctl -u ollama -n 50 --no-pager`.

Installed models occupy disk space; resident models consume runtime memory. An empty `ollama ps` is normal when no models are loaded.

### Service overrides

Inspect existing configuration locally with `systemctl cat ollama --no-pager` and `systemctl show ollama -p Environment --no-pager`. Do not publish unreviewed environment values.

For a standalone installation, merge the following settings using `sudo systemctl edit ollama`:

```ini
[Service]
Environment="OLLAMA_HOST=127.0.0.1:11434"
Environment="OLLAMA_CONTEXT_LENGTH=4096"
Environment="OLLAMA_MAX_LOADED_MODELS=2"
Environment="OLLAMA_NUM_PARALLEL=1"
Environment="OLLAMA_KEEP_ALIVE=30m"
Environment="OLLAMA_NO_CLOUD=true"
```

The 30-minute default reflects the December 2026 shared service update; the historical default was five minutes. Request-level settings can override retention. The model count is a limit, not a guarantee of available memory. Model-specific context and thread settings are configured separately.

The shared reference deployment uses `OLLAMA_HOST=0.0.0.0` to support both host-local and container clients. Do not replace it with loopback without reviewing dependent applications. See [local-ai](https://github.com/AurelSto/local-ai) and [network security](https://github.com/AurelSto/homelab/blob/main/docs/security/network-security.md). The API itself is unauthenticated; avoid public exposure.

Only when service changes are required, schedule a suitable maintenance window and apply them:

```bash
sudo systemctl daemon-reload
sudo systemctl restart ollama
systemctl is-active ollama
curl -fsS http://127.0.0.1:11434/api/version
ss -ltn 'sport = :11434'
```

Restarting interrupts inference and unloads models. Recheck effective settings and dependent application connectivity. A local listening socket does not prove external isolation. Disabling Ollama cloud functionality does not prove that IDE extensions are offline.

## 4. Development models

| Role | Base model | Local alias | Threads | Context |
|---|---|---|---:|---:|
| Tutor and coding | `qwen2.5-coder:7b` | `local-coder:7b` | 4 | 4096 |
| Autocomplete | `qwen2.5-coder:1.5b` | `local-coder:1.5b` | 2 | 2048 |

The evaluated models used Q4_K_M quantization, approximately 4.68 GB and 986 MB of weights respectively. Upstream tags can change. Aliases share existing model layers and persist runtime parameters; they are not fine-tuned models. Four-plus-two threads were selected for six cores, not CPU affinity or exclusive core reservation.

Recommended setup:

```bash
./scripts/setup-models.sh
```

The script checks prerequisites and Modelfiles, requests confirmation, pulls base models, creates aliases and validates parameters. Allow approximately 5.7 GB for weights if both models are absent. Confirm the CLI targets the intended service, especially if `OLLAMA_HOST` is set in the shell. The script does not change the system service.

Manual alternative:

```bash
ollama pull qwen2.5-coder:7b
ollama pull qwen2.5-coder:1.5b
ollama create local-coder:7b -f config/ollama/Modelfile.coder-7b
ollama create local-coder:1.5b -f config/ollama/Modelfile.coder-1.5b
ollama list
ollama show local-coder:7b --parameters
ollama show local-coder:1.5b --parameters
```

Expect `num_thread 4` and `num_ctx 4096` for 7B, and `num_thread 2` and `num_ctx 2048` for 1.5B. Registered parameters do not independently establish effective runner configuration.

Optional residency check during an idle period:

```bash
for model in local-coder:7b local-coder:1.5b; do
    curl -fsS http://127.0.0.1:11434/api/generate \
        -H 'Content-Type: application/json' \
        -d "{\"model\":\"$model\",\"keep_alive\":\"5m\",\"stream\":false}"
done
ollama ps
free -h
```

Both aliases should be resident if resources permit. Historical reported resident sizes were approximately 5.1 GB and 1.1 GB, not total system memory consumption. The explicit five-minute retention in this check is independent of the service default. On different hardware, adjust Modelfiles, recreate aliases, update validation expectations and repeat relevant functional and performance checks.

## 5. Visual Studio Code and extensions

Preserve an existing compatible native installation. For a new x86-64 Debian/Ubuntu installation, consult [official Linux setup](https://code.visualstudio.com/docs/setup/linux):

```bash
wget -O /tmp/vscode.deb https://update.code.visualstudio.com/latest/linux-deb-x64/stable
sudo apt install /tmp/vscode.deb
code --version
```

Launch as the regular desktop user, not root. Install required extensions:

```bash
code --install-extension Continue.continue
code --install-extension ms-python.python
code --install-extension ms-python.debugpy
code --install-extension ms-python.vscode-pylance
code --install-extension ms-python.vscode-python-envs
code --list-extensions --show-versions
```

Compare with `config/vscode/extensions.txt`. Historical versions were Continue 2.0.0, Python 2026.10.0, debugpy 2026.6.0, Pylance 2026.4.1 and Python Environments 1.44.0. The commands install available versions; version-specific installation (for example `continue.continue@2.0.0`) is optional and subject to availability. Verify extensions are enabled in the intended workspace. Automatic updates were permitted in the reference environment.

### Apply configuration templates

Standard native Linux paths:

| Template | Active configuration |
|---|---|
| `config/vscode/settings.json` | `~/.config/Code/User/settings.json` |
| `config/continue/config.yaml` | `~/.continue/config.yaml` |

Snap, Flatpak, VSCodium, custom profiles and remote environments may use different paths and were not independently evaluated. Close VS Code before direct edits. For new configurations only:

```bash
mkdir -p ~/.config/Code/User ~/.continue
if [ ! -e "$HOME/.config/Code/User/settings.json" ] && [ ! -L "$HOME/.config/Code/User/settings.json" ]; then
    cp config/vscode/settings.json ~/.config/Code/User/settings.json
fi
if [ ! -e "$HOME/.continue/config.yaml" ] && [ ! -L "$HOME/.continue/config.yaml" ]; then
    cp config/continue/config.yaml ~/.continue/config.yaml
fi
```

For existing files, create private backups outside the repository and merge settings manually. Preserve unrelated preferences, providers and credentials. Inspect differences locally; do not publish raw settings.

```bash
python3 -m json.tool config/vscode/settings.json >/dev/null
diff -u config/vscode/settings.json ~/.config/Code/User/settings.json
diff -u config/continue/config.yaml ~/.continue/config.yaml
```

Differences can be intentional. The VS Code template reduces telemetry, experiments, animations, unnecessary file monitoring and search, disables automatic Git fetching and built-in AI, and expresses the intended Continue autocomplete setting. Exclusions such as `.venv`, `node_modules` and `__pycache__` do not affect Git tracking. Preserve workspace trust; third-party extension privacy requires separate review.

## 6. Continue profiles

All reference profiles use Ollama at `http://127.0.0.1:11434`.

| Profile | Alias | Roles | Context | Completion limit | Temperature |
|---|---|---|---:|---:|---:|
| Qwen Coder - Programming Tutor | `local-coder:7b` | Chat | 4096 | 768 | 0.3 |
| Qwen Coder - Coding and Debugging | `local-coder:7b` | Chat, edit, apply | 4096 | 1024 | 0.2 |
| Qwen Coder - Autocomplete | `local-coder:1.5b` | Autocomplete | 2048 | 128 | 0.1 |

The tutor encourages hints, explanations and exercises without immediately revealing solutions. Coding emphasizes concise analysis and preservation of behavior. Autocomplete uses a 750 ms debounce, maximum prompt size of 1024 tokens and Only my code enabled. Historical profile keep-alive settings were 300 seconds; inspect the actual template and active configuration rather than assuming the service's 30-minute default overrides them.

Restart VS Code or use **Developer: Reload Window**. Open Continue, verify both chat profiles and the dedicated autocomplete model, and enable inline autocomplete in its interface. The template's `continue.enableTabAutocomplete` key expresses intent; actual behavior must be checked. Historically autocomplete worked through the interface even though that key was absent from exported active settings.

Review Continue telemetry (anonymous telemetry was disabled in the reference environment), external context providers and integrations. Use chat and controlled editing; autonomous agent and complex tool workflows were not validated. Loopback in a remote extension host may refer to a different machine. Consult [Continue documentation](https://docs.continue.dev/) for version-specific configuration.

## 7. Python workspace

Keep personal development files separate from the public infrastructure repository. The default workspace is `~/projects/python-learning`, containing `.venv`, `lessons`, `exercises`, `projects`, `notes` and local Git metadata.

```bash
./scripts/setup-python.sh
# Or select a different workspace:
./scripts/setup-python.sh ~/projects/my-python-project
```

The script checks Python, Git and venv support, requests confirmation, creates missing workspace files and an isolated interpreter, validates pip, creates a sample program and initializes Git when appropriate. Existing files are preserved under normal single-user execution. It does not execute an existing verification program, upgrade pip, install project dependencies, commit or configure a remote.

Manual alternative for a new workspace:

```bash
mkdir -p ~/projects/python-learning
cd ~/projects/python-learning
mkdir -p lessons exercises projects notes
python3 -m venv .venv
git init -b main
```

Do not recreate an existing venv without reviewing dependencies. Create or review `.gitignore` to exclude `.venv/`, bytecode, test caches, environment files, private IDE settings and temporary files.

```bash
source .venv/bin/activate
python --version
python -m pip --version
command -v python
git check-ignore -v .venv/bin/python
deactivate
code ~/projects/python-learning
```

Use the appropriate activation script for other shells. Install project dependencies inside the venv, not with `sudo pip`. In VS Code select **Python: Select Interpreter**, then `.venv/bin/python` (full path if necessary).

Inspect the generated `lessons/hello_python.py` before running:

```bash
.venv/bin/python lessons/hello_python.py
```

Expect `Hello, Python learner!`, the installed Python version and the workspace interpreter path. Set a breakpoint inside `greet`, press F5, select the current Python file if prompted, inspect arguments and local variables, step with F10 and confirm completion. Review Git identity and staged files before any optional initial commit; no remote is required. See [Git privacy](https://github.com/AurelSto/homelab/blob/main/docs/security/git-privacy.md).

## 8. Installation and functional acceptance

From the infrastructure repository root:

```bash
./scripts/validate.sh
# Optional custom workspace:
./scripts/validate.sh ~/projects/my-python-project
```

The script checks system information, commands, versions, templates, local API availability, model parameters, residency, selected editor settings, Continue configuration, extensions, Python workspace and Git. It does not modify configuration, restart services or run inference. PASS means a condition was met; WARN requires review; FAIL indicates a required condition was not met. Exit 0 includes warnings; exit 1 indicates failure. Its strict JSON parser does not accept comments or trailing commas in active VS Code settings. Static checks do not prove extension activation, functional correctness, runner concurrency, network isolation or performance.

Perform functional checks in a disposable workspace:

1. Tutor: ask for a beginner explanation of Python for loops, one practical example and an exercise without its solution, under 150 words. Review accuracy and instruction compliance.
2. Coding: attach a file containing the defective function below and ask the coding profile to identify all functional defects and propose a correction without modifying the original.

```python
def calculate_average(numbers):
    total = 0
    for number in numbers:
        total = number
    return total / len(numbers)
```

Expected findings: the assignment overwrites the running total and empty input causes division by zero. Define empty input behavior explicitly. If returning zero is chosen, `[10, 20, 30]` should produce `20.0` and `[]` should produce `0`. Review and execute the correction; then request a controlled refactor using `sum()` and a docstring, and confirm behavior remains unchanged.

3. Autocomplete: type `def calculate_average(numbers):` and pause at the indented body. Review ghost text for relevance and syntax; accept a suitable suggestion with Tab. Try several contexts before concluding failure.
4. Concurrent IDE usage: during an idle inference period, start a tutor explanation of functions, arguments, return values and scope while typing Python. Observe chat completion, useful autocomplete and desktop responsiveness. Inspect `ollama ps`, `free -h`, `vmstat 1 10` and, if needed, `journalctl -u ollama -n 100 --no-pager`. The first vmstat row normally represents averages since startup.
5. Shared service: confirm existing models, applications and required API connectivity remain available; validate representative dependent application functionality after service changes.

Successful inference is not proof of correct generated code. Resolve required failures, review warnings and record deviations. Functional acceptance is separate from security and performance acceptance. Reusable test cases and historical executions are maintained in [repository issues](https://github.com/AurelSto/local-ai-dev/issues).

## 9. Optional performance validation

See [BENCHMARKS.md](BENCHMARKS.md) for measurements and acceptance criteria. The supplied benchmark uses base models with explicit request parameters, comparing six-plus-six threads with four-plus-two threads. It does not change persistent alias settings.

Review the script, ensure both base models are installed and two-model residency is allowed, pause Continue autocomplete and unrelated inference, and check memory and storage. The script requests confirmation, creates CPU load and may evict idle models.

```bash
./benchmarks/concurrent-inference.sh baseline
./benchmarks/concurrent-inference.sh optimized
# Or run both in baseline-first order:
./benchmarks/concurrent-inference.sh compare
```

Each run stores private request/response JSON, residency and memory snapshots, vmstat logs and metrics under git-ignored `benchmarks/results/`. API durations exclude editor debounce and rendering. Single runs and fixed order limit conclusions; overlapping HTTP requests alone do not prove simultaneous token generation. Review output correctness separately.

Afterward inspect `ollama ps`; if the base models are idle and no longer needed, use `ollama stop qwen2.5-coder:7b` and `ollama stop qwen2.5-coder:1.5b`. Resume paused clients and confirm dependent services work. Do not delete model weights or restart the service unnecessarily.

## 10. Maintenance, recovery and security

Review repository changes with `git fetch origin` and `git log --oneline HEAD..origin/main`; update a clean main checkout using `git pull --ff-only`. Merge updated templates deliberately. Follow supported software update mechanisms and revalidate affected functionality. Model pulls may change weights or metadata; rerun the model setup and parameter checks after intentional updates. Review Python dependencies with `python -m pip list` and `python -m pip check`; preserve dependency requirements before recreating a venv.

Back up active Continue and VS Code settings before replacing them. Preserve relevant systemd overrides separately. Restore compatible configurations and repeat affected validation after recovery. See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) and [homelab maintenance](https://github.com/AurelSto/homelab/blob/main/docs/operations/maintenance.md).

Keep raw logs, prompts, credentials, private endpoints, benchmark artifacts and personal workspace files out of public commits. Git ignore does not remove tracked secrets. Review generated code and shell commands before execution; maintain workspace trust. Use the shared [credential management](https://github.com/AurelSto/homelab/blob/main/docs/security/git-credential-management.md) and [secret scanning](https://github.com/AurelSto/homelab/blob/main/docs/security/secret-scanning.md) procedures before publication. See [SECURITY.md](SECURITY.md) for development-specific boundaries.

A clean installation on a separate system has not been independently validated. This guide describes the reference procedure, not a guarantee of compatibility with every hardware or software combination. Repeat relevant checks after significant changes rather than continuously benchmarking.
