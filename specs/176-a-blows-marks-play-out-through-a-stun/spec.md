# 176 — A blow's marks play out through a stun

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 170, 172
- **Pull request:** —

## Intent

A monster's blow leaves marks its script draws for a fraction of a second: the cave bat's arcs and
streak, the clay hound's jaw streaks, the slime's wave. Each script times them on the monster's own
clock (`MonsterBody.t`), and a stun stops that clock (spec 172). So a monster stunned just after its
blow keeps the marks frozen in the air for the whole stun, the bat's hanging where it swooped while
the bat rests at its hover height. After this spec a blow's marks finish in their own time whatever
happens to the monster, and then are gone.

## Requirements

- **R1. A blow has its own clock.** `MonsterBody.struck` is the seconds since the monster's last
  blow landed (`INF` before its first), counted by `MonsterLife` in the game's seconds every frame
  the monster is seen, stunned or not, and set to 0 as `landed` is told. Every script that times a
  mark from its blow reads `body.struck` in place of its own record of `body.t` at the blow. A
  script's idle and attack formulas keep `body.t` and `body.u`.
- **R2. Marks finish through a stun.** For every monster whose script draws a mark from its blow:
  stunned 0.05 s after the blow lands, the mark is drawn on the next frame, changes as it would
  have unstunned, and is not drawn once its life is over; nothing of it is drawn for the rest of
  the stun. A mark placed where the blow was struck stays there (the bat's arcs where it swooped).
- **R3. Marks finish through a death and are not left by a fight's end.** A monster killed just
  after its blow: its marks play out or end with its death as on `dev` (no change asked); a
  monster no longer seen draws none. The lane says in its report what `dev` does and keeps it.
- **R4. Unstunned, nothing changes.** A monster that is not stunned draws each mark at the same
  frames, places and colours as on `dev`: for each such monster, the pixels its script records
  (`MonsterMoves.recording`) through an attack and 1.5 s after are equal before and after, shown
  by a fingerprint a monster recorded on `dev` first. `test_161`'s fingerprints do not move.
- **R5. No new cost.** The blow's clock is one addition a frame for a monster seen; no script
  gains a call, a lookup or an allocation in `pose` or `draw`.
- **R6. Seen.** The lane shoots the cave bat, the clay hound and the slime, each stunned just
  after its blow, at 0.1 s and 0.6 s into the stun, at both rooms, crops them 3x under
  `.shots/176/` and says what each shows.
- **R7. The documents follow.** `docs/style-bible.md`'s "Monsters in Deepglow" says a mark is
  timed on `struck`; `docs/wiki/combat.html`'s line on a stunned monster drops what no longer
  holds; `docs/deepglow-roadmap.md` and `docs/wiki/roadmap.html` drop the leftover.

## Interfaces

```gdscript
# MonsterBody
## Seconds since its last blow landed, in the game's seconds; INF before its first. Runs on
## through a stun.
var struck: float = INF
```

## Acceptance

In `tests/acceptance/test_176_a_blows_marks_play_out_through_a_stun.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_blow_has_its_own_clock` | `struck` is `INF` before a blow, 0 as it lands, rises through a stun while `t` stands still |
| R2 | `test_r2_marks_finish_through_a_stun` | For each monster with a blow mark: stunned 0.05 s after, the recorded pixels of the mark change and are gone after its life; none after |
| R3 | `test_r3_a_death_is_as_before` | A monster killed just after its blow draws what `dev` drew |
| R4 | `test_r4_unstunned_marks_are_as_before` | The fingerprint of each monster's recorded pixels through an attack, equal to `dev`'s |
| R5 | none | The reviewer reads the diff |
| R6 | none | The shots |
| R7 | none | Zak reads the pages |

R4's test is written first and seen to pass on the unchanged code; R1 and R2 are seen to fail.

## Out of scope

- Any mark's look, life, colour or place; any pose; the stun's stars; heroes.
- Bits already shed (`MonsterBody.shed`): they fall on as on `dev`.
- Anything in `sim/` or `data/`.

## Paths

- `game/entities/monsters/` (`monster_body.gd`, `monster_life.gd`, `monster_moves.gd`'s comments,
  and each `<id>_moves.gd` that times a mark from its blow)
- `tests/acceptance/test_176_a_blows_marks_play_out_through_a_stun.gd`, and its `.uid`
- `tests/acceptance/` tests 144, 148, 150, 154 and 157 and `tests/support/`: what reads a script's
  own record of its blow (`_struck_at`, `_wave_at`), sets a hand-made body's blow or ages a mark by
  `t` reads, sets or ages `body.struck`; what each assert proves does not change, and each is
  listed in the pull request
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `docs/style-bible.md` (the monster section), `docs/wiki/combat.html`,
  `docs/deepglow-roadmap.md`, `docs/wiki/roadmap.html`

## Open questions

None.
