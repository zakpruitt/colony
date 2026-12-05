# 162 — The Bard's abilities, drawn

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143, 158, 160
- **Pull request:** [#164](https://github.com/zakpruitt/colony/pull/164)

## Intent

Six classes have their abilities drawn by their own drawers as the ability sheet has them. The
Bard's four still use old spell kinds (`BardEffects` and `SpellEffects`, in the master palette).
This spec gives each the look the sheet has for it (`specs/143-a-drawer-for-each-class/sheet/`,
`ABIL.bard[0]` to `[3]` with their `plus('bard', …)` passes, and each card's words), and a look to
every later landing its augments add. The Bard's rule is "waves and bars": arcs of sound, notes,
a staff of wavy lines and bars rising off the floor, in the Bard's three colours and white. After it
nothing of the Bard's is drawn by the old spell kinds. The drawer takes its landings from the
`LandingBook` (spec 160), as the other six do.

## Requirements

Times are game seconds; sizes are pixels unless a radius in tiles is named, and a radius is always the
one the hero holds. Where a number is not given here it is the sheet's script's. A **note** is the
sheet's note glyph (a 1x4 stem with a head and a flag, about 3x5 pixels) in the class colour with its
flag hot, swaying as it rises and blinking out at the end of its life.

- **R1.** The Bard's drawer takes all four of its abilities; `SpellEffects`, `BardEffects`,
  `AbilityEffects`' use ring and heavy blow, and `LaterEffects`' plain look draw none of them (spec
  143, R2). Its landings are told by a `LandingBook`.
- **R2. Ballad.** From the use until the last landing the hero holds for it, arcs of sound leave the
  Bard's instrument every 0.13 s and travel to the target, each a short arc open toward the target
  that grows as it travels and fades as it arrives, with motes rising off the Bard. At each landing
  that reaches the target a small halo stands on it for 0.45 s.
- **R3. Ballad's augments.** Third Verse and Encore: their landings are drawn as the base's (the arcs
  keep leaving until the last landing held, a halo at each). With Third Verse held, notes ride out
  among the arcs (the sheet's `plus('bard', 1)`). Marching Beat, Soothing Verse and Rousing Chorus:
  a note rises over each ally they reach; the rest shows through the status marks.
- **R4. Crescendo.** At the use three waves leave the Bard toward the target, each an arc open toward
  it, thicker and faster than the one before (1, 2 and 3 pixels thick), started so that each reaches
  the target as its landing is due; with each wave's start notes rise off the Bard (one, two, three).
  The loudest wave's landing, when it reaches the target, bursts there: a wave along the floor under
  the target and four notes thrown up (`plus('bard', 2)`). A wave whose landing reached no one fades
  where it is and does not burst.
- **R5. Crescendo's augments.** Fortissimo: a fourth wave, the thickest, and the burst is at its
  landing. Resonance: the burst's floor wave spans the radius, and each fighter beside the target it
  struck takes a spark. Echo: at its landing a wider wave rolls out along the floor from where the
  target stood, across its radius. Standing Ovation: a note rises over each ally it reaches. Deafen
  shows through the status marks.
- **R6. Earworm.** At the use a staff of three wavy lines grows from the Bard to the target over
  0.4 s, the middle line brighter, the waves moving; notes ride along it toward the target. It stays
  for as long as the ability has landings to come, and while it stands four notes circle the target's
  head. At each landing that reaches the target a note pops off it and a ring pulses on the floor
  under it. At the last landing held the staff pulls back over 0.2 s, a halo stands at the target's
  feet and six notes are thrown out from it. The target's body is not moved.
- **R7. Earworm's augments.** Stuck in the Head: the staff stands until its three landings more.
  Catchy: the floor ring spans the radius, and a note pops off each fighter beside the target it
  weakened. Singalong: at each of its landings a note pops off each fighter it struck. Off Beat and
  Dizzy show through the status marks.
- **R8. Bassline.** At the use a small wave along the floor at the Bard's feet, then a row of bars
  (three pixels wide, one every four pixels) races along the floor from the Bard toward the target,
  arriving as the landing is due: the bars at its front rise to 15 pixels with a hot top, those behind
  it stay low and jitter, and sparks are kicked up at the front. At the landing, when it reaches
  someone, a wave along the floor at the target and three notes thrown up; the bars fall over 0.6 s.
  A landing that reached no one lets the bars fall with no wave. The target is not thrown up.
- **R9. Bassline's augments.** Sub Bass: the wave at the target spans the wider radius. Reverb: at its
  landing bars rise again across its radius round where the boom was, and fall. Groove and Feel the
  Beat: a note rises over each ally they reach; Feel the Beat's shield shows through the shared
  shield look. The Drop shows through the status marks.
- **R10.** A look whose landing reaches no one is not drawn, decided from the events of the landing's
  tick by the `LandingBook`, never from the simulation's state now, so the landing that ends a fight
  is still drawn; a status counts as reaching, as a blow does. What waits on the fight (Ballad's arcs
  still leaving, Earworm's staff, the bars racing) ends at the fight's end, and a wave, a burst, a
  halo or notes already begun play out (spec 143, R5). A look kept for later landings lives until the
  last landing the hero holds for it.
- **R11.** A fight of four Bards using all four abilities with every node held keeps the 95th
  percentile frame within a millisecond of the same fight on `dev`; the lane times the drawer's
  advance and draw directly (95th percentile and the most, while waves, the staff and bars show),
  since a windowed run sits at its frame cap. No look measures text, searches the tree or builds an
  array, a string or a callable each frame or each hit; a sprite's height is kept once per fighter; a
  shape that does not change is worked out once as its act begins or when the drawer is made; arcs,
  lines and bars are painted as runs, not a call a pixel; notes come from a kept pool; a full-tree use
  begins at most 4 acts. Anything white and wide is kept thin: the glow pass shows it about three
  times as bright.
- **R12.** `docs/style-bible.md` (Ability drawers) lists the Bard's four looks in a line each, and
  `docs/wiki/combat.html` says what each looks like.

Where a look cannot be told from the one beside it in a real fight the lane says so with the shot; it
does not redesign it.

## Interfaces

None new. `ClassDrawer` and `LandingBook` gain no public method unless the lane says why in the pull
request (spec 160's allowance). `bard_drawer.gd` is held under 600 lines and under 20 public methods:
an ability's look lives in a file of its own beside it (`game/effects/classes/bard_<ability>.gd`), as
the Cleric's do. `BardEffects` is left in place (its removal is a later spec) but no longer draws any
of the four.

## Acceptance

In `tests/acceptance/test_162_the_bards_abilities_drawn.gd` (held under 985 lines). Each test plays
a real stepped fight (a Bard, its nodes set as the row says, allies standing where a buff is wanted)
on the battle's own timing and reads the drawer's acts, sparks and recorded pixels; events are told
by hand only where a case cannot be reached otherwise.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_drawer_takes_all_four` | `abilities()` is the Bard's four; in a real fight using each, no spell particle, `BardEffects` mark, use ring, heavy particle, plain mark or burst is theirs; a full-tree use begins at most 4 acts |
| R2 | `test_r2_ballad` | Arcs between the Bard and the target from the use, nearer the target a moment later; still leaving until the last landing, none after; a halo on the target at each landing |
| R3 | `test_r3_ballads_augments` | Encore: arcs and a halo at each of its landings. Third Verse: notes among the arcs. Rousing Chorus: a note over each living ally reached |
| R4 | `test_r4_crescendo` | Three waves of growing thickness that start apart and reach the target within its landings' ticks; a floor wave and notes at the target at the third landing; a wave whose landing reached no one makes no burst |
| R5 | `test_r5_crescendos_augments` | Fortissimo: four waves, the burst at the fourth. Resonance: a spark on a second enemy struck, none on one out of reach. Echo: a floor wave wider than the burst's at its landing |
| R6 | `test_r6_earworm` | A staff of three lines from the Bard to the target, longer a moment after the use; notes circling the target; a ring under the target at each landing; the staff gone after the last landing, a halo and notes there; the target's sprite not moved by the drawer |
| R7 | `test_r7_earworms_augments` | Stuck in the Head: the staff stands until the sixth landing. Catchy: a note off a second enemy weakened, none off one out of reach |
| R8 | `test_r8_bassline` | Bars on the room's floor between the Bard and the target whose tallest moves toward the target; a floor wave at the target at the landing; bars gone 0.6 s later; no wave when the landing reached no one |
| R9 | `test_r9_basslines_augments` | Sub Bass: a wider wave. Reverb: bars rise round the boom's place at its landing. Groove: a note over each living ally |
| R10 | `test_r10_nothing_for_no_one_and_ended_with_the_fight` | A landing with no blow or status of its own in its tick draws nothing; one that kills the target and ends the fight is drawn; the staff, the arcs still leaving and the racing bars end with the fight, a wave already begun plays out |
| R11 | none | The lane's measurement, in its report |
| R12 | none | Zak reads the pages |

For Zak's playtest: the lane shoots each of the four abilities in a throwaway scene with the whole
starting party standing (a sequence through each, bare and with every node, the other heroes'
abilities quieted), at both rooms, crops 3x, shoots Crescendo's waves, Earworm's staff and Bassline's
bars frame by frame, and keeps the sheets under `.shots/162/`. It says what it saw.

## Out of scope

- The body's moves (the Bard's strum and hop, the target swaying, dancing or thrown up), the wind-up
  glow, names, numbers, status marks and the shared shield look.
- What a hit leaves on its target beyond what is named here; the shake of the screen; a flash of
  light on the cave.
- The other classes' drawers, `ClassDrawer`, `LandingBook`, `SpellEffects.KINDS`, deleting
  `BardEffects` or the old spell kinds.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/bard_drawer.gd`, and new `game/effects/classes/bard_*.gd` with their `.uid`
- `tests/acceptance/test_162_the_bards_abilities_drawn.gd`, and its `.uid`
- Tests that pin how the Bard's abilities are drawn today may follow, for those abilities alone:
  `tests/acceptance/test_138_the_bard_moves_over.gd`, `tests/acceptance/test_057_lively_moves.gd`,
  `tests/unit/lively_moves_test_base.gd`, `tests/acceptance/test_056_abilities_on_screen.gd`,
  `tests/unit/abilities_on_screen_test_base.gd`, `tests/acceptance/test_128_later_effects_seen.gd`,
  `tests/acceptance/test_010_combat_effects.gd`, `tests/acceptance/test_152_hits_in_deepglow.gd`
  (the lane lists each assert it changed and why in the pull request body; a replaced assert must
  still be able to fail: seen to fail with the drawer's landings switched off; a failing test not on
  this list is a stop and a question)
- Tests that use Bassline as "an ability no drawer takes" or "a kind drawn as it is used"
  (`test_143`'s `UNTAKEN`, `test_152`'s `BASS`, `test_076`'s `_spell`, `tests/colony_test.gd`'s cast
  near line 948) move to a Witch Doctor ability that keeps what the case checks (`big_juju` and
  `hex_swarm` are heavy blows; the lane checks the kind is drawn as it is used where the case needs
  it), and nothing else in them changes
- `game/dev/showcase_class_moments.gd` (only if the Bard's moment needs it)
- `docs/style-bible.md` (Ability drawers only), `docs/wiki/combat.html`, `docs/wiki/index.html`

## Open questions

None.
