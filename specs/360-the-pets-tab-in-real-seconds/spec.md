# 360 — The Pets tab in real seconds

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 239, 240, 329
- **Pull request:** [#356](https://github.com/zakpruitt/colony/pull/356)

## Intent

A close read of pets found their rules sound: no pet found twice in eight long games, a fight
keeps the pet it began with, and nine ten-hour runs with a pet against none moved gold by -1.9% to
+2.0%, inside the 5% the wiki promises. The Pets tab's words are wrong in three places. Its times
are the simulation's seconds while every other time on screen is real: Gloop reads `every 8 s` and
comes every 5.3, its slow reads `4 s` and lasts 2.7; Singe reads `3 s, every 6 s` and is 2 and 4.
`Take along` says `in nobody's place` while it sends another pet back. And a pet not yet found says
`Something small lives in Mossy Hollow` even once the party hunts there, with how to get it only
in a tooltip.

## Requirements

- **R1. A pet's times are real seconds.** Every time in a pet's line goes through `GamePace.real`,
  as an ability's does: `Slows a monster 50% for 2.7 s, every 5.3 s`; `Heals a hero 8% of its
  health, every 5.3 s`.
- **R2. A burn or a mend is said as its whole.** A status that pays by the second reads as what it
  pays in all and how long that takes: `Burns for 180% of a hero's damage over 2 s, every 4 s`.
  The lane proves the 180% in a staged fight before writing it; if the burn pays something else,
  the words follow what it pays and the pull request says so.
- **R3. `Take along` names whom it replaces.** With another pet going down, the button's tip reads
  `Take Wick down with the party, in place of Gloop.` With none going, `Take Wick down with the
  party.`
- **R4. A pet not found says how it is found, once the party can.** While its area is closed the
  row keeps `Something small lives in Mossy Hollow`. Once the area is open it reads `A rare drop in
  Mossy Hollow`; the tooltip keeps which monsters and how rarely.
- **R5. The wiki agrees.** `docs/wiki/monsters.html` gives the pets' times in real seconds, its
  example line as the tab now reads, and `Q` from Upgrades as going to Requests, the last tab, not
  to Pets.
- **R6. Nothing else moves.** No rule changes and no number in `data/`. The tests of 239, 240, 241,
  277 and 284 pass, changed only where they pin a word this spec changes; the pull request lists
  each.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_360_the_pets_tab_in_real_seconds.gd`, each seen to fail first: R1 each
pet's line at today's data, and a line that follows a changed `every`; R2 Singe's line beside the
damage a staged burn pays; R3 the tip with another pet going and with none; R4 the row's words
with the area closed and open, and the tooltip. A screenshot of the tab with all three found, and
one with none found and Mossy Hollow open, at 960x540 and 1280x720, go in the worktree's `.shots/`
and the pull request names them.

## Out of scope

`Slows a monster 50%`: only the wait between strikes grows by half, not the wind-up, so a monster
strikes about a quarter less often. Abilities word slows and haste the same way, and whether the
words or the rule should change is one question for Zak. The foot's `3 of 3 found`, its bar and
its tick. A pet's "new" mark across a load.

## Paths

`game/ui/windows/pet_row.gd`, `game/ui/windows/pets_tab.gd`, `tests/`, `docs/`,
`specs/360-the-pets-tab-in-real-seconds/`

## Open questions

None.
