# 405 — How the eight stand

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 404
- **Pull request:** [#405](https://github.com/zakpruitt/colony/pull/405)

## Intent

Zak picked the eight as they stood on the roster page: a scarf that is a live snake, mist that the Reaper comes apart
into, eyes that go their own ways, a lamb that hops, a puck that is never still. Their sheets (404) hold the drawings;
this spec gives them that life in the game, as the starters have their molten metal and their sparks.

## Requirements

- **R1. Materials.** Each of the eight has a moving material of its own on its figure and its ribbon, by the formulas in
  this spec's `materials.md`: horn, scales, moonlight, ice, wisp fire, clockwork, leaf, wool. Nothing about the seven of
  today changes.
- **R2. Idle extras,** rows of `HeroSparks.EXTRAS` and, where a row cannot say it, a companion's drawing (R3):
  - **Druid:** the six tips of its antlers light and fade, each in its own time; a leaf falls from it about once a second.
  - **Lamplighter:** three moths circle its lamp, 7 to 10 pixels out, beating their wings; motes rise from it; its flame
    breathes, and lights the floor under it 13 pixels to each side.
  - **Clockmaker:** the watch's hand steps twice a second, a twelfth of a turn each; its eyeglass flashes for 0.3 s every
    4.4 s.
  - **Shepherd:** a tuft of wool drifts off now and then.
  - **Enforcer:** a chip of ice flies from the puck now and then; its breath shows once every 4 s.
  - **Reaper:** a glint runs up the blade every 3 s; cold air rolls off it.
  - **Shellback:** a light runs in along the shell's spiral every 3.6 s, and one down its back; it drips.
- **R3. Companions.** A class may have a companion, a script of its own found by its id
  (`game/entities/companions/<id>_companion.gd`): something of the hero's that lives beside its figure and is not one of
  its parts. It mirrors with its hero, keeps to the floor it stands on, wears its hero's colourway, takes a status's tint
  and a hit's flash as the figure does, lies down or goes out as its hero falls and comes back as it rises, stands still
  while the world catches up after a stall, and is not counted in the figure's bounds (`SpriteBounds`). The drawer of an
  ability may take it (it is not drawn while taken) and gives it back.
- **R10. What is borrowed comes back by itself.** A look or a strike borrows the companion (`take`) and a pose
  (`CharacterSprite.hold_pose`, 404) a frame at a time: it asks again in every frame it needs them, and in the first
  frame in which nobody asks they are back, whatever ended the move (a stun, a fall, a stall, a change of area, the
  drawer's own limit). `give_back()` and `hold_pose(&"")` let go at once.
- **R11. All eight can sit.** At the camp's fire each sits on the floor as the starters do. The Reaper keeps its scythe
  upright and the Enforcer its stick as it holds it, where the others lay their weapon down behind them.
- **R4. The Charmer's scarf is a snake.** Its body lies over the hood and trails behind as a ribbon does (15 links of 2
  pixels, hanging and swinging more than cloth), 3 pixels thick at the neck and thinner to the tail, bands of its colour
  running along it to the tail. Its head looks out over the Charmer's, sways, looks back now and then and flicks its
  tongue.
- **R5. The Shepherd's lamb** stands on its own legs behind it: it runs when its hero walks, hops twice in a row every
  5 s when it stands, and lies down when its hero falls.
- **R6. The Reaper stands in its own mist:** a bank on the floor behind it (22 pixels to each side, up to 12 high) and a
  lower one in front, always moving; the robe's last rows and its ribbon's end come apart into it, never twice the same.
  Its eyes and blade show through.
- **R7. The Enforcer brings its own ice:** where it stands, the floor's top row shines for 15 to 19 pixels to each side,
  thinning at its ends, a glint sliding along it; a puck runs to and fro under its stick, which sways with it. While it
  walks there is no ice.
- **R8. The Shellback's eyes go their own ways** on their stalks (a pixel or so, each to its own time), draw in and out to
  blink, and look about; a wave runs along its foot; behind it lies a trail of slime, 13 pixels, thinning.
- **R9. It costs little.** What one hero of the eight adds to a frame is no more than what the Tinker adds today
  (its drone, its sparks and its ribbon), measured with `python tools/dev.py perf` and told in the pull request; nothing
  is made or loaded in a fight. Mist and bands that are worked out per pixel are worked out in a shader.

## Interfaces

```gdscript
# game/entities/hero_companion.gd: what each companion extends. CharacterSprite makes it, with the
# figure's look and parts, from the class's script if there is one.
class_name HeroCompanion extends Node2D
## An ability's drawer shows it instead, in this frame: asked for in every frame it does.
func take() -> void
## It is its own again at once; without it, from the first frame in which nobody takes it.
func give_back() -> void
## Where it is, in world pixels, for a drawer that takes it from there: the snake's or the lamb's
## head.
func place() -> Vector2

# game/entities/character_sprite.gd
## The class's companion; null for a class with none.
var companion: HeroCompanion
```

## Acceptance

In `tests/acceptance/test_405_how_the_eight_stand.gd`; the tests over every class (133, 135) take the new rows from the
tables.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | in `test_133` | a kind of its own for each, the shader's formulas and tones as `materials.md` says, the ribbon's too |
| R2 | in `test_135`, and `test_r2_extras_by_the_clock` | which pieces, how many, how often |
| R3 | `test_r3_a_companion_lives_beside_its_hero` | mirrored, tinted, flashed, dyed, fallen, risen, stalled, outside the bounds, taken and given back; a class with none |
| R4 to R8 | one test each | the snake's length, thickness and trailing; the lamb's run, hops and rest; the mist's reach and that eyes and blade show; ice only where it stands; the stalks' sway and the blink |
| R9 | `test_r9_nothing_is_made_in_a_fight` | nodes and allocations counted over a fight |
| R10 | `test_r10_what_is_borrowed_comes_back` | a companion and a pose, asked for and then no more: a stun, a fall, a stall, a change of area, two who ask at once |
| R11 | `test_r11_all_can_sit` | sitting, each has its lowest pixel on the floor, and is as low as a starter |

**Shots and clips to look at and to put in the pull request:** each of the eight standing for 6 s, walking, turning,
hit, burning, fallen and risen, beside the page's own (`node look.js`, below); all four areas for the Reaper's mist and
the Enforcer's ice.

## Notes for the lane

- `page.js` holds the page's code for all of this, `materials.md` the formulas. The page itself, and `look.js`, which
  draws any moment of it to a picture, are in the main checkout:
  `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/README.md` says how (`solo_<short id>` is a hero alone). Zak has
  seen and picked what the page shows: match it, on the game's own terms.
- `HeroCloth`, `HeroLife` (the drone) and `HeroSparks` show how such things ride, mirror, flash and stop. A companion
  that trails can use what `HeroCloth` knows of links.
- The materials need nothing of 404 but the colours, which its spec lists. Begin there, rebase as 402 and 404 land.
- The heroes' own specs (406 to 413) use `companion`, and 419 draws the snake's bite and the lamb's run: push the
  interface early.
- `game/entities/hero_sparks.gd` has 813 lines of 1,000. If eight heroes' rows pass that, the table moves to a file of
  its own.

## Out of scope

Ordinary strikes (419), abilities, any change to the seven heroes of today, reflections in the ice, sound.

## Paths

- `game/entities/`, `game/art/gallery.gd`
- `game/world/fallen_party.gd` and the one place in `game/world/` that lays a hero down, if a companion has to hear of it
- `tests/acceptance/test_405_how_the_eight_stand.gd`, `test_133`, `test_135`, `test_130` and `test_131` (a part of the
  sheet that a companion plays is not on the figure, and its picture is held to the rim all the same), `tests/support/`,
  `tests/recorded/` (the eight's own lines only)
- `tests/acceptance/test_404_the_eight_new_figures.gd` (a pose is asked for in each frame, R10)
- `docs/style-bible.md` ("Moving materials", "Eyes, lamps and extras", poses), `docs/standards.md`,
  `docs/architecture.md`

## Open questions

None.
