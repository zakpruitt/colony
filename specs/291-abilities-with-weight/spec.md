# 291 — Abilities with weight

- **Status:** landed, provisional
- **Milestone:** Combat feel
- **Depends on:** 146, 147, 151, 153, 156, 158, 162, 163 (the classes' drawers), 175
- **Pull request:** [#294](https://github.com/zakpruitt/colony/pull/294)

## Intent

All 32 hero abilities were photographed in motion and rated. The strongest (Star Lance, Judgment,
Sunburst) have a wind-up you notice, one clear moment of impact and something left behind; the weakest
land as a few thin pixels and the same white dot as any other hit. This pass keeps every ability's idea
and figure and gives the weakest ones of each class that moment, and gives all of them a shared sign that
a cast is coming and a hit that looks as heavy as it is. It changes only what is drawn.

## Requirements

- **R1. A cast is seen coming.** While any of the 32 abilities winds up, two short runs of light in its
  tone close along the floor on the caster's feet; at the use they are thrown out again. A heavy ability's
  start further out than a light one's. They go at once if the caster falls or is stunned, or the fight ends.
- **R2. A heavy blow looks heavy.** An ability's hit of at least 1.5 times its striker's damage opens a
  black bite where it lands, with hot spikes standing out of it. A lighter hit keeps the small flash, and
  so does a heavy one while more than two contacts show at once.
- **R3. Skyfall lands.** A crown of five flame tongues, the middle one over 30 pixels tall, stands where
  the Knight lands on the first frame and tears off the floor within 0.34 s.
- **R4. Whirl of Coals ends.** At its heavy blow the ring of fire flies apart outward in pieces.
- **R5. Fan of Knives fans.** Each knife leaves its line in the air for a moment after it has landed.
- **R6. Comet Fall lands.** Its head and tail are larger, and a fan of straight rays is thrown up from
  where it lands, gone within 0.32 s.
- **R7. Skyward Volley rains.** Arrows come down with a long streak behind them, a white line stands where
  each goes in, and the stuck shaft is in the class colour before it dims.
- **R8. Pounce tears.** The claw marks are 20 pixels tall or more, three pixels wide at the waist with a black
  edge behind each cut as they open.
- **R9. Ballad reaches.** Each landing opens an arc out of the target's far side.
- **R10. The Sentry shoots.** A shot's streak has the class colour either side of it, and a square opens
  round where it goes in.
- **R11. The Witch Doctor finds what flies.** Pinprick's pins, Soul Siphon's coil and Hex Swarm's orbit and
  mark are on a floating enemy's figure, not on the floor beneath it.
- **R12. Consecrate flares.** At each landing thin rays of light stand up along the strip, from its middle
  outward, and are gone within 0.3 s.

## Interfaces

None that another spec relies on. `DrawerFighters.hover_of(id: int) -> float` is new, and
`DrawerCanvas.dark` is the black every look cuts with.

## Acceptance

`tests/acceptance/test_291_abilities_with_weight.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_cast_is_seen_coming` | the light closes, is thrown, is wider when heavy, and is lost with its caster |
| R2 | `test_r2_a_heavy_blow_looks_heavy` | black and reach for a heavy hit, none for a light one or in a crowd |
| R3 | `test_r3_skyfall_lands` | the crown's height at the landing, and its end |
| R4 | `test_r4_whirl_of_coals_ends` | fire beyond the ring, above the floor, only after the heavy blow |
| R5 | `test_r5_fan_of_knives_fans` | lines between hand and target once the knives have landed, then none |
| R6 | `test_r6_comet_fall_lands` | light high over the landing, then none |
| R7 | `test_r7_skyward_volley_rains` | the streak's length and the white line |
| R8 | `test_r8_pounce_tears` | the mark's height and its black |
| R9 | `test_r9_ballad_reaches` | light past the target's far side |
| R10 | `test_r10_the_sentry_shoots` | the streak's sides and the square |
| R11 | `test_r11_the_witch_doctor_finds_what_flies` | each look's place against a flying monster |
| R12 | `test_r12_consecrate_flares` | rays over the strip clear of any fighter, then none |

For Zak's playtest: whether each reads at a glance in a crowded fight, and whether the caves stay dark.

## Out of scope

Figures, poses, timings, damage, sounds, the monsters' abilities and the status marks.

## Paths

- `game/effects/`
- `docs/style-bible.md` (Effects sections), `docs/architecture.md`, `docs/wiki/`
- `tests/acceptance/test_291_abilities_with_weight.gd`, and the class look tests it moves (146, 147, 163)

## Open questions

None.
