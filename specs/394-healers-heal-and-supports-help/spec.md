# 394 — Healers heal, supports help, the Mage keeps up

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 389, 392
- **Pull request:** [#397](https://github.com/zakpruitt/colony/pull/397)

## Intent

Each role has one job (`docs/design/plan.md`, "Four roles, one hero each"). A healer's heal is the same size at level 40
as at level 1, so by then it does next to nothing; the two supports mend and shield the party, which is a healer's job,
while most of their songs' help waits in the last talents; and of the two damage heroes one deals twice what the other
does. This spec makes healing grow with the healer, makes what a support does a buff from its first ability on, and
brings the Mage up to the Rogue. It is numbers and what a few augments do: no new ability.

## Requirements

- **R1. A healer's healing grows with its level.** A new number of a class, the healing it gains a level: 1 for the
  Cleric (22 at level 1, 45 at 24, 66 at 45) and 1 for the Witch Doctor (16, 39, 60); 0 for every other class.
  Everything made from healing grows with it: strikes that heal, prayers, shields, and what the Cleric deals by its
  healing. The hero window shows the healing of the hero's level, as it does its damage.
- **R2. The Bard's songs buff from the start.** What changes, and nothing else of its four abilities:

  | Ability | Today | Now |
  |---|---|---|
  | Ballad | two arcs at 1.5 | two arcs at 1.0, and **every ally is hasted at 0.85 for 5 s, as it starts** |
  | · Third Verse | an arc at 1.5 | 1.0 |
  | · Marching Beat | hasted 0.85 for 4 s | hasted 0.75 for 5 s |
  | · Soothing Verse | every ally mends | **Held Note** (`held_note`): hasted 0.85 for 8 s, so the haste, Marching Beat's too, lasts three seconds longer |
  | · Encore | three arcs at 1.0 | 0.7 |
  | · Rousing Chorus | mighty 1.15 for 4 s | for 5 s |
  | Crescendo | waves at 0.8, 1.5, 3.5 | 0.8, 1.0, 2.0, and **with the last every ally is mighty at 1.1 for 5 s** |
  | · Fortissimo | a wave at 4.0 | 2.5 |
  | · Standing Ovation | mighty 1.2 for 4 s | for 5 s |
  | Bassline | a boom at 3.0 | 2.0 |
  | · Groove | hasted 0.85 for 4 s | for 5 s |
  | · Feel the Beat | every ally is shielded | **mighty 1.15 for 5 s**, with the boom |

- **R3. The Tinker's Patch Up becomes Tune Up** (`tune_up`, still after Slag): at the hot weld every ally is hasted at
  0.85 for 5 s, where they mended. Its Readout makes them mighty at 1.25 for 6 s (1.2 for 4 s today). Nothing else of the
  Tinker's changes.
- **R4. A support heals nobody.** No ability or augment of the Bard or the Tinker heals, mends or shields anyone. The
  Bard's healing number (10) is 0, and its hero window shows no healing.
- **R5. What a support is worth.** Against one enemy that does not fall, for 60 seconds at level 24 with every talent,
  the Knight, the Rogue and the Cleric together deal between 1.25 and 1.45 times with the Bard beside them what they
  deal without it. The whole party of four deals as much with the Tinker as with the Bard, within a tenth.
- **R6. The Mage keeps up with the Rogue.** 55 health and 8 a level (45 and 6 today), 18 damage and 4 a level (3), a
  wait of 1.4 s after a strike (2.0); Star Lance 2.5 times its damage (1.25), Twin Lance 2.5 (1.5), Third Star 3.0
  (2.0). In the fight of R5 with the Bard and the Cleric, a party with the Mage deals between 0.85 and 1.1 times what it
  deals with the Rogue in the Mage's place; against three enemies standing together no more than 1.4 times.
- **R7. The words and the drawings say it.** Ballad: `Arcs of sound strike the nearest enemy twice; the party strikes
  faster.` Marching Beat: `The party strikes faster still.` Held Note: `The song goes on, and the party strikes faster
  for longer.` Crescendo: `Three waves, each bigger, hit the nearest enemy; the party hits harder.` Standing Ovation:
  `After the loudest wave the party hits harder still.` Feel the Beat: `The beat makes the whole party hit harder too.`
  Tune Up: `The welder tunes every ally's gear, and they strike faster.` Nothing drawn for these says healing or a
  shield. The haste of Ballad, Marching Beat and Held Note is one picture on each ally a song, not three on top of each
  other: plainer for Ballad alone than with Marching Beat, and held longer with Held Note.
- **R8. The hours stay in their windows** (`tools/tests/runs/test_sim_hours.py`), its tables recorded again. In the
  lead's trial with everything here and 389's start, the guardians fell at hours 0.37, 2.0, 5.1 and
  11.4. The Bone Lord's window may begin at 4.5 (5.0 today) until 395 sets the guardians anew.

## Interfaces

```gdscript
# sim/defs/hero_class_def.gd
@export var heal_per_level: int  # 0 for classes that do not heal
```

## Acceptance

In `tests/acceptance/test_394_healers_heal_and_supports_help.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_healing_grows` | every class's healing at levels 1, 24 and 45, plain and with Sharp Blades; a heal strike, a prayer, a shield and a Judgment follow it; the hero window's number |
| R2 | `test_r2_the_songs` | the table above against the data; in a fight every ally is hasted by a level 1 Ballad, and Held Note and Marching Beat together give the stronger haste for the longer time |
| R3 | `test_r3_tune_up` | every ally hasted at the weld; Readout's numbers |
| R4 | `test_r4_supports_do_not_heal` | every effect of every ability and augment of the two; no healing in the Bard's window |
| R5 | `test_r5_what_a_support_adds` | as said, over three seeds |
| R6 | `test_r6_the_mage_keeps_up` | the numbers, and both comparisons over three seeds |
| R7 | `test_r7_words_and_pictures` | the sentences; one haste picture an ally a song, with one, two and all three of the haste effects |
| R8 | the hours' test | recorded again, inside the windows |

For Zak's playtest: whether the Bard reads as the one that makes the others faster and stronger.

## Notes for the lane

- `docs/combat/bard.md` and `tinker.md` list what each augment draws; `game/effects/classes/bard_look.gd`,
  `bard_ballad.gd`, `bard_bassline.gd` and `tinker_welder.gd` draw them. A haste event says which ability it came of, not
  which augment: the ability as the fighter holds it does.
- `tests/support/classes/` holds the lists of what every class's abilities do.
- `test_392` lists by name the statuses every ability puts on: the augments that change here change there.
- Record the games and the hours once, after the behaviour is in and read (`python tools/dev.py record`,
  `python -m tests.runs.test_sim_hours` from `tools/`).
- Saved talents name their augments. No old save has to load; add no conversion.
- Older tests that hang on how strong the party is are fitted to it again, keeping what they claim: the levels that lose
  to a guardian and beat it (`test_020` R5), the minute the middle seed beats the first (`test_036` R6), the weak Bone
  Lord a bare party loses to and each class's nodes beat (`test_380_every_class`). 395 fits them once more.
- `test_380_every_class` also asks that a grown party uses every ability. Mend waits for an ally below 70% of its health,
  which grown healing no longer lets happen on that easy stage: play a stage that hurts, and leave the count of 5.
- Tests that count a blow for whoever struck it (`test_045`, `test_240` R4, `test_321` R2) meet a Bard whose haste the
  tally credits: they count as the tally does, or play a party without a support when buffs are not what they are about.

## Out of scope

The guardians, the time limit, the Cleric's and the Witch Doctor's own abilities, the Rogue, the tally (393).

## Paths

- `sim/defs/hero_class_def.gd`, `sim/combat/combatant.gd`
- `data/heroes/`, `data/abilities/ballad.tres`, `crescendo.tres`, `bassline.tres`, `arc_welder.tres`, `scan_beam.tres`,
  `star_lance.tres`
- `game/effects/classes/`, `game/ui/windows/hero_stats_tab.gd`, `game/dev/`, `assets/sprites/ui/`
- `tests/`, `tools/tests/runs/`
- `docs/combat/`, `docs/style-bible.md`, `docs/architecture.md`, `docs/guides/`, `docs/balance.md`, `docs/wiki/`
- `specs/394-healers-heal-and-supports-help/`

## Open questions

None.
