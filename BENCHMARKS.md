# Performance Benchmarks

## 1. Overview

This document presents the performance evaluation and optimization
of a CPU-bound local AI development environment using Ollama,
Continue, and Visual Studio Code.

The primary objectives were:

- Evaluate instruction-based coding models.
- Identify a suitable programming tutor model.
- Achieve responsive inline code completion.
- Enable concurrent coding and autocomplete inference.
- Maintain sufficient system memory headroom.
- Preserve existing homelab service availability.
- Avoid unnecessary infrastructure changes.

All measurements were collected during the configuration and
validation of the reference deployment.

Results represent individual measurements rather than
statistically averaged benchmark runs.

---

## 2. Benchmark Environment

### 2.1 Hardware

| Component | Specification |
|---|---|
| Processor | Intel Core i5-9500 |
| Physical cores | 6 |
| Logical CPUs | 6 |
| Hyper-Threading | Not supported |
| Installed RAM | 16 GB DDR4 |
| Usable RAM | 14.53 GiB |
| Swap | 4 GiB |
| Integrated graphics | Intel UHD 630 |
| Dedicated GPU | None |
| Inference execution | CPU |

### 2.2 Software

| Component | Version |
|---|---|
| Operating system | Ubuntu 26.04.1 LTS |
| Ollama | 0.40.14 |
| Visual Studio Code | 1.147.0 |
| Continue | 2.0.0 |
| Python | 3.14.4 |
| Git | 2.53.0 |

### 2.3 Background Workload

The reference host also operates existing Docker-based services,
including:

- AnythingLLM
- Immich
- Paperless-ngx
- Stirling PDF
- Uptime Kuma
- Supporting infrastructure services

Microsoft Edge and Visual Studio Code were running during
the development environment validation.

The benchmarks therefore represent a shared workstation
environment rather than a dedicated inference server.

### 2.4 Measurement Tools

| Tool | Purpose |
|---|---|
| Ollama API | Request duration and token generation metrics |
| ollama ps | Model residency and reported loaded size |
| ollama show | Model configuration inspection |
| free | Available RAM and swap allocation |
| vmstat | CPU activity, runnable tasks, and swap activity |
| /proc/pressure/memory | Linux memory pressure |
| /proc/PID/smaps_rollup | Process memory accounting |
| docker stats | Container resource observations |
| journalctl | Inference logs and request diagnostics |
| code --status | IDE process inspection |

### 2.5 Metric Definitions

| Metric | Description |
|---|---|
| Total duration | Complete Ollama API request duration |
| Load duration | Time spent loading or preparing the model |
| Prompt evaluation speed | Input tokens evaluated per second |
| Generation speed | Output tokens generated per second |
| Available RAM | Linux estimate of memory available for new workloads |
| Swap usage | Memory currently allocated in swap |
| Memory PSI | Time spent stalled because of memory pressure |

Ollama API duration values are reported in nanoseconds.

Generation speed is calculated as:

    eval_count / (eval_duration / 1000000000)

Swap allocation alone does not establish active memory
contention. Swap-in, swap-out, I/O wait, and memory pressure
must also be considered.

---

## 3. Initial Model Evaluation

### 3.1 Candidate Models

| Model | Quantization | Download Size | Intended Role |
|---|---|---:|---|
| qwen3:4b | Q4_K_M | 2.5 GB | Programming tutor |
| qwen2.5-coder:7b | Q4_K_M | 4.7 GB | Coding and debugging |
| qwen2.5-coder:1.5b | Q4_K_M | 986 MB | Autocomplete |

The initial design used three distinct models.

Subsequent validation consolidated the tutor and coding
profiles onto the same 7B coding model.

### 3.2 Qwen3 4B Initial Benchmark

| Metric | Result |
|---|---:|
| Generated tokens | 1982 |
| Total duration | 235 s |
| Model load duration | 3.58 s |
| Prompt evaluation speed | 68.93 t/s |
| Generation speed | 8.57 t/s |
| Reported loaded size | 3.2 GB |
| Context length | 4096 |

The initial benchmark demonstrated acceptable raw generation
speed for a small CPU-bound model.

However, subsequent tutor tests revealed excessive reasoning
output and inconsistent handling of non-thinking requests.

### 3.3 Qwen3 Reasoning Evaluation

The following controlled user prompt was used in later tutor tests:

    Explain Python for loops to a beginner. Use one practical
    example. Give me a small exercise without revealing its
    solution. Keep your entire response under 150 words.

| Test | Generated Tokens | Generation Speed | Total Duration |
|---|---:|---:|---:|
| Initial Continue tutor request | 436 | 8.47 t/s | ~60 s |
| Continue request with think:false configured | 567 | 5.45 t/s | ~150 s |
| Direct Ollama chat with think:false | 582 | 10.46 t/s | 57.42 s |
| Raw prompt with explicit thinking delimiters | 260 | 10.67 t/s | 30.35 s |
| Direct request with /no_think | 768 | 10.31 t/s | 76.13 s |

Observed issues included:

- Reasoning appearing in the visible response.
- Literal closing thinking delimiters in generated content.
- Excessive generated tokens for simple questions.
- Increased latency caused by unnecessary reasoning.
- One request reaching the output token limit without
  delivering the final answer.

Model template inspection identified an unconditional
thinking-block opening in the assistant response template.

This was considered a possible contributing factor, but
the exact root cause was not conclusively established.

The results apply to the tested model and Ollama version,
not to all Qwen3 deployments.

### 3.4 Qwen2.5-Coder 7B Tutor Evaluation

The 7B coding model was evaluated using the same controlled
tutor prompt and equivalent tutor instructions.

| Metric | Cold Request | Warm Request |
|---|---:|---:|
| Generated tokens | 130 | 149 |
| Total duration | 39.10 s | 24.18 s |
| Model load duration | 16.28 s | ~0.001 s |
| Generation speed | 6.49 t/s | 6.22 t/s |
| Reported loaded size | 5.1 GB | 5.1 GB |
| Context length | 4096 | 4096 |

Both requests produced suitable beginner-oriented explanations
and exercises without visible reasoning leakage.

The warm request benefited from prompt caching and should not
be interpreted as an uncached request benchmark.

### 3.5 Tutor Model Selection

| Criterion | Qwen3 4B | Qwen2.5-Coder 7B |
|---|---|---|
| Raw token generation | Faster | Slower |
| Response conciseness | Inconsistent | Better in tested prompts |
| Visible reasoning leakage | Observed | Not observed |
| Programming tutor suitability | Inconsistent | Validated |
| Additional model residency | Required | Shared with coding profile |
| Final selection | Not selected | Selected |

The larger coding model was selected because its practical
response behavior was more suitable for programming education.

The decision prioritized end-to-end response usefulness over
raw token generation throughput.

The original Qwen3 model was retained in the local registry
but removed from the active Continue configuration.

---

## 4. Standalone Autocomplete Evaluation

### 4.1 Fill-in-the-Middle Benchmark

The 1.5B coding model was evaluated using a Python function
completion task.

The benchmark used the following model parameters:

| Parameter | Value |
|---|---:|
| Context length | 2048 |
| Maximum generated tokens | 64 |
| Temperature | 0.1 |
| Prompt format | Fill-in-the-middle |
| Streaming | Disabled |

Benchmark prompt:

```text
<|fim_prefix|>def calculate_average(numbers):
    <|fim_suffix|>

print(calculate_average([10, 20, 30]))<|fim_middle|>
```

### 4.2 Initial Cold Autocomplete Request

| Metric | Result |
|---|---:|
| Generated tokens | 27 |
| Prompt tokens | 26 |
| Total duration | 3.45 s |
| Model load duration | 2.33 s |
| Generation duration | 0.924 s |
| Generation speed | 29.22 t/s |
| Reported loaded size | 1.1 GB |
| Available RAM | 6.3 GiB |

The generated completion included an empty-list guard and
correct average calculation for normal numeric input.

Returning zero for an empty input was a model-selected
behavior rather than an explicit benchmark requirement.

### 4.3 Warm Autocomplete With Both Models Resident

| Metric | Result |
|---|---:|
| Generated tokens | 17 |
| Total duration | 0.797 s |
| Model load duration | 0.000672 s |
| Generation speed | 28.93 t/s |
| Available RAM | 3.8 GiB |
| Memory pressure after request | 0.00% |

Both the 7B coding model and the 1.5B autocomplete model
remained loaded during the test.

The completion correctly calculated the average for non-empty
input but did not include an empty-list guard.

This established acceptable standalone autocomplete latency
with both models resident.

However, model residency alone does not establish acceptable
performance during simultaneous inference.

---

## 5. Dual-Model Residency Validation

### 5.1 Objective

Before enabling concurrent inference, both coding models
were loaded simultaneously to establish whether the host
could accommodate their combined memory requirements.

The Ollama service was configured with:

| Parameter | Value |
|---|---:|
| OLLAMA_MAX_LOADED_MODELS | 2 |
| OLLAMA_NUM_PARALLEL | 1 |
| OLLAMA_CONTEXT_LENGTH | 4096 |
| OLLAMA_KEEP_ALIVE | 5m |

The coding model used a context length of 4096 tokens,
while the autocomplete model used 2048 tokens.

### 5.2 Model Residency Results

| System State | Available RAM |
|---|---:|
| Idle development environment | 9.2 GiB |
| After loading the 7B coding model | 4.8 GiB |
| After loading both coding models | 3.7 GiB |

| Model | Reported Loaded Size | Context |
|---|---:|---:|
| qwen2.5-coder:7b | 5.1 GB | 4096 |
| qwen2.5-coder:1.5b | 1.1 GB | 2048 |
| Combined | Approximately 6.2 GB | Independent |

Swap allocation remained unchanged at approximately
2.4 GiB throughout the model loading test.

Following model initialization, sampled CPU activity
returned to predominantly idle operation.

Both models remained resident simultaneously without
requiring existing Docker services to be stopped.

### 5.3 Acceptance Criteria

| Criterion | Target | Result |
|---|---|---|
| Both models simultaneously resident | Required | PASS |
| Available RAM | At least 2 GiB | PASS |
| Sustained swap-out activity | None | PASS |
| Existing Docker services stopped | None | PASS |

Dual-model residency was therefore considered feasible.

The next validation stage evaluated whether the models
could execute inference simultaneously without unacceptable
performance degradation.

---

## 6. Concurrent Inference - Baseline

### 6.1 Test Methodology

Both original coding models were preloaded before
executing overlapping inference requests.

The benchmark procedure was:

1. Load the 7B coding model with a 4096-token context.
2. Load the 1.5B autocomplete model with a 2048-token context.
3. Start system resource monitoring using vmstat.
4. Submit an asynchronous coding model chat request.
5. Wait five seconds.
6. Submit a fill-in-the-middle autocomplete request.
7. Wait for both requests to complete.
8. Collect API response metrics and system observations.

Both models used their default inference thread allocation.

### 6.2 Coding Workload

Exact user prompt:

```text
Explain Python functions, arguments, return values, and variable scope to a beginner. Include practical examples. Use approximately 200 words.
```

| Parameter | Value |
|---|---:|
| Model | qwen2.5-coder:7b |
| Context length | 4096 |
| Maximum generated tokens | 350 |
| Temperature | 0.3 |
| Keep-alive | 10 minutes |
| Streaming | Disabled |
| Inference threads | 6 |

### 6.3 Autocomplete Workload

The same fill-in-the-middle prompt from Section 4
was used for the concurrent autocomplete request.

| Parameter | Value |
|---|---:|
| Model | qwen2.5-coder:1.5b |
| Context length | 2048 |
| Maximum generated tokens | 64 |
| Temperature | 0.1 |
| Keep-alive | 10 minutes |
| Streaming | Disabled |
| Inference threads | 6 |

### 6.4 Baseline Results

| Metric | Coding Model | Autocomplete Model |
|---|---:|---:|
| Inference threads | 6 | 6 |
| Generated tokens | 307 | 19 |
| Generation duration | 91.71 s | 43.24 s |
| Generation speed | 3.35 t/s | 0.44 t/s |
| Total request duration | 93.48 s | 46.68 s |

System observations:

| Metric | Observed Result |
|---|---|
| CPU utilization during overlap | Approximately 100% |
| Runnable tasks during overlap | 12-16 |
| Available RAM after benchmark | 3.7 GiB |
| Swap allocation | Approximately 2.4 GiB |
| Sustained swap-out | Not observed |
| Memory PSI after benchmark | 0.00% |

Both requests produced usable responses.

However, autocomplete latency was unacceptable for
interactive software development.

### 6.5 Baseline Acceptance Criteria

| Criterion | Target | Actual | Result |
|---|---:|---:|---|
| Concurrent autocomplete request | Under 3 s | 46.68 s | FAIL |
| Concurrent coding generation | Above 4 t/s | 3.35 t/s | FAIL |
| Available RAM | At least 2 GiB | 3.7 GiB | PASS |
| Sustained swap-out | None | Not observed | PASS |

The baseline configuration failed the interactive
performance requirements despite maintaining sufficient
available memory.

---

## 7. Bottleneck Investigation

### 7.1 CPU Topology

The host CPU topology was inspected and confirmed
to contain six physical cores and six logical CPUs.

There was no additional simultaneous multithreading
capacity available.

Ollama runner inspection identified six configured
inference threads for each loaded model.

### 7.2 Thread Oversubscription

```mermaid
flowchart TB
    CODER["7B Coding Model - 6 Threads"]
    AUTO["1.5B Autocomplete Model - 6 Threads"]

    CODER --> SCHED["Linux CPU Scheduler"]
    AUTO --> SCHED

    SCHED --> CPU["6 Logical CPUs"]
    CPU --> BOTTLENECK["12 Inference Threads"]

    BOTTLENECK --> LATENCY["Severe Autocomplete Latency"]

    style BOTTLENECK fill:#dc2626,stroke:#b91c1c,color:#fff
    style LATENCY fill:#dc2626,stroke:#b91c1c,color:#fff
```

The combined configured inference worker count was
twice the number of available logical CPUs.

During overlapping inference, Linux reported approximately
12-16 runnable tasks and nearly complete CPU utilization.

### 7.3 Memory Investigation

Memory diagnostics did not indicate sustained memory
contention as the primary explanation for the slowdown.

The following observations supported this assessment:

- Available RAM remained approximately 3.7 GiB.
- Swap allocation remained stable.
- Sustained swap-out was not observed.
- No significant sustained I/O wait was identified.
- Post-benchmark memory pressure was zero.

This does not establish that memory bandwidth had no
effect on inference performance.

However, CPU thread contention was identified as the
primary actionable bottleneck.

### 7.4 Optimization Strategy

The selected optimization was to reduce inference
thread oversubscription through workload-specific
thread allocation.

Alternative infrastructure changes were deliberately
avoided until the thread allocation strategy had
been evaluated.

These included:

- Disabling swap.
- Changing system swappiness.
- Introducing CPU affinity.
- Applying CPU scheduling priority changes.
- Stopping existing Docker services.
- Introducing additional inference servers.
- Increasing the context window.
- Replacing the selected coding models.

---

## 8. Concurrent Inference - Optimized

### 8.1 Thread Allocation

The optimized configuration distributed inference
threads according to workload requirements.

| Model | Baseline Threads | Optimized Threads |
|---|---:|---:|
| 7B coding model | 6 | 4 |
| 1.5B autocomplete model | 6 | 2 |
| Combined inference workers | 12 | 6 |
| Available logical CPUs | 6 | 6 |
| Configured worker-to-CPU ratio | 2:1 | 1:1 |

```mermaid
flowchart TB
    CODER["7B Coding Model - 4 Threads"]
    AUTO["1.5B Autocomplete Model - 2 Threads"]

    CODER --> SCHED["Linux CPU Scheduler"]
    AUTO --> SCHED

    SCHED --> CPU["6 Logical CPUs"]
    CPU --> RESULT["6 Configured Inference Threads"]

    RESULT --> RESPONSIVE["Responsive Concurrent Inference"]

    style RESULT fill:#059669,stroke:#047857,color:#fff
    style RESPONSIVE fill:#059669,stroke:#047857,color:#fff
```

The configuration reduces the combined inference
worker count without assigning exclusive CPU cores.

The operating system remains responsible for scheduling
all inference workers and background processes.

### 8.2 Controlled Retest

The baseline concurrent benchmark was repeated with
the following changes:

- Coding model num_thread set to 4.
- Autocomplete model num_thread set to 2.

The same user prompts, context lengths, temperature
settings, maximum output lengths, and five-second
request start offset were retained.

Both models were preloaded using the new thread settings.

Ollama runner arguments and inference logs were inspected
to confirm that the requested thread counts were active.

### 8.3 Optimized Results

| Metric | Coding Model | Autocomplete Model |
|---|---:|---:|
| Inference threads | 4 | 2 |
| Generated tokens | 322 | 17 |
| Generation duration | 52.03 s | 1.44 s |
| Generation speed | 6.19 t/s | 11.79 t/s |
| Total request duration | 54.31 s | 2.12 s |

System observations:

| Metric | Observed Result |
|---|---|
| CPU utilization during coding alone | Approximately 67% |
| CPU utilization during overlap | Approximately 100% |
| Runnable tasks during coding | Approximately 4 |
| Runnable tasks during overlap | Approximately 6 |
| Available RAM | 3.7 GiB |
| Swap allocation | Approximately 2.4 GiB |
| Sustained swap-out | Not observed |
| Memory PSI after benchmark | 0.00% |

Both models returned usable responses.

The autocomplete completion correctly calculated
the average for non-empty numeric input.

### 8.4 Acceptance Criteria

| Criterion | Target | Actual | Result |
|---|---:|---:|---|
| Concurrent autocomplete request | Under 3 s | 2.12 s | PASS |
| Concurrent coding generation | Above 4 t/s | 6.19 t/s | PASS |
| Available RAM | At least 2 GiB | 3.7 GiB | PASS |
| Sustained swap-out | None | Not observed | PASS |

All predefined performance and resource acceptance
criteria were met in the optimized test.

---

## 9. Performance Comparison

### 9.1 Before and After Optimization

| Metric | Baseline 6+6 | Optimized 4+2 | Improvement |
|---|---:|---:|---:|
| Autocomplete request duration | 46.68 s | 2.12 s | 95.5% reduction |
| Coding request duration | 93.48 s | 54.31 s | 41.9% reduction |
| Coding generation speed | 3.35 t/s | 6.19 t/s | 84.8% increase |
| Autocomplete generation speed | 0.44 t/s | 11.79 t/s | Approximately 26.8x |
| Available RAM | 3.7 GiB | 3.7 GiB | Unchanged |
| Swap allocation | 2.4 GiB | 2.4 GiB | Unchanged |

Percentage improvements are calculated from the
rounded values presented in the comparison table.

### 9.2 Concurrent Autocomplete Latency

Lower values are better.

```text
Baseline  46.68 s | ###############################################
Optimized  2.12 s | ##
```

### 9.3 Concurrent Coding Generation Speed

Higher values are better.

```text
Baseline  3.35 t/s | ###########################
Optimized 6.19 t/s | ##################################################
```

### 9.4 Interpretation

Reducing the combined inference worker count improved
both interactive latency and coding generation throughput
in the tested concurrent workload.

The improvement was achieved without:

- Additional hardware.
- Reduced model parameter counts.
- Reduced context lengths.
- Stopping existing infrastructure services.
- Introducing another inference backend.
- Changing operating system memory management.

The generated token counts differed between benchmark
runs. Total response durations therefore reflect both
generation throughput and response length.

The measurements support the selected configuration,
but do not establish that 4+2 is universally optimal.

Repeated measurements and alternative thread allocations
would be required for a broader performance characterization.

---

## 10. Persistent Model Optimization

### 10.1 Rationale

The optimized thread allocation was initially tested
through per-request Ollama API parameters.

To make the configuration reusable across sessions,
custom model aliases were created with persistent
inference settings.

### 10.2 Coding Model Definition

File: config/ollama/Modelfile.coder-7b

```dockerfile
FROM qwen2.5-coder:7b

PARAMETER num_thread 4
PARAMETER num_ctx 4096
```

### 10.3 Autocomplete Model Definition

File: config/ollama/Modelfile.coder-1.5b

```dockerfile
FROM qwen2.5-coder:1.5b

PARAMETER num_thread 2
PARAMETER num_ctx 2048
```

### 10.4 Model Alias Creation

```bash
ollama create local-coder:7b \
  -f config/ollama/Modelfile.coder-7b

ollama create local-coder:1.5b \
  -f config/ollama/Modelfile.coder-1.5b
```

### 10.5 Persistence Validation

The original coding models were unloaded and the
optimized aliases were loaded without explicitly
passing num_thread or num_ctx in API requests.

The resulting Ollama runner configurations were inspected.

| Alias | Expected Threads | Observed Threads | Result |
|---|---:|---:|---|
| local-coder:7b | 4 | 4 | PASS |
| local-coder:1.5b | 2 | 2 | PASS |

| Alias | Expected Context | Observed Context | Result |
|---|---:|---:|---|
| local-coder:7b | 4096 | 4096 | PASS |
| local-coder:1.5b | 2048 | 2048 | PASS |

Both aliases remained simultaneously resident.

Available RAM remained approximately 3.7 GiB, with
no significant post-load memory pressure observed.

### 10.6 Storage Efficiency

The custom model aliases reuse the original model
weight blobs within the Ollama model registry.

Creating the aliases does not require maintaining
independent copies of the original model weights.

This preserves storage efficiency while enabling
model-specific inference configuration.

### 10.7 Engineering Takeaway

On the reference six-core CPU-bound host, the
workload-specific 4+2 thread allocation resolved
the observed concurrent inference bottleneck.

Persisting these settings through Ollama Modelfiles
allows the IDE to use the optimized configuration
without depending on client-side thread overrides.

Subsequent end-to-end IDE validation was required
to confirm that the direct API benchmark improvements
translated into practical development usability.

---

## 11. End-to-End IDE Validation

### 11.1 Objective

Direct API benchmarks established the feasibility
of concurrent inference with optimized CPU thread
allocation.

The next stage evaluated the complete development
workflow through Visual Studio Code and Continue.

The validation covered:

- Programming tutor responses.
- Code generation and debugging.
- Applying suggested code changes.
- Inline code editing.
- Inline autocomplete.
- Concurrent chat and autocomplete.
- Desktop responsiveness.

### 11.2 Programming Tutor Performance

The same controlled programming tutor prompt
from Section 3 was used for the comparison.

| Metric | Original Configuration | Optimized Configuration |
|---|---:|---:|
| Inference threads | 6 | 4 |
| Evaluated input tokens | 110 | 119 |
| Generated tokens | 182 | 153 |
| Generation speed | 5.16 t/s | 5.83 t/s |
| Request duration | 38.45 s | 30.71 s |
| Visible reasoning leakage | None | None |
| Response quality | Accepted | Accepted |

Both configurations produced appropriate beginner-level
explanations and exercises.

The optimized configuration delivered a shorter response
with higher measured generation throughput.

Differences in generated tokens, prompt caching, and
background workload prevent attributing the entire
improvement exclusively to thread allocation.

### 11.3 Coding and Debugging Validation

The coding assistant was evaluated against a Python
function containing two intentional functional bugs.

```python
def calculate_average(numbers):
    total = 0

    for number in numbers:
        total = number

    return total / len(numbers)


print(calculate_average([10, 20, 30]))
print(calculate_average([]))
```

The expected findings were:

1. Incorrect accumulation of numeric values.
2. Division by zero when the input list is empty.

The original implementation overwrites the accumulated
value during each iteration.

For the example input, it calculates 30 / 3 instead
of 60 / 3.

The empty-list case raises ZeroDivisionError.

The coding assistant successfully identified both bugs
and proposed a corrected implementation.

```python
def calculate_average(numbers):
    if not numbers:
        return 0

    total = 0

    for number in numbers:
        total += number

    return total / len(numbers)
```

The corrected function was applied through Continue and
executed successfully.

Observed output:

```text
20.0
0
```

Returning zero for an empty list was an implementation
decision made by the model. It is not a mathematical
definition of the arithmetic mean of an empty collection.

Production implementations should define the expected
empty-input behavior explicitly.

### 11.4 Coding Assistant Performance

| Metric | Pre-Optimization Retest | Optimized Configuration |
|---|---:|---:|
| Inference threads | 6 | 4 |
| Evaluated input tokens | 188 | 199 |
| Generated tokens | 522 | 357 |
| Generation speed | 5.09 t/s | 5.73 t/s |
| HTTP request duration | ~120 s | ~80 s |
| Functional bug detection | PASS | PASS |

The optimized configuration produced a shorter response
while retaining the required functional corrections.

These results are not a controlled CPU-only comparison.

Generated response lengths, model loading behavior,
prompt caching, and background workloads may differ.

Some repetitive explanations remained in the generated
responses.

Explicit output constraints remain useful when requesting
focused coding assistance.

### 11.5 Inline Editing and Apply Validation

The Continue apply functionality was validated using
the proposed bug corrections.

The suggested changes were reviewed and accepted,
after which the Python script executed successfully.

Inline editing was subsequently tested by requesting
replacement of the explicit accumulation loop with
Python's built-in sum function.

The resulting function was equivalent to:

```python
def calculate_average(numbers):
    if not numbers:
        return 0

    return sum(numbers) / len(numbers)
```

The edited implementation preserved the selected
empty-input behavior.

| Operation | Result |
|---|---|
| Identify intentional functional bugs | PASS |
| Generate corrected implementation | PASS |
| Preview suggested changes | PASS |
| Apply selected changes | PASS |
| Execute corrected Python script | PASS |
| Inline refactoring | PASS |
| Preserve existing tested behavior | PASS |

The validation was limited to the tested example and
does not establish general correctness of generated code.

---

## 12. Inline Autocomplete Validation

### 12.1 Configuration

| Parameter | Value |
|---|---|
| Model | local-coder:1.5b |
| Inference threads | 2 |
| Context length | 2048 |
| Maximum output tokens | 128 |
| Temperature | 0.1 |
| Debounce delay | 750 ms |
| Maximum prompt tokens | 1024 |
| Keep-alive | 300 s |

The autocomplete model uses a smaller context and
output budget than the instruction-based coding model.

### 12.2 Standalone IDE Requests

Successful warm autocomplete HTTP request durations:

| Request | Duration |
|---|---:|
| 1 | 1.060 s |
| 2 | 0.664 s |
| 3 | 0.613 s |
| 4 | 0.833 s |
| 5 | 0.785 s |
| Average | 0.791 s |

These measurements represent Ollama HTTP request durations,
not complete user-interface interaction latency.

Including the configured debounce interval produces
an approximate combined duration of 1.54 seconds.

Additional client-side overhead is not included.

### 12.3 Request Cancellation Observations

Two initial autocomplete requests returned HTTP 500.

Their recorded durations were approximately:

- 7.10 seconds.
- 3.19 seconds.

Ollama logs showed request cancellation activity.

Cancellation was considered a plausible explanation,
particularly during model loading or continued typing.

The exact client-side cancellation trigger was not
conclusively established.

Subsequent autocomplete requests completed successfully.

The failed requests are excluded from successful-request
latency averages.

### 12.4 Functional Validation

Autocomplete suggestions were validated directly
within the VS Code editor.

Observed successful operations included:

- Completion of partial Python expressions.
- Generation of function-body fragments.
- Suggestion of empty-list handling.
- Acceptance of ghost-text suggestions using Tab.
- Insertion of generated code into the active file.

Suggestions were not generated after every editor
change or partial expression.

This is consistent with the observed context-dependent
autocomplete behavior, but individual suppression
decisions were not independently investigated.

---

## 13. Concurrent IDE Performance

### 13.1 Test Scenario

Both optimized model aliases were preloaded.

A programming tutor request was submitted while
additional Python code was entered in the editor.

The objective was to validate overlapping inference
through the actual Continue integration rather than
direct API requests alone.

### 13.2 Programming Tutor Results

| Metric | Result |
|---|---:|
| Model | local-coder:7b |
| Inference threads | 4 |
| Evaluated prompt tokens | 113 |
| Generated tokens | 478 |
| Generation duration | 89.22 s |
| Generation speed | 5.35 t/s |
| Logged HTTP request duration | ~90 s |

A subsequent short generation request was also observed.

Its purpose was not independently confirmed, although
automatic chat title generation was considered possible.

### 13.3 Concurrent Autocomplete Results

Successful autocomplete request durations:

| Request | Duration |
|---|---:|
| 1 | 2.89 s |
| 2 | 1.46 s |
| 3 | 1.39 s |
| 4 | 1.22 s |
| 5 | 1.51 s |
| 6 | 1.19 s |
| Mean | 1.61 s |
| Minimum | 1.19 s |
| Maximum | 2.89 s |

One additional request returned HTTP 500 after
approximately 3.08 seconds.

The mean reported above includes only successful
requests.

### 13.4 Estimated Interaction Latency

| Component | Estimated Duration |
|---|---:|
| Mean successful autocomplete API request | 1.61 s |
| Configured debounce interval | 0.75 s |
| Combined estimate | 2.36 s |

The combined estimate is not a measured end-to-end
editor latency.

Client processing, rendering, cancellation behavior,
and scheduling can affect the actual perceived delay.

### 13.5 Standalone and Concurrent Comparison

| Metric | Standalone | Concurrent |
|---|---:|---:|
| Tutor generation speed | 5.83 t/s | 5.35 t/s |
| Mean successful autocomplete API latency | 0.79 s | 1.61 s |
| Estimated autocomplete with debounce | 1.54 s | 2.36 s |

Concurrent operation introduced additional autocomplete
latency, but the observed suggestions remained usable.

Tutor generation throughput decreased by approximately
8.2% between the observed standalone and concurrent
IDE tests.

### 13.6 Resource Observations

| Metric | Result |
|---|---|
| Coding model resident | Yes |
| Autocomplete model resident | Yes |
| Coding inference threads | 4 |
| Autocomplete inference threads | 2 |
| Available RAM after workload | 2.9 GiB |
| Swap allocation | Approximately 2.3 GiB |
| Post-test memory PSI | 0.00% |
| Desktop responsiveness | Subjectively accepted |
| Autocomplete usefulness | Subjectively accepted |

The operator confirmed that the desktop and IDE remained
responsive during the tested concurrent workload.

The findings establish practical usability for this
short-duration scenario, not guaranteed latency under
all workloads.

---

## 14. Memory Management Investigation

### 14.1 Swap Allocation Observations

During earlier coding assistant validation, allocated
swap increased as models were loaded and unloaded.

A diagnostic investigation was performed to determine
whether this represented ongoing memory contention.

At one inspection point:

| Metric | Observation |
|---|---|
| Available RAM | 4.2 GiB |
| Allocated swap | Approximately 2.9 GiB |
| Total swap capacity | 4 GiB |
| System swappiness | 60 |
| Loaded coding model process RSS | Approximately 4.8 GiB |
| Short-term memory PSI | 0.00% |
| Sustained swap-out | Not observed |
| Significant I/O wait | Not observed |

Several desktop and Docker application processes
contained swapped-out memory.

The loaded inference runner was not among the largest
observed swap consumers.

### 14.2 Interpretation

Allocated swap can remain in use after a period of
memory pressure has ended.

Consequently, allocated swap should not be interpreted
as proof that active inference is currently experiencing
memory contention.

The investigation found no evidence of sustained
swap activity or memory stalls during the sampled
diagnostic interval.

This did not constitute continuous monitoring of
all previous inference requests.

### 14.3 Final Memory Management Decision

The following settings remained unchanged:

- Existing 4 GiB swap allocation.
- Linux swappiness of 60.
- Default CPU scheduling priorities.
- Existing Docker service configuration.
- Default operating system cache management.

The decision was based on measured resource observations
rather than attempting to eliminate swap allocation
as an isolated metric.

### 14.4 Memory Budget Summary

| System State | Available RAM |
|---|---:|
| Idle optimized development environment | 9.2 GiB |
| Coding model loaded | 4.8 GiB |
| Both coding models resident | 3.7 GiB |
| After optimized API concurrency benchmark | 3.7 GiB |
| After concurrent IDE validation | 2.9 GiB |
| After standalone AnythingLLM validation | 3.8 GiB |

These values represent snapshots collected at different
validation stages.

They are not a controlled allocation breakdown or
continuous memory usage trace.

---

## 15. IDE Resource Optimization

### 15.1 Visual Studio Code Configuration

The editor was configured to reduce unnecessary
background functionality.

Configuration changes included:

- Disabling VS Code telemetry.
- Disabling workbench experiments.
- Disabling selected visual effects.
- Disabling automatic Git fetching.
- Excluding common generated dependency directories
  from file watching.
- Disabling built-in VS Code AI functionality.
- Retaining the Python development extensions.
- Retaining hardware-accelerated desktop rendering.

The objective was to avoid redundant functionality
while preserving normal development capabilities.

### 15.2 Redundant Editor Window

An additional empty VS Code window was identified
during process inspection.

Closing the unused window produced the following
process memory observations.

| Metric | Before | After |
|---|---:|---:|
| VS Code proportional set size | 1567.30 MiB | 1351.63 MiB |
| VS Code proportional swap | 364.23 MiB | 150.06 MiB |

The measured reductions were approximately:

- 216 MiB of proportional resident memory.
- 214 MiB of proportional swap allocation.

These were process snapshots rather than a controlled
memory benchmark.

The Ollama model also unloaded during the associated
system observation period.

The increase in overall available system memory
cannot therefore be attributed solely to closing
the additional editor window.

### 15.3 Built-In AI Functionality

Process inspection identified a built-in Copilot
runtime despite the absence of a separately installed
Copilot extension.

The following VS Code setting was enabled:

```json
{
    "chat.disableAIFeatures": true
}
```

After restarting VS Code, the previously observed
Copilot runtime and agent-host processes were no
longer present in the process inspection.

Continue remained operational.

No definitive memory saving was established because
the restart changed application memory and cache state.

The verified outcome was the removal of the observed
redundant background AI processes.

---

## 16. Existing Infrastructure Compatibility

### 16.1 Docker Service Validation

The existing Docker infrastructure remained operational
throughout development environment testing.

A final infrastructure inspection identified:

| Metric | Result |
|---|---|
| Running Docker containers | 14 |
| Configured container health checks | Healthy |
| Approximate reported container memory | 1.56 GiB |
| Ollama service | Active |
| Available host RAM | 2.9 GiB |
| Memory PSI after IDE workload | 0.00% |

Container memory values are point-in-time observations.

They should not be interpreted as peak memory
requirements or complete process memory accounting.

### 16.2 AnythingLLM Functional Validation

The existing AnythingLLM installation was tested
after completing the IDE integration.

The existing model and application configuration
were retained.

Test prompt:

    Explain the difference between Docker containers and
    virtual machines. Provide a simple practical example.
    Keep your response under 150 words.

| Metric | Result |
|---|---:|
| Model | qwen2.5:7b |
| Inference threads | 6 observed |
| Context length | 4096 |
| Evaluated prompt tokens | 637 |
| Generated tokens | 71 |
| Prompt evaluation duration | 18.92 s |
| Generation duration | 11.84 s |
| Generation speed | 5.91 t/s |
| Total HTTP request duration | 46.91 s |
| Available RAM after request | 3.8 GiB |
| Functional response | Accepted |

The model was loaded from a cold state.

The request completed successfully through the
existing Docker host gateway connection.

### 16.3 Compatibility Boundaries

Standalone AnythingLLM operation remained functional.

However, inference involving AnythingLLM and Continue
at the same time was not benchmarked.

The existing AnythingLLM model can allocate all six
CPU inference threads.

Concurrent operation with the optimized coding models
may therefore reintroduce CPU contention or trigger
model eviction.

The validated coexistence scope is shared infrastructure
operation and standalone functionality, not unrestricted
three-model concurrent inference.

---

## 17. Final Acceptance Criteria

| Validation Area | Result |
|---|---|
| Programming tutor response quality | PASS |
| Coding assistant functional debugging | PASS |
| Apply suggested changes | PASS |
| Inline editing | PASS |
| Warm standalone autocomplete | PASS |
| Dual-model memory residency | PASS |
| Concurrent API autocomplete under 3 s | PASS |
| Concurrent API coding speed above 4 t/s | PASS |
| Available RAM after concurrent workload above 2 GiB | PASS |
| No sustained swap-out in sampled optimized API test | PASS |
| Concurrent IDE inference | PASS |
| Subjective desktop responsiveness | PASS |
| Persistent inference thread configuration | PASS |
| Python execution and debugging | PASS |
| Local Git workflow | PASS |
| Existing Docker infrastructure operation | PASS |
| Standalone AnythingLLM operation | PASS |
| Concurrent AnythingLLM and IDE inference | NOT TESTED |
| Long-duration inference stress testing | NOT TESTED |
| Agent and Plan workflows | NOT VALIDATED |
| Comprehensive external network security | NOT AUDITED |

---

## 18. Benchmark Limitations

The following limitations apply to the documented results:

- Most measurements represent individual benchmark runs.
- Output token counts differ between model responses.
- Prompt caching affects some warm request measurements.
- Model loading adds latency to cold requests.
- Background workstation activity was not fully controlled.
- Available memory was measured at selected checkpoints.
- Memory PSI was not continuously recorded for every test.
- Successful autocomplete averages exclude failed requests.
- Complete user-interface latency was not instrumented.
- Response quality was evaluated using selected examples.
- Alternative thread allocations were not exhaustively tested.
- Long-duration stability was not evaluated.
- Original raw logs are not included in this repository.

The results demonstrate feasibility and measured improvement
on the reference deployment.

They should not be interpreted as universal performance
guarantees or statistically significant comparisons.

---

## 19. Engineering Conclusions

The validation process established that a six-core CPU
and 16 GB RAM can support a practical local AI-assisted
development workflow under the tested workload.

The most significant findings were:

1. Raw generation throughput alone is insufficient
   for selecting a programming tutor.

2. Reusing the same model for tutoring and coding
   reduces redundant model residency.

3. Small dedicated autocomplete models provide
   faster interactive completion.

4. Concurrent model residency does not guarantee
   acceptable concurrent inference performance.

5. CPU thread oversubscription can severely degrade
   latency-sensitive autocomplete workloads.

6. Workload-specific thread allocation can improve
   both responsiveness and coding throughput.

7. Persistent model aliases provide reproducible
   inference settings across client sessions.

8. Swap allocation alone is not a sufficient
   indicator of active memory pressure.

9. Existing self-hosted infrastructure can remain
   operational without deploying another AI backend.

10. Direct API performance must be complemented
    by real application workflow validation.

### Final Reference Configuration

| Setting | Value |
|---|---|
| Coding model | local-coder:7b |
| Coding inference threads | 4 |
| Coding context length | 4096 |
| Autocomplete model | local-coder:1.5b |
| Autocomplete inference threads | 2 |
| Autocomplete context length | 2048 |
| Maximum loaded models | 2 |
| Parallel requests per model | 1 |
| Default model keep-alive | 5 minutes |
| Autocomplete debounce | 750 ms |
| Existing AnythingLLM model | qwen2.5:7b |
| Inference execution | CPU |
| Hardware upgrades required | None for tested workload |

### Final Performance Summary

| Metric | Result |
|---|---:|
| Concurrent API autocomplete latency reduction | 95.5% |
| Concurrent API coding throughput increase | 84.8% |
| Optimized concurrent API autocomplete latency | 2.12 s |
| Optimized concurrent API coding throughput | 6.19 t/s |
| Actual concurrent IDE tutor throughput | 5.35 t/s |
| Mean successful concurrent IDE autocomplete API latency | 1.61 s |
| Available RAM after concurrent IDE validation | 2.9 GiB |

The final configuration was selected based on
measured usability, resource availability, and
compatibility with existing infrastructure.

No additional hardware or inference service was
required for the validated workflow.

---

## 20. Automated Benchmark Reproducibility

### 20.1 Purpose

The original concurrent inference investigation
was performed manually to identify the primary
performance bottleneck and establish an optimized
CPU thread allocation strategy.

A subsequent automated benchmark was executed
to verify that the performance improvements
could be reproduced using the repository's
benchmark automation.

The automated benchmark was completed on
26 November 2026.

The original benchmark measurements have been
preserved for comparison.

### 20.2 Benchmark Automation

The benchmark is implemented in:

`benchmarks/concurrent-inference.sh`

The following command executes both baseline
and optimized benchmark configurations:

```bash
./benchmarks/concurrent-inference.sh compare
```

The benchmark requires explicit user confirmation
before executing inference workloads.

The following execution modes are supported:

| Mode | Description |
|---|---|
| baseline | Execute the original thread configuration |
| optimized | Execute the optimized thread configuration |
| compare | Execute and compare both configurations |

The benchmark uses the original Qwen Coder models
with explicit request-level inference parameters.

This allows the thread configurations to be
compared without modifying the persistent
optimized model definitions.

### 20.3 Execution Environment

| Parameter | Value |
|---|---|
| Processor | Intel Core i5-9500 |
| Physical cores | 6 |
| Logical processors | 6 |
| Installed RAM | 16 GB |
| Configured swap | 4 GiB |
| Ollama version | 0.40.14 |
| Inference execution | CPU |
| Coding model | qwen2.5-coder:7b |
| Autocomplete model | qwen2.5-coder:1.5b |
| Coding context length | 4096 |
| Autocomplete context length | 2048 |
| Benchmark model keep-alive | 10 minutes |
| Running Docker containers | 14 |
| IDE during benchmark | Closed |

The IDE was closed to prevent background
autocomplete requests from interfering with
the benchmark.

The existing Docker infrastructure remained
running throughout the benchmark.

No additional hardware, operating system tuning,
or persistent Ollama configuration changes
were required.

### 20.4 Benchmark Configurations

| Parameter | Baseline | Optimized |
|---|---:|---:|
| Coding inference threads | 6 | 4 |
| Autocomplete inference threads | 6 | 2 |
| Combined configured inference threads | 12 | 6 |
| Available logical processors | 6 | 6 |
| Configured thread-to-core ratio | 200% | 100% |
| Coding context length | 4096 | 4096 |
| Autocomplete context length | 2048 | 2048 |

Both models were preloaded before each benchmark.

The autocomplete request was initiated
approximately five seconds after the coding
request was launched.

The thread settings control inference parallelism.
They do not establish dedicated CPU affinity
or exclusive processor ownership.

### 20.5 Automated Benchmark Results

#### Coding Model

| Metric | Baseline | Optimized |
|---|---:|---:|
| Generated tokens | 288 | 344 |
| Prompt tokens | 58 | 58 |
| Prompt evaluation duration | 1.593 s | 2.235 s |
| Generation duration | 88.095 s | 55.111 s |
| Total API duration | 89.692 s | 57.350 s |
| Generation throughput | 3.269 t/s | 6.242 t/s |
| Completion reason | stop | stop |

The optimized coding configuration generated
56 additional tokens while completing its
request approximately 32 seconds faster.

#### Autocomplete Model

| Metric | Baseline | Optimized |
|---|---:|---:|
| Generated tokens | 17 | 19 |
| Prompt tokens | 26 | 26 |
| Prompt evaluation duration | 3.945 s | 0.546 s |
| Generation duration | 42.112 s | 1.527 s |
| Total API duration | 46.065 s | 2.076 s |
| Generation throughput | 0.404 t/s | 12.441 t/s |
| Completion reason | stop | stop |

#### Performance Improvement

| Metric | Improvement |
|---|---:|
| Coding throughput increase | 90.93% |
| Coding total API duration reduction | 36.06% |
| Autocomplete throughput increase | 2981.90% |
| Autocomplete total API duration reduction | 95.49% |
| Autocomplete request speedup | Approximately 22.2x |

Percentage calculations use the original
unrounded response metrics.

Generation throughput is calculated independently
from total request duration.

### 20.6 Comparison with Original Manual Benchmark

| Metric | Original Manual | Automated |
|---|---:|---:|
| Baseline coding throughput | 3.35 t/s | 3.27 t/s |
| Optimized coding throughput | 6.19 t/s | 6.24 t/s |
| Baseline autocomplete API duration | 46.68 s | 46.06 s |
| Optimized autocomplete API duration | 2.117 s | 2.076 s |
| Autocomplete latency reduction | 95.46% | 95.49% |

All four primary performance measurements
were reproduced within approximately 2.4%
of the original manual benchmark values.

This provides additional evidence supporting
the selected CPU thread allocation strategy
on the tested hardware.

The measurements represent two observations,
not a statistically controlled benchmark series.

### 20.7 Effective Runtime Thread Verification

Requested thread allocations were independently
verified using the Ollama service journal.

The runner startup arguments, reported thread
configuration and threadpool initialization
messages confirmed the intended settings.

| Configuration | Generation Threads | Batch Threads | Context |
|---|---:|---:|---:|
| Baseline coding | 6 | 6 | 4096 |
| Baseline autocomplete | 6 | 6 | 2048 |
| Optimized coding | 4 | 4 | 4096 |
| Optimized autocomplete | 2 | 2 | 2048 |

The effective runtime configuration matched
the benchmark request parameters.

The API completion timestamps and request
durations also supported overlapping request
execution in both benchmark configurations.

### 20.8 Resource Monitoring

System resource activity was collected using
one-second vmstat sampling.

The initial historical vmstat report was
excluded when assessing interval activity.

#### CPU Utilization

| Metric | Baseline | Optimized |
|---|---:|---:|
| Typical coding-only runnable tasks | 6 | 4 |
| Typical overlapping runnable tasks | 12 | 6 |
| Peak sampled runnable tasks | 19 | 10 |
| Typical coding-only CPU utilization | Approximately 100% | Approximately 67-70% |
| CPU utilization during request overlap | Approximately 100% | Approximately 100% |

Runnable task counts represent system-wide
activity and are not exclusive measurements
of inference worker threads.

The observed scheduling behavior strongly
supports CPU oversubscription as the primary
performance bottleneck in the baseline
configuration.

#### Memory Utilization

| Metric | Baseline | Optimized |
|---|---:|---:|
| Available RAM before inference | 3.7 GiB | 3.7 GiB |
| Available RAM after inference | 3.6 GiB | 3.6 GiB |
| Swap allocation before inference | 2.1 GiB | 2.1 GiB |
| Swap allocation after inference | 2.1 GiB | 2.1 GiB |
| Resident models | 2 | 2 |

Both benchmark configurations exhibited
occasional swap-in activity without sustained
swap-out activity.

The optimized benchmark exhibited a brief
swap-in sample of 3268 KiB/s.

No sustained swapping pattern was observed.

Post-benchmark memory pressure averages
were zero across the reported sampling windows.

### 20.9 Generated Response Quality

Both coding responses addressed the requested
beginner-level Python programming concepts:

- Functions.
- Arguments.
- Return values.
- Variable scope.
- Practical examples.

The optimized response contained minor
educational limitations, including unnecessary
use of a global declaration and shadowing of
a Python built-in function name.

Both autocomplete responses provided a valid
average calculation for non-empty numeric lists.

The baseline completion did not handle
empty input.

The optimized completion included an empty-list
guard that returned zero.

Returning zero for empty input is a design
decision rather than a mathematically defined
average.

Generated examples were reviewed for
functional correctness but were not executed
as part of the benchmark validation.

Differences in generated output quality
cannot be attributed directly to the
thread allocation strategy.

### 20.10 Automated Artifact Validation

The completed benchmark generated 25 files,
including 14 JSON artifacts.

The generated artifacts include:

- Original API request payloads.
- Raw API response payloads.
- Model preload responses.
- Model residency snapshots.
- Memory utilization snapshots.
- System resource monitoring logs.
- Calculated benchmark metrics.
- Automated performance comparison report.

An independent validation procedure confirmed:

- Presence of both benchmark result directories.
- Presence of all expected artifact files.
- Valid JSON syntax for all 14 JSON files.
- Correct requested thread allocations.
- Correct requested context lengths.
- Successful completion of all four inference requests.
- Positive generation token counts and durations.
- Agreement between independently calculated
  metrics and recorded benchmark metrics.
- Correct latency reduction and throughput calculations.
- Preservation of the benchmark script checksum.
- Exclusion of generated benchmark artifacts from Git.

Generated artifacts remain local under:

`benchmarks/results/`

Raw responses and system monitoring logs
are not included in the public repository.

### 20.11 Infrastructure Preservation

Post-benchmark verification confirmed:

| Verification | Result |
|---|---|
| Installed model names and IDs | Unchanged |
| Optimized coding model parameters | Unchanged |
| Optimized autocomplete model parameters | Unchanged |
| Repository Modelfile checksums | Unchanged |
| Benchmark script checksum | Unchanged |
| Ollama service | Active |
| Ollama API | Accessible |
| Ollama environment configuration | Consistent |
| Background benchmark monitoring processes | None detected |
| Running Docker containers | 14 |
| Reported container health | 8 healthy |
| Containers without reported health status | 6 running |

Container uptime remained consistent with
the pre-benchmark infrastructure state.

No container restart attributable to the
benchmark was observed.

The benchmark models remained resident
temporarily according to the requested
keep-alive duration.

Full memory reclamation after model expiration
was not independently measured during this
verification.

Container status checks do not constitute
complete application-level functional testing.

### 20.12 Performance Acceptance Criteria

| Acceptance Criterion | Target | Actual | Result |
|---|---:|---:|---|
| Optimized coding generation throughput | >4 t/s | 6.24 t/s | PASS |
| Optimized autocomplete API duration | <3 s | 2.08 s | PASS |
| Concurrent model residency | 2 models | 2 models | PASS |
| Persistent model configuration | Preserved | Preserved | PASS |
| Sustained swap-out activity | None | None observed | PASS |

The automated benchmark satisfied the
defined performance acceptance criteria.

Both performance targets were exceeded
without requiring additional hardware.

### 20.13 Validation Limitations

The automated benchmark successfully
completed and all expected result artifacts
were independently validated.

The original benchmark process exit code
was not captured separately from the
successful completion output.

Additional limitations include:

- One measured run per configuration.
- Different generated token counts.
- Potential differences in model cache behavior.
- Fixed baseline-first execution order.
- Background operating system and container activity.
- No statistical confidence intervals.
- No independent application-level testing of every
  existing container during benchmark execution.
- No direct measurement of end-to-end IDE latency
  during this automated benchmark.

The automated benchmark measures direct
Ollama API performance rather than
complete IDE interaction latency.

No universal performance guarantees
are implied.

### 20.14 Engineering Conclusion

The automated benchmark independently
reproduced the central performance findings
of the original manual investigation.

Reducing the combined inference thread
allocation from 12 to 6 significantly
improved concurrent inference behavior
on the tested six-core processor.

The optimized configuration achieved:

- Approximately 6.24 coding tokens per second.
- Approximately 2.08 seconds of autocomplete
  API latency during concurrent coding inference.
- Approximately 95.49% autocomplete latency reduction.
- Approximately 90.93% coding throughput improvement.
- Stable memory allocation across both configurations.

The results provide additional evidence
supporting the use of a four-thread coding
model and a two-thread autocomplete model
for the validated local development workload.

The original optimized configuration
remains unchanged.

---

## Related Documentation

- [Repository Overview](README.md)
- [Architecture Overview](ARCHITECTURE.md)
- [Installation Guide](INSTALLATION.md)
- [Troubleshooting](TROUBLESHOOTING.md)
- [Shared AI Infrastructure](https://github.com/AurelSto/local-ai)
