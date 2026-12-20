# 252 — Upgrades as things in the camp

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 251
- **Pull request:** —

## Intent

Every upgrade the colony owns stands in the camp as a thing you can see, and grows as it is ranked up: a
weapon rack for Sharp Blades, a palisade for the Rampart, a stall for the Trade Post. Buying a rank is seen
in the camp the moment it happens. Nothing the game counts changes.

## Requirements

- **R1. A thing for each upgrade.** Each of the twelve upgrades has one thing in the camp scene, drawn in
  Deepglow (a black shape with one glowing colour) on a new sheet, at the scene's scale:

  | Upgrade | Thing | Where |
  |---|---|---|
  | `sharp_blades` | a weapon rack | on the ground |
  | `stout_armor` | an armour stand | on the ground |
  | `field_medicine` | a healer's chest with herbs drying over it | on the ground |
  | `quick_march` | a signpost | by the labyrinth's mouth |
  | `fat_purse` | a strongbox | by the left tent |
  | `colony_banner` | a banner on a tall pole | behind the left tent |
  | `colony_rampart` | a palisade | along the horizon, behind everything on the ground |
  | `deep_lore` | a standing stone carved with runes | on the ground |
  | `drill_yard` | a training dummy | on the ground |
  | `foragers` | baskets and a drying rack | by the right bedroll |
  | `provisions` | barrels and sacks | by the right tent |
  | `trade_post` | a market stall | at the scene's right end |

- **R2. Owned things show, and grow.** A thing shows while its upgrade's rank is 1 or more, and not at rank
  0. It has three looks, each plainly more than the one before (taller, more of it, more glow): the third at
  the top rank, the second from half the top rank up (`rank * 2 >= max_rank`), the first below that.
- **R3. Each has its own spot.** Every thing stands at a spot of its own in `CampSpots` (`thing_<upgrade id>`).
  No thing's rectangle, at its third look, meets a seat's footprint, the fire, either tent's door, or the
  room kept for the kiln (48 sprite pixels wide about `kiln`) and the Beacon (40 about `beacon`), and no two
  things on the ground meet each other. Things stand behind the figures.
- **R4. A rank bought is seen.** When `UPGRADE_BOUGHT` is heard fresh (as the row's glint is: recent, not
  while the world catches up) with the Camp open, the upgrade's thing swells for 0.3 s (to 1.2 times its
  size and back, about its foot) and shows its new look from the first frame. A stale purchase, or one with
  the Camp closed, moves nothing: the thing simply shows the truth when the Camp opens.
- **R5. A thing answers the mouse.** Pointing at a thing tips its upgrade's name and "Rank 12 of 30".
  Clicking it shows the upgrade's tab (Upgrades or Colony) with its row in view. A click on a thing never
  takes a click meant for a figure in front of it.
- **R6. A still camp still costs nothing.** With the Camp closed nothing of the things is advanced or drawn.
  Open and at rest, no thing is redrawn or re-textured; a thing changes only on the refresh after its rank
  changed.
- **R7. Nothing the game counts changes.** No file under `sim/` or `data/` changes.

## Interfaces

```gdscript
# game/ui/windows/camp/camp_things.gd
class_name CampThings
extends Control
const SHEET: StringName = &"res://assets/sprites/props/camp_things.png"
## A thing was clicked.
signal thing_picked(upgrade_id: StringName)
## Each upgrade's thing, by id; hidden at rank 0.
var things: Dictionary[StringName, Sprite2D]
func setup(simulation: Simulation, scene: CampScene) -> void
func refresh() -> void
func advance(delta: float) -> void
## 0 for rank 0, else 1 to 3.
static func look_of(rank: int, max_rank: int) -> int
## The swell a purchase starts.
func swell(upgrade_id: StringName) -> void
```

The sheet's parts are named `<upgrade id>_1` to `_3`. `CampScene` gets a `things: CampThings` member, a
child under its figures, and the scene's `refresh` and `advance` call the things'.

## Acceptance

`tests/acceptance/test_252_upgrades_as_things.gd`, extending `MainFixture`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_thing_for_each` | The sheet has all 36 parts; every upgrade in `Content.upgrade_ids()` has a thing, so a thirteenth upgrade with none fails here |
| R2 | `test_r2_owned_things_grow` | Hidden at rank 0; the part shown at rank 1, at half and at the top for an upgrade of 30 ranks and for the Trade Post's 2; each look's opaque pixels outnumber the one before |
| R3 | `test_r3_its_own_spot` | Every thing at its `CampSpots` spot; the rectangles the requirement names do not meet, in both rooms; things are under the figures in draw order |
| R4 | `test_r4_a_rank_bought_is_seen` | A purchase with the Camp open: the new look at once, larger than 1 within the 0.3 s and 1 after it; a purchase replayed as stale, and one with the Camp closed, swell nothing |
| R5 | `test_r5_a_thing_answers` | The tip's words; a click on a Colony thing shows the Colony tab with its row inside the scroll's view; a click where a figure covers a thing picks the figure |
| R6 | `test_r6_a_still_camp` | Closed: 60 frames advance and draw nothing. Open: 60 quiet frames set no texture |
| R7 | `test_r7_nothing_counted_changes` | An hour with the Camp open and every upgrade owned hashes as one with it closed |

For Zak's playtest, with shots in the pull request (both rooms; nothing owned, everything at rank 1,
everything at the top): whether each thing reads as what it is, whether the top looks feel earned, and
whether the camp is too crowded with all twelve. The art is a first pass for him to rework.

## Out of scope

The kiln, the potter, the Beacon, pennants and sacks (their own specs). Any change to an upgrade's rows,
words, prices or effect. A thing for a rank's number beyond the three looks. Sound. Animation of a thing at
rest (smoke, a banner waving): the swell is the only motion.

## Paths

- `assets/sprites/props/camp_things.px` and the `.png` and `.json` baked from it, `assets/style/deepglow.txt`,
  `tools/tests/test_121_deepglow_sheets.py` (its list of the list's lines)
- `game/ui/windows/camp/camp_things.gd` (new), `game/ui/windows/camp/camp_spots.gd`,
  `game/ui/windows/camp/camp_scene.gd` (the member and its three calls), `game/ui/windows/shop_window.gd`
  (showing a row for a thing picked)
- `game/dev/camp_preview.gd`
- `tests/acceptance/test_252_upgrades_as_things.gd`; `tests/acceptance/test_251_the_living_camp.gd` and
  `test_212_the_camp.gd` only where they count the scene's children or draws
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/` (the sheet copied to `docs/wiki/sprites/`)

## Open questions

None.
