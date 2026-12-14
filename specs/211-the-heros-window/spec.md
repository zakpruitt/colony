# 211 — The hero's window: one header, quiet tabs, trees with room

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 204, 208
- **Pull request:** [#211](https://github.com/zakpruitt/colony/pull/211)

## Intent

A hero's window says its hero's name twice, spends a line on key hints, shouts "1 point to
spend" at twice the size of anything else in the game, and boxes each ability's tree so tightly
that the last augment touches the window's edge. After this spec the header is one calm row,
the hints live in tooltips, a point to spend is told in gold at the normal size, and the trees
have room. The direction is `specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names. `HeroWindow.WIDTH` stays 600.

- **R1. The header is one block.** The title bar carries the class's name (bold, the class's
  colour when the window is in front, `soft` behind). Under it: the portrait in a 28x28 box as
  on the hero's frame (`mid`, border the class's colour at 45% over `edge`); right of it the
  role and what the hero is doing on one line (`soft`, then plain `bone`), and `Level N` at the
  right, plain `bone` (never gold). The class's name is not written a second time.
- **R2. Health and experience as on the frame.** Health: its label and `<now> / <most>` (`now`
  `bone`, the rest `faint`) over a 6-pixel line in the class's colour on `mid`, trailing and
  glinting as `HeroFrameView`'s does. Experience: `XP` and `<have> / <need>, <left> to level N`
  in `soft` over a 2-pixel `soft` line on `mid`. The two share the row, health the left half.
- **R3. The tabs are the only row under the header.** `KEYS_HINT`'s label is gone. Each tab's
  tooltip names its key way (`Q` and `E` change tab); the close button's tooltip adds
  `Tab next hero`, taken from `KeyBook.label`. The count on the Talents tab (points to spend)
  is a `UiBadge` in gold as now.
- **R4. Points to spend at the normal size.** The Talents page's first row reads
  `N point(s) to spend` in bold `gold` at the font's one size (`TalentPoints.POINTS_SCALE` is
  gone), or the words it shows today with nothing to spend, in `soft`; `Reset <price>` at the right is an ordinary button
  (`offers` never: a reset is not a gain). The row is `UiTheme.BUTTON_HEIGHT` tall.
- **R5. Trees without boxes.** The four abilities stand in four columns with no plate around
  each: a 1-pixel `edge` hairline between columns, the column's head (icon in a 28x28 box, the
  ability's name bold in the class's colour, `Known` or its level in `soft`) and under it its
  augments. An augment's row is `UiTheme.BUTTON_HEIGHT` - 2 tall; one the hero can buy now is
  `gold` with a blinking `>` after it, a known one `bone` with its box ticked in the class's
  colour, a locked one `faint`. The elbows joining a second-rank augment to its first are
  `edge`. Under the last row of the tallest column there are 8 pixels before the window's edge,
  and the window is as tall as that needs in both rooms, a hero's paragon medallions under the
  tree counted in with the same 8 pixels under them (no scroll bar at 1280x720 for any class's
  tree, with medallions or without; at 960x540 a scroll bar only if the room cannot hold it).
- **R6. Buying is felt.** A node bought flashes its row `gold_hot` to its resting colour over
  `AbilityNode.BOUGHT_SECONDS` 0.4, and the points line rolls to its new number. Nothing else
  moves.
- **R7. Stats and Skills pages match.** Stats: label in `soft`, value in plain `bone`, rows
  `UiText.LINE_HEIGHT` + 4 apart, no boxes. Skills: each skill a row with its icon in a 28x28
  box, name bold `bone`, what it does plain `bone`, what it answers `soft`; a hairline between
  rows.
- **R8. Costs nothing at rest.** A hero window open on a hero doing nothing draws nothing over
  60 frames (its bars excepted on a change). `perf --save=.shots/zak13.save --seconds=60` with
  the Knight's Talents open is within 0.05 ms of `dev`'s average script time with the same
  window open (rough numbers; the lead measures on a quiet machine).

## Interfaces

```gdscript
# AbilityNode
const BOUGHT_SECONDS: float = 0.4
```

`HeroWindow` and its readout stay within their caps (17 public methods): a new line or colour
goes on `HeroReadout`.

## Acceptance

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_211_the_heros_window.gd::test_r1_the_header_is_one_block` | the title is the class's name in its colour in front and `soft` behind; no second label holds the name; the level label is `bone` |
| R2 | `…::test_r2_health_and_experience_match_the_frame` | line heights 6 and 2; the number's two colours; a fall trails and a rise of a tenth glints |
| R3 | `…::test_r3_no_hint_line` | no label holds `KEYS_HINT`'s words; the tabs' and close button's tooltips name the keys `KeyBook` gives |
| R4 | `…::test_r4_points_at_the_normal_size` | the points line's font size is `UiText.SIZE`, bold, `gold` with points and `soft` without; `Reset` is neither `lit` nor `offers` |
| R5 | `…::test_r5_trees_have_room` | no plate drawn around a column; hairlines between; for every class at 1280x720 no scroll bar shows and 8 pixels are clear under the last row; colours of a buyable, known and locked row |
| R6 | `…::test_r6_buying_is_felt` | after a buy the row's colour goes from `gold_hot` to rest over 0.4 s and the points line passes through a middle value |
| R7 | `…::test_r7_stats_and_skills_match` | the colours and spacing named |
| R8 | `…::test_r8_a_resting_window_draws_nothing` | 60 quiet frames add no draws to the window's pieces |

Existing asserts that pin the old look (`test_064` and its base, `test_114`, `test_12x` to
`test_14x` where they read the window, `test_177`, `test_179`, `hero_windows_test_base.gd`) are
changed to the new look, each only where it pins it; none is deleted.

## Out of scope

- What the tabs hold, the talents themselves, paragon's rules (its cells take the same
  colours, nothing else).
- Where the window opens (spec 210).

## Paths

- `game/ui/windows/hero_window.gd`, `hero_readout.gd`, `hero_stats_tab.gd`,
  `hero_skills_tab.gd`, `hero_abilities_tab.gd`, `ability_node.gd`, `talent_points.gd`,
  `paragon_cell.gd`, `class_tint.gd`, `hero_windows.gd` (heights only)
- `tests/acceptance/test_211_the_heros_window.gd`; other tests only where an assert pins the old
  look, and only that assert
- `docs/style-bible.md` ("The UI in Deepglow"), `docs/wiki/heroes.html`

## Open questions

None.
