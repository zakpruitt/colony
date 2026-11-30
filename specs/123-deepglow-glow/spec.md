# 123 — The Deepglow glow

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 121
- **Pull request:** [#126](https://github.com/zakpruitt/colony/pull/126)

## Intent

In the Deepglow mock-ups everything bright has a soft halo: the picture of what glows is blurred and
added back. The game has no such thing. This spec adds it for what glows today (passing effects) and for
any character whose sheet is a Deepglow sheet, so each art lane after it gets its halo by baking its
sprite. A prototype (2026-11-30, `.shots/glow/`, not in git) showed three ways that work in the game's
renderer; this is the one that blurs a picture of the glowing things alone, because the caves and the
old sprites are too bright to pick glowing pixels out by brightness.

## Requirements

- **R1.** The world has a glow: a second picture of the world, the same 640x360 and the same camera,
  holding only what glows, blurred narrow (about 2 world pixels) and wide (about 9), and added over the
  world under every window, the HUD and the UI layer. Its two strengths are constants in one place.
- **R2.** What glows: everything in `World.effects_layer` except text (damage numbers, callouts and
  words keep sharp edges), and every `CharacterSprite` whose sheet's `.json` says `"palette":
  "deepglow"`. Tiles, props, the darkness, the camp and a character of a master-palette sheet
  do not. The veil is in the glow picture too, but as a blocker: it draws black there, which adds no
  light, so what it hides has no halo. So with today's sprites only effects glow.
- **R3.** A Deepglow character is drawn above the darkness and under the veil, so the cave does not dim
  it and an unseen room still hides it, halo and all. A master-palette character is drawn where it is today.
- **R4.** The glow follows the camera exactly: after the camera moves, the glow picture's canvas
  transform equals the world viewport's in the same frame.
- **R5.** Nothing glows that is not there: after the quiet seconds specs 010 and 024 wait,
  `World.effects_layer` is empty as today, and a transparent pixel adds no haze (the first blur pass
  weighs colour by alpha).
- **R6.** `World.catching_up()` and a stale event start nothing new here: the glow has no state of its
  own to clear.
- **R7.** It costs little. The lane measures as `CLAUDE.md`, "Measuring a stutter", says, on a copy of
  Zak's save at 1920x1080 for 30 s, with the glow on and off, and gives both average and 99th-centile
  frame times in the pull request; the average may rise by no more than 0.5 ms.
- **R8.** The showcase has a moment `glow` that puts a made-up Deepglow figure (a sheet under
  `assets/sprites/dev/`, the Knight's colours; the art tool bakes only under `assets/`) beside a master-palette hero in a dark room while a spell lands.

## Interfaces

```gdscript
# game/world/world_glow.gd
class_name WorldGlow
extends Node
## The picture of what glows, blurred and added over the world.
const LAYER: int = 2  # the canvas visibility layer of what glows
const NARROW: float = 0.9
const WIDE: float = 1.0
func setup(world: World, world_viewport: SubViewport) -> void
func emission_viewport() -> SubViewport

# game/world/world.gd
const DEEPGLOW_Z: int = 102  # above the darkness (100) and flame glow (101), under the veil (103)
var glow: WorldGlow

# game/entities/character_sprite.gd
func is_deepglow() -> bool
```

A node's children are hidden from the glow picture when the node itself is not on `LAYER`, so `World`
and `Characters` are on both layers and what must not glow is on layer 1 alone.

## Acceptance

In `tests/acceptance/test_123_deepglow_glow.gd`. Headless Godot draws nothing, so the tests read the
tree; the look is Zak's.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_world_has_a_glow_under_the_ui` | A `Main` has a `WorldGlow` whose emission viewport is 640x360, shares the world's `World2D`, culls to `LAYER`; its picture is added below the HUD layer and `Main.ui` |
| R2 | `test_r2_effects_glow_and_text_tiles_and_old_sprites_do_not` | A spark from `World.fx` is on `LAYER`; a damage number, a tile layer, a prop, the darkness and today's knight are not; the made-up Deepglow figure is |
| R3 | `test_r3_a_deepglow_character_is_over_the_darkness_under_the_veil` | Its absolute z is `DEEPGLOW_Z`, between `Ambience.DARKNESS_Z` and the veil's; today's knight's is as before |
| R4 | `test_r4_the_glow_follows_the_camera` | After the camera is moved and one frame passes the two canvas transforms are equal |
| R5 | `test_r5_nothing_is_left_glowing` | After a fight and the quiet seconds, no node on `LAYER` is left under `effects_layer` |
| R6 | none | By reading: `WorldGlow` connects to no event |
| R7 | none | The numbers in the pull request |
| R8 | `test_r8_the_showcase_has_a_glow_moment` | `skip_to(&"glow")` shows the two figures; Zak looks at the shot |

For Zak's playtest: halos on bolts, sparks and bursts; none on numbers or the UI; nothing trailing a
frame behind a fast move; the made-up figure's colour pixels glow and its black body does not.

## Out of scope

- Growing `world.gd` past its cap: it has 957 lines of 1000, so the work lives in `WorldGlow` and
  `World` gains only the constant, the member and the call.

- Any sprite of the game. No file under `assets/sprites/` changes.
- Darker caves, the area's light colour and the rim light that keeps a black figure visible against a
  black cave: the lane that brings the first Deepglow heroes in.
- The engine's own glow (`WorldEnvironment`, `use_hdr_2d`): it shimmered as things moved in the prototype.
- Glow on the UI layer.

## Paths

- `game/world/world_glow.gd`, `game/world/glow_blur.gdshader`, `game/world/glow_add.gdshader`, and `.uid` files
- `game/world/world.gd`
- `game/main.gd`, `game/main.tscn`
- `game/entities/character_sprite.gd`
- `game/art/pixel_sheet.gd`
- `game/effects/fx_pool.gd`, `game/effects/fx_node.gd`, `game/effects/fx_text.gd`
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd`
- `assets/sprites/dev/deepglow_figure.px`, `.png`, `.json`, `.png.import`; `docs/wiki/sprites/` and
  `docs/wiki/gallery.html` if the wiki lists every sheet; and a test that counts every sheet under
  `assets/sprites/` (`tests/acceptance/test_002_art_foundation.gd`, `game/art/gallery.gd`) may follow the new one
- `tests/acceptance/test_123_deepglow_glow.gd`, and its `.uid`
- `docs/architecture.md`, `docs/wiki/technical.html`

## Open questions

None.
