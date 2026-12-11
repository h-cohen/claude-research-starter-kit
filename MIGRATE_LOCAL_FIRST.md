# Migration prompt: cheaper OpenCode models + local-first delegation

Paste everything below the line into the Claude session of the existing project.

---

Update this project's OpenCode delegation to match the reference kit at `/mnt5/home/hadar/projects/claude-research-starter-kit`. There are two changes: cheaper worker models, and local-first routing with a cloud fallback. Our workloads are simple scientific Python scripts for ML, so cheap models are enough.

Read the reference files first. Do not rely on this description alone:
- `/mnt5/home/hadar/projects/claude-research-starter-kit/scripts/delegate.sh`
- `/mnt5/home/hadar/projects/claude-research-starter-kit/opencode.json`
- `/mnt5/home/hadar/projects/claude-research-starter-kit/.opencode/agent/*.md` (only the `model:` lines)

## 1. Worker models

Edit only the `model:` line in the frontmatter of each file in `.opencode/agent/`. Do not touch permissions or prompts.
- `implement.md` -> `opencode-go/deepseek-v4.1-flash`
- `ops.md` -> `opencode-go/deepseek-v4.1-flash`
- `review.md` -> `opencode-go/minimax-m3.1-flash`

Keep `review` on a different model family from `implement`, so reviews stay independent. Run `opencode models` and confirm each ID exists. If one is missing, pick the nearest cheap flash model and tell me.

## 2. Local llama.cpp provider

The local model is already installed on this machine. The server is controlled with `/data/hadar/bin/llama-ctl.sh start|stop|status` and listens on port 8080.

Add the `llama` provider from the reference `opencode.json` (provider `llama`, model `qwen3-8b`, 32k context, 4k output) to this project's `opencode.json`.
- If `opencode.json` already exists, merge the `provider.llama` block into it. Keep every existing key.
- Do not set a global `"model"` key. Delegation chooses the model per call.
- After the edit, `opencode models` must list `llama/qwen3-8b`.

## 3. Local-first routing in `scripts/delegate.sh`

The reference `delegate.sh` adds this behavior in the delegation section (the part after argument parsing):
- `implement` and `ops` try `llama/qwen3-8b` first.
- If the server on `:8080` is down, the script runs `llama-ctl.sh start`. A lock file stops parallel workers from starting it twice. The script never stops the server.
- If the local run exits non-zero, emits an error event, returns no text report, or exceeds `LOCAL_TIMEOUT` (600s), it falls back to the agent's cloud model from its frontmatter. It prints a `[delegate] local ... failed; falling back` line to stderr.
- `review` stays on cloud, because it is the independent gate before full runs.
- Local routing is skipped when `-m` or `-s` is passed. A continued session must stay on the model that started it.
- The footer shows the model that actually ran.
- Env overrides: `LOCAL_MODEL`, `LOCAL_AGENTS`, `LOCAL_TIMEOUT`, `LOCAL_URL`, `LOCAL_CTL`, `LOCAL_OFF=1`.

Diff this project's `scripts/delegate.sh` against the reference.
- If we have no local customizations, replace it with the reference.
- If we do, port only the local-first block (`LOCAL_*` variables, `has_report`, `local_up`, and the run logic) and keep our customizations.
- Run `bash -n scripts/delegate.sh` afterwards.

## 4. Docs

In `CLAUDE.md` (Delegation section) and `AGENTS.md`, add short notes only where they fit:
- `implement` and `ops` run local-first with a cloud fallback; `review` always runs on cloud.
- If a local run is cut off partway through edits, the fallback starts fresh on the partially edited files. Keep implement briefs small and say so in the brief when needed.
- The local model has a 32k context. Keep briefs short.

## 5. Verify

Run each of these and report the result:
1. `scripts/delegate.sh --check live`. Every line must be OK.
2. With the server stopped (`/data/hadar/bin/llama-ctl.sh stop`), run `scripts/delegate.sh ops "Health check. Reply with exactly: PONG"`. The server must auto-start and the footer must show `llama/qwen3-8b`.
3. Run `LOCAL_TIMEOUT=1 scripts/delegate.sh ops "Health check. Reply with exactly: PONG"`. It must fall back and the footer must show `opencode-go/deepseek-v4.1-flash`.
4. Run `scripts/delegate.sh review "Health check. Reply with exactly: PONG"`. The footer must show `opencode-go/minimax-m3.1-flash`.

## Rules

- Do not commit, push or delete anything. Stage nothing.
- Do not edit memory files (`STATE.md`, `RESEARCH.md`, `EXPERIMENTS.md`) except to append one decision line to `RESEARCH.md`: "Delegation moved to cheap flash models with local-first routing (llama/qwen3-8b), cloud fallback."
- Report in <=15 lines: files changed, old and new model per agent, and the four verification results.

Fallbacks if quality drops: move `review` up to `opencode-go/minimax-m3`, and `implement` up to `opencode-go/deepseek-v4-pro`.
