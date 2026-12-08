# 188 — One look, and one drawer's worth of plumbing

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 143, 160, 175
- **Pull request:** [#190](https://github.com/zakpruitt/colony/pull/190)

## Intent

The eight class drawers hold 12,956 lines in 55 files, a fifth of `game/`. Each was written by
copying the last, so each carries its own copy of the same plumbing (make a landing book, settle it
each sync, hand a landing to its look, hand an event to its look, keep and drop shapes, measure a
fighter) and its own base class for a look, seven of them with the same hooks. Six drawers and their
base stand at 19 or 20 public methods, gdlint's cap, so none can be given another helper. After this spec an
ability's look extends one base, a class's drawer is its list of looks and what only that class
draws, and there is room to add to both. Nothing on screen changes.

## What stands today

Counted on `dev` at `1e9ab75`.

Seven drawers (all but the Knight's) keep `_looks`, `_book`, `_draw_landing` and `_heights`, and
declare these with the same body or nearly: `setup`, `advance`, `fight_over`, `clear`, `_started`,
`_used`, `_landed`, `_struck`, `_tick`, `_draw_act`, `_on_sim_event`, `_hand_on`, and for their
looks `world`, `rng`, `floor_row`, `find`, `keep`, `shape_of`, `height_of`, `middle_of`
(7 files each), `standing` (6), `reached` (4), `reached_at` and `head_of` (3). Where they differ:

| What | Who differs, and how |
|---|---|
| The book's slack and whole-side landings | Bard, Cleric, Mage, Witch Doctor: `LandingBook.ANYWHERE`, none. Ranger, Rogue: their `REACH_SLACK`, none. Tinker: its `REACH_SLACK` and `WHOLE_SIDE` |
| `_book.middle_of` | Set to the drawer's `middle_of` by the Bard, the Cleric and the Witch Doctor only |
| `setup` | The Tinker also calls `_fill_later()` |
| `advance` | The Bard also advances its `_notes` and redraws |
| `fight_over` | The Ranger tells a look `ending` only for an act with `end_tick >= 0`, the others for every act. The Tinker also calls `used_by` for a lob still in the air, and does not clear `_heights` |
| `clear` | The Bard also clears its `_notes`; the Tinker also clears `_middles` |
| `_started` | The Rogue has none. The Ranger's does not ask whether its user is shown; the others do nothing for a user with no sprite |
| `_struck` | The Tinker has none |
| `_on_sim_event` | The Ranger's only tells the book. The Cleric's first tells a look of `EFFECT_LAID` (user shown) and `STATUS_ENDED`. The Tinker's first clears `_heights` and `_middles` on `ENCOUNTER_STARTED` and keeps `ended_on` on `ENCOUNTER_ENDED`. All but the Ranger's tell a look of a `STATUS_BEGAN` outside a landing |
| What `landed` is given after the augment | Ranger, Tinker: `reached_id(0)`. Rogue: `reached_id(0)` and `reached_felled(0)`. Bard, Witch Doctor: `reached_count()`, and they count `_handed`. Cleric, Mage: where the reached begin (0) and `reached_count()` |
| `_hand_on`'s augment | The Tinker reads `_later` itself; the others ask `_augment_of` |

The look bases are `BardLook`, `ClericLook`, `MageLook`, `RangerLook`, `RogueLook`, `TinkerLook`
and `WitchDoctorLook`: each a `RefCounted` holding `drawer`, with the hooks `started`, `used`,
`landed`, `struck`, `status`, `tick`, `ending`, `draw` and `tone` (the Cleric's and the Mage's also
`laid` and `status_ended`; the Rogue's has no `started`), and after them helpers that are that
class's own (`BardLook.arc`, `TinkerLook.open_square`, ...).

The Knight is built another way: `KnightSkyfall`, `KnightGuard` and `KnightWhirl` are plain
`RefCounted`s whose `tick` and `draw` return whether the act was theirs, Cinder Cleave is drawn by
`KnightDrawer` itself, its acts may be a `KnightDrawer.Look` (an `Act` with more on it), and it
keeps its own `_added` table and `augment_of`.

## Requirements

- **R1. Nothing on screen changes.** `test_175`'s `test_r1_every_drawer_draws_as_before` (a
  fingerprint of every class's drawing through a stepped fight) passes unedited, before and after.
  So does every test in the files listed under "Tests that follow" below, edited only as that
  section allows. Every difference in the table above is kept: it lives in that class's drawer or
  look as an override that calls `super`, or as a value the class hands the base. A difference the
  table misses is kept too, and named in the pull request.
- **R2. One base for a look.** `AbilityLook` (`game/effects/classes/ability_look.gd`) declares the
  hooks once. Every look of the eight classes, the Knight's three and a new one for Cinder Cleave
  among them, extends it: directly, or through its class's base (`MageLook extends AbilityLook`),
  which then holds only that class's own helpers and constants and declares no hook that does
  nothing.
- **R3. The plumbing lives once.** `ClassDrawer` keeps the looks by ability id, the landing book
  and the handing of every event, act and landing to its look. A class's drawer adds its looks,
  names its class, hands over its book's slack and whole-side landings, and overrides only where
  the table says it differs. `abilities()` is answered from the looks added. `TakingNothing`
  (`tests/support/`), which adds none, still takes nothing and still works unedited.
- **R4. One copy of each helper the looks ask for.** `world`, `rng`, `floor_row`, `find`, `keep`,
  `shape_of`, `reached`, `reached_at`, `height_of`, `middle_of`, `head_of` and `standing` are
  each declared in one script under `game/effects/classes/`. The lane chooses their homes (the
  base drawer, or a small class beside it for what measures a fighter); `rule_problems` gains
  them in `DRAWER_HELPERS`, tried on a made-up tree as the names there now are. A function of one
  of these names whose body differs today (find out before moving it) keeps its own under a name
  that says what it does.
- **R5. Room to add.** After the change the `harness` step lists no script under
  `game/effects/classes/` as near a cap. `ClassDrawer` has at most 17 public methods and each
  class's drawer at most 12; `CAPS` holds them to it (a row each, or one row that takes a folder:
  the lane's choice, tested on a made-up tree).
- **R6. No new cost.** A frame, an event and a drawn act each go through no more calls than today
  but the one hop a moved helper needs; nothing is allocated a frame, an event or an act that is
  not today. `test_160`'s `test_r5_nothing_built_at_a_landing` passes unedited.
- **R7. The docs say how to add one.** `docs/standards.md`'s row "A class's abilities drawn" and
  `docs/architecture.md`'s and `CLAUDE.md`'s paragraphs on the drawers say what is true after:
  to draw a class's abilities, write a look per ability extending `AbilityLook` and add each to
  the class's drawer.

## Interfaces

```gdscript
class_name AbilityLook
extends RefCounted
## The look of one ability: what its class's drawer hands the ability's events and acts to.

## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void
## The ability is used.
func used(_event: SimEvent, _ability: AbilityDef) -> void
## One of its later effects has landed and reached someone. [param augment] is the id of the
## augment that adds [param effect], or the ability's own id. Whom it reached is asked of the
## drawer while this runs.
func landed(_event: SimEvent, _effect: AbilityEffect, _augment: StringName) -> void
## A blow or heal was credited to the ability.
func struck(_event: SimEvent) -> void
## A status of the ability's began, outside a later landing.
func status(_event: SimEvent) -> void
## A later effect of the ability was laid.
func laid(_event: SimEvent) -> void
## A status of the ability's ended.
func status_ended(_event: SimEvent) -> void
func tick(_act: ClassDrawer.Act, _delta: float) -> void
## The fight is over.
func ending(_act: ClassDrawer.Act) -> void
func draw(_act: ClassDrawer.Act) -> void
```

How a look reaches its drawer (a typed `drawer` member on the class's base, as today) and how a
look is added to a drawer are the lane's to name. These names keep working on every class's
drawer, with what they return today, because tests ask them: `class_id`, `abilities`, `begin`,
`spark`, `acts`, `sparks`, `drawn`, `find`, `shape_of`, `advance`, `recording`, `recorded`,
`redraws`, `middle_of`, `head_of`, `height_of`; `notes` and `landings_drawn` where a drawer has
them; `MageDrawer.orb`, `BardDrawer.instrument`.

## Acceptance

In `tests/acceptance/test_188_one_look_one_drawer.gd`, and `tools/tests/` for the rule.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_175`'s `test_r1_every_drawer_draws_as_before`, unedited | The fingerprints recorded on `dev`. Seen to pass before any code moves |
| R1 | `test_r1_each_difference_is_kept` | Written first and seen to pass on unchanged code. One case a row of the table: a Ranger's act with no end tick is not told `ending`; a Ranger's wind-up with no sprite still reaches its look and the others' does not; the Tinker's lob in the air outlives the fight's end; the Bard's notes are cleared with it; a Cleric's look hears `EFFECT_LAID` and `STATUS_ENDED`; the three books that ask `middle_of` |
| R2 | `test_r2_every_look_is_an_ability_look` | Each drawer's look for each of its four abilities is an `AbilityLook`; 32 in all |
| R3 | `test_r3_a_drawer_draws_what_it_was_given` | A drawer made in the test with one look added answers `abilities()` with it and hands that look a use, a landing that reached someone, a blow, a tick and a draw; `TakingNothing` takes none |
| R4 | `tools/tests/test_188_one_look_one_drawer.py` | A made-up tree with a second `height_of` under the folder fails the rule, naming file and line; the real tree passes |
| R5 | the same file | A made-up drawer of 13 public methods fails; `python tools/dev.py check --only=harness` on the real tree lists nothing under the folder |
| R6 | `test_160`'s `test_r5_nothing_built_at_a_landing`, unedited | |
| R7 | read by the reviewer | |

For the lead to look at before merging: the showcase's moments for the eight classes, shot before
and after and compared by label.

## Tests that follow

These name the drawers or their looks: `tests/acceptance/test_057`, `test_129`, `test_136` to
`test_139`, `test_143`, `test_146`, `test_147`, `test_151` to `test_153`, `test_156`, `test_158`,
`test_160`, `test_162`, `test_163`, `test_175`, `tests/unit/lively_moves_test_base.gd`,
`tools/tests/test_160_one_landing_book.py` and `test_175_drawers_share_their_helpers.py`. One may
be edited only where it names something that moved (a class, a constant, a type, a helper's home),
never in what it asserts, and each such edit is listed in the pull request. Tests name
`KnightDrawer.Look`, `KnightDrawer.CLEAVE` and `SKYFALL`, and constants of `KnightSkyfall`,
`KnightGuard` and `KnightWhirl`: keep those where they are unless moving one is what makes the
Knight's looks `AbilityLook`s. Several of these files are near the 985-line cap for a test file;
an edit adds no line to one.

## Out of scope

- The painting helpers that differ from class to class (`line` and `ring` in the Mage's and the
  Cleric's drawers, `ring`, `line` and `halo` in the Bard's and the Witch Doctor's looks): each
  paints different pixels, and they stay where they are.
- What any ability looks like, `LandingBook`'s rule, `ClassDrawers`, `LaterLayout`.
- Anything outside the drawers' folder but the callers a moved name needs.

## Paths

- `game/effects/classes/`
- `tests/acceptance/test_188_one_look_one_drawer.gd`
- `tools/tests/test_188_one_look_one_drawer.py`
- `tools/dev.py`, `tools/tests/test_082_text_rules.py` (the rule and the caps)
- The files under "Tests that follow", as it allows
- `game/dev/showcase_moments.gd`, `game/effects/ability_effects.gd`,
  `game/effects/combat_effects.gd`, `game/world/world.gd`, `tools/godot/wiki_scene.gd`: only a
  line that names something that moved
- `docs/standards.md`, `docs/architecture.md`, `CLAUDE.md`

## Open questions

None.
