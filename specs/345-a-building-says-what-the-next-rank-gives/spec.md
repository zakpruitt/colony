# 345 — A building says what the next rank gives

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 326, 329
- **Pull request:** [#346](https://github.com/zakpruitt/colony/pull/346)

## Intent

Four of the Buildings tab's seven rows read `Damage and healing +0% > +2%`: what you have, an arrow,
what the next rank gives. Three do not. The Drill Yard asks 15,000 gold and five of every resource
beside the words `Benched heroes earn 0% of XP`, which reads as paying for nothing; Foragers says
`4 benched heroes: +32% resources` and Provisions `Away time kept: 10 hours`, and neither says what
buying changes. Provisions also writes `hours` where the rest of the Camp writes `h`. This spec gives
the three rows the arrow and the next value the others have.

## Requirements

- **R1. Now, an arrow, next.** Each of the three rows shows its value now, the arrow and its value
  after one more rank, the next value in `gold` while the rank can be paid for and `soft` while it
  cannot, as the other rows do; at its last rank, the value alone. With the numbers of `data/`:
  - Drill Yard at rank 0: `Benched heroes' XP 0% > 9%`.
  - Foragers at rank 4 with four benched: `4 benched: resources +32% > +40%` (`1 benched:` with
    one). With nobody benched it says `Nobody benched`, as today, with no arrow: a rank gives nothing
    until someone is.
  - Provisions at rank 1: `Away time kept 10 h > 12 h`.
  The next value is the value now with one more rank's `per_rank`, as the other rows work theirs out.
  If a line does not fit its column at 1280x720 or 960x540 its words may be shortened; the pull
  request says to what.
- **R2. Hours as the Camp writes them.** Wherever the Camp shows Provisions' hours as a number they
  read `10 h` and `+6 h`, not `10 hours` and `+6 hours`. The sentence in its tooltip, from
  `data/upgrades/provisions.tres`, keeps its word.
- **R3. Nothing else moves.** The four other rows, every price, the pips and the tooltips are as they
  are, and no row is taller. Older tests change only where they pin one of the three lines or an
  `hours`; the pull request lists each.

## Interfaces

Nothing in `sim/` changes.

## Acceptance

`tests/acceptance/test_345_a_building_says_what_the_next_rank_gives.gd`. R1 builds the Buildings tab
with the bench and the ranks above and reads each of the three rows: its line, its arrow and its next
value, the next value's colour with and without the gold, no arrow at the last rank, and `Nobody
benched` with an empty bench. R2 reads Provisions' row and `ShopRow.percent` for an away upgrade. R3
is the older tests (212, 226, 285, 326 among them). Screenshots of the Buildings tab at both sizes go
in the worktree's `.shots/` and the pull request names them.

## Out of scope

The Buildings tab scrolling in the small room (a row cannot be made shorter than its tallest price).
The auto-buy footer. What any rank costs or gives.

## Paths

`game/ui/windows/shop_row.gd`, `tests/`, `docs/`, `specs/345-a-building-says-what-the-next-rank-gives/`

## Open questions

None.
