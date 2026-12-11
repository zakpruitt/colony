# 202 — Room in the world

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 195, 200
- **Pull request:** [#202](https://github.com/zakpruitt/colony/pull/202)

## Intent

The two scripts everything on screen passes through are the two with no room left.
`world.gd` is 993 lines of gdlint's 1000: the next thing the world must do cannot be written.
`character_sprite.gd` is 977 lines with 20 public methods of 20. Each holds whole jobs that
are not its own. `World` keeps the cast (which sprites stand in it: making heroes and
monsters, finding who waits in a room ahead, taking away the dead and the left-behind) and
flies the bolts, beside being the frame's conductor. `CharacterSprite` keeps its looks (the
status tint, the glow, how far it sits) and reads its sheet's hulls, beside playing poses.
After this spec each of those is a class of its own that the script holds, `World` reads as
a frame's order of work from top to bottom, and both have room for a year of additions.
Nothing the game shows changes.

## What stands today

Counted on `dev` at `8d08b7c` (spec 200 will have changed a few lines by the time this starts).

| Script | Lines | Its own | Not its own |
|---|---|---|---|
| `world.gd` | 993, 13 public methods | `sync` and its order, events to moves (`_show`, `_act`), following and the camera, the stage and area changes | The cast, about 200 lines (`_show_heroes`, `_add_sprite`, `_note_reach`, `_ensure_heroes`, `_add_monster`, `_hide_unseen`, `_scan_waiting`, `_ensure_fighters`, `_in_fight`, `_settle_heroes`, `_kill`, `_remove`, `_forget`, `_remove_unwanted`, `_goes_down`, `_remove_finished`); the bolts (`_launch`, `_fly_bolts`); where feet are (`_party_feet`, `_leader_id`, `_hero_feet`, `_door_feet`) |
| `character_sprite.gd` | 977, 20 public methods | The poses (`play_idle`, `play_walk`, `play_attack`, `play_move`, `cancel_attack`, `is_attacking`, `play_hit`, `play_death`, `revive`, `set_facing`, `is_dead`, `advance`) | Its looks (`set_status_look`, `set_glow`, `shown_tint`, `shown_glow`, `is_deepglow`), its seat (`shown_sit`, `snap_sit`, `rig_shift`), its sheet's hulls (`_hulls_of` and about 160 lines under it) |

## Requirements

- **R1. Nothing the game shows changes.** Pinned first, committed alone and seen to pass on
  the unchanged code, then dropped for plain asserts as the lane's last commit
  (`implement-spec`, "Tests first"): a played stretch from a seed with a fight in which a
  hero falls and a monster dies, a ranged attacker's bolts, a room ahead with monsters
  waiting, a wipe and the revival, a change of stage and of area, and a hero swapped to the
  bench: each frame, every sprite in the world by id with its place, pose, facing, tint,
  glow, seat and whether it shows, every bolt's place, and the camera's. Every other test
  passes with edits only where it names a method that moved.
- **R2. The cast is its own class.** `World.cast` (the lane names the class; `StageCast`,
  which makes sprites ahead, becomes part of it or is held by it, one home for "which sprites
  exist") answers who stands in the world and makes, hides, kills and removes them.
  `World.character(id)` and `feet_position(id)` stay on `World` as they are asked 100 times
  outside it, and ask the cast. The order of work inside `World.sync` is unchanged, call for
  call (`tools/godot/perf_steps.gd`'s copy is refreshed).
- **R3. The bolts are their own class,** held by `World`, flown from `sync` where they are
  flown today.
- **R4. A sprite's looks and its seat are classes it holds.** `CharacterSprite.look` answers
  the status tint, the glow and what is shown of each; `CharacterSprite.seat` (or as the lane
  names it) answers how far it sits and the rig's shift. The sheet's hulls are read by a
  class of their own. No look is worked out twice a frame that was worked out once, and a
  sprite out of sight is still not posed (spec 194).
- **R5. Room.** `world.gd` is at most 800 lines and `character_sprite.gd` at most 780, with
  rows in `CAPS` holding them at 850 lines each; `CharacterSprite` has at most 14 public
  methods with a row at 17; `World` stays at 13 or fewer with a row at 17; the `harness` step
  lists neither as near a cap. No new class has more than 12 public methods. Nothing private
  becomes public only so a moved class can read it.
- **R6. No new cost a frame.** In side-by-side pairs of `python tools/dev.py perf` on the
  level-60 save for 120 s, three pairs: `World.sync` and its steps, `script_ms` and the
  worst frame each no more than 2% dearer in the median pair.
  At landing the lead took the worst frame as met within its spread: on the save it ran 18 to
  23 ms on the base and 17 to 29 ms on the head (median pair +4%), while every step and
  `script_ms` (-1.4%) held.
- **R7. The docs follow.** `docs/architecture.md` (the world's parts and a frame's order),
  `docs/standards.md` (rows for "a thing that stands in the world" and "a look on a
  sprite"), and `CLAUDE.md`'s cap paragraph and its notes on `World`.

## Acceptance

In `tests/acceptance/test_202_room_in_the_world.gd` and `tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_world_shows_what_it_did` | The stretch: while its numbers are kept, the fingerprint; after, each moment reached and what stands in the world at it |
| R2 | `test_r2_the_cast_holds_who_stands` | Every sprite under the world is one the cast answers for and none other, through a fight, a wipe and a change of stage; none is left when the world is freed |
| R3 | `test_r3_a_bolt_flies_and_lands` | A ranged hit's bolt leaves its shooter, arrives on the tick of the hit and is gone after |
| R4 | `test_r4_a_look_is_worked_out_once` | A counter beside the look's working: once a frame with a status and a glow both on, none for a sprite out of sight |
| R5 | `tools/tests/` beside the caps' other tests | 851 lines fails the step and 850 passes, for each; 18 public methods fails for `CharacterSprite` |
| R6 | the `perf` tables in the pull request | |

For the lead to look at: the showcase's fight, wipe and crossing moments before and after.

## Out of scope

- How events reach listeners and what a kill's frame costs (spec 198, next).
- `Hud` (853 lines of its 1000, 15 public methods held): no room is needed yet.
- What anything looks like.

## Paths

- `game/world/world.gd`, `game/world/stage_cast.gd`, new scripts under `game/world/`
- `game/entities/character_sprite.gd`, new scripts under `game/entities/`
- any script under `game/` or `tools/godot/`, and any test, only on a line that calls a moved name
- `tests/acceptance/test_202_room_in_the_world.gd`, `tools/tests/`, `tools/dev.py` (`CAPS`)
- `docs/architecture.md`, `docs/standards.md`, `CLAUDE.md`

## Open questions

None.
