# 262 — The Beacon's light in the labyrinth

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 097, 099, 257
- **Pull request:** —

## Intent

Each stage of the Beacon is felt where the party is: the labyrinth gets lighter, a step at a time, until at
the last stage nothing in a stage is black. It is light and nothing else: the simulation does not know the
Beacon is there, and no fight, find or count changes.

## Requirements

- **R1. Footing: the party's torch burns wider.** At stage 1 and above, the party's own light (the
  `AmbienceLight` of kind `party`) reaches 1.25 times as far as it does at stage 0, core and rings alike.
- **R2. Tower: the black stands further back.** At stage 2 and above, the earth and the places counted as
  seen round a lit place reach 6 tiles (`AmbienceSeen.REACH` is 3 at stages 0 and 1), so the monsters and
  props of what is then seen show as any seen thing does.
- **R3. Lamp room: side paths glow from a distance.** At stage 3 and above, every side path's gate on the
  stage shown has a glint in the black from the moment the stage is shown, in the most saturated colour of the gate's baked sheet (read from what is baked, never from a `.px`
  source, which an exported game does not hold; a gate seen and gone black again glints again), as the
  hints in the black are drawn (at `AmbienceDarkness.HINTS_Z`), until its place is seen.
- **R4. The light: every stage is lit to its walls.** At stage 4 nothing of the stage shown is black: every
  room, tunnel and ladder counts as seen, and every room's torches are lit as the stage is shown.
- **R5. It follows the stage, without a jolt.** The view reads `Works.stage(&"beacon")`. A stage raised while
  the game is played takes effect within a second, the light widening and the black leaving over its usual
  fades; a save loaded at a stage shows that stage's light from the first frame.
- **R6. Nothing counted changes, and a still frame costs no more.** A seeded hour with the Beacon at stage 4
  ends with the gold, XP, kills and depth of the same hour at stage 0. With no stage raised the view does
  exactly what it does today (the recorded pictures and counts of the ambience tests stand unedited). The
  stage is read when it changes (the `GREAT_WORK_RAISED` event and at setup), not asked for every frame.

## Interfaces

```gdscript
# game/ambience/beacon_light.gd
class_name BeaconLight
extends RefCounted
const TORCH_REACH: float = 1.25
const SEEN_REACH: int = 6
## The Beacon's stage as the view last read it.
var stage: int
func setup(simulation: Simulation, listeners: WorldListeners) -> void
func torch_scale() -> float        # 1.0 below stage 1
func seen_reach() -> int           # AmbienceSeen.REACH below stage 2
func shows_side_paths() -> bool    # stage 3 and above
func lights_all() -> bool          # stage 4
```

A public `reads: int` counts the times the stage was read, for tests. A prop within the wider torch does not
glint (`PropGlints.in_the_dark` asks `torch_scale`). Where the ambience uses the party light's reach, the seen reach, the hints and the seen map, it asks this.

## Acceptance

`tests/acceptance/test_262_the_beacons_light.gd`, one test a requirement, each at the stage below (nothing)
and at its stage: R1 the party light's radius and core; R2 a tile 5 from a lit room black at stage 1 and
seen at stage 2, and a monster standing there hidden then shown; R3 a glint at each unseen gate at stage 3,
none at stage 2, gone once its place is seen; R4 no black tile on a winding stage at stage 4, and every
room's torches lit; R5 a raise mid-play changes the party light within a second of frames, and a loaded
stage 4 has no black on its first frame; R6 the two hours' counts, and the stage read no more than once in
60 still frames.

For Zak's playtest, with shots in the pull request of one stage of the labyrinth at each Beacon stage:
whether each step is felt, and whether a fully lit stage at the end is a reward or takes the mystery away.

## Out of scope

Anything at camp or in a window. A light that changes what the party can do (sight, speed, finds). New
torches or props. Changing the look of the black itself.

## Paths

- `game/ambience/` (`beacon_light.gd` new), `game/world/world.gd`, `game/world/world_cast.gd`,
  `game/world/prop_glints.gd`, `game/world/unseen_eyes.gd`, `game/world/side_props.gd`
- `tests/acceptance/test_262_the_beacons_light.gd`; `tests/acceptance/test_198_*.gd` (one line in `ORDER` for the new
  listener) and `tests/acceptance/test_076_*.gd` only if it names listeners
- `tools/godot/perf_steps.gd`, `docs/architecture.md`, `docs/guides/world.md`, `docs/wiki/`

## Open questions

None.
