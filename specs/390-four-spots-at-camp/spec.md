# 390 — Four spots at camp

- **Status:** draft
- **Milestone:** Four roles, one hero each
- **Depends on:** 389
- **Pull request:** —

## Intent

With four roles and two heroes for each, choosing who goes down is one question asked four times: this one or that
one. Today the game lets any hero replace any other, and the Heroes tab asks for it in two steps over up to eight cards
in three groups that change places. This spec gives each role its spot, in the rules and on screen: four rows that never
move, two heroes to a row, and one click that swaps them.

## Requirements

- **R1. One hero for each role goes down.** `roster.swap(bench_id)` asks for a hero at camp to go down in its role's
  spot, in place of the hero there. It is made when a swap is made today (`SwapCamp`). Asked again while it waits, it
  changes nothing. No other change of the four can be asked for, and the four always stand tank, damage, support,
  healer.
- **R2. A save holds one hero for each role.** A saved four that is not one of each, in that order, is refused with a
  problem that names `heroes`. A waiting swap is saved as the class coming down; one that can no longer be asked for is
  dropped on loading, as today. The save's version stays 14.
- **R3. The Heroes tab is four rows,** `Tank`, `Damage`, `Support` and `Healer`, always in that order and place. A row
  is the role's name, the hero going down and, beside it, the other hero of that role, under the headings `Going down`
  and `At Camp`. Gold coming in, a find, a recruit and a hero sent out move nothing; a swap made trades the two cards of
  its row.
- **R4. What stands beside the hero going down:**
  - a hero at camp: its card as today (portrait, name, points tag, level or trip, `Gather`, `Call home` or `Collect`);
  - a hero found and not yet recruited: portrait, name, `Joins at level 12`, its artifact's picture and its price, the
    button that recruits it, with what is short shown as today;
  - a hero not found: `Not found yet. Its artifact lies in a cache down a side path.` and nothing that says who it is;
  - nothing at all where the game has only one hero of the role, as it has for the tank until the second one is made.
- **R5. One click swaps.** `Swap` stands between two heroes who can trade places now, and nowhere else: not beside a
  hero out gathering, back with a haul, not recruited or already asked down. A press asks for the swap. Until it is made
  the card at camp says `Goes down after the next fight` where its level was, and the row has no button.
- **R6. Sending a hero.** `Gather` opens the trip panel under its row, and the other three rows step aside while it is
  open. `Send`, `Cancel`, `Esc` and leaving the tab close it and bring them back.
- **R7. It always fits.** In the small room (960x540) and the large one (1280x720) the tab does not scroll in any
  state: every hero at camp, every one out with the longest words, every one back, every one waiting to be recruited, a
  panel open. The four rows are one height, whatever they hold. A trip is one line: `In the Old Crypt, back in 10 h 59
  min`.
- **R8. The measuring player follows.** With `--rotate`, a hero at camp below the level cap goes down once the hero in
  its spot is at the cap; the others are left alone.

## Interfaces

```gdscript
# sim/party/roster.gd
func swap(bench_id: int) -> void
## The heroes at camp asked down and not yet gone, by id, in the order asked.
func waiting() -> Array[int]
func swap_waits(hero_id: int) -> bool   # as today: the one coming and the one going

# The save: plans.swaps is a list of class ids, the class coming down.
```

`HERO_FIELDED` is as today: its source came in, its target left.

What only the two-step swap and the moving groups needed goes, from `RosterTab`, `RosterCard` and `ShopWindow`: a
chosen card and its line, `Swap in`, `Swap out` and `Choose`, the tips that say why a swap is off, the `Found` group with
its order and its scroll to who can be paid for, the gaps that close, and the count of heroes still out there.
`roster_tab.gd` is 853 lines today and ends under 500.

## Acceptance

In `tests/acceptance/test_390_four_spots_at_camp.gd` unless said.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_hero_goes_down_in_its_own_spot` | each role's second hero asked down replaces that role's hero and no other; asked twice, it goes once; an id going down, unknown, out on a trip or back uncollected asks for nothing; all four at once, in any order, stand in the roles' order |
| R2 | `test_r2_a_save_holds_one_of_each` | two of a role, a role missing and the four out of order are each refused, naming `heroes`; a waiting swap comes back from a save; one for a hero already down is dropped |
| R3 | `test_r3_four_rows_that_stay` | every row's place is the same with nobody found, after a find, a recruit, a send, a return and gold; a swap trades two cards |
| R4 | `test_r4_who_stands_beside` | each state's words and buttons; the line for one not found names no class; the tank's side is empty |
| R5 | `test_r5_one_click_swaps` | the button only where it can happen; one press asks, the card says so, no button is left; it is made at the next camp |
| R6 | `test_r6_sending_from_a_row` | the panel under its row, the other three hidden, and back however it closes |
| R7 | `test_r7_it_never_scrolls` | both rooms, each state listed in R7, the rows' heights |
| R8 | `tools/tests/runs/test_sim_saves.py` | the capped go up role by role |

For Zak's playtest: whether the four rows read at a glance.

## Notes for the lane

- These older requirements end here, and their tests follow the rows or go: the groups and the two clicks (`test_114`
  R2 and R3), why a swap is off (`test_319` R3), the instruction and its place (`test_346` R2 to R4), whom a swap is
  with and the headings (`test_356` R2 and R3), who can join first and the scroll (`test_369` R1, R2 and R4). What they
  hold of prices, points, tales, trips and moments stays.
- A test that needs an arbitrary four sets `Party.heroes` itself (`stand_in`), as the rule is the roster's and the
  save's, not the battle's. One that saves such a four picks heroes of four roles instead.
- `ColonyTest.class_parties()` gives parties of one hero for each role that between them hold every class.
- The Heroes tab hears the simulation through the listener it has; add none (`test_198`'s `ORDER`).

## Out of scope

The second tank; prices and find chances; what a hero at camp earns; the look of a card beyond what a row needs; taking
back a swap already asked for.

## Paths

- `sim/party/roster.gd`, `sim/roster_save.gd`, `sim/plans_save.gd`
- `game/ui/windows/roster_tab.gd`, `roster_card.gd`, `shop_window.gd`, `game/ui/windows/camp/`, `game/dev/`
- `tools/godot/run_player.gd`, `tools/godot/wiki_scene.gd`
- `tests/`, `tools/tests/runs/`
- `docs/architecture.md`, `docs/guides/`, `docs/wiki/`
- `specs/390-four-spots-at-camp/`

## Open questions

- **Two heroes to a row, or three?** The roster page (2026-12-27) suggests three for each role, twelve in all, and Zak has
  not answered. This spec is written for two. With three, R3 to R5 and R7 hold the hero going down and two beside it, each
  with its own `Swap`.
