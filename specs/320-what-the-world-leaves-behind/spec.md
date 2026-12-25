# 320 — What the world leaves behind

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 010, 048, 076, 291, 298, 303, 307, 316
- **Pull request:** [#323](https://github.com/zakpruitt/colony/pull/323)

## Intent

A read of what is drawn in the world found things that outstay their moment or pay for it in the wrong
frame: a defeat's word over a party already up, a guardian's move that can raise a script error after a
stall, a shake over the fallen, and a death frame that reads a whole sheet pixel by pixel.

## Requirements

- **R1. The defeat's word goes when the party stands.** `WIPED` and `OUT OF TIME` last
  `Expedition.REVIVE_SECONDS` of game time, which is shorter in real seconds at the game's pace
  (`GamePace.real`): the word is gone by the frame the revival's light begins, at every pace the game runs.
- **R2. No look holds a node the pool has freed.** A guardian's blow that lands after its wind-up was
  skipped (a frame of more ticks than the world animates) raises no script error and shows its landing:
  Ember Breath pours its sweep. No guardian look reads a pooled node it kept without first knowing the pool
  still holds it; Quake, Royal Slam and Grave Chill are checked the same way.
- **R3. A lost fight stills the camera.** When the party is wiped, Quake's landing adds no more shake and
  its crack closes, so the camera comes to rest over the fallen party. The other landings (Royal Slam's
  ring, Grave Chill's shafts, Ember Breath's sweep) play out as they did before this spec: the blow that
  felled the party is seen, also when it and the wipe arrive in one frame.
- **R4. A blow lands once, when it falls.** A monster hidden in the frame its blow falls plays no landing
  later, when it is next shown.
- **R5. A death frame reads no sheet.** The colours a guardian's burst and a monster's body are drawn from
  are counted in one pass over the sheet, once a monster kind, when its sprite is first made; the frame a
  guardian dies in, and the frame a monster is first struck in, read no pixel.
- **R6. One way to burst again.** A guardian's later bursts wait as a quest's do, as nodes of the effect
  pool, so a stall or a change of place drops them; `CombatEffects` keeps no list of its own for them.
- **R7. No names, no work.** With fewer than two ability names on screen a frame does no work to keep names
  apart and builds no list for it.

## Interfaces

None that other work relies on. `FxPool`'s methods keep their signatures.

## Acceptance

`tests/acceptance/test_320_what_the_world_leaves_behind.gd`, one test for each requirement. R1 is shown at the
game's pace, not with the constant on both sides: `test_010_combat_effects.gd` (near line 381) and
`test_303_a_defeat_says_why.gd` (near lines 403 and 410) pin today's length and move with it. R2 plays a
second Ember Breath whose wind-up arrives in a frame of more than the catch-up limit and asserts the sweep
and an empty error log. R5 counts pixel reads, or times nothing: it shows the pass happened before the death.

## Out of scope

Any change to what an effect looks like when nothing goes wrong. The Bone Lord's spikes following its
sprite. Resting z's read from events. `sim/`.

## Paths

`game/effects/`, `game/entities/monsters/`, `tests/`, `docs/`, `specs/320-what-the-world-leaves-behind/`

## Open questions

None.
