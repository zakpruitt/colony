# 220 — Talents that scroll

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 219
- **Pull request:** [#221](https://github.com/zakpruitt/colony/pull/221)

## Intent

Zak, after playing the larger window: "Just add a bit more room in the talent tree and let it
be that you can scroll down it. Centre the paragon points at the bottom beneath all the talent
points. Also have a way to spend multiple paragon points at once. And allow double clicking as
a way to spend talent points." Spec 218 made the Talents page fit the small room whole, so its
ranks are as close as that room allows. After this spec the page takes the room it wants and
scrolls where the window is shorter; the paragon medallions are a centred band at its foot;
a held Shift puts ten paragon points in at once; and a double click learns a talent without
the question.

## Requirements

Measures are UI pixels; colours are `UiColours` names.

- **R1. More room.** On the Talents page, in every room: 16 clear pixels above the heads, 28
  between the ranks, and first augments' centres `apart` (the column's width - 52) / 2 rounded
  down, held between 52 and 76 (64 at 960x540, 76 at 1280x720). Nothing shrinks to fit a room:
  spec 218's rule that the gaps give way in the small room ends. Frames, pictures, names,
  lines, states, the card and the flash are unchanged.
- **R2. It scrolls.** A hero window open alone is as tall as its tallest page or the window
  area, whichever is less; where the Talents page is taller than the window it scrolls, as a
  shortened window's page does today: the header, the tabs and the points row (with `Reset`
  and the "Learn…?" question) stay, the trees and the paragon band move under them, the wheel
  over any of it scrolls, and a scroll bar shows. Spec 218's rule that the page shows whole
  with no scroll bar ends. At 1280x720 a hero of every class with no paragon points still
  shows the page whole with no bar. A change of tab or of hero puts the scroll at the top, as
  now; learning a node or spending a paragon point does not move it.
- **R3. Paragon at the foot, centred.** Once the hero has paragon points or ranks, under the
  lowest node of all four trees: 12 pixels, the rule across the page, 10 pixels, the points'
  line ("7 paragon points", gold with points and soft with none, as now) centred on the page's
  width, 6 pixels, then the medallions in one row centred on the page's width as a group, 16
  between cells, and 8 under them. The line is no longer beside the medallions. Cells, their
  words, tints and blink are unchanged.
- **R4. Ten at once.** A click on a medallion with Shift held puts in ten of the hero's
  paragon points, or all it has left if fewer; so does a paragon number key (`1` to `3`) with
  Shift held. A plain click or key puts in one, as now. The sim takes it as one command and
  sends one `PARAGON_SPENT` event, its value the stat's rank after; the cell flashes once. A
  medallion's tip gains the line "Shift: ten at once" (soft) while the hero has more than one
  point, and the key table's paragon row says it.
- **R5. A double click learns.** A double left click on a node the hero can take now sends the
  command at once, with no question; the question the first click raised goes. The node
  flashes as a learned one does. A single click still asks, as now. A double click on a node
  the hero cannot take, or already has, does nothing more than a click does. A double click on
  a medallion is two clicks. A node's card gains the line "Double-click to learn" (soft) while
  the hero can take it.
- **R6. Still quiet.** A resting Talents page draws nothing and a scroll lays nothing out:
  `test_211`'s R8, `test_216`'s R8 and `test_218`'s R6 pass, and 60 frames with the page
  scrolled part way add no draw to the trees.

## Interfaces

```gdscript
# Training (sim/party/training.gd)
## Asks hero [param hero_id] to put [param count] paragon points into [param stat] at the next
## step: as many as it has, up to [param count], with one PARAGON_SPENT event if any went in.
func spend_paragon(hero_id: int, stat: TrainingDef.Stat, count: int = 1) -> void

# Paragon (sim/party/paragon.gd)
## Puts up to [param count] unspent points into [param stat]. Returns how many went in.
func spend(stat: TrainingDef.Stat, count: int = 1) -> int
```

`Paragon.spend` returned a bool: its callers ask `> 0`. `HeroWindow`, `HeroWindows` and their
files stay within their caps (`CAPS` in `tools/dev.py`, `test_197`).

## Acceptance

In `tests/acceptance/test_220_talents_that_scroll.gd`, each read from what was placed or drawn,
in both rooms unless it names one. A sim test for R4 goes in `tests/unit/`.

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_r1_more_room` | the gaps above the heads and between ranks are 16 and 28 in both rooms; `apart` is 64 at 960x540 and 76 at 1280x720; no node, name or line overlaps another or crosses a hairline, for all eight classes |
| R2 | `test_r2_it_scrolls` | at 960x540 with paragon medallions the window ends above the button bar and hero frames, `scrolls()` is true, and after a wheel turn over a node the trees have moved while the points row and `Reset` have not; a question asked while scrolled to the foot shows in the row; at 1280x720 without paragon points no class scrolls; learning a node and spending a point leave `scroll_vertical` as it was; a change of tab resets it |
| R3 | `test_r3_paragon_centred_at_the_foot` | the line's centre and the medallion group's centre are the page's, within a pixel; the line is above the medallions and below every node; the gaps named; hidden with no points and no ranks, and the page's height is then the trees' |
| R4 | `test_r4_ten_at_once` (acceptance), `test_spend_many_paragon_points` (unit) | Shift+click with 25 points leaves 15 and the rank 10 higher, with one event and one flash; with 4 points, 0 left and 4 higher; Shift+`2` likewise; a plain click still one; the tip's line shows only with more than one point |
| R5 | `test_r5_a_double_click_learns` | a double click on a node the hero can take learns it after one step, with no question left showing; on a locked node and on a taken node nothing is sent; a single click asks and learns nothing; the card's line shows only for a node the hero can take |
| R6 | `test_r6_still_quiet` | 60 quiet frames add no draw, at rest and scrolled part way |

Existing asserts that pin the old gaps, `apart`, the page showing whole at 960x540, or the
paragon line beside the medallions (`test_216`, `test_218`, `test_064`,
`talent_tree_test_base.gd`, `hero_windows_test_base.gd`, and whatever else fails for that
reason alone) are changed to this spec's, each only where it pins it; none is deleted.

## Out of scope

- The Hero page; a window that changes height with its tab; a minimum game-window size.
- Spending every paragon point with one press; holding the button down to repeat.
- New pictures.

## Paths

- `game/ui/windows/hero_abilities_tab.gd`, `ability_node.gd`, `talent_points.gd`,
  `paragon_cell.gd`, `hero_window.gd`, `hero_windows.gd`, `window_keys.gd`
- `game/ui/ui_icon.gd` (a double click, the Shift a click came with), `game/ui/key_book.gd`
  (the paragon row's words)
- `game/ui/ui_tip.gd` (a soft last line: `UiTip.Card.note` under a card's stand line, and an
  optional soft note for a plain tip; nothing else of a tip changes)
- `sim/party/training.gd`, `sim/party/paragon.gd`
- `tests/acceptance/test_220_talents_that_scroll.gd`, a unit test under `tests/unit/`, and the
  tests named under Acceptance, only the asserts that pin what ends here
- `game/dev/showcase*.gd`, `tools/godot/wiki_scene.gd` where they show the Talents page;
  `docs/style-bible.md`, `docs/architecture.md`, `docs/wiki/heroes.html`, `docs/wiki/levels.html`

## Open questions

None.
