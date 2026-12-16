# 243 — Big numbers that read

- **Status:** landed on dev (2026-12-16)
- **Milestone:** The overnight run
- **Depends on:** 229
- **Pull request:** [#238](https://github.com/zakpruitt/colony/pull/238)

## Intent

The fitted economy runs to level 100 and to prices in the millions, and three places on the UI still
read as if it stopped early: the hero window writes its XP as a run of bare digits, the Colony's shop
rows have words for a resource price of three figures only (which held 229 to prices under 1,000, so
embers pile up unspent), and a journal long enough to scroll cuts a row in half. After this the late
game's numbers read at a glance, and 244 may set a Colony price past 999.

## Requirements

- **R1. XP in thousands.** The hero window's XP line groups its digits as its health does:
  "1,204,512 / 2,352,996, 1,148,484 to level 100". At 960x540 and 1280x720 the longest line a hero can
  show (every level from 1 to 99, with no XP into the level and one short of the next) lies clear of
  what stands beside it.
- **R2. A Colony price past 999.** The line under a Colony row (`ShopRow.needs_of_each`,
  `swap_of_each`) and its button's price stay whole, never cut by `fit_needs` and never past the
  button, for each resource price up to 99,999 and each gold price up to 999 million, at both rooms.
  A count below 1,000 reads as today. From 1,000 the line and the button may shorten it
  (`UiFormat.short_count`: "34.9k"); the row's card (its tip) always gives the whole number. A shortened
  count of what a party is short of is rounded up, so bringing what the line says is always enough.
  Where a swap's line is still too long with its counts shortened, it leaves out who pays ("Short 12.4k
  old bones: pays 37.0k"); the card names each payer and its whole count.
- **R3. The journal cuts no row.** When the journal scrolls, its view is a whole number of rows tall,
  and each turn of the mouse wheel leaves a whole row at the top edge and at the foot, at the list's
  ends too. Dragging its bar is free, and
  a touchpad's small steps add up to a row rather than each moving the list a full turn. It is never taller than it may be today, nor shorter by a row
  or more. A journal that fits without scrolling is as it is.

## Acceptance

`tests/acceptance/test_243_big_numbers_that_read.gd`:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_xp_in_thousands` | the words at levels 1, 24 and 99; at the cap as today; the line's ink clear of its neighbours at both rooms |
| R2 | `test_r2_a_colony_price_past_999` | 226's R6 walk over every choice of short resources, at 999, 1,000, 12,345 and 99,999 each, and the same with each single other resource paying alone; the button's ink inside it; the card's whole numbers |
| R3 | `test_r3_the_journal_cuts_no_row` | fifty entries at both rooms: the rows at both edges after each wheel turn from the top to the end and back; a three-entry journal as before |

To look at: the hero window of a level-90 hero, a Colony page at prices of four and five figures, and a
full journal, each at both rooms.

## Out of scope

- Any price, XP or other number the simulation holds (244). The Camp shelf's one-resource line.
  Other scrolling lists (the help, the Looks page).

## Paths

- `game/ui/windows/hero_readout.gd`, `hero_window.gd`, `shop_row.gd`, `journal_view.gd`,
  `game/ui/ui_format.gd`
- `tests/acceptance/test_243_big_numbers_that_read.gd`, `tests/support/`
- Existing tests that pin the XP line's bare digits (`test_026`, `test_044`, `test_060`, `test_211`) or
  the journal's height, changed only that far and named in the pull request
- `docs/wiki/`

## Open questions

None.
