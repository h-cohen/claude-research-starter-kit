# ML research project template

Claude (Claude Code) is the PI/orchestrator. Cheap OpenCode agents implement, run and review experiments. Markdown files in the repo are the memory, so any fresh agent can resume from `STATE.md`.

## Files
| Path | Purpose | Read by |
|---|---|---|
| `CLAUDE.md` | orchestrator policy: memory protocol, delegation, experiment gates | Claude (auto) |
| `AGENTS.md` | worker rules: scope, code style, uv, run protocol, report format | OpenCode agents (auto) |
| `.opencode/agent/{implement,review,ops}.md` | worker roles, models and permissions | OpenCode |
| `scripts/delegate.sh` | headless `opencode run`; returns only the final report. `--check` = setup doctor | Claude |
| `scripts/adopt.sh` | installs the template into an existing repo without overwriting | you, once |
| `HYPOTHESIS.md` | your original hypothesis, saved verbatim at onboarding | Claude |
| `STATE.md` | where we are and the exact next action (overwritten) | every session |
| `RESEARCH.md` | framing + append-only decisions log | Claude |
| `EXPERIMENTS.md` | experiment registry | Claude |
| `experiments/SPEC_TEMPLATE.md` | spec to copy per experiment | Claude, agents |
| `PAPER.md` | claims/evidence ledger, writing workflow, draft and audit prompts | paper phase |

Code goes in `src/<pkg>/`; each experiment in `experiments/<exp_id>/` (`spec.md`, `run.py`, `configs/`, `runs/`); runs append to `experiments/results.jsonl`.

## Prerequisites
OpenCode (`curl -fsSL https://opencode.ai/install | bash`, then `opencode auth login`), `uv`, `python3`, Claude Code. The target must already be a git repo. Large data lives under `/data/hadar/`.

## Install the kit into a repo
Run from inside the kit, pointing at the target repo (clean or existing):
```bash
cd /path/to/claude-research-starter-kit
scripts/adopt.sh /path/to/target_repo
```
It copies `CLAUDE.md`, `AGENTS.md`, `STATE.md`, `RESEARCH.md`, `EXPERIMENTS.md`, `PAPER.md`, `experiments/SPEC_TEMPLATE.md`, `scripts/delegate.sh` and everything under `.opencode/`. It creates `experiments/results.jsonl` and appends the kit's `.gitignore` entries. It never copies `.git`, `README.md`, `LICENSE` or `adopt.sh` itself, and never overwrites an existing file (see below).

## New project from a hypothesis
1. Create the git repo (e.g. on GitHub, then clone it).
2. From the kit: `scripts/adopt.sh /path/to/repo`. Besides the kit files, it runs `uv init --package` + `uv add --dev pytest` if there is no `pyproject.toml`, and links `data/` to `/data/hadar/<repo-name>/` (override the root with `DATA_ROOT=...`).
3. Open Claude Code in the repo and send, in one message:
   `Read CLAUDE.md and run its Onboarding section. Hypothesis: <paste your hypothesis spec>`

   Claude saves the hypothesis verbatim to `HYPOTHESIS.md`, frames it in `RESEARCH.md`, asks you about any gaps (falsification criterion, data, baselines, metrics, compute, stop criterion), then writes the `E01` spec and waits for your approval.

## Migrating an existing codebase
1. **Install the kit** with the command above. It never overwrites: a file that already exists and differs (e.g. your `CLAUDE.md`, `AGENTS.md`) gets the template version saved under `.template_conflicts/<path>`. It also appends missing `.gitignore` entries, creates `experiments/results.jsonl`, sets up uv if there is no `pyproject.toml`, and links `data/` to `/data/hadar/<repo-name>/` if `data/` does not exist. It is safe to re-run.
2. **Check the setup** (in the target repo): `scripts/delegate.sh --check live`. Every line must say `OK`. On `FAIL`: install opencode, run `opencode auth login`, or fix the `model:` line in `.opencode/agent/<agent>.md` (`opencode models` lists valid IDs).
3. **Onboard with Claude:** open Claude Code in the target repo and say the line `adopt.sh` prints:
   - `"Read CLAUDE.md and run its Onboarding section. Hypothesis: <paste>"`, or
   - `"Read .template_conflicts/CLAUDE.md and run its Onboarding section. Hypothesis: <paste>"` if the repo already had a `CLAUDE.md`.

   Claude then follows the Onboarding section of `CLAUDE.md`: checks the setup, saves the hypothesis to `HYPOTHESIS.md`, has the read-only `review` worker map the existing code, rewrites `## Layout` / `## Commands` in `AGENTS.md`, moves dependencies to uv if needed, merges `.template_conflicts/`, frames the research, asks you about gaps, and writes the `E01` spec.
4. **Review and commit** the onboarding changes yourself: `git diff`, then commit.

Do not copy the template with `cp template/* repo/`. The `*` skips hidden dirs, so the `.opencode/` workers are lost and every delegation fails with `Agent not found`.

Worker models are in `.opencode/agent/*.md` (`model:` line; list options with `opencode models`). Keep the reviewer on a different model family from the implementer.

## Models, cost and permissions
- **Cost:** workers use paid `opencode-go` models. Every delegation prints its token count and cost in the footer. A typical brief costs fractions of a cent to a few cents; `--check live` pings every agent once (a few cents). `--check` without `live` is free.
- **Escalation:** if the cheap default fails twice on a task, Claude asks before rerunning with `-m opencode-go/deepseek-v4-pro` (`implement`/`ops`) or `-m opencode-go/minimax-m4` (`review`).
- **Follow-ups:** `-s <session>` reuses the model that started the session (recorded in `experiments/.agent_logs/sessions.tsv`), so the footer always shows the model that actually ran.
- **Permissions are guardrails, not a sandbox.** `edit` rules restrict the edit tool; `bash` rules block destructive git commands and `rm -rf`. A shell command can still write any file, so check `git status` after important delegations.
- **Git identity:** commits use the repo's `git config user.name` / `user.email`. Onboarding checks them; set them repo-locally if needed.

## Flow
decide -> spec -> `implement` (tests + smoke) -> `review` -> `ops` run -> interpret -> update `EXPERIMENTS.md` / `RESEARCH.md` / `STATE.md`.
Start a new Claude session for each distinct task; resume from `STATE.md`, not chat history.
