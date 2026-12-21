# 272 — The apothecary and its herbalist in the camp

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 261, 265, 266
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

The apothecary is built and worked on the Works tab and stands nowhere. After this it stands in the
camp as the kiln does: four looks as its levels are bought, seen brewing, marked by long use, kept from
its third level by a herbalist. What draws the kiln becomes what draws any workshop, so the next one is
a sheet and a few lines. View only.

## Requirements

- **R1. One class for a workshop in the camp.** What `CampKiln` does for the kiln is done for a
  workshop by its id, from a small table a workshop: its sheet, its keeper's sheet and the level the
  keeper comes at, its spot, and the words of the keeper's tip. The kiln is the first row and shows,
  moves, tips and answers exactly as on `dev`: the tests of 261 pass with only the names they read
  following (`CampScene.kiln` stays, as the kiln's).
- **R2. The apothecary's four looks.** At the new spot `apothecary` (300 right of the fire; `CampSpots.REACH`
  becomes 350, or stays higher if it already is) nothing stands until it is built. Built, it shows its
  level's look, each plainly more than the last, on a new Deepglow sheet drawn by the lane, lit in Mossy
  Hollow's green with bone-pale detail: a cauldron on a tripod under a hide awning; then a drying rack of
  caps and bones beside it; then a timber hut with a shelf of jars and the cauldron at its door; then the
  hut with a cellar hatch, a second cauldron and a chimney. The cauldron's mouth is at the same place in
  all four. It keeps inside 56 sprite pixels and under the scene's least height.
- **R3. Brewing is seen.** While a batch brews the cauldron glows and bubbles rise from it (a loop of
  four frames, four a second, in the green); idle, it is dark and still. A batch done puffs a larger
  burst. At 25, 100 and 400 batches brewed it gains stains down the cauldron, a carved sign, then gold
  on the sign, each kept.
- **R4. The herbalist.** From level 3 a keeper stands at the cauldron facing it: a `CharacterSprite` on
  the heroes' rig from `assets/sprites/keepers/herbalist.px`, slim, in the heroes' style, its one colour
  grey as the potter's is, with a ladle as its weapon part and a wide hat or hood so it reads apart from
  the potter. Brewing, it works at the cauldron every 2.5 seconds; idle, it stands easy; at the camp's
  calm pace and only while the Camp is open.
- **R5. They answer the mouse.** Pointing at the apothecary tips its level's name and its state as the
  Works tab words it; at the herbalist, `The herbalist` and `Keeps the apothecary: a batch takes 1:30`.
  Clicking either shows the Works tab with the apothecary chosen. A level bought while the Camp is open
  swells it in its new look.
- **R6. Found.** The first time the Works tab's row chooses a work that stands in the camp and is not
  wholly in view, the scene pans to it (`CampScene.show_spot`): choosing `Apothecary` brings the
  apothecary into view, choosing `Kiln` goes back to the kiln.
- **R7. Cost.** Closed, nothing advances or draws. Open and still, an idle workshop draws nothing a
  frame. No file under `sim/` or `data/` changes.

## Interfaces

```gdscript
# game/ui/windows/camp/camp_workshop.gd
class_name CampWorkshop
extends Control
signal picked
func setup(simulation: Simulation, world: World, scene: CampScene, workshop_id: StringName) -> void
# and what CampKiln has today: body, door, smoke, finish, the keeper, add_tips, refresh, advance, place

# game/ui/windows/camp/camp_scene.gd
## Each workshop standing in the camp, by id.
var workshops: Dictionary[StringName, CampWorkshop]
var kiln: CampWorkshop      # workshops[&"kiln"]
```

Whether `CampKiln` is renamed or kept as a thin name is the lane's; no copy of it is made.

## Acceptance

`tests/acceptance/test_272_the_apothecary_in_the_camp.gd`, one test a requirement: R1 the kiln's parts,
tips and click through the new class (and 261's tests pass); R2 nothing unbuilt, the part at each level,
each look's opaque pixels more than the last, inside its room, `REACH` at least 350; R3 the glow and
bubbles brewing and idle, the three marks at 24, 25, 100 and 400; R4 no herbalist at level 2, one at
level 3 facing the cauldron, working within 2.5 s while brewing and not in 10 s idle; R5 both tips, the
click's tab and chosen work, the swell; R6 the pan after choosing each work; R7 60 closed frames advance
nothing and 60 still open frames draw nothing.

For Zak's playtest, with shots in the pull request (each level brewing and idle, the marks, the
herbalist at work, the pan from the fire): whether it belongs beside the kiln and the herbalist beside
the potter. Both are first passes for him to rework.

## Out of scope

Any number or word of the Works tab, draughts shown at the cauldron (a later touch), keepers walking or
talking, a third workshop, moving the kiln or any other spot.

## Paths

- `assets/sprites/props/camp_apothecary.px`, `assets/sprites/keepers/herbalist.px` and what is baked
  from them; `assets/style/deepglow.txt`, `tools/tests/test_121_deepglow_sheets.py`, `docs/wiki/sprites/`
- `game/ui/windows/camp/` (the class, the scene's members and calls, the spot and the reach),
  `game/ui/windows/works_tab.gd` and `game/ui/windows/shop_window.gd` (the pick and the pan),
  `game/dev/camp_preview.gd`
- `tests/acceptance/test_272_the_apothecary_in_the_camp.gd`; `test_261_the_kiln_and_its_potter.gd`,
  `test_265_a_camp_with_room.gd`, `test_266_the_apothecary.gd` and `test_269_the_camp_talks.gd` where
  they read a renamed member or pin `REACH`; tests that list every hero-rig sheet, only there
- `tests/support/` (a camp fixture for what this test and `test_261`, `test_252` share) and those tests
  only to call it; `tools/local_test_helpers.json` is not changed
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.
