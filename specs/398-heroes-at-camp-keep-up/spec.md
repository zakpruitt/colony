# 398 — Heroes at camp keep up

- **Status:** landed
- **Milestone:** Four roles, one hero each
- **Depends on:** 390, 394, 395, 397
- **Pull request:** [#401](https://github.com/zakpruitt/colony/pull/401)

Zak was asked whether heroes waiting at camp may level along with the party, with the Drill Yard going, and said on
2026-12-27: "yes if you think its good". What Zak still owes an answer on (how fast the party levels, paragon, how
talents are earned) stays as it is.

## Intent

Choosing between two heroes of a role is meant to be taste: every party of four roles beats a guardian within six levels
of every other. But whoever waits at camp stands about 15 levels behind, so a swap costs more than any choice of hero is
worth, and hours to make up. With this spec a hero at camp is as strong as the party it joins, and nobody has to be
looked after for its level.

## What is true today

A recruit joins at the level of the lowest hero going down. From then on it earns nothing at camp until the colony
builds a Drill Yard, which gives it 9% of the party's XP a rank, up to 45% at rank 5 (`BenchWork.teach`, told by a
kill, a quest and a cache). Over hours 10 to 100 of three measured games those at camp stood 8 to 17 levels behind.

## Requirements

- **R1. A hero at camp keeps up.** Each time the heroes going down are given XP (a kill's, a quest's, a cache's), every
  hero at camp whose XP is below the least any of the four has is given just what brings it up to that least. This
  holds from the moment it is recruited, with no upgrade, and while it is out on a trip or back from one and not yet
  collected. It gains the levels, the talent points and the skill that come with that XP as any hero does. A hero at
  camp that has as much or more is given nothing and loses nothing, and one at the level cap is given none. One below the
  cap while all four stand at it is still brought up, at their next kill, quest or cache.
- **R2. The four are given what they are given today,** whoever waits at camp: the XP of a kill, a quest and a cache
  does not change, nor does any hour `tools/tests/runs/test_sim_hours.py` holds leave its band. The camp's rank stays a
  share of all there is to build (`CampRank`), which is less without the Drill Yard: for some five minutes near hour 1 the
  camp stands a rank earlier than today, and its 2% more XP with it. That is meant.
- **R3. The Drill Yard goes:** its data, its row in the Colony's tab, its thing in the camp, its pictures, its line in
  the journal as it opens, and in the code `Stat.BENCH_XP` and `Upgrades.bench_share`. The Colony's tab sells the other
  six, in today's order, by the number keys 1 to 6, as Help says too (`KeyBook.ROWS`). What each costs, gives and is
  opened by does not change, and everything else in the camp stands where it stands today. With six rows the tab no longer
  scrolls in the smallest window (960x540), which is as it should be.
- **R4. An older save is set aside,** as spec 389 has it: the save's version goes up by one, and no conversion is
  written.
- **R5. It is not told seven times.** A level, a talent point or a skill gained by a hero at camp is written nowhere in
  the journal, puts up no banner and makes no sound. What the heroes going down gain is told as today. The journal's rule
  of one line a real minute for a hero at camp goes.
- **R6. The measured player no longer rotates.** `--rotate` of `dev.py sim` sent a hero down once the one of its role
  stood at the cap; no hero is ever behind for it to help, so the option and its code go.
- **R7. The wiki and the balance page say so.** `levels.html`, `heroes.html` and `camp.html` say that everyone levels
  together; the Drill Yard leaves the Colony's table, the list of what each upgrade looks like and the gallery; the
  question leaves "Waiting for Zak" on the Roadmap page and the change joins its rounds; the `sim` options lose
  `--rotate`. `docs/balance.md` gets a short section with the hours before and after over seeds 1 to 3 (nineteen hours
  a game are enough), and the levels of those at camp beside the four's.

- **R8. A level flashes its hero's stats** on its open Hero tab, as the comment over `HeroWindows._flash_stats` says. It
  never has: the function looks for the hero in the event's source, where a level names it as its target.

## Interfaces

```gdscript
# sim/expedition/bench_work.gd: in place of teach(base), called where it is called today, after the
# four have theirs.
func keep_up() -> void

# sim/defs/upgrade_def.gd: FORAGE and AWAY move up by one, and so do the numbers in
# data/upgrades/foragers.tres and data/upgrades/provisions.tres.
enum Stat { DAMAGE, HEALTH, REST_HEALING, TRAVEL_SPEED, GOLD, XP, SWAP, FORAGE, AWAY }

# sim/simulation.gd
const SAVE_VERSION: int = 15
```

What is given at camp is still told as an `XP_GAINED` with its flag set, so whoever counts a reward counts the four's
alone, and as the `LEVEL_UP`, `TALENT_POINT_GAINED` and `MICROSKILL_LEARNED` of any hero.

## Acceptance

In `tests/acceptance/test_398_heroes_at_camp_keep_up.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_hero_at_camp_keeps_up` | after a kill, a quest and a cache, a hero just recruited, one many levels behind and one out on a trip each stand at the least XP of the four, with the levels, points and skill of it |
| R1 | `test_r1_nobody_at_camp_overtakes_or_loses` | one with more than the least of the four keeps its XP and is told of none; with everyone at the cap nobody is told of any; with the four alone at the cap, one below it is brought up |
| R2 | `test_r2_the_four_are_given_the_same` | the four's XP from a kill, a quest and a cache with three at camp is what it is with nobody there |
| R3 | `test_r3_the_drill_yard_is_gone` | no such upgrade, thing, picture or place; the other six in their order at their prices; the rest of the camp where it stood |
| R4 | `test_r4_an_older_save_is_set_aside` | a save of version 14 is refused by its version |
| R5 | `test_r5_a_level_is_told_once` | the party gains a level with three at camp: the journal has the party's line and nothing of those at camp, and one sound plays |
| R8 | `test_r8_a_level_flashes_its_heros_stats` | the open tab of the hero who gained it flashes, another hero's does not |
| R6 | in `tools/tests/runs/test_sim_options.py` | `--rotate` is refused as an option nobody knows |

The older tests that hold today's rule follow it: what they check of the Drill Yard goes, or is checked with another
upgrade where the Drill Yard only stood for any upgrade (`test_368`). A trial of R1 and R3 broke tests in just these
files: 030, 112, 225, 226, 229, 251, 252, 253, 264, 329, 345, 368, 371, 380 and 396 (251, 252 and 368 because the
Colony's tab no longer scrolls). `test_sim_hours.py` holds that those at camp stand
at the level of the lowest of the four in place of "grows behind them". Numbers on record that move because those at
camp have other levels are taken again with `python tools/dev.py record`.

For Zak's playtest: a swap by taste, with nothing to make up.

## Out of scope

How fast the four level, the cap of 100, talents, paragon, what a recruit costs or joins at, what a trip brings, any
price, spending the points of a hero at camp for the player, and hero quests.

## Paths

- `sim/expedition/bench_work.gd`, `sim/expedition/expedition.gd`, `sim/expedition/quest_work.gd`,
  `sim/expedition/side_path_walk.gd`, `sim/defs/upgrade_def.gd`, `sim/party/upgrades.gd`, `sim/simulation.gd`
- `data/upgrades/`
- `assets/sprites/props/camp_things.*`, `assets/sprites/ui/pictures_upgrades.*`
- `game/hud/journal.gd`, `game/hud/cache_reader.gd`, `game/audio/sound_player.gd` (only if R5 asks for it),
  `game/ui/windows/camp/camp_spots.gd`, `game/ui/windows/shop_row.gd`, `game/ui/key_book.gd`,
  `game/ui/windows/window_keys.gd` (its 7), `game/ui/windows/hero_windows.gd` (R5's banner, R8), `game/ui/ui_format.gd`
  (an example in a comment), `game/dev/`
- `tools/godot/run_player.gd`, `tools/godot/run_sim.gd`, `tools/godot/works_player.gd`, `tools/godot/gather_player.gd`,
  `tools/godot/round_player.gd`, `tools/devkit/sim.py`, `tools/tests/`
- `tests/acceptance/test_398_heroes_at_camp_keep_up.gd`, `tests/recorded/`, `tests/support/`, `tests/unit/`
- `tests/acceptance/`: 030, 065, 074, 302 (the last three for the label `1-7` alone), 093, 096, 109, 112, 114, 184, 212, 225, 226, 229, 251, 252, 253, 264, 270, 329, 345, 368,
  371, 380, 390, 396, 219 (R8: its four levels are made up with the hero as their source, which the simulation never
  sends; they are turned round and what it checks stays), and any other that names the Drill Yard, `teach`, `bench_share`, `BENCH_XP` or version 14
- `docs/architecture.md`, `docs/balance.md`, `docs/guides/simulation.md`, `docs/design/plan.md` (the Colony's seven, the
  swap at the cap), `docs/wiki/`

## Open questions

None.
