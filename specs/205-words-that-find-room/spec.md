# 205 — Words that find room

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 010, 193, 198, 200
- **Pull request:** [#204](https://github.com/zakpruitt/colony/pull/204)

## Intent

Two rough spots Zak named. At the one pace about 13% of blows find no room for their number, and
the number is dropped, so damage the player dealt is never shown. And heroes who level in the
same moment write `LEVEL UP` over one another. After this spec every blow's damage is on screen
in some number, and words over heroes stack.

## Requirements

- **R1. Blows that land together join.** A blow (or a heal) on a target that already has a number
  of the same kind (`damage` or `heal`), colour and size over it, shown for less than 0.15 s
  (`JOIN_SECONDS`), makes no new number: the one showing takes its amount (it shows the sum, a
  heal's `+` kept), where it is, with the life it has left. A critical hit joins only a critical
  hit's number. A join that would make the grown number's box share more than
  `NumberPlace.OVERLAP` of the smaller box with another number showing, at any moment of the
  path it has left, does not happen: the blow gets a number of its own, placed as any other.
- **R2. A number with no room joins rather than vanishes.** When no step is clear for a new
  number (and at the cap of 40), it joins the newest number of its kind and colour over the same
  target, whatever that one's age and size; only when the target has none is the blow not shown.
  Such a join happens even where the grown number then overlaps a neighbour (better crowded
  than lost), and the number is marked as grown for want of room (`FxText.crowded`).
- **R3. A number that grew says so.** A number that takes an amount pops: drawn at its next
  larger font multiple for 0.08 s, then as before, about its own middle. Its kept path
  (`FxText.rects_ahead`, `bounds_ahead`) is that of the box it has after the join, so later
  numbers keep clear of the longer text.
- **R4. The share of blows not shown is counted, and small.** `CombatEffects` counts the blows
  and heals it was asked to number and those not shown in any number, and `python tools/dev.py
  perf` reports both (`"numbers": {"asked": N, "lost": M}`). On
  `perf --save=.shots/zak13.save --seconds=120` the lost share is 2% or less; the pull request
  gives it before (on `dev`, counted the same way) and after.
- **R5. Words over heroes stack.** `LEVEL UP` and `Learned <skill>` over a hero start clear of
  every such word already showing: if its box would share any pixel with one, it starts above
  the highest of those it would touch, 2 pixels clear, and keeps that height over its hero as it
  follows and rises. Four heroes levelling in one tick show four lines, none touching another,
  each over its own hero across and in party order upward. A hero who levels alone has its words
  where they are today (`LEVEL_UP_RAISE`).
- **R6. A frame costs no more.** On the same `perf` run, the `effects` part's average and the
  worst frame are no higher than on `dev` by more than 0.05 ms and 1 ms; a kill's frame makes at
  most as many texts as before. Joining looks only at the numbers showing (no search of the
  tree, no text measured that was not going to be).
- **R7. Room in the file.** `game/effects/combat_effects.gd` is at 744 of its 750 lines: the
  making, joining and counting of numbers moves to a class of its own that `CombatEffects` holds
  (`CombatEffects.numbers`), and `combat_effects.gd` ends at 700 lines or fewer.

## Interfaces

```gdscript
# game/effects/fight_numbers.gd
class_name FightNumbers
extends RefCounted
const JOIN_SECONDS: float = 0.15
const POP_SECONDS: float = 0.08
var asked: int   # blows and heals it was asked to number
var lost: int    # of those, shown in no number
func show_number(target_id: int, amount: int, kind: StringName, color_name: StringName, crit: bool) -> void
func live() -> int   # numbers showing (CombatEffects.live_numbers() hands this over)

# game/effects/combat_effects.gd
var numbers: FightNumbers
```

How a text takes an amount and pops (`FxText`) is the lane's.

## Acceptance

`tests/acceptance/test_205_words_that_find_room.gd`:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_blows_that_land_together_join` | two hits 0.1 s apart on one monster: one number showing the sum, in the first's place; 0.2 s apart: two; a crit and a hit: two; two heals join with their `+` |
| R2 | `test_r2_a_number_with_no_room_joins` | a target ringed with numbers until no step is clear: the next blow's amount is added to the newest over that target and `lost` stays 0; a target with none and no room: `lost` is 1 |
| R3 | `test_r3_a_number_that_grew_pops` | the multiple drawn at 0, 0.04 and 0.1 s after a join; `bounds_ahead` holds the new box |
| R4 | `test_r4_blows_are_counted` | `asked` and `lost` over a played fight; the `perf` numbers in the pull request |
| R5 | `test_r5_words_over_heroes_stack` | four `LEVEL_UP` events in one tick: four boxes, no two intersecting, across over their heroes; one alone at `LEVEL_UP_RAISE`; `Learned` with `LEVEL UP` clear of each other |
| R6 | the `perf` numbers in the pull request | |
| R7 | the `harness` step (lower the row in `CAPS` to 700) | |

Tests that pin one number a blow follow R1 and R2, their asserts changed and none removed:
`test_018` (its no-overlap assert holds for every pair but one with a `crowded` number),
`test_057` (a blow counts as numbered when a number took its amount that frame), `test_079`
(its bursts are spaced or coloured so none joins and the recorded starts stand; recorded again
only if that cannot be done), and `test_010`, `test_193`, `test_198` where blows now join.

Tests that pin a dropped number follow R2 (`test_010`, `test_193`, `test_198`, `test_200` where
they assert a number is not shown for want of room). For Zak's playtest: whether a growing
number reads as one big hit or as several.

Shots for the pull request: the showcase's `level_up` moment with all four heroes levelling at
once (a throwaway scene under `.shots/`), and a fight on `.shots/zak13.save`, before and after.

## Out of scope

- The numbers' colours, sizes, lives, arcs and the steps tried (`NumberPlace.SPOTS`).
- `QUEST!`, banners in the middle of the screen, a guardian's lines.
- Anything on the UI layer.

## Paths

- `game/effects/fight_numbers.gd` (new), `game/effects/combat_effects.gd`,
  `game/effects/number_place.gd`, `game/effects/fx_text.gd`, `game/effects/loop_beats.gd`,
  `game/effects/quest_effects.gd` (only where `Learned` is placed)
- `tools/godot/perf.gd`, `tools/godot/perf_meter.gd`, `tools/dev.py` (the report's `numbers`,
  the `CAPS` row), `tools/tests/` for those
- `tests/acceptance/test_205_words_that_find_room.gd`; `test_010_combat_effects.gd`,
  `test_076_one_pool_for_effects.gd`, `test_193_no_frame_stalls.gd`,
  `test_198_a_kills_frame_fits.gd`, `test_200_one_pace.gd` only where an assert pins a number
  dropped for want of room or names a member that moved;
  `test_018_seeing_the_loop.gd`, `test_057_lively_moves.gd`, `test_079_effect_nodes.gd`,
  `tools/tests/test_082*` as named under Acceptance
- `docs/architecture.md` (where it describes the numbers), `docs/wiki/combat.html` if it says a
  number may be dropped, `CLAUDE.md` (the `combat_effects.gd` cap)

## Open questions

None.
