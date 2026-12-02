# 156 — The Tinker's abilities, drawn

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143, 151, 152
- **Pull request:** [#157](https://github.com/zakpruitt/colony/pull/157)

## Intent

Four classes' abilities are drawn by their own drawers as the ability sheet has them, or are being.
The Tinker's four are still drawn by `TinkerEffects` in the master palette's gear colours. This spec
gives each the look the sheet has for it (`specs/143-a-drawer-for-each-class/sheet/`,
`ABIL.tinker[0]` to `[3]` with their `plus('tinker', …)` passes, and each card's words), and a look
to every later landing its augments add. Everything is data: squares, hard corners, ones and zeros,
brackets and bars in the Tinker's three colours and white, never a ring. After it nothing of the
Tinker's is drawn by `TinkerEffects` or the old spell kinds.

## Requirements

Times are game seconds; sizes are pixels unless a radius in tiles is named, and a radius is always the
one the hero holds. Where a number is not given here it is the sheet's script's.

- **R1.** The Tinker's drawer takes all four of its abilities; `SpellEffects` (and `TinkerEffects`
  through it), `AbilityEffects`' use ring and heavy blow, and `LaterEffects`' plain look draw none of
  them (spec 143, R2).
- **R2. Gadget Lob.** At the use a small gadget, a dark square with a blinking hot pixel, leaves the
  Tinker's hand and arcs to the target, landing at the ability's landing; a short dashed line leaves
  the drone toward the target with it. Where it lands the burst is square: a square outline opening
  across the radius with hard corners, a white square at its heart, and a scatter of ones and zeros
  that drift up and go out.
- **R3. Gadget Lob's augments.** Cluster: three small squares pop on the floor round the landing, one
  at each of its landings. Big Bang: the square spans the wider radius. Second Lob: a second gadget
  arcs and bursts the same at its landing. Live Wire: for as long as its patch lasts short jagged
  sparks stand on the floor across its radius, brighter at each landing. Shock Coil shows through the
  status marks.
- **R4. Sentry.** At the use a small turret (a dark box with a lit eye, two feet and a barrel) is
  tossed down in front of the Tinker and stands there for as long as the ability has landings to
  come; four corner brackets close round the target and stay with it; at each of its five landings a
  short hot streak crosses from the barrel to the target, the barrel kicks back a pixel and a casing
  (one dim pixel) is thrown up behind it and falls. The turret and brackets go when the last landing
  has been seen, or with the target if it dies.
- **R5. Sentry's augments.** Long Belt: the turret stays and fires at its five more landings. Twin
  Barrels: a second barrel on the turret and a second streak at each of its landings, to the fighter
  it struck. Tracer: its shot is a longer white streak that leaves a line a moment. Last Round: at
  its landing a square burst across its radius round the target. Suppress shows through the status
  marks.
- **R6. Scan Beam.** At the use a small drone shape (a dark box with a hot eye, drawn by the drawer)
  is over the target and a thin beam sweeps from it back and forth across the target, brackets at
  the target's four corners; a progress bar under the target fills from the use to the ability's
  later landing (the heavy shot); when it is full the scan lands: the bar flashes white, a thick
  straight streak strikes the target from the drone shape and ones and zeros scatter. The Tinker's
  own `drone` part is not moved or hidden.
- **R7. Scan Beam's augments.** Lock On: a second thick streak at its landing. Wide Scan: brackets
  round every fighter it marked within its radius. Overload: a square burst across its radius at its
  landing. Readout: a small bar of ones and zeros rises over each ally it reaches. Weak Point shows
  through the status marks.
- **R8. Arc Welder.** At the use a jagged arc joins the Tinker's torch and the target and holds,
  re-jagging a dozen times a second, for as long as the ability has landings to come; at each of
  its landings sparks shower off the weld point and fall; at the ability's last landing (the hot
  weld) it overloads: the arc goes white and thick for a moment and a square burst opens on the
  target. The arc follows both ends and ends if either dies.
- **R9. Arc Welder's augments.** Long Arc: the arc holds through its four more landings, sparks at
  each. Chain Arc: a second arc from the target to the fighter it struck, at each of its two
  landings. Flash: a white square across its radius at its landing, gone in a tenth of a second.
  Patch Up: a small square of the class colour rises over each ally it mends at each landing. Slag
  shows through the status marks.
- **R10.** A look whose landing reaches no one is not drawn, decided from the events of the landing's
  tick and never from the simulation's state now, so the landing that ends a fight is still drawn;
  what waits on the fight (the turret and brackets, the bar, the held arc, a patch's sparks) ends at
  the fight's end, and a gadget in the air, a streak and a burst already begun play out (spec 143,
  R5). A look kept for later landings lives until the last landing the hero holds for it, and a
  patch's look past its last landing long enough for that landing to be seen.
- **R11.** A fight of four Tinkers using all four abilities with every node held keeps the 95th
  percentile frame within a millisecond of the same fight on `dev` (a pair measured the same day, one
  run at a time; the lane says what its baseline was). No look measures text (a one and a zero are
  drawn as pixels, not as letters of a font), searches the tree or builds an array, a string or a
  callable each frame or each hit; a sprite's height is kept once per fighter; a shape that does not
  change is worked out once as its act begins, and nothing is worked out for the first time inside a
  fight that could be when the drawer is made; squares, bars and streaks are painted as rectangles,
  not a call a pixel; a full-tree use begins at most 4 acts.
- **R12.** `docs/style-bible.md` (Ability drawers) lists the Tinker's four looks in a line each, and
  `docs/wiki/combat.html` says what each looks like.

Where a look cannot be told from the one beside it in a real fight the lane says so with the shot; it
does not redesign it.

## Interfaces

None new. `ClassDrawer` gains no public method and is not edited. `tinker_drawer.gd` is held under
600 lines and 20 public methods: an ability's look lives in a file of its own beside it
(`game/effects/classes/tinker_<ability>.gd`), as the Rogue's do. `TinkerEffects` is left in place,
unused by the Tinker's four: removing the old class files is a later spec.

## Acceptance

In `tests/acceptance/test_156_the_tinkers_abilities_drawn.gd` (held under 985 lines). Each test plays
a real stepped fight (a Tinker, its nodes set as the row says) on the simulation's own timing and
reads the drawer's acts, sparks and recorded pixels; events are told by hand only where a case cannot
be reached otherwise.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_drawer_takes_all_four` | `abilities()` is the Tinker's four; in a real fight using each, no spell particle (none of kinds `gadget`, `sentry`, `scan`, `welder`), use ring, heavy particle, plain mark or burst is theirs |
| R2 | `test_r2_gadget_lob` | A gadget act that starts at the Tinker, is higher mid-way and ends at the target at the landing's tick; a square (four straight sides, no ring) across the radius there; ones and zeros begin and rise |
| R3 | `test_r3_lobs_augments` | Cluster: three squares on the room's floor, one a landing. Big Bang: a wider square. Second Lob: a second gadget at its landing. Live Wire: sparks for the patch's ticks, hot at each landing, the last too |
| R4 | `test_r4_sentry` | A turret on the floor in front of the Tinker from the use until the last landing has been seen; brackets round the target that follow it; a streak from the barrel and a casing at each of five landings; all gone when the target dies |
| R5 | `test_r5_sentrys_augments` | Long Belt: ten landings drawn and the turret there for all. Twin Barrels: two streaks a landing. Tracer: a longer white streak. Last Round: a square across its radius at its landing |
| R6 | `test_r6_scan_beam` | A drone shape over the target and a beam whose end moves across it; a bar under the target that is longer each tick and full at the later landing; a thick streak then; the `drone` part where it was and visible |
| R7 | `test_r7_scans_augments` | Lock On: a second thick streak. Wide Scan: brackets round a second enemy marked, none round one out of reach. Overload: a square at its landing. Readout: a bar over each living ally reached |
| R8 | `test_r8_arc_welder` | An arc between torch and target from the use to the last landing, its points changing and its ends following both; sparks at each landing; white and thick with a square at the last; gone when the target dies |
| R9 | `test_r9_welders_augments` | Long Arc: the arc holds through four more landings. Chain Arc: a second arc to the fighter struck at each of two landings. Flash: a white square for a tenth of a second. Patch Up: a square over each living ally mended |
| R10 | `test_r10_nothing_for_no_one_and_ended_with_the_fight` | A landing with no blow or status of its own in its tick draws nothing; a real stepped fight that ends on a later landing still draws it; turret, bar and arc end with the fight, a gadget in the air plays out |
| R11 | none | The lane's measurement, in its report |
| R12 | none | Zak reads the pages |

For Zak's playtest: the lane shoots each of the four abilities in a throwaway scene (a sequence
through each, bare and with every node, the other heroes' abilities quieted), at both rooms, crops
3x, sets each beside its card rendered from the sheet and keeps the sheets under `.shots/156/`. It
says what it saw.

## Out of scope

- The body's moves, the wind-up glow, names, numbers and status marks.
- Moving, hiding or animating the Tinker's own `drone` part; a turret that is a sprite or stays
  between fights.
- What a hit leaves on its target beyond what is named here; the shake of the screen; a flash of
  light on the cave.
- The other classes' drawers, `ClassDrawer`, `SpellEffects.KINDS`, and deleting `TinkerEffects`.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/tinker_drawer.gd`, and new `game/effects/classes/tinker_*.gd` with their `.uid`
- `tests/acceptance/test_156_the_tinkers_abilities_drawn.gd`, and its `.uid`
- Tests that pin how the Tinker's abilities are drawn today may follow, for those abilities alone:
  `tests/acceptance/test_136_the_tinker_moves_over.gd` (its "each ability is seen", "a last landing
  still draws" and "a node taken mid-fight" asserts read the drawer in place of the spell kinds),
  `tests/acceptance/test_128_later_effects_seen.gd`, `tests/acceptance/test_125_effects_that_come_later.gd`,
  `tests/acceptance/test_056_abilities_on_screen.gd`, `tests/unit/abilities_on_screen_test_base.gd`,
  `tests/acceptance/test_057_lively_moves.gd`, `tests/unit/lively_moves_test_base.gd`,
  `tests/acceptance/test_079_effect_nodes.gd` (the lane lists each assert it changed and why in the
  pull request body; a replaced assert must still be able to fail: seen to fail with the drawer's
  landings switched off; a failing test not on this list is a stop and a question)
- Tests that use one of the Tinker's abilities as "an ability no drawer takes" move to an ability of
  a class whose drawer takes nothing yet, and nothing else in them changes
- `game/dev/showcase_class_moments.gd` (only if the Tinker's moment needs it)
- `docs/style-bible.md` (Ability drawers only), `docs/wiki/combat.html`, `docs/wiki/index.html`

## Open questions

None.
