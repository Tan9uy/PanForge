# PanForge: agent instructions

PanForge is a low-memory variant annotator written in Blood. It works out the effect of each
variant on the pangenome graph and uses linear coordinates only as an output view.

## Start of every session
1. Read `PROGRESS.md` (where we are, what is next, what is blocked).
2. Read the current milestone in `docs/MILESTONES.md`.
3. Read the parts of `docs/DESIGN.md` and `docs/BLOOD.md` that the task touches.
4. Run `blood --json check` and `blood test` once code exists. If they fail, fix that first.

## Work loop
1. Work only on the earliest milestone that does not pass.
2. Pick one unticked task. Write it under "In progress" in `PROGRESS.md`.
3. State the module, the test and the expected effect before editing.
4. Make one small change. Run `blood --json check`, then `blood test`.
5. Tick the task only when its check passes, and note the evidence (command and result file).
6. Run `blood test --release --asan` before closing a milestone.
7. Check speed and allocations with `blood profile --alloc` and `--compare`.

## End of every session
Update `PROGRESS.md`: current state, exact next action, blockers, one log entry.
Write it so that an agent with no memory of this session can continue.

## Stop and ask the human
- Three failed attempts at the same problem.
- A suspected Blood compiler bug (attach a minimal reproduction).
- A milestone passes: report results and wait before starting the next one.
- Anything in "Needs approval".

## Needs approval
- Changing `harness/thresholds.yaml`, `harness/data.lock`, truth data or acceptance criteria.
- Removing, skipping or weakening a test.
- Upgrading the Blood compiler, adding FFI or any dependency.
- Changing the `.pfi` index format after M2.
- Changing scope or the design in `docs/DESIGN.md`.

## Honesty
- Never tick a box, or claim a speed or accuracy result, without the command and its raw output.
- Report the median of at least three runs for timing and memory.
- "Not measured" and "unknown" are valid entries. Do not estimate and record it as measured.

## Data safety
Human genomes are identifying data. Develop on open, consented samples. Never put reads or
variants from private samples in logs, fixtures, commits or prompts.

## Files
| File | Purpose | Who edits |
| --- | --- | --- |
| `PROGRESS.md` | Current state and session log | Agent |
| `docs/MILESTONES.md` | Tasks left and acceptance checks | Agent ticks boxes only |
| `docs/DESIGN.md` | Architecture and contracts | Human approves changes |
| `docs/BLOOD.md` | Blood rules and learned traps | Agent adds verified notes |
| `docs/DECISIONS.md` | Open and settled decisions | Agent proposes, human settles |
| `docs/BENCHMARKS.md` | Measured results | Agent appends, never rewrites |
| `harness/thresholds.yaml` | Targets and budgets | Human only |
