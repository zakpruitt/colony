# 263 — Any window size

- **Status:** landed, provisional
- **Milestone:** M8
- **Depends on:** 058, 061, 067
- **Pull request:** [#300](https://github.com/zakpruitt/colony/pull/300)

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

Today the world is shown only at a whole multiple of 640x360 (2x in a 1280x720 window, 3x in 1920x1080), and
a window of any other size has black bars around it. After this the picture fills whatever window the player
makes: the world is scaled by any amount, and the UI lays out across the whole window. Named presets of
window size come in a later spec and stand on this one.

## Requirements

A **window** below is the size of the game's window in screen pixels, `w` by `h`. `div` is whole-number
division.

- **R1. The world fills the window.** The world is still drawn at 640x360. It is shown scaled by
  `world scale = min(w / 640, h / 360)`, any number and not only a whole one, at least 1. The scaled picture
  (640 and 360 times the scale, to the nearest screen pixel) is centred in the window. In a 16:9 window it
  covers the window with no bars: a 1600x900 window shows the world at 2.5x, edge to edge.
- **R2. Whole multiples are as they are today.** In a window that is a whole multiple of 640x360 (640x360,
  1280x720, 1920x1080, 2560x1440, 3200x1800) the world's scale, the UI's scale, the UI's room and where every
  piece of both layers is drawn are what they are before this spec, and the world's pixels are hard-edged
  squares.
- **R3. A part scale stays crisp.** At a scale that is not a whole number, each world pixel is its own flat
  colour except in the screen pixels its edge crosses, which blend the two neighbours by how much of each
  they cover. No edge is blended over more than one screen pixel, and a still world does not shimmer as the
  camera moves.
- **R4. The UI has the whole window.** `UI scale = max(1, min(w div 960, h div 540))`, a whole number as
  today, so text keeps its sharp pixels. The room is `w div UI scale` by `h div UI scale`: the whole window,
  not the picture's part of it. The frame of the screen (the place plate, the goals, the purse, the boss bar,
  the ticker, the hero frames) and the button bar hold to the room's edges, which are now the window's, and
  windows open, stand and are dragged anywhere in the room. In a room smaller than 960x540 the frame shrinks
  as it does today (`HudFrame.fit`).

  | Window | World scale | UI scale | Room | The picture, in UI pixels |
  |---|---|---|---|---|
  | 800x450 | 1.25 | 1 | 800x450 | all of it |
  | 1366x768 | 2.133 | 1 | 1366x768 | all of it |
  | 1600x900 | 2.5 | 1 | 1600x900 | all of it |
  | 1920x1080 | 3 | 2 | 960x540 | all of it |
  | 2560x1080 | 3 | 2 | 1280x540 | 960x540 at (160, 0) |
  | 3440x1440 | 4 | 2 | 1720x720 | 1280x720 at (220, 0) |
  | 1000x1000 | 1.5625 | 1 | 1000x1000 | 1000x562 at (0, 219) |

- **R5. What belongs to the world follows the picture.** Everything on the UI layer that is placed from a
  point in the world (a speech bubble over its speaker, the defeat note's pieces, anything else that calls
  `world_to_ui` with a point of the world's view) lands on the same world pixel at every window size and
  shape, bars or none. A mouse click or hover lands on what is drawn under the pointer, in the world and on
  the UI, at every size and shape.
- **R6. A backdrop where the picture is not.** In a window that is not 16:9 the part the picture does not
  cover is one flat dark colour, a `UiColours` name, and nothing of the world, its glow or its veil is drawn
  there. UI pieces over it draw as they do over the world.
- **R7. Resizing follows live.** While the window is dragged to a new size both layers re-fit each frame as
  today: open windows stay reachable and uncut where the room allows (spec 067's R4 rules, by the new room),
  and a window held by the mouse stays in the hand. The window cannot be made smaller than 640x360.
- **R8. The tools can look at any size.** `dev.py shot` and `dev.py clip` take `--window=WIDTHxHEIGHT` and
  draw the game as a window of that size does (R1 to R6). Without it, and with `--ui-room`, they give
  pictures of the sizes they give today; `--ui-room` and `--window` together are refused. The wiki's media
  comes out unchanged.
- **R9. The docs say so.** `docs/architecture.md` ("Two layers on screen"), `docs/guides/ui.md`,
  `docs/guides/looking.md`, the commands table in `CLAUDE.md` and the wiki's technical page describe the
  scaling as it now is.

## Interfaces

```gdscript
# game/ui/ui_root.gd

## How many screen pixels one world pixel is: any number, at least 1.
func world_scale() -> float
static func world_scale_for(window: Vector2i) -> float

## Unchanged in name and type; by R4's rule.
func ui_scale() -> int
static func ui_scale_for(window: Vector2i) -> int
func room() -> Vector2i
static func room_for(window: Vector2i) -> Vector2i

## Where the world's picture is in the room, in UI pixels.
func picture() -> Rect2
static func picture_for(window: Vector2i) -> Rect2

## A point of the world's 640x360 view (what the world's viewport draws), in UI pixels: on the
## picture, wherever it stands in the room.
func view_to_ui(view_px: Vector2) -> Vector2
```

`world_to_ui` and `ui_to_world` keep their names and their meaning: between UI pixels and the window's own
coordinates in world-pixel units, where input events are. In a 16:9 window those are the view's coordinates,
as today; in any other the view starts at an offset in them, and a caller with a point of the view uses
`view_to_ui`. How the window's stretch is set up, and how R3's filter is made, are the lane's business.

`tools/dev.py`'s `ui_room_for(window)` mirrors `UiRoot.room_for` and follows it.

## Acceptance

In `tests/acceptance/test_263_any_window_size.gd`, and `tools/tests/` for R8.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_world_fills_the_window` | For each window in R4's table, `world_scale_for` and `picture_for`; with the real window at 1600x900, one world pixel is 2.5 screen pixels and the world's view covers the window from corner to corner. At 1000x1000 it does not reach the top or bottom |
| R2 | `test_r2_whole_multiples_are_unchanged` | For the five windows of R2, scales and room equal the values written out in the test (today's), and the world's and the UI layer's on-screen transforms are those whole scales with no offset |
| R3 | `test_r3_a_part_scale_is_filtered` | At 1280x720 the view is shown hard-edged; at 1600x900 it is shown through the filter, told the scale 2.5. How it looks is for the playtest |
| R4 | `test_r4_the_ui_has_the_whole_window` | For each window in R4's table: `ui_scale_for`, `room_for`; in the real window, the layer is as big as the room, the bar's right edge and the hero frames' foot are at the room's edges and not the picture's, every visible control is at whole UI pixels. At 2560x1080 a window dragged over the side bar stays there |
| R5 | `test_r5_the_worlds_things_follow_the_picture` | At 1280x720, 1600x900, 2560x1080 and 1000x1000, a speech bubble's tail is over the same world pixel of its speaker; a click made at the on-screen place of a UI button presses it, at each. And the failure case: at 2560x1080, `world_to_ui` of a view point is off the speaker by the picture's offset, `view_to_ui` is not |
| R6 | `test_r6_a_backdrop_beside_the_picture` | At 2560x1080 a backdrop of the named colour covers the window under the world's view; the view's rectangle is the picture's and clips |
| R7 | `test_r7_resizing_follows` | Through a run of sizes that are not whole multiples or 16:9, with windows open and one held, spec 067's fit checks hold for the new room; the window's least size is 640x360 |
| R8 | `test_263_shot_any_window.py` (and one in `tools/tests/godot/`) | `shot_command` with `--window=1600x900` asks for that window; both flags together fail; a real shot at 1600x900 is a 1600x900 image; the default and `--ui-room=960x540` windows are 1280x720 and 1920x1080 |
| R9 | reviewer | The pages read true |

For Zak's playtest: drag the window through odd sizes and watch the world's pixels (R3: crisp, no shimmer
as the party walks); an ultrawide and a tall window (R4, R6: the frame at the window's edges, the backdrop);
that nothing jumps badly as the UI's scale steps from 1 to 2 near 1920x1080.

## Out of scope

- Presets of window size, a settings window for them, or any new key.
- Showing more of the labyrinth in a bigger or wider window: the world's view stays 640x360, and
  `WorldGlow`, the camera and the veil are not touched.
- A UI scale that is not a whole number, or a setting for the UI's scale.
- Changing how a first run opens or what is remembered (`WindowSettings`), beyond the least size of R7.
- Re-laying out the frame or the windows for very large rooms (a 1900x1060 window gives a 1900x1060 room at
  UI scale 1): they hold to the edges as they do; anything better is a later spec.

## Paths

- `project.godot` (the `[display]` section only)
- `game/main.gd`, `game/main.tscn`
- `game/world_view.gd`, `game/world_view.gdshader` (new, if wanted, with their `.uid` files)
- `game/ui/ui_root.gd`, `game/ui/ui_colours.gd`, `game/ui/speech_bubbles.gd`
- `game/hud/hud.gd`, `game/hud/hud_frame.gd`, `game/hud/defeat_note.gd`
- `game/dev/showcase.gd`
- `game/window_settings.gd`
- `tools/dev.py`, `tools/godot/shot.gd`, `tools/godot/wiki_scene.gd`
- `tools/tests/test_263_shot_any_window.py`, `tools/tests/godot/test_263_real_shot_any_window.py` (new)
- `tools/tests/test_058_shot.py`, `tools/tests/test_067_shot_window.py`,
  `tools/tests/godot/test_058_real_shot.py`
- `tests/acceptance/test_263_any_window_size.gd` (new)
- `tests/acceptance/test_058_sharp_ui_and_windows.gd` (its `WINDOWS` table, the room's 960 to 1280 bound,
  the whole-scale and hard-edge asserts of R1 and R9), `tests/acceptance/test_067_opens_at_a_size_you_can_read.gd`,
  `tests/acceptance/test_061_the_frame_of_the_screen.gd`, `tests/acceptance/test_075_a_smaller_hud.gd`
- `tests/support/main_fixture.gd`, `tests/support/hud_fixture.gd`, `tests/colony_test.gd`
- Any other test under `tests/` that fails only because `world_scale` is no longer a whole number, or
  because a window that is not a whole multiple of 640x360 now has a different room, may follow it; the pull
  request lists each.
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/guides/looking.md`, `CLAUDE.md` (the commands table)

## Open questions

None.
