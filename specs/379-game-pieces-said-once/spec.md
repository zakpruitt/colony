# 379 — Game pieces said once

- **Status:** landed, provisional
- **Milestone:** The code, kept easy to add to
- **Depends on:** 251, 252, 258, 261, 175, 188, 191, 306, 377
- **Pull request:** [#377](https://github.com/zakpruitt/colony/pull/377)

## Intent

On 2026-12-25 Zak asked for the code to follow one form that is easy to extend. Most of the game's code
does: a class's abilities, a monster, a key, a rule of the harness are each a row or a class with a base. A
search for the same lines written twice found where it does not. The Camp's scene holds ten classes that
each make their own holder, sprite, mouse box and swell, and the scene calls each by name in five places,
in an order kept by hand. The class drawers work out the same rings and dashes, the monsters the same
blade's trail, and five windows set up a figure of the game the same way. This spec gives each of those one
home, so that the next one is what is new about it. Nothing seen, heard or counted changes.

## Requirements

- **R1. A piece of the Camp's scene is a class and a line.** Whatever stands or speaks in the scene by a
  class of its own extends `CampPiece` and is stood in `CampScene.setup`, in the order it is drawn. The
  scene refreshes, moves, places, opens and tips its pieces through one list; where two boxes hold the
  mouse, the piece in front answers. A piece hidden with the Camp ends what lasts only a moment.
- **R2. The class drawers draw a ring, a line and a halo one way**, whole or in dashes, and a look that
  marks a fighter once a tick asks `TickMarks`.
- **R3. A monster's script starts from its base.** Its sheet's pivot, its draw of luck, and the band a
  blade leaves behind its swing (`MonsterBand`) are shared.
- **R4. A figure of the game in a window is made one way** (`WindowFigure`): in the window's order, its
  ribbon behind it, and taking no time but what the window gives it.
- **R5. A small picture written as rows is painted one way** (`PixelRows`).
- **R6. Three small rules have one home:** the world a node hangs in (`World.above`), the floor under a
  sprite (`SpriteBounds.floor_edge`), and the health that follows a hero's maximum (`HealthBefore`).
- **R7. The harness holds it.** Its rules name the new homes, and fail a copy under a name the copies had.

## Interfaces

`CampPiece`: `setup(simulation, scene)`, `add_tips(tips)`, `opened()`, `refresh()`, `advance(delta)`,
`place()`, `stop()`, and for its pieces `sprite`, `ink_of`, `_holder_of`, `_box`, `_cover`.
`CampSwells.new(nodes)`: `begin(index)`, `advance(delta) -> bool`, `stop()`.
`WindowFigure`: `create(sheet)`, `keep_order(item)`, `scale_to(figure, scale)`, `extras_of(figure)`,
`advance_extras(extras, delta)`. `PixelRows`: `draw`, `draw_raised`, `room`, `SHIELD`.
`MonsterBand.new(radii, from_angle, to_angle)`: `draw(...)`. `TickMarks.mark(id, tick) -> bool`.
`HealthBefore.new(party, expedition)`: `raise()`, `hold()`.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_379` `test_r1_...` (three) | a stand-in piece gets every hook, a click through the pan, and the tip in front |
| R1 | the Camp's own tests, 251 to 288 | the scene as it was; two read `CampSwells.SECONDS` by its new name |
| R2, R3 | 146 to 163, 175, 191, 235, 291, 299 | the drawers and the monsters as they were |
| R4 | `test_379` `test_r4_...`, 232, 306 | a figure stilled, in its window's order, with all that hangs on it |
| R5 | the panels' own tests | what each says it drew |
| R6 | 016, 132, 135, 268, 270 | upgrades, draughts, ribbons and sparks |
| R7 | `check`'s `harness` step | the rows of `rules.py` |

Before the change and after it, every pose the class drawers and the monsters draw, and every node of the
Camp's scene played open, bought in, panned, closed and opened again, are written to a file and compared.
The pull request says what differs and why.

## Out of scope

The tests themselves (spec 380). `tools/godot/run_sim.gd`. The long functions of the Hud, the World and the
Journal. A scroll box's two settings, `key()` in the content classes, and the fields two sim classes happen
to share: alike, but not one rule.

## Paths

`game/effects/classes/`, `game/entities/`, `game/ui/`, `game/hud/monster_thumb.gd`, `game/world/world.gd`,
`game/world/sprite_bounds.gd`, `sim/party/`, `tools/devkit/rules.py`, `docs/`, tests 137, 252, 269 and 379,
`specs/379-game-pieces-said-once/`

## Open questions

None.
