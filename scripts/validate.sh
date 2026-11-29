#!/usr/bin/env bash

set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)" || exit 1

WORKSPACE="${1:-$HOME/projects/python-learning}"
OLLAMA_API="http://127.0.0.1:11434"
CONTINUE_CONFIG="$HOME/.continue/config.yaml"
VSCODE_CONFIG="$HOME/.config/Code/User/settings.json"

PASSED=0
WARNINGS=0
FAILED=0

pass() {
    printf 'PASS: %s\n' "$1"
    PASSED=$((PASSED + 1))
}

warn() {
    printf 'WARN: %s\n' "$1"
    WARNINGS=$((WARNINGS + 1))
}

fail() {
    printf 'FAIL: %s\n' "$1"
    FAILED=$((FAILED + 1))
}

section() {
    echo
    echo "=== $1 ==="
}

echo "========================================"
echo "Local AI Development - Validation"
echo "========================================"

section "SYSTEM INFORMATION"

if [[ -r /etc/os-release ]]; then
    grep '^PRETTY_NAME=' /etc/os-release
fi

uname -m

if command -v lscpu >/dev/null 2>&1; then
    lscpu | grep -E '^(CPU\(s\)|Model name|Thread\(s\) per core|Core\(s\) per socket):'
fi

if command -v free >/dev/null 2>&1; then
    free -h
fi

if command -v nproc >/dev/null 2>&1; then
    CPU_COUNT="$(nproc)"

    if [[ "$CPU_COUNT" -ge 6 ]]; then
        pass "At least six logical CPUs available"
    else
        warn "Fewer than six logical CPUs; review thread allocation"
    fi
fi

section "REQUIRED COMMANDS"

for required_command in \
    python3 \
    git \
    ollama \
    code \
    curl
do
    if command -v "$required_command" >/dev/null 2>&1; then
        pass "$required_command available"
    else
        fail "$required_command unavailable"
    fi
done

section "SOFTWARE VERSIONS"

if command -v python3 >/dev/null 2>&1; then
    python3 --version
fi

if command -v git >/dev/null 2>&1; then
    git --version
fi

if command -v ollama >/dev/null 2>&1; then
    ollama --version
fi

if command -v code >/dev/null 2>&1; then
    code --version
fi

section "REPOSITORY CONFIGURATION FILES"

for required_file in \
    config/continue/config.yaml \
    config/vscode/settings.json \
    config/vscode/extensions.txt \
    config/ollama/Modelfile.coder-7b \
    config/ollama/Modelfile.coder-1.5b
do
    if [[ -s "$REPO_ROOT/$required_file" ]]; then
        pass "$required_file present"
    else
        fail "$required_file missing or empty"
    fi
done

section "OLLAMA API"

OLLAMA_AVAILABLE=false

if command -v curl >/dev/null 2>&1; then
    if API_RESPONSE="$(curl -fsS \
        --connect-timeout 3 \
        --max-time 10 \
        "$OLLAMA_API/api/version")"; then

        echo "$API_RESPONSE"
        pass "Local Ollama API reachable"
        OLLAMA_AVAILABLE=true
    else
        fail "Local Ollama API unavailable"
    fi
else
    fail "Cannot validate Ollama API without curl"
fi

section "OPTIMIZED MODEL PARAMETERS"

validate_model() {
    local model_name="$1"
    local expected_threads="$2"
    local expected_context="$3"
    local parameters

    if ! parameters="$(OLLAMA_HOST="$OLLAMA_API" \
        ollama show "$model_name" --parameters 2>&1)"; then

        fail "$model_name unavailable"
        return
    fi

    echo "$model_name"
    printf '%s\n' "$parameters"

    if grep -Eq \
        "^num_thread[[:space:]]+${expected_threads}[[:space:]]*$" \
        <<< "$parameters"; then

        pass "$model_name thread allocation"
    else
        fail "$model_name incorrect thread allocation"
    fi

    if grep -Eq \
        "^num_ctx[[:space:]]+${expected_context}[[:space:]]*$" \
        <<< "$parameters"; then

        pass "$model_name context length"
    else
        fail "$model_name incorrect context length"
    fi
}

if [[ "$OLLAMA_AVAILABLE" == true ]] &&
    command -v ollama >/dev/null 2>&1; then

    validate_model local-coder:7b 4 4096
    validate_model local-coder:1.5b 2 2048
else
    warn "Model parameter validation skipped"
fi

section "CURRENT MODEL RESIDENCY"

if [[ "$OLLAMA_AVAILABLE" == true ]] &&
    command -v ollama >/dev/null 2>&1; then

    OLLAMA_HOST="$OLLAMA_API" ollama ps ||
        warn "Unable to retrieve loaded models"
fi

section "CONTINUE CONFIGURATION"

if [[ -f "$CONTINUE_CONFIG" ]]; then
    pass "Active Continue configuration exists"

    if [[ -f "$REPO_ROOT/config/continue/config.yaml" ]]; then
        if cmp -s \
            "$CONTINUE_CONFIG" \
            "$REPO_ROOT/config/continue/config.yaml"; then

            pass "Continue configuration matches repository template"
        else
            warn "Continue configuration differs from repository template"
        fi
    fi
else
    fail "Active Continue configuration missing"
fi

section "VS CODE CONFIGURATION"

if [[ -f "$VSCODE_CONFIG" ]]; then
    pass "Active VS Code settings exist"

    if command -v python3 >/dev/null 2>&1; then
        if python3 - "$VSCODE_CONFIG" <<'PYTHON'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as file:
    settings = json.load(file)

expected = {
    "telemetry.telemetryLevel": "off",
    "workbench.enableExperiments": False,
    "chat.disableAIFeatures": True,
}

mismatches = 0

for key, value in expected.items():
    if key in settings and settings[key] == value:
        print(f"  MATCH: {key}")
    else:
        print(f"  DIFFERENCE: {key}")
        mismatches += 1

sys.exit(1 if mismatches else 0)
PYTHON
        then
            pass "Core VS Code settings match expected values"
        else
            warn "VS Code settings differ or could not be parsed"
        fi

        if python3 - "$VSCODE_CONFIG" <<'PYTHON'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as file:
    settings = json.load(file)

sys.exit(
    0 if settings.get("continue.enableTabAutocomplete") is True
    else 1
)
PYTHON
        then
            pass "Continue autocomplete explicitly enabled in settings"
        else
            warn "Verify Continue autocomplete through the IDE"
        fi

        if python3 - "$VSCODE_CONFIG" <<'PYTHON'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as file:
    settings = json.load(file)

sys.exit(
    1 if settings.get(
        "security.workspace.trust.untrustedFiles"
    ) == "open" else 0
)
PYTHON
        then
            pass "Untrusted files open override not present"
        else
            warn "Review VS Code workspace trust configuration"
        fi
    fi
else
    fail "Active VS Code settings missing"
fi

section "VS CODE EXTENSIONS"

EXTENSIONS_FILE="$REPO_ROOT/config/vscode/extensions.txt"

if command -v code >/dev/null 2>&1 &&
    [[ -f "$EXTENSIONS_FILE" ]]; then

    if INSTALLED_EXTENSIONS="$(code --list-extensions --show-versions)"; then

        while IFS= read -r expected_extension ||
            [[ -n "$expected_extension" ]]; do

            [[ -z "$expected_extension" ]] && continue
            [[ "$expected_extension" == \#* ]] && continue

            extension_id="${expected_extension%@*}"

            if grep -Fxiq -- \
                "$expected_extension" \
                <<< "$INSTALLED_EXTENSIONS"; then

                pass "$expected_extension"
            elif grep -Fxiq -- "$extension_id" \
                <<< "$(cut -d@ -f1 <<< "$INSTALLED_EXTENSIONS")"; then

                warn "$extension_id installed with different version"
            else
                fail "$extension_id not installed"
            fi

        done < "$EXTENSIONS_FILE"
    else
        fail "Unable to retrieve installed VS Code extensions"
    fi
else
    warn "Extension validation prerequisites unavailable"
fi

section "PYTHON WORKSPACE"

echo "Workspace: $WORKSPACE"

if [[ -d "$WORKSPACE" ]]; then
    pass "Python workspace exists"

    for workspace_directory in \
        lessons exercises projects notes
    do
        if [[ -d "$WORKSPACE/$workspace_directory" ]]; then
            pass "$workspace_directory directory exists"
        else
            warn "$workspace_directory directory missing"
        fi
    done
else
    fail "Python workspace missing"
fi

section "PYTHON VIRTUAL ENVIRONMENT"

PYTHON="$WORKSPACE/.venv/bin/python"

if [[ -x "$PYTHON" ]]; then
    pass "Virtual environment interpreter found"

    if "$PYTHON" -c '
import sys
assert sys.prefix != sys.base_prefix
assert sum([10, 20, 30]) == 60
print("Python version:", sys.version.split()[0])
print("Interpreter:", sys.executable)
'; then
        pass "Virtual environment execution successful"
    else
        fail "Virtual environment validation unsuccessful"
    fi

    if "$PYTHON" -m pip --version; then
        pass "Virtual environment pip available"
    else
        fail "Virtual environment pip unavailable"
    fi
else
    fail "Virtual environment interpreter missing"
fi

section "PYTHON GIT REPOSITORY"

if command -v git >/dev/null 2>&1 &&
    [[ -d "$WORKSPACE" ]]; then

    if git -C "$WORKSPACE" rev-parse \
        --is-inside-work-tree >/dev/null 2>&1; then

        pass "Python workspace belongs to a Git repository"
    else
        warn "Python workspace does not belong to a Git repository"
    fi
fi

section "VALIDATION SUMMARY"

echo "Passed:   $PASSED"
echo "Warnings: $WARNINGS"
echo "Failed:   $FAILED"
echo "Total:    $((PASSED + WARNINGS + FAILED))"

echo

if [[ "$FAILED" -gt 0 ]]; then
    echo "RESULT: FAILED"
    exit 1
elif [[ "$WARNINGS" -gt 0 ]]; then
    echo "RESULT: PASSED WITH WARNINGS"
    exit 0
else
    echo "RESULT: PASSED"
    exit 0
fi
