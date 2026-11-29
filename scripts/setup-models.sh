#!/usr/bin/env bash

set -euo pipefail

# Resolve repository root independently of working directory.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
MODELFILE_DIR="$REPO_ROOT/config/ollama"

echo "========================================"
echo "Local AI Development - Model Setup"
echo "========================================"

# Check prerequisites.
if ! command -v ollama >/dev/null 2>&1; then
    echo "ERROR: Ollama is not installed or unavailable."
    exit 1
fi

echo
echo "=== OLLAMA VERSION ==="
ollama --version

echo
echo "=== OLLAMA SERVICE CHECK ==="

if ! ollama list; then
    echo "ERROR: Cannot connect to the Ollama service."
    echo "Ensure Ollama is running before executing this script."
    exit 1
fi

# Verify required configuration files.
for model_file in \
    "$MODELFILE_DIR/Modelfile.coder-7b" \
    "$MODELFILE_DIR/Modelfile.coder-1.5b"
do
    if [[ ! -f "$model_file" ]]; then
        echo "ERROR: Missing Modelfile: $model_file"
        exit 1
    fi
done

# Require confirmation before downloading or updating models.
echo
echo "This script will download or update:"
echo "  qwen2.5-coder:7b"
echo "  qwen2.5-coder:1.5b"
echo
echo "It will create or update:"
echo "  local-coder:7b"
echo "  local-coder:1.5b"
echo
echo "Approximately 5.7 GB of model weights may be required."

read -r -p "Continue? [y/N]: " confirmation

case "$confirmation" in
    y|Y|yes|YES)
        ;;
    *)
        echo "Model setup cancelled."
        exit 0
        ;;
esac

echo
echo "=== DOWNLOAD CODING MODEL ==="
ollama pull qwen2.5-coder:7b

echo
echo "=== DOWNLOAD AUTOCOMPLETE MODEL ==="
ollama pull qwen2.5-coder:1.5b

echo
echo "=== CREATE OPTIMIZED CODING MODEL ==="

ollama create local-coder:7b \
    -f "$MODELFILE_DIR/Modelfile.coder-7b"

echo
echo "=== CREATE OPTIMIZED AUTOCOMPLETE MODEL ==="

ollama create local-coder:1.5b \
    -f "$MODELFILE_DIR/Modelfile.coder-1.5b"

# Validate registered model parameters.
validate_model() {
    local model_name="$1"
    local expected_threads="$2"
    local expected_context="$3"
    local model_parameters

    echo
    echo "=== VALIDATE $model_name ==="

    model_parameters="$(ollama show "$model_name" --parameters)"

    printf '%s\n' "$model_parameters"

    if ! grep -Eq \
        "^num_thread[[:space:]]+${expected_threads}[[:space:]]*$" \
        <<< "$model_parameters"; then
        echo "ERROR: Incorrect thread configuration."
        exit 1
    fi

    if ! grep -Eq \
        "^num_ctx[[:space:]]+${expected_context}[[:space:]]*$" \
        <<< "$model_parameters"; then
        echo "ERROR: Incorrect context configuration."
        exit 1
    fi

    echo "PASS: Model parameters validated."
}

validate_model local-coder:7b 4 4096
validate_model local-coder:1.5b 2 2048

echo
echo "=== INSTALLED MODELS ==="
ollama list

echo
echo "========================================"
echo "Model setup completed successfully."
echo "========================================"
echo "Coding model:       local-coder:7b"
echo "Autocomplete model: local-coder:1.5b"
echo "CPU threads:        4 + 2"
echo "Context lengths:    4096 + 2048"
echo
echo "Ollama service configuration was not modified."
echo "Runtime inference validation is a separate step."
