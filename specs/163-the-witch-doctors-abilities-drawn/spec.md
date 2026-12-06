# 163 — The Witch Doctor's abilities, drawn

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143, 160, 162
- **Pull request:** [#167](https://github.com/zakpruitt/colony/pull/167)

## Intent

After the Bard (spec 162) seven classes have their abilities drawn by their own drawers as the
ability sheet has them. The Witch Doctor's four, the last, still use old spell kinds
(`WitchDoctorEffects` and `SpellEffects`, in the master palette). This spec gives each the look the
sheet has for it (`specs/143-a-drawer-for-each-class/sheet/`, `ABIL.witch[0]` to `[3]` with their
`plus('witch', …)` passes and the later `ABIL.witch[n].tick`/`.draw` overrides, which win, and each
card's words), and a look to every later landing its augments add. The Witch Doctor's rule is "smoke
and props": spirits, a doll and pins, a coil of smoke and a great skull, in the class's three colours
and white. After it every class's abilities are drawn by its own drawer, so no ability is left for
tests to use as "one no drawer takes".

## Requirements

Times are game seconds; sizes are pixels unless a radius in tiles is named, and a radius is always the
one the hero holds. Where a number is not given here it is the sheet's script's. The sheet's stamps
(`DOLL`, `SKULL`, `JAW`, the curse mark `O.O/.O./O.O`) are copied as they are.

- **R1.** The Witch Doctor's drawer takes all four of its abilities; `SpellEffects`,
  `WitchDoctorEffects`, `AbilityEffects`' use ring and heavy blow, and `LaterEffects`' plain look draw
  none of them (spec 143, R2). Its landings are told by a `LandingBook`.
- **R2. Hex Swarm.** Through the wind-up six spirits leave the head of the skull staff one after
  another, each a hot 2x2 head with a short fading tail, loop across to the target and circle it in
  an ellipse that tightens; smoke puffs at the staff; in the last 0.3 s a curse ring closes on the
  target's feet. At the use, when the blow reaches the target, a halo stands on it, a small wave runs
  along the floor, a dozen motes rise, and a ring round its feet widens and fades over 0.9 s with the
  curse mark on the target, white for its first moment, blinking out at the end.
- **R3. Hex Swarm's augments.** Spreading Swarm and Plague: the curse mark stands on each fighter
  beside the target they reach. Lingering Hex: at its landing the curse mark flares on the target
  again. Second Swarm: at its landing three spirits leave the staff for the enemy it reached and the
  mark stands on it. Wither shows through the status marks.
- **R4. Pinprick.** At the use a small doll (the `DOLL` stamp) floats up in front of the Witch Doctor,
  bobbing, tied to the target by a dotted line that crawls toward it. At each landing that reaches the
  target a pin of bone flies into the doll from its side (from 18 pixels out to 3, in 0.08 s), with a
  white point at its tip and a glint on the doll; on the target the same pin shows in the same place,
  a white point with a hot cross for 0.22 s fading by 0.45 s, and puffs of smoke rise. The third,
  hard pin is drawn wider. The doll and line fade out after the last landing held.
- **R5. Pinprick's augments.** Fourth Pin: a fourth pin at its landing, from a fourth side. Needle
  Storm: four quick pins at its landings, the doll staying until the last. Shared Pain: the pin shows
  on each fighter beside the target it struck. Nerve and Voodoo Mark show through the status marks.
- **R6. Soul Siphon.** At the use a double coil of smoke grows from the target back to the staff's head
  over 0.18 s, one strand bright and one dim, waving; three bright beads of soul travel along it
  toward the staff, and wisps rise off the target and home to the staff; a disc at the staff's head
  grows while it runs. It stays for as long as the ability has landings to come. At each landing that
  strikes the target a small dot of light on the target; each ally it mends takes a rising mote. After
  the last landing held the coil pulls in over 0.1 s and a halo stands at the staff's head. The
  target's body does not shrink.
- **R7. Soul Siphon's augments.** Deep Draw: the coil stands until its three landings more. Shared Soul
  and Soul Feast: a rising mote over each ally they reach. Drain Strength and Hollow show through the
  status marks.
- **R8. Big Juju.** At the use a great dark skull (the `SKULL` and `JAW` stamps at three times,
  its bone a dim shade of the class colour, its eyes lit) forms in smoke over the target in 0.25 s,
  hovering with smoke rising off it, and opens its jaw. At the landing, when it reaches someone, it
  drops 23 pixels and bites down: a wave along the floor at the target across the radius, fourteen
  motes thrown up, and the skull fades over 0.35 s. A landing that reached no one lets the skull fade
  where it hangs with no wave.
- **R9. Big Juju's augments.** Bigger Juju: the wave spans the wider radius. Aftershock: at its landing
  a second wave and motes across its radius where the skull fell, with no skull. Skull's Favour: a
  rising mote over each ally it reaches. Jawbreaker and Dread show through the status marks.
- **R10.** A look whose landing reaches no one is not drawn, decided from the events of the landing's
  tick by the `LandingBook`, never from the simulation's state now, so the landing that ends a fight
  is still drawn; a heal and a status count as reaching, as a blow does. What waits on the fight (the
  spirits circling, the doll, the coil, the hovering skull) ends at the fight's end, and a wave, a halo,
  a curse ring or motes already begun play out (spec 143, R5). A look kept for later landings lives
  until the last landing the hero holds for it.
- **R11.** A fight of four Witch Doctors using all four abilities with every node held keeps the 95th
  percentile frame within a millisecond of the same fight on `dev`; the lane times the drawer's
  advance and draw directly (95th percentile and the most, while spirits, the coil and the skull
  show), since a windowed run sits at its frame cap. No look measures text, searches the tree or
  builds an array, a string or a callable each frame or each hit; a sprite's height is kept once per
  fighter; a stamp is turned into runs once when the drawer is made; lines and coils are painted as
  runs, not a call a pixel; a full-tree use begins at most 4 acts. Anything white and wide is kept
  thin: the glow pass shows it about three times as bright.
- **R12. No ability is left undrawn, and the tests that needed one still check what they checked.**
  Every test that uses a Witch Doctor ability (or, after spec 162, any class's) as "an ability no
  drawer takes" or "a kind drawn as it is used" (`test_146`'s `UNDRAWN`, `test_057`'s `big_juju`
  reach case, `test_143`'s `UNTAKEN`, `test_152`'s heavy-blow case, `test_076`'s `_spell`,
  `tests/colony_test.gd`'s cast in its spell-count helper) keeps its check by putting a drawer that
  takes nothing in its class's place (the `TakingNothing` stand-in in
  `tests/unit/lively_moves_test_base.gd`, moved to `tests/support/` or `ColonyTest` if a second file
  needs it) or by a made-up ability, or is retired with its reason in the pull request body. A
  retired assert names the test that still covers its case.
- **R13.** `docs/style-bible.md` (Ability drawers) lists the Witch Doctor's four looks in a line each,
  and `docs/wiki/combat.html` says what each looks like and that every class's abilities are now
  drawn in Deepglow.

Where a look cannot be told from the one beside it in a real fight the lane says so with the shot; it
does not redesign it.

## Interfaces

None new. `ClassDrawer` and `LandingBook` gain no public method unless the lane says why in the pull
request. `witch_doctor_drawer.gd` is held under 600 lines and under 20 public methods: an ability's
look lives in a file of its own beside it (`game/effects/classes/witch_doctor_<ability>.gd`).
`WitchDoctorEffects` is left in place (its removal is a later spec) but no longer draws any of the
four.

## Acceptance

In `tests/acceptance/test_163_the_witch_doctors_abilities_drawn.gd` (held under 985 lines). Each test
plays a real stepped fight (a Witch Doctor, its nodes set as the row says, an ally hurt where a heal
is wanted) on the battle's own timing and reads the drawer's acts, sparks and recorded pixels; events
are told by hand only where a case cannot be reached otherwise.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_drawer_takes_all_four` | `abilities()` is the Witch Doctor's four; in a real fight using each, no spell particle, `WitchDoctorEffects` mark, use ring, heavy particle, plain mark or burst is theirs; a full-tree use begins at most 4 acts |
| R2 | `test_r2_hex_swarm` | In the wind-up six spirits between the staff and the target, nearer the target a moment later, then round it; at the use a halo, a floor wave and a ring round the target's feet wider a moment later and gone by 0.9 s, with the mark |
| R3 | `test_r3_hex_swarms_augments` | Spreading Swarm: the mark on a second enemy reached, none on one out of reach. Lingering Hex: the mark again at its landing. Second Swarm: spirits toward the enemy it reached |
| R4 | `test_r4_pinprick` | A doll before the Witch Doctor and a dotted line to the target from the use; a pin in the doll and the same pin on the target at each landing, the third wider; doll gone after the last landing |
| R5 | `test_r5_pinpricks_augments` | Fourth Pin: four pins. Needle Storm: the doll stands until its last pin. Shared Pain: a pin on a second enemy struck, none on one out of reach |
| R6 | `test_r6_soul_siphon` | A coil between the target and the staff, longer a moment after the use; beads on it nearer the staff a moment later; a dot on the target at each landing and a mote over each ally mended; coil gone and a halo at the staff after the last landing; the target's sprite not scaled by the drawer |
| R7 | `test_r7_soul_siphons_augments` | Deep Draw: the coil stands until the sixth landing. Shared Soul: a mote over each living ally |
| R8 | `test_r8_big_juju` | A skull over the target after the use with its jaw open a moment later; at the landing the skull lower, a floor wave across the radius, then the skull gone by 0.35 s; no wave when the landing reached no one |
| R9 | `test_r9_big_jujus_augments` | Bigger Juju: a wider wave. Aftershock: a wave at its landing with no skull. Skull's Favour: a mote over each living ally |
| R10 | `test_r10_nothing_for_no_one_and_ended_with_the_fight` | A landing with no blow, heal or status of its own in its tick draws nothing; one that kills the target and ends the fight is drawn; the doll, the coil and the hovering skull end with the fight, a wave already begun plays out |
| R11 | none | The lane's measurement, in its report |
| R12 | the moved tests | Each moved case run, and seen to fail with its stand-in replaced by the real drawer; each retired assert listed with its reason and the test that covers it |
| R13 | none | Zak reads the pages |

For Zak's playtest: the lane shoots each of the four abilities in a throwaway scene with the whole
starting party standing (a sequence through each, bare and with every node, the other heroes'
abilities quieted), at both rooms, crops 3x, shoots Hex Swarm's spirits, Pinprick's doll and Big
Juju's skull frame by frame, and keeps the sheets under `.shots/163/`. It says what it saw.

## Out of scope

- The body's moves (the Witch Doctor's arm and lean, the target shrinking or squashed), the wind-up
  glow, names, numbers (the sheet's `+4`), status marks and the shared shield look.
- What a hit leaves on its target beyond what is named here; the shake of the screen; a flash of
  light on the cave.
- The other classes' drawers, `ClassDrawer`, `LandingBook`, `SpellEffects.KINDS`, deleting
  `WitchDoctorEffects` or the old spell kinds.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/witch_doctor_drawer.gd`, and new `game/effects/classes/witch_doctor_*.gd`
  with their `.uid`
- `tests/acceptance/test_163_the_witch_doctors_abilities_drawn.gd`, and its `.uid`
- Tests that pin how the Witch Doctor's abilities are drawn today may follow, for those abilities
  alone: `tests/acceptance/test_137_the_witch_doctor_moves_over.gd`,
  `tests/acceptance/test_057_lively_moves.gd`, `tests/unit/lively_moves_test_base.gd`,
  `tests/acceptance/test_056_abilities_on_screen.gd`, `tests/unit/abilities_on_screen_test_base.gd`,
  `tests/acceptance/test_128_later_effects_seen.gd`, `tests/acceptance/test_010_combat_effects.gd`,
  `tests/acceptance/test_152_hits_in_deepglow.gd` (the lane lists each assert it changed and why in
  the pull request body; a replaced assert must still be able to fail: seen to fail with the drawer's
  landings switched off; a failing test not on this list is a stop and a question)
- For R12: `tests/acceptance/test_146_the_knights_abilities_drawn.gd`,
  `tests/acceptance/test_143_a_drawer_for_each_class.gd`,
  `tests/acceptance/test_076_one_pool_for_effects.gd`, `tests/colony_test.gd`, and
  `tests/support/` (a new stand-in drawer there, with its `.uid`)
- `game/dev/showcase_class_moments.gd` (only if the Witch Doctor's moment needs it)
- `docs/style-bible.md` (Ability drawers only), `docs/wiki/combat.html`, `docs/wiki/index.html`

## Open questions

None.
