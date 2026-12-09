# 201 — Loose ends of the room round

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 190, 199
- **Pull request:** [#200](https://github.com/zakpruitt/colony/pull/200)

## Intent

The reviews of specs 189 to 199 each left a small thing that was right to merge past and wrong
to leave: tests that reach into the simulation in a way its new classes no longer make safe, a
call that only stepping should make used as a read, a wiring step a caller must remember, and
five answers of the stage list that no test holds. None changes what the game does. This spec
closes them so the base is clean before anything is built on it.

## Requirements

- **R1. A test ends a fight one way.** Six places in five tests set `expedition.battle = null`
  by hand (`test_026`, `test_030`, `test_056`, `test_169`, `test_185` twice), which leaves
  `Chambers` believing a fight is on in that chamber. `ColonyTest` gains one helper that ends
  the fight in hand as the simulation would leave it with nobody fighting (the lane finds
  what "as the simulation would" needs: the chamber's record, the state, the events), the six
  places use it, and a `harness` rule fails `.battle = null` under `tests/`.
- **R2. A read is a read.** `Chambers.record` makes and moves a chamber's record on and is
  "called only by stepping, never by a read"; `test_049` and `test_chamber_refill_tick` call
  it to look. They ask a read instead (one that exists, or one the lane adds to `Chambers`
  within its cap, that makes nothing and moves nothing on), and a test shows that asking it
  a thousand times in a run leaves the run's state hash where it would have been.
- **R3. An expedition follows its own areas.** `Simulation` calls
  `expedition.travel.follow(expedition)` after making one; an `Expedition` made any other way
  answers `progress_of` wrongly until someone remembers to. The expedition does it as it is
  made, the call in `Simulation` goes, and every place under `tests/` and `tools/` that made
  one and called it by hand loses the call. `Expedition` stays within its caps (16 public
  methods, 800 lines). A 20-minute run's state hashes and events from a seed are what they
  were (pinned first on the unchanged code; the recorded numbers dropped as the last commit,
  `implement-spec`, "Tests first").
- **R4. The stage list's five unheld answers are held.** Plain asserts, each seen to fail when
  the answer is broken: the up-arrow's rectangle when the party is above a list scrolled
  away, and the down-arrow's; `scroll.points_up()` when the party's row is exactly the top
  row of a list scrolled away; that a scroll of one rung eases (is between its start and its
  end a frame later, there within a second) and a jump of more than the list's length snaps;
  and the diamond's box from `layout.mark_rect(depth, &"diamond")` against the rung's.
- **R5. Nothing the game does changes.** Every other test passes unedited.

## Acceptance

In `tests/acceptance/test_201_loose_ends_of_the_room_round.gd`, `tests/unit/` and `tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_fight_ended_by_hand_leaves_the_chamber_right` | After the helper: no battle, the chamber not thought fought-in, the next step walks on and the next fight starts as in a run where the fight was won |
| R1 | `tools/tests/` beside the rules' other tests | A made-up test that sets `.battle = null` fails the step, naming file and line |
| R2 | `test_r2_looking_at_a_chamber_changes_nothing` | A run read a thousand times a tick against one not read: equal hashes |
| R3 | `test_r3_an_expedition_made_alone_knows_its_progress` | An `Expedition` made without a `Simulation` answers `progress_of` for its areas |
| R3 | `test_r3_a_run_is_what_it_was` | The pinned run, while its numbers are kept |
| R4 | `test_r4_…` one per answer | As the requirement lists |

## Out of scope

- The game's speed and its tests (spec 200 is rewriting those now).
- `World`, `CharacterSprite`, the effects.

## Paths

- `tests/` (the helper on `tests/colony_test.gd`, the named tests, the new test)
- `sim/expedition/expedition.gd`, `sim/expedition/chambers.gd`, `sim/expedition/area_travel.gd`,
  `sim/simulation.gd`; `tools/` only on a line that calls `follow`
- `tools/dev.py` (the rule), `tools/tests/`
- `docs/standards.md` and `CLAUDE.md` if a rule a lane must know changes

## Open questions

None.
