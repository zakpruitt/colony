# 327 — A check that takes minutes

- **Status:** landed, provisional
- **Milestone:** The harness, kept quick
- **Depends on:** 077
- **Pull request:** [#327](https://github.com/zakpruitt/colony/pull/327)

## Intent

Every pull request waits on one job. Of the six a run starts, five end in four to ten minutes; the sixth,
"tool tests that run Godot", took 1296, 1533, 1655, 2080 and 2241 seconds on five runs of the same 60
tests (22 to 37 minutes), and was 290 seconds on 20 December. It is one Python process that plays the
long headless runs one after another, on one core of a runner that has four, and nothing it prints says
which test the time went to. This spec splits that job the way the GUT tests are split and makes it say
where its time goes. Which pacing tests there are, and whether each earns its run, is spec 328.

## Requirements

- **R1. The tools step says where its time went.** After the tool tests that start Godot have run, pass
  or fail, the step prints each test module's seconds, slowest first, and their sum. A module's seconds
  are all of it: what its classes set up once counts too.
- **R2. The tool tests run in parts.** `python tools/dev.py check --only=tools --shard=I/N` runs the I-th
  of N parts of the modules in `tools/tests/godot/`. Every module is in exactly one part, whatever N is;
  a module's tests are never split between parts. The parts are of about the same time by a file of
  recorded seconds beside the modules, the slowest module first, each to the lightest part: the rule the
  GUT shards use, written once and used by both. A module the file does not list counts as the middle
  one of those it lists. With no `--shard`, the step runs every module, as it does today.
- **R3. CI runs them side by side.** The workflow runs the tool tests as four jobs, `tool tests 1/4` to
  `4/4`, each with a time limit of 25 minutes; the job "tool tests that run Godot" is gone. Between all
  its jobs a run still does every step of `check` once and every test once.
- **R4. The recorded seconds are real.** The file of R2 holds each module's seconds as CI printed them
  (R1) for this pull request. `tests/test_times.json` lists every GUT script there is today, from one
  run of the whole suite (it lists 195 of 334, most from 7 December). Both files are written by a
  command, not by hand, and the pull request says which.
- **R5. The slowest GUT script plays what it measures.** `test_175_drawers_share_their_helpers` is listed
  at 222 seconds; the next slowest script is 60. It plays six frames for every tick and records its
  counts once a tick. It plays one frame a tick, and its fingerprints are recorded again on code that is
  otherwise unchanged; what it proves (that the drawers draw what they drew) stands.
- **R6. The format step outlives the next script.** `check`'s `format` step and `dev.py format` hand
  `gdformat` and `gdlint` every script on one command line. Windows allows a command 32,767 characters;
  `dev`'s 898 scripts take 32,663, so three new scripts make the step die with `[WinError 206]` before
  it checks anything. The scripts go to each tool in batches that stay well under that limit, on every
  system; the step fails if any batch does, shows every batch's problems, and says how many scripts it
  checked, as today.

## Interfaces

`python tools/dev.py check --only=tools [--shard=I/N]`; `--shard` with any step but `tools` chosen is
refused with a sentence that says so. `python tools/dev.py test --shard=I/N` is unchanged. The Commands
table in `CLAUDE.md` gains the shard in the row it belongs to and nothing else.

## Acceptance

`tools/tests/test_327_a_check_that_takes_minutes.py`, with no Godot started: R1 on a made-up set of
modules, one failing, both listed with their seconds; R2 that for N from 1 to 6 the parts hold every
module once, that the heaviest part is no more than the lightest plus the slowest module, and that an
unlisted module counts as the middle; R3 by reading the workflow, as `test_077` does (its workflow test
moves with this); R4 that the command which writes each file lists what ran and nothing else. R6 on a made-up tree of scripts whose paths together pass the limit: every script is handed over once, no
command is longer than the batch's size, and a problem in the last batch fails the step. R5 is
`test_175` itself, passing; the pull request gives its seconds before and after, and each shard's seconds
from its own CI run. For the lead: the longest job of the pull request's run, against 22 to 37 minutes.

## Out of scope

Which tool tests exist, their seeds, bands and runs (spec 328). Skipping a job by the files a pull
request changed. Sharing Godot's import between jobs. How many GUT shards there are, and `--jobs`. Any
test but `test_175` and those this spec's own tools change.

## Paths

`.github/workflows/check.yml`, `tools/dev.py`, `tools/tests/` (not the modules in `tools/tests/godot/`:
only the new file of seconds there), `tests/test_times.json`,
`tests/acceptance/test_175_drawers_share_their_helpers.gd`, `CLAUDE.md` (the Commands table),
`.claude/skills/` (where a skill names the jobs), `docs/`, `specs/327-a-check-that-takes-minutes/`

## Open questions

None.
