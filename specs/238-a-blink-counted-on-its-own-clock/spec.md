# 238 — A blink counted on its own clock

- **Status:** landed
- **Milestone:** Economy pass (harness)
- **Depends on:** 216
- **Pull request:** [#234](https://github.com/zakpruitt/colony/pull/234)

## Intent

`test_216`'s `test_r8_a_resting_page_draws_nothing` has failed three times in CI and passed on a
rerun each time ("[26] expected to be <= than [25]: only as the blink turns"): a node drew once
more than the blink was counted to turn. The blink's clock (`UiBar`'s) is static and shared by
every test in a process, so where it stands as the count begins depends on what ran before. A
test that fails one run in twenty teaches lanes to rerun red CI. This spec changes nothing the
game does: it makes that test stand on a clock it set, and finds out whether the extra draw is
the test's counting or a real second draw.

## Requirements

- **R1. The cause is found and written down.** The lane reproduces the failure on purpose (by
  setting `UiBar`'s clock to each phase before the count, as `test_063` sets it, until 26 against
  25 is seen) and says in the pull request which it is: the count of turns and the count of draws
  starting at different moments, or a node drawing twice for one turn.
- **R2. The test stands on its own clock.** `test_r8` sets the blink's clock to a known phase
  before each count (through the helpers `tests/support/` already has: `to_blink_whole`,
  `to_blink_dim`, `to_bar_step`), and counts draws and turns from the same frame, so its bound
  (a node that can be taken draws only as the blink turns) holds at every starting phase; the
  bound is not loosened to hide a second draw. It passes with the clock started at each of at
  least eight phases across a blink, in one test or a loop.
- **R3. If a node does draw twice for one turn, it is fixed** in the node (one `queue_redraw` a
  turn), inside the Paths, with the test that showed it.
- **R4. The same trap elsewhere.** The lane greps the acceptance tests for other counts of draws
  against the blink (`blink`, `turns`) that do not set the clock first, fixes those the same way,
  and lists them.

## Acceptance

`python tools/dev.py test --only=test_216 --jobs=1` passes, and so does the phase loop of R2; the
pull request shows the failure reproduced before the change (R1).

## Out of scope

- Any change to how or when the blink turns, or to what the talent page shows.

## Paths

- `tests/acceptance/test_216_talents_as_icon_trees.gd`, its test base if it has one,
  `tests/support/`, other acceptance tests found by R4
- `game/ui/windows/ability_node.gd` and the file that redraws it on the blink, only for R3
- `.claude/skills/godot-headless-test/SKILL.md` is the lead's: give the lesson as text

## Open questions

None.
