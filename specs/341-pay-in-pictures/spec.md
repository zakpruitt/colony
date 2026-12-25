# 341 — Pay in pictures

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 326, 329
- **Pull request:** [#340](https://github.com/zakpruitt/colony/pull/340)

## Intent

On the Requests tab a note writes its pay as a sentence, `Pays 9,937 gold and 3 tonics`, where every
price in the Camp is a picture and a number. Under it the trader's card says `You have 29, 61 short`,
a sum left to the player, where the note above draws a bar. This spec draws both the way their
neighbours are drawn.

## Requirements

- **R1. Pay is drawn.** A request's note says `Pays`, then the coin and the gold, then the material's
  picture and its count, as a price's parts are drawn. The Journal's and the away report's lines about
  a request stay sentences.
- **R2. A trade shows how far.** Under an offer stands a thin bar and what is held of what is asked,
  `29 / 90`, drawn as a request's progress is on its note; the bar is full when the offer can be paid.
  `You have 29, 61 short` and `You have 120` are gone. An offer already taken reads as today.
- **R3. Nothing else moves.** Nothing is cut at 1280x720 or 960x540, with the longest pay and the
  largest counts the data can give. Tests that pin the removed words change only there; the pull
  request lists each.

## Interfaces

Nothing in `sim/` changes.

## Acceptance

`tests/acceptance/test_341_pay_in_pictures.gd`. R1 asserts a note's pay row holds the coin, the gold's
number, the material's picture and its count for a request with a material and for one without, and
that the Journal's line is still a sentence. R2 asserts the bar's fill and the words with the purse at
none, some, exactly and more than what is asked, and a taken offer's words. R3 measures the widest
case in both rooms. The pull request shows the tab at both sizes.

## Out of scope

What a request pays or a trader offers. The trader's heading and its bar. `x / y` beside `x of y`
elsewhere in the Camp.

## Paths

`game/ui/windows/board/`, `game/ui/windows/trader/trade_card.gd`,
`game/ui/windows/trader/trade_words.gd`, `tests/`, `docs/`, `specs/341-pay-in-pictures/`

## Open questions

None.
