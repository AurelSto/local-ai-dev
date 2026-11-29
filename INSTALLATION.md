# Installation Guide

This document describes how to install, configure and validate
the Local AI Development environment on a Linux workstation
using CPU-based local inference.

The environment combines Ollama, Visual Studio Code, Continue
and an isolated Python development workspace.

The configuration is designed to provide practical AI-assisted
software development without requiring a dedicated GPU or
external AI inference services.

For architectural details, see [ARCHITECTURE.md](ARCHITECTURE.md).

For performance measurements, see [BENCHMARKS.md](BENCHMARKS.md).

---

## 1. Installation Overview

The installation consists of the following components:

| Component | Responsibility |
|---|---|
| Ollama | Local model management and inference |
| Qwen2.5-Coder 7B | Programming assistance and tutoring |
| Qwen2.5-Coder 1.5B | Inline code completion |
| Visual Studio Code | Development environment |
| Continue | Local AI integration |
| Python | Programming and development runtime |
| Git | Version control |

### 1.1 Installation Workflow

```mermaid
flowchart TD
    A[Validate system requirements]
    B[Prepare Linux environment]
    C[Clone repository]
    D[Install or validate Ollama]
    E[Configure model residency]
    F[Install optimized models]
    G[Install Visual Studio Code]
    H[Install required extensions]
    I[Configure IDE and Continue]
    J[Create Python workspace]
    K[Validate installation]
    L[Validate IDE functionality]
    M[Optional performance benchmark]

    A --> B --> C --> D --> E --> F
    F --> G --> H --> I --> J --> K
    K --> L --> M
```

### 1.2 Supported Installation Scenarios

Two installation scenarios are supported by this guide.

#### Standalone workstation

Ollama is installed specifically for local AI-assisted
development.

The inference API can remain restricted to the local
loopback interface.

#### Existing local AI infrastructure

Ollama is already installed and may serve additional
applications such as document assistants or other
local AI interfaces.

In this scenario:

- Preserve the existing Ollama service.
- Preserve installed models.
- Review existing service configuration before changing it.
- Preserve connectivity required by existing applications.
- Avoid service interruptions during active inference.

The repository does not deploy a separate Ollama instance.

### 1.3 Installation Principles

The installation follows these principles:

- Native Linux execution.
- Local inference by default.
- Explicit model resource allocation.
- Minimal modification of existing infrastructure.
- Isolated Python dependencies.
- User confirmation before resource-intensive operations.
- Reproducible configuration templates.
- Validation before operational use.

---

## 2. Hardware and Software Requirements

### 2.1 Reference Hardware

The environment was developed and evaluated using the
following reference workstation:

| Component | Reference configuration |
|---|---|
| Processor | Intel Core i5-9500 |
| Physical CPU cores | 6 |
| Logical CPU threads | 6 |
| Installed RAM | 16 GB |
| Usable RAM | Approximately 14.53 GiB |
| Swap | 4 GiB |
| Dedicated GPU | None |
| Inference backend | CPU |
| Operating system | Ubuntu 26.04.1 LTS |
| Architecture | x86-64 |

This configuration represents the tested reference system,
not a universal minimum hardware requirement.

### 2.2 Recommended Resource Planning

| Resource | Recommendation |
|---|---|
| CPU | Six CPU cores or equivalent processing capacity |
| RAM | At least 16 GB for the reference dual-model workload |
| Storage | At least 10 GB free for models and installation headroom |
| Swap | A configured swap area appropriate for the system |
| GPU | Optional |
| Internet | Required for initial software and model downloads |

Additional memory may be required when running other
applications concurrently.

The available memory reported by the operating system is
more relevant than installed physical memory alone.

Swap should not be considered a substitute for sufficient
physical memory.

### 2.3 Reference Software Versions

| Component | Reference version |
|---|---|
| Ubuntu | 26.04.1 LTS |
| Ollama | 0.40.14 |
| Visual Studio Code | 1.147.0 |
| Continue | 2.0.0 |
| Python | 3.14.4 |
| Git | 2.53.0 |
| pip | 25.1.1 |

These versions describe the evaluated environment.

They are not strict installation requirements or a complete
dependency lock.

Newer versions may introduce changes in configuration
formats, model behavior or extension functionality.

### 2.4 Hardware Compatibility

The supplied model configurations allocate:

- Four CPU inference threads to the coding model.
- Two CPU inference threads to the autocomplete model.

This allocation was selected for a six-core processor.

Systems with fewer or more CPU cores should review the
configuration before installation.

Thread allocation does not establish CPU affinity or reserve
specific physical CPU cores.

---

## 3. System Preparation

### 3.1 Inspect the Operating System

```bash
cat /etc/os-release
uname -m
```

Confirm that the operating system and processor architecture
are compatible with the required software.

### 3.2 Inspect CPU Resources

```bash
lscpu
nproc
```

Review the number of available logical CPUs, physical cores
and threads per core.

### 3.3 Inspect Memory and Storage

```bash
free -h
swapon --show
df -h /
```

If Ollama stores models on a separate filesystem, inspect
the available storage on that filesystem as well.

Ensure sufficient resources are available before downloading
or loading the models.

### 3.4 Install Required System Packages

On Ubuntu and compatible Debian-based distributions:

```bash
sudo apt update

sudo apt install \
    curl \
    wget \
    ca-certificates \
    git \
    python3 \
    python3-venv \
    procps
```

Existing installations do not need to reinstall packages
that are already available.

Package names may differ on other Linux distributions.

### 3.5 Validate Required Commands

```bash
python3 --version
git --version
curl --version
vmstat --version
```

Validate Python virtual environment support:

```bash
python3 -c 'import venv; print("venv available")'
```

Importing the venv module does not guarantee that virtual
environment creation will succeed. The Python setup script
performs additional validation.

### 3.6 System Configuration Boundaries

This repository does not automatically modify:

- Kernel parameters.
- CPU frequency governors.
- CPU scheduling policies.
- Swap size.
- System swappiness.
- Firewall rules.
- Docker configuration.
- Existing system services.

System-level tuning should be performed only after
identifying a measurable resource bottleneck.

---

## 4. Repository Setup

### 4.1 Clone the Repository

```bash
mkdir -p ~/projects

cd ~/projects

git clone https://github.com/AurelSto/local-ai-dev.git

cd local-ai-dev
```

If the repository already exists locally, use the existing
working directory instead of cloning it again.

Review local changes before updating an existing checkout.

### 4.2 Repository Structure

```text
local-ai-dev/
├── README.md
├── ARCHITECTURE.md
├── INSTALLATION.md
├── BENCHMARKS.md
├── TROUBLESHOOTING.md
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
├── benchmarks/
│   └── concurrent-inference.sh
└── .gitignore
```

### 4.3 Script Permissions

Verify that the supplied scripts are executable:

```bash
ls -l scripts/
ls -l benchmarks/concurrent-inference.sh
```

If executable permissions were not preserved:

```bash
chmod +x scripts/setup-models.sh
chmod +x scripts/setup-python.sh
chmod +x scripts/validate.sh
chmod +x benchmarks/concurrent-inference.sh
```

### 4.4 Configuration Templates

Files under the config directory are reference templates.

They are not automatically activated by cloning the
repository.

Review each template before applying it to an existing
application configuration.

Do not overwrite existing application settings without
creating an appropriate backup.

---

## 5. Ollama Installation

### 5.1 Check for an Existing Installation

```bash
command -v ollama
ollama --version
```

If Ollama is already installed and accessible, preserve
the existing installation.

For an existing shared inference service, also review
the relevant infrastructure documentation.

### 5.2 Install Ollama

For a new installation, consult the official Linux
installation documentation:

https://docs.ollama.com/linux

The standard installation method uses the official
installation script.

For inspection before execution:

```bash
curl -fL https://ollama.com/install.sh \
    -o /tmp/ollama-install.sh

less /tmp/ollama-install.sh
```

After reviewing the installation script:

```bash
sh /tmp/ollama-install.sh
```

The installation may request administrative privileges
and create a system service.

Do not execute the installation procedure unnecessarily
on an existing operational Ollama deployment.

### 5.3 Validate the Ollama Service

For a native systemd-based installation:

```bash
systemctl --no-pager status ollama
```

If the service is installed but inactive:

```bash
sudo systemctl start ollama
```

Inspect recent service logs if necessary:

```bash
journalctl -u ollama -n 50 --no-pager
```

### 5.4 Validate Local API Connectivity

```bash
curl -fsS http://127.0.0.1:11434/api/version
```

The API should return a JSON response containing the
installed Ollama server version.

### 5.5 Inspect Installed Models

```bash
ollama list
```

Inspect currently resident models:

```bash
ollama ps
```

An empty residency list is acceptable when no inference
requests are active.

Model installation and model residency are separate states.

Installed models are stored on disk.

Resident models consume runtime memory.

Do not delete existing models as part of this installation.

---

## 6. Ollama Service Configuration

### 6.1 Configuration Objectives

The reference environment requires Ollama to support:

- Two simultaneously resident models.
- Independent inference runners.
- One parallel request slot per model.
- Controlled model retention.
- Explicit context lengths.
- Local-only model usage.

The model-specific CPU thread allocation is configured
separately through the supplied Modelfiles.

### 6.2 Inspect Existing Service Configuration

```bash
systemctl cat ollama --no-pager
```

Inspect effective service environment variables:

```bash
systemctl show ollama \
    --property=Environment \
    --no-pager
```

The output may contain environment-specific configuration.

Do not publish unreviewed service environment variables
or private infrastructure details.

### 6.3 Reference Standalone Configuration

For a standalone workstation using a native systemd
installation, the following settings represent the
reference configuration:

```ini
[Service]
Environment="OLLAMA_HOST=127.0.0.1:11434"
Environment="OLLAMA_CONTEXT_LENGTH=4096"
Environment="OLLAMA_MAX_LOADED_MODELS=2"
Environment="OLLAMA_NUM_PARALLEL=1"
Environment="OLLAMA_KEEP_ALIVE=5m"
Environment="OLLAMA_NO_CLOUD=true"
```

| Setting | Purpose |
|---|---|
| OLLAMA_HOST | API listening address |
| OLLAMA_CONTEXT_LENGTH | Default context length |
| OLLAMA_MAX_LOADED_MODELS | Maximum resident model count |
| OLLAMA_NUM_PARALLEL | Parallel request slots per model |
| OLLAMA_KEEP_ALIVE | Default model retention duration |
| OLLAMA_NO_CLOUD | Disable Ollama cloud functionality |

The model residency limit does not guarantee that two
models can fit into available memory.

Model-level parameters and request options may override
applicable service defaults.

Disabling Ollama cloud functionality does not independently
prove that all installed IDE extensions operate offline.

### 6.4 Existing Shared Ollama Infrastructure

If Ollama is already shared with containerized applications,
the loopback-only listening configuration may prevent
those applications from connecting.

Preserve the existing listening address and network
connectivity unless a deliberate infrastructure change
has been planned.

The following repositories have separate responsibilities:

- [local-ai](https://github.com/AurelSto/local-ai):
  shared local AI infrastructure.
- [homelab](https://github.com/AurelSto/homelab):
  broader infrastructure and service integration.

This repository owns development-specific model templates
and IDE configuration.

It does not replace shared infrastructure configuration.

### 6.5 Apply Service Overrides When Required

For a new standalone deployment, service overrides can
be managed using:

```bash
sudo systemctl edit ollama
```

Review and merge any existing overrides.

Do not replace unrelated settings.

Only apply changes when required by the installation.

After saving the configuration:

```bash
sudo systemctl daemon-reload

sudo systemctl restart ollama
```

Restarting Ollama interrupts active inference requests
and removes currently resident models from memory.

For shared infrastructure, schedule the restart during
an appropriate maintenance window.

### 6.6 Validate Effective Configuration

```bash
systemctl is-active ollama

systemctl show ollama \
    --property=Environment \
    --no-pager

curl -fsS http://127.0.0.1:11434/api/version
```

Review the effective environment and confirm that the
service is operational.

For shared deployments, also validate connectivity from
existing dependent applications.

Do not continue until required connectivity has been
confirmed.

### 6.7 Network Security

For standalone use, restrict the Ollama API to the
loopback interface where possible.

For shared deployments requiring access from other
network namespaces or machines:

- Review the actual listening address.
- Restrict access using appropriate network controls.
- Permit only required clients.
- Avoid unrestricted public API exposure.
- Review reverse proxy and remote access configuration.

Inspect the listening socket:

```bash
ss -ltn 'sport = :11434'
```

A listening socket confirms the local binding state.

It does not independently establish external reachability
or the effectiveness of firewall restrictions.

---

## 7. Optimized Model Installation

### 7.1 Model Selection

The reference configuration uses two models from the
Qwen2.5-Coder family.

| Responsibility | Base model | Optimized model |
|---|---|---|
| Programming tutor | qwen2.5-coder:7b | local-coder:7b |
| Coding and debugging | qwen2.5-coder:7b | local-coder:7b |
| Inline autocomplete | qwen2.5-coder:1.5b | local-coder:1.5b |

The programming tutor and coding assistant share the same
underlying model.

Their behavior is differentiated through separate Continue
profiles and system prompts.

The autocomplete model runs independently and uses a
smaller context window and resource allocation.

### 7.2 Reference Model Configuration

| Parameter | Coding model | Autocomplete model |
|---|---:|---:|
| Parameters | 7B | 1.5B |
| Reference quantization | Q4_K_M | Q4_K_M |
| CPU threads | 4 | 2 |
| Context length | 4096 | 2048 |
| Approximate model weights | 4.68 GB | 986 MB |

The quantization and model sizes describe the evaluated
model versions.

Upstream model tags may change over time.

The repository does not distribute model weights.

### 7.3 Automated Model Setup

The recommended installation method uses the supplied
model setup script.

From the repository root:

```bash
./scripts/setup-models.sh
```

The script:

1. Validates Ollama availability.
2. Checks the required Modelfiles.
3. Requests confirmation.
4. Downloads or updates the base models.
5. Creates the optimized model aliases.
6. Validates registered model parameters.
7. Displays the installed models.

Approximately 5.7 GB of model weights may be required
if neither base model is already installed.

The actual download size depends on existing model layers
and the current upstream model versions.

The script does not modify the Ollama system service.

Review the script before execution on a shared inference
server.

The Ollama CLI must target the intended local service.
Check any existing OLLAMA_HOST environment variable before
running the setup script.

### 7.4 Manual Model Installation

The automated setup can also be performed manually.

Download the base models:

```bash
ollama pull qwen2.5-coder:7b

ollama pull qwen2.5-coder:1.5b
```

Create the optimized coding model:

```bash
ollama create local-coder:7b \
    -f config/ollama/Modelfile.coder-7b
```

Create the optimized autocomplete model:

```bash
ollama create local-coder:1.5b \
    -f config/ollama/Modelfile.coder-1.5b
```

The optimized models reference existing model layers.

They do not require an independent full copy of each
model's weights under normal Ollama layer management.

These aliases do not represent fine-tuned models.

They contain model-specific runtime configuration.

### 7.5 Persistent Model Parameters

Coding model configuration:

```text
FROM qwen2.5-coder:7b

PARAMETER num_thread 4
PARAMETER num_ctx 4096
```

Autocomplete model configuration:

```text
FROM qwen2.5-coder:1.5b

PARAMETER num_thread 2
PARAMETER num_ctx 2048
```

Persisting these parameters in Modelfiles avoids requiring
every client to provide the same thread allocation with
each inference request.

Clients may still override applicable model parameters.

### 7.6 Validate Installed Models

```bash
ollama list
```

Inspect the registered coding model parameters:

```bash
ollama show local-coder:7b --parameters
```

Expected parameters:

```text
num_ctx       4096
num_thread    4
```

Inspect the autocomplete model:

```bash
ollama show local-coder:1.5b --parameters
```

Expected parameters:

```text
num_ctx       2048
num_thread    2
```

The ordering and formatting of the displayed parameters
may differ between Ollama versions.

Registered parameters alone do not establish the effective
runtime configuration of an active inference runner.

### 7.7 Optional Dual-Model Residency Validation

Perform this validation only when the inference service
is not processing other important workloads.

Preload the coding model:

```bash
curl -fsS http://127.0.0.1:11434/api/generate \
    -H 'Content-Type: application/json' \
    -d '{
        "model": "local-coder:7b",
        "keep_alive": "5m",
        "stream": false
    }'
```

Preload the autocomplete model:

```bash
curl -fsS http://127.0.0.1:11434/api/generate \
    -H 'Content-Type: application/json' \
    -d '{
        "model": "local-coder:1.5b",
        "keep_alive": "5m",
        "stream": false
    }'
```

Inspect model residency:

```bash
ollama ps

free -h
```

Both optimized models should appear in the residency list
if sufficient memory is available and the service permits
two simultaneously resident models.

On the reference system, the approximate resident model
sizes were:

| Model | Observed size |
|---|---:|
| local-coder:7b | 5.1 GB |
| local-coder:1.5b | 1.1 GB |

The reported model sizes are not a complete measurement
of all system memory consumption.

### 7.8 Resource Allocation Adjustments

The supplied four-plus-two thread configuration was
selected for the reference six-core processor.

For different hardware:

1. Inspect the available CPU resources.
2. Review both Modelfiles.
3. Adjust thread allocation where required.
4. Recreate the optimized model aliases.
5. Repeat functional validation.
6. Repeat concurrent inference benchmarks.

Avoid assuming that additional inference threads always
produce better application performance.

Concurrent workloads can cause CPU scheduling contention
when their combined resource requirements exceed the
available processing capacity.

See [BENCHMARKS.md](BENCHMARKS.md) for the measured
effects on the reference workstation.

---

## 8. Visual Studio Code Installation

### 8.1 Check Existing Installation

```bash
command -v code

code --version
```

An existing compatible native Visual Studio Code
installation can be preserved.

The reference installation used the native Linux
desktop application.

### 8.2 Install Visual Studio Code

Consult the official documentation:

https://code.visualstudio.com/docs/setup/linux

For an x86-64 Ubuntu or Debian workstation, download
the official Debian package:

```bash
wget -O /tmp/vscode.deb \
    "https://update.code.visualstudio.com/latest/linux-deb-x64/stable"
```

Install the downloaded package:

```bash
sudo apt install /tmp/vscode.deb
```

Use the appropriate package for other architectures
or Linux distributions.

This command installs the current stable version rather
than the historical reference version.

### 8.3 Validate the Installation

```bash
code --version
```

The evaluated reference environment used:

```text
Version: 1.147.0
Architecture: x64
```

Newer versions should be validated against the supplied
configuration templates.

### 8.4 Initial Application Startup

Start Visual Studio Code:

```bash
code
```

Allow the application to complete its initial startup
before installing extensions or applying configuration.

The application should be launched using the regular
desktop user account rather than the root account.

### 8.5 Native Installation Boundaries

The supplied configuration paths assume the standard
native Visual Studio Code installation on Linux.

Alternative installations may use different locations:

- Snap packages.
- Flatpak packages.
- VSCodium.
- Remote development environments.
- Portable installations.
- Custom user-data directories.
- Alternative VS Code profiles.

These installation variants were not independently
evaluated.

Adjust configuration locations and validation procedures
where necessary.

---

## 9. Required Extensions

### 9.1 Extension Inventory

The following extensions were installed in the reference
environment:

| Extension ID | Reference version | Responsibility |
|---|---|---|
| continue.continue | 2.0.0 | Local AI integration |
| ms-python.python | 2026.10.0 | Python language support |
| ms-python.debugpy | 2026.6.0 | Python debugging |
| ms-python.vscode-pylance | 2026.4.1 | Python language analysis |
| ms-python.vscode-python-envs | 1.44.0 | Python environment management |

The extension inventory is maintained in:

```text
config/vscode/extensions.txt
```

These versions describe the reference environment and
are not a complete dependency lock.

Extensions installed as dependencies may also be present.

### 9.2 Install the Required Extensions

Install Continue:

```bash
code --install-extension Continue.continue
```

Install Python development support:

```bash
code --install-extension ms-python.python

code --install-extension ms-python.debugpy

code --install-extension ms-python.vscode-pylance

code --install-extension ms-python.vscode-python-envs
```

These commands install available extension versions
rather than requiring the historical reference versions.

### 9.3 Optional Reference Version Installation

Visual Studio Code supports specifying extension versions
through its command-line interface.

For example:

```bash
code --install-extension continue.continue@2.0.0
```

Reference versions may no longer be available or compatible
with newer Visual Studio Code releases.

Use version-specific installation only when needed for
controlled reproduction or compatibility investigation.

### 9.4 Verify Installed Extensions

```bash
code --list-extensions --show-versions
```

Compare the installed versions with:

```bash
cat config/vscode/extensions.txt
```

The centralized validation script reports version
differences as warnings.

Missing required extensions are reported as failures.

### 9.5 Verify Extension Activation

An installed extension is not necessarily enabled.

Open the Visual Studio Code Extensions view and verify
that the required extensions are enabled for the
intended workspace.

In particular, verify:

- Continue is enabled.
- Python support is enabled.
- Python debugging support is available.
- Pylance is enabled.
- Python environment management is available.

Workspace-specific extension settings may override
global application behavior.

### 9.6 Extension Update Policy

The reference environment permits automatic extension
updates.

This provides access to maintenance releases and
compatibility improvements.

It also means that extension versions may diverge from
the recorded reference inventory.

After significant updates, repeat:

- Configuration validation.
- Continue chat validation.
- Inline autocomplete validation.
- Python interpreter validation.
- Python debugging validation.

If behavior changes following an update, review the
extension release notes and configuration compatibility.

---

## 10. Visual Studio Code Configuration

### 10.1 Configuration Template

The repository contains a reference settings file:

```text
config/vscode/settings.json
```

For the standard native Linux installation, the default
user settings location is:

```text
~/.config/Code/User/settings.json
```

Custom profiles and user-data directories may use
different locations.

### 10.2 Configuration Objectives

The supplied settings focus on:

- Reduced telemetry.
- Disabled application experiments.
- Reduced unnecessary editor animations.
- Reduced file monitoring for generated directories.
- Reduced search indexing scope.
- Disabled automatic Git fetching.
- Disabled built-in VS Code AI functionality.
- Explicit Continue autocomplete configuration.

The settings represent operational preferences rather
than a universally optimal VS Code configuration.

### 10.3 Inspect Existing Settings

```bash
cat ~/.config/Code/User/settings.json
```

Review existing configuration locally before applying
the repository template.

User settings may contain private configuration,
service endpoints or extension credentials.

Do not publish unreviewed settings files.

### 10.4 Back Up Existing Configuration

Close Visual Studio Code before making direct changes
to its user settings file.

Create the configuration directory if necessary:

```bash
mkdir -p ~/.config/Code/User
```

If a settings file already exists:

```bash
if [ -f "$HOME/.config/Code/User/settings.json" ]; then
    cp -p \
        "$HOME/.config/Code/User/settings.json" \
        "$HOME/.config/Code/User/settings.json.backup.$(date +%Y%m%d-%H%M%S)"
fi
```

Store the backup outside the public repository.

### 10.5 Apply the Reference Configuration

For a new installation without custom user settings:

```bash
if [ ! -e "$HOME/.config/Code/User/settings.json" ] &&
   [ ! -L "$HOME/.config/Code/User/settings.json" ]; then

    cp config/vscode/settings.json \
        "$HOME/.config/Code/User/settings.json"
else
    echo "Existing settings detected. Merge manually."
fi
```

For an existing installation, merge the required
settings manually.

Do not replace unrelated user preferences or credentials.

The Visual Studio Code settings editor supports JSON
with comments. The supplied repository template uses
strict JSON.

### 10.6 Telemetry and Experiments

The template includes:

```json
{
    "telemetry.telemetryLevel": "off",
    "workbench.enableExperiments": false,
    "telemetry.feedback.enabled": false
}
```

These settings reduce relevant Visual Studio Code
telemetry and experimentation functionality.

They do not independently control data collection by
third-party extensions.

Review extension-specific privacy settings separately.

### 10.7 Disable Built-In AI Functionality

The configuration includes:

```json
{
    "chat.disableAIFeatures": true
}
```

The reference environment uses Continue as its
dedicated AI development interface.

Disabling built-in AI functionality reduces overlapping
AI features.

Restart Visual Studio Code after applying the setting.

The reference investigation confirmed that the previously
observed built-in Copilot runtime process was no longer
present after applying the setting and restarting the IDE.

A controlled memory-saving measurement was not performed.

### 10.8 File Monitoring and Search Optimization

The reference settings exclude selected generated and
dependency directories from file monitoring and search.

Examples include:

```text
node_modules/
.venv/
__pycache__/
.git/objects/
```

These directories may contain large numbers of files
that do not require continuous monitoring during normal
development.

The exclusions do not change Git tracking behavior.

Review them if a project requires monitoring or searching
within these directories.

### 10.9 Workspace Trust

The public configuration template intentionally does not
include an override that automatically opens untrusted
files.

Preserve appropriate VS Code workspace trust controls.

Only grant workspace trust to projects whose contents
and execution behavior are understood.

Local AI inference does not remove the security risks
associated with untrusted source code, extensions or
development tasks.

### 10.10 Validate the Configuration

Validate the repository template:

```bash
python3 -m json.tool config/vscode/settings.json \
    > /dev/null
```

Compare the template with the active user settings:

```bash
diff -u \
    config/vscode/settings.json \
    ~/.config/Code/User/settings.json
```

Differences may be intentional.

A zero exit status from diff indicates identical files.

An exit status of one indicates different file contents.

The centralized validation script checks selected
configuration values instead of requiring identical
VS Code settings.

Its JSON parser does not support comments or trailing
commas in the active settings file.

---

## 11. Continue Configuration

### 11.1 Configuration Location

The supplied Continue configuration template is located at:

```text
config/continue/config.yaml
```

The evaluated local Continue configuration was stored at:

```text
~/.continue/config.yaml
```

Configuration discovery may differ between Continue
versions and deployment modes.

Consult the official Continue documentation when required:

https://docs.continue.dev/

### 11.2 Configuration Architecture

The configuration exposes three development profiles.

```mermaid
flowchart LR
    A[Visual Studio Code]
    B[Continue]

    C[Programming Tutor]
    D[Coding and Debugging]
    E[Autocomplete]

    F[local-coder:7b]
    G[local-coder:1.5b]

    H[Local Ollama API]

    A --> B

    B --> C
    B --> D
    B --> E

    C --> F
    D --> F
    E --> G

    F --> H
    G --> H
```

The programming tutor and coding assistant use different
system prompts but share the same underlying coding model.

The autocomplete profile uses a dedicated smaller model.

### 11.3 Back Up Existing Continue Configuration

Create the local configuration directory if required:

```bash
mkdir -p ~/.continue
```

Back up an existing configuration:

```bash
if [ -f "$HOME/.continue/config.yaml" ]; then
    cp -p \
        "$HOME/.continue/config.yaml" \
        "$HOME/.continue/config.yaml.backup.$(date +%Y%m%d-%H%M%S)"
fi
```

Existing Continue configurations may contain private
providers, credentials or service endpoints.

Do not include such settings in a public repository.

### 11.4 Apply the Reference Configuration

For a new local configuration:

```bash
if [ ! -e "$HOME/.continue/config.yaml" ] &&
   [ ! -L "$HOME/.continue/config.yaml" ]; then

    cp config/continue/config.yaml \
        "$HOME/.continue/config.yaml"
else
    echo "Existing Continue configuration detected."
    echo "Review and merge the reference configuration manually."
fi
```

If deliberately replacing an existing configuration,
create a backup first and review all differences.

Do not remove unrelated provider configuration without
understanding its purpose.

### 11.5 Programming Tutor Profile

| Property | Configuration |
|---|---|
| Name | Qwen Coder - Programming Tutor |
| Provider | Ollama |
| Model | local-coder:7b |
| Role | Chat |
| Context length | 4096 |
| Maximum completion tokens | 768 |
| Temperature | 0.3 |
| Keep-alive setting | 300 seconds |

This profile is intended for:

- Programming explanations.
- Guided learning.
- Beginner-oriented examples.
- Exercise generation.
- Conceptual questions.
- Incremental problem solving.

The system prompt encourages explanations and hints
rather than immediately providing complete solutions.

Model behavior remains probabilistic.

The system prompt cannot guarantee instructional
correctness or compliance with every request.

### 11.6 Coding and Debugging Profile

| Property | Configuration |
|---|---|
| Name | Qwen Coder - Coding and Debugging |
| Provider | Ollama |
| Model | local-coder:7b |
| Roles | Chat, edit, apply |
| Context length | 4096 |
| Maximum completion tokens | 1024 |
| Temperature | 0.2 |
| Keep-alive setting | 300 seconds |

This profile is intended for:

- Functional bug investigation.
- Code explanation.
- Code review.
- Refactoring.
- Proposed implementation changes.
- Small development tasks.

The system prompt emphasizes concise explanations,
functional correctness and preservation of existing
behavior.

Review generated changes before accepting or executing
them.

### 11.7 Autocomplete Profile

| Property | Configuration |
|---|---|
| Name | Qwen Coder - Autocomplete |
| Provider | Ollama |
| Model | local-coder:1.5b |
| Role | Autocomplete |
| Context length | 2048 |
| Maximum completion tokens | 128 |
| Temperature | 0.1 |
| Keep-alive setting | 300 seconds |
| Debounce delay | 750 milliseconds |
| Maximum prompt tokens | 1024 |
| Only my code | Enabled |

Autocomplete uses a smaller model to reduce interactive
completion latency.

Its resource allocation is optimized for operation
alongside the larger coding model.

The debounce delay reduces unnecessary requests during
continuous typing.

Autocomplete response time depends on model residency,
prompt size, generation length and competing system
workloads.

### 11.8 Local API Configuration

All three profiles reference the same local inference API:

```text
http://127.0.0.1:11434
```

Each profile uses the Ollama provider and the configured
local model alias.

Validate the API before starting Continue:

```bash
curl -fsS http://127.0.0.1:11434/api/version
```

For remote development environments, the loopback address
may refer to a different machine or network namespace.

Remote inference connectivity requires separate
configuration and security review.

### 11.9 Reload Continue Configuration

Open Visual Studio Code.

If the configuration was changed while the application
was running, reload the window or restart the application.

Using the Command Palette:

```text
Developer: Reload Window
```

Open the Continue interface.

Verify that the programming tutor and coding profiles
are available for chat.

Verify that the dedicated autocomplete model is
configured.

Configuration loading and model selection interfaces
may differ between Continue versions.

### 11.10 Enable Inline Autocomplete

Open Continue settings and enable inline autocomplete
or tab autocomplete.

The public VS Code settings template also contains:

```json
{
    "continue.enableTabAutocomplete": true
}
```

This explicit setting expresses the intended configuration.

Its effectiveness must be verified against the installed
Continue version.

The evaluated reference environment had working inline
autocomplete enabled through the Continue interface.

The explicit VS Code setting was not present in the
exported active settings file.

Functional IDE validation is therefore required instead
of relying exclusively on this settings key.

### 11.11 Continue Privacy Configuration

Review Continue's telemetry and privacy settings.

The reference environment had anonymous telemetry
disabled through the application interface.

Use local Ollama models for the configured development
profiles.

Review any additional providers, integrations or
features before enabling them.

In particular:

- Avoid adding unnecessary cloud model providers.
- Review external context providers.
- Review extension authentication requirements.
- Avoid exposing private source code to external services.

Local model configuration alone does not establish
that every extension operation is network-isolated.

### 11.12 Recommended Interaction Mode

Use the chat interaction mode for the reference
seven-billion-parameter coding model.

The reference evaluation focused on:

- Chat-based programming assistance.
- Code explanation.
- Attached-file analysis.
- Controlled editing.
- Inline autocomplete.

Autonomous agent workflows and complex tool use were
not validated.

The configured model should not be assumed to provide
the same planning or autonomous execution capabilities
as larger models.

### 11.13 Validate Active Configuration

Compare the active configuration with the repository
template:

```bash
diff -u \
    config/continue/config.yaml \
    ~/.continue/config.yaml
```

An exact match is expected when the template was applied
without customization.

Differences may be legitimate when additional local
configuration is required.

Review the Continue interface for configuration errors.

Do not rely solely on textual comparison to establish
successful model integration.

---

## 12. Python Development Environment

### 12.1 Workspace Architecture

The Python workspace is maintained separately from the
infrastructure and configuration repository.

The default workspace location is:

```text
~/projects/python-learning
```

The directory structure is:

```text
python-learning/
├── .venv/
├── lessons/
│   └── hello_python.py
├── exercises/
├── projects/
├── notes/
├── .git/
└── .gitignore
```

This separation prevents personal development files
from becoming part of the public infrastructure
repository.

### 12.2 Automated Workspace Setup

From the local-ai-dev repository root:

```bash
./scripts/setup-python.sh
```

The default workspace is created under the current
user's projects directory.

To select an alternative location:

```bash
./scripts/setup-python.sh ~/projects/my-python-project
```

The script:

1. Validates Python and Git availability.
2. Checks Python virtual environment support.
3. Requests confirmation.
4. Creates the workspace directories.
5. Creates an isolated virtual environment.
6. Validates the interpreter and pip.
7. Creates a Python-specific Git ignore file.
8. Creates a verification program.
9. Initializes a local Git repository when appropriate.
10. Validates Python execution.

Existing workspace files are preserved under normal
single-user execution.

An existing verification program is not automatically
executed.

The script does not create Git commits or configure
a remote repository.

### 12.3 Manual Workspace Creation

The workspace can also be created manually:

```bash
mkdir -p ~/projects/python-learning

cd ~/projects/python-learning

mkdir -p lessons exercises projects notes
```

Create the virtual environment only if one does not
already exist:

```bash
python3 -m venv .venv
```

Do not recreate an existing virtual environment
without reviewing its installed dependencies.

### 12.4 Activate the Virtual Environment

From the Python workspace:

```bash
source .venv/bin/activate
```

Validate the selected interpreter:

```bash
python --version

python -m pip --version

command -v python
```

The interpreter should resolve to the workspace's
virtual environment.

To leave the virtual environment:

```bash
deactivate
```

The activation command shown applies to Bash and
compatible shells.

Other shells may require different activation scripts.

### 12.5 Python Dependency Isolation

Project-specific dependencies should be installed into
the virtual environment.

For example:

```bash
python -m pip install pytest
```

This is an optional example rather than a required
installation dependency.

Avoid installing project dependencies into the system
Python environment.

Do not use sudo pip for normal workspace development.

The setup script does not automatically upgrade pip
or download Python dependencies.

### 12.6 Open the Workspace in Visual Studio Code

```bash
code ~/projects/python-learning
```

Open the Python workspace independently of the
local-ai-dev repository.

For resource-constrained systems, avoid maintaining
unnecessary additional editor windows.

### 12.7 Select the Python Interpreter

Open the Visual Studio Code Command Palette.

Select:

```text
Python: Select Interpreter
```

Choose the interpreter associated with:

```text
.venv/bin/python
```

If the interpreter is not automatically detected,
select its full path manually.

The full path depends on the selected workspace.

Verify that Python support is enabled for the workspace.

### 12.8 Python Verification Program

The setup script creates the following example when
the verification file does not already exist:

```python
import sys


def greet(name):
    message = f"Hello, {name}!"
    return message


name = "Python learner"
result = greet(name)

print(result)
print(f"Python version: {sys.version.split()[0]}")
print(f"Interpreter: {sys.executable}")
```

The file is located at:

```text
lessons/hello_python.py
```

Inspect the source code before execution.

Run it using the workspace interpreter:

```bash
.venv/bin/python lessons/hello_python.py
```

The expected output format is:

```text
Hello, Python learner!
Python version: <installed Python version>
Interpreter: <workspace path>/.venv/bin/python
```

The exact Python version and interpreter path depend
on the local installation.

### 12.9 Validate Python Debugging

Open the verification program in Visual Studio Code.

Set a breakpoint inside the greet function.

Start debugging using F5.

If prompted, select the Python debugger and the
current Python file.

Inspect the debugger's available information:

- Local variables.
- Function arguments.
- Execution position.
- Call stack.
- Return values when available.

Use F10 to step over the current statement.

Continue execution and confirm that the program
completes successfully.

This validation confirms that the selected interpreter
and debugger can execute the sample program.

### 12.10 Git Repository Setup

The automated setup initializes a local Git repository
when the workspace does not already belong to one.

For a new independent workspace, manual initialization
can be performed using:

```bash
git init -b main
```

Check repository status:

```bash
git status
```

Verify that the virtual environment is excluded:

```bash
git check-ignore -v .venv/bin/python
```

The Python workspace's Git ignore file should exclude:

- Virtual environments.
- Python bytecode.
- Testing caches.
- Local environment variables.
- Local IDE configuration.
- Temporary files.

Existing Git ignore files should be reviewed rather
than automatically replaced.

### 12.11 Optional Initial Commit

Review the files before creating an initial commit.

For a newly generated workspace:

```bash
git add .gitignore lessons/hello_python.py

git diff --cached

git commit -m "Initialize Python learning environment"
```

A Git identity must be configured before creating
the commit.

Use an appropriate Git identity and email address.

For public GitHub repositories, consider using the
account-specific GitHub noreply email address.

See [Git Privacy](https://github.com/AurelSto/homelab/blob/main/docs/security/git-privacy.md)
for identity configuration and historical privacy review.

Do not publish personal information or credentials
unintentionally.

No remote repository is required for local version
control.

### 12.12 Python Environment Boundaries

The Python workspace is independent of the inference
service.

Its virtual environment does not contain Ollama model
weights or the Ollama service runtime.

Continue communicates with Ollama through its local API.

The Python interpreter remains responsible for executing
and debugging Python programs.

AI-generated code must be reviewed and tested using
the appropriate development and testing tools.

---

## 13. Installation Validation

### 13.1 Centralized Validation Script

The repository provides a centralized validation script:

```text
scripts/validate.sh
```

The script inspects the installed development environment
without modifying application configuration or restarting
services.

From the repository root:

```bash
./scripts/validate.sh
```

For a custom Python workspace:

```bash
./scripts/validate.sh ~/projects/my-python-project
```

The script does not execute AI inference requests.

### 13.2 Validation Coverage

| Component | Validation |
|---|---|
| Operating system | System information |
| CPU | Available logical processors |
| Memory | RAM and swap information |
| Dependencies | Required commands |
| Software | Installed versions |
| Repository | Required configuration files |
| Ollama | Local API availability |
| Coding model | Registered runtime parameters |
| Autocomplete model | Registered runtime parameters |
| Model residency | Currently loaded models |
| Continue | Active configuration comparison |
| Visual Studio Code | Selected configuration values |
| Extensions | Installation and version comparison |
| Python workspace | Directory structure |
| Virtual environment | Interpreter and pip |
| Git | Repository availability |

System information and model residency are informational
checks unless an explicit validation condition applies.

### 13.3 Validation Results

The script reports individual checks using three result
categories.

| Result | Meaning |
|---|---|
| PASS | Expected validation condition satisfied |
| WARN | Difference requiring review |
| FAIL | Required validation condition not satisfied |

The final summary includes:

```text
Passed:   <number>
Warnings: <number>
Failed:   <number>
Total:    <number>
```

Possible overall results:

```text
RESULT: PASSED
RESULT: PASSED WITH WARNINGS
RESULT: FAILED
```

Warnings do not necessarily indicate an installation
failure.

Each warning should be reviewed in the context of
the intended configuration.

### 13.4 Exit Codes

| Exit code | Meaning |
|---|---|
| 0 | Passed or passed with warnings |
| 1 | At least one required validation failed |

The exit code can be inspected immediately after
executing the script:

```bash
echo $?
```

A successful exit status does not imply that all
functional and performance requirements have been met.

### 13.5 Expected Configuration Differences

Legitimate configuration differences may include:

- Newer Visual Studio Code extension versions.
- Additional Continue profiles.
- Customized editor settings.
- Different workspace locations.
- Different CPU hardware.
- Autocomplete enabled through the Continue interface.
- No models currently resident in memory.

The supplied model parameter checks expect the reference
four-plus-two thread allocation.

If the Modelfiles are deliberately adjusted for another
processor, update the corresponding validation expectations.

### 13.6 Validation Limitations

The centralized validation script does not independently
establish:

- Successful Continue configuration loading.
- Enabled extension state.
- Functional inline autocomplete.
- Effective inference runner thread allocation.
- Simultaneous model execution.
- Model response correctness.
- External network isolation.
- Performance acceptance.
- Compatibility with all VS Code configuration formats.

The VS Code settings parser expects strict JSON.

Configuration files containing comments or trailing
commas may require manual inspection.

Functional and performance validation are separate
installation activities.

---

## 14. Functional IDE Validation

### 14.1 Validation Objectives

Functional validation confirms that the installed
components operate together as intended.

The reference validation covers:

- Programming assistance.
- Code analysis.
- Controlled code editing.
- Inline autocomplete.
- Python execution.
- Python debugging.
- Concurrent AI workloads.
- Desktop responsiveness.

Use a dedicated test file or disposable workspace for
validation activities.

### 14.2 Programming Tutor Validation

Open the Python workspace in Visual Studio Code.

Open Continue and select:

```text
Qwen Coder - Programming Tutor
```

Use chat mode.

Submit the following reference prompt:

```text
Explain Python for loops to a beginner. Use one practical
example. Give me a small exercise without revealing its
solution. Keep your entire response under 150 words.
```

Expected behavior:

- A beginner-oriented explanation is generated.
- A practical Python example is included.
- The example is syntactically and functionally reasonable.
- An exercise is provided.
- The exercise solution is not immediately revealed.
- The response remains reasonably concise.

Exact output is not expected to be identical between
individual inference requests.

Review the response for technical accuracy and
instruction compliance.

### 14.3 Coding and Debugging Validation

Create a new disposable Python file containing:

```python
def calculate_average(numbers):
    total = 0

    for number in numbers:
        total = number

    return total / len(numbers)


print(calculate_average([10, 20, 30]))
print(calculate_average([]))
```

The example intentionally contains functional defects.

Select:

```text
Qwen Coder - Coding and Debugging
```

Attach the Python file to the Continue conversation.

Submit:

```text
Analyze the attached Python file. Identify all functional
bugs, explain why they occur, describe their consequences
and provide a corrected version of the code. Keep your
explanation concise. Do not modify the original file.
```

Expected findings:

| Defect | Expected analysis |
|---|---|
| total = number | Overwrites the accumulated total |
| Empty input | Division by zero |

For the non-empty input, the original implementation
returns the final input value divided by the number
of elements.

It does not calculate the arithmetic mean.

For empty input, the function raises ZeroDivisionError.

One possible corrected implementation is:

```python
def calculate_average(numbers):
    if not numbers:
        return 0

    total = 0

    for number in numbers:
        total += number

    return total / len(numbers)
```

Returning zero for empty input is an explicit example
behavior, not a universal mathematical definition.

An alternative implementation could raise ValueError
when the input is empty.

The expected behavior must be defined by the requirements.

### 14.4 Controlled Code Editing Validation

After reviewing the proposed correction, apply an
acceptable implementation to the disposable test file.

Execute the file using the selected Python interpreter.

If the return-zero behavior was selected, the expected
results are:

```text
20.0
0
```

Next, select the corrected function and invoke the
Continue editing functionality.

Reference editing prompt:

```text
Simplify this function using Python's built-in sum()
function. Replace the explicit loop, preserve the empty
list handling and add a short docstring. Do not change
the function's behavior.
```

A possible resulting implementation:

```python
def calculate_average(numbers):
    """Return the average, or zero for empty input."""
    return sum(numbers) / len(numbers) if numbers else 0
```

Review the proposed changes before accepting them.

Execute the modified program again.

Confirm that the previously selected functional behavior
is preserved.

### 14.5 Inline Autocomplete Validation

Confirm that Continue autocomplete is enabled.

Create a disposable Python file or use an existing
dedicated test file.

Enter the following function declaration:

```python
def calculate_average(numbers):
```

Move to the indented function body and pause briefly.

An inline completion may be displayed as ghost text.

Evaluate whether the suggestion:

- Is relevant to the function.
- Uses valid Python syntax.
- Respects the surrounding code.
- Provides a reasonable implementation.

Accept a suitable suggestion using the configured
completion acceptance key, normally Tab.

Autocomplete is context-dependent.

A suggestion is not guaranteed for every cursor position
or incomplete expression.

Test several representative coding situations before
classifying autocomplete as non-functional.

### 14.6 Concurrent IDE Validation

Perform this test during an idle inference period.

Optionally preload both optimized models using the
procedure in Section 7.7.

Start a programming tutor request using the following
reference prompt:

```text
Explain Python functions, arguments, return values,
and variable scope to a beginner. Include practical
examples. Use approximately 200 words.
```

While the response is being generated, type Python code
in an editor tab.

Observe:

- Whether autocomplete remains available.
- Whether suggestions remain useful.
- Whether the chat request completes.
- Whether the IDE remains responsive.
- Whether the desktop remains usable.

Inspect loaded models:

```bash
ollama ps
```

Inspect memory:

```bash
free -h
```

Monitor short-term system activity:

```bash
vmstat 1 10
```

The first vmstat data row normally represents averages
since system startup.

Subsequent rows represent the requested sampling interval.

Successful interactive concurrency does not imply that
all possible concurrent AI workloads are supported.

### 14.7 Inspect Ollama Runtime Logs

For native systemd installations:

```bash
journalctl -u ollama -n 100 --no-pager
```

To observe new log entries during a test:

```bash
journalctl -u ollama -f
```

Stop continuous monitoring using Ctrl+C.

Depending on the installed version and logging level,
runtime logs may provide information about:

- Model loading.
- Inference runners.
- Context lengths.
- CPU thread allocation.
- HTTP requests.
- Request cancellation.
- Inference errors.

Do not assume that every Ollama version exposes identical
log fields.

Review logs for private prompts, network addresses and
other sensitive information before publishing them.

### 14.8 Functional Acceptance Criteria

| Validation | Acceptance condition |
|---|---|
| Tutor profile | Useful and technically reasonable response |
| Coding profile | Identifies the reference functional defects |
| Code editing | Proposed changes can be reviewed and applied |
| Python execution | Expected program behavior confirmed |
| Python debugging | Breakpoint and stepping functionality available |
| Autocomplete | Useful inline suggestions can be accepted |
| Concurrent IDE usage | Chat and autocomplete remain usable |
| Responsiveness | Desktop remains suitable for development |

An AI-generated answer must not be accepted solely
because the inference request completed successfully.

Functional correctness requires independent review and
testing.

---

## 15. Performance Benchmark Execution

### 15.1 Benchmark Purpose

The repository includes a concurrent inference benchmark:

```text
benchmarks/concurrent-inference.sh
```

The benchmark is designed to compare CPU resource
allocation strategies for concurrent coding and
autocomplete requests.

It uses the original Qwen2.5-Coder base models and
explicit request-level runtime parameters.

The benchmark does not recreate the optimized model
aliases or change persistent model parameters.

### 15.2 Benchmark Configurations

| Configuration | Coding threads | Autocomplete threads |
|---|---:|---:|
| Baseline | 6 | 6 |
| Optimized | 4 | 2 |

The baseline explicitly requests the six-plus-six
thread allocation observed during the reference
investigation.

The optimized configuration requests four threads
for coding and two threads for autocomplete.

Both configurations use the same reference prompts
and model context lengths.

The allocation values are intended for the reference
six-core processor.

### 15.3 Benchmark Prerequisites

Before executing the benchmark:

- Confirm sufficient available memory.
- Confirm both base models are installed.
- Confirm that Ollama permits two resident models.
- Stop or pause unrelated inference requests.
- Pause Continue autocomplete.
- Ensure that shared inference clients are idle.
- Review the benchmark script.
- Ensure sufficient storage for generated results.

The benchmark generates substantial CPU load.

It may unload benchmark models or cause idle models
belonging to other applications to be evicted.

It should not be executed during important production
inference activity.

### 15.4 Run Individual Benchmark Configurations

Execute the baseline benchmark:

```bash
./benchmarks/concurrent-inference.sh baseline
```

Execute the optimized benchmark:

```bash
./benchmarks/concurrent-inference.sh optimized
```

Both modes require confirmation before performing
resource-intensive benchmark activities.

### 15.5 Run the Comparative Benchmark

Execute both configurations sequentially:

```bash
./benchmarks/concurrent-inference.sh compare
```

The comparison mode is also the default:

```bash
./benchmarks/concurrent-inference.sh
```

The baseline runs before the optimized configuration.

This fixed execution order may influence cache behavior
and system conditions.

For rigorous evaluation, perform additional independent
runs and vary execution order.

### 15.6 Benchmark Execution Workflow

```mermaid
flowchart TD
    A[Validate prerequisites]
    B[Confirm benchmark execution]
    C[Unload benchmark models]
    D[Preload coding model]
    E[Preload autocomplete model]
    F{Both models resident}
    G[Start system monitoring]
    H[Start coding request]
    I[Wait five seconds]
    J[Start autocomplete request]
    K[Wait for both responses]
    L[Calculate metrics]
    M[Save results]
    N[Review resource configuration]

    A --> B --> C --> D --> E --> F
    F -->|Yes| G --> H --> I --> J
    J --> K --> L --> M
    F -->|No| N
```

The five-second delay is intended to create request
overlap.

A running HTTP client process alone does not independently
prove that both inference runners are actively generating
tokens at the same time.

Use runtime logs and system monitoring to investigate
actual concurrency when necessary.

### 15.7 Benchmark Output Structure

Each benchmark run creates a timestamped results directory.

Example structure for comparison mode:

```text
benchmarks/results/
└── YYYYMMDD-HHMMSS-XXXXXX/
    ├── baseline/
    │   ├── preload-coding.json
    │   ├── preload-autocomplete.json
    │   ├── residency-before.txt
    │   ├── residency-after.txt
    │   ├── memory-before.txt
    │   ├── memory-after.txt
    │   ├── coding-request.json
    │   ├── coding-response.json
    │   ├── autocomplete-request.json
    │   ├── autocomplete-response.json
    │   ├── vmstat.log
    │   └── metrics.json
    ├── optimized/
    │   └── Equivalent benchmark files
    └── comparison.txt
```

The results directory is excluded from Git tracking
by the repository's Git ignore configuration.

Generated results remain local unless deliberately
exported or published.

Review all benchmark artifacts before sharing them.

### 15.8 Performance Metrics

The benchmark extracts the following metrics from
Ollama API responses:

| Metric | Description |
|---|---|
| Generated tokens | Number of generated completion tokens |
| Generation seconds | Model token generation duration |
| Tokens per second | Generation throughput |
| Total seconds | Ollama-reported total request duration |
| Load seconds | Model loading duration |
| Prompt tokens | Evaluated prompt token count |
| Prompt seconds | Prompt evaluation duration |
| Done reason | Reported completion termination reason |

Generation throughput is calculated as:

```text
Generated tokens / Generation duration in seconds
```

Ollama API duration fields are expressed in nanoseconds
and converted to seconds by the benchmark script.

The reported total duration is not a direct measurement
of end-to-end IDE latency.

It does not independently measure editor debounce,
network transport, rendering or extension processing.

### 15.9 Comparative Metrics

Latency reduction is calculated as:

```text
(1 - optimized duration / baseline duration) * 100
```

Throughput increase is calculated as:

```text
(optimized throughput / baseline throughput - 1) * 100
```

A positive latency reduction indicates a shorter
reported duration.

A positive throughput increase indicates a higher
generation rate.

Negative values indicate deterioration for the
corresponding metric.

### 15.10 Reference Performance Targets

The reference concurrent inference investigation used
the following practical targets:

| Metric | Reference target |
|---|---:|
| Coding generation throughput | Greater than 4 tokens per second |
| Autocomplete total API duration | Less than 3 seconds |

These are workload-specific engineering targets.

They are not universal performance guarantees.

The benchmark script reports metrics but does not
automatically classify these targets as passed or failed.

Review the results against the intended use case.

### 15.11 Interpret Benchmark Results

The historical reference measurements were:

| Metric | Baseline | Optimized |
|---|---:|---:|
| Coding generation throughput | 3.347 t/s | 6.19 t/s |
| Coding total duration | 93.48 s | 54.31 s |
| Autocomplete generation throughput | 0.439 t/s | 11.79 t/s |
| Autocomplete total duration | 46.68 s | 2.117 s |

These measurements were obtained during the original
manual benchmark investigation.

The benchmark script is intended to reproduce the
workload and resource allocation.

It does not guarantee identical measurements.

Differences may result from:

- Model version changes.
- Ollama version changes.
- CPU architecture.
- Available memory.
- Background workloads.
- Prompt caching.
- Generated token counts.
- Operating system scheduling.
- Thermal and frequency conditions.

See [BENCHMARKS.md](BENCHMARKS.md) for the complete
historical performance analysis.

### 15.12 Benchmark Limitations

The supplied benchmark performs one run per selected
configuration.

It does not automatically provide:

- Statistical confidence intervals.
- Percentile latency calculations.
- Randomized execution order.
- Controlled CPU affinity.
- Independent verification of runner thread counts.
- Direct IDE latency measurements.
- Automatic functional correctness assessment.
- Complete network request wall-clock measurements.

The script is a practical reproducibility tool rather
than a comprehensive scientific benchmarking framework.

### 15.13 Post-Benchmark Recovery

Inspect the currently loaded models:

```bash
ollama ps
```

The benchmark models may remain resident according
to the requested keep-alive configuration.

If they are no longer required and are not processing
other requests, unload them:

```bash
ollama stop qwen2.5-coder:7b

ollama stop qwen2.5-coder:1.5b
```

Do not remove the installed model weights.

Resume Continue autocomplete and other paused AI
workloads.

Allow the intended optimized models to load through
normal application requests.

For shared infrastructure, confirm that dependent
applications remain functional.

No Ollama service restart should normally be required.

---

## 16. Existing Infrastructure Integration

### 16.1 Shared Inference Architecture

The reference workstation already hosted local AI
infrastructure before the development environment
was introduced.

The development environment reuses the existing native
Ollama service.

```mermaid
flowchart LR
    A[Visual Studio Code]
    B[Continue]
    C[Existing AI Applications]
    D[Native Ollama Service]
    E[Coding Model]
    F[Autocomplete Model]
    G[Existing General Models]

    A --> B --> D
    C --> D
    D --> E
    D --> F
    D --> G
```

This architecture avoids deploying an additional
inference service solely for software development.

### 16.2 Repository Responsibilities

| Repository | Responsibility |
|---|---|
| local-ai-dev | Development-specific AI configuration |
| local-ai | Shared local AI infrastructure |
| homelab | General application and system infrastructure |

Related repositories:

- https://github.com/AurelSto/local-ai-dev
- https://github.com/AurelSto/local-ai
- https://github.com/AurelSto/homelab

Shared service configuration should remain coordinated
with the infrastructure repository responsible for it.

### 16.3 Containerized Application Compatibility

Existing containerized applications may connect to
the native Ollama service using an accessible host
address.

The required address depends on the container network
configuration.

A loopback address inside a container normally refers
to that container rather than the host system.

Do not change a working shared Ollama listening
configuration without reviewing existing clients.

Validate connectivity from each relevant network
namespace after making service-level changes.

### 16.4 Resource Competition

Different applications may request different models
from the same inference service.

The model residency limit applies to the shared
Ollama instance.

Additional requests may result in:

- Loading another model.
- Evicting an idle model.
- Increased request latency.
- Increased memory consumption.
- Additional CPU contention.
- Request queuing.

The reference four-plus-two thread allocation was
evaluated for the development coding and autocomplete
models.

It does not establish an equivalent resource allocation
for all other applications or models.

### 16.5 Existing Application Validation

For an existing shared deployment, confirm that:

1. Existing application services remain operational.
2. Existing models remain installed.
3. Existing applications can reach the Ollama API.
4. A representative inference request completes.
5. Required application functionality is preserved.
6. No unexpected service configuration changes occurred.

The historical reference evaluation confirmed that an
existing AnythingLLM deployment could continue using
its original Ollama model after the development
environment was configured.

Concurrent AnythingLLM and IDE inference was not
independently benchmarked.

### 16.6 Operational Boundaries

The development setup scripts do not:

- Reconfigure Docker networks.
- Modify firewall rules.
- Deploy additional application containers.
- Remove existing models.
- Replace the Ollama system service.
- Modify unrelated application configurations.

Changes to shared infrastructure should be handled
through the appropriate infrastructure maintenance
process.

---

## 17. Security Considerations

### 17.1 Local Inference Boundaries

The configured Continue profiles use a local Ollama
API endpoint.

This reduces the need to send development prompts to
external model inference services.

It does not eliminate all possible external network
communication by the operating system, IDE or
installed extensions.

### 17.2 Ollama API Exposure

Treat the local Ollama API as a sensitive service.

For standalone deployments, prefer a loopback-only
listening configuration.

For shared deployments, restrict access using
appropriate network security controls.

Do not expose an unauthenticated inference API
directly to the public internet.

Review:

- Listening interfaces.
- Host firewall rules.
- Container network access.
- Remote access configuration.
- Reverse proxies.
- Network access control policies.

External accessibility must be evaluated independently.

For the shared reference deployment, consult the
[shared AI architecture](https://github.com/AurelSto/local-ai/blob/main/ARCHITECTURE.md)
and [infrastructure security policy](https://github.com/AurelSto/homelab/blob/main/SECURITY.md).
Preserve both the host-local and container client paths
when changing the shared inference service.

### 17.3 Configuration and Credentials

Before publishing configuration files, inspect them
for sensitive content.

Examples include:

- API keys.
- Authentication tokens.
- Passwords.
- Private service endpoints.
- Personal filesystem paths.
- Internal network addresses.
- Private certificates and keys.
- Environment variable values.

Use sanitized configuration templates for public
documentation.

Store credentials outside the public repository.

Prefer a supported operating-system credential store
over persistent plaintext Git credential files.

The reference Linux environment uses Git's libsecret
credential helper with the desktop keyring. This does
not establish isolation from other processes running
under the same user account.

See [Git Credential Management](https://github.com/AurelSto/homelab/blob/main/docs/security/git-credential-management.md)
for setup, migration, validation and recovery guidance.

### 17.4 Repository Exclusions

The repository Git ignore configuration excludes
common categories of sensitive or generated data:

- Environment files.
- Credential files.
- Private keys.
- Model weights.
- Local AI application data.
- Python virtual environments.
- IDE-specific local configuration.
- Benchmark results.
- Logs and temporary files.

Git ignore rules are a preventive convenience.

They do not remove files already tracked by Git and
do not independently detect embedded secrets.

Always review changes before committing and publishing.

Exclude private AI prompts, conversation exports and
workspace-specific sensitive data from publication.

Review the intended publication files and applicable
Git history using the shared secret scanning procedure.

See [Secret Scanning](https://github.com/AurelSto/homelab/blob/main/docs/security/secret-scanning.md)
and the [development security policy](SECURITY.md).

### 17.5 AI-Generated Code

Treat generated code as untrusted until reviewed.

AI-generated implementations may contain:

- Functional defects.
- Incorrect assumptions.
- Insecure implementation patterns.
- Unnecessary dependencies.
- Incorrect error handling.
- Destructive operations.
- Misleading explanations.

Review proposed edits before accepting them.

Use appropriate automated tests and manual verification.

Avoid executing generated shell commands without
understanding their effects.

### 17.6 Development Workspace Trust

Maintain appropriate workspace trust settings.

Do not automatically trust unfamiliar repositories.

Review project tasks, debugging configurations and
extension recommendations before execution.

Local inference does not protect the workstation from
malicious repository content.

### 17.7 Logs and Diagnostic Information

Diagnostic output may contain:

- Private source code.
- Model prompts and responses.
- Usernames.
- Filesystem locations.
- Network configuration.
- Service metadata.

Keep raw logs and benchmark outputs local unless
sharing is necessary.

Sanitize diagnostic information before publishing
issues or support requests.

---

## 18. Maintenance and Updates

### 18.1 Maintenance Strategy

The reference environment prioritizes controlled
configuration and functional validation over frequent
unnecessary system tuning.

Update individual components when appropriate.

Repeat validation after changes that may affect
inference or development functionality.

### 18.2 Update the Repository

Inspect local repository status:

```bash
git status --short
```

Retrieve remote changes:

```bash
git fetch origin
```

Review incoming changes before applying them:

```bash
git log --oneline HEAD..origin/main
```

For a clean checkout on the main branch:

```bash
git pull --ff-only
```

Repository updates do not automatically replace active
application configuration files.

Review and merge updated templates deliberately.

### 18.3 Update Ollama

Follow the official installation and update guidance.

For shared deployments, coordinate the update with
existing dependent applications.

After updating:

```bash
ollama --version

curl -fsS http://127.0.0.1:11434/api/version

ollama list
```

Review existing service settings.

Repeat model parameter validation and functional
IDE testing.

### 18.4 Update Model Weights

Model tags are not immutable version identifiers.

Pulling a base model may retrieve updated weights or
metadata.

Review available storage and compatibility before
updating models.

To update and recreate the reference optimized models:

```bash
./scripts/setup-models.sh
```

This operation requires confirmation.

Model updates may change response quality, memory
requirements and inference performance.

Retain appropriate model version information when
reproducibility is important.

### 18.5 Update Visual Studio Code and Extensions

Use the installation's supported package update
mechanism.

Inspect current versions:

```bash
code --version

code --list-extensions --show-versions
```

Review compatibility changes affecting Continue,
Python support and debugging.

Repeat the relevant functional validation after
significant updates.

Do not assume that historical configuration keys
retain identical behavior across all future versions.

### 18.6 Maintain the Python Environment

Activate the relevant virtual environment.

Inspect installed dependencies:

```bash
python -m pip list
```

Check dependency compatibility:

```bash
python -m pip check
```

Update project dependencies according to the project's
requirements.

Avoid indiscriminate dependency upgrades.

For a project requiring reproducibility, maintain
appropriate dependency requirement or lock files.

Changes to the system Python interpreter may require
recreating an incompatible virtual environment.

Preserve project dependencies before doing so.

### 18.7 Configuration Backup and Recovery

Before changing active application settings, retain
appropriate backups.

Important configuration locations include:

```text
~/.continue/config.yaml
~/.config/Code/User/settings.json
```

For native Ollama installations, also review existing
systemd service overrides.

System service configuration is maintained separately
from the development configuration templates.

When restoring a backup, confirm that it matches the
installed application version.

Repeat validation after restoring configuration.

### 18.8 Periodic Validation

The following maintenance activities are recommended:

| Activity | Suggested trigger |
|---|---|
| Installation validation | After configuration changes |
| IDE functional validation | After application or extension updates |
| Model parameter validation | After model recreation |
| Concurrent inference benchmark | After significant inference changes |
| Memory investigation | When responsiveness deteriorates |
| Network security review | After infrastructure changes |
| Repository security review | Before publishing changes |
| Credential helper validation | After helper, keyring or authentication changes |
| Secret scanning | Before publication and after suspected exposure |

Continuous benchmarking is not required during normal
development.

Use measurable performance degradation or significant
configuration changes as investigation triggers.

---

## 19. Installation Acceptance Checklist

### 19.1 System Requirements

- [ ] Operating system compatibility reviewed.
- [ ] CPU resources inspected.
- [ ] Available memory and swap reviewed.
- [ ] Sufficient model storage available.
- [ ] Required system commands installed.

### 19.2 Ollama Configuration

- [ ] Ollama installed and operational.
- [ ] Local Ollama API reachable.
- [ ] Existing service configuration reviewed.
- [ ] Model residency requirements configured.
- [ ] Coding base model available.
- [ ] Autocomplete base model available.
- [ ] Optimized coding model created.
- [ ] Optimized autocomplete model created.
- [ ] Registered model parameters validated.
- [ ] CPU thread allocation appropriate for the hardware.

### 19.3 Visual Studio Code

- [ ] Visual Studio Code installed.
- [ ] Required extensions installed.
- [ ] Required extensions enabled.
- [ ] Existing user settings backed up where applicable.
- [ ] Reference configuration reviewed and applied.
- [ ] Workspace trust settings reviewed.
- [ ] Telemetry preferences reviewed.
- [ ] Built-in AI configuration reviewed.

### 19.4 Continue

- [ ] Local Continue configuration available.
- [ ] Programming tutor profile available.
- [ ] Coding and debugging profile available.
- [ ] Dedicated autocomplete profile configured.
- [ ] Local Ollama endpoint verified.
- [ ] Continue privacy settings reviewed.
- [ ] Inline autocomplete enabled and functionally verified.

### 19.5 Python Workspace

- [ ] Dedicated Python workspace available.
- [ ] Workspace directory structure created.
- [ ] Python virtual environment available.
- [ ] Virtual environment interpreter validated.
- [ ] pip available.
- [ ] Correct interpreter selected in Visual Studio Code.
- [ ] Python verification program executed.
- [ ] Python debugging validated.
- [ ] Local Git repository available.
- [ ] Virtual environment excluded from Git tracking.

### 19.6 Functional Validation

- [ ] Centralized validation script executed.
- [ ] Required validation failures resolved.
- [ ] Validation warnings reviewed.
- [ ] Programming tutor functionality validated.
- [ ] Coding and debugging functionality validated.
- [ ] Controlled code editing validated.
- [ ] Inline autocomplete functionality validated.
- [ ] Concurrent IDE usage evaluated.
- [ ] Desktop responsiveness acceptable.

### 19.7 Infrastructure and Security

- [ ] Existing applications remain operational.
- [ ] Existing models remain available.
- [ ] Shared Ollama connectivity preserved.
- [ ] API listening configuration reviewed.
- [ ] Network access restrictions reviewed.
- [ ] Configuration templates reviewed for sensitive data.
- [ ] Generated files and credentials excluded from Git.
- [ ] Raw diagnostic information remains protected.
- [ ] Private AI prompts and session exports excluded from publication.
- [ ] Git identity and credential storage reviewed where applicable.
- [ ] Publication inventory and applicable secret scans reviewed.
- [ ] Remaining security limitations documented.

For standalone installations, shared infrastructure
checks may be marked as not applicable.

### 19.8 Optional Performance Acceptance

- [ ] Both development models can remain resident.
- [ ] Concurrent inference benchmark prerequisites met.
- [ ] Baseline benchmark executed.
- [ ] Optimized benchmark executed.
- [ ] Performance results reviewed.
- [ ] Model responses reviewed for correctness.
- [ ] CPU and memory behavior evaluated.
- [ ] Performance suitable for the intended workload.

Performance benchmarking is optional for basic functional
installation acceptance.

It is recommended when reproducing the reference
optimization results or evaluating different hardware.

### 19.9 Final Acceptance

The installation can be considered functionally accepted
when:

- Required installation checks have passed.
- Remaining warnings have been understood.
- The intended IDE workflows operate correctly.
- The Python development environment is functional.
- Existing infrastructure remains operational where
  applicable.
- Security and privacy configuration has been reviewed.
- Interactive performance is acceptable for the intended
  development workload.

Exact reproduction of historical performance figures
is not required for basic functional acceptance.

Document any deviations from the reference configuration
and retain relevant validation evidence.

Functional installation acceptance is distinct from
security acceptance and authorization to publish.

Use [Security Validation](https://github.com/AurelSto/homelab/blob/main/docs/security/security-validation.md)
for shared security evidence, findings and limitations.
Apply the [development security policy](SECURITY.md)
before publishing this repository.

---

## Related Documentation

| Document | Purpose |
|---|---|
| [README.md](README.md) | Project overview and quick start |
| [ARCHITECTURE.md](ARCHITECTURE.md) | System architecture and design decisions |
| [BENCHMARKS.md](BENCHMARKS.md) | Performance investigation and historical measurements |
| [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | Diagnostic procedures and operational recovery |
| [SECURITY.md](SECURITY.md) | Development security and publication requirements |
| [CHANGELOG.md](CHANGELOG.md) | Implemented milestones and known limitations |

The installation guide describes the reference development
environment and its intended reproduction procedure.

Hardware characteristics, software versions and existing
infrastructure may require installation-specific adjustments.

Always validate the resulting environment before relying
on it for software development.
