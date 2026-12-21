# 275 — A send test that stands whatever ran before it

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 254, 264, 267
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

`test_254_gathering_on_screen.gd`'s `test_r1_send` passes alone and in CI's shards, and fails ("about
30 glowcaps", `day_trip`) when its script shares a Godot process with the other `test_25*` scripts
(`python tools/dev.py test --only=test_25 --jobs=1`), on `dev` at 4571eb64 and since. The suite's rule
is that a test passes whatever ran before it. After this it does, and the cause is known and written
down. Nothing the game does changes, unless the cause is a bug in the game, in which case the lane
stops and reports it.

## Requirements

- **R1. The cause is found, not guessed.** The lane reproduces the failure, finds what an earlier script
  leaves behind that changes the haul the panel words (a static, a cached content resource changed in
  place, a knack, a rank, a seed), and names the script, the state and the line in the pull request.
- **R2. The test stands.** `test --only=test_25 --jobs=1` passes, and `test_254` passes alone, with
  every assert of `test_254` as strong as it is today. The fix is at the cause: a test that changes
  shared state gives it back (in its `after_each`, through `ColonyTest` or a fixture if a second test
  needs it), or `test_254` sets what it stands on first. Asserting less is not a fix.
- **R3. The others of its kind.** The lane greps the tests for the same leak (the pattern R1 found) and
  fixes each in the same way, listing them in the pull request; if the pattern can be told from source
  text, a `harness` rule in `tools/dev.py` with its test in `tools/tests/` refuses the next one.
- **R4. Nothing else moves.** No file under `sim/`, `game/` or `data/` changes.

## Interfaces

None new, beyond a helper on `ColonyTest` or a fixture if R2 needs one.

## Acceptance

`python tools/dev.py test --only=test_25 --jobs=1` passes (seen to fail first on `dev`), each changed
script passes alone, and CI is green. R3's rule, if written, has its test on a made-up tree.

## Out of scope

Speeding the suite. Any other flaky test not of this pattern (name it in the report). A change to what
the trip panel words.

## Paths

- `tests/` (the leaking scripts, `test_254`, `tests/colony_test.gd`, `tests/support/`)
- `tools/dev.py` and `tools/tests/` only for R3's rule
- `docs/guides/` or `.claude/skills/godot-headless-test/` for the lesson, as its own commit

## Open questions

None.
