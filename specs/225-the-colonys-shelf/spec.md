# 225 — The Colony's shelf: upgrades above the Camp's

- **Status:** landed
- **Milestone:** Economy pass
- **Depends on:** 221, 222, 223, 224
- **Pull request:** [#231](https://github.com/zakpruitt/colony/pull/231)

## Intent

Zak asked for upgrades above what each hero has, so there is always a long goal beyond the next
level. The Camp's five are bought out in the first tens of hours. This spec adds a second shelf,
the Colony's: four upgrades that open as guardians fall, cost gold and some of every resource, and
run long (fifty ranks of War Banner). They use everything the Camp's upgrades already have (the
price curve, the swap, auto-buy, the save), so the next ones (the bench at work, 226; provisions,
228) are rows of data and a rule each.

## Requirements

- **R1. An upgrade has a shelf and may wait for a guardian.** `UpgradeDef` gains `shelf` (`CAMP`,
  the default, or `COLONY`), `opened_by` (an area's id: the upgrade can be bought once that area's
  guardian has been beaten; empty, from the start) and `every_resource` (its resource price is
  that many of each resource there is, and `resource` is then empty). `validate()` refuses an
  unknown `opened_by`, and `every_resource` with a `resource` named or without one when off. An
  upgrade not yet open cannot be bought by hand or by auto-buy, and `Upgrades.can_pay` is false
  for it.
- **R2. Two new things an upgrade can raise.** `UpgradeDef.Stat.XP`: every XP a hero is given
  (a kill's, a quest's, a cache's) is multiplied by it, rounded. `UpgradeDef.Stat.SWAP`: each rank
  takes `per_rank` off `Upgrades.SWAP_RATE`, never below 2 (`Upgrades.swap_rate()`, which the swap
  of 223 uses in place of the constant).
- **R3. The first four.** In `data/upgrades/`, all `COLONY`, all `every_resource` with
  `resource_from_rank` 0:

  | id | name | raises | a rank | ranks | gold: base, growth | each resource: base, growth | opened by |
  |---|---|---|---|---|---|---|---|
  | `colony_banner` | War Banner | `DAMAGE` (damage and healing) | 0.02 | 50 | 4,000, 1.158 | 2, 1.1 | `mossy_hollow` |
  | `colony_rampart` | Rampart | `HEALTH` | 0.02 | 50 | 4,000, 1.158 | 2, 1.1 | `claypits` |
  | `trade_post` | Trade Post | `SWAP` | 1 | 2 | 60,000, 10 | 20, 5 | `claypits` |
  | `deep_lore` | Deep Lore | `XP` | 0.04 | 25 | 10,000, 1.278 | 3, 1.15 | `old_crypt` |

  A stat's multiplier is still one plus every rank's share of every upgrade that raises it, so
  War Banner adds to Sharp Blades. A rank's price of each resource may be met by the swap, each
  resource's shortfall paid from what is spare of the others after their own price is set aside.
- **R4. A third tab at the Camp.** The Camp's window has tabs `Upgrades`, `Colony`, `Heroes`. The
  Colony tab lists the shelf's upgrades as the Upgrades tab lists the Camp's, same rows, pips for
  fifty ranks drawn so they still read (the lane's choice, seen in a shot). A row not yet open is
  dim, shows no price and says `Opens when the Slime King falls` (its area's guardian's name). A
  row's price reads `4,000 gold + 2 of each`. The Camp's tag on the button bar counts what can be
  bought on both shelves; the goal `Buy an upgrade` and the defeat note's advice name the cheapest
  on either. An upgrade opening is told once in the journal (`The colony can raise a War Banner`).
- **R5. Auto-buy and the tools follow.** Auto-buy buys the cheapest affordable open upgrade of
  either shelf. `sim --buy-upgrades` does the same; the summary's `milestones` gain
  `colony_maxed` and the Colony's upgrades appear in `upgrade_maxed`, while `camp_maxed` still
  means the Camp's five.
- **R6. Old saves load.** A save names no Colony upgrade: each is rank 0, and each whose guardian
  the save has beaten is open at once. The version stays 13; with no Colony rank bought the state
  hash is what it was.
- **R7. Measured.** `docs/balance.md` gains this spec's rows and milestones on seeds 1, 2 and 3
  (`--buy-upgrades --spend-talents --winding --travel --series=270 --minutes=4050`, 45 hours),
  beside 224's, with what moved: when each area opens, `camp_maxed`, level 50, and the ranks of
  the four at 15, 30 and 45 hours. No window is asked of it here (229 fits the whole); the lane
  reports plainly if a guardian's wall of 224 falls outside its window by more than a quarter.
  A tool test holds the shape: seed 1, 600 game minutes (the Old Crypt opens near 160 and
  Ember Deep near 500), War Banner is above rank 5 and Deep Lore is below rank 15.
- **R8. The wiki is true.** The Camp's page gains the Colony's shelf with its numbers.

## Interfaces

```gdscript
# sim/defs/upgrade_def.gd
enum Stat { DAMAGE, HEALTH, REST_HEALING, TRAVEL_SPEED, GOLD, XP, SWAP }
enum Shelf { CAMP, COLONY }
@export var shelf: Shelf = Shelf.CAMP
@export var opened_by: StringName
@export var every_resource: bool = false

# sim/party/upgrades.gd
func is_open(id: StringName) -> bool
func swap_rate() -> int
```

`Upgrades` is told which guardians are beaten by whoever knows (the expedition's `AreaTravel`); it
does not reach for the expedition. `can_pay` still allocates nothing.

## Acceptance

`tests/acceptance/test_225_the_colonys_shelf.gd`, a test a requirement (`test_r1_…` to
`test_r6_…`), each seen to fail first: R1 with each refusal on a copy, and a buy and an auto-buy
refused before the guardian and made after; R2 with a kill's, a quest's and a cache's XP at Deep
Lore 0 and 5, and a swap at Trade Post 0, 1 and 2 (4, 3 and 2 for 1); R3 with the table's first
and last prices and a rank whose four resource prices are met partly by swaps; R4 by the tab, an
unopened row's words, the price's words, the tag's count and the journal's line; R6 with a save
that has beaten two guardians. R7's shape is `tools/tests/godot/test_225_the_colony_is_bought.py`.
The lane shoots the Colony tab at 1280x720 and `--ui-room=960x540`, with rows open, unopened and
one paid by a swap.

## Out of scope

- The bench's upgrades (226), area mastery (227), provisions (228), any change to the Camp's five.
- A new window, a new currency, a reset.
- Fitting hours (229).

## Paths

- `sim/defs/upgrade_def.gd`, `sim/party/upgrades.gd`, `sim/party/camp.gd`, `sim/party/party.gd`,
  `sim/expedition/expedition.gd`, `sim/expedition/area_travel.gd`, `sim/expedition/quest_work.gd`,
  `sim/expedition/side_path_walk.gd`, `sim/simulation.gd`, `sim/area_save.gd`
- `tests/acceptance/test_233_hats.gd` (its R4 stands on a reach nobody measured before it: it
  clears the reaches first and gives them back, as `test_193` does), `game/ui/key_book.gd` (the
  number keys' words now that they work on two tabs)
- `data/upgrades/`, `assets/sprites/ui/` (four upgrade pictures, placeholders in the others'
  manner; the `create-sprite` skill) and where the Camp's pictures are named
- `game/ui/windows/shop_window.gd`, `shop_row.gd`, `shop_pips.gd`, `game/hud/goals.gd`,
  `game/hud/defeat_note.gd`, `game/hud/journal.gd` and the class that words its rows
- `tools/godot/run_sim.gd`, `tools/godot/sim_series.gd`, `tools/tests/godot/test_221_sim_series.py`
  (the milestones' keys), `tools/tests/godot/test_225_the_colony_is_bought.py`
- `tests/acceptance/test_225_the_colonys_shelf.gd`, `tests/support/`
- Existing tests that count or list every upgrade or the Camp's tabs (24 files name
  `upgrade_ids()` or `TAB_NAMES`), or pin a run's recorded result that auto-buy or `--buy-upgrades`
  now changes: changed only that far and named in the pull request
- `game/dev/showcase_moments.gd`, `tools/godot/wiki_scene.gd`, `tools/godot/perf.gd` on the same terms
- `docs/balance.md`, `docs/architecture.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
