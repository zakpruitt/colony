# 241 — Pets at Camp

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Pets
- **Depends on:** 239, 240
- **Pull request:** [#243](https://github.com/zakpruitt/colony/pull/243)

## Intent

A rare find should stop the player for a second, and then be a choice. This spec announces it,
gives pets a tab at the Camp where one is sent down with the party, and tells of a find made
while the game was closed.

## Requirements

- **R1. A find is an event.** A `PET_FOUND` heard fresh shows the grand banner with the pet's
  picture, `Gloop found!` and the line `It dropped from a Slime. Take it along at Camp.`, and
  always writes a gold line in the journal (`A Slime dropped Gloop!`). A stale one writes the
  line alone.
- **R2. A Pets tab.** The Camp window gains a fourth tab, `Pets`, after Heroes: a row for each
  pet in order. A found one shows its picture, its name, what it does in one line with its numbers
  read from its data, and a button, `Take along` or, for the one fielded, a lit `With the party`
  that sends it back. The row and the button follow the simulation the frame it changes.
  While the party is in a fight that began without the pet fielded, its button's tooltip says it
  helps from the next fight on, as a fight keeps the pet it began with (239).
- **R3. One not found is a hint.** Its row shows its figure as a plain silhouette, `???`, and the
  area to look in (`Something small lives in the Old Crypt`), from the area of its first drop. Its
  tooltip says which monsters drop it and how rarely (`Wraith: 1 in 1,000`) once the party has
  opened that area, and only the area before. The tab's foot counts them: `1 of 3 found`.
- **R4. The Camp's tag counts a new one.** A pet found and not yet seen on the tab adds one to
  the Camp button's tag until the tab is opened. After loading a save nothing is new.
- **R5. Away.** The away report has a gold line for each pet found while the game was closed
  (`Found Wick, dropped by a Wraith`), above the counts.
- **R8. Names in a sentence.** An area is named as `ResourceIcon.in_sentence` names it. In every
  line of R1 and R5 an area's guardian is `the` (`the Slime King dropped Gloop`, `dropped by the
  Bone Lord`) and any other monster `a`, as every pet drops from a guardian too; a line that opens
  with the name takes a capital.
- **R6. It fits.** Every tab fits the window in both rooms (960x540 and 1280x720), with every pet
  found and with none, and an open, resting Pets tab draws nothing.
- **R7. The wiki says it.** A section on pets: the three, their pictures, where each drops and at
  what odds, and what it does.

## Interfaces

```gdscript
# game/ui/windows/pets_tab.gd, made by ShopWindow as RosterTab is
class_name PetsTab
func row_of(id: StringName) -> PetRow
# ShopWindow.Page gains PETS, last
# AwayReport gains: var pets_found: Array[Vector2i]  (the pet's place, the dropper's in monster_ids)
```

The dropper's kind is the event's amount (239).

## Acceptance

`tests/acceptance/test_241_pets_at_camp.gd`, one test for each of R1 to R6 and R8, named for it
(`test_r1_a_find_is_an_event` to `test_r6_it_fits`), each with its other case: R1 stale, R2
sending one back, R3 before and after the area opens, R4 after a load, R5 away time with no find,
R8 a guardian's drop beside another monster's.

For Zak's playtest: whether the find feels like a rare drop.

## Out of scope

- A key of its own, a window of its own, a pet's picture on the HUD, sorting, renaming, a sound of
  its own (the banner's plays). The numbers of 239.

## Paths

- `game/ui/windows/pets_tab.gd`, `pet_row.gd`, `shop_window.gd`, `away_window.gd`,
  `game/ui/frame/milestones.gd`, `game/ui/ui_icon.gd`
- `game/hud/journal.gd`, `game/hud/away_story.gd`, `game/save/away_replay.gd`,
  `game/save/away_report.gd`, `game/dev/`
- `tests/acceptance/test_241_pets_at_camp.gd`, `tests/support/`, `tests/unit/test_away_replay.gd`,
  `tests/acceptance/test_198_*.gd` (`ORDER`), `test_076_one_pool_for_effects.gd`, and existing
  tests that count the Camp's tabs (`test_114`, `test_212`, `test_225` among them), changed only
  that far and named in the pull request
- `docs/architecture.md`, `docs/wiki/`

## Open questions

None.
