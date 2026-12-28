# 417 — The whole cast, fitted

- **Status:** provisional
- **Milestone:** The whole cast
- **Depends on:** 414, 421
- **Pull request:** —

## Intent

Each hero was fitted beside the four a new game starts with. This looks at the cast as one: whichever four of the right
roles go down do about as well as any others, the nine to be found come one after the other through the first day of
play, and the game is as long as it is meant to be.

## Requirements

- **R1. No party is a trap.** Of the 108 parties of one hero for each role, the hardest wins at each guardian at most 5
  levels later than the easiest (`python tools/dev.py parties --seeds=12`). The checks play the twelve parties below, in
  which every two heroes of different roles meet, and fail past 6.

  | | | | |
  |---|---|---|---|
  | knight | rogue | bard | cleric |
  | knight | mage | clockmaker | druid |
  | knight | reaper | lamplighter | druid |
  | knight | enforcer | clockmaker | shepherd |
  | shellback | rogue | lamplighter | shepherd |
  | shellback | mage | bard | shepherd |
  | shellback | reaper | clockmaker | cleric |
  | shellback | enforcer | bard | druid |
  | charmer | rogue | clockmaker | druid |
  | charmer | mage | lamplighter | cleric |
  | charmer | reaper | bard | shepherd |
  | charmer | enforcer | lamplighter | cleric |

- **R2. Every role counts,** as before: leaving any one of the four at camp costs a party at least 2 levels at the Clay
  Colossus and after, for each of the twelve.
- **R3. The nine are found one after the other.** All have the same `artifact_chance`. For the player `docs/balance.md`
  measures, on the mean of seeds 1 to 12: the first is found within the first hour, the fifth between hours 3 and 6, the
  ninth between hours 12 and 18.
- **R4. Whoever is found can join soon.** Nobody costs a resource of Ember Deep. On the mean the party can pay for a
  hero within half an hour of finding it, once the area its resource comes from is open.
- **R5. The hours.** The same player on the mean of seeds 1 to 12: the guardians fall first within a tenth of hours
  0.33, 2, 6 and 15 or no further off than they are today; on seeds 1 to 3 the Colony's last upgrade comes within a
  tenth of hour 250. Only the guardians' health and damage and the prices of the Colony's upgrades move for it.
- **R6. Levels stay.** XP, the level curve, paragon and how talents are earned do not change: Zak has them in hand. On
  the mean of seeds 1 to 3 the four are at level 100 within a tenth of hour 120.
- **R8. The level the game names is true.** On each of a guardian's later stands (every fifth stage, up to the Deep
  Maw's stage 20) the level the game says it is for (`StageGoals.guardian_level`, one more a stage today) is within 4 of
  the one the measured party first wins at. Since 420 it says 57, 62 and 67 on stages 10, 15 and 20 of Ember Deep, where
  the party wins at 60 or 61, at 78 to 80 and at 100.
- **R7. The checks stay quick:** `runs` takes no more than a minute longer than before, in all.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1, R2 | `tools/tests/runs/test_parties.py` | the twelve in place of today's eight, and that every two heroes of different roles are among them |
| R3 | `tests/acceptance/test_417_the_whole_cast_fitted.gd` | one chance for all nine; over ten thousand caches from many seeds, how many it takes to the first, the fifth and the ninth |
| R4 | `test_r4_no_price_asks_for_embers`, same file | from the data |
| R5 | `tools/tests/runs/test_sim_hours.py` | its bands |
| R6 | the recorded curve | unmoved |
| R8 | `test_r8_the_level_named_is_true`, same file | the level named on stages 5, 10, 15 and 20, against those measured |

The tables go into `docs/balance.md`, "After spec 417": the hours beside today's; the easiest, the hardest and the mean
of the 108 at each guardian and which they are; what each of the thirteen is worth; `parties --heroes --level=24
--seeds=12` for all thirteen; when the first, the fifth and the ninth are found.

## Notes for the lane

- 108 parties at twelve seeds are a long run. Look with three seeds, then settle with twelve, and run the four guardians
  apart (`--guardian`).
- When one hero is in most of the hardest parties, move that hero (its own numbers and amounts, in its own files) and
  not a guardian. When a pair is, look at what the two take from each other.
- The measured player (`tools/godot/works_player.gd`) sends the first three at camp out to gather, whatever their knack:
  with nine there it should pick as a player would, before anything is measured.
- What 420 left close to its limits: the party that never leaves Mossy Hollow holds every talent after 281 to 287 game
  minutes on the three seeds `test_sim_home.py` plays, and after 255 on seed 4 (270 are allowed), so whatever makes the
  Slime King's later stands easier can trip it; the Colony's last upgrade came at hours 274, 219 and 203; and the Deep
  Maw is measured on 48 seeds, as twelve are luck there (`docs/guides/simulation.md`).
- Two or three heroes may be better in one place than another: that is taste. A hero in nearly all of the hardest
  parties, or of the easiest, is what this is for.

## Out of scope

XP and levels, paragon, talents, trips (416), new moves.

## Paths

- `data/heroes/`, `data/abilities/`, `data/monsters/` (the guardians), `data/upgrades/`
- `data/areas/`, `sim/defs/area_def.gd`, `game/hud/stage_goals.gd` (R8)
- `tools/tests/runs/`, `tools/devkit/parties.py`, `tools/godot/`
- `tests/acceptance/test_417_the_whole_cast_fitted.gd`, `tests/recorded/`, the older tests whose bands these numbers
  move (`test_402_a_hero_is_its_own_files.gd` holds the eight's prices, in `EIGHT`)
- `docs/balance.md`, `docs/guides/simulation.md`, `docs/combat/`, `docs/wiki/` (numbers only)

## Open questions

None.
