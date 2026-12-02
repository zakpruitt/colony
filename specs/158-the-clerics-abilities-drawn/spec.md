# 158 — The Cleric's abilities, drawn

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143, 151, 153
- **Pull request:** [#158](https://github.com/zakpruitt/colony/pull/158)

## Intent

The Knight's, the Ranger's, the Rogue's and the Mage's abilities are drawn by their own drawers as
the ability sheet has them. The Cleric's four, the last starter's, still use old spell kinds in the
master palette. This spec gives each the look the sheet has for it
(`specs/143-a-drawer-for-each-class/sheet/`, `ABIL.cleric[0]` to `[3]` with their
`plus('cleric', …)` passes, and each card's words), and a look to every later landing its augments
add. Everything is gilt and clean: rings, columns and rays in the Cleric's three colours and white.
After it nothing of the Cleric's is drawn by the old spell kinds.

## Requirements

Times are game seconds; sizes are pixels unless a radius in tiles is named, and a radius is always the
one the hero holds. Where a number is not given here it is the sheet's script's.

- **R1.** The Cleric's drawer takes all four of its abilities; `SpellEffects`, `AbilityEffects`' use
  ring and heavy blow, and `LaterEffects`' plain look draw none of them (spec 143, R2).
- **R2. Judgment.** Through the wind-up a double ring is drawn on the floor under the target, one
  inside the other, and a small halo comes down from above toward it. At the use a column of light
  fills the rings from the floor up past the target, bright at its core and dimmer at its edges,
  thinning over 0.4 s, and two rings rise off it and fade.
- **R3. Judgment's augments.** Wider Light: the rings and the column span the wider radius, and each
  fighter beside the target that it struck stands in the light. Second Column: a second, thinner
  column at its landing. Halo: a small halo stands over each ally it reaches for a moment. Verdict
  and Sentence show through the status marks.
- **R4. Mend.** At the use two gold rings pass down over the ally it mends, one after the other, from
  above its head to its feet, in 0.5 s; where the first passes its middle a short bright line across
  the ally's chest closes from both ends to nothing; a few motes rise. The rings follow the ally.
- **R5. Mend's augments.** Second Ring: a third ring passes down at its landing. Overflow: at that
  landing a ring passes down over every ally it mends. Ward: a ring stays round the ally at chest
  height, turning, for as long as its shield lasts. Lasting Mend and Stand Firm show through the
  status marks.
- **R6. Consecrate.** At the use a short bright line stands on the floor at the Cleric's staff (the
  staff planted) and a strip of floor across the radius under the target turns gold: a line of the
  class colour with a brighter edge and motes rising off it. It stays for as long as the ability has
  landings to come, and at each landing it flares: the whole strip white for a moment and a short
  flame over each fighter it struck.
- **R7. Consecrate's augments.** Wider Ground: the strip spans the wider radius. Longer Rite: the
  strip stays and flares at its three more landings. Pyre: at its landing flames stand along the
  whole strip, twice as tall, for half a second, and the strip goes out after. Blessed Floor and
  Sanctified: a small ring rises over each ally reached at the use.
- **R8. Sunburst.** Through the wind-up a sun-disc is held over the Cleric's head, a hot disc with a
  dim ring round it, and a ring closes in on it from the room. At the ability's landing the disc
  throws rays to every edge of the room, a dozen thin lines from the disc that reach the walls and
  thin over 0.4 s, each enemy it struck taking a spark and each ally it mended a small rising ring.
  The Cleric's figure is not lifted.
- **R9. Sunburst's augments.** Second Dawn: the disc stays overhead until its landing and throws its
  rays again there. High Noon: those rays are white and twice as thick. Blinding Rays, Warm Light and
  Rise show through the status marks, and Rise's shield through the shared shield look.
- **R10.** A look whose landing reaches no one is not drawn, decided from the events of the landing's
  tick and never from the simulation's state now, so the landing that ends a fight is still drawn; a
  heal counts as reaching (HEALED), as a blow and a status do. A landing is told from the Cleric's
  own blow or bolt by the Knight's and the Mage's rule (the hero's own blow is the last on its
  target in the tick, or the only one unless that target died), not by when it was due. What waits
  on the fight (the strip, the disc held for Second Dawn, Ward's ring) ends at the fight's end, and a
  column, a ring passing down and rays already begun play out (spec 143, R5). A look kept for later
  landings lives until the last landing the hero holds for it.
- **R11.** A fight of four Clerics using all four abilities with every node held keeps the 95th
  percentile frame within a millisecond of the same fight on `dev`; the lane times the drawer's
  advance and draw directly (95th percentile and the most, while a column and while rays show), since
  a windowed run sits at its frame cap. No look measures text, searches the tree or builds an array,
  a string or a callable each frame or each hit; a sprite's height is kept once per fighter; a shape
  that does not change is worked out once as its act begins or when the drawer is made; columns,
  strips and rays are painted as runs, not a call a pixel; a full-tree use begins at most 4 acts.
  Anything white and wide is kept thin: the glow pass shows it about three times as bright.
- **R12.** `docs/style-bible.md` (Ability drawers) lists the Cleric's four looks in a line each, and
  `docs/wiki/combat.html` says what each looks like.

Where a look cannot be told from the one beside it in a real fight the lane says so with the shot; it
does not redesign it.

## Interfaces

None new. `ClassDrawer` gains no public method and is not edited. `cleric_drawer.gd` is held under
600 lines and under 20 public methods: an ability's look lives in a file of its own beside it
(`game/effects/classes/cleric_<ability>.gd`), as the Mage's do.

## Acceptance

In `tests/acceptance/test_158_the_clerics_abilities_drawn.gd` (held under 985 lines). Each test plays
a real stepped fight (a Cleric, its nodes set as the row says, an ally hurt where a heal is wanted)
on the battle's own timing and reads the drawer's acts, sparks and recorded pixels; events are told
by hand only where a case cannot be reached otherwise.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_drawer_takes_all_four` | `abilities()` is the Cleric's four; in a real fight using each, no spell particle, use ring, heavy particle, plain mark or burst is theirs; a full-tree use begins at most 4 acts |
| R2 | `test_r2_judgment` | Two rings on the room's floor under the target and a halo above it that is lower a moment later, in the wind-up; at the use a column from the floor to above the target, narrower by 0.4 s and then gone; two rings that rise |
| R3 | `test_r3_judgments_augments` | Wider Light: wider rings and column, light on a second enemy struck and none on one out of reach. Second Column: a column at its landing. Halo: a halo over each living ally reached |
| R4 | `test_r4_mend` | Two rings over the mended ally, each lower a moment later, gone by 0.5 s, following the ally's sprite; a line across its chest that shortens to nothing as the first ring passes |
| R5 | `test_r5_mends_augments` | Second Ring: a third ring at its landing. Overflow: a ring over each ally mended then. Ward: a ring round the ally for the shield's ticks, gone when it ends |
| R6 | `test_r6_consecrate` | A strip on the room's floor across the radius from the use until its last landing has been seen; white at each of four landings, the last too; a flame over each enemy struck and none over one out of reach |
| R7 | `test_r7_consecrates_augments` | Wider Ground: a wider strip. Longer Rite: seven landings flare. Pyre: flames along the strip at its landing, then no strip. Blessed Floor: a ring over each living ally |
| R8 | `test_r8_sunburst` | A disc over the Cleric and a ring that closes on it, in the wind-up; at the landing twelve rays from the disc that end at the room's walls, floor or ceiling as the room is drawn; a spark on each enemy struck and a ring over each ally mended; the Cleric's sprite not moved |
| R9 | `test_r9_sunbursts_augments` | Second Dawn: the disc there until its landing and rays again at it. High Noon: those rays white and thicker |
| R10 | `test_r10_nothing_for_no_one_and_ended_with_the_fight` | A landing with no blow, heal or status of its own in its tick draws nothing; a landing on the tick the Cleric's own blow lands on the same target is drawn, and one that kills that target and ends the fight is drawn; strip, held disc and Ward's ring end with the fight, a column plays out |
| R11 | none | The lane's measurement, in its report |
| R12 | none | Zak reads the pages |

For Zak's playtest: the lane shoots each of the four abilities in a throwaway scene with the whole
starting party standing (a sequence through each, bare and with every node, the other heroes'
abilities quieted), at both rooms, crops 3x, shoots Judgment's column, Consecrate's flare and
Sunburst's rays frame by frame, and keeps the sheets under `.shots/158/`. It says what it saw.

## Out of scope

- The body's moves (lifting the Cleric, planting the staff), the wind-up glow, names, numbers, status
  marks and the shared shield look.
- What a hit leaves on its target beyond what is named here; the shake of the screen; a flash of
  light on the cave.
- The other classes' drawers, `ClassDrawer`, `SpellEffects.KINDS` and the old class files.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/cleric_drawer.gd`, and new `game/effects/classes/cleric_*.gd` with their `.uid`
- `tests/acceptance/test_158_the_clerics_abilities_drawn.gd`, and its `.uid`
- Tests that pin how the Cleric's abilities are drawn today may follow, for those abilities alone:
  `tests/acceptance/test_139_the_starters_move_over.gd`, `tests/acceptance/starters_139_test_base.gd`,
  `tests/acceptance/test_057_lively_moves.gd`, `tests/unit/lively_moves_test_base.gd`,
  `tests/acceptance/test_056_abilities_on_screen.gd`, `tests/unit/abilities_on_screen_test_base.gd`,
  `tests/acceptance/test_128_later_effects_seen.gd`, `tests/acceptance/test_010_combat_effects.gd`,
  `tests/acceptance/test_152_hits_in_deepglow.gd` (the lane lists each assert it changed and why in
  the pull request body; a replaced assert must still be able to fail: seen to fail with the drawer's
  landings switched off; a failing test not on this list is a stop and a question)
- Tests that use one of the Cleric's abilities as "an ability no drawer takes" (`test_146`'s
  `UNDRAWN`, `test_057`'s `holy_beam` reach cases) move to an ability of a class whose drawer takes
  nothing yet (the Bard's or the Witch Doctor's), keeping what the case checks (a reach by a hit and
  a reach by a status), and nothing else in them changes
- `game/dev/showcase_class_moments.gd` (only if the Cleric's moment needs it)
- `docs/style-bible.md` (Ability drawers only), `docs/wiki/combat.html`, `docs/wiki/index.html`

## Open questions

None.
