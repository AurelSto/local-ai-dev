#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$REPO_ROOT"

echo "=== REQUIRED COMMANDS ==="

for cmd in git bash shellcheck python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "FAIL: $cmd unavailable"
        exit 1
    fi
    echo "PASS: $cmd available"
done

echo
echo "=== SHELL SCRIPT VALIDATION ==="

for script in benchmarks/*.sh scripts/*.sh; do
    bash -n "$script"
    shellcheck "$script"
    echo "PASS: $script"
done

echo
echo "=== REQUIRED CONFIGURATION FILES ==="

for file in \
    config/continue/config.yaml \
    config/vscode/settings.json \
    config/vscode/extensions.txt \
    config/ollama/Modelfile.coder-7b \
    config/ollama/Modelfile.coder-1.5b
do
    if [[ ! -s "$file" ]]; then
        echo "FAIL: $file missing or empty"
        exit 1
    fi
    echo "PASS: $file"
done

echo
echo "=== JSON AND YAML VALIDATION ==="

python3 - <<'PYTHON'
import json
from pathlib import Path

import yaml

json_files = [Path("config/vscode/settings.json")]

yaml_files = [
    Path("config/continue/config.yaml"),
    *sorted(Path(".github/ISSUE_TEMPLATE").glob("*.yml")),
    *sorted(Path(".github/workflows").glob("*.yml")),
    *sorted(Path(".github/workflows").glob("*.yaml")),
]

for path in json_files:
    with path.open(encoding="utf-8") as file:
        json.load(file)
    print(f"PASS: {path}")

for path in yaml_files:
    with path.open(encoding="utf-8") as file:
        list(yaml.safe_load_all(file))
    print(f"PASS: {path}")
PYTHON

echo
echo "RESULT: PASSED"
