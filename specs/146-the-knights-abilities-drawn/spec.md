# 146 — The Knight's abilities, drawn

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143
- **Pull request:** [#147](https://github.com/zakpruitt/colony/pull/147)

## Intent

Cinder Cleave is drawn as the ability sheet has it (spec 143). This spec gives the Knight's other
three abilities their looks from the same sheet (`specs/143-a-drawer-for-each-class/sheet/`,
`ABIL.knight[1]` to `[3]` with their `plus('knight', …)` passes, and each card's words), and a look to
every later landing their augments add, so a Knight with a full tree visibly does more. Everything is
arcs and columns of heat in the Knight's three colours and white. After it nothing of the Knight's is
drawn by the old spell kinds.

## Requirements

Times are game seconds; sizes are pixels unless a radius in tiles is named, and a radius is always the
one the hero holds (so an augment that widens an ability widens its look).

- **R1.** The Knight's drawer takes all four of its abilities; `SpellEffects`, `AbilityEffects`' use
  ring and `LaterEffects`' plain look draw none of them (spec 143, R2).
- **R2. Skyfall.** Through the wind-up embers rise from the floor round the Knight. At the use, where
  it lands: a wave runs along the floor both ways out to the radius in 0.4 s; six columns of flame
  stand up along the floor, the nearest 26 tall and each further one 4 shorter, each starting 0.07 s
  after the one inside it and lasting 0.4 s, hot in their lower middle and wavering; eight black
  shards and about eighteen sparks are thrown up; and the floor is left cracked, a jagged dim line
  with a few hot specks across the radius, for 3 s.
- **R3. Skyfall's augments.** Flame Columns: at each landing of its patch the columns stand up again
  across the patch's radius, and the crack stays for as long as the patch lasts, its specks hot.
  Shockwave: a second wave, two pixels tall, runs out to its radius as it lands. Heavy Landing and
  Afterburn show through the status marks.
- **R4. Ember Guard.** At the use a curved wall of heat stands in front of the Knight: an arc 19 in
  radius and 2 thick about the Knight's middle, from just behind straight up round to the floor
  ahead, its inner edge dithered, bright glints running along it, embers rising off it. It stands
  1.5 s. As the blow lands on the enemies it reached, the wall flares hot and 2 wider for 0.25 s,
  sixteen sparks fly from its face and a ring of the class colour opens there.
- **R5. Ember Guard's augments.** Bash Back: a sheet of flame, a filled crescent, sweeps forward from
  the wall out to its radius in 0.3 s. Shared Wall: a wall three fifths the size stands the same 1.5 s
  before each living ally it shields. Banked Coals: embers drift up from the Knight itself for as long
  as the mending lasts, a few a second. Kindle and Stagger show through the status marks.
- **R6. Whirl of Coals.** From the use until its last spin has landed a ring of fire turns round the
  Knight: an outer crescent 17 to 20 out, 230 degrees long, and an inner one 10 to 12 out, dimmer,
  both turning about four times a second, with an ellipse of the same colour on the floor under it;
  sparks fly off it and bounce. Each spin's landing throws a few sparks from each fighter it strikes.
  The heavy blow throws a wave along the floor out to the radius and fourteen sparks from each
  fighter struck; the ring ends when the last of its spins has landed.
- **R7. Whirl of Coals' augments.** Second Wind: the ring turns on through its three more spins, which come after the heavy blow. Wave: the
  heavy blow's wave runs to that wider radius and is two pixels tall. Ring of Fire: the floor's ellipse
  is left burning, dim with hot flecks, out to its radius for 2 s after the blow. Last Ember: one more
  wave, hot, as it lands. Bloodheat shows as Banked Coals does.
- **R8.** A look whose ability lands on no one (every target dead) is not drawn; a wall, a ring and a
  crack end at a fight's end as spec 143's R5 has it (a wall and a ring wait on the fight; a wave, a
  column and a burst already begun play out).
- **R9.** A fight of four Knights using all four abilities with every node held keeps the 95th
  percentile frame within a millisecond of the same fight on `dev`. No look measures text, searches
  the tree or builds an array, a string or a callable each frame or each hit.
- **R10.** `docs/style-bible.md` (Ability drawers) lists the Knight's four looks in a line each, and
  `docs/wiki/combat.html` says what each looks like.

The numbers are the sheet's and are data (the drawer's constants). Where a look cannot be told from
the one beside it in a real fight the lane says so with the shot; it does not redesign it.

## Interfaces

None new. `ClassDrawer` gains no public method (it has 19 of gdlint's 20). `knight_drawer.gd` is held
under 600 lines: an ability's look may live in a file of its own beside it
(`game/effects/classes/knight_skyfall.gd`, a `RefCounted` the drawer hands its act to).

## Acceptance

In `tests/acceptance/test_146_the_knights_abilities_drawn.gd`. Each test plays a real fight (a Knight,
its nodes set as the row says) and reads the drawer's acts, sparks and recorded pixels.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_drawer_takes_all_four` | `abilities()` is the Knight's four; in a fight using each, no spell particle, use ring, plain mark or burst is theirs |
| R2 | `test_r2_skyfall` | Embers begin in the wind-up; at the use six columns begin at the landing, the outer ones later and shorter, gone by 1 s; a wave reaches the held radius (further with Crater); a crack lies on the room's floor for 3 s |
| R3 | `test_r3_skyfalls_columns_again_and_shockwave` | With Flame Columns, columns begin again at each of the patch's landings across its radius and the crack lasts the patch's ticks; with Shockwave, a second wave to its radius |
| R4 | `test_r4_ember_guard` | A wall act in front of the Knight for 1.5 s, its pixels within 19 of its centre and none below the floor; at the blow it is hot, sparks begin at its face and a ring opens |
| R5 | `test_r5_ember_guards_bash_shared_wall_and_coals` | With Bash Back a sheet sweeps to its radius; with Shared Wall one smaller wall before each living ally and none before a dead one; with Banked Coals embers begin at the Knight while the mending lasts and stop after |
| R6 | `test_r6_whirl_of_coals` | A ring act from the use to the last spin's tick, its outer pixels 17 to 20 from the Knight; sparks at each spin's landing; at the heavy blow a wave reaches the radius; the ring is gone once the last spin has landed |
| R7 | `test_r7_whirls_augments` | Second Wind's ring is still turning after the heavy blow and ends at its own last spin; Wave's wave is wider; Ring of Fire leaves the ellipse 2 s; Last Ember adds a wave at its landing |
| R8 | `test_r8_nothing_for_no_one_and_ended_with_the_fight` | A landing on a dead room draws nothing; a wall and a ring end with the fight, a wave begun plays out |
| R9 | none | The lane's measurement, in its report |
| R10 | none | Zak reads the pages |

For Zak's playtest: the lane shoots each of the three abilities in the showcase's `knight_actions`
moment or a throwaway scene (a sequence through each, bare and with every node), at both rooms, crops
3x and sets each beside its card rendered from the sheet. It says what it saw.

## Out of scope

- Cinder Cleave's look, the body's moves, the wind-up glow, names, numbers and status marks.
- What a hit leaves on its target, the shake of the screen, a flash of light on the cave.
- The other seven classes' drawers, `SpellEffects.KINDS` and the old class files (left unused).
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/knight_drawer.gd`, and new `game/effects/classes/knight_*.gd` with their `.uid`
- `tests/acceptance/test_146_the_knights_abilities_drawn.gd`, and its `.uid`
- Tests that pin how Skyfall, Ember Guard or Whirl of Coals are drawn today may follow, for those
  abilities alone: `tests/acceptance/test_139_the_starters_move_over.gd`,
  `tests/acceptance/starters_139_test_base.gd`, `tests/acceptance/test_057_lively_moves.gd`,
  `tests/unit/lively_moves_test_base.gd`, `tests/acceptance/test_056_abilities_on_screen.gd`,
  `tests/unit/abilities_on_screen_test_base.gd`, `tests/acceptance/test_128_later_effects_seen.gd`,
  `tests/acceptance/test_143_a_drawer_for_each_class.gd` (its R2 uses Skyfall as "an ability no drawer
  has taken": it moves to an ability of the Mage's) (the lane lists each assert it changed and why)
- `game/dev/showcase_class_moments.gd` (only if the Knight's moment needs it)
- `docs/style-bible.md` (Ability drawers only), `docs/wiki/combat.html`

## Open questions

None.
