# 175 — The class drawers share their helpers

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 143, 146, 147, 151, 153, 156, 158, 162, 163
- **Pull request:** —

## Intent

Eight class drawers were written one after another, each lane copying the last one's helpers. The
same functions now stand in seven or eight files: the tick of an effect's last landing, the easing
and play-out curves, the search for the effect an augment adds, the table from an effect to its
augment, and the dropping of shapes whose acts have ended. A fix to one is a fix to eight, and one
copy has already drifted (the Tinker's `last_landing` counts a zero delay as 0 ticks, the other six
as 1). This spec gives each helper one home. Nothing on screen changes.

## Requirements

- **R1. Today's pictures are pinned first.** Before any code moves, a test records for every class
  and each of its abilities, used in a stepped fight with every augment held, what its drawer
  draws: the count of acts begun, `drawn(ability_id)` and the sparks thrown, by tick, as a
  fingerprint a class. It is seen to pass on the unchanged code and passes unchanged at the end.
- **R2. One `last_landing`.** The seven `last_landing` functions in the looks become one static
  function (on `LandingBook`, or a small class beside it). It agrees with the simulation: for an
  effect with a delay of 0 and for one with a delay, laid in a stepped fight, the tick it gives is
  the tick of that effect's last `EFFECT_LANDED`. Whichever of the two roundings on `dev` disagrees
  with the simulation is the one that goes; if that moves any R1 fingerprint, the lane lists the
  class, the ability and the ticks moved in the pull request and updates that fingerprint only.
- **R3. One of each curve and search.** `play_out`, `ease_out`, `added_by`, `own_later` and
  `_same`, where two or more looks hold the same body, become one static function each in one
  place (a `DrawerMath`-like class for the curves; the effect searches beside `last_landing`). A
  look whose function of that name differs in what it returns keeps its own, renamed for what it
  does, and the pull request says how it differs.
- **R4. The base drawer keeps the augment table and lets shapes go.** `_later` with `_augment_of`,
  and `_shapes` and `_gone` with `_let_go`, move from the drawers that repeat them into
  `ClassDrawer` as private members a subclass uses. A drawer whose version differs (the Knight's
  `_augment_of` returns `&""` for an ability's own effect; the Tinker has no `_augment_of`) keeps
  what differs and says why in a comment. `ClassDrawer` gains no public method (it has 19).
- **R5. No copy of a moved helper is left.** A `harness` rule checks the names this spec moves
  (`last_landing`, `play_out`, `ease_out`, `added_by`, `own_later`, `_let_go`, `_augment_of`): a
  second definition of one under that folder fails the step, naming the file and line; the rule is
  tried on a made-up tree in `tools/tests/`. A drawer R3 or R4 lets keep its own has renamed it.
- **R6. Nothing else changes.** Every existing test passes unedited, but for a call to a moved
  static (`MageLook.last_landing(…)` in a test becomes the shared one), each listed in the pull
  request. No per-frame or per-event path gains a call, an allocation or a lookup.

## Interfaces

The lane names the shared classes; each is a `class_name` under `game/effects/classes/` with static
functions only, documented as contracts. `landing_book.gd` is 404 lines and `class_drawer.gd` 447:
both stay under gdlint's caps.

## Acceptance

In `tests/acceptance/test_175_drawers_share_their_helpers.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_drawer_draws_as_before` | The fingerprint of each class's drawing through a stepped fight, equal to the one recorded on `dev` |
| R2 | `test_r2_the_last_landing_is_the_simulations` | For a delayed and an undelayed repeating effect: the shared function's tick is the last `EFFECT_LANDED`'s |
| R3 | none new | R1 and the suite |
| R4 | none new | R1 and the suite |
| R5 | in `tools/tests/` | The rule fails a made-up second `last_landing`, and passes the real tree |
| R6 | none new | The suite, with each changed call listed |

## Out of scope

- The drawers' other repeated members (`keep`, `shape_of`, `world`, `rng`, `floor_row`,
  `middle_of`, `standing`, `height_of`, `head_of`, `find`, `floor_wave`, `_run`): moving them needs
  public methods `ClassDrawer` has no room for, a spec of their own.
- What any drawer draws, its colours, its timings (but for R2's one rounding).
- `LandingBook`'s own working; `ClassDrawers`; the old effects (spec 174 deletes them).
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/` (every drawer and look, `class_drawer.gd`, `landing_book.gd`, the new
  shared classes and their `.uid` files; in `class_drawers.gd`, a call to a moved function only)
- `tests/acceptance/test_175_drawers_share_their_helpers.gd`, and its `.uid`
- Any test that calls a moved static: that call only
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `tools/dev.py`, `tools/tests/` (the rule of R5)
- `docs/architecture.md` (where the drawers' helpers live), `docs/standards.md` (what a new drawer
  extends and calls), `CLAUDE.md` (one line under the `LandingBook` rule naming the shared helpers)

## Open questions

None.
