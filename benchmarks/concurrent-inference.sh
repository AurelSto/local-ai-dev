#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

MODE="${1:-compare}"
API="http://127.0.0.1:11434"

CODING_MODEL="qwen2.5-coder:7b"
AUTOCOMPLETE_MODEL="qwen2.5-coder:1.5b"

RESULTS_ROOT="$SCRIPT_DIR/results"

case "$MODE" in
    baseline|optimized|compare)
        ;;
    *)
        echo "Usage: $0 [baseline|optimized|compare]"
        exit 1
        ;;
esac

echo "========================================"
echo "Local AI - Concurrent Inference Benchmark"
echo "========================================"

for required_command in curl python3 ollama vmstat
do
    if ! command -v "$required_command" >/dev/null 2>&1; then
        echo "ERROR: Missing command: $required_command"
        exit 1
    fi
done

export OLLAMA_HOST="$API"

echo
echo "=== OLLAMA API VALIDATION ==="

curl -fsS \
    --connect-timeout 3 \
    --max-time 10 \
    "$API/api/version"

echo
echo
echo "=== REQUIRED MODELS ==="

ollama show "$CODING_MODEL" >/dev/null
ollama show "$AUTOCOMPLETE_MODEL" >/dev/null

echo "PASS: Both benchmark models are installed."

echo
echo "=== CURRENT MODEL RESIDENCY ==="
ollama ps

echo
echo "Benchmark mode: $MODE"
echo
echo "This benchmark will generate CPU and memory load."
echo "It may change model residency and evict idle models."
echo "Do not run while other Ollama requests are active."
echo "Pause IDE autocomplete and other AI workloads."
echo
echo "No persistent model or service settings will be changed."

confirmation=""
read -r -p "Continue? [y/N]: " confirmation || exit 1

case "$confirmation" in
    y|Y|yes|YES)
        ;;
    *)
        echo "Benchmark cancelled."
        exit 0
        ;;
esac

mkdir -p -- "$RESULTS_ROOT"

RUN_DIR="$(mktemp -d \
    "$RESULTS_ROOT/$(date +%Y%m%d-%H%M%S)-XXXXXX")"

VMSTAT_PID=""
CODING_PID=""

cleanup() {
    if [[ -n "$VMSTAT_PID" ]]; then
        kill "$VMSTAT_PID" 2>/dev/null || true
        wait "$VMSTAT_PID" 2>/dev/null || true
    fi

    if [[ -n "$CODING_PID" ]]; then
        kill "$CODING_PID" 2>/dev/null || true
        wait "$CODING_PID" 2>/dev/null || true
    fi
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

check_response() {
    python3 - "$1" <<'PYTHON'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as file:
    data = json.load(file)

if data.get("error"):
    raise SystemExit(data["error"])

if data.get("done") is not True:
    raise SystemExit("ERROR: Incomplete Ollama response")
PYTHON
}

preload_model() {
    local model_name="$1"
    local threads="$2"
    local context="$3"
    local output_file="$4"

    python3 - "$model_name" "$threads" "$context" <<'PYTHON' |
import json
import sys

print(json.dumps({
    "model": sys.argv[1],
    "stream": False,
    "keep_alive": "10m",
    "options": {
        "num_thread": int(sys.argv[2]),
        "num_ctx": int(sys.argv[3])
    }
}))
PYTHON
    curl -fsS \
        --connect-timeout 5 \
        --max-time 300 \
        -H 'Content-Type: application/json' \
        --data-binary @- \
        "$API/api/generate" > "$output_file"

    check_response "$output_file"
}

run_benchmark() {
    local test_name="$1"
    local coding_threads="$2"
    local autocomplete_threads="$3"

    local test_dir="$RUN_DIR/$test_name"

    mkdir -p -- "$test_dir"

    echo
    echo "========================================"
    echo "BENCHMARK: $test_name"
    echo "Coding threads: $coding_threads"
    echo "Autocomplete threads: $autocomplete_threads"
    echo "========================================"

    # Unload only the models used by this benchmark.
    ollama stop "$CODING_MODEL"
    ollama stop "$AUTOCOMPLETE_MODEL"

    echo
    echo "=== PRELOAD CODING MODEL ==="

    preload_model \
        "$CODING_MODEL" \
        "$coding_threads" \
        4096 \
        "$test_dir/preload-coding.json"

    echo
    echo "=== PRELOAD AUTOCOMPLETE MODEL ==="

    preload_model \
        "$AUTOCOMPLETE_MODEL" \
        "$autocomplete_threads" \
        2048 \
        "$test_dir/preload-autocomplete.json"

    echo
    echo "=== MODEL RESIDENCY ==="

    ollama ps | tee "$test_dir/residency-before.txt"

    if ! grep -Fq "$CODING_MODEL" \
        "$test_dir/residency-before.txt" ||
       ! grep -Fq "$AUTOCOMPLETE_MODEL" \
        "$test_dir/residency-before.txt"; then

        echo "ERROR: Both models must be resident."
        echo "Review memory capacity and Ollama model limits."
        exit 1
    fi

    echo
    echo "=== MEMORY BEFORE BENCHMARK ==="
    free -h | tee "$test_dir/memory-before.txt"

    python3 - \
        "$CODING_MODEL" \
        "$coding_threads" \
        > "$test_dir/coding-request.json" <<'PYTHON'
import json
import sys

prompt = (
    "Explain Python functions, arguments, return values, "
    "and variable scope to a beginner. Include practical "
    "examples. Use approximately 200 words."
)

print(json.dumps({
    "model": sys.argv[1],
    "messages": [
        {"role": "user", "content": prompt}
    ],
    "stream": False,
    "keep_alive": "10m",
    "options": {
        "num_ctx": 4096,
        "num_thread": int(sys.argv[2]),
        "num_predict": 350,
        "temperature": 0.3
    }
}, indent=2))
PYTHON

    python3 - \
        "$AUTOCOMPLETE_MODEL" \
        "$autocomplete_threads" \
        > "$test_dir/autocomplete-request.json" <<'PYTHON'
import json
import sys

prompt = (
    "<|fim_prefix|>def calculate_average(numbers):\n"
    "    <|fim_suffix|>\n\n"
    "print(calculate_average([10, 20, 30]))"
    "<|fim_middle|>"
)

print(json.dumps({
    "model": sys.argv[1],
    "prompt": prompt,
    "raw": True,
    "stream": False,
    "keep_alive": "10m",
    "options": {
        "num_ctx": 2048,
        "num_thread": int(sys.argv[2]),
        "num_predict": 64,
        "temperature": 0.1
    }
}, indent=2))
PYTHON

    echo
    echo "=== START SYSTEM MONITORING ==="

    vmstat 1 > "$test_dir/vmstat.log" &
    VMSTAT_PID=$!

    echo
    echo "=== START CODING REQUEST ==="

    curl -fsS \
        --connect-timeout 5 \
        --max-time 600 \
        -H 'Content-Type: application/json' \
        --data-binary "@$test_dir/coding-request.json" \
        "$API/api/chat" > "$test_dir/coding-response.json" &

    CODING_PID=$!

    sleep 5

    if ! kill -0 "$CODING_PID" 2>/dev/null; then
        echo "ERROR: Coding request is no longer running."
        echo "Concurrent workload could not be established."
        exit 1
    fi

    echo
    echo "=== START CONCURRENT AUTOCOMPLETE REQUEST ==="

    curl -fsS \
        --connect-timeout 5 \
        --max-time 600 \
        -H 'Content-Type: application/json' \
        --data-binary "@$test_dir/autocomplete-request.json" \
        "$API/api/generate" \
        > "$test_dir/autocomplete-response.json"

    echo
    echo "=== WAIT FOR CODING REQUEST ==="

    wait "$CODING_PID"
    CODING_PID=""

    kill "$VMSTAT_PID" 2>/dev/null || true
    wait "$VMSTAT_PID" 2>/dev/null || true
    VMSTAT_PID=""

    check_response "$test_dir/coding-response.json"
    check_response "$test_dir/autocomplete-response.json"

    echo
    echo "=== MODEL RESIDENCY AFTER BENCHMARK ==="
    ollama ps | tee "$test_dir/residency-after.txt"

    echo
    echo "=== MEMORY AFTER BENCHMARK ==="
    free -h | tee "$test_dir/memory-after.txt"

    echo
    echo "=== BENCHMARK RESULTS ==="

    python3 - "$test_dir" <<'PYTHON' |
import json
import sys
from pathlib import Path

directory = Path(sys.argv[1])
results = {}

for name in ("coding", "autocomplete"):
    response = directory / f"{name}-response.json"
    data = json.loads(response.read_text())

    tokens = data["eval_count"]
    duration = data["eval_duration"] / 1e9

    if tokens <= 0 or duration <= 0:
        raise SystemExit("ERROR: Invalid generation metrics")

    results[name] = {
        "generated_tokens": tokens,
        "generation_seconds": duration,
        "tokens_per_second": tokens / duration,
        "total_seconds": data["total_duration"] / 1e9,
        "load_seconds": data.get("load_duration", 0) / 1e9,
        "prompt_tokens": data.get("prompt_eval_count", 0),
        "prompt_seconds": data.get("prompt_eval_duration", 0) / 1e9,
        "done_reason": data.get("done_reason", "unknown")
    }

print(json.dumps(results, indent=2))
PYTHON
    tee "$test_dir/metrics.json"

    echo
    echo "Results saved to: $test_dir"
}

case "$MODE" in
    baseline)
        run_benchmark baseline 6 6
        ;;
    optimized)
        run_benchmark optimized 4 2
        ;;
    compare)
        run_benchmark baseline 6 6
        run_benchmark optimized 4 2
        ;;
esac

if [[ "$MODE" == compare ]]; then
    echo
    echo "=== BASELINE VS OPTIMIZED COMPARISON ==="

    python3 - "$RUN_DIR" <<'PYTHON' |
import json
import sys
from pathlib import Path

directory = Path(sys.argv[1])

baseline = json.loads(
    (directory / "baseline/metrics.json").read_text()
)

optimized = json.loads(
    (directory / "optimized/metrics.json").read_text()
)

for name in ("coding", "autocomplete"):
    before = baseline[name]
    after = optimized[name]

    latency_reduction = (
        1 - after["total_seconds"] / before["total_seconds"]
    ) * 100

    throughput_increase = (
        after["tokens_per_second"] / before["tokens_per_second"] - 1
    ) * 100

    print(f"\n{name.upper()}")
    print(f"Baseline duration:    {before['total_seconds']:.2f} s")
    print(f"Optimized duration:   {after['total_seconds']:.2f} s")
    print(f"Latency reduction:    {latency_reduction:.2f}%")
    print(f"Baseline throughput:  {before['tokens_per_second']:.2f} t/s")
    print(f"Optimized throughput: {after['tokens_per_second']:.2f} t/s")
    print(f"Throughput increase:  {throughput_increase:.2f}%")

print("\nResults represent individual benchmark runs.")
print("Generated token counts and cache behavior may differ.")
PYTHON
    tee "$RUN_DIR/comparison.txt"
fi

echo
echo "========================================"
echo "Benchmark completed successfully."
echo "========================================"
echo "Results directory: $RUN_DIR"
echo
echo "Persistent Ollama settings were not modified."
echo "Benchmark models may remain loaded for 10 minutes."
echo "Review generated responses for functional correctness."
