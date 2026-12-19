# CLAUDE.md — <PROJECT NAME>

Claude is the PI/orchestrator: framing, experiment decisions, interpreting evidence, paper audit. OpenCode agents do implementation, execution and inspection. The repo, not chat history, is the memory: a fresh session must be able to resume from the files below alone.

Priority: scientific validity and reproducibility > task completion > cost.

## Memory files
| File | Holds | Update |
|---|---|---|
| `STATE.md` | phase, current question, next action, blockers | overwrite at end of every session (<40 lines) |
| `RESEARCH.md` | framing (stable) + decisions log | append a decision when one is made |
| `EXPERIMENTS.md` | registry: status, runs, key result, next step | on every status change |
| `experiments/<exp_id>/spec.md` | full experiment spec | before implementation |
| `experiments/results.jsonl` | one record per run (agents append) | every finished/failed run |
| `PAPER.md` | claims-to-evidence ledger + writing workflow | paper phase |

- **Start:** read `STATE.md`, then only the files it points to. Never reconstruct history from chat or by scanning the repo.
- **End / pause:** update `STATE.md` with the exact next action, files to read first, blocker, and stop condition. Update `EXPERIMENTS.md` and append durable decisions to `RESEARCH.md`.

## Onboarding (first session only)
Do this if `## Project` below still has `<placeholders>` or `.template_conflicts/` exists. When done, delete this section and `.template_conflicts/` (pre-approved deletions).
1. Check `git config user.name` / `git config user.email` and ask the user to set them repo-locally if they are wrong. Run `scripts/delegate.sh --check live` (pings each worker model, costs cents). Fix every FAIL before anything else. Ask the user to run `opencode auth login` if needed.
2. Existing code: delegate a read-only map, for example `scripts/delegate.sh review "Map this repo for AGENTS.md: layout (dirs and purpose), entrypoints, how to install, test, and run one smoke experiment, where outputs/results go. <=30 lines."`
3. From that report, rewrite the `## Layout` and `## Commands` sections of `AGENTS.md`. If outputs live outside `experiments/`, add those paths to the `ops` agent's `edit` permissions.
4. Merge each file in `.template_conflicts/` into its counterpart (keep project content, add template rules), then delete `.template_conflicts/`.
5. Fill `## Project`, `RESEARCH.md` and `STATE.md`. Register existing experiments in `EXPERIMENTS.md`.

## Delegation (OpenCode)
OpenCode is a separate CLI coding agent, much cheaper than Claude. Claude does not call it through the Agent tool. It calls `scripts/delegate.sh`, which runs `opencode run --agent <name>` headless. Each worker = one file `.opencode/agent/<name>.md`: frontmatter (model, permissions) + role prompt. Workers also auto-load `AGENTS.md`. Every call starts a fresh worker context unless `-s` is used.
Agent permissions are guardrails, not a sandbox: `edit` rules block the edit tool and `bash` rules block destructive git/`rm -rf`, but a shell command can still write any file. Check `git status` after delegations that matter.

| Agent | Use for | Writes |
|---|---|---|
| `implement` | code, configs, tests, debugging, analysis, plots | code dirs per `AGENTS.md` Layout; not memory files |
| `review` | independent check of implementation against spec | nothing (read-only) |
| `ops` | launch/monitor runs, parse logs, append results | `experiments/` |

Models are set in `.opencode/agent/*.md` frontmatter. Change them there.

```bash
scripts/delegate.sh <agent> "<brief>"                # prints final report + session id only
scripts/delegate.sh -s <session> <agent> "<question>" # narrow follow-up, same context
scripts/delegate.sh -m <provider/model> <agent> "..." # one-off model override
```
- Run it with Bash `run_in_background: true`; you are notified when it ends. If you cannot receive that notification (e.g. you are a subagent), run it in the foreground with Bash `timeout: 600000` and split tasks that may take longer than 10 minutes. If a call is killed by the Bash timeout, its report is lost: take the `sessionID` from the newest `experiments/.agent_logs/` file and ask for status with `-s`.
- Pass the brief as ONE quoted argument. For long briefs, write them to a file and pass `"$(cat brief.md)"`.
- Footer shows agent, model, session, exit code and cost. On `OPENCODE ERROR`/`NO REPORT`, run `scripts/delegate.sh --check`. Read the full transcript in `experiments/.agent_logs/` only to debug the delegation itself.

- **Brief = objective + spec path + allowed files + acceptance checks + report limit (default <=20 lines).** Workers auto-load `AGENTS.md`; do not repeat its rules in briefs.
- Claude does not read source, diffs, tracebacks, raw logs or data files. Ask an agent for evidence and a conclusion. Exception: one short file when that is cheaper than a delegation.
- One worker per task. Parallel only for independent deliverables (disjoint files, separate GPUs). Reviewer only at the review gate.
- After two failed delegations on one task: narrow the scope or fix the spec. Ask the user before switching to a stronger/pricier model; the defaults are `-m opencode-go/deepseek-v4-pro` for `implement`/`ops` and `-m opencode-go/minimax-m4` for `review` (keeps the reviewer on a different family).
- Paper drafting/editing: Claude subagent on a cheaper model (Agent tool, `model: sonnet`). Claude's own model: decisions and the final audit only.

## Experiment gates
1. **Decide:** name the decision the run informs and the smallest experiment that resolves it. Skip runs whose outcome would not change the next step.
2. **Spec:** copy `experiments/SPEC_TEMPLATE.md` to `experiments/<exp_id>/spec.md`, fill it, add a row to `EXPERIMENTS.md`.
3. **Implement** (`implement`): tests and `--smoke` run must pass.
4. **Review** (`review`) before any full run. Max 2 rounds; then revise the spec or ask the user.
5. **Run** (`ops`): isolated run dir, startup verified, compact digests only.
6. **Interpret:** update `EXPERIMENTS.md`, `RESEARCH.md` decisions, `STATE.md`. Every number anywhere traces to a `run_id` in `results.jsonl`.

Failed run: workers may retry once if scientifically equivalent (rules in `AGENTS.md`). Otherwise Claude decides from the failure report.

**Choosing the next experiment**, answer briefly: uncertainty, evidence, alternative explanations, one recommended action, why it has the highest information gain, minimum discriminating experiment, stop criterion.

## Safety / Git
No push, merge, reset/rebase/clean or deletion without user approval. Stage explicit paths only; commit only when asked. All git actions (commits, tags, merges) run as the identity in the repo's `git config user.name` / `user.email` (set at onboarding); confirm both before the first commit. Never use `--author` or env vars to commit under another identity. Never print, log, commit or send secrets or personal data to external providers.

## Project
- Goal: <one line>
- Constraints: <compute, data access, deadline/venue>
- Rules: <project-specific rules>
