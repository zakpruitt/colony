# 354 — A price shows what will be paid

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 326, 345, 353
- **Pull request:** [#355](https://github.com/zakpruitt/colony/pull/355)

## Intent

A new game was played forward to eight hours and the Camp opened at each step, as a player who has
never seen it. The price button was the first thing to mislead. At ten minutes Sharp Blades asks
for old bones, which the player has never seen: the button shows a bone, `5` and a pair of arrows,
and pressing it takes 20 glowcaps. Only the tooltip says so. On Buildings a rank asks one of each
resource, and with clay alone in the purse Rampart's button shows four pictures, three with arrows,
for a purchase that takes 13 clay. The player in that run went from 153 glowcaps to none in five
minutes without being shown, and found the Ranger at `0/40` after.

On the same buttons gold that is missing is drawn dim while a swapped part beside it is the
brightest thing there, so the eye goes to the part that is not the problem; on the Heroes tab
missing gold is bright. This spec makes a button say what pressing it takes, and makes "missing is
bright, held is quiet" the one rule.

## Requirements

- **R1. A price a swap covers shows what will be paid.** While the party can pay a rank's resources
  only through the swap, the button's parts are what `Upgrades.payment` says will leave the purse:
  each resource paid and its amount, in the purse's order, drawn as a part that is held. Sharp
  Blades asking 5 old bones with none held reads glowcap `20`; Rampart asking one of each with clay
  alone held reads clay `13`. The swap's arrows go, with what only they needed.
- **R2. A price that cannot be paid reads as today.** Short even with the swap, the parts are what
  is asked, and each one short says what is held of it (`0/5`). A price held outright reads as today.
- **R3. The tooltip keeps the reason.** It still says what is traded for what, in today's words.
- **R4. Missing is bright, held is quiet.** On a button that is off for want of gold alone, the
  gold's number is drawn as it is when a resource is short too, in the lacking colour; the bar of
  gold saved stays. Parts that are held are quiet, as today.
- **R5. It is worded when it changes.** The button's parts are built again when the payment would
  read differently and not otherwise. `python tools/dev.py perf` with the Camp open is run before
  and after, twice each, and the pull request gives the step's numbers.
- **R6. A button is as tall as its parts.** One line of parts where the payment fits one, as the
  button already does for a price of one resource.
- **R7. Nothing else moves.** A recruit's price, a draught's and a great work's read as today. The
  tests of 326, 338, 340, 345, 346 and 347 pass, changed only where they pin the arrows or a
  covered part; the pull request lists each.

## Interfaces

`PricePart.State.COVERED` goes if nothing draws it any longer, and `PricePart.state_of` loses the
argument that only chose it; its callers follow, one line each.

## Acceptance

`tests/acceptance/test_354_a_price_shows_what_will_be_paid.gd`, each seen to fail first: R1 for an
upgrade asking one resource and for a building asking each, with the amounts above, and that no
arrows are drawn; R2 for a price short even with the swap and for one held outright; R3 the
tooltip's words; R4 the gold's colour with gold alone short, and with a resource short too; R6 the
button's height for Rampart with clay alone held. Screenshots of Upgrades at ten minutes and of
Buildings with one resource held, at 1280x720 and 960x540, go in the worktree's `.shots/` and the
pull request names them (the reviewer's saves are in `.shots/review_camp4/`, with `look.gd` to
open one).

## Out of scope

Whether a swap should ever spend without asking, and its rate. The height of a row. The Trade
Post's own row.

## Paths

`game/ui/windows/price_button.gd`, `game/ui/windows/price_part.gd`, `game/ui/windows/shop_row.gd`,
`game/ui/windows/price_words.gd`, the callers of `PricePart.state_of` (one line each, named in the
pull request), `tests/`, `docs/`, `specs/354-a-price-shows-what-will-be-paid/`

## Open questions

None.
