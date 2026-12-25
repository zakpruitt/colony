# 319 — The Heroes tab tells the truth

- **Status:** landed, provisional
- **Milestone:** The Camp, plain to read
- **Depends on:** 254, 264, 267, 276
- **Pull request:** [#320](https://github.com/zakpruitt/colony/pull/320)

## Intent

A read of the Camp's code found three places where the Heroes tab and the scene over it mislead: two cards
that cannot celebrate at once, a haul told two ways, and a button that leads nowhere.

## Requirements

- **R1. Two cards can swell at once.** When two heroes' cards have their moment in the same frame (two
  hauls with a find collected by `Collect all`; two swaps landing at one rest), both play whole, and Godot
  reports no error ("already connected", a failed disconnect). `UiMoment.burst` may be called for any number
  of controls in one container; nobody needs a holder of their own for it.
- **R2. The scene and the card say the same haul.** The words under a hero back from a trip in the scene,
  and that hero's tip there, name what collecting will pay, a windfall included: the number its card shows
  and the simulation pays.
- **R3. A swap is offered only where it can happen.** `Swap out` on a hero going down is on only while some
  hero at Camp could take its place: not on a trip, not back with a haul to collect, not already waiting to
  swap. `Swap in` is on only while some hero going down is not already waiting to swap. Off, the button's
  tip says why in a short plain sentence. Pressing a button that is on always leaves at least one card to
  choose.

## Interfaces

- `UiMoment.burst`'s signature is unchanged. `docs/guides/ui.md`'s warning about two bursts in one container
  goes, with the reason it was there.

## Acceptance

`tests/acceptance/test_319_the_heroes_tab_tells_the_truth.gd`, one test for each requirement. R1 collects two
finds in one frame and asserts both cards moved and nothing was pushed to the error log, and does the same
for two swaps. R2 compares the scene's words with the card's for a haul with a windfall and one without. R3
covers five heroes with the benched one waiting, the benched one on a trip, and all four going down waiting.

## Out of scope

Cancelling a swap once asked for. The "new" marks of the Pets tab and the trader. How time is worded. Any
layout of the Heroes tab. `game/ui/windows/shop_window.gd` and the tab row (spec 318 is changing them).

## Paths

`game/ui/windows/roster_tab.gd`, `game/ui/windows/roster_card.gd`, `game/ui/windows/camp/camp_scene.gd`,
`game/ui/windows/camp/trip_tale.gd`, `game/ui/ui_moment.gd`, `tests/`, `docs/`,
`specs/319-the-heroes-tab-tells-the-truth/`

## Open questions

None.
