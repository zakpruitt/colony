# 377 — The harness in parts

- **Status:** landed, provisional
- **Milestone:** The harness, kept quick
- **Depends on:** 077, 186, 327, 328
- **Pull request:** [#376](https://github.com/zakpruitt/colony/pull/376)

## Intent

On 2026-12-25 Zak asked for the CI builds and the tests to be cleaned up significantly, and for the code
to follow one form that is easy to extend. The least tidy code in the repository is the harness itself:
`tools/dev.py` is 2,389 lines with one function for each rule, its tests are 66 modules named for the
specs that added them, several of which play the same hours of the game again, and the workflow says the
same setup three times. This spec gives the harness one form: a module for each job and a table for each
kind of thing that is added, so that a new rule, step, command, cap or option is a row. No number and no
behaviour of the game changes.

## Requirements

- **R1. `dev.py` is a command line and nothing else.** Its work is in `tools/devkit/`, a module for each
  job, whose `__init__.py` says what to extend for each kind of addition. Every command and option there
  was is there and does what it did, but for those R6 names.
- **R2. A rule is a row.** Each rule about what a script may say is a row of one table: the pattern,
  the folders, the scripts let off, what to do instead. Each has an example of what it finds and of what
  it lets by, and the test of the rules fails on one without. On the repository and on a copy of it
  seeded with mistakes the rules find the lines they found.
- **R3. A cap is a row.** Every limit on a script's lines or public methods, those only a tool test held
  too, is in `CAPS`, and `check --only=harness` tells of all of them. A row or a rule's home that names a
  script which is gone fails, and so does an allowance for a copied helper that is no longer copied.
- **R4. A tool test stands on shared pieces and plays a run once.** The tests are modules named for what
  they test. Those that need no Godot share one file of pieces; those that start it are in
  `tools/tests/runs/` and share another, and each headless player is played once, by one module, for every
  question asked of it. Every band, table and seed that held the game's hours, wipes, pay, kiln and
  mastery holds them still; the table of hours is of a player who recruits too, so that one set of runs
  answers what three did, and `docs/balance.md` has its numbers.
- **R5. A CI job is a row.** The workflow is one job with a matrix of `dev.py` commands, each job named
  for its command, over one shared setup. A test holds the rows to running every step of `check` once and
  every shard once. The actions run on a Node that GitHub still supports.
- **R6. What changes for who runs it.** `check`'s step `art` is the two lints alone; `tools` is the
  tools' tests that need no Godot; `runs` is those that start it. The command `runs` takes `--only`,
  `--shard` and `--record-times`, as `test` does; `check --shard` and `tool-times` go. A bad value of an
  option is refused by the parser, with exit code 2. `format` leaves LF line ends on Windows too.
- **R7. Nothing is said twice about it.** `CLAUDE.md`, the standards, the guides, the skills and the wiki
  name what there is now. A test holds `CLAUDE.md`'s table to every command, its options and the steps.
- **R8. A failed run of the tests says what failed.** Each failed test by name with the first of its
  asserts, each `SCRIPT ERROR` once with where it was, and the file in `.shots/` that holds all a part
  printed: nobody searches megabytes of it for the line.

## Interfaces

`python tools/dev.py runs [--only=NAME] [--shard=I/N] [--record-times]`. The tables: `steps.STEPS`,
`rules.RULES`, `caps.CAPS`, `harness.CHECKS`, `sim.OPTIONS`, `sim.COLUMNS`, `art.CATEGORIES`,
`art.FOLDERS`, and `COMMANDS` in `dev.py`.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_steps`, `test_sim`, `test_shots`, `test_perf`, `test_gut`, `test_formatting` | what each command is told and prints |
| R2 | `test_rules`, `test_words`, `test_suite` | every rule on its example, its homes and other folders |
| R3 | `test_caps`, `test_harness`, `test_suite` | over a cap, a stale row, a stale allowance |
| R4 | `test_tool_tests`, and the modules of `tools/tests/runs/` | the split, and the game's hours |
| R5 | `test_workflow` | the rows against `STEPS` |
| R6, R7 | `test_guides`, `test_tool_tests`, `test_formatting` | the table against the parser |
| R8 | `test_gut_output`, `test_gut` | what a failed run's own words come down to |

The pull request gives: the old rules against the new on a seeded copy, the old art tests against the new on
a mutated `art.py`, the seconds of each job before and after, and the tests that are gone with why.

## Out of scope

The GUT tests and how many shards they take (spec 380). The scripts of the game (spec 379).
`tools/godot/run_sim.gd`. Sharing Godot's import between jobs. Skipping jobs by the files changed.

## Paths

`tools/` (but `tools/godot/`), `.github/`, `CLAUDE.md`, `docs/` (what names the harness), `.claude/skills/`
(the same), the header comments of `tests/acceptance/` that name a tool test,
`tests/test_times.json`,
`specs/377-the-harness-in-parts/`

## Open questions

None.
