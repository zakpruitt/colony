# 339 — A workshop not yet built

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 324, 329
- **Pull request:** [#341](https://github.com/zakpruitt/colony/pull/341)

## Intent

The panel of a workshop that can be built but is not holds five grey lines about things that do not
exist yet: `Not built`, a `Queue a batch` button that cannot be pressed with `Build the apothecary
first` beside it, `In store: 0 tonics` and `Batches brewed: 0`. Its recipe is a sentence, where a
built workshop draws it with pictures. The one thing a player can do there, buy the first level, is on
the far side. This spec leaves what the workshop will make, drawn as a built one draws it, and the
price.

## Requirements

- **R1. It shows what it will make, as a built one does.** An unbuilt workshop's panel holds its name
  and the `Makes` row: the same pictures, amounts and batch time, drawn by the same code as the built
  panel's row.
- **R2. Nothing about what is not there.** `Not built`, the dead `Queue a batch` button, `Build the …
  first`, `In store: 0 …` and `Batches brewed: 0` are gone. The first level's price in the list of
  levels is the panel's one button, as today.
- **R3. One recipe.** One function builds a recipe's row; `WorkshopPlan` and `WorkshopRows` do not each
  write one. If that leaves `WorkshopPlan` with nothing of its own it goes, and the pull request says
  so.
- **R4. Nothing else moves.** A built workshop's panel and a closed one's look as they do, and nothing
  is cut at 1280x720 or 960x540. The tests of 114, 256, 266 and 324 change only where they pin a word
  or a node this spec removes; the pull request lists each.

## Interfaces

Nothing in `sim/` changes.

## Acceptance

`tests/acceptance/test_339_a_workshop_not_yet_built.gd`. R1 builds the panel of an unbuilt workshop
and of the same one built and asserts the `Makes` rows hold the same pictures and words. R2 asserts
the unbuilt panel holds none of the five and exactly one button a player can press, the first level's
price. R3 is read from the code by the reviewer. R4 is the older tests. The pull request shows an
unbuilt, a built and a closed workshop at both sizes.

## Out of scope

A closed workshop's panel. The queue's count beside its slots. Any price.

## Paths

`game/ui/windows/works/workshop_plan.gd`, `game/ui/windows/works/workshop_rows.gd`,
`game/ui/windows/works/workshop_panel.gd`, `tests/`, `docs/`, `specs/339-a-workshop-not-yet-built/`

## Open questions

None.
