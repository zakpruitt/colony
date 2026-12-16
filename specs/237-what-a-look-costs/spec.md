# 237 — What a look costs

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Economy pass (cosmetics)
- **Depends on:** 229, 230 to 236, 244
- **Pull request:** [#242](https://github.com/zakpruitt/colony/pull/242)

## Intent

The cosmetics were priced by guess while the economy moved under them. They are the endgame's
gold sink, but a player should be able to want one early and get it. This spec prices every look
by hours of a player's income in the fitted economy (229), proves that the whole wardrobe outlasts
the upgrades, and closes the pass: the wiki, the pictures and the roadmap are made true.

## Requirements

- **R1. Priced by income.** Each cosmetic's price is set from the gold an hour the fitted series
  gives (229's command on 244's prices, the average of seeds 1 to 3), rounded to a readable number:

  | Kind | Worth |
  |---|---|
  | A class's first colourway | 1 hour of income at 10 h |
  | A class's second colourway | 2 hours of income at 40 h |
  | A hat | 1 hour of income at 20 h |
  | An ability skin | 2 hours of income at 60 h |
  | A character skin | 5 hours of income at 100 h |
  | Prism, Neon | 10 hours of income at 100 h |

  `docs/standards.md` keeps this table, so a new look is priced by its kind.
- **R2. The sink holds.** `sim` gains `--buy-looks`: gold left after `--buy-upgrades` has no
  upgrade rank to save for buys the cheapest look not owned. Gold beyond the next rank's whole price
  has no rank to save for while that rank waits on a resource: 244's last Colony ranks wait on
  resources for 10 to 15 hours at a time, and looks are what such hours are for. The series gains `looks` (owned) and
  the summary `wardrobe_full`. On seeds 1 to 3: the first look is bought with the upgrades still
  being bought if the player chooses to (the lane shows the cost in hours of delay to the next
  milestone of buying one first colourway at 10 h: under 1.5 h), and the whole wardrobe fills
  between 30 and 120 hours after the Colony's upgrades are maxed. If the gold of the late game
  makes that impossible at R1's prices, the lane changes the hours in R1's last three rows, in at
  most three rounds, and says so.
- **R3. Old saves load.** Looks owned stay owned; no gold is given back or taken.
- **R4. The sparks keep clear.** A row bought on the Looks page draws its burst's six sparks
  outside the row; they stand in a line over the heading above it. They are drawn inside the
  list's clip and clear of any word at rest in it, or left out there (`UiMoment`), with a test.
- **R6. One glowcap.** A count of one resource in words takes its singular wherever the game writes
  one ("Needs 1 more glowcap", "1 more old bone"); clay stays clay. (Added by the lead on
  2026-12-16: since 244 a Colony rank's first price is 1 of each.)
- **R5. The pass is written down.** The wiki's every page the pass touched is read against `data/`
  and corrected; its media are retaken (`python tools/wiki_media.py`) by the lead, once, after 240
  and 241 land, as both change what is on screen; `docs/balance.md` gains the
  price table with the income it stands on; `docs/design/plan.md`'s economy and cosmetics say what
  is built. `docs/deepglow-roadmap.md` gains the pass: what landed, what the lead decided for Zak
  to judge in play, and what is left over (the lead gives the list).

## Acceptance

`tests/acceptance/test_237_what_a_look_costs.gd`: R1 (every cosmetic's price is its kind's, read
from the data; first and second colourways told apart by order), R3, R4, R6.
`tools/tests/godot/test_237_buying_looks.py`: R2's flag and columns on a short run from a rich
start. The long runs' tables in the pull request and `docs/balance.md`.

## Out of scope

- New looks, a price in anything but gold, discounts, any power from a look; the upgrades' costs
  and incomes (229's).

## Paths

- `data/cosmetics/`, `tools/dev.py`, `tools/godot/run_sim.gd`, `sim_series.gd`, `tools/tests/`
- `game/ui/ui_moment.gd`, `game/ui/windows/hero_looks_page.gd`; for R6, every file under `game/` that
  calls `ResourceIcon.plural` or `ResourceIcon.title`, `game/hud/resource_icon.gd`, and the tests that pin its words, changed only that far
- `tests/acceptance/test_237_what_a_look_costs.gd`, `tests/support/`, and existing tests that pin
  a cosmetic's price, changed only that far and named in the pull request
- `docs/`

## Open questions

None.
