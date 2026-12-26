# Progress

## Current state

- **Milestone:** M0 (spikes), in progress
- **In progress:** M0 tabix-compatible output task ticked; external tabix validation passed with htslib 1.22.1; next unticked M0 task is checking `vg` allele-walk output
- **Branch:** `feat/m0-package`; tested code at `4e93006`; validation note `15eee84` pushed to origin
- **Next action:** Human review of the passing external tabix check. The next unticked M0 task needs `vg`, which is not installed.
- **Blocked:** M0 remains in progress; repo-wide Blood loading is blocked by the untracked `data -> /mnt/windows-data/PanForge` symlink, so validation used an isolated source-only copy under `/tmp`. `bcftools` and `vg` are not installed. Human-owned `harness/data.lock` has uncommitted edits and was not changed; the download scripts are committed at `2e00d66`.
- **Push status:** `git push origin feat/m0-package` -> `b9f9060..15eee84  feat/m0-package -> feat/m0-package` (exit=0); the earlier authentication failure was resolved.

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
- Use `std.compress.gzip.Decoder.with_options(std.compress.gzip.Options { max_out: std.u64.MAX })`;
  `Decoder.new()` defaults to a 64 MiB lifetime cap. Use `Decoder.push_bounded(mut d, chunk, max_step_out, mut out)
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

### 2026-12-26, session 16
- Done: With `tabix` and `bgzip` htslib 1.22.1 installed, generated `/tmp/panforge-m0-tabix-acceptance.vcf.bgz` using `bgzf_write` from the public `test.vcf.bgz` fixture in isolated `/tmp/panforge-m0-real-fixture.4TwsLy`. `tabix -p vcf`, `tabix -l`, a tabix query, and `bgzip -t` all exited 0; no genomic contents were printed or committed.
- Evidence: `blood --json check` -> `ok:true` (`/tmp/panforge-m0-real-fixture.4TwsLy/check-tabix-acceptance.txt`); focused writer test -> `passed=1 failed=0` (`/tmp/panforge-m0-real-fixture.4TwsLy/real-vcf-fixture-test.txt`); full `blood test` -> `passed=13 failed=0` (`/tmp/panforge-m0-real-fixture.4TwsLy/full-test-tabix-acceptance.txt`); external tabix/bgzip checks -> exit=0 (`/tmp/panforge-m0-real-fixture.4TwsLy/tabix-index.txt`, `tabix-contigs.txt`, `tabix-query.txt`, `bgzip-test.txt`).
- Blocked: repo-wide Blood loading remains blocked by the external `data` symlink; `bcftools` and `vg` are not installed. No release/ASan, profiling, timing, or memory measurements were performed.
- Next action: Human review of M0 and push the validation note; the next unticked M0 task needs `vg`.
- Push retry: `git push origin feat/m0-package` -> `b9f9060..15eee84  feat/m0-package -> feat/m0-package` (exit=0).

### 2026-12-26, session 15
- Done: Used the public `/mnt/windows-data/PanForge/biosamples/test.vcf.bgz.tbi` fixture in isolated `/tmp/panforge-m0-real-fixture.4TwsLy`; temporary host-filesystem tests covered BGZF stats, positional reads, and `bgzf_write` round-trip. No genomic contents were printed or committed.
- Evidence: `blood --json check` -> `ok:true` (`/tmp/panforge-m0-real-fixture.4TwsLy/check-tabix-fixture-2.txt`); focused `.tbi` tests -> `passed=2 failed=0` (`/tmp/panforge-m0-real-fixture.4TwsLy/real-tabix-fixture-test-2.txt`); full `blood test` -> `passed=12 failed=0` (`/tmp/panforge-m0-real-fixture.4TwsLy/full-test-tabix-fixture.txt`).
- Blocked: `tabix`, `bgzip`, `bcftools`, and `vg` are not installed. These tests validate BGZF/index fixture handling and writer round-trip only; they do not prove external `tabix` acceptance. Repo-wide Blood loading remains blocked by the external `data` symlink.
- Next action: Push `feat/m0-package`; obtain external tabix validation before claiming the M0 tabix task passes.
- Push attempt: `git push origin feat/m0-package` -> exit=128, `fatal: could not read Username for 'https://github.com': No such device or address`. GitHub authentication or an approved SSH remote is needed before retrying.

### 2026-12-26, session 14
- Committed the script corrections as `2e00d66` (`fix(scripts): correct fixture download and lock generation`). Staged only `PROGRESS.md`, `scripts/fetch_test_data.sh`, and `scripts/update_data_lock.sh`; left the human-owned `harness/data.lock` and `data` symlink untouched.
- Used the existing public `/mnt/windows-data/PanForge/biosamples/test.vcf.bgz` in isolated `/tmp/panforge-m0-real-fixture.4TwsLy`; temporary host-filesystem tests exercised `bgzf_stats` and a `bgzf_write` round-trip without printing genomic contents.
- Evidence: `blood --json check` -> `ok:true` (`/tmp/panforge-m0-real-fixture.4TwsLy/check-final-2.txt`); focused real-fixture tests -> `passed=2 failed=0` (`/tmp/panforge-m0-real-fixture.4TwsLy/real-fixture-test-2.txt`); full `blood test` -> `passed=10 failed=0` (`/tmp/panforge-m0-real-fixture.4TwsLy/full-test-final.txt`).
- Failed or abandoned: the first temporary writer probe treated compressed bytes as raw input (`849 != 1645`); the temporary harness was corrected to decode BGZF first, then passed. No repository test was changed or weakened.
- Blocked: repo-wide Blood loading remains blocked by the external `data` symlink; external `tabix`/`bgzip` validation was not run, and M0 remains open.
- Next action: Human review of commit `2e00d66` and external tabix validation; the next unticked M0 task needs `vg`.

### 2026-12-26, session 13
- Corrected `scripts/fetch_test_data.sh` and `scripts/update_data_lock.sh`: dry-run no longer creates directories or prints a false repo link; optional-option help matches the implemented HG002 assembly and full-genome FASTA downloads; the real HPRC GFA URL is passed to the lock generator and has a real default fallback.
- Evidence: `bash -n scripts/fetch_test_data.sh scripts/update_data_lock.sh` -> OK; isolated `/tmp/panforge-script-fix.D7ImpL` dry-run with `--with-hg002 --with-all-chr` -> exit=0, no destination or link created, and no lock-generator invocation (`/tmp/panforge-script-fix.D7ImpL/dry-run.txt`); temporary lock-generator run -> exit=0 and emitted the full HPRC URL without `local-or-env` (`/tmp/panforge-script-fix.D7ImpL/proposed`).
- `harness/data.lock` and the `data` symlink were not changed. No real download or Blood test was run; the external symlink still blocks repo-wide Blood loading.
- Next action: Human review of the script corrections; choose a repo-local destination before any real fetch.

### 2026-12-26, session 12
- Reviewed the human-added `scripts/fetch_test_data.sh` and `scripts/update_data_lock.sh`. They stage public Ensembl chr20 FASTA/GFF, 1000 Genomes VCF/TBI, HPRC chr20 graph, and biosamples fixtures, then generate lock entries. No downloads were performed and `harness/data.lock` was not edited.
- Evidence: `bash -n scripts/fetch_test_data.sh scripts/update_data_lock.sh` -> OK; `scripts/fetch_test_data.sh --dest /tmp/panforge-fetch-dry-run.d6Bn0X/data --link-dir /tmp/panforge-fetch-dry-run.d6Bn0X/data-link --dry-run` -> exit=0 with planned downloads only (`/tmp/panforge-fetch-dry-run.d6Bn0X/dry-run.txt`); lockfile status remained modified.
- Issues found: `scripts/fetch_test_data.sh:25` defines the full HPRC URL, but `scripts/update_data_lock.sh:149` can emit `local-or-env:HPRC_CHR20_GFA_URL` when that variable is not exported to its child process; the optional HG002/all-chromosome flags do not fetch all files advertised in the usage text; dry-run still creates directories and prints the repo link as done without creating it. The existing external `data` symlink still blocks repo-wide Blood loading.
- Next action: Human decision on fixing the scripts or using a repo-local data directory; no M0 task was ticked.

### 2026-12-26, session 11
- Done: Ticked M0 `Write compressed output that tabix accepts`. Added `pf_io.bgzf_write` with 32 KiB payload blocks, BGZF header/BSIZE metadata, and the standard BGZF EOF marker; added a `MemFs` test using a 70,000-byte synthetic payload and `bgzf_stats` round-trip (three data blocks plus EOF).
- Branches and commits: `feat/m0-package`; tested code at `4e93006`; previous tested spike code `890184e`; checkpoint docs `fd882dc`.
- Evidence (commands, result files): isolated source-only `(cd /tmp/panforge-m0-bgzf-validate.Xz2t9Y && blood --json check)` -> `ok:true` (`/tmp/panforge-m0-bgzf-check.txt`); `(cd /tmp/panforge-m0-bgzf-validate.Xz2t9Y && blood test)` -> `passed=8 failed=0` (`/tmp/panforge-m0-bgzf-test.txt`); focused `blood test -k bgzf` -> `passed=2 failed=0` (`/tmp/panforge-m0-bgzf-test-focused.txt`). Repo-wide `blood --json check` refused the external `data` symlink. `tabix` and `bgzip` are not installed; external tabix compatibility is not measured.
- Failed or abandoned, and why: repo-wide checks, including `--frozen`, were refused by Blood's workspace loader because of the external storage symlink; validation was rerun in an isolated copy containing only Blood sources, with no changes to the symlink or human-owned lockfile.
- Next action: Human review of the BGZF spike and external tabix validation; the next unticked M0 task needs `vg`, which is not installed.

### 2026-12-26, session 10
- Done: Ticked M0 `Process chunks on several threads and write output in input order`. Added `pf_io.process_chunks` using `std.tasks.par_map` over chunk starts and a `PoolTasks` test that verifies every output byte matches the expected input-order transform.
- Branches and commits: `feat/m0-package`; tested code at `890184e`; previous commits `cd81282`, `cb7a046`.
- Evidence (commands, result files): `blood --json check` -> `ok:true` (`/tmp/panforge-m0-threads-check-final.json`); `blood test` -> `passed=7 failed=0` (`/tmp/panforge-m0-threads-test-final.txt`); `blood test -k parallel` -> `passed=1 failed=0` (`/tmp/panforge-m0-threads-test-focused.txt`). Release/ASan was not run in this session; M0 remains open.
- Failed or abandoned, and why: none. The first implementation compiled and passed on the first run.
- Next action: Start the next unticked M0 task, `Write compressed output that tabix accepts`; do not close M0 yet.

### 2026-12-26, session 9
- Done: Ticked M0 `Read a file at given positions`. Added `pf_io.read_at` with bounds checks, a bounded buffer, and a synthetic `MemFs` test verifying the exact returned bytes.
- Branches and commits: `feat/m0-package`; tested code at `cd81282`; previous docs commit `cb998ec`.
- Evidence (commands, result files): `blood --json check` -> `ok:true` (`/tmp/panforge-m0-readat-check-1.json`); `blood test` -> `passed=6 failed=0` (`/tmp/panforge-m0-readat-test-1.txt`); `blood test -k positional` -> `passed=1 failed=0` (`/tmp/panforge-m0-readat-test-focused.txt`). Release/ASan was not run in this session; M0 remains open.
- Failed or abandoned, and why: none. The first implementation compiled and passed on the first run.
- Next action: Start the next unticked M0 task, `Process chunks on several threads and write output in input order`; do not close M0 yet.

### 2026-12-26, session 8
- Done: Ticked M0 `Read a BGZF file (many gzip members) completely and correctly`. Added `pf_io.bgzf_stats` with 18-byte BGZF header/BSIZE validation, bounded 64 KiB block buffers, per-member decompress, total decoded bytes, CRC32, and member count; added a synthetic three-member `MemFs` test and helper.
- Branches and commits: `feat/m0-package`; tested code at `7388d1e`; previous docs commits `8fc9d41`, `1e689b4`.
- Evidence (commands, result files): `blood --json check` -> `ok:true` (`/tmp/panforge-m0-bgzf-check-1.json`); `blood test` -> `passed=5 failed=0` (`/tmp/panforge-m0-bgzf-test-1.txt`); `blood test -k bgzf` -> `passed=1 failed=0` (`/tmp/panforge-m0-bgzf-test-focused.txt`). Release/ASan was not run in this session; M0 remains open.
- Failed or abandoned, and why: none. The first implementation compiled and passed on the first run.
- Next action: Start the next unticked M0 task, `Read a file at given positions`; do not close M0 yet.

### 2026-12-26, session 7
- Done: Ticked M0 `Stream a 1 GB gzip file with flat memory` after fresh synthetic evidence. `blood --json check` -> `ok:true`; `blood test` -> `passed=4 failed=0`; `gzip-stats` decoded `1073741824` bytes with CRC32 `1677082187` on three runs. Profile: `allocs 16`, `bytes 813.2KiB`, `HEAP LIVE peak 521.6KiB`; three warm `/usr/bin/time` runs -> median wall `0.64s`, median maximum RSS `81,508 KiB`.
- Branches and commits: `feat/m0-package`; tested code at `826d10f`; the tick commit is `8fc9d41`, and docs commits are recorded in `git log`.
- Evidence (commands, result files): `blood --json check` -> `ok:true` (`/tmp/panforge-m0-resume-check.json`); `blood test` -> `passed=4 failed=0` (`/tmp/panforge-m0-resume-test.txt`); `blood profile panforge.main --alloc --heap-live --runs 3 -- gzip-stats /tmp/panforge-m0-synthetic-1g.gz` -> `/tmp/panforge-m0-resume-profile.txt`; synthetic gzip `/tmp/panforge-m0-synthetic-1g.gz` -> 1,073,915,558 compressed bytes, 1,073,741,824 decoded bytes, SHA-256 `44ba7d8ff96bee6fd37aec475357fbc5405d36139af7ba9fad6bf07da54bc254`; three warm runs -> `/tmp/panforge-m0-resume-steady-time-1.txt`, `-2.txt`, `-3.txt` and smoke outputs `/tmp/panforge-m0-resume-steady-smoke-1.txt`, `-2.txt`, `-3.txt`.
- Failed or abandoned, and why: the prior `/tmp/panforge-m0-*` evidence files and `/tmp/blood-repo` were absent after restart, so no old evidence was reused. The first timed run included compilation and was excluded from the median; the three warm runs are the reported measurement. No cross-size comparison was run. Release/ASan was not rerun in this session; M0 remains open.
- Next action: Start the next unticked M0 task, `Read a BGZF file (many gzip members) completely and correctly`; do not close M0 yet.

### 2026-12-26, session 6
- Done: Added `pf_io.gzip_stats` with fixed 64 KiB input/output buffers, count and CRC32 results, one synthetic MemFs test, and a `gzip-stats PATH` CLI spike. Fixed the initial 64 MiB decoder lifetime cap with explicit `max_out: std.u64.MAX`. Code commits: `995370f`, `a9a17c8`, `826d10f`; the M0 task is still unticked pending review.
- Branches and commits: `feat/m0-package`; tested code and latest code commit `826d10f`; this PROGRESS-only update is pending commit.
- Evidence (commands, result files): `blood --json check` -> `ok:true` (`/tmp/panforge-m0-pf-io-large-check.json`); `blood test` -> `passed=4 failed=0` (`/tmp/panforge-m0-pf-io-large-test.txt`); `blood test --release --asan` -> `passed=4 failed=0` (`/tmp/panforge-m0-pf-io-large-release-asan.txt`). The 1 GiB synthetic gzip has SHA-256 `274b00263df6460b12ddaf8c001c8de302779b791ff0dd95fe92e91a7539bf64`, 1,073,924,191 compressed bytes and 1,073,741,824 decoded bytes (`/tmp/panforge-m0-gzip-input-evidence.txt`); CLI smoke returned `1073741824 2589103016`, exit 0 (`/tmp/panforge-m0-gzip-1g-smoke.txt`).
- Measurements: `blood profile panforge.main --alloc --heap-live --runs 3` -> median wall `279.95ms`, `allocs 17`, `bytes 813.8KiB`, `HEAP LIVE ... peak 522.0KiB` (`/tmp/panforge-m0-gzip-heap-profile.txt`). Three `/usr/bin/time -v blood run` runs -> median wall `0.68s`, median maximum RSS `80,932 KiB` (`/tmp/panforge-m0-gzip-time-1.txt`, `-2.txt`, `-3.txt`). `blood profile ... --runs 6 --compare` was `NOISE / INCONCLUSIVE` with allocation delta `+0` (`/tmp/panforge-m0-gzip-compare-6.txt`).
- Failed or abandoned, and why: the first CLI enum catch pattern and argument count were corrected; the first 1 GiB run failed on the default decoder cap and was fixed. A direct small/large profile comparison was rejected because Blood requires identical argument vectors; no cross-size comparison is claimed. Initial Git staging needed approval because `.git` is read-only in the sandbox.
- Next action: After the computer restart, inspect this file and `git status`, rerun `blood --json check` and `blood test`, then review the recorded evidence for ticking the M0 streaming task. Do not close M0; the next unticked task is BGZF reading.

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
