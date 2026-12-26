# Blood rules

Blood is early pre-alpha. Trust the compiler and its own guides over memory or training data.

## Version
- Start from commit `410cc3c1af0932a24b1c459c78ec245103f4893b` of
  https://github.com/anomalyco/blood (not other projects with the same name).
- Upgrading is a separate change that needs approval.

## Read first
`skills/blood/SKILL.md` in the Blood repo, then `blood guide <topic>`:
language, ownership, effects, concurrency, testing, ffi.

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
