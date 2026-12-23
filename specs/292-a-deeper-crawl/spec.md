# 292 — A deeper crawl

- **Status:** in progress, provisional
- **Milestone:** Deepglow, second round
- **Depends on:** 097, 099, 100, 101, 166, 194, 195, 262, 281
- **Pull request:** [#293](https://github.com/zakpruitt/colony/pull/293)

## Intent

Most of an ordinary minute is the party walking from room to room, and photographed at 1x that walk is flat:
every back wall is one even sheet of colour, the four areas differ in hue and little else, the tunnels are
bare, the torches light air but no rock, and nothing in a cave notices the party. This gives the caves depth
behind the wall, each area work, air and footing of its own, and small things that answer as the party
passes. It is drawing only.

## Requirements

- **R1. Something lies behind the wall.** Rooms with the height for it have a hole or two in the back wall, cut
  the area's own way: a torn gap hung with roots, a timbered gallery, a barred window, a split in the rock.
  Through it shows a further place, nearly as dark as the rock, which moves slower than the wall as the
  camera moves. A hole stands above the fight (at least three rows over the floor), wholly in open space and
  clear of ladders, with no decoration before it.
- **R2. Each area's walls are worked its own way.** Moss, bands of clay, courses of brick, split facets: in
  nearly every room and tunnel of the route, in the area's own cave colours, never over a hole, a ladder or a
  doorway.
- **R3. Light catches the rock.** Round a lit torch the edges of the rock (floor line, walls, ceiling) shine in
  the area's light, thinning out in dither with distance. A torch that is out has none. As a dark room is
  entered each torch that catches throws a burst of embers; a room lit at once throws none.
- **R4. Each area has its own air.** Spores rise in Mossy Hollow, dust sinks in the Claypits, mist lies along
  the floor of Old Crypt, cold sparks climb in Ember Deep. There are no more motes than before in the air.
- **R5. The cave answers the party.** A thing the party passes gives something up once a pass: a mushroom its
  spores, a puddle drops, roots and dripstone crumbs, a pot or bones dust, a crystal a glint; the crypt's
  candle stubs light and stay lit while the stage is shown; a beetle runs. A party put somewhere at once (an
  arrival, a stall) stirs nothing on the way.
- **R6. The tunnels are not bare.** The route's tunnels hold small things of their area, clear of ladders,
  doorways and gates, none taller than 14 pixels on the floor.
- **R7. Footfalls.** A hero walking a floor throws up a fleck or two every few steps, in the area's ground.
  None on a ladder, standing still or put in place.
- **R8. Nothing counted changes.** The simulation is untouched; the same seed draws the same stage, built at
  once or ahead; a still frame repaints no wall; the Beacon and the Elder Tree show as they did.

## Interfaces

```gdscript
class_name AmbienceBackdrop extends Node2D   # a level's holes, and what is seen through them
class_name AmbienceSheen extends RefCounted  # the rock's edges round one torch, as a texture
class_name AmbienceAir extends RefCounted    # each area's air and ground, one row an area
class_name AmbienceStirs extends RefCounted  # what the party's passing sets off
class_name AmbienceWays extends RefCounted   # what stands in the route's tunnels
class_name Footfalls extends RefCounted      # game/world: the heroes' steps
```

## Acceptance

`tests/acceptance/test_292_a_deeper_crawl.gd`, one test for each requirement, `test_r1_…` to `test_r8_…`.

For Zak's playtest: whether the holes read as depth and not as doors, whether the caves are still dark
enough, and whether a fight in front of a worked wall is as easy to read as before.

## Out of scope

The shapes of rooms, the monsters, heroes and guardians, abilities' effects, sounds, the camp. Anything in
`sim/`, `data/`, `game/effects/`, `game/entities/` or `game/ui/`.

## Paths

- `game/world/`, `game/ambience/`, `game/dev/`
- `assets/sprites/ambience/`, `assets/sprites/tiles/`, `assets/sprites/props/` (not `camp*`)
- `tests/`, `tools/godot/perf_steps.gd` (if a change to `World` breaks its copies)
- `docs/style-bible.md` ("Caves and props"), `docs/architecture.md`, `docs/wiki/`

## Open questions

None.
