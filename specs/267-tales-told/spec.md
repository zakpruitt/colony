# 267 — Tales told

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 254, 259, 264, 265
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

Spec 264 gave trips a knack, finds and tales in the simulation, and none of it is seen. After this the
player sees who is good where before sending, reads how a trip went when its hero is back, and feels a
find as a find. Nothing the game counts changes.

## Requirements

- **R1. The knack, where a hero is sent.** In the trip panel (`Send the Ranger to gather`) the button of
  an area the hero's class has a knack for carries a small gold star before its icon, and the panel says
  once, under the area buttons, in `soft`: `The Ranger has a knack for Mossy Hollow: a quarter more.`
  With another area chosen the line reads the same (it names the knack, not the choice). Each trip's
  `about 18 glowcaps` counts the knack for the chosen area. A class with no knack has no star and no
  line.
- **R2. The chance of a find.** Each trip's row ends with its chance, in `faint`: `finds 1 in 5`, `finds 1
  in 3`, `finds 1 in 2` (the nearest `1 in n` to `TripDef.find_chance`; a chance of 0 shows nothing).
- **R3. Back with a tale.** A hero back with a haul reads on its card, as today, `Back with 18 clay`,
  and with a find `Back with 18 clay and a lost purse` (the find's name, lower-cased; a windfall's extra
  is in the count, so it reads `Back with 27 clay, a windfall`). The `Collect` button's tip is the tale,
  the hero named (`The Ranger sang the clay hounds to sleep and dug in peace.`), then on its own line
  what collecting gives: `18 clay`, `18 clay and 240 gold`, `18 clay and 4 firebrick`.
- **R4. The camp says it.** In the camp scene a hero back with a haul says its tale in a speech bubble
  over its head (the game's bubble, on the UI layer, clipped with the scene and moving with the pan), for
  5 seconds: once as the Camp opens with it back, and at once if it comes back while the Camp is open.
  One bubble shows at a time; a second hero's waits its turn. The sack's and the figure's tip say the
  tale under what they say today. A trip with no tale says nothing.
- **R5. Collected.** Collecting writes one journal line: the tale, then what was given (`The Ranger
  found the old shaft flooded and filled a sack at its edge. +18 clay`, with a find `+18 clay, +240
  gold`); with no tale, `The Ranger is back: +18 clay`. A find's gold glints at the purse as gold
  arriving does, and a find marks the card with the gain's light for a moment (`UiMoment`), as a buy
  does a row.
- **R6. The away report.** For each trip that ended while away with a find, one line after the count of
  heroes back: `The Ranger found a lost purse in Mossy Hollow.` (at most three; more are told as `and 2
  more finds.`).
- **R7. Cost.** The Heroes tab and the scene word a tale only when what they show changes; a still Camp
  with a hero back and its bubble gone draws nothing, as on `dev`.

## Interfaces

None other work relies on. The tale's `{hero}` is filled with `the` and the class's name, a capital at
a sentence's start; the one function that does it is shared by the card, the bubble, the journal and the
report.

## Acceptance

`tests/acceptance/test_267_tales_told.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_knack` | The star on the knack area's button and on no other; the line for the Ranger and none for a class made with no knack; the row's amount with and without the knack area chosen |
| R2 | `test_r2_the_chance` | The three rows' words from the data's chances; a chance of 0 shows nothing |
| R3 | `test_r3_back_with_a_tale` | The card's line and the Collect tip for no find and for each of the three finds |
| R4 | `test_r4_the_camp_says_it` | A bubble with the tale over the hero's seat on opening, gone after 5 s, not said again on a refresh; two back say theirs in turn; one coming back while open speaks at once; at a pan the bubble stands over the figure; no tale, no bubble |
| R5 | `test_r5_collected` | The journal's line for a tale with and without a find and for no tale; the moment on the card |
| R6 | `test_r6_the_away_report` | One find, three, and five (three lines and `and 2 more finds.`) |
| R7 | `test_r7_cost` | 60 frames of an open Camp with a hero back after its bubble: nothing worded, no node made |

For Zak's playtest: whether the tales read as the camp's voice, and whether a bubble on opening is a
welcome or a nag.

## Out of scope

New finds or tales (data, in 264's folders), any number of the simulation, the hero window, sounds, a
log of old tales, bubbles for anything else (the next spec makes the camp talk).

## Paths

- `game/ui/windows/roster_tab.gd`, `game/ui/windows/roster_card.gd`, `game/ui/windows/camp/` (the trip
  panel, the scene's bubble as a class of its own, the marks' tips)
- `game/hud/journal.gd`, `game/hud/away_story.gd`, `game/save/away_replay.gd`, `game/save/away_report.gd`
  (the finds carried from the replay to the story)
- `sim/party/trip_rules.gd` (new) and `sim/party/gathering.gd`, only so the two rules the words need are
  asked of the simulation and not copied: `TripRules.salvaged(works) -> StringName` (the material salvage
  gives now, empty for none) and `TripRules.collected(haul, find, amount) -> int` (what collecting gives
  of the area's resource), both static, both what `Gathering` itself calls. No number and no public
  method of `Gathering` changes; `test_264` passes unedited. The card's Collect tip is worded again when
  the salvaged material changes.
- `game/ui/speech_bubble.gd`, `game/ui/speech_bubbles.gd` only to let a bubble stand in a window
- `tests/acceptance/test_267_tales_told.gd`; `test_254_gathering_on_screen.gd`,
  `test_259_something_is_waiting.gd` and `test_031_away_report.gd` where a line they pin gains a find or
  a tale; `tests/support/`
- `assets/sprites/ui/` and `assets/style/deepglow.txt` with `tools/tests/test_121_deepglow_sheets.py` only
  if the star needs a new picture
- `game/dev/showcase*.gd`, `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.
