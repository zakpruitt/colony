# 346 — The Heroes tab promises what is there

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 319, 326, 338
- **Pull request:** [#347](https://github.com/zakpruitt/colony/pull/347)

## Intent

Three things on the Heroes tab still send a player looking for something that is not where the tab
says. A new game reads `No one at Camp. Recruit below.` over a `Ready to join` heading with nobody
under it. After `Swap out` the one instruction, `Choose who replaces the Knight`, is drawn under the
bench, out of sight in a small window, so the player sees buttons change and others go dead with no
word why. And a hero waiting to join is the last thing in the Camp priced in words (`Costs 300 gold ✓
and 40 glowcaps ✓`, with `(have 12)` when short) beside a separate `Recruit` button, where every other
purchase is a button that is its price.

## Requirements

- **R1. A recruit's price is the button.** A waiting class's card ends in the price button the other
  tabs use (`PriceButton`): the coin and its number, the resource's picture and its count, a part the
  party is short of shown as that button shows one (`12/40`). Pressing it recruits; it cannot be
  pressed while the price cannot be paid; its tooltip begins `Recruit the Ranger`. `Costs`, `and`, the
  two ticks, `(have 12)` and the `Recruit` button are gone. The name, the trade and `Joins at level
  40` with its mark stay.
- **R2. The instruction stands where the choice is.** While a swap is being chosen, its line
  (`Choose who replaces the Knight`, `Choose who the Ranger replaces`) is in the heading row of the
  group the player must choose from, to the right of `At Camp` or `Going down`, and is seen without
  scrolling at 1280x720 and 960x540 with four going down and four at Camp. It takes no row of its own. Where the
  tab is taller than its room (a class waiting to join in the small window) and the player has
  scrolled, starting a choice brings the heading's row with the instruction into view.
- **R3. Nothing promised that is not there.** With nobody at Camp and no class waiting to join, the
  tab says `No one at Camp.` and, under it, how many heroes are still out there (today's sentence);
  there is no `Ready to join` heading. `Recruit below.` is said only while a class waits.
- **R4. Four at Camp fit the small window.** At 960x540 with four going down, four at Camp and none
  waiting, the tab does not scroll and no button's border is cut. No card, portrait or button gets
  smaller for it; if that cannot be had by closing gaps, the lane leaves it and says by how many
  pixels it misses.
- **R5. Nothing else moves.** Sending, collecting, calling home and swapping work as they do. Older
  tests change only where they pin a word or a node this spec removes; the pull request lists each.

## Interfaces

Nothing in `sim/` changes. `RosterCard.recruit_button` becomes a `PriceButton`; the statics that
wrote the price in words go with their last caller.

## Acceptance

`tests/acceptance/test_346_the_heroes_tab_promises_what_is_there.gd`. R1 makes a class wait with the
party short of its resource, then holding it: the card's button is a `PriceButton` showing both parts,
off then on, a press recruits, and the card holds none of the removed words. R2 starts a swap each way
at both sizes and asserts the line is visible, inside the tab's room and in the heading's row. R3
reads a new game's tab, then one with a class waiting. R4 measures the tab's content against its room
at 960x540. R5 is the older tests (212, 254, 267, 319, 338 among them). Screenshots of a new game,
a swap being chosen and a class waiting, at both sizes, go in the worktree's `.shots/` and the pull
request names them.

## Out of scope

What a recruit costs. The cards of the heroes going down and at Camp. The sending panel. The tab's
count.

## Paths

`game/ui/windows/roster_tab.gd`, `game/ui/windows/roster_card.gd`, `game/ui/windows/price_button.gd`
(only if a recruit's price needs something the button cannot yet show), `tests/`, `docs/`,
`specs/346-the-heroes-tab-promises-what-is-there/`

## Open questions

None.
