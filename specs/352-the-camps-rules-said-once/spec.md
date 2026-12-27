# 352 — The Camp's rules, said once

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 253, 264, 271, 323, 325, 370, 383
- **Pull request:** [#384](https://github.com/zakpruitt/colony/pull/384)

## Intent

A close read of the rules under the Camp's window (`sim/party/`, its saves and its content) found no
batch, haul or draught lost or doubled and nothing charged with nothing given: 40 save round trips
with trips out, both workshops busy, a draught running and a great work begun came back the same. It
found three rules kept in one place and forgotten in another, and a little code that cannot run.

The trader stops offering a material once nothing takes it (firebrick after the Beacon is lit). The
notice board does not ask: with the Beacon finished, 226 of 1,200 requests posted (19%) paid
firebrick.

A hero called home before the trip has gathered anything comes back "with a haul" of 0 that still
has to be collected, and until it is the hero cannot be swapped. At level 1 that is the first 25, 30
and 40 game minutes of the three trips.

A lost purse found on a trip is valued by the stage the party stands on when the trip ends (1,735
gold at stage 5, 13,062 at stage 20), where the board's pay and the trader's prices have gone by the
best open area since spec 323. A load moves the party to its safe stage, so the same purse came back
different in 3 of 40 save round trips (1,735 against 864).

## Requirements

- **R1. The board pays nothing that has no use left.** A request is not posted for a material that
  only finished great works took. Who makes a material and whether anything still takes it are asked
  in one place (`MaterialRules`) by the trader, the board and the screen.
- **R2. Called home with nothing, a hero is simply home.** A trip called home whose haul and find
  come to nothing ends there: nothing waits to be collected, the hero can be sent or swapped at once,
  and the event says the hero came back empty-handed.
- **R3. A purse is worth the same wherever the party stands.** A trip's gold find is valued by
  `AreaTravel.kill_gold()`, as a request's pay and a trade are, so a save and a load give the same
  purse.
- **R4. Nothing that cannot run.** `Requests.open_board()`, the branch of `request_save.gd` that
  calls it and the saved `open` field go (the field can only be true, and `apply` opens the board on
  the next step); a save holding it still loads. The board's retry (`RETRY_MINUTES` and its branch)
  goes: today's four requests that need neither a material nor a beaten guardian always leave one to
  draw, and a test says so if the content stops.
- **R5. The wiki says what happens.** `docs/wiki/camp.html` on a purse's worth, on a hero called
  home with nothing and on what the board pays once a great work is finished.
- **R6. The game by the hour holds.** The recorded games are taken again where these rules move
  them, each listed in the pull request. The bands of `tools/tests/runs/test_sim_hours.py` and
  `test_sim_home.py` hold as they are.

## Interfaces

```gdscript
# MaterialRules, static, in sim/party/material_rules.gd
func maker_of(works: Works, material_id: StringName) -> StringName  # was Works.maker_of
func has_use(works: Works, material_id: StringName) -> bool  # was Trader.has_use
```

No command or event kind is added. `TRIP_ENDED` keeps its fields; a haul of 0 on a called trip is how
"empty-handed" is told, and the game side words it. The saved `open` field of the board is no longer
written.

## Acceptance

`tests/acceptance/test_352_the_camps_rules_said_once.gd`, each seen to fail first.

- R1: the Beacon at its last stage, both workshops built, 1,200 requests posted: none pays
  firebrick. With the Beacon unfinished, some do.
- R2: a level-1 hero sent on each trip and called home at once: no trip is waiting, `Roster.swap`
  takes the hero, and the Heroes tab shows no haul to collect (one assertion through the window).
- R3: the same trip ended with the party on stage 5 and on stage 20 of one area: the purse is the
  same. A save and a load before a trip ends give the purse the unsaved run gives.
- R4: a save with `open` in it loads with the board as it was; a new one has no such field. The
  requests that ask for nothing special are as many as the board's places.
- R5 is read by the reviewer. R6 is the tool test.

## Out of scope

How often the board asks for another area. What a Lucky draught does to the trader's gold prices.
Which resources a Colony rank takes first. `UpgradeDef`'s fields. `GreatWorks` as a class. The
loading of saves from before swaps. Each is noted for Zak.

## Paths

`sim/party/requests.gd`, `sim/party/trader.gd`, `sim/party/works.gd`, `sim/party/gathering.gd`,
`sim/party/material_rules.gd` (new), `sim/request_save.gd`, `sim/defs/find_def.gd` (its comment),
`game/ui/windows/` and `game/hud/journal.gd` (who is asked, and the words for a hero home
empty-handed), `tests/`, `docs/`, `specs/352-the-camps-rules-said-once/`

## Open questions

None.
