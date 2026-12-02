# 155 — A figure stays dark

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 152
- **Pull request:** [#154](https://github.com/zakpruitt/colony/pull/154)

## Intent

A status no longer washes a Deepglow figure a solid colour (spec 152). Two things still do: a hero
or monster winding up an action turns solid yellow from head to foot, and one that is hit turns
solid white for a moment. In a fight of eight that is most of what the eye sees, and it hides the
abilities drawn on top. This spec makes both keep the figure dark, as the status tint now does: the
light goes to its lit pixels and its rim.

## Requirements

- **R1. A wind-up glows in the figure's own colour.** The glow of a hero winding up is its class's hot
  colour (`Deepglow.of_class`), and of a monster with a Deepglow sheet its area's hot
  (`Deepglow.of_area` for the area the fight is in), in place of yellow. Its strength and its pulse
  are as today.
- **R2. The glow keeps a figure dark.** On a Deepglow figure the glow moves lit pixels toward its
  colour by its amount, as today; its dark pixels (`fill`, `mid`, the rim) take the glow's hue at
  their own brightness, as a status's tint does, so `fill` moves by no more than 0.08. A figure on an
  old sheet glows as today, in yellow.
- **R3. A hit's flash keeps a figure dark.** On a Deepglow figure the flash turns lit pixels white, as
  today, and moves dark pixels (the rim too) toward white by 0.08 of the flash. The game's glow pass
  brightens a figure about threefold on screen, so that is the share at which a solid black figure
  shows as dark grey, its lights white. Its length is as today. A figure on an old sheet
  flashes solid white as today.
- **R4.** A figure's ribbon and its extras (the pieces `HeroSparks` draws with a material of their
  own) follow the figure in R2 and R3 and in spec 152's status tint: none of them is washed while
  the figure is kept dark.
- **R5.** The lit test is the one the material already has (`is_lit`, taken on the sheet's pixel
  before a material changes it), not a second one. No colour is looked up by name each frame: a
  figure's glow colour is fetched when it is built or its area changes, and the shaders are written
  only when a value changes, as today (`looks_set` in a quiet fight is no higher than on `dev`).
- **R6.** `docs/style-bible.md` says in its effects part how a wind-up and a hit show on a dark
  figure.

## Interfaces

None that other work depends on. `character_sprite.gd` is at 965 of 1000 lines: what this needs
there is a line or two, and anything more goes in the shader or in the caller.

## Acceptance

In `tests/acceptance/test_155_a_figure_stays_dark.gd`. Headless Godot draws nothing, so each test
applies the shader's step to the sheet's pixels in the test's own code, against numbers written in
the test, and asserts the shader's source has those lines in that order (as spec 152's R1 test does).

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_wind_up_glows_in_its_own_colour` | A Knight winding up has its class's hot as its glow colour, a Mage the Mage's; a slime in Mossy Hollow that area's hot; a skeleton yellow; the amount is within today's low and high |
| R2 | `test_r2_the_glow_keeps_a_figure_dark` | At the highest glow every `fill` pixel of the Knight and of the Slime King is within 0.08 of `fill`, and a lit pixel has moved toward the glow colour by that amount; a skeleton's every pixel has |
| R3 | `test_r3_a_flash_keeps_a_figure_dark` | At a full flash a lit pixel of the Knight is white and a `fill` pixel has moved 0.08 of the way; a skeleton's every pixel is white; the flash ends when it does on `dev` |
| R4 | `test_r4_ribbon_and_extras_follow` | The Knight's ribbon material and each extra's have the keep-dark flag; with a burn, a glow and a flash on, their dark pixels pass the same checks |
| R5 | `test_r5_nothing_set_while_quiet` | Over the same seeded fight `looks_set` is no higher than a count captured on `dev`; no `Palette.color` or `Deepglow.of_` call is in the per-frame glow path (the harness's way: the source is read) |
| R6 | none | Zak reads the page |

For Zak's playtest: the lane shoots a fight in Mossy Hollow with the starting four and the Slime
King's fight (wind-ups of heroes and monsters, hits on both), at both rooms, crops each moment 3x
beside the same moment on `dev`, keeps the pairs under `.shots/155/` and says what it saw: can a
wind-up still be noticed, can a hit still be felt, and is an ability drawn over a struck monster
clear now.

## Out of scope

- Damage and heal numbers; names over heads; status marks; shields' boxes.
- The shake of the screen and the hit-stop; a figure's hurt move.
- The strength, pulse or timing of the glow and the flash.
- Monsters and heroes on old sheets.
- Anything in `sim/` or `data/`.

## Paths

- `game/entities/flash.gdshader`, `game/entities/character_sprite.gd` (a line or two),
  `game/entities/hero_sparks.gd` (only the extras' material for R4),
  `game/effects/ability_effects.gd` (the glow's colour)
- `tests/acceptance/test_155_a_figure_stays_dark.gd`, and its `.uid`
- Tests that pin the glow's colour or the flash's white may follow, for those alone:
  `tests/acceptance/test_010_combat_effects.gd`, `test_056_abilities_on_screen.gd`,
  `tests/unit/abilities_on_screen_test_base.gd`, `test_122_deepglow_colours.gd`,
  `test_123_deepglow_glow.gd`, `test_133_moving_materials.gd`, `test_135_idle_sparks.gd`,
  `test_136_the_tinker_moves_over.gd`, `test_142_caves_in_their_areas_colours.gd`,
  `test_152_hits_in_deepglow.gd` (only its shader-source asserts, when a line they name moves) (the
  lane lists each assert it changed and why in the pull request body; an assert that a glow or a
  flash happens, when and for how long is kept; a failing test not on this list is a stop and a
  question)
- `docs/style-bible.md` (the effects part only)

## Open questions

None.
