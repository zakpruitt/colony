# 326 — A price you can read

- **Status:** landed, provisional
- **Milestone:** The Camp, plain to read
- **Depends on:** 017, 052, 065, 212, 225, 285
- **Pull request:** [#326](https://github.com/zakpruitt/colony/pull/326)

## Intent

Zak said of the Buildings' prices that "gold + 9 of each" was not clear. Today a price reads
`21,970 + 8` and four small icons; a resource the party lacks is a thin underline under its icon; and the
line that says what the building does is replaced by `Needs 6 more of three resources` or
`Trades 30 clay for three`. This spec shows a price as its parts, each with its own number, the short ones
plain to see, and lets the row go on saying what the upgrade does.

## Requirements

- **R1. A price is its parts.** On an upgrade's or a building's buy button the gold stands on the first
  line (the coin and the amount, as today). A price that asks resources has a second line: each resource it
  asks, as that resource's icon and the amount asked, in the order the purse shows them. No `+ N` stands
  before a run of icons. A price in gold alone is one line, as today.
- **R2. What is short is seen where it is short.** A part the party holds enough of is in the button's own
  colour. A part it lacks shows what is held of what is asked (`3/8`) and is told apart by more than colour
  (docs/style-bible.md: gold alone says act on this). Gold short keeps today's thin line of gold saved
  under the price where that line shows today; where it does not (a resource is short too), the gold's
  amount is drawn as a lacking part's is, so nothing short in a price looks held. No underline marks a
  short icon.
- **R7. A long price may fold.** Four parts that do not fit one line stand two and two, in columns, on a
  third line; the button grows in height inside its row and never in width. An amount from 1,000 is told
  in thousands (`1.3k`), what is asked rounded up and what is held rounded down, so a price never reads
  cheaper nor a purse fuller than it is; the tooltip has the whole numbers.
- **R3. The row always says what it does.** The line under an upgrade's name is what the upgrade does
  (`Experience +12% > +16%`) whatever the party holds. The words `Needs … more …` and `Trades … for …` no
  longer take its place.
- **R4. A swap is told at the price.** When the Trade Post's swap would pay for what is lacking, the button
  is on as today, the parts the swap covers are told apart from parts held and parts lacking, and the
  button's tooltip says the trade whole, with every number: `Trades 30 clay for 5 glowcaps, 5 old bones
  and 5 embers.` With the swap not enough, the tooltip says what is still lacking, each resource by name
  and number.
- **R5. Nothing is reworded to fit.** No sentence of a row is tried in shorter wordings against a width:
  the builders that do it, and the result they share between all rows, go. Every price of the game fits
  its button at 1280x720 and at 960x540: seven-digit gold alone, five-digit gold over four parts of two
  digits each, and four parts all short (`3/12` four times).
- **R6. Still frames cost nothing, and buying is as it was.** A frame in which nothing changed words
  nothing, lays nothing out and redraws no row. A click, a number key and auto-buy buy what they bought,
  for the same price, and the row's step, flash and milestone play as today.

## Interfaces

`ShopRow.WIDTH`, `ShopRow.HEIGHT`, `ShopRow.BUTTON_WIDE`, `STEP_SECONDS`, `ROLL`, `is_milestone`,
`milestone_headline` and `milestone_line` keep their names and values: `ShopWindow`, `PetRow` and the Works
panels read them, and other lanes are changing those files now. `PriceButton` keeps working unchanged for a
price in gold alone (`WorkshopPanel` makes one for each level) and keeps `saved_pixels`.

## Acceptance

`tests/acceptance/test_326_a_price_you_can_read.gd`, one test for each requirement, R1, R2 and R5 at both
sizes. R2 and R4 each have a party that holds everything, one short of one resource, one short of three
with a swap that covers them, and one the swap does not cover. Tests of 017, 052, 065, 212, 225 and 285
that pin the old price words or the need line move with this; the pull request lists them. For Zak's
playtest: whether a price now reads at a look.

## Out of scope

Any price or number of the game. The Trade Post's rule. The pips, the picture and the key cap of a row.
Recruiting's price, the Works panels, the trader's cards. `game/ui/windows/shop_window.gd` (spec 318 is
changing it): a row keeps its size.

## Paths

`game/ui/windows/shop_row.gd`, `game/ui/windows/price_button.gd`, `game/ui/windows/shop_pips.gd`, new
files beside them under `game/ui/windows/`, `tests/`, `docs/`, `specs/326-a-price-you-can-read/`

## Open questions

None.
