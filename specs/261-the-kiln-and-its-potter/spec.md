# 261 — The kiln and its potter in the camp

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 251, 252, 254, 255
- **Pull request:** —

## Intent

The kiln stands in the camp and looks like what it is: it grows through four looks as its levels are bought,
glows and smokes while a batch fires, picks up marks of long use, and from its third level has a keeper, the
potter, a grey figure in the heroes' style who works at it. Every level bought is something seen.

## Requirements

- **R1. Four looks.** At `CampSpots`' `kiln`, nothing stands while the kiln is not built. Built, it shows the
  look of its level, each on a new Deepglow sheet and plainly more than the last: a clay oven; a brick kiln
  with a woodpile beside it; the potter's works with a roof and a shelf of pots; the great kiln with two
  chimneys and a lean-to full of pots. Its fire door is at the same place in all four. It keeps inside the
  48 sprite pixels kept for it and under the scene's least height.
- **R2. Firing is seen.** While a batch fires the door glows (a lit door part over the dark one) and smoke
  rises from the chimney in a loop of four frames, four a second; while it is idle the door is dark and
  there is no smoke. The change shows on the refresh after the simulation's.
- **R3. Use adds finish.** At `Works.finish` 1, 2 and 3 the kiln also shows soot above the door, then a
  carved lintel, then gold trim on it: three small parts that fit every look, each kept once earned.
- **R4. The potter.** From level 3 the potter stands by the door, facing it: a `CharacterSprite` on the
  heroes' rig from a new sheet `assets/sprites/keepers/potter.px`, a slim figure in the heroes' style whose
  one colour is grey, with a rake or paddle as its weapon part. While a batch fires it works: every 2.5 s it
  plays its attack move at the door. While the kiln is idle it stands easy. It moves at the scene's `CALM`
  and only while the Camp is open, as the bench's figures do. Below level 3 there is no potter.
- **R5. They answer the mouse.** Pointing at the kiln tips "Kiln, Woodpile" and its state as the Works tab
  words it ("Firing a batch, done in 0:48", "Idle"); at the potter, "The potter" and "Keeps the kiln: a
  batch takes 1:30". Clicking either shows the Works tab.
- **R6. A level bought is seen.** `WORKSHOP_BUILT` heard fresh with the Camp open swells the kiln for 0.3 s
  (as 252's things do) in its new look; `BATCH_FIRED` heard fresh puffs one larger burst of smoke. Stale
  events move nothing.
- **R7. Cheap, and nothing counted changes.** Closed, nothing here advances or draws. No file under `sim/`
  or `data/` changes.

## Interfaces

```gdscript
# game/ui/windows/camp/camp_kiln.gd
class_name CampKiln
extends Control
const SHEET: StringName = &"res://assets/sprites/props/camp_kiln.png"
const POTTER_SHEET: StringName = &"res://assets/sprites/keepers/potter.png"
const WORK_EVERY: float = 2.5
signal picked
var body: Sprite2D
var door: Sprite2D
var smoke: Sprite2D
var finish: Array[Sprite2D]
var potter: CharacterSprite        # null below level 3
func setup(simulation: Simulation, world: World, scene: CampScene) -> void
func add_tips(tips: UiTip) -> void
func refresh() -> void
func advance(delta: float) -> void
```

The sheet's parts: `kiln_1` to `kiln_4`, `door_lit`, `smoke_0` to `smoke_3`, `soot`, `lintel`, `trim`.
`CampScene` gets a `kiln: CampKiln` member, a child under its figures, called from its `refresh` and
`advance`.

## Acceptance

`tests/acceptance/test_261_the_kiln_and_its_potter.gd`, extending `MainFixture`, one test a requirement: R1
nothing unbuilt, the part at each level, each look's opaque pixels more than the last, inside its room in
both rooms; R2 the door and smoke firing and idle, the smoke's frame changing within a quarter second; R3
the finish parts at 24, 25, 100 and 400 batches fired; R4 no potter at level 2, one at level 3 facing the
door, an attack begun within 2.5 s while firing and none in 10 s idle, its clock standing while the Camp is
closed; R5 both tips and a click showing the Works tab (the page number 4 if the Works tab has not landed);
R6 the swell and the puff, and neither when stale; R7 60 closed frames advance nothing, and an hour's hash
with the Camp open is the hash with it closed.

For Zak's playtest, with shots in the pull request (each level firing and idle, the finish, the potter at
work, both rooms): whether each level feels like more, and whether the potter belongs beside the heroes.
The kiln and the potter are first passes for him to rework.

## Out of scope

The Works tab (256). The potter's clothes changing with the finish, a name, a wage or a window for him. A
second keeper. The Beacon. Sound.

## Paths

- `assets/sprites/props/camp_kiln.px`, `assets/sprites/keepers/potter.px`, and what is baked from them;
  `assets/style/deepglow.txt`, `tools/tests/test_121_deepglow_sheets.py`
- `game/ui/windows/camp/camp_kiln.gd` (new), `game/ui/windows/camp/camp_scene.gd` (the member and its
  calls), `game/ui/windows/shop_window.gd` (showing the Works tab for a pick), `game/dev/camp_preview.gd`
- `tests/acceptance/test_261_the_kiln_and_its_potter.gd`; `tests/acceptance/test_251_the_living_camp.gd`
  only where it holds the `kiln` spot empty; tests that list every hero-rig sheet, only there, each named in
  the pull request
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/` (the sheets copied to `docs/wiki/sprites/`)

## Open questions

None.
