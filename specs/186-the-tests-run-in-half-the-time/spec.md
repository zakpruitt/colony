# 186 — The tests run in half the time

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** —
- **Pull request:** —

## Intent

The whole suite is about 1350 GUT tests and takes about 20 minutes on Zak's machine in one
process; CI splits it over four shards of four to five and a half minutes each. Twenty minutes
is too long for a lane to wait and too long for Zak. This spec measures where the time goes and
cuts it at least in half, without removing or weakening a test.

## Requirements

- **R1. Measured first.** `python tools/dev.py test --times` (with `--only` and `--shard` as now)
  prints, after the run, the slowest 30 test scripts and the slowest 30 tests with their
  seconds, and the total. The lane runs it once on the unchanged suite and puts that table in
  the pull request, with where the time goes by kind (waiting on real frames or timers, building
  a `Main`, stepping the sim, loading, GUT's own overhead).
- **R2. Half the time.** On the lane's machine the whole suite, started by one
  `python tools/dev.py test`, finishes in at most half the wall time measured in R1, and the pull
  request gives both numbers. The lane chooses how, and may combine:
  - running shards as several Godot processes at once (`--jobs=N`, a sensible default from the
    machine's cores and free memory, the output of each kept apart and a failure in any failing
    the run);
  - replacing waits on wall time (`await get_tree().create_timer(…)`, `wait_seconds`, frames
    awaited for a clock) with stepping the thing under test;
  - building what many tests build once (a fixture, a cached start) where tests cannot then leak
    into each other;
  - cutting a loop that proves nothing more by running longer.
- **R3. No test is lost or weakened.** The count of tests that run is no lower than before; no
  assert is removed or loosened except where the lane shows, test by test in the pull request,
  that the new form proves the same thing. No test is marked pending or skipped. A test that was
  seen to fail for its requirement still fails if the code is broken that way: for each test
  whose body changes in more than its waiting, the lane breaks the code under it once and sees
  it fail, and lists those.
- **R4. Still steady.** The suite passes three times running with the new default, and each
  shard passes alone (`--shard=I/N`), so no test depends on one before it. Tests that share a
  static clock or a file keep their rules (`UiBar`'s clock, `ColonyTest.save_path()`, which is
  per process).
- **R5. CI is no slower.** `.github/workflows/` keeps its shards or changes them only to be
  faster; the pull request's own CI run shows each tests job no slower than dev's last.
- **R6. The harness says how.** `CLAUDE.md`'s command table has the new flags, and the
  `godot-headless-test` skill says in a few lines what makes a test slow and what to do
  instead, from what R1 found.

## Interfaces

`python tools/dev.py test [--times] [--jobs=N]`.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `tools/tests/test_186_test_times.py` | `--times` parses GUT's output into the two tables; `--jobs` splits into shards and fails if one fails |
| R2 | none | The two wall times in the pull request |
| R3 | `tools/tests/test_186_test_times.py` | The count of test functions under `tests/` is at least the count recorded before |
| R4 | none | The three runs and the shard runs, in the pull request |
| R5 | none | CI |
| R6 | none | Read |

## Out of scope

- What the game does: nothing under `sim/`, `game/` or `data/` changes, but for a seam a test
  needs to step something instead of waiting for it, each listed for the lead.
- Deleting or merging tests, changing GUT (`addons/gut/`).
- The other check steps.

## Paths

- `tools/dev.py`, `tools/godot/`, `tools/tests/`
- `tests/` (every file, for its waiting and set-up only)
- `.github/workflows/`
- `CLAUDE.md` (the command table, and a line under the tests rules), `.claude/skills/godot-headless-test/`
- `docs/wiki/technical.html`

## Open questions

None.
