# 178 — The frame of the screen in Deepglow

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 062, 063, 177
- **Pull request:** —

## Intent

Spec 177 gave the UI its colours, panels, buttons and bars. The pieces that frame the screen still
choose their own colours from the old palette, and say states with them: orange for fighting,
green for resting and for healthy, red for down and for danger, cyan for safe and for experience.
All four are class colours now. This spec restyles every piece of the frame as the mock-up has it
(`specs/177-the-ui-theme-in-deepglow/mock/ui-mock.html`, "The screen" and the pieces "Hero frames",
"Bars", "The purse and prices", "The stage list"): a hero's frame is its class's colour, gold is
what you gain or can act on, and a state is said in words, brightness and blinking.

Zak asked for a first pass he will iterate on: where the mock-up is silent, choose, and say what
you chose.

## Requirements

- **R1. No state colours.** No piece of the frame gives a colour a meaning but these: a class's
  colour is that hero's; an area's light is that area's guardian's; `gold` is gain or something to
  act on; `bone`, `soft` and `faint` are louder and quieter. Fighting, resting, down, recovering,
  safe, reachable and dangerous are told by words the frame already shows, by `bone` against
  `soft` or `faint`, and by blinking (two steps, between full and 35%, as `UiBadge` pulses).
  No file in this spec's Paths names `Palette` or passes an old colour name.
- **R2. A hero's frame is its class's.** The name is the class's colour, bold. The health bar's
  fill is the class's colour (a `UiBar` tube, spec 177) at any health; at or under the health the
  frame calls low today, the bar and the level text blink. The experience bar is the thin `bone`
  line. The portrait's box is `mid` with a border of the class's colour at 45% over `edge`. The
  level is `soft`; a level just gained, or points to spend, is `gold`. The chosen hero's frame
  (its window open) has a border of the class's colour in place of `edge`. A downed hero's frame
  is grey: name, border and bar `faint`, its word `Down` in `bone`; `Recovering` likewise with the
  bar filling in `soft`. Status icons keep their pictures.
- **R3. The place panel, the countdown and the catch-up bar.** The area's name and words are
  `soft`, the stage number `bone` and large as now, the target `bone`; `Auto on` is a lit button
  (spec 177). The line of what the party is doing is `soft` whatever it is; `Safe N` is `soft`
  and steps up in `gold`. The countdown's and the catch-up's bars are `gold` tubes; `Stable` is
  `bone`.
- **R4. Goals.** A goal's sentence is `bone`, its detail `soft`, a price you can pay `gold`. Its
  bar is a `gold` tube for a goal of reaching, the thin `bone` line for one of learning, as the
  mock-up's two goals are. A goal met shows its tick in `gold` and its sentence in `gold` until it
  leaves. The arrow of a goal to act on is `gold` and blinks.
- **R5. The purse.** Gold is `gold`; each resource's count is `bone` with its icon carrying the
  colour; a resource you have none of is `faint`. The speed is `soft`. A bump is `gold_hot`.
- **R6. The stage list.** A held stage has a `bone` rung, 2 pixels; one not held a `faint` rung, 1
  pixel. The party is a `gold` diamond; the target a `gold` outline. A stage the party can reach
  has its number in `bone`, others `soft`; a dangerous one is marked with a `bone` tick before its
  number that blinks, in place of red. A guardian's name is `soft`, `bone` on a dangerous stage.
  Strikes, progress and marks that were green, cyan or red take `bone`, `soft` or `gold` by the
  rule of R1; the lane lists each in the pull request.
- **R7. The boss bar.** The guardian's name is `bone`; its bar is a tube in its area's light
  (`UiColours.of_area`), taller as now; a hit flashes it `white`. Its portrait keeps its picture.
- **R8. The ticker, the button bar, the defeat note, milestones and area news.** Panels are
  spec 177's. Text is `bone`, quieter text `soft`; what was yellow for gain is `gold`; the name of
  a hero in a line is its class's colour; nothing is red, green, orange or cyan. A marker on a
  button is spec 177's `UiBadge`.
- **R8a. What 177's shots showed.** A piece that draws a bar with `UiBar.draw_bar` (a hero's
  frame, the countdown, a goal, the boss bar) redraws as `UiBar.step()` changes, so its bands
  slide, and only while it is seen and its bar is neither empty nor hidden. A number drawn over a
  bar (a hero's health) has no bands under it: the bands are left out across the number's width,
  or the number has a 1-pixel `fill` outline, whichever reads better in a shot; say which. A
  hero's face when hit flashes `white` at the strength it flashed red, not a red box. The speech
  bubble is `fill` with an `edge` border and `bone` text, its own box (a panel's stylebox is not a
  `StyleBoxFlat`). The marker on a bar button must read over the button's icon at both steps of
  its pulse: if its dim step does not, the lane raises it as a question for spec 177's piece.
- **R9. Nothing moves, nothing costs.** No piece's size or place changes (tests 059, 06x, 068
  pass unedited at both rooms). Blinking redraws a piece only as its step changes. A test that
  asserts an old colour of a frame piece is changed to the new one, that assert only, each listed.
- **R10. Seen.** The lane shoots, at both rooms: a fight with a hero low and one down; a rest;
  a guardian fight with the boss bar; the stage list with held, reachable and dangerous stages;
  a goal met and a goal to act on. It crops each 3x under `.shots/178/`, looks, and says what
  reads well and what does not: above all whether a hero in trouble and a dangerous stage are
  still seen at a glance without red.
- **R11. The documents follow.** `docs/style-bible.md`'s "The UI in Deepglow" gains the frame's
  rules; `docs/wiki/loop.html`, `heroes.html` and `levels.html` where they describe a colour of
  the frame ("turns red", "the green bar").

## Interfaces

None added. `HeroFrameView`'s health colours by share of health (`green`, `yellow`, `red`) go;
what read them (tests, the hero window) asks the class's colour.

## Acceptance

In `tests/acceptance/test_178_the_frame_of_the_screen_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_no_state_colours` | No `Palette` and no old colour name in the Paths' `game/` files (read from source); through a fight, a rest and a wipe every colour a frame piece draws or sets is a UI colour, a class's or the area's |
| R2 | `test_r2_a_heros_frame_is_its_classs` | Name, bar, box and border for each class; low blinks; chosen has the class's border; down and recovering are grey |
| R3 | `test_r3_the_place_panel_and_countdown` | The colours fighting, resting and walking; `Safe N` stepping in gold; the bars |
| R4 | `test_r4_goals` | Sentence, detail, price, the two bars, a goal met, the arrow's blink |
| R5 | `test_r5_the_purse` | Gold, a resource held, a resource at none, the bump |
| R6 | `test_r6_the_stage_list` | Rungs, the diamond, the target, numbers, the blinking tick on a dangerous stage |
| R7 | `test_r7_the_boss_bar` | The bar in each area's light; the flash |
| R8 | `test_r8_the_rest_of_the_frame` | The ticker's, note's and news' colours; a hero's name in its class's colour |
| R9 | none new | The suite, with each changed assert listed |
| R10 | none | The shots and the report |
| R11 | none | Zak reads the pages |

## Out of scope

- The windows' contents: spec 179. The shared pieces: spec 177 (a need for a change there is a
  question for the lead).
- What any piece says, where it sits, its size, the font, keys.
- Icons' pictures (`hud_icons`, `resource_icons`, portraits, status icons).
- The world, `sim/`, `data/`.

## Paths

- `game/ui/frame/` (every file), `game/hud/hud.gd`, `hud_frame.gd`, `goals.gd` (colours only),
  `depth_ladder.gd`, `stage_risk.gd`, `place_text.gd`, `area_news.gd`, `defeat_note.gd`,
  `monster_thumb.gd`, `party_levels.gd`, `status_icons.gd` (colours only), `resource_icon.gd`
- `game/ui/ui_button_bar.gd`, `game/ui/ui_moment.gd`, `game/ui/speech_bubble.gd`,
  `game/ui/speech_bubbles.gd` (colours only)
- `tests/acceptance/test_178_the_frame_of_the_screen_in_deepglow.gd`, and its `.uid`
- Any test that asserts an old colour of a frame piece: that assert only
- `tests/acceptance/test_075`'s idle-screen test: a hero's frame may draw once a step of the bars'
  clock (R8a); anything else drawing on an idle screen still fails
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `tools/dev.py`, `tools/tests/` (the `harness` rule of 177 widened to this spec's `game/` Paths)
- `docs/style-bible.md`, `docs/wiki/loop.html`, `docs/wiki/heroes.html`, `docs/wiki/levels.html`

## Open questions

None.
