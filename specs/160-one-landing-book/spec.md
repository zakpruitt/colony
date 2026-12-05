# 160 — One landing book for the drawers

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 146, 147, 151, 153, 156, 158
- **Pull request:** [#162](https://github.com/zakpruitt/colony/pull/162)

## Intent

Six class drawers now each carry their own copy of the same bookkeeping: hearing an ability's later
landing, gathering whom it reached from the tick's events, telling the hero's own blow, bolt or heal
from the landing, and handing the landing to its look. The copies have drifted: four reviews in a row
found the same fault in a new copy (a landing thrown away as the hero's shot, the shot credited to a
landing, a list reallocated at each landing), and the Ranger's and the Rogue's copies, the oldest, do
not tell the hero's own shot apart at all. Two classes are still to be drawn. This spec puts that
bookkeeping in one place, with one set of tests, so the Bard's and the Witch Doctor's drawers start
from it.

## Requirements

- **R1. One book.** A new class, `LandingBook` (`game/effects/classes/landing_book.gd`), holds for a
  drawer: the landings heard and still open, whom each reached (with where each stood, feet and
  middle, when it was told), the hero's shots due (from PROJECTILE_LAUNCHED, and for a hero that
  strikes without a bolt from its own blow's events), who died this sync, and the settling. It has no
  node and draws nothing. The Knight's, Ranger's, Rogue's, Mage's, Tinker's and Cleric's drawers each
  hold one and no longer declare that state or `_reach`, `_settle`, `_find_shots`, `_drop_landings`
  themselves; what differs between classes (whether a landing may miss by distance and with what
  slack, which effects land on a whole side) is given to the book when it is made, as data.
- **R2. One rule.** The book's rule is the one the Mage's, Tinker's and Cleric's drawers have on
  `dev`: a landing is closed by the next landing or by one of the other things that begin
  (`OTHER_THINGS`); a blow, heal or status on the tick's events after it is its reach; of the blows
  and heals on the target the hero's own shot is due on, on the tick it is due, the last is the
  shot's, or the only one unless that target died; a ground or area landing counts only fighters
  within its radius plus the drawer's slack. A reached fighter's place is kept as it was told, so a
  look can draw over one the landing killed.
- **R3. Nothing the game draws changes for the Knight, the Mage, the Tinker and the Cleric.** Their
  acceptance tests (146, 153, 156, 158) and tests 136, 139, 057, 056, 143 pass unedited, but for
  the name of a private member a test reached for (the pull request lists each such line).
- **R4. The Ranger and the Rogue gain the rule.** A landing of theirs on the tick their own arrow or
  blow lands is drawn and reaches only whom it reached: the arrow's or blow's target is not added to
  a landing that did not reach it, and a landing that reached no one draws nothing though the hero's
  own blow follows it. Nothing else they draw changes: tests 147 and 151 pass unedited, with the
  same allowance as R3.
- **R5. Nothing is built at a landing.** The book's lists are sized once (a count kept, written by
  index, grown only when a fight outgrows them) and never resized to nothing; who died is kept
  without adding a dictionary entry per death each sync where a packed list will do. `MageDrawer`'s
  `_reached.resize(0)` goes with its copy.
- **R6. A drawer cannot grow its own again.** The `harness` step fails on a file under
  `game/effects/classes/` other than `landing_book.gd` that declares a function named `_settle`,
  `_reach`, `_find_shots` or `_drop_landings`, naming the file and line.
- **R7.** `docs/architecture.md` says, where it has the class drawers, that a drawer takes its
  landings from the book, and `docs/standards.md` lists the book under what a new class drawer
  extends from.

The heights, middles, shapes and line and ring painters the drawers also copy are not moved here.

## Interfaces

```gdscript
class_name LandingBook
extends RefCounted

## [param hero_class] is the class whose heroes' shots are told apart; [param slack] the tiles added
## to a ground or area landing's radius; [param whole_side] the landings that cannot miss by distance.
func _init(world: World, hero_class: StringName, slack: float, whole_side: Array[AbilityEffect.Lands]) -> void
## Every simulation event, in order. Call from the drawer's own `sim_event` connection, which must
## be made before `ClassDrawers` listens.
func hear(event: SimEvent) -> void
## A landing the drawer was handed and means to draw.
func open(event: SimEvent, effect: AbilityEffect) -> void
## Settles what the sync heard and calls [param draw] once for each landing that reached someone,
## with the landing's event and effect; the reach is read through the methods below while it runs.
func settle(draw: Callable) -> void
func reached_count() -> int
func reached_id(index: int) -> int
func reached_at(index: int, middle: bool = false) -> Vector2
func fight_over() -> void
func clear() -> void
```

The lane may add to this where a drawer needs it and says so in the pull request; it does not add a
second way to do what one of these does. `ClassDrawer` is not edited.

## Acceptance

In `tests/acceptance/test_160_one_landing_book.gd`. R2's cases tell events to a `LandingBook` by
hand, in the order `Battle.step` records them (echoes, then projectiles landing), and read what
`settle` hands on; R4's play real stepped fights.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_drawer_holds_one_book` | Each of the six drawers has a `LandingBook`; none of their scripts declares `_landings`, `_reach`, `_settle` or `_due` (the source is read) |
| R2 | `test_r2_the_rule` | A landing with no blow, heal or status after it hands on nothing; with two it reaches both, places kept; closed by a use that begins, a later blow is not its reach; the shot due on the tick: landing and shot on one target, the landing keeps its blow and the shot's is dropped; the landing kills the shot's target, the landing keeps it; only the shot lands, nothing is handed on; the shot kills a fighter the landing did not reach, that fighter is not within a ground landing's reach; a fighter beyond radius plus slack is left out and a whole-side landing takes it |
| R3 | none new | Tests 146, 153, 156, 158, 136, 139, 057, 056 and 143, run unedited |
| R4 | `test_r4_the_ranger_and_the_rogue_gain_the_rule` | For each, in a real fight paced so a landing meets the hero's own arrow or blow: the landing is drawn; a landing that reached no one on the tick the hero's blow lands draws nothing; the blow's target gets no mark of a landing that did not reach it |
| R5 | `test_r5_nothing_built_at_a_landing` | Over a fight of two hundred landings the book's lists are the same objects at the same capacity as after the first ten (the source is also read: no `resize(0)` under `game/effects/classes/`) |
| R6 | in `tools/tests/` | The harness rule on a made-up tree: a drawer with a `_settle` fails with its file and line, `landing_book.gd` passes |
| R7 | none | Zak reads the pages |

The lane sees R4's test fail on the Ranger's and Rogue's drawers as they are, and says in the pull
request what it saw. It measures a fight of the six classes using their abilities (drawers' advance,
95th percentile and the most) before and after and reports the pair.

## Out of scope

- The Bard's and the Witch Doctor's drawers, and any look.
- Moving the drawers' other shared helpers (heights, middles, `standing`, `keep` and `shape_of`,
  `line`, `ring`) into `ClassDrawer` or a kit: the next clean-up.
- `ClassDrawer`, `ClassDrawers`, `SpellEffects`, `LaterEffects`, anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/landing_book.gd`, and its `.uid`
- `game/effects/classes/knight_drawer.gd`, `ranger_drawer.gd`, `rogue_drawer.gd`, `mage_drawer.gd`,
  `tinker_drawer.gd`, `cleric_drawer.gd`, and a look file beside them only where it reads the
  drawer's reach by a name that moves
- `tests/acceptance/test_160_one_landing_book.gd`, and its `.uid`
- `tests/acceptance/test_146_*.gd`, `test_147_*.gd`, `test_151_*.gd`, `test_153_*.gd`,
  `test_156_*.gd`, `test_158_*.gd`, `test_136_*.gd`, `test_139_*.gd`, `starters_139_test_base.gd`,
  `test_057_lively_moves.gd`, `tests/unit/lively_moves_test_base.gd`: only a private member's name a
  test reached for, each listed in the pull request; no assert changes (a failing assert is a stop
  and a question)
- `tools/dev.py` (the rule), `tools/tests/` (its test)
- `docs/architecture.md`, `docs/standards.md`, `CLAUDE.md` (a line on the book where it has the
  drawers' traps, as its own commit)

## Open questions

None.
