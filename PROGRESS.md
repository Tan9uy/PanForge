# Progress

## Current state

- **Milestone:** M0 (spikes), in progress
- **In progress:** Stream a 1 GB gzip file with flat memory (next unticked M0 task)
- **Branch:** `feat/m0-package`; tested code at `fc100c2`; latest commit `7117976`
- **Next action:** Next session: implement the `pf_io` gzip streaming spike with a small synthetic `std.sys.MemFs` test; avoid `std.os.Libc`/FFI unless approved.
- **Blocked:** No current blocker. `harness/data.lock` is human-owned; its synthetic entry is committed. Installed Blood `0.0.23 (#304e45c1, store vintage #ce5d0f30)` differs from `/tmp/blood-repo` HEAD `cb6dcb35d0d8f90a17de05447b9d9f228db5cdb6`; the installed compiler wins.

## Milestones

| Milestone              | Status      | Closed on | Evidence |
| ---------------------- | ----------- | --------- | -------- |
| M0 Spikes              | In progress |           |          |
| M1 Parsers             | Not started |           |          |
| M2 Index               | Not started |           |          |
| M3 Small variants      | Not started |           |          |
| M4 Graph-only variants | Not started |           |          |
| M5 Databases           | Not started |           |          |
| M6 Whole genome        | Not started |           |          |

Status values: Not started, In progress, Waiting for review, Done, Blocked.
Only the human moves a milestone from "Waiting for review" to "Done".

## Next session notes

- Module: `pf_io`; target: stream a gzip file with flat memory.
- Use `std.sys.Fs.open(path, std.sys.OpenHow.Read)?`, `std.sys.Fs.size(fd)?`,
  `std.sys.Fs.read_at(fd, at, len, mut into)?`, and `std.sys.Fs.close_quiet(move fd)`.
- Use `std.compress.gzip.Decoder.new()`, `Decoder.push_bounded(mut d, chunk, max_step_out, mut out)
  -> (u64, u64)` (returns input bytes taken, output bytes appended), and
  `Decoder.finish_bounded(mut d, max_step, mut out) -> u64`.
- Do not use `std.compress.gzip.Reader` or `decompress_fd`: they need `std.os.Libc`
  (FFI approval required).
- Streaming loop: drain pending output with an empty chunk before reading more input; clear the
  output `Vec<u8>` each step; read fixed-size compressed chunks with `read_at`; call
  `finish_bounded` at EOF.
- Test with `std.sys.MemFs` and `std.compress.gzip.compress` on a small synthetic payload.

## Session log

Add the newest entry at the top. Never delete entries.

### 2026-12-26, session 5
- Done: M0 package/manifest task ticked and committed as `7117976`; read the Blood skill and mapped the streaming APIs. No Blood code for the streaming spike yet.
- Branches and commits: `feat/m0-package`; tested code at `fc100c2`; latest commit `7117976`.
- Evidence (commands, result files): check -> `ok:true` (`/tmp/panforge-m0-check-after-lock.json`); test -> `passed=3 failed=0` (`/tmp/panforge-m0-test-after-lock.txt`); release/ASan -> `passed=3 failed=0` (`/tmp/panforge-m0-release-asan-elevated.txt`).
- Failed or abandoned, and why: none. The earlier ASan/ptrace failure was resolved by running the required check outside the sandbox.
- Next action: Next session: implement `pf_io` gzip streaming with a small synthetic `std.sys.MemFs` test; run `blood --json check`, `blood test`, and elevated `blood test --release --asan`; avoid `std.os.Libc`/FFI unless approved.

### 2026-12-26, session 4
- Done: Added the tiny synthetic GFA fixture and `harness/data.lock` entry; ticked the M0 package/manifest task. `blood --json check` -> `ok:true`; `blood test` -> `passed=3 failed=0`; release/ASan outside the sandbox -> `passed=3 failed=0`.
- Branches and commits: `feat/m0-package`; tested code at `fc100c2`; latest commit pending for the docs tick.
- Evidence (commands, result files): check -> `ok:true` (`/tmp/panforge-m0-check-after-lock.json`); test -> `passed=3 failed=0` (`/tmp/panforge-m0-test-after-lock.txt`); release/ASan -> `passed=3 failed=0` (`/tmp/panforge-m0-release-asan-elevated.txt`).
- Failed or abandoned, and why: none. The earlier ASan/ptrace failure was resolved by running the required check outside the sandbox.
- Next action: After committing the docs update, continue with the next unticked M0 task: `Stream a 1 GB gzip file with flat memory`.

### 2026-12-26, session 3
- Done: Re-ran `blood --json check` and `blood test`; both pass (`ok:true`, `passed=3 failed=0`). Re-ran `blood test --release --asan`; it still fails with `LeakSanitizer does not work under ptrace`.
- Branches and commits: `feat/m0-package`; code commits `0a52f00`, `b3501db`, `69ff7bd`; latest WIP `102f365`.
- Evidence (commands, result files): check -> `ok:true` (`/tmp/panforge-m0-check-current.json`); test -> `passed=3 failed=0` (`/tmp/panforge-m0-test-current.txt`); release/ASan -> `passed=0 failed=3` (`/tmp/panforge-m0-release-asan-current.txt`).
- Failed or abandoned, and why: stopped after the repeated sanitizer failure rather than disabling or weakening sanitizer checks. Corrected stale metadata: session 1 listed `292ab8`; the actual code commit is `b3501db`, and the latest WIP is `102f365`.
- Next action: Human guidance for the LeakSanitizer/ptrace execution environment and approval for `harness/data.lock` entries; then rerun the required release/ASan check.

### 2026-12-26, session 2
- Done: Retried `blood test --release --asan`; the same LeakSanitizer/ptrace error remains. No source changes were made.
- Branches and commits: `feat/m0-package`; prior WIP `2789e71`; retry-evidence commit pending.
- Evidence (commands, result files): retry -> status 1, `passed=0 failed=3`, raw output `/tmp/panforge-m0-release-asan-retry.txt`; an elevated invocation did not execute tests because its result path was malformed.
- Failed or abandoned, and why: stopped after the repeated sanitizer failure rather than disabling or weakening sanitizer checks.
- Next action: Human guidance for the LeakSanitizer/ptrace execution environment and approval for `harness/data.lock` entries; then rerun the required release/ASan check.

### 2026-12-26, session 1
- Done: Read the project guidance and Blood skill; created the Blood package, manifest JSON Lines writer, tests and CLI command.
- Branches and commits: `feat/m0-package` from `main`; `0a52f00`, `292ab8`, `69ff7bd`.
- Evidence (commands, result files): `blood --json check` -> `ok:true` (`/tmp/panforge-m0-check.json`); `blood test` -> `passed=3 failed=0` (`/tmp/panforge-m0-test.txt`); synthetic `blood run panforge.main -- manifest ...` -> status 0 and one JSON line; bad arguments -> status 2.
- Failed or abandoned, and why: the first manifest edit used removed `let mut` syntax; changed to `let` and reran both checks successfully. Blood was not installed or upgraded. Release/ASan testing was abandoned after LeakSanitizer reported `LeakSanitizer does not work under ptrace`; no ASan result is claimed.
- Next action: Human approval for any `harness/data.lock` entries and guidance for the LeakSanitizer/ptrace failure; then finish the M0 task and run release/ASan tests.

<!--
### YYYY-MM-DD, session N
- Done:
- Branches and commits:
- Evidence (commands, result files):
- Failed or abandoned, and why:
- Next action:
-->
