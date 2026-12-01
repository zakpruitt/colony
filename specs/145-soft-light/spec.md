# 145 — Soft light

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 142
- **Pull request:** [#146](https://github.com/zakpruitt/colony/pull/146)

## Intent

With the caves in their area's colours (spec 142), a torch's pool shows as three flat discs with hard
rims laid on the back wall, and the party walks in a hard-edged disc of its own. On the world sheet
light has no rim: it thins out into the dark, in fine dither. This spec makes every pool fall off that
way and lets a little more light reach the floor's crust and the walls' faces, so a room's floor line
reads. Where the light is, how far it reaches and what colour it is do not change.

## Requirements

- **R1.** A light's strength falls from full at its centre (or at the edge of its core) to nothing at
  its reach along a smooth curve, `a * a * (3 - 2a)` with `a` the share of the way in from the reach,
  with no ring and no rim.
- **R2.** It is still made of pixels: the strength at a world pixel is one of 16 even levels, chosen
  between the two nearest by a 4x4 ordered dither laid on the world's pixel grid (so the pattern stays
  on the wall as the camera moves, and a flicker moves it by whole pixels).
- **R3.** The game's own reading of the light (`AmbienceMood.falloff`, `light_at`) gives the smooth
  curve of R1, undithered, and the picture at any pixel is within one level (1/16) of it. The two
  shaders that draw light (the darkness and the glow) share the one formula, as today.
- **R4.** Where pools overlap the stronger still wins, channel by channel; a light with a core (the
  party's) is still full across its core and lights open space only; a torch's flare, the camp fire
  and a room prop's light move as today.
- **R5.** A tile of earth touching open space takes half of a lamp's light (`EDGE_EXPOSURE` 0.5, from
  0.35), so the floor's top row and the walls' faces show in a lit room; earth further in still takes
  none.
- **R6.** The black over the unseen stage is not changed: its edge keeps its three steps.
- **R7.** `docs/style-bible.md` (Light and decoration: "Light comes in rings, not gradients") says what
  is now true.

The 16 levels, the curve and the exposure are data (`AmbienceMood`'s constants, mirrored in the
shader's uniforms).

## Interfaces

```gdscript
# game/ambience/ambience_mood.gd
const LEVELS: int = 16                 # replaces the rings' RING_POWER; STEPS stays, for the veil alone
static func falloff(distance: float, radius: float, core: float = 0.0) -> float   # the smooth curve
## The level the picture shows at a world pixel for a strength: falloff, dithered.
static func dithered(strength: float, world_pixel: Vector2i) -> float
```

## Acceptance

In `tests/acceptance/test_145_soft_light.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_no_ring_and_no_rim` | Along a line out from a torch, `falloff` never rises, no two neighbouring pixels differ by more than 0.05 for a radius of 60, it is 1 at the centre, 0.5 half way and 0 at the reach |
| R2 | `test_r2_sixteen_levels_dithered_on_the_world` | `dithered` gives only multiples of 1/16; over any 4x4 block of pixels its mean is within 1/32 of the strength; the same pixel gives the same level whatever the camera |
| R3 | `test_r3_the_shader_says_the_same` | The shader's source computes the curve and the dither with the constants `AmbienceMood` gives it (its uniforms are set from `LEVELS`); `light_at` at a torch's centre, half way and edge is the curve times the torch's colour over the ambient |
| R4 | `test_r4_the_strongest_wins_and_the_core_is_full` | Two overlapping torches: each channel is the larger of the two; the party's light is full to its core's edge and none in earth |
| R5 | `test_r5_the_floor_takes_half` | `light_at` on a floor tile under a torch is the ambient plus half the torch's light there; two tiles into the earth it is the ambient |
| R6 | `test_r6_the_veil_is_as_it_was` | `unveiled` still gives its three steps |
| R7 | none | Zak reads the page |

For Zak's playtest: the lane shoots a lit room, a torch catching, and the party walking a tunnel, in
Mossy Hollow and the Claypits at both rooms, crops a pool 3x beside the same crop from `dev`, and says
what it saw: is any rim left, does the dither read as texture or as noise, does the floor line show.

## Out of scope

- Where lights are, their reach, colour, strength, flicker or number; the ambient dark; the veil.
- Summing overlapping lights, bloom, the far ridges of the world sheet's back wall.
- Any sprite: torches, flames, motes and decoration keep their old colours until their own lane.
- Monsters' and props' own lights.

## Paths

- `game/ambience/ambience_mood.gd`, `game/ambience/ambience_darkness.gd`,
  `game/ambience/light.gdshaderinc`, `game/ambience/darkness.gdshader`, `game/ambience/glow.gdshader`
- `game/ambience/veil.gdshader`, `game/ambience/ambience.gd` (only if a shared uniform's name changes)
- `tests/acceptance/test_145_soft_light.gd`, and its `.uid`
- Tests that pin the rings may follow: `tests/unit/test_ambience_mood.gd`,
  `tests/acceptance/test_012_ambient_life.gd`, `test_054_zones_on_screen.gd`, `test_097`, `test_099`,
  `test_142_caves_in_their_areas_colours.gd` (the lane lists each assert it changed and why; an assert
  about what is lit and what is not is kept and re-pinned, not dropped)
- `docs/style-bible.md` (Light and decoration only)

## Open questions

None.
