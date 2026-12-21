# 266 — The apothecary, and a Works tab for many works

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 255, 256, 257, 258, 259
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

The camp has one workshop, and it opens with the last area, about eleven hours in; glowcaps and old
bones have no late use. After this a second workshop, the apothecary, opens with the Old Crypt (about two
hours in) and brews glowcaps and old bones into tonics, so every area's resource is worked at camp and
the works begin early. The Works tab, built for the kiln alone, becomes a tab for any number of works:
a row to choose one, and under it that work's own panel. What tonics are spent on (draughts for the
party, a second great work) comes in the specs after; here they gather in the store.

## Requirements

- **R1. The apothecary and tonics, as data.** `data/materials/tonic.tres` (`Tonic`, plural `tonics`) and
  `data/workshops/apothecary.tres`, every number tunable data. `Works` runs it as it runs the kiln, with
  no change to `sim/party/`.

  | | |
  |---|---|
  | Opened by | The Old Crypt (`old_crypt`) |
  | A batch | 40 glowcaps + 40 old bones > 6 tonics |
  | Levels | Apothecary, Drying rack, Herbalist, Cellar |
  | Gold | 3,000, 40,000, 250,000, 900,000 |
  | Batches held | 1, 2, 2, 4 |
  | Game minutes a batch | 180, 180, 135, 135 |
  | Finish at | 25, 100, 400 batches |

- **R2. A workshop's own words.** `WorkshopDef` gains `working`, `worked` and `works`, the three words
  for what it does to a batch: the kiln's are `Firing`, `fired` and `Fires`, the apothecary's `Brewing`,
  `brewed` and `Brews`. `validate()` refuses an empty one. Wherever the game words a batch it uses
  them: `Brewing a batch, done in 0:48`, `Batches brewed: 12`, `Brews one batch at a time`, `The
  apothecary brewed 3 batches: 18 tonics.` Every kiln line reads as it does today.
- **R3. A row to choose a work.** Under the tab buttons the Works tab has one row of quiet buttons, a
  button a work, workshops first in `Content.workshop_ids()` order and then great works in
  `Content.great_work_ids()` order: `Apothecary`, `Kiln`, `The Beacon`. The chosen one is underlined as
  the open tab is. A workshop whose area is not open is `faint` and still chosen by a click; a great
  work shows only once it can be seen today (the Beacon: once the kiln is built). A work that waits (R6)
  carries the gold tag a tab's button does, with 1. The tab opens on the first work that waits, else the
  work it last showed, else the first workshop whose area is open, else the first.
- **R4. A workshop's panel.** The chosen workshop shows what the tab shows for the kiln today, from its
  own def: the two columns, heading and level, the recipe with icons and the amounts short, the time a
  batch takes, the state, `Queue a batch` and why it is off (`Build the apothecary first`, `The
  apothecary is full`, `Needs 28 more glowcaps`), a row a level with its tick or price, the store (`In
  store: 18 tonics`) and the batches made. Before its area is open, its name in `faint` and `Opens with
  the Old Crypt` (worded as today's `Opens with Ember Deep`). A batch done flashes the store's line and a
  level built rolls the level's name, for the workshop showing only. Buttons ask `Works.queue` and
  `Works.build` for the workshop showing.
- **R5. A great work's panel.** The chosen great work shows what stands under the kiln today (heading,
  stages built, a row a stage, the line under them), alone in the tab, so nothing scrolls in the small
  room. Its line counts batches of the workshop whose `output` is its material (`27 more batches.`), and
  says `Ready to build.` as today.
- **R6. What waits, for every work.** The Camp button's tag, the Works tab's tag and `WorksTab.waiting`
  count every built workshop standing idle that could take a batch, and every great work's payable
  stage, as today for one. The away report tells each workshop that made something in its own words, in
  content order (`The apothecary brewed 3 batches: 18 tonics.` then `The kiln fired 2 batches: 20
  firebrick.`) and, in gold, each one idle with a batch payable (`The apothecary stands idle.`).
- **R7. The scene's clicks choose.** Clicking the kiln in the camp scene opens the Works tab on the
  kiln; clicking the Beacon opens it on the Beacon. The apothecary does not stand in the scene yet (a
  later spec draws it).
- **R8. Cost.** While the Works tab shows and nothing it shows changes, it words nothing (`worded`
  stays), as today; a work not showing is not worded at all.

## Interfaces

```gdscript
# sim/defs/workshop_def.gd
@export var working: String   # "Firing"
@export var worked: String    # "fired"
@export var works: String     # "Fires"

# game/ui/windows/works_tab.gd
## The works the row offers, in its order: workshop ids, then great work ids.
func works_offered() -> Array[StringName]
## The work showing.
func chosen() -> StringName
## Shows [param work_id]'s panel; nothing for one not offered.
func choose(work_id: StringName) -> void
## The row's buttons, as works_offered() has them.
var work_buttons: Array[UiButton]
static func waiting(works: Works, idle: Array[StringName], payable: Array[StringName]) -> void  # as today
```

The tab is 720 lines of 1000 today with one workshop in it. A workshop's panel and a great work's panel
are each a class of their own under `game/ui/windows/works/` (`docs/guides/caps.md`); `WorksTab` keeps the
row and which panel shows. The members tests read on `WorksTab` today (`queue_button`, `level_rows`,
`stage_rows`, `store_label` and the rest) move to the panel that owns them; the tests follow.

## Acceptance

`tests/acceptance/test_266_the_apothecary.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_apothecary` | The def's numbers; it validates; built, queued and stepped 180 game minutes it holds 6 tonics and the party 40 fewer glowcaps and old bones; it cannot be built before the Old Crypt opens |
| R2 | `test_r2_its_own_words` | The state, the count and the away line in each workshop's words; a def with an empty word does not validate |
| R3 | `test_r3_a_row_to_choose` | The three buttons in order with the Beacon's absent until the kiln is built; the underline moves with a click; a closed area's is faint; the tag on a work that waits and none on one that does not; which work the tab opens on in each of the four cases |
| R4 | `test_r4_a_workshops_panel` | With the apothecary chosen: every part of the panel from its def, the three reasons, a queue by click steps the right workshop and leaves the kiln as it was; a kiln batch done while the apothecary shows flashes nothing |
| R5 | `test_r5_a_great_works_panel` | The Beacon alone: its rows, its button raises a stage, the batches in its line are the kiln's; the tab's content is no taller than the small room's tab |
| R6 | `test_r6_what_waits` | Two idle payable workshops and a payable stage count 3 on the Camp button and the Works tab; the away report's lines in order and in gold as said |
| R7 | `test_r7_the_scenes_clicks` | A click on the kiln's box and on the Beacon's box each show the Works tab with that work chosen |
| R8 | `test_r8_cost` | 60 frames with nothing changing word nothing; a batch queued in the work not showing words nothing |

The tests of 256, 258 and 259 keep every assert they make, moved to the panel that now holds what they
read and with the work chosen first where the Beacon no longer stands under the kiln.

## Out of scope

Anything tonics buy. The apothecary in the camp scene, its keeper, its finish. The `sim` tool's player
(`WorksPlayer` plays the kiln alone until the round's balance spec) and `docs/balance.md`. Keys for the
row. A third workshop. Any change to the kiln's or the Beacon's numbers.

## Paths

- `data/workshops/apothecary.tres`, `data/materials/tonic.tres` (new), `data/workshops/kiln.tres` (its three
  words), `sim/defs/workshop_def.gd` (the three words and their check, nothing else in `sim/`)
- `game/ui/windows/works_tab.gd`, `game/ui/windows/works/` (new), `game/ui/windows/shop_window.gd`,
  `game/hud/away_story.gd`, `game/save/away_replay.gd`, `game/save/away_report.gd` (its batch counts kept by workshop), `game/dev/camp_preview.gd`, `game/dev/showcase*.gd`
- `game/ui/windows/camp/camp_kiln.gd` and `camp_beacon.gd` only for the words they borrow from `WorksTab`
  and what their click says (spec 265's lane is changing these two files' placing at the same time:
  touch nothing else in them, and rebase on it if it lands first)
- `tests/acceptance/test_266_the_apothecary.gd`; `test_255_the_kiln.gd`, `test_256_the_works_tab.gd`,
  `test_257_the_beacon.gd`, `test_258_the_beacon_at_camp.gd`, `test_259_something_is_waiting.gd`,
  `test_260_the_works_in_balance.gd`, `test_261_the_kiln_and_its_potter.gd` and
  `test_031_away_report.gd` where they count workshops or materials or read a member that
  moved; `tests/support/` if a fixture builds the tab
- `tools/tests/` only for a test that counts `data/workshops` or `data/materials`
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
