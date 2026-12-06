# 173 — The party waits short of a gate being opened

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 165, 171
- **Pull request:** —

## Intent

Spec 171 moved a gate's opener clear of the gate. Its shots showed what was left: the simulation
has the party's front at the gate itself while it is worked, so the front hero (the Knight, in a
fresh party) stands on the gate, behind a locked gate's bars and over a rune seal, on top of the
ladder's hole. Whoever is not opening it should wait on the party's side, behind the opener, so the
gate is seen whole with one hero at work on it.

## Requirements

- **R1. The party lines up behind the opener.** While a side path's gate is being worked, every
  living hero other than the opener stands behind the opener on the side the party came from, in
  the party's order from the front: the first `QuestProps.WAIT_GAP` (14 pixels, tunable) behind the
  opener, each next one `WAIT_GAP` behind the one before, on the gate's floor. None keeps the place
  the simulation has it at (16 pixels apart from the gate's middle, those places fell 3 pixels from
  the waiting ones). Nobody is put beyond the end of the room's floor (the span the opener's place
  is kept in): heroes that would be stand at its end. The places are worked out when the simulation
  ticks or the worked gate changes, not for each hero each frame.
- **R2. They face the gate** while they wait there.
- **R3. It ends with the work.** When the gate opens, or the work stops for any reason (a fight, a
  wipe, a change of stage or area), every hero heads for where the simulation has it, moving as
  heroes already do when their goal changes: nobody jumps. A world that is catching up places them
  at once.
- **R4. Nothing else changes.** The opener's place and work, a quest's workers and sitters
  (`QuestStage`), a sealed gate the party cannot open, the camp, the fallen, and every test are as on
  `dev` but for an assert on a waiting hero's place at a gate, each listed in the pull request.
- **R5. It looks right.** The lane shoots a locked gate, a rubble and a rune seal being worked, over
  a ladder's top and at a tunnel's mouth, in two areas at both rooms, crops 3x under `.shots/173/`,
  and says whether the gate is seen whole and the waiting heroes read as waiting.
- **R6.** `docs/wiki/loop.html` says where the party waits while a gate is opened.

## Interfaces

```gdscript
# QuestProps
## Pixels between one hero waiting at a gate and the next.
const WAIT_GAP: float = 14.0
```

`quest_props.gd` has 20 public methods, gdlint's cap: `goal_for` answers for the waiting heroes; add
no public method.

## Acceptance

In `tests/acceptance/test_173_the_party_waits_short_of_a_gate.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_nobody_stands_on_a_gate_being_worked` | For each kind of gate in a real stepped run, once the heroes have arrived: every living hero but the opener stands behind it, `WAIT_GAP` apart in party order (the expected places written out in the test as numbers from the gate's middle, not worked out by a copy of the code), on the floor, inside the room's floor; a dead hero is not placed and the next closes up; walked from both sides; the places are worked out once a tick (a counter the test reads) |
| R2 | `test_r2_they_face_the_gate` | Each waiting hero faces the gate |
| R3 | `test_r3_it_ends_with_the_work` | The gate opens: within a second each hero is where the simulation has it, and no hero moved more than a run's step in one frame; the same when a fight interrupts; a catching-up world places them at once |
| R4 | none new | The suite, each changed assert listed |
| R5 | none | The shots, in the lane's report |
| R6 | none | Zak reads the page |

## Out of scope

- Anything in `sim/` or `data/`: where the simulation has the party does not change.
- The gates' sheets and sizes (a taller rubble is Zak's); the opener's place; quests' workers.
- A gate that stands closed and unworked as the party passes.

## Paths

- `game/world/quest_props.gd`, and `game/world/world.gd` only if facing cannot be given otherwise
  (no new public method there either)
- `tests/acceptance/test_173_the_party_waits_short_of_a_gate.gd`, and its `.uid`
- `tests/acceptance/test_094_gates_and_caches_in_the_world.gd`, `tests/acceptance/test_171_review_follow_ups.gd`
  and any other test that asserts a waiting hero's place at a gate: that assert only
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `docs/wiki/loop.html`

## Open questions

None.
