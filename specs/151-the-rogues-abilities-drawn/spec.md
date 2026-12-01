# 151 — The Rogue's abilities, drawn

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143, 146, 147
- **Pull request:** [#151](https://github.com/zakpruitt/colony/pull/151)

## Intent

The Knight's and the Ranger's abilities are drawn by their own drawers as the ability sheet has them.
The Rogue's four still use old spell kinds in the master palette. This spec gives each the look the
sheet has for it (`specs/143-a-drawer-for-each-class/sheet/`, `ABIL.rogue[0]` to `[3]` with their
`plus('rogue', …)` passes, and each card's words), and a look to every later landing its augments add.
Everything is quick, close and red, and it leaves drops on the floor. After it nothing of the Rogue's
is drawn by the old spell kinds.

## Requirements

Times are game seconds; sizes are pixels unless a radius in tiles is named, and a radius is always the
one the hero holds. Where a number is not given here it is the sheet's script's.

- **R1.** The Rogue's drawer takes all four of its abilities; `SpellEffects`, `AbilityEffects`' use
  ring and `LaterEffects`' plain look draw none of them (spec 143, R2).
- **R2. Crossed Fangs.** At the use three afterimages of the dash, dim, thinning one after another,
  trail from the Rogue toward the target; two cuts cross on the target, the second at the ability's
  second cut; the cross stays on it for 0.6 s, hot then the class colour then dim, and drips: drops
  fall from it and stay on the floor a moment. The cross goes with the target if it dies.
- **R3. Crossed Fangs' augments.** Third Fang: a third cut, level, through the cross at its landing.
  Flurry: four short fast cuts at its four landings, each at another angle, each with a spark. Deep
  Cuts: the cross drips for as long as the bleed lasts. Opening and Exposed show through the status
  marks.
- **R4. Fan of Knives.** At the use five knives fly from the Rogue in a spread, each a short hot
  streak; three end in the target and stay in it (short dim hilts with a hot edge, 1.5 s, going with
  it if it dies), two stick in the floor short of it and stay 2 s. Those around the target within the
  radius that the ability struck each take a knife too.
- **R5. Fan of Knives' augments.** More Knives: a second fan at its landing. Knives in the Floor: the
  knives in the floor stay for as long as its patch lasts and flash hot at each of its three landings,
  a short cut rising from each. Barbed Tips, Pinning and Hamstring show through the status marks.
- **R6. Shadowstep.** At the use the Rogue goes up in smoke (a dozen dim puffs rising where it
  stands), a red streak runs along the floor from it to just behind the target, smoke rises there, and
  at the stab a short hot line enters the target from behind with a spray of drops out the front. The
  Rogue's figure is not moved or hidden.
- **R7. Shadowstep's augments.** Cull: a second, longer stab line at its landing, white-hot if the
  target died of it. Twist the Knife: the line turns a quarter and drops spray again at its landing.
  Smoke Bomb: smoke spreads low across its radius round the target and hangs 1.5 s. Slip Away: thin
  smoke trails off the Rogue for as long as its dodge lasts. Throat Cut shows through the status marks.
- **R8. Red Thread.** At the use a line runs from the Rogue's hand to the target and stays, sagging
  and swaying a little, drops falling from along its length to the floor; at the ability's later
  landing (the tearing out) it snaps taut and white, comes out of the target with a spray, and whips
  back to the Rogue in 0.2 s. The line follows both ends and ends if either dies.
- **R9. Red Thread's augments.** Barbed: three barbs flash hot along the thread at its three landings.
  Longer Thread: drops keep falling from the target for as long as that bleed lasts after the pull.
  Rip: a second, shorter tug and spray at its landing. Tangle: thin threads run from the target to
  each fighter it reached within its radius and go with the main thread. Snare shows through the
  status marks.
- **R10.** A look whose landing reaches no one is not drawn, decided from the events of the landing's
  tick and never from the simulation's state now, so the landing that ends a fight is still drawn;
  what waits on the fight (the thread, knives in the floor, hanging smoke) ends at the fight's end,
  and a cut, a knife in the air and a stab already begun play out (spec 143, R5). A patch's or a
  bleed's look lasts past its last landing long enough for that landing to be seen.
- **R11.** A fight of four Rogues using all four abilities with every node held keeps the 95th
  percentile frame within a millisecond of the same fight on `dev` (a pair measured the same day, one
  run at a time). No look measures text, searches the tree or builds an array, a string or a callable
  each frame or each hit; a sprite's height is kept once per fighter; a shape that does not change is
  worked out once as its act begins; a full-tree use begins at most 4 acts.
- **R12.** `docs/style-bible.md` (Ability drawers) lists the Rogue's four looks in a line each, and
  `docs/wiki/combat.html` says what each looks like.

Where a look cannot be told from the one beside it in a real fight the lane says so with the shot; it
does not redesign it.

## Interfaces

None new. `ClassDrawer` gains no public method and is not edited (spec 149's lane is changing how it
paints). `rogue_drawer.gd` is held under 600 lines and 20 public methods: an ability's look lives in a
file of its own beside it (`game/effects/classes/rogue_<ability>.gd`), as the Knight's and the
Ranger's do.

## Acceptance

In `tests/acceptance/test_151_the_rogues_abilities_drawn.gd` (held under 985 lines). Each test plays a
fight (a Rogue, its nodes set as the row says) and reads the drawer's acts, sparks and recorded pixels.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_drawer_takes_all_four` | `abilities()` is the Rogue's four; in a real fight using each, no spell particle, use ring, plain mark or burst is theirs |
| R2 | `test_r2_crossed_fangs` | Afterimages between the Rogue and the target at the use; one cut, then two that cross, on the target; the cross lasts 0.6 s and ends when the target dies; drops begin at it and reach the floor |
| R3 | `test_r3_fangs_augments` | Third Fang: a third cut at its landing. Flurry: four cuts at four landings. Deep Cuts: the cross lasts the bleed's ticks |
| R4 | `test_r4_fan_of_knives` | Five streaks leave the Rogue; three knives stay on the target 1.5 s, two on the room's floor short of it 2 s; a second enemy struck within the radius takes one |
| R5 | `test_r5_knives_augments` | More Knives: five more at its landing. Knives in the Floor: the floor's knives last the patch's ticks and are hot at each landing, the last too |
| R6 | `test_r6_shadowstep` | Smoke at the Rogue; a streak on the floor ending behind the target (the far side from the Rogue); a line into the target from that side at the stab; the Rogue's sprite where it was and visible |
| R7 | `test_r7_shadowsteps_augments` | Cull: a second line, white when its target died. Twist the Knife: the line at another angle at its landing. Smoke Bomb: smoke across its radius for 1.5 s. Slip Away: smoke at the Rogue for the dodge's ticks |
| R8 | `test_r8_red_thread` | A line from the Rogue to the target from the use to the later landing, its ends following both; drops begin along it; at the landing it is white and then gone within 0.2 s; it ends when the target dies |
| R9 | `test_r9_threads_augments` | Barbed: hot pixels on the thread at each of three landings. Rip: a second spray at its landing. Tangle: a thread to each other enemy reached, none to one out of reach. Longer Thread: drops at the target for the bleed's ticks |
| R10 | `test_r10_nothing_for_no_one_and_ended_with_the_fight` | A landing with no blow or status of its own in its tick draws nothing; a real stepped fight that ends on a later landing still draws it; thread, floor knives and smoke end with the fight, a knife in the air plays out |
| R11 | none | The lane's measurement, in its report |
| R12 | none | Zak reads the pages |

For Zak's playtest: the lane shoots each of the four abilities in a throwaway scene (a sequence
through each, bare and with every node), at both rooms, crops 3x, sets each beside its card rendered
from the sheet and keeps the sheets under `.shots/151/`. It says what it saw.

## Out of scope

- The body's moves (the dash, the hop back, the Rogue's place: its figure stays where the simulation
  has it), the wind-up glow, names, numbers and status marks.
- What a hit leaves on its target beyond what is named here, the shake of the screen, a flash of light.
- The other classes' drawers, `ClassDrawer`, `SpellEffects.KINDS` and the old class files.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/rogue_drawer.gd`, and new `game/effects/classes/rogue_*.gd` with their `.uid`
- `tests/acceptance/test_151_the_rogues_abilities_drawn.gd`, and its `.uid`
- Tests that pin how the Rogue's abilities are drawn today may follow, for those abilities alone:
  `tests/acceptance/test_139_the_starters_move_over.gd`, `tests/acceptance/starters_139_test_base.gd`,
  `tests/acceptance/test_057_lively_moves.gd`, `tests/unit/lively_moves_test_base.gd`,
  `tests/acceptance/test_056_abilities_on_screen.gd`, `tests/unit/abilities_on_screen_test_base.gd`,
  `tests/acceptance/test_128_later_effects_seen.gd` (the lane lists each assert it changed and why in
  the pull request body; a replaced assert must still be able to fail: seen to fail with the drawer's
  landings switched off)
- `tests/acceptance/test_076_one_pool_for_effects.gd` (only its `_spell` probe's ability, which is one
  of the Rogue's: it moves to an ability still drawn by `SpellEffects`, the Mage's `star_lance`)
- `game/dev/showcase_class_moments.gd` (only if the Rogue's moment needs it)
- `docs/style-bible.md` (Ability drawers only), `docs/wiki/combat.html`, `docs/wiki/index.html`

## Open questions

None.
