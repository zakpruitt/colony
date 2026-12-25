# 340 — A draught says it once

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 256, 270, 326, 329
- **Pull request:** [#339](https://github.com/zakpruitt/colony/pull/339)

## Intent

The draughts' panel says `Needs 12 more tonics` under each of its four draughts, beside a button that
says `12 tonics`. The tonics a player holds, the one number the page turns on, are in a footer in the
far corner. With nothing poured, a long empty bar sits beside `None poured`. And a warning about
pouring a second draught shows before a first is poured. This spec says each thing once, where the eye
is.

## Requirements

- **R1. Your tonics are in the heading.** Beside `Draughts` stand the tonic's picture and the number in
  store, drawn as a workshop's `In store` row draws them. The footer's `In store: …` is gone.
- **R2. A price is a price.** A draught's button shows the tonic's picture and its price as the Camp's
  other prices do: one that can be paid shows what is asked, one that cannot shows what is held of it
  (`3/12`) in the tone a price lacking takes. It uses the piece prices are drawn with (`PricePart`),
  not a second look: how one part is drawn (its picture, then its number, in the tone its state takes)
  is one function that `PriceButton` and the draughts' button both call. The line `Needs 12 more
  tonics` under each draught is gone; the button's tooltip says what is missing.
- **R3. No bar with nothing running.** With none poured the heading says `None poured` and draws no
  bar. With one running, its bar and words are as today.
- **R4. The warning comes when it applies.** `Pouring another ends the one running.` shows only while a
  draught runs.
- **R5. Nothing else moves.** What a draught does and how long it lasts read as today, and nothing is
  cut at 1280x720 or 960x540. The tests of 256, 270 and 277 change only where they pin a word or a node
  this spec removes; the pull request lists each.

## Interfaces

Nothing in `sim/` changes. If `PricePart` cannot say a material without a change outside the Paths,
the lane stops and reports what it needs.

## Acceptance

`tests/acceptance/test_340_a_draught_says_it_once.gd`. R1 asserts the heading holds the picture and
the store's number, moving as tonics are brewed and poured, and that no footer says it. R2 asserts each
button's words with the store at 0, 3 and 12, that no `Needs` line stands under a draught, and the
tooltip's words when short. R3 asserts no bar is shown with none poured and one is with one running. R4
asserts the warning is hidden, shown and hidden again across a pour and its end. The pull request shows
the panel with none poured and short, with tonics to pour, and with one running, at both sizes.

## Out of scope

What a draught costs, does or lasts. The length written once for all four (they are separate facts in
the data). The great works' panels.

## Paths

`game/ui/windows/works/draughts_panel.gd`, `game/ui/windows/works/draught_words.gd`,
`game/ui/windows/price_button.gd`, `game/ui/windows/price_part.gd`, `tests/`, `docs/`,
`specs/340-a-draught-says-it-once/`

## Open questions

None.
