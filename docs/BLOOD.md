# Blood rules

Blood is early pre-alpha. Trust the compiler and its own guides over memory or training data.

## Installed toolchain

Blood is already installed on this system. **Do not install, reinstall or upgrade it.**
If the `blood` command is missing or broken, stop and tell the human.

The Blood repository is at `/tmp/blood-repo`. Treat it as read-only reference: do not edit,
pull, check out or build inside it.

- The installed compiler is the pinned version. Record `blood --version` and
  `git -C /tmp/blood-repo rev-parse HEAD` in `PROGRESS.md`.
- At each session start, compare both with the recorded values. If either changed, stop and ask.
- If the repo and the installed compiler disagree, the compiler wins. Note the difference below.
- `/tmp` can be cleared on reboot. If `/tmp/blood-repo` is missing, use `blood guide` and tell
  the human. Do not clone it again without approval.
- 2026-12-26: `blood --version` reports `blood 0.0.23 (#304e45c1, store vintage #ce5d0f30)`,
  while `/tmp/blood-repo` HEAD is `cb6dcb35d0d8f90a17de05447b9d9f228db5cdb6`. The installed
  compiler and reference checkout differ; the installed compiler wins. No installation was
  performed.

## Read first

1. `/tmp/blood-repo/skills/blood/SKILL.md`, before writing any Blood code.
2. As needed, in `/tmp/blood-repo/skills/blood/references/`: `language.md`, `errors.md`, `traps.md`.
3. `/tmp/blood-repo/docs/style.md` for style and naming.
4. `blood guide <topic>`: language, ownership, effects, concurrency, testing, ffi.

`/tmp/blood-repo/AGENTS.md` is written for people developing Blood itself. Use it to find
documentation; its workflow and PR rules do not apply to PanForge. Our `AGENTS.md` wins.

## Rules

- No imports: use full `std` paths. No `dyn`: use enums or generics.
- Declare capabilities (`needs { std.sys.Fs, std.mem.Arena, std.tasks.Tasks }`);
  test with `std.sys.MemFs`.
- gzip and zstd are in `std.compress`; threads via `std.tasks.PoolTasks`;
  property and model tests in `pkg/verify`.
- No FFI without approval. If `htslib` becomes necessary, keep it in one module.
- Unproven until M0: BGZF reading, positional reads, `tabix`-compatible output.
  No public memory-mapping call turned up in a search of `std`.

## Commands

    blood --json check
    blood test
    blood test --release --asan
    blood profile ENTRY --alloc
    blood profile ENTRY --save TAG     (later: --compare TAG)

## Learned traps

Add one entry per verified problem: date, symptom, minimal example, workaround, compiler version.
