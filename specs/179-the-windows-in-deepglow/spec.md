# 179 — The windows in Deepglow

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 059, 060, 061, 177
- **Pull request:** —

## Intent

Spec 177 gave every window its dark panel, lit corner, gold title, buttons, tabs and bars. What a
window holds still picks colours from the old palette: green for known, bought and better, orange
for a need, cyan for experience and for the map's foot, a colour pair a class in the tally that is
not the class's own. This spec restyles the windows' contents as the mock-up has them
(`specs/177-the-ui-theme-in-deepglow/mock/ui-mock.html`, "A window", "Talent nodes and a tooltip",
"The purse and prices"): a hero's things are in its class's colour, gold is what you can take or
afford, what you lack is dim and underlined with dashes, and a rank is pips of light.

Zak asked for a first pass he will iterate on: where the mock-up is silent, choose, and say what
you chose.

## Requirements

- **R1. No state colours.** As spec 178's R1, for every window: a class's colour is that hero's,
  an area's light that area's, `gold` gain or something to act on, `bone`, `soft` and `faint`
  louder and quieter. No file in this spec's Paths names `Palette` or passes an old colour name.
- **R2. The hero window.** Its title is the hero's name in `gold` as every window's; the class's
  name under it and the portrait's border are the class's colour. Its health bar is the class's
  colour (a tube), blinking when low; experience the thin `bone` line. Its state word
  (`Fighting`, `Resting`, `Down`, …) is `bone`, `Down` blinking. In the stats tab a number is
  `bone`, its name `soft`, a reason that raises it `gold`. In the skills tab a skill the hero has
  is `bone` with what it answers in `soft`; one it lacks is `faint`.
- **R3. Talent nodes.** A taken node has a border of the class's colour, a fill of the class's
  colour at 16% over `fill`, and its picture at full. One that can be taken now has a `gold`
  border that blinks. A closed one is `fill` with an `edge` border and its picture at 25%. An
  ability's head is as a taken node; its name is the class's colour; `Known` and such words are
  `soft`. Points to spend are `gold`. A paragon cell follows the same three looks.
- **R4. Tooltips of a hero's things.** A tooltip of an ability, an augment or a node names it in
  the class's colour, bold; its kind and timing (`Action, every 8 s`) are `soft` on the same line,
  right-aligned if the tip's layout allows it without growing; its text is `soft`; what you can do
  (`Click to take it`) is `gold`; what stops you is `faint`.
- **R5. The camp and its roster.** A row under the mouse is `mid` with an `edge` border. An
  upgrade's name is `bone`, its numbers `soft`, what the next rank gives `bone`. Its rank is pips:
  `bone` for a rank held, `mid` for one not. In a price, gold is `gold`, each resource `bone` with
  its icon; what you are short of is `faint` with a dashed line under it. `Buy` is lit `gold` when
  you can afford it and off (dashed) when you cannot. A need (`Needs …`) is `soft`. On a roster
  card the class's name is its colour; a hero in the party has a border of its colour; a mark that
  was orange is `gold` if it is to act on, `soft` if not.
- **R6. The map.** An area's name is its light's colour; where the party is carries the `gold`
  diamond; a tag (`Here`, `Open`, `Closed`) is `bone`, `soft` or `faint`; the foot's stage and
  risk are `bone` and `soft`, a dangerous one with the blinking tick of spec 178.
- **R7. The tally, the journal, orders, away and help.** In the tally each hero's bars are tubes
  in its class's colour and each ability's bar its class's colour dimmed (`_dim`); the pairs of
  old colours a class go. In the journal and the away story a line's gain is `gold`, a hero's
  name its class's colour, a loss or a miss `soft` with its word saying so, nothing green, orange
  or cyan. Orders' chosen option is a lit button. Help's keys are key caps (spec 177).
- **R7a. What 177's shots showed.** The hero window's own health and experience lines are
  `UiBar` tubes (R2), redrawn as `UiBar.step()` changes while the window is open. A picture's
  frame (`UiIcon`, amber and yellow in the camp) is `mid` with an `edge` border, `gold` when it is
  something to act on. Rank pips are filled `bone` or `mid` rectangles, not outlines.
- **R7b. What 178 left.** `HeroFrameView.GREEN_ABOVE` and `RED_BELOW`, kept only so the hero
  window compiles, go: the hero window asks `HeroFrameView.is_low()` or the share itself. The
  journal's lines give UI colour names (`bone`, `soft`, `gold`, a class's), and the ticker's map
  of the old names goes with them (`game/ui/frame/ticker.gd`, that map only).
- **R8. Nothing moves, nothing costs.** No window's size or layout changes (tests 059 to 061,
  064, 068 pass unedited at both rooms). Blinking redraws a piece only as its step changes. A test
  that asserts an old colour of a window's content is changed to the new one, that assert only,
  each listed in the pull request.
- **R9. Seen.** The lane shoots, at both rooms: the hero window on each tab, with nodes taken,
  open and closed and a tooltip showing; the camp with an upgrade affordable and one not, and the
  roster; the map; the tally in a fight; the journal; orders; the away window. It crops each 3x
  under `.shots/179/`, looks, and says what reads well and what does not.
- **R10. The documents follow.** `docs/style-bible.md`'s "The UI in Deepglow" gains the windows'
  rules; `docs/wiki/heroes.html`, `camp.html` and `levels.html` where they describe a colour in a
  window.

## Interfaces

None added.

## Acceptance

In `tests/acceptance/test_179_the_windows_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_no_state_colours` | No `Palette` and no old colour name in the Paths' `game/` files (read from source); with every window open in a fight, every colour set on a label or drawn by a window's piece is a UI colour, a class's or an area's |
| R2 | `test_r2_the_hero_window` | Class name, portrait border, bars, state word, the tabs' colours |
| R3 | `test_r3_talent_nodes` | The three looks for a class; the blink; points; a paragon cell |
| R4 | `test_r4_tooltips_of_a_heros_things` | Name in the class's colour, kind `soft`, the act line `gold` |
| R5 | `test_r5_the_camp_and_its_roster` | Row under the mouse, pips, a price short of one thing, `Buy` lit and off, a roster card |
| R6 | `test_r6_the_map` | An area's name in its light, the diamond, tags, the foot |
| R7 | `test_r7_the_other_windows` | The tally's bars by class; the journal's and away story's line colours; orders; help's caps |
| R8 | none new | The suite, with each changed assert listed |
| R9 | none | The shots and the report |
| R10 | none | Zak reads the pages |

## Out of scope

- The frame of the screen: spec 178. The shared pieces: spec 177 (a need for a change there is a
  question for the lead).
- What any window says, its layout, size, keys, the font.
- Pictures (`pictures_*`, `hud_icons`, `resource_icons`): they keep their art.
- The world, `sim/`, `data/`.
- `TallyWindow.CLASS_BARS` and `OTHER_BAR`: the world's ability names read them
  (`game/effects/ability_effects.gd`), so they stay, unused by any window, until the palette is
  removed. A tooltip's kind stays on its own line (`ui_tip.gd` lays it out).

## Paths

- `game/ui/windows/` (every file but `window_text.gd`), `game/ui/ui_icon.gd`,
  `game/ui/font_specimen.gd`, `game/ui/picture_specimen.gd`
- `game/ui/frame/hero_frame_view.gd` (the two constants) and `game/ui/frame/ticker.gd` (its map of
  old names, and its picking out of a class's name, which may call the windows' one), as R7b says
- `game/hud/journal.gd`, `tally.gd`, `away_story.gd`, `side_path_tally.gd`, `side_path_words.gd`,
  `cache_reader.gd` (colours only)
- `tests/acceptance/test_179_the_windows_in_deepglow.gd`, and its `.uid`
- Any test that asserts an old colour of a window's content: that assert only
- `tests/acceptance/test_075_*`'s idle-screen test: an open hero window's body may draw once a
  step of `UiBar.step()`, as its bars are tubes (R7a)
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `tools/dev.py`, `tools/tests/` (the `harness` rule of 177 widened to this spec's `game/` Paths)
- `docs/style-bible.md`, `docs/wiki/heroes.html`, `docs/wiki/camp.html`, `docs/wiki/levels.html`

## Open questions

None.
