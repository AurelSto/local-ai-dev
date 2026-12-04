# Troubleshooting

Diagnose before changing configuration. Preserve working settings, change one variable at a time, and verify the affected functionality afterward. Avoid unnecessary downloads, restarts and destructive recovery. Keep credentials and raw diagnostic logs private.

## 1. Initial diagnostics

From the repository root, review and run the validator when functional checks are required:

```bash
./scripts/validate.sh
```

Exit code 0 means no failed checks; 1 means at least one failure. Review warnings individually. Successful validation does not establish functional IDE behavior or complete installation reproducibility.

Read-only diagnostics:

```bash
systemctl is-active ollama
curl -fsS http://127.0.0.1:11434/api/version
ss -ltn 'sport = :11434'
ollama list
ollama ps
journalctl -u ollama -n 100 --no-pager
free -h
vmstat 1 10
cat /proc/pressure/memory
code --list-extensions --show-versions
docker ps
git status --short
```

Review logs locally before sharing sanitized excerpts.

## 2. Ollama and performance

**Connection failure:** Check service status, API response and Continue's localhost endpoint. If Ollama is stopped, inspect its journal before starting it with `sudo systemctl start ollama`. Shared service restarts can interrupt other clients.

**Missing models or incorrect parameters:**

```bash
ollama show local-coder:7b --parameters
ollama show local-coder:1.5b --parameters
```

Expected thread/context pairs are 4/4096 and 2/2048 respectively. If aliases are missing, review `./scripts/setup-models.sh` before running it; it may download weights and recreate aliases. Failed setup is not transactional: completed operations may remain. Inspect errors and registered models before retrying.

**Repeated model loading:** Inspect `ollama ps` and privately review `systemctl show ollama --property=Environment`. The shared service permits up to two resident models and one parallel request per model. The current service default keep-alive is 30 minutes; Continue's documented request setting is 300 seconds. Request overrides and scheduler eviction affect residency. Do not increase limits without evaluating resources.

**Slow first response:** Compare API load duration and generation duration. Distinguish cold loading from warm inference. Longer residency reduces reload delays but retains memory.

**Slow concurrent autocomplete:** Historical six-plus-six inference threads competed for six CPUs. Use the optimized four-plus-two allocation. Inspect runnable tasks, CPU utilization, I/O wait and swap activity. For controlled reproduction, close the IDE, ensure unrelated inference is idle and run `./benchmarks/concurrent-inference.sh compare` only when the load is acceptable. Historical measurements and current acceptance criteria are in [BENCHMARKS.md](BENCHMARKS.md).

**High swap or retained memory:** Allocated swap alone does not demonstrate pressure. Ignore the first historical `vmstat` report; inspect subsequent swap-in/out intervals, available RAM and memory pressure. Close unnecessary workloads. Do not routinely disable swap or clear caches. Allow idle models to expire, or explicitly unload unused models if necessary:

```bash
ollama stop local-coder:7b
ollama stop local-coder:1.5b
```

Check that no client needs these models before unloading; repeat residency and memory checks afterward.

## 3. VS Code and Continue

**Configuration mismatch:** Compare the active configuration locally:

```bash
diff -u config/continue/config.yaml "$HOME/.continue/config.yaml"
```

Preserve existing settings before applying the [installation procedure](INSTALLATION.md). Reload the VS Code window afterward.

**Verbose reasoning:** Disabling Qwen3 thinking did not reliably suppress reasoning in the original evaluation. Use the selected Qwen2.5-Coder profiles: Tutor for learning, Coding and Debugging for implementation, Autocomplete for inline suggestions. Do not increase output limits to address verbosity.

**Missing autocomplete:** Verify Continue is enabled, autocomplete is active and `local-coder:1.5b` is configured. Type a simple Python function, wait for ghost text and accept with Tab. Configuration alone is not functional evidence.

**HTTP 500 during autocomplete:** Occasional cold-request failures were observed; root cause remains unconfirmed. Inspect the journal and residency, warm the model and retry. Investigate recurring failures.

**High IDE resource usage:** Run `code --status`, close unnecessary windows and inspect extensions. The template sets `"chat.disableAIFeatures": true` to disable built-in AI while retaining Continue.

**Workspace Trust warning:** Review VS Code trust settings. The permissive untrusted-file setting is intentionally excluded from the template. Do not weaken protections to silence warnings.

## 4. Python environment

From the learning workspace:

```bash
python3 --version
.venv/bin/python --version
.venv/bin/python -m pip --version
```

For interpreter mismatches, use `Python: Select Interpreter` and choose the workspace `.venv` interpreter. Explicit executable paths avoid shell activation ambiguity.

For a missing environment, review and run `./scripts/setup-python.sh` from the infrastructure repository. It preserves workspace content and refuses to overwrite a broken environment. Preserve dependency information and back up a damaged environment before rebuilding; never delete the entire workspace.

For debugger failures, check Python and Python Debugger extensions, select the interpreter, open a Python file and test a breakpoint. Inspect debugger output channels.

## 5. Shared infrastructure

AnythingLLM uses `http://host.docker.internal:11434`, not container localhost. Inspect `docker ps` and `docker logs --tail 100 anythingllm` privately. Verify gateway resolution and permitted connectivity. Do not switch Ollama to localhost-only binding without considering container clients.

AnythingLLM and Continue compete for CPU, RAM and model residency; simultaneous inference was not benchmarked. Avoid competing heavy workloads when IDE responsiveness matters.

For network concerns, inspect `ss -ltn 'sport = :11434'` and `sudo ufw status verbose`. Wildcard binding provides no authentication. Review effective firewall, Tailnet, Docker and proxy policies; local checks cannot establish external reachability. Never expose the unauthenticated API publicly. See [ARCHITECTURE.md](ARCHITECTURE.md) and [shared infrastructure security](https://github.com/AurelSto/homelab/blob/main/SECURITY.md).

## 6. Scripts and Git

**Script errors:** Inspect permissions with `ls -l scripts/ benchmarks/`. Check syntax without execution:

```bash
for script in scripts/setup-models.sh scripts/setup-python.sh scripts/validate.sh benchmarks/concurrent-inference.sh; do
    bash -n "$script" || break
done
```

Restore executable permissions only where needed (`chmod +x` on the affected script). Execute scripts using Bash, not by sourcing them into another shell.

**Missing benchmark artifacts:** Inspect `find benchmarks/results -maxdepth 2 -type f` and execution output. Results-directory creation requires confirmation. Generated results are excluded from Git; verify with `git check-ignore -v benchmarks/results/test.json`.

**Zsh commands disappear:** `path` is a special array linked to PATH. Avoid using it as a loop variable. Inspect `echo "$PATH"` and `command -v git`; recover PATH from a known-good session or saved configuration. Use separate Bash processes for maintenance.

**GitHub HTTP 403:** Inspect `git remote -v` privately; URLs may contain credentials. `git ls-remote --heads origin` establishes read access, not write permission. Check fine-grained token repository access and Contents write permission. Correct permissions where appropriate; remove embedded credentials securely and assess exposure.

**Credential retrieval failure:** Privately inspect `git config --show-origin --get-all credential.helper`, helper executable, keyring state, session D-Bus and repository configuration. Never print retrieved secrets, share authentication traces, erase credentials as a first step or fall back to plaintext. Reboot persistence remains a separate validation requirement. See [Git Credential Management](https://github.com/AurelSto/homelab/blob/main/docs/security/git-credential-management.md).

Record reproducible failures, corrective actions and remaining limitations. See [SECURITY.md](SECURITY.md) for development security and [README.md](README.md) for repository navigation.
