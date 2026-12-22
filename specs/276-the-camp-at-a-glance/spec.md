# 276 — The camp at a glance

- **Status:** landed, provisional
- **Milestone:** Camp, second round
- **Depends on:** 251, 254, 256, 258, 266, 267, 270, 272, 273
- **Pull request:** [#275](https://github.com/zakpruitt/colony/pull/275)

## Intent

Zak, 2026-12-22: "massively iterate on the UI for the camp feature, feel free to totally redesign it, also feel
free to add features, I want progress bars, it's a major feature of the game". The camp runs up to seven things
at once, and today each is a line of plain text one or two clicks deep. After this, one look at the Camp says
what runs, how far along it is and what waits for the player, and one click goes there or deals with it.
View only: nothing in `sim/` or `data/` changes, and neither does the save.

## Requirements

- **R1. The strip.** Between the scene and the tabs, on every tab, stands a row of six tiles: Kiln, Apothecary,
  Draught, Beacon, Gathering, Board. Each has its name, one short value and a bar: the batch in hand and the
  trip soonest home fill up, the draught running drains, the Beacon shows its material against the next stage's
  price, the board its request furthest along. What cannot be used yet reads `Locked`, in faint, with no bar.
- **R2. A tile that waits is gold.** An idle workshop that could take a batch, a level 1 that could be built, a
  draught that could be poured, a stage that could be raised, a hero back and a request done each light their
  tile. Clicking any tile shows its tab, on its work, and brings its place in the camp into view.
- **R3. One button for the round.** At the strip's end, `Collect all` collects every hero back and hands in every
  request done. It spends nothing. With nothing to collect and heroes at camp whose trip was collected since the
  game was opened, it reads `Send again` and sends each on the trip it last came back from. Else it is off.
  A second press in one tick asks nothing.
- **R4. Bars in the camp.** In the scene a bar stands at the foot of each workshop making a batch, of the Beacon
  until its last stage, and of each pennant, with the time left (or the material held) under the first two.
- **R5. The workshop's panel.** A bar for the batch in hand; a slot for each batch the workshop could ever hold,
  told apart as in hand, waiting, empty and not yet built; `Queue N` beside `Queue a batch`, which fills the
  queue as far as the room and the party's resources allow, shown only for two or more; and a thin bar to the
  next mark of use.
- **R6. The other panels.** The Draughts panel shows a bar draining while one runs, the Beacon's a bar to the next
  stage, a gathering hero's card one along its bottom, and a request's bar has a track that can be seen.
- **R7. The camp's rank.** At the scene's top left (at the right it hid the Beacon's lamp in the small room) stand the camp's rank, one of eight names from Campfire to
  Colony, and a bar to the next. It counts what stands in the camp: each upgrade's look (1 to 3), each workshop's
  level and marks, each great work's stage, each recruit, each pet and each trophy. It gives nothing.
- **R8. A still frame stays cheap.** A bar is drawn again only when it moves by a pixel and words change only when
  they read otherwise; with the Camp closed none of this does any work.

## Acceptance

`tests/acceptance/test_276_the_camp_at_a_glance.gd`

| Requirement | Test |
|---|---|
| R1 | `test_r1_the_strip_says_how_far_each_thing_is` |
| R2 | `test_r2_a_tile_that_waits_is_gold_and_goes_there` |
| R3 | `test_r3_one_button_collects_and_sends_again` |
| R4 | `test_r4_bars_stand_in_the_camp` |
| R5 | `test_r5_the_workshop_shows_its_queue` |
| R6 | `test_r6_every_other_wait_has_a_bar` |
| R7 | `test_r7_the_camp_has_a_rank` |
| R8 | `test_r8_a_still_frame_costs_nothing` |

For Zak's playtest: whether the strip reads at a glance, whether the rank should ever give something, and
whether `Send again` takes too much out of checking in.

## Out of scope

Rewards for a rank, remembering a trip across a restart, workshops that queue by themselves, new art, any number
in `data/`.

## Paths

- `game/ui/windows/shop_window.gd`, `game/ui/windows/roster_tab.gd`, `game/ui/windows/roster_card.gd`
- `game/ui/windows/camp/`, `game/ui/windows/works/`, `game/ui/windows/board/board_note.gd`, `game/ui/ui_bar.gd`
- `docs/wiki/camp.html`, `docs/guides/ui.md`, `docs/architecture.md`, `specs/`
- `tests/acceptance/test_276_the_camp_at_a_glance.gd`, and older tests that pin a layout this replaces

## Open questions

None.
