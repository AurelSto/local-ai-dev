# Performance Benchmarks

## 1. Scope and environment

The initial evaluations focused on CPU-only programming assistance, inline completion and concurrent inference using Ollama and Continue. Historical measurements from November 2026 use 16 GB RAM (14.53 GiB usable); December 2–3 evaluations follow an upgrade to 32 GB (30.25 GiB usable). Both use an Intel Core i5-9500, six cores and six logical CPUs, UHD 630 integrated graphics, no dedicated inference GPU, 4 GiB swap and Ollama 0.40.14. The November software reference is Ubuntu 26.04.1 LTS, VS Code 1.147.0, Continue 2.0.0, Python 3.14.4 and Git 2.53.0. Existing Docker services remained running; the automated November benchmark used a closed IDE, unlike the interactive evaluations.

API durations are Ollama-reported seconds (nanosecond fields divided by 1e9). Generation throughput is eval_count divided by generation duration, not total request duration. Available RAM, swap and memory pressure are sampled using free, vmstat and /proc/pressure/memory; runner settings and HTTP timings are inspected through the service journal. Exclude the first historical vmstat row when assessing interval activity. Allocated swap is not proof of active swapping. Model residency is not proof of simultaneous generation.

## 2. Model selection and initial completion

All three original candidates used Q4_K_M quantization: qwen3:4b (2.5 GB), qwen2.5-coder:7b (4.7 GB) and qwen2.5-coder:1.5b (986 MB). Qwen3 initially generated 1982 tokens in 235 s at 8.57 t/s (load 3.58 s, prompt 68.93 t/s, resident 3.2 GB, context 4096).

Tutor prompt: Explain Python for loops to a beginner. Use one practical example. Give me a small exercise without revealing its solution. Keep your entire response under 150 words.

| Qwen3 test | Output tokens | Generation t/s | Total s |
|---|---:|---:|---:|
| Initial Continue | 436 | 8.47 | ~60 |
| Continue think:false | 567 | 5.45 | ~150 |
| Direct chat think:false | 582 | 10.46 | 57.42 |
| Raw thinking delimiters | 260 | 10.67 | 30.35 |
| /no_think | 768 | 10.31 | 76.13 |

Visible reasoning, literal delimiters, excessive output and an incomplete answer at the token limit made Qwen3 unsuitable for the tested tutor workflow. Template inspection found an unconditional thinking-block opening; causality was not established. The 7B coder produced suitable explanations without visible reasoning leakage: cold 130 tokens, 39.10 s, load 16.28 s, 6.49 t/s; warm 149 tokens, 24.18 s, load ~0.001 s, 6.22 t/s. Warm prompt caching limits comparison. Tutor and coding profiles therefore share the 7B model; Qwen3 was retained in the registry.

Initial autocomplete used the 1.5B model, context 2048, maximum 64 tokens, temperature 0.1, nonstreaming FIM prompt:

```text
<|fim_prefix|>def calculate_average(numbers):
    <|fim_suffix|>

print(calculate_average([10, 20, 30]))<|fim_middle|>
```

Cold: 27 output/26 input tokens, 3.45 s total, 2.33 s load, 0.924 s generation, 29.22 t/s, 6.3 GiB available. Warm with both models resident: 17 tokens, 0.797 s total, 0.000672 s load, 28.93 t/s, 3.8 GiB available, post-test PSI zero. Cold completion included an empty-list guard; warm completion did not. Returning zero for empty input is a design choice, not a mathematical mean.

## 3. November concurrent API optimization

Both base models were preloaded. Coding context 4096, max output 350, temperature 0.3; autocomplete context 2048, max output 64, temperature 0.1. Requests were nonstreaming with 10-minute keep-alive. Start coding, wait five seconds, start the FIM request above, collect both responses and resource samples. Coding prompt: Explain Python functions, arguments, return values, and variable scope to a beginner. Include practical examples. Use approximately 200 words.

| Metric | Manual 6+6 | Manual 4+2 | Automated 6+6 | Automated 4+2 |
|---|---:|---:|---:|---:|
| Coding output tokens | 307 | 322 | 288 | 344 |
| Coding generation s | 91.71 | 52.03 | 88.095 | 55.111 |
| Coding total s | 93.48 | 54.31 | 89.692 | 57.350 |
| Coding t/s | 3.35 | 6.19 | 3.269 | 6.242 |
| Completion output tokens | 19 | 17 | 17 | 19 |
| Completion generation s | 43.24 | 1.44 | 42.112 | 1.527 |
| Completion total s | 46.68 | 2.117 | 46.065 | 2.076 |
| Completion t/s | 0.44 | 11.79 | 0.404 | 12.441 |

Automated runs used 58 coding and 26 autocomplete input tokens; prompt evaluation times were 1.593/2.235 s and 3.945/0.546 s respectively (baseline/optimized). All four completed with reason stop. Manual optimization reduced autocomplete latency 95.5%, coding duration 41.9% and increased coding throughput 84.8%. Automated improvements were 95.49%, 36.06% and 90.93% respectively; autocomplete throughput increased 2981.90%. Four primary measurements reproduced within approximately 2.4% of the manual results.

The 6+6 configuration oversubscribed six logical CPUs, with 12–16 runnable tasks during manual overlap and near 100% CPU. With 4+2, approximately four tasks ran during coding and six during overlap; coding alone used ~67% CPU. Automated typical overlap tasks were 12 versus 6, peaks 19 versus 10. Manual available RAM stayed 3.7 GiB, swap ~2.4 GiB. Automated available RAM 3.7 before/3.6 after, swap 2.1 GiB unchanged. Occasional swap-in (including 3268 KiB/s optimized sample) did not establish sustained swap-out; post-test PSI zero. Evidence supports CPU contention as the primary actionable bottleneck, not exclusion of memory bandwidth effects.

Historical acceptance: coding >4 t/s, autocomplete <3 s, available RAM >=2 GiB and no sustained swap-out in manual tests. Baseline failed both speed targets; optimized passed. Automated optimized run also passed residency and configuration-preservation checks. Both generated useful responses, but automated examples were reviewed rather than executed; minor educational issues and missing baseline empty-input handling remained.

Persistent aliases local-coder:7b (4 threads, 4096 context) and local-coder:1.5b (2 threads, 2048 context) reuse base weights. Runner inspection confirmed requested generation and batch threads and contexts, including alias loads without explicit overrides. Thread counts are not CPU affinity. No swap, scheduler or Docker tuning was required. See [installation](INSTALLATION.md).

## 4. Reproduction and evidence

Run from the repository root after reviewing the script, ensuring sufficient memory, both base models, two-model residency and idle shared inference clients. Pause IDE autocomplete. The benchmark requires confirmation, may evict resident models and generates substantial CPU load.

```bash
./benchmarks/concurrent-inference.sh baseline
./benchmarks/concurrent-inference.sh optimized
./benchmarks/concurrent-inference.sh compare
```

Compare is the default and runs baseline first. The script unloads benchmark models, preloads both, checks residency, monitors resources and launches overlapping requests with explicit thread settings without changing aliases. Results under ignored `benchmarks/results/` contain preload, request and response JSON, residency and memory snapshots, vmstat logs, metrics and comparison report. Latency reduction = (1 - optimized/baseline) × 100%; throughput increase = (optimized/baseline - 1) × 100%.

November 26 validation checked 25 artifacts including 14 valid JSON files, requested parameters, successful responses, positive durations/counts, independently calculated metrics, script checksum and Git exclusions. Model IDs, alias parameters, Modelfile checksums and service environment were preserved. All 14 containers remained running (8 healthy, 6 without health checks); no attributable restart or leftover monitoring process was observed. Original benchmark process exit code and eventual memory reclamation were not independently captured. Status checks are not full application tests.

After benchmarking, inspect `ollama ps`; if idle and no longer needed, stop the base models using `ollama stop qwen2.5-coder:7b` and `ollama stop qwen2.5-coder:1.5b`. Resume paused clients; no normal service restart or model deletion is needed.

## 5. November IDE and infrastructure validation

| IDE metric | Original | Optimized |
|---|---:|---:|
| Tutor input/output tokens | 110/182 | 119/153 |
| Tutor t/s | 5.16 | 5.83 |
| Tutor duration s | 38.45 | 30.71 |
| Debug input/output tokens | 188/522 | 199/357 |
| Debug t/s | 5.09 | 5.73 |
| Debug HTTP s | ~120 | ~80 |

Both tutor responses accepted. Coding identified incorrect accumulation (`total = number`) and division by zero for empty input. Applied correction and subsequent sum-based refactoring produced 20.0 and 0 for the reference inputs. Python execution, debugging, local Git, preview/apply and inline editing passed for the tested workflow.

Autocomplete profile: context 2048, max output 128, temperature 0.1, debounce 750 ms, prompt budget 1024, keep-alive 300 s. Successful standalone HTTP durations: 1.060, 0.664, 0.613, 0.833, 0.785 s (mean 0.791). Two HTTP 500 responses at 7.10 and 3.19 s had cancellation activity; exact cause unconfirmed. Ghost text and Tab acceptance worked, but suggestions were context-dependent.

Concurrent tutor: 113 input/478 output tokens, 89.22 s generation, 5.35 t/s, ~90 s HTTP. Successful autocomplete durations: 2.89, 1.46, 1.39, 1.22, 1.51, 1.19 s (mean 1.61); one HTTP 500 at 3.08 s. Successful-only means plus debounce estimate 1.54 s standalone and 2.36 s concurrent, not measured UI latency. Both models resident; desktop responsiveness subjectively accepted. Available RAM 2.9 GiB, swap 2.3 GiB, post-test PSI zero.

Memory snapshots: idle 9.2 GiB available, coding resident 4.8, both resident 3.7, after AnythingLLM 3.8. Resident model sizes 5.1/1.1 GB. Earlier diagnostic: 4.2 GiB available, 2.9 GiB swap, runner RSS 4.8 GiB, no sustained swap-out or significant I/O wait. Swappiness 60 retained. Closing redundant VS Code window reduced observed PSS 1567.30 to 1351.63 MiB and proportional swap 364.23 to 150.06 MiB; concurrent model unloading prevents attributing system-wide gains solely to the window. Disabling built-in AI removed observed Copilot/agent-host processes, without controlled memory-saving measurement. Editor settings are documented in the installation guide.

Historical standalone AnythingLLM cold request (qwen2.5:7b, six observed threads, context 4096): 637 input/71 output tokens, prompt 18.92 s, generation 11.84 s, reported 5.91 t/s, HTTP 46.91 s; response accepted. Container memory total snapshot ~1.56 GiB. Concurrent AnythingLLM and IDE workloads were not benchmarked.

## 6. December post-upgrade evaluation

Earlier December results are reconstructed from retained session summaries, not complete raw transcripts. Hardware screening passed a 15-minute stress-ng run (two workers, 8 GB total), not exhaustive RAM coverage. Idle available RAM ~25 GiB, swap zero. Governor comparison using base 7B, six threads, context 4096, temperature 0, seed 42, 256 output tokens: three warm powersave runs averaged 5.7377 t/s versus 5.7269 performance. Original powersave/balance_performance restored. No meaningful improvement demonstrated.

### Context allocation and long-input quality

Local 7B alias, four threads, temperature 0, seed 42, max 256 output, keep-alive 10m. Short prompt: Write a Python class implementing a thread-safe LRU cache with detailed comments and usage examples.

| Context | Total s | Generation t/s | Resident GB | Available GiB |
|---:|---:|---:|---:|---:|
| 4096 | 55.040 | 5.508 | 5.1 | 21 |
| 8192 | 55.068 | 5.502 | 5.5 | 20 |
| 16384 | 55.344 | 5.499 | 6.0 | 20 |
| 32768 | 56.122 | 5.501 | 6.9 | 19 |

All completed without API errors or allocated swap, but only 47 input tokens and 256 output tokens each: allocation screening, not full-context testing.

Long-input review used 25/100/200 repetitive discount functions followed by an average function incorrectly dividing by len(values)-1. Asked to identify the arithmetic bug, affected function, explanation and correction.

| Context | Input tokens | Total s | Prompt t/s | Output tokens | Generation t/s | Functional score |
|---:|---:|---:|---:|---:|---:|---|
| 4096 | 1548 | 95.103 | 28.117 | 164 | 4.948 | 3/5 Partial |
| 8192 | 5973 | 320.780 | 23.544 | 164 | 2.723 | 0/5 Fail |
| 16384 | 11973 | 703.658 | 19.722 | 128 | 1.431 | 0/5 Fail |

Small input corrected the expression but misstated its mathematical effect and missed singleton division by zero. Larger inputs missed the bug. All technically completed, swap zero. Keep default context 4096; increase selectively. Input length and context changed together.

### Standalone and concurrent completion

December completion used the 1.5B alias, context 2048, two threads, temperature 0, seed 42, max 32 tokens, prefix containing an empty-list guard and suffix containing a print call. Expected insertion: `return sum(values) / len(values)` only.

| Run | API s | Output tokens | Generation t/s | Quality |
|---|---:|---:|---:|---|
| Cold | 4.291 | 9 | 20.695 | Clean |
| Warm 1 | 2.235 | 32 | 19.025 | Overgenerated |
| Warm 2 | 2.233 | 32 | 19.123 | Overgenerated |
| Warm 3 | 0.981 | 9 | 21.062 | Clean |

Warm mean 1.816 s and 19.737 t/s; names varied between warm requests. Functional Partial despite successful API calls; code inspected, not executed. Cold test had an idle 7B model resident at context 16384.

Concurrent test preloaded both aliases at normal contexts, streamed the LRU coding prompt, waited for first token (1.994 s), then issued four identical completion requests separated by five seconds. Coding: 256 output tokens, 49.633 s API, 5.373 t/s, truncated usage example. Completion durations 1.040/1.012/1.005/1.013 s, throughput 10.279/10.028/10.249/10.034 t/s; all nine-token insertions clean. Mean API 1.0174 s, wall 1.0197 s, generation 10.147 t/s. Coding active before and after each request. Repeated prompt caching likely influenced results. Both resident, 20 GiB available, swap zero.

Six of seven technical targets passed: coding >=4.4 t/s (session-specific threshold), completion <=2 s, available >=10 GiB, zero swap, no API errors and two resident models. Completion >=15 t/s failed. Session assessment Partial; consolidated execution EX-DEV-08 records Fail against performance acceptance. Functional coding also incomplete. No post-upgrade IDE latency measurement. Compared with November automated optimized 3.6 GiB available/2.1 GiB swap, headroom improved substantially; different workloads prevent attributing speed changes to RAM.

December AnythingLLM configuration inspection passed, but inference/connectivity and concurrent performance were not retested. Service keep-alive changed from 5m to 30m; local smoke returned OK and scheduled expiry ~29 minutes. Actual expiry and client overrides not verified. See [shared AI infrastructure](https://github.com/AurelSto/local-ai).

### December 28 GPU screening

Historical user-reported Ollama measurements on the NVIDIA T1000 8 GB,
driver 620.73.04. Ollama status reported both models at 100% GPU with
context 4096.

| Model / run | Input tokens | Output tokens | Prompt t/s | Generation t/s | Total s | Load s |
|---|---:|---:|---:|---:|---:|---:|
| Qwen2.5-Coder 7B cold | 49 | 165 | 1.68 | 10.96 | 80.657 | 36.358 |
| Qwen2.5-Coder 7B warm | 49 | 111 | 19.25 | 27.56 | 4.112 | 0.002 |
| Qwen2.5-Coder 1.5B | 41 | 306 | 176.49 | 93.33 | 5.839 | 2.322 |

The warm 7B request reused 48 cached prompt tokens. Different workloads
and cache states prevent a controlled CPU-versus-GPU comparison.
The GPU is temporarily removed; revalidation is pending.

## 7. Acceptance and limitations

Historical criteria remain unchanged. For future DEV-06/07 evaluations: coding >=4 t/s, warm completion <=3 s standalone or <=2 s concurrent, completion >=15 t/s, available RAM >=10 GiB, no swap increase or inference errors, both resident for concurrent tests. Assess functional correctness separately. Do not retroactively apply these criteria to November results.

Most comparisons are single runs, with different output lengths, cache state and uncontrolled background activity. Fixed execution order, sampled rather than peak memory, successful-only latency averages and absent confidence intervals limit conclusions. No exhaustive thread search, long-duration inference stress, full-context quality evaluation, autonomous Agent/Plan validation or simultaneous AnythingLLM/IDE benchmark. API duration is not UI latency. No universal speed guarantee.

Traceability: [historical IDE validation](https://github.com/AurelSto/local-ai-dev/issues/12), [baseline](https://github.com/AurelSto/local-ai-dev/issues/13), [optimized](https://github.com/AurelSto/local-ai-dev/issues/9), [December coding/context](https://github.com/AurelSto/local-ai-dev/issues/14), [standalone completion](https://github.com/AurelSto/local-ai-dev/issues/15), [concurrent evaluation](https://github.com/AurelSto/local-ai-dev/issues/16). Raw artifacts remain private; historical reports are not fresh executions.

Related: [README](README.md), [architecture](ARCHITECTURE.md), [installation](INSTALLATION.md), [troubleshooting](TROUBLESHOOTING.md), [security](SECURITY.md).
