# ML research project template

Claude (Claude Code) is the PI/orchestrator. Cheap OpenCode agents implement, run and review experiments. Markdown files in the repo are the memory, so any fresh agent can resume from `STATE.md`.

## Files
| Path | Purpose | Read by |
|---|---|---|
| `CLAUDE.md` | orchestrator policy: memory protocol, delegation, experiment gates | Claude (auto) |
| `AGENTS.md` | worker rules: scope, code style, uv, run protocol, report format | OpenCode agents (auto) |
| `.opencode/agent/{implement,review,ops}.md` | worker roles, models and permissions | OpenCode |
| `scripts/delegate.sh` | headless `opencode run`; returns only the final report | Claude |
| `STATE.md` | where we are and the exact next action (overwritten) | every session |
| `RESEARCH.md` | framing + append-only decisions log | Claude |
| `EXPERIMENTS.md` | experiment registry | Claude |
| `experiments/SPEC_TEMPLATE.md` | spec to copy per experiment | Claude, agents |
| `PAPER.md` | claims/evidence ledger, writing workflow, draft and audit prompts | paper phase |

Code goes in `src/<pkg>/`; each experiment in `experiments/<exp_id>/` (`spec.md`, `run.py`, `configs/`, `runs/`); runs append to `experiments/results.jsonl`.

## Start a project
1. Copy this folder into a new repo; `uv init` and add dependencies.
2. Fill `## Project` in `CLAUDE.md` and the framing in `RESEARCH.md`.
3. Pick worker models (`opencode models`) and set them in `.opencode/agent/*.md`. Keep the reviewer on a different model family from the implementer.
4. Write the first `STATE.md` next action, then ask Claude to continue from `STATE.md`.

## Flow
decide -> spec -> `implement` (tests + smoke) -> `review` -> `ops` run -> interpret -> update `EXPERIMENTS.md` / `RESEARCH.md` / `STATE.md`.
Start a new Claude session for each distinct task; resume from `STATE.md`, not chat history.
