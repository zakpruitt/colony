# 218 — A hero's window with room

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 216
- **Pull request:** [#219](https://github.com/zakpruitt/colony/pull/219)

## Intent

Zak, after playing the icon trees: "This is definitely what I had in mind more. I think we make
these talent / character panels much larger respective of the screen size so the talents have
more room to breathe." A hero's window is 600 UI pixels wide in every room, so in a large room
it is a small box and its trees are packed. After this spec a hero's window takes three
quarters of the room's width, whatever the room, and the trees use it: larger icons, wider
clusters, more air. What the pages hold is unchanged (spec 219 joins Stats and Skills).

## Requirements

Measures are UI pixels; colours are `UiColours` names. "The room" is `UiRoot`'s.

- **R1. Three quarters of the room.** The width of a hero window's content is the room's width
  times 0.75, rounded down to an even number: 720 at 960x540 and 960 at 1280x720.
  `HeroWindow.WIDTH` is gone; whatever asked it asks the window. When the room changes, every
  hero window, open or not, takes the new width and lays its header, tabs and pages out again
  before it is next drawn, with nothing cut or left at the old width.
- **R2. Where it stands.** A hero window stands with its top at the window area's top and is
  centred in the room's width; it may cover the goals and the stage list, and never the place
  plate, the purse, the button bar, the ticker or the hero frames. Further hero windows cascade
  from it by `HeroWindows.CASCADE` as now, the group moved left as a whole as far as needed
  for the last to end inside the room, every title bar showing. Other windows are placed
  around an open hero window by `UiRoot.first_place` as now. A window the player moved stays
  where they put it, as now.
- **R3. The trees breathe.** On the Talents page each column is a quarter of the width. An
  ability's picture is drawn at three times its size in a 52x52 square frame, its name bold
  under it with 4 pixels between; each augment's picture at twice its size in a 36x36 frame
  with cut corners; first augments' centres `apart` from each other, where `apart` is
  (the column's width - 52) / 2 rounded down, held between 44 and 64; 16 pixels between the
  ranks; 12 clear pixels above the heads, and under the lowest thing on the page (the lowest
  node, or the medallions) the 8 pixels there are today. The padlock, the tint's
  wash, the ring and the blink scale with their frame so each reads as it does today. The
  lines, their colours, the states, the card, the ask and the flash are spec 216's, unchanged.
- **R4. It fits both rooms.** A hero window open alone may be as tall as the whole window
  area: no height is kept back for a second one. With two or more open, all are shortened
  together as three and four are today, and may scroll. At 960x540 and 1280x720, for every
  class, with paragon medallions and without, a hero window open alone shows the Talents page
  whole with no scroll bar, no node, name or
  medallion overlaps another or crosses a hairline, and the window ends above the button bar
  and the hero frames. If the small room cannot hold the page at R3's measures with
  medallions, the gaps between ranks and above the heads shrink together, to no less than 8,
  before anything else gives.
- **R5. The other pieces follow the width.** The header's health and experience lines, the
  tabs' line, the points row with `Reset` at the right, the hairlines and the medallions are
  laid out to the new width. The Stats and Skills pages keep their layout at the left, as wide
  as today.
- **R6. A resting window still draws nothing,** and a change of room costs one layout, not one
  a frame: `test_211`'s R8 and `test_216`'s R8 pass, and after a change of room the window's
  pieces are laid out once.

## Interfaces

```gdscript
# HeroWindow
## The width of a hero window's content in a room [param room] wide and tall.
static func width_in(room: Vector2) -> float
```

`HeroWindow`, `HeroWindows` and their files stay within their caps (`CAPS` in `tools/dev.py`,
`test_197`): what is new goes in the classes they hold.

## Acceptance

In `tests/acceptance/test_218_a_heros_window_with_room.gd`. Each test reads what was placed or
drawn, in both rooms.

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_r1_three_quarters_of_the_room` | the content is 720 and 960 wide; after the room changes from one to the other, with the window open and with it closed, the header's right edge, the tabs' line, `Reset` and the fourth column end at the new width |
| R2 | `test_r2_where_it_stands` | one window is centred with its top at the area's top; with four open every title bar shows and the last ends inside the room; none meets the place plate, purse, bar, ticker or hero frames; a moved window stays; the Camp opened after a hero window does not cover it where `first_place` finds room |
| R3 | `test_r3_the_trees_breathe` | frame sizes 52 and 36, the pictures' drawn scales 3 and 2, `apart` 64 at 1280x720 and the value R3 gives at 960x540, the gaps named |
| R4 | `test_r4_it_fits_both_rooms` | for all eight classes with and without medallions, one window open: no scroll bar, no overlap, nothing across a hairline, the window above the bar and frames; a second window opened shortens both to one height |
| R5 | `test_r5_the_other_pieces_follow` | the health and experience lines share the new width, `Reset` ends at the content's right edge, the hairlines stand at the quarters |
| R6 | `test_r6_one_layout_for_a_change_of_room` | 60 quiet frames add no draw; a change of room lays out once |

Existing asserts that pin 600, two hero windows side by side, the old node sizes or a hero
window's old place (`test_060`, `test_068` and `test_059` where the bar's bounds name the hero
window, `test_197`, `test_210`, `test_211`, `test_216`, `hero_windows_test_base.gd`, and the
tests that read `HeroWindow.WIDTH`) are changed to this spec's, each only where it pins it;
none is deleted. Spec 210's rule that a hero window stands clear of the goals and the stage
list ends here; its rules for every other window hold.

## Out of scope

- Joining the Stats and Skills pages, and anything new on them (spec 219).
- One window for the whole party, or fewer than four hero windows at once.
- New pictures; names of augments on the page.

## Paths

- `game/ui/windows/hero_window.gd`, `hero_windows.gd`, `hero_readout.gd`,
  `hero_abilities_tab.gd`, `ability_node.gd`, `talent_points.gd`, `paragon_cell.gd`,
  `hero_stats_tab.gd`, `hero_skills_tab.gd` (the width they are given only)
- `game/ui/ui_icon.gd` (a frame at three times, the padlock's scale), `game/ui/ui_root.gd` and
  `window_book.gd` (a hero window's place), `game/hud/goals.gd` and
  `game/ui/frame/hero_frame_view.gd` only where they read `HeroWindow.WIDTH`
- `tests/acceptance/test_218_a_heros_window_with_room.gd`; the tests named under Acceptance,
  only the asserts that pin the old size or place
- `game/dev/showcase*.gd`, `tools/godot/wiki_scene.gd` where they place a hero window;
  `docs/style-bible.md`, `docs/architecture.md` (the hero windows' height rule),
  `docs/wiki/heroes.html`

## Open questions

None.
