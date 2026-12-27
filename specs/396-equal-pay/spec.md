# 396 — Equally hard stages pay the same

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 387
- **Pull request:** [#393](https://github.com/zakpruitt/colony/pull/393)

## Intent

Ember Deep pays nearly twice the XP of any other area at stages just as hard, so once it is open there is no reason to
be anywhere else. With this spec the other three pay as much for their deep stages, so where the party goes is a matter
of what it needs there and of taste. Nobody earns less than today.

## Requirements

- **R1. From Ember Deep's level up, a stage as hard pays as much, in every area.** Four sets of stages ask the same of a
  party: Ember Deep 6 to 9, the Old Crypt 11 to 14, the Claypits 16 to 19 and Mossy Hollow 31 to 34. An hour held at
  each area's set gives, on average, within an eighth of the XP and of the gold that Ember Deep's gives.
- **R2. An area's deep pay.** A kill's XP and gold count more on an area's deep stages: as today up to its first
  guardian's stage, evenly more on each stage after it, and all of it from the area's deep stage on, for good. The
  numbers, which are the areas' data and may be fitted to R1 by up to a tenth:

  | Area | All of it from stage | XP | Gold |
  |---|---|---|---|
  | Mossy Hollow | 30 | 4.6 times | 1.9 times |
  | The Claypits | 15 | 1.85 | 1.4 |
  | The Old Crypt | 10 | 1.4 | 1.35 |
  | Ember Deep | none | 1 | 1 |

  As built, fitted to a whole hour at each set: 5 and 2 in Mossy Hollow, 1.9 and 1.4 in the Claypits, the Old Crypt's
  as above.

  A guardian's and a champion's kill count as any other. Quests, caches and what monsters drop stay as they are.
- **R3. The first way through is as it was.** Stages 1 to 5 of every area pay to the point what they pay today, so the
  measured player's hours do not move.
- **R4. It evens out over an evening's play.** A party at the hour the Deep Maw falls, sent for eight hours to any one of
  the four areas with Auto on, ends within three levels of where Ember Deep takes it. In the lead's trials, from two
  saves: level 57 and 55 in Ember Deep, 58 and 55 in the Old Crypt, 59 and 57 in the Claypits, 56 and 55 in Mossy
  Hollow. With today's pay the first save ends at 57, 55, 53 and 52.

## Interfaces

```gdscript
# sim/defs/area_def.gd
## How many times over a kill's XP and gold count from [member deep_stage] on; 1 for an area that pays as its monsters do.
@export var deep_xp: float = 1.0
@export var deep_gold: float = 1.0
@export var deep_stage: int = 0  # above the first guardian's stage; 0 for none
```

An area that has one of the three has all three: `validate` says so.

## Acceptance

In `tests/acceptance/test_396_equal_pay.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_as_hard_pays_as_much` | the starting party at level 54, holding each stage of the four sets on several seeds: XP and gold an hour, against Ember Deep's |
| R2 | `test_r2_deep_pay` | what a kill gives at stages below, at, between and past the two ends, for a monster, a champion and a guardian; the areas' data; a half-filled one does not validate; a quest and a cache as before |
| R3 | `test_r3_the_first_stages` | every area's stages 1 to 5 |
| R4 | reported in the pull request | four runs of `sim` from one save (`--write-save`, then `--save` with `--area`), eight real hours each |

## Notes for the lane

- `Expedition._reward` pays a kill; `KillReward` holds the growth by level; `QuestDef` reads `KillReward.growth` for what
  a quest is worth, which must not move.
- R1's measure in the lab: 9,000 ticks at a stage, six seeds, Auto off, the heroes kept at level 54, the Camp at Sharp
  Blades and Stout Armor 25, War Banner and Rampart 18: about 736,000 XP and 105,000 gold an hour in Ember Deep today,
  523,000 and 80,000 in the Crypt, 395,000 and 77,000 in the Claypits, 237,000 and 70,000 in Mossy Hollow. With R2's
  numbers the three come to 0.96, 0.91 and 0.91 of Ember Deep's XP and 0.96, 0.94 and 0.95 of its gold. About half of
  what Mossy Hollow gives at those stages is quests', which is why its kills need the most. A fight is a tenth of the
  time and the walk between fights the rest, so who goes down hardly matters.
- Keep the test's own cost in mind (`test --times`): a stage is about a second to hold.
- Lanes run beside this one: 388 (the Ranger leaves), 392 (monsters go for the tank), 393 (the tally). The recorded games
  that go past a first guardian will move; whoever lands second rebases and records again.

## Out of scope

What Ember Deep pays; how fast a hero levels; resources; the prices at the Camp; anything on screen.

## Paths

- `sim/defs/area_def.gd`, `sim/expedition/expedition.gd`, `sim/expedition/kill_reward.gd`
- `data/areas/`
- `tests/`, `tools/tests/runs/`
- `docs/architecture.md`, `docs/guides/simulation.md`, `docs/balance.md`, `docs/wiki/`
- `specs/396-equal-pay/`

## Open questions

None.
