# 323 — Rules that hold wherever the party stands

- **Status:** provisional
- **Milestone:** Read back and made plain
- **Depends on:** 049, 093, 268, 271, 279, 297
- **Pull request:** —

## Intent

A read of the simulation found rules a player can bend by walking: gold prices that follow the party's
feet, and timers that a ten-second journey resets. It also found a save that forgets a defeat and a draught
that heals when poured over itself. None of it crashes; each undercuts a system that just landed.

## Requirements

- **R1. Gold is worth the same wherever the party stands.** A gold amount of the trader (what an offer
  wants, what it gives) and of a request (what handing it in pays) is its kills' worth at one stage: of the
  areas open, the last safe stage whose kills are worth the most. Moving the party between areas or stages
  changes no price and no pay. A request keeps the bonuses it has today (the gold upgrades, its own area's
  mastery), the trader his (the gold upgrades). Measured today with no upgrades, 8 firebrick cost 438 gold
  standing on Mossy Hollow 1 and 12,001 on Ember Deep 1: after this, one price in both places.
- **R2. An area remembers while the party is away.** Within a game that stays open, leaving an area and
  coming back finds each chamber as time left it: a beaten guardian stays away its 1,800 seconds, an opened
  cache its 600, and visits go on counting, so what a first visit rolled (a champion, a quest and its size)
  does not come round again. A loaded game still starts every chamber fresh, as today.
- **R3. A save made while the party is down remembers the defeat.** Loading a save made between a wipe and
  the revival plays on as the game left open would: the party is sent to its last safe stage, not straight
  back at what beat it.
- **R4. A draught poured over itself does not heal.** Pouring the draught that is already running leaves
  every hero's health what it was (held to its maximum), in a fight or out of one, for every draught.

## Interfaces

No command, event or saved field is added or changed: R1 and R3 are worked out from what a save already
holds. State hashes of runs that travel between areas move (R2): re-record them with the script
`docs/guides/simulation.md` names, and say in the pull request which moved. Hashes of runs that stay in one
area do not move.

## Acceptance

`tests/acceptance/test_323_rules_that_hold.gd`, one test for each requirement. R1 reads each price and pay
with the party in two areas and on two stages and asserts they are equal, and that a deeper safe stage
raises them. R2 beats a guardian and opens a cache, travels away and back inside their timers and finds both
still gone, then outside them and finds both back; and shows a load starts fresh. R3 saves while down, loads
and compares the target with the game left open. R4 pours each draught twice, mid-fight and at rest.

`docs/balance.md`'s baseline (`sim --travel --works`) is measured again and its rows updated. A milestone
that moves by more than 5%, or a pacing test that leaves its band, is reported in the pull request with the
numbers before and after, not hidden by a wider band.

## Out of scope

Saving chambers' records. Saving the wariness after a defeat. Any price's size. The saves' strictness about
content that has gone. Tidying duplicated rules (a later spec). `game/` but the two word files in Paths.

## Paths

`sim/`, `tools/godot/`, `game/ui/windows/trader/trade_words.gd`,
`game/ui/windows/board/request_words.gd` (only words that say where gold is counted from),
`game/ui/windows/board_tab.gd` (only what decides when a note's gold is worded again: it follows what the
gold follows), `game/dev/showcase_moments.gd` (only `_cut_to_area`: the showcase cuts to an area as a
load finds it, fresh), `tests/`,
`tools/tests/godot/` (only a recorded digest this spec moves, and how long a run is played where a
milestone it asserts comes later: the pull request gives the hours before and after), `docs/`, `specs/323-rules-that-hold-wherever-the-party-stands/`

## Open questions

None.
