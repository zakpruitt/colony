# 181 — Clean-up after the UI round

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 175, 178, 179, 180
- **Pull request:** —

## Intent

The Deepglow round left small things behind in the code: a function nobody calls, the same check
written twice, test helpers copied between the new tests, and drawer helpers that 175 listed as
still copied. None changes what the game does. This spec removes them so the next round starts
from one copy of each.

## Requirements

- **R1. Dead code goes.** `LaterLayout.on_foes` is deleted. So is any other function, constant or
  member under `game/effects/`, `game/ui/` and `game/hud/` that nothing in `game/`, `tools/` or
  `tests/` reads (search by name; a `_draw`, a signal handler and an override are read by the
  engine). List what you deleted in the pull request.
- **R2. One check for "this look has a colour".** `ClassTint.of_look` and
  `HeroFrameView`'s tint both ask `Deepglow.has_colour`, through one function (`ClassTint`'s, or
  one on `UiColours`), not whether a sheet file exists.
- **R3. Test helpers live once.** `ColonyTest` gains a helper that brings the shared blink clock
  to its whole half and one that brings it to its dim half; `test_063`, `test_178` and `test_179`
  use them and lose their loops. A "show it and wait until it has drawn" helper goes on
  `ColonyTest` too if two tests have one.
- **R4. Drawer helpers live once.** Under `game/effects/classes/`, a function whose body is the
  same in two or more files (names and comments aside) moves to `DrawerMath`, `DrawerEffects` or
  `ClassDrawer`, whichever its kind fits, and the `DRAWER_HELPERS` rule in `tools/dev.py` names
  it so a copy fails `harness`. A helper that differs between drawers in what it computes stays.
  The drawers' repeated public accessors (`world`, `rng`, `floor_row`, `middle_of` and the like)
  and their repeated overrides (`setup`, `advance`, `_landed` and the like) stay: `ClassDrawer` is
  at gdlint's cap of public methods and the overrides read each drawer's own typed looks. What
  moves is `blinked` (to `DrawerMath`), `_run` (to `ClassDrawer`) and `floor_wave` (a static on
  `DrawerEffects`).
- **R5. Nothing the game does changes.** Every existing test passes unchanged, but for a test
  that called a deleted or moved helper. The fingerprints of spec 161's test do not move.
- **R6. Docs.** `docs/standards.md` names the new shared helpers where it lists the others;
  `CLAUDE.md`'s line on drawer helpers lists the moved ones.

## Interfaces

None new but the helpers of R2 to R4.

## Acceptance

No new acceptance test: this spec changes nothing the game does. The proof is the unchanged
suite (CI), `tools/tests/` for the widened `DRAWER_HELPERS` rule, and a search in the pull
request showing no caller of each deleted name.

## Out of scope

- Any change in look, timing or numbers. `sim/`, `data/`, the art.
- `docs/style-bible.md` and the wiki: spec 182.

## Paths

- `game/effects/`, `game/ui/`, `game/hud/`
- `tests/` (callers of a moved or deleted helper; the helpers of R3)
- `tools/dev.py`, `tools/tests/`
- `docs/standards.md`, `CLAUDE.md` (R6 only)

## Open questions

None.
