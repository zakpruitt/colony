# 133 — The moving materials of the eight classes

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 132
- **Pull request:** [#132](https://github.com/zakpruitt/colony/pull/132)

## Intent

On the approved class sheet a hero's colour is not flat: the Knight's orange is molten metal with
tongues of heat rising through it, the Mage's blue is starlight that twinkles, the Rogue's red runs
down like blood to a heartbeat. Each class has one such material, and it is what makes eight
silhouettes with one colour each feel like eight different things. This spec brings the eight
materials into the game, on the heroes' lit pixels and on their ribbons.

## Requirements

- **R1.** Each of the eight classes has its material, computed as
  `specs/133-moving-materials/materials.md` gives it (molten, starlight, blood, gilt, leaf, sound, data,
  spirit smoke): the same patterns, speeds and tones. The numbers are tunable; they live in one place.
- **R2.** A material changes only a hero's lit pixels: those whose brightest channel is above 0.5 and
  that are not near white (darkest channel above 0.86 of the brightest). The black fill, the mid, the
  rim of spec 131 and a `_hot` highlight that is near white are as they were. A changed pixel is toned as
  `materials.md` tones it and no more: a tone toward a full colour keeps the pixel's brightness, and a
  tone toward a darker one (the Rogue's dark drops, the Ranger's green, the Witch Doctor's deep violet)
  darkens it as the sheet does.
- **R3.** The pattern stays put in the world while the hero moves through it, as on the sheet: it is
  worked out from where a pixel is in the world, in whole world pixels, not from where it is on the
  sprite. A mirrored hero's material is not mirrored.
- **R4.** The ribbon of spec 132 takes its class's material too, by the same rule with the lower
  threshold the sheet uses for it (brightest channel above 0.2), so the cloth and the figure read as
  one substance.
- **R5.** It sits under what already changes a hero's colour: a hit still turns the whole figure white,
  a status's tint and a wind-up's glow still wash over it, and the glow of spec 123 is of the material's
  colours.
- **R6.** Only a hero on a Deepglow sheet has a material. A monster, a summon, the `glow` moment's
  figure, a master-palette sheet and every class picture in a window (`HeroPortrait`) have none.
- **R7.** It costs no script time while the game runs: the material is chosen when the sprite is made,
  and nothing is set per frame or per event for it. Its time is the engine's, so it does not speed up
  with the game's speed and does not stop in a stall.
- **R8.** The wiki's heroes page names each class's material in its row or a short table.

## Interfaces

```gdscript
# game/entities/hero_material.gd
class_name HeroMaterial
extends RefCounted
enum Kind { NONE, MOLTEN, STARLIGHT, BLOOD, GILT, LEAF, SOUND, DATA, SPIRIT }
## The material of a class; NONE for one that has none.
static func of(class_id: StringName) -> Kind
```

The eyes are not spared (the sheet spares them; a baked sprite cannot tell an eye from another lit
pixel). If that reads wrong in the shots, the lane says so; it is not solved here.

## Acceptance

In `tests/acceptance/test_133_moving_materials.gd`. A headless test cannot read a drawn pixel, so the
tests prove the wiring and the lane's shots prove the look.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_each_class_has_its_material` | `HeroMaterial.of` for the eight ids gives eight different kinds; an unknown id gives `NONE`; each hero sprite's shader holds its kind |
| R2, R3 | `test_r2_r3_the_shader_says_so` | Read from the shader's source: the two thresholds as named constants, and a world position passed from the vertex step; the lane's shots show the rest |
| R4 | `test_r4_the_ribbon_wears_it` | A knight's cloth draws with the same kind, and the lower threshold is set for it alone |
| R5 | `test_r5_flash_tint_and_glow_still_work` | A hit sets the flash, burning the tint, a wind-up the glow, on a hero with a material; a real knight is still on the glow layer |
| R6 | `test_r6_others_have_none` | A slime, a summon and the `glow` figure hold `NONE`; `HeroPortrait.of(&"knight")` is as on `dev` |
| R7 | `test_r7_nothing_is_set_while_it_runs` | Over ten seconds with a fight, the count of material parameters set does not rise after the sprites are made |
| R8 | none | Zak reads the page |

For Zak's playtest: the lane shoots all eight side by side as a sequence (`--count`, half a second
apart, so motion shows), the four starting heroes walking and fighting, at both rooms; crops each class
6x; compares each with the approved sheet (`.shots/art_poc` in the main checkout, if present); and says
for each class what it saw: is the pattern there, does it move as described, does it stay put as the
hero walks, do the eyes look wrong.

## Out of scope

- Idle extras (glints, sparks, stars, notes, spirits, the drone's bob), eye blinks: the next lane.
- Materials on a class's spell effects and particles, or on monsters.
- Changing a sheet, the rim, the cloth's motion or the glow's strengths.
- A way for the player to turn materials off.

## Paths

- `game/entities/hero_material.gd`, and its `.uid`
- `game/entities/flash.gdshader` (or a shader beside it that takes its place for heroes),
  `game/entities/character_sprite.gd`, `game/entities/hero_cloth.gd`
- `game/entities/character_demo.gd`
- `tests/acceptance/test_133_moving_materials.gd`, and its `.uid`
- A test that reads the flash shader's source or a hero's material may follow (the lane lists each
  assert it changed and why)
- `docs/wiki/heroes.html`, `docs/architecture.md`, `docs/style-bible.md`

## Open questions

None.
