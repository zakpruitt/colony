# 357 — Goals read on a tick

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 037, 342
- **Pull request:** [#357](https://github.com/zakpruitt/colony/pull/357)

## Intent

The frame's goals already word themselves only when something they read has changed. Finding that
out is the cost: on every rendered frame `Goals._read_from_changed` reads some sixty values from the
simulation, among them each hero's points, every upgrade's rank and whether it is open, and for
every workshop and great work a price worked out from the content. It was measured at 0.218 ms of
a 4.02 ms frame, the largest single step of the HUD, and nearly all of those values can change only
when the simulation steps. Spec 342 met the same thing in the frame's words and asked only on a
tick or a command; this does the same for the goals. A player sees no difference.

## Requirements

- **R1. Between two steps the goals work nothing out.** On a frame where the simulation has not
  stepped, `advance` takes a first look at plain values only: the simulation's tick, the HUD's own
  state (what the player has opened or asked for, a celebration running out, the counting goal's
  bar) and the fields a command or a hand edit can move without a step (among them the target
  stage, Auto, the guardian order, the stage, gold, each hero's skill and XP, each skill's
  practice, each workshop's level and each great work's stage). Only when one of those differs
  does it do the full reading, which alone asks anything worked out from the content (a price,
  whether an upgrade is open, the Camp's goal). The first look is one function with its list in
  one place, and its doc comment says what belongs in it: a plain field something other than a
  step can change.
- **R2. A goal is never late.** On the frame after any step or command that changes what
  `applicable()` gives, the goals shown are those. A test steps a game tick by tick through every
  state of the expedition, a purchase, a level gained, a guardian beaten and a great work begun,
  and after each `advance` compares what is shown with a fresh reading.
- **R3. It is measured.** `python tools/dev.py perf --seconds=60`, step `goals`, twice on `dev` and
  twice on the branch, in turn; the four numbers are in the pull request. If the step is not
  clearly cheaper, the lane stops and reports instead of opening the pull request.
- **R4. Nothing on screen changes.** The tests of 037, 049, 066, 080, 194, 206, 282, 322 and 342
  pass unchanged: several set the simulation by hand and call `advance` with no step, which the
  first look's plain fields are there to see. A test that fails only because it edits something by
  hand that R1's list does not hold is met by adding that plain field to the first look, not by
  changing the test; the pull request names each field added and the test that needed it.

## Interfaces

None. `Goals.advance(delta)` keeps its signature; `game/hud/hud.gd` is not changed (another lane
holds it).

## Acceptance

`tests/acceptance/test_357_goals_read_on_a_tick.gd`: R1 counts the full readings made over frames
between two steps with nothing moved (none), and after a hand edit of each kind of field in the
first look (one each), by a counter the test can read as spec 349 gave the bolt trails, seen to
fail first; R2 as written, seen to pass on the unchanged code before the change and after it. R3
is the pull request's numbers. R4 is the older tests.

## Out of scope

What the goals are, their order and their words. `CampGoal`'s choice of goal (spec 355).

## Paths

`game/hud/goals.gd`, `game/hud/skill_goals.gd`, `tools/godot/perf_steps.gd` (only if its copy of a
step breaks), `tests/`, `docs/`, `specs/357-goals-read-on-a-tick/`

## Open questions

None.
