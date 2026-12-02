# 153 — The Mage's abilities, drawn

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143, 146, 147, 151
- **Pull request:** [#156](https://github.com/zakpruitt/colony/pull/156)

## Intent

The Knight's, the Ranger's and the Rogue's abilities are drawn by their own drawers as the ability
sheet has them. The Mage's four still use old spell kinds in the master palette, under a big pale
flash. This spec gives each the look the sheet has for it
(`specs/143-a-drawer-for-each-class/sheet/`, `ABIL.mage[0]` to `[3]` with their `plus('mage', …)`
passes, and each card's words), and a look to every later landing its augments add. Everything is
starlight: thin lines, four-pointed stars and rings in the Mage's three colours and white. After it
nothing of the Mage's is drawn by the old spell kinds.

## Requirements

Times are game seconds; sizes are pixels unless a radius in tiles is named, and a radius is always the
one the hero holds. Where a number is not given here it is the sheet's script's.

- **R1.** The Mage's drawer takes all four of its abilities; `SpellEffects`, `AbilityEffects`' use
  ring and heavy blow, and `LaterEffects`' plain look draw none of them (spec 143, R2).
- **R2. Star Lance.** Through the wind-up short rays fall inward to the orb at the staff's tip and a
  thin dim dashed line marks the aim from the orb to the target. At the use a straight beam joins orb
  and target, wide then thinning, gone in 0.4 s; a four-pointed flash stands on the target, its arms
  shrinking over 0.35 s; seven twinkles are left along the beam's path and go out one by one within a
  second.
- **R3. Star Lance's augments.** Piercing Light: a small four-pointed flash on each fighter beside the
  target that it struck. Twin Lance and Third Star: a thinner beam and a flash at each one's landing.
  Lingering Glare and Blinding show through the status marks.
- **R4. Comet Fall.** At the use a ring on the floor marks where the comet will land, across the
  radius; the comet comes down a steep line onto it, a white head with a bright tail and motes
  shedding off it, arriving at the ability's landing; there a wave runs along the floor, sparks fly,
  and a crater is left: a short glowing line on the floor that dims over 1.5 s.
- **R5. Comet Fall's augments.** Bigger Comets: the ring, the wave and the crater span the wider
  radius. Fourth Comet: a second comet, marked and falling the same, at its landing. Craters: the
  crater stays for as long as its patch lasts and flares hot at each of its three landings. Smoulder:
  at its landing flames stand up from the crater across its radius for half a second. Impact shows
  through the status marks.
- **R6. Orbit Darts.** At the use five stars are circling the Mage on a faint flat ring, each trailing
  three dimmer points; at each of the ability's five landings one peels off, curves up and into the
  target and ends there in a spark, the last with a larger flash. A star that has left is no longer on
  the ring.
- **R7. Orbit Darts' augments.** Seven Stars: seven circle, and the two more leave at their landings.
  Scatter: each dart's spark is drawn on every fighter beside the target that it struck. Supernova: at
  its landing a ring of light opens across its radius from the target with a four-pointed flash.
  Star Ward: a ring of small stars circles the Mage for as long as its shield lasts. Guiding Star
  shows through the status marks.
- **R8. Eventide Rift.** At the use two rings open round the target, one inside the other and turning
  opposite ways, the outer a little flattened; rays fall into them; they hold until the ability's
  later landing (the burst), closing just before it; at the burst a cross of light snaps out from the
  middle, as wide as the radius, and thins over 0.3 s, with a halo and sparks; then a dozen motes of
  star dust drift down. The target itself is not squeezed or moved.
- **R9. Eventide Rift's augments.** Wider Rift: rings and cross span the wider radius, and a third,
  dim ring stands outside the two. Collapse: a second, smaller cross at its landing. Star Dust: for
  as long as its patch lasts dust keeps drifting down across its radius, brighter at each of its three
  landings. Afterglow: a small star rises over each ally it reaches. Drawn In shows through the status
  marks.
- **R10.** A look whose landing reaches no one is not drawn, decided from the events of the landing's
  tick and never from the simulation's state now, so the landing that ends a fight is still drawn;
  what waits on the fight (the rift's rings, a crater's patch, the stars still circling, Star Ward)
  ends at the fight's end, and a beam, a comet in the air, a dart in the air and a cross already begun
  play out (spec 143, R5). A patch's look lasts past its last landing long enough for that landing to
  be seen, and a look kept for later landings lives until the last landing the hero holds for it.
- **R11.** A fight of four Mages using all four abilities with every node held keeps the 95th
  percentile frame within a millisecond of the same fight on `dev` (a pair measured the same day, one
  run at a time; the lane says what its baseline was). No look measures text, searches the tree or
  builds an array, a string or a callable each frame or each hit; a sprite's height is kept once per
  fighter; a shape that does not change (a ring's points, a flash's arms) is worked out once as its
  act begins; a ring, a beam and a cross are painted as runs, not a call a pixel; a full-tree use
  begins at most 4 acts.
- **R12.** `docs/style-bible.md` (Ability drawers) lists the Mage's four looks in a line each, and
  `docs/wiki/combat.html` says what each looks like.

Where a look cannot be told from the one beside it in a real fight the lane says so with the shot; it
does not redesign it.

## Interfaces

None new. `ClassDrawer` gains no public method and is not edited. `mage_drawer.gd` is held under 600
lines and 20 public methods: an ability's look lives in a file of its own beside it
(`game/effects/classes/mage_<ability>.gd`), as the Rogue's do.

## Acceptance

In `tests/acceptance/test_153_the_mages_abilities_drawn.gd` (held under 985 lines). Each test plays a
fight (a Mage, its nodes set as the row says) on the data's own timing, a landing at the tick the
data gives it, and reads the drawer's acts, sparks and recorded pixels.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_drawer_takes_all_four` | `abilities()` is the Mage's four; in a real fight using each, no spell particle, use ring, heavy particle, plain mark or burst is theirs |
| R2 | `test_r2_star_lance` | Rays and a dashed line between orb and target in the wind-up; at the use a beam from the orb to the target gone by 0.4 s; a flash with four arms on the target that shrinks; seven twinkles on the beam's path, fewer a moment later |
| R3 | `test_r3_lances_augments` | Piercing Light: a flash on a second enemy struck, none on one out of reach. Twin Lance and Third Star: a beam at each one's landing, with neither held none |
| R4 | `test_r4_comet_fall` | A ring on the room's floor across the radius before the landing; a comet act that starts above and ends on the ring at the landing's tick; a wave and sparks there; a crater that lasts 1.5 s |
| R5 | `test_r5_comets_augments` | Bigger Comets: the ring is wider. Fourth Comet: a second comet at its landing. Craters: the crater lasts the patch's ticks and is hot at each landing, the last too. Smoulder: flames at its landing |
| R6 | `test_r6_orbit_darts` | Five stars round the Mage at the use; one fewer on the ring after each landing; each dart ends at the target; the last landing's flash is the largest |
| R7 | `test_r7_darts_augments` | Seven Stars: seven, and seven leave. Scatter: a spark on a second enemy struck. Supernova: a ring across its radius at its landing. Star Ward: stars round the Mage for the shield's ticks, gone when it ends |
| R8 | `test_r8_eventide_rift` | Two rings round the target from the use to just before the burst, turning opposite ways; a cross as wide as the radius at the burst, gone 0.3 s after; dust begins and falls; the target's sprite is not scaled or moved |
| R9 | `test_r9_rifts_augments` | Wider Rift: wider rings and a third. Collapse: a second cross at its landing. Star Dust: dust for the patch's ticks. Afterglow: a star over each living ally reached |
| R10 | `test_r10_nothing_for_no_one_and_ended_with_the_fight` | A landing with no blow or status of its own in its tick draws nothing; a real stepped fight that ends on a later landing still draws it; rings, a crater's patch and circling stars end with the fight, a comet in the air plays out |
| R11 | none | The lane's measurement, in its report |
| R12 | none | Zak reads the pages |

For Zak's playtest: the lane shoots each of the four abilities in a throwaway scene (a sequence
through each, bare and with every node, the other heroes' abilities quieted), at both rooms, crops
3x, sets each beside its card rendered from the sheet and keeps the sheets under `.shots/153/`. It
says what it saw.

## Out of scope

- The body's moves, the wind-up glow, names, numbers and status marks.
- Squeezing, lifting or knocking back a target; the shake of the screen; a flash of light on the cave.
- What a hit leaves on its target beyond what is named here (the sparks of a hit are spec 152's).
- The other classes' drawers, `ClassDrawer`, `SpellEffects.KINDS` and the old class files.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/mage_drawer.gd`, and new `game/effects/classes/mage_*.gd` with their `.uid`
- `tests/acceptance/test_153_the_mages_abilities_drawn.gd`, and its `.uid`
- Tests that pin how the Mage's abilities are drawn today may follow, for those abilities alone:
  `tests/acceptance/test_139_the_starters_move_over.gd`, `tests/acceptance/starters_139_test_base.gd`,
  `tests/acceptance/test_057_lively_moves.gd`, `tests/unit/lively_moves_test_base.gd`,
  `tests/acceptance/test_056_abilities_on_screen.gd`, `tests/unit/abilities_on_screen_test_base.gd`,
  `tests/acceptance/test_128_later_effects_seen.gd`, `tests/acceptance/test_010_combat_effects.gd`
  (the lane lists each assert it changed and why in the pull request body; a replaced assert must
  still be able to fail: seen to fail with the drawer's landings switched off)
- Tests that use one of the Mage's abilities as "an ability no drawer takes" move to an ability of a
  class whose drawer takes nothing yet (one of the Cleric's; for a heavy blow, a heavy one of any such
  class), and nothing else in them changes:
  `tests/acceptance/test_076_one_pool_for_effects.gd` (its `_spell` probe's `star_lance`),
  `tests/colony_test.gd` (`_most_of_a_laying`'s lance, used by `test_137`; the file is at its line cap,
  so the change adds no line), `tests/acceptance/test_138_the_bard_moves_over.gd` (the same check: both
  ask that the spell budget still leaves room for another hero's spell, and their words follow the
  stand-in),
  `tests/acceptance/test_152_hits_in_deepglow.gd` (its heavy blow no drawer takes, Comet Fall, once
  spec 152 has landed), `tests/acceptance/test_143_a_drawer_for_each_class.gd`,
  `test_146_the_knights_abilities_drawn.gd`, `test_147_the_rangers_abilities_drawn.gd`,
  `test_151_the_rogues_abilities_drawn.gd` (only such a stand-in, if one is there)
- `game/dev/showcase_class_moments.gd` (only if the Mage's moment needs it)
- `docs/style-bible.md` (Ability drawers only), `docs/wiki/combat.html`, `docs/wiki/index.html`

## Open questions

None.
