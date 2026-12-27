# 374 — The Map and Orders say what happens

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 359, 365
- **Pull request:** [#380](https://github.com/zakpruitt/colony/pull/380)

## Intent

A player's look at the windows outside the Camp between the first and the tenth hour found the
Map and Orders laid out well and six of their lines saying something other than what happens.

On the Map a row's tooltip says `Click to choose Mossy Hollow, then Go to send the party.` and no
button reads Go: it reads `Set target: stage 4` or `Travel to Mossy Hollow 5`. `Stage 1 is level 6`
does not say whose level. The word beside the chosen stage at the foot is `Safe` for a stage that
looks easy, while `Safe 4` on the row and on the place panel is the stage a wipe comes back to.
`Mastery 1: +4% gold here` tells half: the area's own resource gains as much.

In Orders the Challenge card, ticked, reads `Fights them` while the party keeps away for 6:40
after a loss; a click on the ticked card sends it in at once, and nothing in the window says so.
`Takes every side path` promises a path whose gate nobody can open, which the card's own tooltip
denies.

## Requirements

- **R1. The Map's tooltip names what is there.** An open area's row says `Click to choose Mossy
  Hollow: the button below sends the party.`
- **R2. A level says whose.** A row reads `Monsters from level 6` where it read `Stage 1 is
  level 6`, shut or open.
- **R3. `Safe` is one thing on the Map.** The word at the foot for a stage that looks easy is
  `Easy`; `Within reach` and `Dangerous` are today's, and so are the row's `Safe 4, furthest 5`
  and the tooltip that gives the levels.
- **R4. Mastery says all it gives.** The row reads `Mastery 3: +12% found here` and, before the
  first rank, `Mastery 0: next +4% found here`, in the tooltip's own words (`Each rank adds 4% to
  the gold and clay found here`): the bonus is on gold and the area's resource from kills, quests,
  caches and requests alike. It fits the row at 960x540 at rank 10; the lane drops `here` from
  the line before the first rank if that one does not fit. The tooltip is today's.
- **R5. Challenge says when the party is waiting.** While the party keeps from a guardian that
  beat it and the order is Challenge, the card's line reads `Waiting after a loss: click to go
  now` and its tooltip says the party goes back by itself, or at once on a click. The lane
  shortens the line if it does not fit the card at 960x540, keeping its sense. At any other time
  the card is today's, and so is what a click does.
- **R6. A side path is promised only if it can be taken.** The card reads `Takes those it can
  open` where it read `Takes every side path`.
- **R7. The wiki agrees** where it quotes these.
- **R8. Nothing else moves.** The older tests of the Map and of Orders pass, changed only where
  they pin a word this spec changes; the pull request lists each.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_374_the_map_and_orders_say_what_happens.gd`, each seen to fail first: R1
the tooltip of an open row; R2 an open row and a shut one; R3 the foot's word for a stage of each
kind; R4 the row at rank 0, 1 and 10, inside its room at 960x540; R5 the card and its tooltip
before a loss, while the party keeps away, and after a click on it; R6 the card. Screenshots of
the Map and of Orders during the wait after a first defeat, at 960x540 and 1280x720, go in the
worktree's `.shots/` and the pull request names them (a reviewer's scenes and saves are in
`C:/Users/pruit/Desktop/dev/colony/.shots/review_windows/`).

## Out of scope

The `Travel` tag on a row. The words `Safe` and `Stable` on the place panel. What mastery gives.
How long the party keeps away.

## Paths

`game/ui/windows/area_map_window.gd`, `game/ui/windows/area_map_row.gd`,
`game/ui/windows/orders_panel.gd`, `tests/`, `docs/`,
`specs/374-the-map-and-orders-say-what-happens/`

## Open questions

None.
