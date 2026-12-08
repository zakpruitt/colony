# 196 — Room in the props: a prop answers for itself

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 104, 107, 191
- **Pull request:** [#196](https://github.com/zakpruitt/colony/pull/196)

## Intent

`QuestProps` (785 lines) has 20 public methods of gdlint's 20 and `SideProps` 19: the next quest
or side path that needs one more question of its prop cannot have it. Most of those methods are
one question each about one prop, asked with the prop's place (`part_of(depth, chamber)`,
`is_glinting(depth, chamber)`, `gate_spot(stage, index)`), and the answers already sit together
in the record each script keeps for a prop (`QuestProps.Shown`). After this spec a caller asks
the script for the prop once and asks the prop the question, so a new question is a method on
the prop, and each script has room for at least six more. Nothing the game shows changes.

## What stands today

Counted on `dev` at `75f465b`. Callers are counted by method name over `game/` and `tests/`.

| Script | A question about one prop | Asked by |
|---|---|---|
| `QuestProps` | `prop`, `part_of`, `is_done`, `looks_of`, `overlay_of`, `dressing_of`, `glint_part`, `is_glinting`, `head_of`, `spot` | tests almost alone; `spot` by `quest_effects.gd` and `quest_stage.gd` |
| `QuestProps` | about the quest being worked: `bar_fraction`, `worker_label`, `party_chamber` | `party_chamber` by `quest_effects.gd` and `quest_stage.gd`; the others by tests |
| `SideProps` | `gate`, `cache`, `gate_spot`, `cache_spot`, `is_open`, `glint_part`, `is_glinting`, `has_draught` | tests; `cache_spot` once in the game |
| `SideProps` | about the gate being worked: `worked_spot`, `worked_side`, `worked_height`, `worked_name` | one caller each in the game |

The statics (`spot_in`, `floor_span`, `looks_in`, `sheet_of`, `part_of(shown)`, `height_of`,
`origin`) are not counted by the cap and stay.

## Requirements

- **R1. Nothing the game shows changes.** Written first and seen to pass on the unchanged code:
  a fingerprint of both scripts over a played stretch that holds each kind of quest waiting,
  worked and done, a wanderer mended and walking off, a gate worked and opened, a cache opened
  and a prop pointed at (`point_at`), taken each frame from every question in the table for
  every prop built (the answers, each sprite's texture region, position, visibility and
  modulate, and what each overlay drew). It passes at the end with only its receivers moved.
  Every other test passes with edits only where it names a method that moved (a local taken
  once where the line would wrap), never in what it asserts.
- **R2. A quest prop answers for itself.** `QuestProps.at(depth, chamber_index)` answers the
  prop there, never null (a place with none answers one shared prop that says so:
  `sprite` null, `part` empty, not done, nothing glinting, the spot the static works out), as a
  class of its own file (`Shown` made one, or beside it) with the ten questions as its methods
  or members under today's names less the `_of`. `QuestProps` keeps `at`, `prop_count`,
  `party_chamber`, `goal_for`, `setup`, `clear`, `scan`, `animate`, `catch_up` and what the
  work answers (R3).
- **R3. The work on show answers for itself.** `QuestProps.work` answers `bar_fraction()` and
  `worker_label()`, and `SideProps.worked` answers `spot()`, `side()`, `height()` and `name()`
  as the four `worked_` methods do today, each an object the script makes once.
- **R4. A side prop answers for itself.** `SideProps.gate_at(stage, index)` and
  `cache_at(stage, index)` answer as R2's `at` does, with `sprite`, `spot`, `is_open`,
  `glint_part`, `is_glinting` and `has_draught`.
- **R5. Room.** `QuestProps` and `SideProps` each have at most 13 public methods, rows in `CAPS`
  hold each at 17, `quest_props.gd` is at most 700 lines, and the `harness` step lists neither
  as near a cap. No new class has more than 12.
- **R6. No new cost a frame.** `animate`, `scan` and the listeners make no call and no
  allocation they do not today: `at`, `gate_at` and `cache_at` build nothing (they hand out the
  record kept), and nothing in the game asks them in a frame where it asked nothing before.
- **R7. The docs follow.** `docs/standards.md` says a question about a prop is a method on the
  prop; `docs/architecture.md` and `CLAUDE.md`'s cap paragraph name the new homes and numbers.

## Acceptance

In `tests/acceptance/test_196_room_in_the_props.gd` and `tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_props_show_what_they_did` | The fingerprint, recorded on the unchanged scripts; the test asserts each moment the requirement lists was in the stretch |
| R2 | `test_r2_a_quest_prop_answers` | Each question of a prop waiting, worked and done equals what the scene shows; a place with no prop answers the empty one, the same object each time |
| R3 | `test_r3_the_work_on_show_answers` | Nothing while travelling; the share and the worker's label while a quest is worked; the four answers while a gate is |
| R4 | `test_r4_a_side_prop_answers` | A gate shut and opened, a cache with and without a draught, a place with none |
| R5 | `tools/tests/` beside the caps' other tests | 18 public methods fails the step, 17 passes, for each script |
| R6 | `test_r6_asking_builds_nothing` | A thousand asks of each accessor leave `Performance`'s object count where it was |

For the lead to look at: the showcase's quest and side path moments, before and after.

## Out of scope

- What a prop looks like or does; `QuestLooks`, `QuestStage`, `QuestEffects` beyond a moved call.
- `World` (specs 194, 195 and a later one are in it).

## Paths

- `game/world/quest_props.gd`, `game/world/side_props.gd`, new scripts beside them
- any script under `game/` or `tools/godot/`, and any test, only on a line that calls a moved name
- `tests/acceptance/test_196_room_in_the_props.gd`, `tools/tests/`, `tools/dev.py` (`CAPS`)
- `docs/standards.md`, `docs/architecture.md`, `CLAUDE.md`

## Open questions

None.
