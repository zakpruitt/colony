# 368 — The Camp shows what is live

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 336, 354, 356
- **Pull request:** [#368](https://github.com/zakpruitt/colony/pull/368)

## Intent

Two looks at the Camp, one as a new player and one 40 hours in, found the window spending its room
and its first glance on what cannot be acted on. In a new game Buildings, Works and Requests hold
nothing to do until a guardian falls, yet all six tabs look alike. At 960x540 Buildings and Requests
are 6 pixels wider than the other tabs, so the picture, `Collect all` and the close button shift as
tabs change. At 40 hours two `Mastered` buildings keep full rows while Deep Lore, still for sale, is
cut through its price; and from about 35 hours every upgrade is mastered, yet Upgrades is still the
tab the Camp opens on.

## Requirements

- **R1. A tab with nothing in it yet is faint.** While a tab's page holds only its line saying what
  will open it, the tab's picture and name are drawn in the faint colour a closed Works tile uses.
  It can still be clicked, and its tooltip is today's. The moment something on it can be seen it
  reads as the others.
- **R2. The window keeps its place.** At 960x540 and 1280x720 the window's rectangle, the picture,
  `Collect all` and the close button are in the same place on all six tabs, in a new game and with
  every tab full; the room a scroll bar takes is kept whether or not one shows. A page that fits
  shows no scroll bar and does not scroll.
- **R3. What is mastered steps aside.** On Upgrades and Buildings a mastered row comes after the
  rows still for sale, in its own order, and is drawn short: its name, `Mastered` and what it
  gives, on one line no taller than half a row. With two of seven buildings mastered at 960x540
  every row still for sale is whole without scrolling. A number key still buys the row it is
  printed on, and the rows still for sale keep today's order. No row moves while its tab shows:
  a row mastered by a purchase stays whole where it is, reading `Mastered`, and steps aside the
  next time the tab is shown (the Camp opened or the tab chosen), so a second click on the same
  spot never buys another upgrade.
- **R4. The Camp does not open on a finished tab.** Opened without being asked for a tab, the Camp
  shows the tab it would show today unless that tab is Upgrades or Buildings with every row
  mastered; then it shows the next tab along that still has something to buy. Heroes and Pets are
  still used when nothing is left to buy on them, and the Camp opens on them as today. A click that asks for a tab, a row or a
  work still goes there.
- **R5. A line goes with what it divides.** The hairline the window draws between the board and
  the trader on the Requests tab shows only while the trader's part is visible. (Spec 370 hides
  that part until the trader can come; today it always shows, so nothing on screen changes yet.)
- **R6. The wiki agrees** where it describes the tabs and a mastered row, and its Camp pictures are
  retaken if they show either.
- **R7. Nothing else moves.** What a row costs and does, the foot and its Auto-buy switch, and the
  tabs' badges are today's. The older tests of the Camp's shelves and tabs pass, changed only where
  they pin a row's place or height this spec changes; the pull request lists each.
  `python tools/dev.py perf --seconds=60` is run twice before and after and the `shop` step is no
  dearer.

## Interfaces

None in `sim/`.

## Acceptance

`tests/acceptance/test_368_the_camp_shows_what_is_live.gd`, each seen to fail first: R1 each of
the three tabs before and after it opens; R2 the rectangles on all six tabs in both rooms, new and
full; R3 the order and heights with none, two and all mastered, the rows for sale whole at 960x540,
and a number key; R4 the tab shown with upgrades left, with all mastered, and when a tab is asked
for; R5 the line with the trader's part shown and hidden by hand. Screenshots of Buildings at 40 hours and of the tab row in a new game, at 960x540 and
1280x720, go in the worktree's `.shots/` and the pull request names them (saves of a late game are
in `C:/Users/pruit/Desktop/dev/colony/.shots/review_late/`, of the first hours in
`.shots/review_camp5/`).

## Out of scope

How tall the camp's picture is at 960x540 (a question for Zak). The Heroes, Pets, Works and
Requests pages themselves.

## Paths

`game/ui/windows/shop_window.gd`, `game/ui/windows/shop_row.gd`, `game/ui/windows/camp/camp_tabs.gd`,
a new small class beside them if a mastered row needs one, `tests/`, `docs/`,
`specs/368-the-camp-shows-what-is-live/`

## Open questions

None.
