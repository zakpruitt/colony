# 258 — The Beacon at camp

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 256, 257, 261
- **Pull request:** —

## Intent

The Beacon rises in the camp as its stages are paid for, and the Works tab is where they are paid: a plot
marked out, then a footing, a tower, a lamp room and at last a light sweeping over the camp. It is the big
thing the kiln's firebrick is for, and each stage is seen the moment it is built.

## Requirements

- **R1. Its rows on the Works tab.** Under the kiln's two columns and as wide as both, once the kiln is
  built (in the small room the tab may scroll to them; in the large room all of it shows): a heading "The Beacon"
  with "stage 2 of 4" at its right, then a row for each stage: its name, its line from the def in `soft`,
  and at the right a tick for a stage built, a button for the next one worded with its price ("60 firebrick", a plain
  `UiButton` with no coin, offering while `Works.can_raise`), and the price in `faint` for those after it. Under the rows,
  while a stage is left: "Have 30 of 60 firebrick. 3 more batches." (the batches the kiln must still fire
  for the next stage, rounded up; "Ready to build." when it can be paid). Before the kiln is built none of
  this shows.
- **R2. Asking.** The next stage's button asks `Works.raise`. Off, or pressed twice in a tick, it asks
  nothing.
- **R3. It stands in the camp.** At `CampSpots`' `beacon`, on a new Deepglow sheet, inside the 40 sprite
  pixels kept for it: nothing while the kiln is not built; once it is, a plot marked with stakes and rope;
  then by stage a stone footing; the tower on it; the tower with a lamp room whose window is lit; and the
  finished Beacon with its lamp burning. Each is plainly more than the last and the last is the tallest
  thing in the camp but the War Banner's top look, which already stands a pixel over the scene's least height, no taller than the scene's least height leaves above the ground.
- **R4. The light.** At stage 4 a beam turns over the camp: a loop of four frames, two a second, drawn over
  the sky and under the figures, and the lamp's glow pulses with it. It moves only while the Camp is open.
- **R5. A stage built is seen.** `GREAT_WORK_RAISED` heard fresh with the Camp open swells the Beacon for
  0.3 s in its new look and a banner announces it through the window's moment, with the stage's name as the
  headline and its line under it. A stale event moves nothing.
- **R6. It answers the mouse.** Pointing at the Beacon (or its plot) tips "The Beacon", "Stage 2 of 4:
  Tower" and what the next stage costs; clicking it shows the Works tab.
- **R7. Cheap, and nothing counted changes.** Closed, nothing here advances or draws; open and at rest below
  stage 4 nothing is redrawn. No file under `sim/` or `data/` changes.

## Interfaces

```gdscript
# game/ui/windows/camp/camp_beacon.gd
class_name CampBeacon
extends Control
const SHEET: StringName = &"res://assets/sprites/props/camp_beacon.png"
signal picked
var body: Sprite2D
var beam: Sprite2D
func setup(simulation: Simulation, world: World, scene: CampScene) -> void
func add_tips(tips: UiTip) -> void
func refresh() -> void
func advance(delta: float) -> void
func swell() -> void

# game/ui/windows/works_tab.gd
var beacon_heading: Label
var beacon_stage_label: Label
var stage_rows: Array[Control]
var stage_buttons: Array[UiButton]      # null where a stage has none
var beacon_line: Label
```

`GREAT_WORK_RAISED` is heard through the listener `ShopWindow` already has, which hands it to the tab and
the Beacon; no new listener of the world's is added.

The sheet's parts: `plot`, `stage_1` to `stage_4`, `beam_0` to `beam_3`. `CampScene` gets a
`beacon: CampBeacon` member, called from its `refresh` and `advance`.

## Acceptance

`tests/acceptance/test_258_the_beacon_at_camp.gd`, extending `MainFixture`, one test a requirement: R1 the
rows' words, ticks, buttons and the line at 0, 30 and 60 firebrick with two stages built and the Lamp room
next ("Have 0 of 60 firebrick. 6 more batches.", "... 3 more batches.", "Ready to build."; one left reads
"1 more batch."; with none built the heading reads "stage 0 of 4"), and nothing before the
kiln; R2 a raise reaches the simulation, an off button and a double press do not; R3 the part at each of the
six states, each stage's opaque pixels more than the last, inside its room in both rooms; R4 no beam below
stage 4, its frame changing within a second at stage 4, standing while closed; R5 the swell, the banner's
words, and neither when stale; R6 the tip and the click; R7 closed and at-rest frames, and the hour's hash.

For Zak's playtest, with shots in the pull request (each state, both rooms): whether the Beacon feels like
the big thing in the camp and worth 250 firebrick. The art is a first pass for him to rework.

## Out of scope

The light in the labyrinth (262). A second great work. Sound. The Camp button's count (259).

## Paths

- `assets/sprites/props/camp_beacon.px` and what is baked from it; `assets/style/deepglow.txt`,
  `tools/tests/test_121_deepglow_sheets.py`
- `game/ui/windows/camp/camp_beacon.gd` (new), `game/ui/windows/camp/camp_scene.gd` (the member and its
  calls), `game/ui/windows/works_tab.gd`, `game/ui/windows/shop_window.gd`, `game/dev/camp_preview.gd`
- `tests/acceptance/test_258_the_beacon_at_camp.gd`; `tests/acceptance/test_251_the_living_camp.gd` only
  where it holds the `beacon` spot empty; `tests/acceptance/test_256_the_works_tab.gd` only where it holds
  the small room to no scroll bar (the kiln's columns must still show whole there)
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.
