# 358 — A journey turned back arrives whole

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 300, 320
- **Pull request:** [#354](https://github.com/zakpruitt/colony/pull/354)

## Intent

A close read of `game/world/` (nine games and about 86,000 ticks compared with the simulation tick
by tick, twelve journeys there and back with no node leaked) found the world's view sound but for
one journey. A party that sets out for another area and is turned back on the way arrives in the
area it left, which the simulation holds as the same labyrinth object with its rooms cleared. The
world decides "another area" only by that object differing, so it never resets: the heroes slide
down through solid earth for 4 to 11 seconds (the leader arrived 1,007 to 1,653 pixels off its
place on six seeds), and in the next fights some monsters stand still in the wrong place while the
simulation fights them elsewhere (796, 348 and 116 monster-frames on three of four seeds, one
slime drawn at x 933 with the simulation's at 775). The reviewer ran the fix in a subclass and
measured 0 pixels off and no stale monster on the same seeds.

With it go a lookup paid on every frame of a guardian fight and three small things that decide
nothing.

## Requirements

- **R1. An arrival is an arrival.** When the party arrives anywhere by a journey, the same area it
  left included, the world shows the arrival as it shows any other: the heroes stand at their
  places on the first frame after, and every monster drawn is one the simulation holds, where it
  holds it. The world goes by the simulation's `AREA_CHANGED`, not by which labyrinth object it
  is shown.
- **R2. A sprite's reach is not searched for every frame.** `SpriteBounds.reach` and `box_of`
  search the sprite's tree for its sheet on each call (18 to 20 and 13 to 15 microseconds, with
  the answer already cached) and are called for the guardian and each hero on every frame of a
  guardian fight, and for each lying hero after a wipe. The sprite keeps what the search finds
  from when its look is set. `python tools/dev.py perf` on a guardian fight is given before and
  after if the tool can be made to stand in one; if not, a count of the searches in a frame is.
- **R3. Nothing that decides nothing.** `FallenParty.focus()` goes: its one caller uses a part of
  the answer the view does not read. The world's and the pet's two copies of the shown stage's
  ladders and of the choice between `LadderRoute.step` and `eased` become one the pet asks the
  world for, and `World._eased`, which only forwards, goes. Each is searched for in `game/`,
  `tools/` and `tests/` first; if taking one away changes a picture, it stays and the pull
  request says so.
- **R4. A second camp in one frame is laid out.** A rest that ends and another that begins inside
  one frame's steps lays the camp out for the second, not left as the first's.
- **R5. Nothing else on screen changes.** Pose hashes and the world's older tests stand (161, 193,
  300 and 320 among them).

## Interfaces

Nothing in `sim/` changes.

## Acceptance

`tests/acceptance/test_358_a_journey_turned_back_arrives_whole.gd`. R1, seen to fail first: a
party sent to a second area and turned back before it arrives, on three seeds; on the first frame
after the arrival every hero is within a tile of the place the simulation gives it, and through the
next three fights every monster sprite is bound to a monster the simulation holds, within a tile
of its place. The same for an ordinary journey, which passes before and after. R2: the searches a
frame of a guardian fight makes, seen to fail first. R4: two rests begun inside one frame's steps,
seen to fail first. R3 is read by the reviewer. A clip of a journey turned back, before and after,
goes in the worktree's `.shots/` and the pull request names both (the reviewer's scenes are in
`.shots/review_world/`).

## Out of scope

Where heroes waiting at a gate stand, and moving that out of `QuestProps`. The tile rules written
in both `JourneyPassage` and `StageBuild`. Whether the map should offer the area just left while
the party is on its way.

## Paths

`game/world/world.gd`, `game/world/world_cast.gd`, `game/world/sprite_bounds.gd`,
`game/world/guardian_spacing.gd`, `game/world/fallen_party.gd`, `game/world/camp_view.gd`,
`game/world/pet_view.gd`, `game/world/labyrinth_view.gd`, `game/entities/character_sprite.gd` and
`game/entities/sprite_look.gd` (only what R2 keeps on the sprite), `tools/godot/perf_steps.gd`
(only if its copy of a step breaks), `tests/`, `docs/`,
`specs/358-a-journey-turned-back-arrives-whole/`

## Open questions

None.
