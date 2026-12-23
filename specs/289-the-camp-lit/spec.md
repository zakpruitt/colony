# 289 — The camp, lit

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 251, 258, 261, 265, 277, 281, 288
- **Pull request:** [#290](https://github.com/zakpruitt/colony/pull/290)

## Intent

Zak: "i want to then move to an appearance pass on all these new mechanics, just make sure they fit in with the
Deepglow". The camp's shapes already do. What it lacks is what makes the labyrinth Deepglow: light. A fire, a kiln
and a lighthouse stand in it and none lights anything, under a sky paler than the rest of the game. No shape,
size or place of anything drawn changes.

## Requirements

- **R1. What burns gives light.** The fire, a workshop while it makes a batch, the Beacon from its lit doorway and
  then its lamp, the trader's lantern, the Elder Tree from its fireflies, and the labyrinth's mouth, faintly, each
  give a pool of their own colour, in the air behind what stands there and on the ground, in dithered whole pixels.
  A light is there only while what gives it is. Flames flicker in steps; lamps do not.
- **R2. Black shapes catch it.** Everything built in the camp has the edge that faces a light lit by it, by how near
  it is, and its top edges by the dusk. Pixels a sheet draws lit stay as drawn.
- **R3. The Beacon's beam** turns about its lamp and is a cone of light in the air: long to one side, drawn in,
  long to the other.
- **R4. A darker sky.** The dusk has one step of violet fewer and its bands meet softly; it stays lighter than `mid`
  behind a standing figure.
- **R5. The Works tab's pictures** stand under the same dusk, in their own light with their edges lit, each with
  its fire burning.
- **R6. A still camp costs little.** The shaders are told of the lights at most eight times a second, only while the
  Camp is open, and the backdrop is not painted again for them.

## Out of scope

Redrawing any figure or building. The heroes' own rims. The main screen's pieces.

## Acceptance

`tests/acceptance/test_289_the_camp_lit.gd`, a test each. 258's beam is slower and 265's record of the backdrop is
made again. How it looks is Zak's to judge.

## Paths

`game/ui/windows/camp/`, `game/ui/windows/works/`, `assets/sprites/props/camp_beacon.*`, `tests/`, `docs/`,
`specs/289-the-camp-lit/`
