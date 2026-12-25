# 369 — The Heroes tab leads to who can join

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 346, 351, 356, 364
- **Pull request:** [#372](https://github.com/zakpruitt/colony/pull/372)

## Intent

Three hours into a new game the Heroes tab wears a `1`. Opening it at 960x540 removes the number
and shows a greyed Bard nobody can pay for; the Ranger the number counted is below the fold, because
heroes found are listed in the order of their classes. A new player takes the badge for a mistake.
And at eight hours the Bard on the bench has 17 talent points to spend and the Tinker 21, told only
in a tooltip, where a hero going down wears a gold tag on its frame.

## Requirements

- **R1. Who can join comes first.** Under `Found`, heroes whose price can be paid now come before
  those it cannot, each group in today's order. The order is taken as the tab is shown and holds
  while it shows: gold that comes in moves no card under a pointer about to click, and a hero who
  becomes payable leads the next time the tab is shown. A card's own words and button follow the
  purse at once, as today.
- **R2. The badge's hero is in view.** When the Heroes tab is opened while a found hero can be paid
  for, that hero's card is whole in view at 960x540 without scrolling by hand. With nobody on the
  bench `Found` stands above `At Camp`; the lane may also scroll to the card where the party and
  the bench leave no room.
- **R3. A benched hero's points show on its card.** A hero at Camp with talent or paragon points to
  spend wears the gold tag a frame wears, with the same count; with none it wears nothing. The
  card's tooltip gives the level, and the points only when there are some.
- **R4. A swap says when it is made.** A card whose swap waits reads `Swaps with the Knight after
  the next fight` where it read `at the next rest`: by spec 351 the party camps for a waiting swap
  after its next won fight, and one is made too as a beaten party stands up or as the party sets
  out for another area.
- **R5. The wiki agrees** where it describes the Heroes tab.
- **R6. Nothing else moves.** The older tests of the Heroes tab pass, changed only where they pin
  an order or a tooltip this spec changes; the pull request lists each.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_369_the_heroes_tab_leads_to_who_can_join.gd`, each seen to fail first: R1
two heroes found, the later one payable; R2 the payable card's rectangle inside the page's view at
960x540 with an empty bench and with a full one; R3 a benched hero with points, with none, and the
tooltip of each; R4 the card's words while a swap waits. Screenshots at three and at eight hours, at 960x540 and 1280x720, go in the
worktree's `.shots/` and the pull request names them (a reviewer's scenes and saves are in
`C:/Users/pruit/Desktop/dev/colony/.shots/review_camp5/`).

## Out of scope

What a hero costs. Glowcaps running out for the Ranger once the party has moved on (a question for
Zak).

## Paths

`game/ui/windows/roster_tab.gd`, `game/ui/windows/roster_card.gd`, `tests/`, `docs/`,
`specs/369-the-heroes-tab-leads-to-who-can-join/`

## Open questions

None.
