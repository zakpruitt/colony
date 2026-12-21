# 265 — A camp with room

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 251, 252, 254, 258, 261
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

The camp scene is as wide as its window and already full: the Deep Lore stone is at its left edge and the
Trade Post at its right. The camp is about to grow (more workshops, a second great work, a notice board,
visitors), and the cliff closes its left side, so it grows to the right. After this the camp is a place
wider than its window that the player looks along: drag it, turn the wheel over it, or press an arrow at
its edge. This spec gives the room and the ways to look; it stands nothing new in it, so with the camp as
wide as it is today nothing seen changes.

## Requirements

Positions are in sprite pixels right of the fire (left is negative), as `CampSpots` has them. The **view**
is what the scene shows: `size.x / SCALE` wide (396 at the window's width), centred on the fire when the
**pan** is 0.

- **R1. A reach.** `CampSpots.REACH` is how far right of the fire the camp extends, 198 today (half the
  view, so there is nothing beyond it), and `CampScene.reach` starts as it. The pan runs from 0 to
  `max(0, reach - view / 2)`, rounded down to a whole sprite pixel; it never goes below 0 (the cliff is the
  camp's left end). With `reach` at 198 the pan is always 0, no arrow shows, a drag and the wheel do
  nothing, and everything the scene shows, paints and answers is what it is on `dev` (the tests of 251,
  252, 254, 258 and 261 pass unedited).
- **R2. Everything stands by the pan.** `place_of(spot)` answers the spot's place in the view: the
  middle plus `(spot - pan) * SCALE`. Every thing, figure, name, mark, box for the mouse, the kiln, the
  potter and the Beacon stand by it, so at any pan each is where its spot is and its tip and click
  answer there; what is outside the view is clipped. The party's line at the top left does not move.
- **R3. A backdrop with depth.** The ground, the cliff and its mouth and the fire's pool move with the
  pan (the palisade is a thing, the Rampart's, and moves as every thing does; running it along a wider
  camp is for the spec that widens it). The far ridge moves at a quarter of
  it and the sky's bands and stars not at all, so the camp slides in front of them. The ridge and the
  stars are made for the whole reach from the same deterministic pattern they have today, which at pan 0
  paints what today's paints. While the pan does not change, nothing is painted again.
- **R4. Looking along it.** With room to pan:
  - **Drag.** The left button held on the scene and moved more than 4 UI pixels drags the camp with the
    mouse, one sprite pixel for each `SCALE` UI pixels, held to the pan's range; let go, it stays. A press
    and release within 4 pixels is a click as today (a figure, a thing, the kiln, the Beacon), and a drag
    that began on one of those picks nothing.
  - **The wheel** over the scene pans 24 sprite pixels a notch, down or right toward the right.
  - **Arrows.** A quiet arrow button stands at the scene's right edge, middle height, while there is more
    to the right, and one at its left while the pan is above 0; a press pans 120 sprite pixels that way.
    Their tips say `More of the camp`.
  The wheel and the arrows ease the pan to its new place over 0.2 seconds (the drag follows the mouse at
  once); a second press before it arrives adds to where it was going. Only `advance` moves it.
- **R5. Shown on request.** `CampScene.show_spot(spot)` eases the pan so the spot stands in the middle
  of the view, as near as the range lets; `show_spot` of a spot already wholly in view (its place at
  least 24 sprite pixels inside each edge) does nothing. The Camp opens at pan 0, and keeps its pan while
  it stays open, whatever tab shows.
- **R6. Cost.** A still camp costs what it does on `dev`: with the Camp open and the pan at rest, a frame
  makes no node, paints no backdrop and places nothing. A pan in motion places what stands and paints
  the backdrop once a frame.

## Interfaces

```gdscript
# game/ui/windows/camp/camp_spots.gd
## Sprite pixels right of the fire the camp extends to. Whatever stands further right raises it.
const REACH: int = 198

# game/ui/windows/camp/camp_scene.gd
var reach: float = CampSpots.REACH
## Sprite pixels the view's middle stands right of the fire.
var pan: float
## The pan's greatest value for the scene's size now.
func pan_room() -> float
## Eases the pan to [param to], held to its range.
func pan_to(to: float) -> void
## Eases the pan so [param spot] stands in the view's middle; nothing when it is well in view.
func show_spot(spot: StringName) -> void
## The arrows at the scene's edges, left then right.
var pan_arrows: Array[UiButton]
```

What pans (the drag, the wheel, the easing, the arrows) is a class of its own, not more of `CampScene`
(516 lines of 1000): `docs/guides/caps.md`. A test sets `reach` and calls `refresh()`.

## Acceptance

`tests/acceptance/test_265_a_camp_with_room.gd`, one test a requirement, each built with a `reach` of
520 unless it says otherwise:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_reach` | At 198: pan room 0, no arrow visible, a drag, a wheel notch and `pan_to(50)` leave the pan 0 and the backdrop painted once. At 520: pan room 322; `pan_to(-5)` and `pan_to(999)` end at 0 and 322 |
| R2 | `test_r2_everything_stands_by_the_pan` | At pan 100, after the ease: a seated figure, its name and box, a thing and its box, the kiln's and the Beacon's boxes each stand 200 UI pixels left of where they stood at pan 0; a click on the thing's box there picks it; the party's line has not moved |
| R3 | `test_r3_a_backdrop_with_depth` | Between pan 0 and pan 100 the ground's rects and the mouth move 200 UI pixels, the ridge's 50, the sky's bands and the stars none; at pan 0 the painted rects and colours equal a recording made on `dev`; no paint while the pan rests |
| R4 | `test_r4_looking_along_it` | A drag of 60 UI pixels left pans 30 and picks nothing though it began on a figure; a press and release 2 pixels apart on a figure picks it; a wheel notch pans 24; an arrow press pans 120 over 0.2 s, two presses 240; each stops at the range's ends; the arrows show only when there is more that way |
| R5 | `test_r5_shown_on_request` | `show_spot` of a spot at 400 eases it to the view's middle; of `fire` at pan 0 does nothing; the pan survives a change of tab and is 0 after the window is closed and opened |
| R6 | `test_r6_cost` | Over 60 advances at rest: no node made, `backdrops` unchanged, no figure or thing placed again; over a pan in motion, one backdrop a frame |

For Zak's playtest (and the lane's own shots, from a throwaway scene with `reach` 520 and the camp
dressed): that dragging feels like moving a place, not a list, and the ridge's slower slide reads as
distance.

## Out of scope

Anything new standing in the camp, any spot moved, raising `REACH` (the specs that add things do). A
taller scene, zoom, keys to pan, a pan kept in the save or between openings, a minimap, panning by
pushing the mouse to the edge. Any change to the tabs under the scene.

## Paths

- `game/ui/windows/camp/` (the scene, its backdrop, spots, things, kiln, beacon and marks; the new class)
- `game/ui/windows/shop_window.gd` only if the window must pass the scene its input or reset the pan on
  opening
- `tests/acceptance/test_265_a_camp_with_room.gd`
- `game/dev/showcase_moments.gd` and its siblings only if a camp moment must set the pan
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.
