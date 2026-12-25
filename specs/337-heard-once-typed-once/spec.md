# 337 — Heard once, typed once

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 064, 096, 335
- **Pull request:** [#338](https://github.com/zakpruitt/colony/pull/338)

## Intent

A read of the windows outside the Camp found a few things done twice. A paragon point spent is heard
by the frame and by the hero windows, and its flash is handed through four functions to reach one
cell. The health a party rests below (80, 60 and 40%) is typed nine times in the Orders panel, tied to
the rule in the simulation by nothing. "Has this hero earned every talent point" is written out in
three places. This spec leaves one of each. A player sees no difference.

## Requirements

- **R1. A paragon point is heard once.** `HeroWindows` hears the point spent and starts the cell's
  flash where it bursts the cell today. The frame no longer listens for it on the hero windows'
  behalf, and the forwards that only pass the flash along (`HeroWindows.flash_paragon`,
  `HeroAbilitiesTab.flash_paragon`, `TalentPoints.flash_paragon`) are gone. The flash starts exactly
  when it starts today: for a point spent in play, not for one replayed while the game catches up.
- **R2. The rest's share of health is read, not typed.** Every percentage the Orders panel shows for
  Cautious, Steady and Bold comes from `PartyOrders.rest_below`. The words around the numbers are
  today's, on the card, over the row and in the tooltip.
- **R3. One place asks whether every talent point is earned.** `TalentPoints` and `HeroAbilitiesTab`
  ask one function, where three expressions say it today.
- **R4. Nothing nothing calls.** `ParagonCell.stop_flash` and `ParagonCell.rank_label` (a second name
  for `total_label`) go, and `HeroWindows.frame_tip` loses the hero it takes and ignores. Each is
  searched for in `game/`, `tools/` and `tests/` first; one with a caller in `game/` stays and the
  pull request says so.
- **R5. Nothing on screen changes.** The tests of 064, 096, 179, 210, 211, 216 and 218 pass, changed only
  where they call a name this spec removes; the pull request lists each.

## Interfaces

No command or event changes. `TalentRules` in `sim/` is another lane's and is not touched: the one
function of R3 lives in `game/` and calls it as today.

## Acceptance

`tests/acceptance/test_337_heard_once_typed_once.gd`: R1 counts the flashes a point starts (one, in
play; none while catching up) and shows the frame no longer listens for the kind if nothing else of
its uses it. R2 changes nothing a test can see unless the rule moves: the test reads each shown
percentage and compares it with `PartyOrders.rest_below`, in all three places. R3 and R4 are read from
the code by the reviewer. This spec changes nothing the game does: the older tests named in R5 are run
on the unchanged code first and seen to pass.

## Out of scope

Orders' words: a choice is explained on its card, over its row and in its tooltip in nearly the same
sentence, and which of the three to keep is Zak's. The talent rules' ignored class argument in `sim/`.
The map's copy of the mastery formula (it needs a function in `sim/`). The Tally's label lookups.

## Paths

`game/ui/windows/orders_panel.gd`, `game/hud/hud.gd` (only what listens for a paragon point),
`game/ui/windows/hero_windows.gd`, `game/ui/windows/talent_points.gd`,
`game/ui/windows/paragon_cell.gd`, `game/ui/windows/hero_abilities_tab.gd`, `tests/`, `docs/`,
`specs/337-heard-once-typed-once/`

## Open questions

None.
