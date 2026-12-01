# 147 — The Ranger's abilities, drawn

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143
- **Pull request:** [#148](https://github.com/zakpruitt/colony/pull/148)

## Intent

The Ranger's four abilities are drawn today with old spell kinds lent by other classes (an arrow, a
volley, a streak, thorns) in the master palette. This spec gives each the look the ability sheet has
for it (`specs/143-a-drawer-for-each-class/sheet/`, `ABIL.ranger[0]` to `[3]` with their
`plus('ranger', …)` passes, and each card's words), and a look to every later landing its augments
add. Everything is streaks and growing things in the Ranger's three colours and white. After it
nothing of the Ranger's is drawn by the old spell kinds.

## Requirements

Times are game seconds; sizes are pixels unless a radius in tiles is named, and a radius is always the
one the hero holds. Where a number is not given here it is the sheet's script's.

- **R1.** The Ranger's drawer takes all four of its abilities; `SpellEffects`, `AbilityEffects`' use
  ring and `LaterEffects`' plain look draw none of them (spec 143, R2).
- **R2. Longshot.** Through the wind-up the arrow is lit on the string: a hot point at the bow that
  grows. At the use a streak crosses from the bow to the target in under 0.1 s and fades from its
  tail; the arrow stays in the target, a short hot line with a dim shaft, quivering for half a second
  and gone after 1.5 s (it goes with the target if it dies); leaves fall along the streak's path, a
  dozen, drifting, and sparks fly from the target.
- **R3. Longshot's augments.** Split Shaft: a second, thinner streak at its landing and a second arrow
  left beside the first. Pierce: the streak carries on past the target to its radius and each fighter
  it passes throws sparks. Thorn Burst: at its landing short thorns stand up from the floor across its
  radius, grown in 0.15 s and held 0.5 s. Leaf Whirl: for as long as its patch lasts leaves circle low
  over the floor across its radius, and at each landing they flare hot. Pinning Arrow shows through
  the status marks.
- **R4. Skyward Volley.** At the use a streak goes up from the bow into the dark. Marks blink on the
  floor across the radius where the arrows will come down, two a landing. At each landing arrows come
  down as steep streaks onto their marks and stay stuck in the floor, short dim shafts with a hot nock,
  for 2 s; sparks and a leaf or two at each.
- **R5. Skyward Volley's augments.** Second Flight: its three more landings are drawn the same. Wide
  Sky: marks and arrows spread across the wider radius. Last Arrow: one arrow, twice as thick, with a
  ring of the class colour opening where it lands. Barbed Heads and Pinned Down: the stuck shafts
  across their patch stay for as long as the patch lasts, hot at the nock at each landing.
- **R6. Pounce.** At the use a short rising note of two rings leaves the Ranger (the whistle), and the
  beast leaves its heel as a streak along the floor to the target, arcing up at the end; two claw
  marks, each three short parallel cuts, cross on the target one after the other, the second at the
  ability's second bite; then a dimmer streak bounds home in two hops. The beast drawn at the Ranger's
  heel does not move.
- **R7. Pounce's augments.** Third Claw: a third claw mark at its landing. Second Beast: a second
  streak leaves for the nearest other enemy and claws it twice. Howl: a ring opens from the Ranger's
  heel and a short rising ring over each ally it reaches. Rend and Maul show through the status marks.
- **R8. Thornsnare.** At the use vines climb out of the floor round the target, four to six of them,
  wavering as they grow to shoulder height over 0.4 s, and hold it; their tips bloom, a hot pixel with
  a dim cross, a moment before the snare's later landing; at that landing the thorns bite inward
  (short hot lines from each vine toward the target) and the vines sink over 0.3 s.
- **R9. Thornsnare's augments.** Spreading Roots: vines stand across the wider radius, not only round
  the target. Second Bloom: the vines stay and bloom and bite a second time at its landing. Briar
  Patch: for as long as its patch lasts low briars stand across its radius, biting at each landing.
  Healing Blossom: a bloom opens over each ally it mends and a leaf drifts up from it. Open Wounds
  shows through the status marks.
- **R10.** A look whose ability lands on no one is not drawn; what waits on the fight (marks on the
  floor, vines, a patch's shafts and briars) ends at the fight's end, and a streak, an arrow coming
  down and a claw mark already begun play out (spec 143, R5).
- **R11.** A fight of four Rangers using all four abilities with every node held keeps the 95th
  percentile frame within a millisecond of the same fight on `dev`. No look measures text, searches
  the tree or builds an array, a string or a callable each frame or each hit.
- **R12.** `docs/style-bible.md` (Ability drawers) lists the Ranger's four looks in a line each, and
  `docs/wiki/combat.html` says what each looks like.

Where a look cannot be told from the one beside it in a real fight the lane says so with the shot; it
does not redesign it.

## Interfaces

None new. `ClassDrawer` gains no public method (it has 19 of gdlint's 20). `ranger_drawer.gd` is held
under 600 lines: an ability's look may live in a file of its own beside it
(`game/effects/classes/ranger_pounce.gd`, a `RefCounted` the drawer hands its act to).

## Acceptance

In `tests/acceptance/test_147_the_rangers_abilities_drawn.gd`. Each test plays a real fight (a Ranger,
its nodes set as the row says) and reads the drawer's acts, sparks and recorded pixels.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_drawer_takes_all_four` | `abilities()` is the Ranger's four; in a fight using each, no spell particle, use ring, plain mark or burst is theirs |
| R2 | `test_r2_longshot` | A point at the bow in the wind-up; at the use a streak from the Ranger to the target, gone in 0.3 s; an arrow act at the target for 1.5 s that ends when the target dies; leaves begin along the path |
| R3 | `test_r3_longshots_augments` | Split Shaft: a second streak and arrow at its landing. Pierce: the streak ends at its radius past the target. Thorn Burst: thorns on the room's floor across its radius. Leaf Whirl: a whirl act for the patch's ticks, hot at each landing |
| R4 | `test_r4_skyward_volley` | A streak up at the use; marks on the room's floor within the held radius before the first landing; at each landing arrows begin above and end on marks, and shafts stay 2 s |
| R5 | `test_r5_volleys_augments` | Second Flight: six landings drawn. Wide Sky: marks further out. Last Arrow: one thicker arrow and a ring at its landing. Barbed Heads: shafts last the patch's ticks |
| R6 | `test_r6_pounce` | Two rings at the Ranger at the use; a streak from the heel to the target; a claw mark at the use and a second at the second bite; a streak home after; the `pet` part where it was |
| R7 | `test_r7_pounces_augments` | Third Claw: a third mark. Second Beast: a streak to another living enemy and two marks on it, none when it is the only enemy. Howl: a ring at the heel and one over each living ally |
| R8 | `test_r8_thornsnare` | Four to six vine acts round the target, their tops no higher than its shoulder, held until the later landing; blooms before it; bites at it; gone 0.3 s after |
| R9 | `test_r9_thornsnares_augments` | Spreading Roots: vines across the wider radius. Second Bloom: vines outlast the first bite and bite again. Briar Patch: briars for the patch's ticks. Healing Blossom: a bloom over each living ally mended |
| R10 | `test_r10_nothing_for_no_one_and_ended_with_the_fight` | A landing on a dead room draws nothing; marks, vines and a patch's shafts end with the fight, an arrow in the air plays out |
| R11 | none | The lane's measurement, in its report |
| R12 | none | Zak reads the pages |

For Zak's playtest: the lane shoots each of the four abilities in the showcase's `ranger_actions`
moment or a throwaway scene (a sequence through each, bare and with every node), at both rooms, crops
3x and sets each beside its card rendered from the sheet. It says what it saw.

## Out of scope

- The body's moves, the wind-up glow, names, numbers and status marks.
- Moving, hiding or animating the beast at the Ranger's heel (its `pet` part): a later lane with the
  turret and the drone.
- What a hit leaves on its target, the shake of the screen, a flash of light on the cave.
- The other classes' drawers, `SpellEffects.KINDS` and the old class files (left unused).
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/ranger_drawer.gd`, and new `game/effects/classes/ranger_*.gd` with their `.uid`
- `tests/acceptance/test_147_the_rangers_abilities_drawn.gd`, and its `.uid`
- Tests that pin how the Ranger's abilities are drawn today may follow, for those abilities alone:
  `tests/acceptance/test_129_the_ranger_moves_over.gd` (its "each ability is seen" asserts read the
  drawer in place of `SpellEffects.KINDS`), `tests/acceptance/test_128_later_effects_seen.gd`,
  `tests/acceptance/test_056_abilities_on_screen.gd`, `tests/unit/abilities_on_screen_test_base.gd`
  (the lane lists each assert it changed and why)
- `game/dev/showcase_class_moments.gd` (only if the Ranger's moment needs it)
- `docs/style-bible.md` (Ability drawers only), `docs/wiki/combat.html`

## Open questions

None.
