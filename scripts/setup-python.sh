#!/usr/bin/env bash

set -euo pipefail

WORKSPACE="${1:-$HOME/projects/python-learning}"

echo "========================================"
echo "Local AI Development - Python Setup"
echo "========================================"

echo
echo "=== PREREQUISITE VALIDATION ==="

for required_command in python3 git
do
    if ! command -v "$required_command" >/dev/null 2>&1; then
        echo "ERROR: Missing command: $required_command"
        exit 1
    fi
done

python3 --version
git --version

if ! python3 -c 'import venv' >/dev/null 2>&1; then
    echo "ERROR: Python venv module is unavailable."
    echo "On Ubuntu, install the python3-venv package."
    exit 1
fi

echo
echo "=== WORKSPACE CONFIGURATION ==="
echo "Workspace: $WORKSPACE"
echo
echo "Existing workspace files will be preserved."
echo "No system-wide Python packages will be installed."

confirmation=""
read -r -p "Continue? [y/N]: " confirmation || exit 1

case "$confirmation" in
    y|Y|yes|YES)
        ;;
    *)
        echo "Python setup cancelled."
        exit 0
        ;;
esac

echo
echo "=== CREATE WORKSPACE DIRECTORIES ==="

mkdir -p -- \
    "$WORKSPACE/lessons" \
    "$WORKSPACE/exercises" \
    "$WORKSPACE/projects" \
    "$WORKSPACE/notes"

WORKSPACE="$(cd -- "$WORKSPACE" && pwd)"

echo "PASS: Workspace directories available."

echo
echo "=== PYTHON VIRTUAL ENVIRONMENT ==="

if [[ -x "$WORKSPACE/.venv/bin/python" ]]; then
    echo "Existing virtual environment preserved."
elif [[ -e "$WORKSPACE/.venv" || -L "$WORKSPACE/.venv" ]]; then
    echo "ERROR: Existing .venv is incomplete."
    echo "Inspect it manually before continuing."
    exit 1
else
    python3 -m venv "$WORKSPACE/.venv"
    echo "PASS: Virtual environment created."
fi

PYTHON="$WORKSPACE/.venv/bin/python"

echo
echo "=== VALIDATE VIRTUAL ENVIRONMENT ==="

"$PYTHON" --version
"$PYTHON" -m pip --version

"$PYTHON" -c '
import sys

if sys.prefix == sys.base_prefix:
    raise SystemExit("ERROR: Interpreter is not in a virtual environment")

print("PASS: Virtual environment active")
print("Interpreter:", sys.executable)
'

echo
echo "=== CREATE PYTHON GITIGNORE ==="

if [[ ! -e "$WORKSPACE/.gitignore" && ! -L "$WORKSPACE/.gitignore" ]]; then
    cat > "$WORKSPACE/.gitignore" <<'GITIGNORE'
# Python virtual environments
.venv/
venv/

# Python generated files
__pycache__/
*.py[cod]
*.egg-info/
build/
dist/

# Testing and analysis caches
.pytest_cache/
.mypy_cache/
.ruff_cache/
.coverage
htmlcov/

# Environment variables and secrets
.env
.env.*
!.env.example

# Local IDE configuration
.vscode/

# Temporary files
*.log
*.tmp
GITIGNORE

    echo "PASS: Python .gitignore created."
else
    echo "Existing .gitignore preserved."
fi

echo
echo "=== CREATE PYTHON VERIFICATION PROGRAM ==="

HELLO_FILE="$WORKSPACE/lessons/hello_python.py"
HELLO_CREATED=false

if [[ ! -e "$HELLO_FILE" && ! -L "$HELLO_FILE" ]]; then
    cat > "$HELLO_FILE" <<'PYTHON'
import sys


def greet(name):
    message = f"Hello, {name}!"
    return message


name = "Python learner"
result = greet(name)

print(result)
print(f"Python version: {sys.version.split()[0]}")
print(f"Interpreter: {sys.executable}")
PYTHON

    HELLO_CREATED=true
    echo "PASS: Python verification program created."
else
    echo "Existing verification program preserved."
fi

echo
echo "=== GIT REPOSITORY INITIALIZATION ==="

if [[ -e "$WORKSPACE/.git" || -L "$WORKSPACE/.git" ]]; then
    echo "Existing Git metadata preserved."

    git -C "$WORKSPACE" rev-parse --is-inside-work-tree
elif git -C "$WORKSPACE" rev-parse --is-inside-work-tree \
    >/dev/null 2>&1; then
    echo "Workspace belongs to an existing parent repository."
    echo "Skipping nested Git repository initialization."
else
    git -C "$WORKSPACE" init -b main
    echo "PASS: Local Git repository initialized."
fi

echo
echo "=== PYTHON EXECUTION VALIDATION ==="

"$PYTHON" -c '
assert sum([10, 20, 30]) == 60
print("PASS: Python execution validated.")
'

if [[ "$HELLO_CREATED" == true ]]; then
    "$PYTHON" "$HELLO_FILE"
else
    echo "Existing verification program not executed."
fi

echo
echo "========================================"
echo "Python workspace setup completed."
echo "========================================"
echo "Workspace:   $WORKSPACE"
echo "Interpreter: $PYTHON"

echo
echo "To activate the virtual environment:"
printf '  source %q\n' "$WORKSPACE/.venv/bin/activate"

echo
echo "To open the workspace in VS Code:"
printf '  code %q\n' "$WORKSPACE"

echo
echo "Select .venv/bin/python as the VS Code interpreter."
echo "No Git commits or remote repositories were created."
