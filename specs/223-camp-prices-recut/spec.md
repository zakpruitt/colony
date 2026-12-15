# 223 — The Camp's prices, re-cut, and a price paid in what you hold

- **Status:** landed
- **Milestone:** Economy pass
- **Depends on:** 221, 222
- **Pull request:** [#226](https://github.com/zakpruitt/colony/pull/226)

## Intent

The audit (`docs/balance.md`) found the Camp bought out in four hours of income (314,161 gold for
all five upgrades) and then jammed: a party that has moved on never again holds the old bones Sharp
Blades wants, so it stops at rank 11 of 20 with hundreds of thousands of embers and millions of
gold unspent. This spec gives the three long upgrades ten more ranks at prices that keep pace with
the new income, lets a resource price grow at its own rate, and lets a buy pay a missing resource
with four of another, so the Camp is always buying something and is finished near 30 to 40 hours.

## Requirements

- **R1. A resource price grows at its own rate.** `UpgradeDef.resource_growth` (above 1; 1.2 for
  the three long upgrades, 1.5 for Field Medicine and Quick March, which is what they cost today):
  from `resource_from_rank` on a rank costs `round(resource_base * resource_growth ^ (rank -
  resource_from_rank))` of its resource. The gold price is `cost_growth`'s alone, as now.
- **R2. The long upgrades are longer.** Sharp Blades, Stout Armor and Fat Purse have 30 ranks and a
  `cost_growth` of 1.388; their `base_cost`, `per_rank`, resource and `resource_base` stay. So rank
  30 of Sharp Blades costs `round(30 * 1.388 ^ 29)` gold (about 404,000) and
  `round(4 * 1.2 ^ 26)` old bones (about 457). Field Medicine and Quick March keep 10 ranks and
  every price.
- **R3. A short resource is paid in another.** When the party holds the gold of a rank but is
  short S of its resource, the rank can still be bought if other resources can cover it: each 1
  missing costs `Upgrades.SWAP_RATE` (4) of another resource, taken from the resource held most
  (earliest in `Content.resource_ids()` on a tie), then the next, never taking a resource's last
  one. `Upgrades.can_pay` answers for both ways, so the hand's buy, auto-buy, the shop's marker,
  the goals and the `sim` tool's `--buy-upgrades` all follow with no rule of their own; a buy
  takes what it holds of the named resource first, then the swap. `Camp.has_gathered` is true
  for a resource the party has ever been given, and for no other: a rank paid wholly by a swap
  does not make its named resource gathered. So the camp keeps which resources were gathered and
  the save gains an optional `gathered` (a list of resource ids, in `Content.resource_ids()`
  order; an unknown id or one twice is refused by name); a save without it loads as today's rule
  would answer (held now, or a rank past `resource_from_rank` of an upgrade that names it), which
  was true of every save made before a swap could pay. The version stays 13.
- **R4. The row says what will be paid.** A Camp row whose next rank would be paid with a swap
  shows it instead of `Needs N more ...`: `Short 7 old bones: pays 28 embers` (two resources:
  `pays 20 embers and 8 clay`), in the same place and voice, and its Buy button offers as any
  affordable row's. A row that cannot be covered still says what it needs and where from. The
  resource price on the button stays the named resource's.
- **R5. Old saves load.** A save's ranks are at most the old maximums, so every save loads as it
  did; nothing is given back or re-priced. The version stays 13.
- **R6. Measured.** `docs/balance.md` gains this spec's rows and milestones on seeds 1, 2 and 3
  (the 221 command, 2,700 game minutes), beside 222's. Expected, from the lead's trial with the
  later guardians (not limits): no upgrade jams, `camp_maxed` near 27 hours, and gold held
  staying under one hour's income until then. A tool test holds what must not regress: on seed 1
  after 600 game minutes no upgrade is below rank 10 unless its maximum is 10, and gold held is
  under 200,000.
- **R7. The wiki is true.** The Camp's page states the new ranks, prices and the swap.

## Interfaces

```gdscript
# sim/defs/upgrade_def.gd
@export var resource_growth: float = 1.5

# sim/party/upgrades.gd
const SWAP_RATE: int = 4
## What buying the next rank of id would take from party beside its gold, resource id to count:
## the named resource first, then the swap; empty when it cannot be covered or costs none.
func payment(id: StringName, party: Party) -> Dictionary[StringName, int]
```

`can_pay` is asked of every upgrade on every tick the shop or auto-buy looks: it must not build a
dictionary on that path (`payment` is for the buy and for a row that changes).

## Acceptance

`tests/acceptance/test_223_camp_prices_recut.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_resource_price_of_its_own` | the resource price of ranks 3, 10 and 29 of Sharp Blades by the formula; Field Medicine's every rank as today's |
| R2 | `test_r2_thirty_ranks` | the three at 30 with the prices above; the two at 10 |
| R3 | `test_r3_a_swap_pays` | short 7 with 100 of another: bought, 28 taken, the named resource at 0; the most held taken first and a tie by order; never the last one; 27 of the other is not enough; auto-buy buys it too; a rank paid wholly by a swap leaves its resource not gathered, through a save and a load, and an old save answers as before |
| R4 | `test_r4_the_row_says_so` | the row's words for one and for two resources, its button offering; an uncoverable row as today |
| R5 | `test_r5_old_saves_load` | a save with every upgrade at its old maximum loads with those ranks and its gold |
| R6 | `tools/tests/godot/test_223_camp_keeps_buying.py` | the two facts of R6 |

## Out of scope

- A trading window or a command to swap by hand; a better rate (the Colony's Trade post, 225).
- New upgrades, and any change to what a rank gives.
- Guardians and area levels (224).

## Paths

- `sim/defs/upgrade_def.gd`, `sim/party/upgrades.gd`, `sim/party/camp.gd`
- `data/upgrades/`
- `sim/resource_save.gd`, `sim/simulation.gd`, `sim/expedition/resource_drops.gd` (the `gathered`
  field), and the tests that list a save's keys (`test_014`, `test_093`,
  `tests/unit/test_save_progress.gd`)
- `tests/colony_test.gd` (the `buying` switch of `_play_and_count`)
- `game/ui/windows/shop_row.gd`, `game/ui/windows/shop_window.gd`, `game/hud/goals.gd`,
  `game/hud/defeat_note.gd`
- `tests/acceptance/test_223_camp_prices_recut.gd`, `tools/tests/godot/test_223_camp_keeps_buying.py`
- Existing tests that pin a rank count, a price or a row's words made false by R1 to R4
  (`test_016`, `test_022`, `test_052`, `test_059`, `test_065`, `test_078`, `test_212`, `test_219`
  and their bases, and any other CI names), changed only that far and named in the pull request
- `game/dev/showcase_moments.gd`, `tools/godot/wiki_scene.gd` only if a number of theirs is made false
- `docs/balance.md`, `docs/architecture.md` ("Resources"), `docs/wiki/`

## Open questions

None.
