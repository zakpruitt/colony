# 384 — A beaten party steps back

- **Status:** landed, provisional
- **Milestone:** What there is, made clean
- **Depends on:** 005, 014, 049, 342, 352
- **Pull request:** [#385](https://github.com/zakpruitt/colony/pull/385)

## Intent

On 2026-12-26 Zak asked for the code and the mechanics there are to be made very clean. A beaten party
stands up on the area's last safe stage, whoever is in it by then. That is a step back for the party that
made the stage safe. Any other can be stood up again and again on a stage it cannot hold:

- Four new heroes of level 1 swapped in on stage 12 of an area safe to 12 fall there 411, 564 and 103 times
  in three game hours (two by the clock) on three seeds. On one of them nobody gains a single level.
- Four of level 6 sent up to stage 3 of that area fall once on stage 5, are stood up on stage 12, deeper than
  what beat them, and fall there 162, 87 and 36 times in an hour and a half of the game.
- Closing the game does the same without a wipe, as a load stands the party up on its last safe stage. Saved on
  stage 3 with Auto off, those four fall 169, 103 and 67 times on stage 12: a night away is spent dying.

After this a party that is beaten on a safe stage goes a stage further back, and on until it finds one it
can hold. The first four fall 24, 21 and 21 times and are level 13 or 14, the second 8, 11 and 9 times, all on
stage 5, a guardian's, and the third not once. A party left where it belongs does not drift: with Auto off, four
of level 8 to 10 on stage 8 fell at most once in twelve game hours, a night by the clock, on each of nine seeds
and levels.

## Requirements

- **R1. One stage back.** A beaten party stands up on the last safe stage nearer the top than the one it fell on,
  which is its target then, as today. Past the safe stage nothing changes. On a safe one it is the stage
  before, and on stage 1 that stage. The area's safe stage itself is what it was. (In place of 005's R11 for
  a party beaten on a safe stage.)
- **R2. A guardian's own stage.** A party beaten by the guardian of a safe stage stands up on that stage,
  as today: it keeps from the guardian afterwards (049), and can hunt the rest of the stage.
- **R3. Its way up is not forgotten.** A party beaten on its way to a stage nearer the top still goes there,
  also past the guardian that beat it: it stands up on the near side of it. (In place of 224's R2, by which it
  stayed below.) A target asked for while it is down wins, as today.
- **R4. A saved game does the same.** A load stands the party up on the last safe stage, or on its target
  where that is nearer the top; one saved while the party is down loads where it would have stood up, with
  the target it would have had. The save's format is what it was.
- **R5. The screen says so.** The road's tooltip names the stage a wipe comes back to on every stage; the
  journal says `falling back to` it, or `regrouping there`; the stage list says `safe, the party falls back
  here` of the safe stage only while that is so, and `the last safe stage` otherwise; the place panel's `Safe`
  says `past it, a wipe sends the party back there`.
- **R6. A party that holds its stages notices nothing.** The hours of the measured player do not move. Of the
  recorded games two do: the parties sent at the last two guardians without a talent or an upgrade, which fall on
  the safe stage before it too, stand on the one before that at the end.

## Interfaces

```gdscript
# Arrival
static func stage_after(fell: int, safe: int, to_guardian: bool) -> int  # the rule, once
# Expedition
func falls_back_to() -> int  # by that rule: if it were beaten now, or, while it is down, where it will stand
# GuardianWariness
static func holds_guardian(monsters: Array[Combatant]) -> bool
```

## Acceptance

Tests in `tests/acceptance/test_384_a_beaten_party_steps_back.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_it_steps_back_to_the_last_safe_stage_before` | fallen on 1, 3, 12, 13 and 14 of an area safe to 12 |
| R1 | `test_r1_a_weak_party_finds_the_stage_it_can_hold` | four of level 6 on stage 12 for half an hour |
| R2 | `test_r2_one_its_guardian_beat_stays` | on the guardian of 5, safe to 12 and to 4 |
| R3 | `test_r3_one_on_its_way_up_goes_on_up` | beaten on the way up, on the way down, and sent elsewhere while down |
| R4 | `test_r4_a_saved_game_stands_it_up_where_it_was_sent` | saved while hunting, and while down |
| R5 | `test_r5_the_screen_says_so` | the tooltip, the journal and the stage list |
| R6 | `tools/tests/runs/test_sim_hours.py`, `tests/recorded/` | the milestones and the recorded games |

## Out of scope

Auto raising the target of a party sent nearer the top. How often a party tries a guardian it cannot beat.

## Paths

`sim/expedition/`, `sim/area_save.gd`, `game/hud/`, `tests/`, `docs/`,
`specs/384-a-beaten-party-steps-back/`, `specs/README.md`

## Open questions

None.
