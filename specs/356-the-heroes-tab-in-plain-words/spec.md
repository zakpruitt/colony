# 356 — The Heroes tab in plain words

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 336, 338, 346, 354
- **Pull request:** [#359](https://github.com/zakpruitt/colony/pull/359)

## Intent

Followed through a new game's first hours, the Heroes tab says four things a new player reads
wrongly. A hero at Camp offers `Send` beside `Swap in`, and only pressing it says that it means a
trip to gather. A swap asked for marks both cards `At the next Camp`, inside the window called
Camp, and neither card names the other hero. At ten minutes the heading `Ready to join` stands
over a Tinker who needs 800 gold and 30 old bones from an area two guardians away, under `No one
at Camp. Recruit below.` And from the first guardian on, the row of tabs ends in a dotted `Collect
all` that does nothing most of the time.

## Requirements

- **R1. The card says `Gather`.** A hero's button that opens the trips reads `Gather`, the word
  the camp's tile and the hero's own card use for it. The panel's rows keep `Send`.
- **R2. A waiting swap names who and when.** Each card of a swap that waits reads `Swaps with the
  Tinker at the next rest`, naming the other hero. At 960x540 with the longest class name it fits
  the card; if it does not, the lane uses `With the Tinker at the next rest` and says so.
- **R3. A heading that promises only what is there.** The heading over classes found and not yet
  recruited reads `Found`. `No one at Camp.` adds `Recruit below.` only while one of them can be
  paid for now.
- **R4. No button that does nothing.** The round's button at the end of the tabs (`Collect all`,
  `Send again`) is not shown while it would do nothing. The tabs do not move when it comes and
  goes.
- **R5. Missing gold is bright on a recruit's price too.** A recruit's price that is off for want
  of gold alone draws the gold's number in the lacking colour, as an upgrade's does since spec 354;
  its bar of gold saved stays.
- **R6. Nothing else moves.** The tests of 254, 267, 284, 319, 338 and 346 pass, changed only where
  they pin a word this spec changes or the colour of R5; the pull request lists each.

## Interfaces

None in `sim/`.

## Acceptance

`tests/acceptance/test_356_the_heroes_tab_in_plain_words.gd`, each seen to fail first: R1 the
card's word and the panel's; R2 both cards' words and their fit at 960x540 for every class; R3 the
heading, and the line with a class that can and cannot be paid for; R4 the button hidden with
nothing to collect and nobody to send, shown with a haul waiting, and the tabs' places the same in
both; R5 the gold's colour with gold alone short, with a resource short too, and with the price
payable. Screenshots of the tab with a swap waiting and at ten minutes into a new game, at both
sizes, go in the worktree's `.shots/` and the pull request names them (saves for these moments are
in `.shots/review_camp4/`, with `look.gd` to open one).

## Out of scope

When a swap is made (spec 351). Calling a swap off. A tag on the Heroes tab for a hero standing
idle.

## Paths

`game/ui/windows/roster_card.gd`, `game/ui/windows/roster_tab.gd`,
`game/ui/windows/camp/camp_round_button.gd`, `game/ui/windows/camp/camp_tabs.gd`,
`game/ui/windows/shop_window.gd` (only where the round's button is shown), `tests/`, `docs/`,
`specs/356-the-heroes-tab-in-plain-words/`

## Open questions

None.
