# 299 — The last four, with weight

- **Status:** landed, provisional
- **Milestone:** Combat feel
- **Depends on:** 151, 153, 162, 291, 296
- **Pull request:** [#301](https://github.com/zakpruitt/colony/pull/301)

## Intent

Spec 291 gave the weakest abilities a moment of impact and left four it did not reach: the Rogue's Red
Thread and Shadowstep, the Mage's Orbit Darts and the Bard's Bassline. Each has a good idea and a thin
ending: the thread comes out with a small spray, the step's stab is a short line, a dart ends in a
spark, the bassline's boom is a wave on the floor. This pass gives each one clear moment the eye
catches in a crowded fight, in the manner of 291. It changes only what is drawn.

## Requirements

Every length is in world pixels and every time in seconds of play; the numbers are least sizes, and the
lane may go further where a shot shows it reads better. Each look keeps to its class's tone, cuts with
`DrawerCanvas.dark` where it needs black, and is gone when the times say.

- **R1. Red Thread is torn out.** At the tearing out the thread stands taut and white for at least
  0.08 s before it leaves, a black cut at least 14 long opens across the target along the thread's line
  with hot edges, and the spray is thrown back along the thread toward the Rogue, not only down. All of
  it is gone within 0.4 s of the tearing out.
- **R2. Shadowstep strikes from the dark.** At the stab a slash at least 22 long crosses the target from
  behind, black with a hot edge on its leading side, and for at least 0.1 s a dim shape of the Rogue in
  the class tone stands behind the target where the smoke rose. The Rogue's own figure is still not
  moved or hidden. Gone within 0.35 s of the stab.
- **R3. Orbit Darts land as stars.** Each dart leaves a streak at least 12 long behind it in its last
  third of flight, and ends in a four-pointed star at least 9 across; the last dart's is at least 15
  across. Each star is gone within 0.25 s.
- **R4. Bassline booms.** At the landing a column of bars stands at the target, the middle one at
  least 26 tall with a hot top, stepping down either side across the radius held, and a ring opens along
  the floor to that radius; the column is down within 0.4 s. Sub Bass makes both wider with its radius.
- **R5. Nothing else moves.** The four abilities' other parts (the thread's sag and drops, the step's
  smoke and streak, the ring of stars, the racing bars, every augment's look) and all 28 other
  abilities draw as before, and spec 296's rules for a crowded fight still hold for the new parts: where
  more than two contacts show at once, a new part that 291's R2 would hold back is held back the same.
- **R6. It costs nothing to speak of.** `python tools/dev.py perf --seconds=40` before and after: the
  effects' share of a frame is within what two runs of the unchanged code differ by, and no new frame
  over 8 ms is caused by the four.

## Interfaces

None that another spec relies on.

## Acceptance

`tests/acceptance/test_299_the_last_four_with_weight.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_red_thread_is_torn_out` | the white hold, the cut's length and its black, spray on the Rogue's side, then nothing |
| R2 | `test_r2_shadowstep_strikes_from_the_dark` | the slash's length and black, the shape behind the target, the Rogue's sprite where it was, then nothing |
| R3 | `test_r3_orbit_darts_land_as_stars` | the streak, each star's size, the last one's, then nothing |
| R4 | `test_r4_bassline_booms` | the middle bar's height, the steps, the ring's reach, wider with Sub Bass, then down |
| R5 | `test_r5_nothing_else_moves` | with none of the four in use, a fight's drawn effects are what the class look tests already pin; in a crowd the new parts are held back |
| R6 | the pull request | the two `perf` runs' numbers |

For Zak's playtest: whether each reads at a glance in a crowded fight, and whether the caves stay dark.

## Out of scope

Figures, poses, timings, damage, sounds, the monsters, the status marks, and any ability but these four.

## Paths

- `game/effects/classes/rogue_thread.gd`, `rogue_step.gd`, `mage_darts.gd`, `bard_bassline.gd`, and
  the shared drawer files beside them (`drawer_*.gd`, `landing_book.gd`, `*_look.gd`) where a new part
  needs a helper; a new small file there if one nears its cap
- `game/dev/showcase*.gd` only if a moment must change to show the four
- `tests/acceptance/test_299_the_last_four_with_weight.gd` (new), and the class look tests that pin the
  four (`test_151`, `test_153`, `test_162`, `test_291`, `test_296`) where a pinned number moves
- `docs/style-bible.md` (Effects sections), `docs/architecture.md`, `docs/wiki/combat.html`,
  `docs/wiki/heroes.html` and their media

## Open questions

None.
