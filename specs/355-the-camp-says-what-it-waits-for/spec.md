# 355 — The Camp says what it waits for

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 324, 341, 347, 353, 354
- **Pull request:** [#360](https://github.com/zakpruitt/colony/pull/360)

## Intent

Followed through a new game's first eight hours, the Camp four times leaves a player waiting
without saying for what.

The apothecary, just built, stands `Idle` and says `needs 16 more glowcaps`, not where glowcaps
come from; the party left Mossy Hollow long ago. The frame's goal then reads `Apothecary: Drying
rack 150,000 gold` to a player holding 149, because the goal picks the largest share held and 149
of 150,000 beats 0 of 12 tonics. From about six hours every note on the board asked for Mossy
Hollow while the party was in the Old Crypt: bars at `0/1`, `1/2` and `98/120` that will not move,
under a line of story. And a great work's panel promises a drifting leaf or a wider torch, and
never that beginning one is what brings the trader; only the Requests tab says that.

## Requirements

- **R1. A workshop short of an input says where it comes from.** `needs 16 more glowcaps, from
  Mossy Hollow`; an input a workshop makes names that workshop. The row fits at 1280x720 and at
  960x540 for every workshop and input; if one does not, the lane reports the widths.
- **R2. The frame's goal for the Camp points at something in reach.** What can be paid for now
  still comes first, then a workshop not yet built. After those comes a great work not yet begun
  whose maker is built, and only then the rest by today's order (the largest share paid), so such
  a great work comes before a built workshop's next level that cannot be paid for yet. Between two
  such great works, and in every other case, the order is today's.
- **R3. A request for another area says where the party is.** While the party is not in the area a
  note names, its line of story is replaced by `The party is in the Old Crypt.` (the area it is
  in); the story returns when the party does. A note that names no area reads as today.
- **R4. A great work's panel says what beginning one brings.** While no great work is begun, each
  great work's panel says `A trader comes to the Camp once a great work is begun.` where its line
  about batches stands, after that line when both show.
- **R5. Missing gold is bright on a workshop's price too.** A workshop's level price that is off
  for want of gold draws the gold's number in the lacking colour, as an upgrade's does
  (`PriceButton.show_gold_lacking`); its bar of gold saved stays.
- **R6. Nothing else moves.** The tests of 258, 281, 285, 324, 339, 341 and 347 pass, changed only
  where they pin a line this spec rewords or the colour of R5; the pull request lists each.

## Interfaces

None in `sim/`.

## Acceptance

`tests/acceptance/test_355_the_camp_says_what_it_waits_for.gd`, each seen to fail first: R1 for a
resource input and its area's name; R2 with the apothecary built, 149 gold and no tonics (the goal
is the Elder Tree's first stage), and with a great work begun (the order is today's); R3 with the
party in and out of a note's area; R4 before and after a great work is begun; R5 the gold's
colour on a workshop's level price with gold short and with it held. Screenshots of the
idle apothecary, the board with the party elsewhere and an unbegun great work, at both sizes, go in
the worktree's `.shots/` and the pull request names them (saves for these moments are in
`.shots/review_camp4/`, with `look.gd` to open one).

## Out of scope

How often the board asks for another area. Marks on a tab that has just come alive. What a lock
names before its area is open.

## Paths

`game/ui/windows/works/workshop_rows.gd`, `game/ui/windows/works/workshop_panel.gd` (R5 only),
`game/ui/windows/works/great_work_panel.gd`,
`game/hud/camp_goal.gd`, `game/ui/windows/board/board_note.gd`, `game/ui/windows/board_tab.gd`
(R3 only: the party's area handed to a note, and a note worded again when the party moves),
`game/ui/windows/board/request_words.gd`, `tests/`, `docs/`,
`specs/355-the-camp-says-what-it-waits-for/`

## Open questions

None.
