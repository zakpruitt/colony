# 231 — Colourways: a hero in a colour you chose

- **Status:** landed
- **Milestone:** Economy pass (cosmetics)
- **Depends on:** 230, 131, 132, 133, 135, 188
- **Pull request:** [#225](https://github.com/zakpruitt/colony/pull/225)

## Intent

Deepglow's rule is black silhouettes and one colour a class. With cosmetics it becomes one colour
a hero, which the player chose: a colourway replaces a class's three colours (`<id>`, `_hot`,
`_dim`) for the hero that wears it, and everything of that hero in the world follows: figure,
ribbon, sparks, moving material, abilities, the colour of blows on it, its portraits. This is the
first cosmetic that can be seen, and the piece the later ones (effects, hats, skins) stand on.
Nothing sells it on screen yet (232 is the page); it is worn through `Simulation.wardrobe`.

## Requirements

- **R1. A colourway's colours are in the one list.** For each of the sixteen `COLOURWAY`
  cosmetics, `assets/style/deepglow.txt` gains `<cosmetic id>`, `<cosmetic id>_hot` and
  `<cosmetic id>_dim`. Bases: `knight_verdigris` 2fe0a0, `knight_frostforged` 6fc8ff,
  `mage_sunfire` ffc23a, `mage_blood_moon` ff3b4a, `rogue_nightshade` a45bff, `rogue_viper`
  a8ff2e, `cleric_moonlit` a9c8ff, `cleric_rosewater` ff9fc4, `ranger_autumn` ff8a2a,
  `ranger_frostpine` 5af0ff, `bard_goldenvoice` ffd24a, `bard_seafoam` 5affc0, `tinker_brasswork`
  ffb03a, `tinker_redline` ff4630, `witch_doctor_bonefire` 8dff5a, `witch_doctor_bloodhex`
  ff4a6a. Each `_hot` and `_dim` is made as the classes' are (near white in the base's hue; the
  base at about 0.42). The lane may move a base after looking at shots (the glow triples a flat
  bright area) and says which. A test holds that every `COLOURWAY` in `data/` has its three lines.
- **R2. One answer for a hero's colour.** One object the game makes with the simulation
  (`HeroLooks`, handed to whoever needs it in its setup; no static state) answers
  `tone_of(class_id) -> DeepglowTone`: the worn colourway's three colours, or the class's. It
  follows `COSMETIC_WORN` and `COSMETIC_TAKEN_OFF` and what a loaded save wears, and tells its
  listeners which class changed. Under `game/`, `Deepglow.of_class` is asked only by it and by
  what shows a class and not a hero (R5); the `harness` step holds that list.
- **R3. The hero in the world wears it.** For a hero whose class wears a colourway, from the frame
  after the event with no node rebuilt: the sheet's pixels in the class's three colours show in the
  colourway's (eyes and the Tinker's lamp too); the rim light takes the colourway's colour; the
  ribbon, the idle extras (`HeroSparks`), the Tinker's drone and the Ranger's pet follow; and the
  moving material keeps its pattern and motion but in the colourway's hue: every colour it would
  have painted is turned by the angle between the class's hue and the colourway's, its brightness
  kept. Taking it off puts every one of these back to the pixel.
- **R4. What the hero does wears it.** The hero's ability looks (`DrawerCanvas`'s tone, so all
  four abilities, their bolts, landings and later effects), the colour of a blow's number on that
  hero and its kit in `HitColours`, an ability's name over it, its wind-up glow, and the mending
  light of its quest work take the colourway. A status's colour (burning, bleeding, chilled,
  mending) stays its own.
- **R5. Its pictures wear it; the UI's words do not.** The hero's portrait wherever it is shown
  (its frame, its window, the Camp's card, the tally) is drawn in the colourway, redrawn on a
  change. Text, bars, tabs and marks tinted by class (`ClassTint`, a class's `UiColours` name)
  keep the class's colour, so a class still reads as itself in lists. A class's picture for a
  hero not yet recruited keeps the class's colours.
- **R6. It costs nothing a frame.** Wearing or taking off does its work once (a texture made, a
  shader parameter set); a still frame with all four in colourways sets no shader parameter
  (`HeroMaterial.parameters_set` does not move) and builds no image. `python tools/dev.py perf
  --save=.shots/zak13.save` run twice on a quiet machine, once as it is and once with four
  colourways worn (the lane's scratch copy of the save, in `.shots/`), has script time a frame
  within 3%; both numbers go in the pull request.
- **R7. Seen.** The showcase gains a moment, `colourways`, that stands the four in colourways,
  has each use an ability and then takes them off. The lane shoots it at 1280x720 and
  `--ui-room=960x540`, looks at every one of the sixteen on its hero (a throwaway scene under
  `.shots/`), and says in the pull request what it saw and which bases it moved. The style bible
  gains "Colourways" under "Figures"; the wiki's heroes page says what a colourway changes, with
  one picture.

## Interfaces

```gdscript
# game/art/hero_looks.gd
class_name HeroLooks  extends RefCounted
signal changed(class_id: StringName)
func _init(wardrobe: Wardrobe) -> void
func tone_of(class_id: StringName) -> DeepglowTone
func colourway_of(class_id: StringName) -> StringName   # &"" for none
func hear(event: SimEvent) -> void                       # the two wardrobe events
```

`CharacterSprite` and `World` are at their caps: a sprite's colourway is a setter on
`CharacterSprite.look` (`SpriteLook`), and who tells the sprites is `World.cast`. The hue's turn is
a parameter of `flash.gdshader` set through `HeroMaterial`.

## Acceptance

`tests/acceptance/test_231_colourways.gd`, a test a requirement (`test_r1_…` to `test_r6_…`), each
seen to fail first: R2 with a save that wears one, an event each way and the `changed` signal; R3
by reading the pixels of the sprite's part textures and the rim's, the ribbon's and the sparks'
colours before, worn and after, and the shader's hue parameter; R4 by the tone a drawer hands its
looks and a blow's colour; R5 by a portrait's pixels and a class-tinted label's colour; R6 by
`HeroMaterial.parameters_set` and the count of images made over 60 still frames. The `harness`
rule of R2 has its test in `tools/tests/`. R7 is the lane's shots, opened by the lead.

## Out of scope

- A page to buy or wear (232), prices (237), hats, effects, skins, ability skins.
- Monsters, the areas' lights, statuses' colours, any UI colour.
- New materials or any change to a class's own colours.

## Paths

- `assets/style/deepglow.txt`
- `game/art/hero_looks.gd`, `game/art/deepglow.gd`, `game/main.gd`
- `game/entities/` (`sprite_look.gd`, `character_sprite.gd`, `hero_cloth.gd`, `hero_life.gd`,
  `hero_sparks.gd`, `hero_material.gd`, `flash.gdshader`)
- `game/world/world.gd`, `game/world/world_cast.gd`, `game/world/quest_story.gd`
- `game/effects/hit_colours.gd`, `game/effects/classes/drawer_canvas.gd`,
  `game/effects/classes/class_drawer.gd`, `game/effects/classes/class_drawers.gd`
- `game/ui/hero_portrait.gd` and the four places that show a portrait
  (`game/ui/frame/hero_frame_view.gd`, `game/ui/windows/hero_window.gd`, `roster_card.gd`,
  `tally_window.gd`), `game/hud/hud.gd` only to hand `HeroLooks` on
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd`
- `tools/dev.py` (the rule of R2), `tools/tests/test_231_one_answer_for_a_heros_colour.py`,
  `tools/godot/perf_steps.gd` if a copy breaks
- `game/world/bolts.gd` (a hero's ordinary bolt is its hero's colour, so the colourway's),
  `game/ui/windows/hero_windows.gd`, `game/ui/windows/roster_tab.gd` (they hand `HeroLooks` to
  what they make in its setup: nothing walks up the tree to find it)
- `tools/tests/test_121_deepglow_sheets.py` (its list test holds the classes', areas' and UI's
  lines as it did, in their places, and lets cosmetics' lines follow them),
  `tests/acceptance/test_198_a_kills_frame_fits.gd` and
  `tests/acceptance/test_076_one_pool_for_effects.gd` (only what pins the listeners' order and
  names, so the looks hear the two wardrobe events as a listener of `World.listeners`)
- `tests/acceptance/test_231_colourways.gd`, `tests/colony_test.gd` and `tests/support/` (a helper
  to wear a colourway); an existing test only where a setup's new argument breaks it, named in
  the pull request
- `docs/style-bible.md`, `docs/architecture.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
