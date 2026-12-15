# 234 — Prism and Neon: effects any hero can wear

- **Status:** landed
- **Milestone:** Economy pass (cosmetics)
- **Depends on:** 230, 231, 232, 233
- **Pull request:** [#230](https://github.com/zakpruitt/colony/pull/230)

## Intent

Zak asked for overhauls like rainbow and neon. A colourway picks one new colour; an effect changes
how the colour behaves. This spec makes the `EFFECT` kind real with the two loudest: Prism, the
hero's colour turning slowly through the whole wheel, and Neon, a harder, brighter line with a
flicker like a sign's. They are the top of the wardrobe: any class wears them, over any colourway
and under any hat. It also makes two things count a hat that 233 left: effects placed over a head
and marks kept through a fight.

## Requirements

- **R1. Two effects.** `data/cosmetics/prism.tres` (Prism) and `neon.tres` (Neon), kind `EFFECT`,
  no `hero_class`, 1,500,000 gold each, ordered after the hats. `CosmeticDef` gains nothing: which
  look an effect's id has is the view's table (`HeroEffects.KINDS`), and a test fails an `EFFECT`
  in `data/` the table lacks.
- **R2. Prism.** A hero wearing Prism has every lit pixel of its figure, hat, ribbon, moving
  material and idle extras turned through the hue wheel together, one turn in 8 seconds, from the
  colours it would wear (its colourway's or its class's), black staying black and each line
  keeping its lightness. Two heroes wearing it are out of step by their place in the party. It is
  done in the shaders the figure already has, by a turn that is a function of `TIME` there: no
  script sets a parameter by the frame.
- **R3. Neon.** A hero wearing Neon has its lit lines pushed toward full saturation and
  brightened, a wider rim glow, and a sign's flicker: steady for most of each few seconds, then
  two or three quick dips, never fully dark, each hero on its own beat. Also in the shader.
- **R4. What follows and what stays.** Portraits (frame, window, tally, Camp card), the Looks
  figure and the hat follow the effect, as they follow a colourway. The colours of a hero's
  abilities, bolts, hits and numbers keep the worn colourway's or the class's steady colours (an
  ability turning rainbow is 235's question), and so do the UI's class-tinted words.
- **R5. Calm for those who want it.** The effect's motion obeys the game's existing setting for
  less motion if there is one (the lane looks; if there is none, none is added and the report says
  so). Neither effect flashes the whole figure faster than three times a second.
- **R6. The Looks page lists them.** An `Effects` heading and rows after `Hats`; an effect's
  swatch is three small squares showing it at work (moving for Prism, flickering for Neon, only
  while the page is seen). Trying on, buying, wearing and taking off are 232's.
- **R7. A hat counts over a head.** `DrawerFighters.head_of` and whatever else places an effect
  just over a hero's head take the top of the hero's body with its hat
  (`SpriteBounds.body_rect`), and a status mark's kept body box is dropped when that hero's hat
  changes (`HeroLooks.changed`), so a hat put on in a fight is cleared at once.
- **R8. Still costs nothing more.** Putting an effect on sets its parameters once. With four
  heroes in Prism and Neon, `perf --save=.shots/zak13.save` shows the sprites step, the cloth and
  the sparks within noise of a run without (the lane gives both runs' parts and says if the
  machine was loud); a still frame sets no shader parameter (counted over 60 frames).
- **R9. Old saves load.** Nothing in the save changes.
- **R10. Seen and written down.** The showcase gains a moment, `effects`, with a hero in each in a
  fight. The lane records a clip of each (`dev.py clip`, a few seconds, the figure enlarged) and
  shoots six frames of each across its cycle on at least three classes, one with a colourway and
  a hat; looks at them for banding, a colour that leaves the Deepglow look (a lit pixel gone grey,
  white or black), and a flicker that reads as a fault; and says what it saw. The gallery and the
  wiki's heroes page show both (a clip each on the wiki); the style bible says what an effect may
  and may not change.

## Interfaces

```gdscript
# game/entities/hero_effects.gd
class_name HeroEffects
enum Kind { NONE, PRISM, NEON }
const KINDS: Dictionary[StringName, Kind]
static func wear(look: ShaderMaterial, kind: Kind, beat: float) -> void   # once, as HeroMaterial.wear
# game/art/hero_looks.gd
func effect_of(class_id: StringName) -> StringName
# CharacterSprite.look.effect: StringName, beside colourway and hat
```

The shader's new uniforms are set only by `HeroEffects.wear`, which counts its sets where
`HeroMaterial.parameters_set` does.

## Acceptance

`tests/acceptance/test_234_prism_and_neon.gd`, a test a requirement (`test_r1_…` to `test_r8_…`),
each written first and seen to fail: R2 and R3 by the uniforms on the figure's, hat's, ribbon's
and sparks' materials as an effect goes on, changes and comes off, the beats of two heroes
differing, and no node rebuilt (headless runs no shader: the look itself is R10's); R4 by a hit
kit's, a bolt's and a drawer's tone staying the steady colours and a portrait's material wearing
the effect; R6 by the rows and the swatches' processing on and off with the page; R7 by a
head-placed effect's height on a hero with and without the tallest hat and a mark's box after a
hat goes on mid-fight; R8 by the count.

## Out of scope

- Prices (237), more effects, effects on abilities (235) or monsters, an effect per area.

## Paths

- `data/cosmetics/`, `game/entities/hero_effects.gd`, `game/entities/flash.gdshader` and the other
  shaders a hero's parts use, `game/entities/sprite_look.gd`, `hero_hat.gd`, `hero_material.gd`,
  `hero_cloth.gd`, `hero_sparks.gd`, `hero_life.gd`, `character_sprite.gd` (no new public method)
- `game/art/hero_looks.gd`, `game/ui/hero_portrait.gd` and the pieces that show one,
  `game/world/world_cast.gd`, `game/art/gallery.gd`
- `game/ui/windows/hero_looks_page.gd`, `hero_looks_words.gd`
- `game/effects/classes/drawer_fighters.gd`, `game/effects/status_marks.gd`, `game/world/sprite_bounds.gd`
  and the looks under `game/effects/classes/` that place something over a hero's head from
  `height_of` (`ranger_pounce.gd`, `ranger_snare.gd`, `mage_rift.gd`, `tinker_scan.gd`) (R7)
- `game/dev/showcase.gd` and a class of its own for the moment (`showcase_moments.gd` is at 987
  lines of 1000), `tools/godot/wiki_scene.gd`, `tools/wiki_media.py`
- `tests/acceptance/test_234_prism_and_neon.gd`, `tests/support/`, and existing tests that count
  the cosmetics, the Looks page's rows or headings or the showcase's moments, changed only that
  far and named in the pull request
- `docs/style-bible.md`, `docs/architecture.md`, `docs/wiki/`

## Open questions

None.
