# 401 — The long game after the roles

- **Status:** withdrawn (420, 416 and 417 do its work for the whole cast)
- **Milestone:** Four roles, one hero each
- **Depends on:** 397, 398
- **Pull request:** —

Written on 2026-12-27 as the run on the four roles was brought to a stop; nothing of it is built. It puts back what the
roles moved without meaning to, with numbers alone.

## Intent

Guardians that grow furious and a party with one hero of each role moved three things in the long game: the Deep Maw's
later stands hold the party for 70 hours at a time while its gold stands still, the screen says a level for them that is
far from enough, and the Elder Tree no longer blossoms, as three heroes wait at camp where four did. This spec puts all
three back where they were, and fits the last prices once more to hour 250.

## What is true today

A monster's health and damage both grow 12% with each level of its stage above its base. Since 395 a guardian also hits
30% harder every ten seconds. Five stages past its first stand it has 1.76 times the health, so it is fought for longer,
at a higher fury, by blows 1.76 times as hard: the stage counts twice. Three games of 160 hours each, by the measuring
player, with everyone at camp level with the party (398):

| The Deep Maw falls on | Before the roles | Today | With R1 |
|---|---|---|---|
| stage 10 | hour 30 | hour 40 to 50 | hour 30 |
| stage 15 | hour 60 | hour 110 to 120 | hour 60 |
| stage 20 | hour 100 to 120 | not in 160 hours | hour 90 to 100 |

## Requirements

- **R1. A guardian's damage grows by 4% for each level above its base,** compounding, in place of 12%. Its health grows
  by 12% as today, and so do the health and the damage of every other monster. A guardian where it first stands, at its
  base level, is what it is today.
- **R2. The level said for a later guardian is true.** It is the area's `guardian_level` times 1.04 for each stage past
  the area's first guardian, compounding, rounded, and never above 100: in Ember Deep 52, then 63 on stage 10, 77 on 15,
  94 on 20 and 100 on 25. The goal, the Map's risk and the defeat note all read it from the one place they read today.
- **R3. `dev.py parties --stage=N`** fights the area's guardian as it stands on stage N (a multiple of five from the
  area's `guardian_stage` on; any other is refused with a reason), under the Camp a player holds by then: rows for Ember
  Deep's stages 10, 15 and 20 beside the ones `PartyStand` has, taken from the measured games. Without `--stage` it does
  what it does today. The checks hold that the four who start win on Ember Deep 10 within 4 levels of what R2 says.
- **R4. A trip brings a fifth more:** 18, 28 and 42 at level 50, in place of 15, 24 and 36, so three heroes at camp
  bring what four did (a third more, 20, 32 and 48, if that is not enough for the Elder Tree's hours in R6). How long a
  trip takes, how a hero's level and knack count, and what the finds give stay as they are.
- **R5. War Banner and Rampart are priced for hour 250 once more:** the last upgrade is bought at 235 to 265 on the mean of
  seeds 1 to 3. R1 brings more gold from hour 60 on, so their price grows faster than today's 1.188 a rank; by the sums
  the answer lies between 1.192 and 1.195.
- **R6. The hours are where they were meant to be,** on the mean of seeds 1 to 3 over 300 hours, and `docs/balance.md`
  says them in a short section with the command: the Deep Maw on stage 10 by hour 25 to 35, on 15 by 50 to 70, on 20 by
  85 to 115; the Elder Tree's four stages by hours 10 to 30, 45 to 110, 100 to 190 and 200 to 300; the four at level 100
  by hour 100 to 125. Nothing `tools/tests/runs/test_sim_hours.py` holds leaves its band. The Old Crypt's row of
  `PartyStand.CAMP`, a rank off, is taken again with it.
- **R7. The wiki says so:** how a guardian grows (`monsters.html`, `loop.html`), the level a later one asks for
  (`index.html`), the trips' hauls and the two prices with their totals (`camp.html`), the hours where a page tells them.

## Interfaces

```gdscript
# sim/combat/combatant.gd, beside DEPTH_GROWTH; from_monster uses it for the damage of a def.guardian.
const GUARDIAN_DAMAGE_GROWTH: float = 1.04

# game/hud/stage_goals.gd: the signature stays.
static func guardian_level(area: AreaDef, stage: int) -> int
```

## Acceptance

In `tests/acceptance/test_401_the_long_game.gd`, and R3's in `tools/tests/runs/test_parties.py`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_guardian_hits_little_harder_the_deeper_it_stands` | each guardian at its base level, five and fifteen above: its health and its damage; an ordinary monster grows by 12% in both |
| R2 | `test_r2_the_level_said_for_a_later_guardian` | the levels R2 gives for every area, capped at 100, and the goal's and the defeat note's words for one of them |
| R3 | `test_401_a_later_guardian_is_beaten_near_its_level` | the four who start on Ember Deep 10, within 4 levels |
| R3 | `test_401_a_stage_with_no_guardian_is_refused` | the tool's reason |
| R4 | `test_r4_what_a_trip_brings` | the three hauls at levels 1, 50 and 100 |
| R5 | `test_r5_the_last_price` | the price of rank 50 of both, as fitted |
| R6 | by the games, in `docs/balance.md` | the hours |

Older tests that hold today's numbers follow them (`test_224`'s "a level more for each stage", `test_225`'s prices,
`test_253`'s and `test_264`'s hauls, the numbers on record).

## Out of scope

The guardians' first stands, their fury, their signatures, how fast the party levels, what Ember Deep pays, the prices
of anything but the two, the Elder Tree's and the workshops' prices, and new stages, areas or guardians.

## Paths

- `sim/combat/combatant.gd`, `sim/defs/monster_def.gd`, `sim/defs/area_def.gd` (their comments), `game/hud/stage_goals.gd`
- `data/trips/`, `data/upgrades/colony_banner.tres`, `data/upgrades/colony_rampart.tres`
- `tools/godot/parties.gd`, `tools/godot/guardian_fights.gd`, `tools/godot/party_stand.gd`, `tools/devkit/parties.py`,
  `tools/tests/`
- `tests/acceptance/test_401_the_long_game.gd`, `tests/recorded/`, `tests/support/`, and the older tests in
  `tests/acceptance/` and `tests/unit/` that hold a number this spec changes
- `docs/architecture.md`, `docs/balance.md`, `docs/guides/simulation.md`, `docs/wiki/`

## Open questions

- **Zak:** go ahead with this after 398? It is numbers only.
