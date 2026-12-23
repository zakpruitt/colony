# 300 — A journey you can see

- **Status:** landed, provisional
- **Milestone:** World feel
- **Depends on:** 049, 053, 054, 099, 292
- **Pull request:** [#302](https://github.com/zakpruitt/colony/pull/302)

## Intent

A journey to another area takes ten seconds of play, and for all of them the screen is black with two
lines of words on it: "Leaving Mossy Hollow", then the name of where the party arrives. It is the one
place in the game where nothing is drawn. After this the journey is a small scene: the party walks a
passage between the two areas, out of the light of the one it leaves and into the light of the one it
comes to. It changes only what is drawn: the journey takes as long and ends as it does today.

## Requirements

- **R1. The party is seen on its way.** From the end of the dimming to the arrival, the heroes going
  down are drawn walking, in their marching order, facing the way they go, in their walking pose with
  their cloth and their class light, on a floor that passes under them. Pets that follow the party
  follow it here. Nobody fights, rests or speaks a fight's line.
- **R2. The light changes on the way.** The passage is very dark rock in the Deepglow manner
  (`docs/style-bible.md`). For the first half its light and what stands in it (a few of that area's own
  torches or props, passing by) are the area's the party leaves; across the middle they give way to
  those of the area it arrives in, so that at the end only the new area's are seen. No frame of the
  journey is black once the dimming is over, and none is brighter than a lit room of either area.
- **R3. The words stay, smaller.** "Leaving <area>" for the first half and the arrival's name for the
  second still show, over the scene, where today's title is. The place plate and the map say what they
  say today.
- **R4. It begins and ends as today.** (With R2: the screen dims to black as today, the dark then lifts
  off the passage, and it closes again just before the arrival without a wholly black frame, so the new
  area opens from the dark as today.) The screen still dims over `ZoneCrossing.FADE_SECONDS` at the
  start and opens over `OPEN_SECONDS` on the arrival, and the first frame after the opening is the new
  area's stage as today. `ZoneCrossing.darkness()` and `title()` keep their meaning for a change of
  stage and a revival, which this spec does not touch.
- **R5. Turned on the way, or caught up.** A new destination asked for on the way turns the scene to it:
  the light it walks toward becomes the new destination's without a black frame and without the party
  jumping. While the world catches up (`World.catching_up()`), and in time played while away, nothing of
  the scene is built or animated: the game shows the arrival.
- **R6. It costs no stutter.** Building the scene takes no frame over 8 ms in `python tools/dev.py perf`
  on a run that journeys, and the scene is let go on arrival.
- **R7. The showcase and the wiki show it.** The showcase's `journey` moment shows the scene, and the
  wiki's page on areas and travel (`loop.html`) says and shows what a journey looks like.

## Interfaces

None that another spec relies on. Where the scene lives (a new small class under `game/world/`, held by
`World`) is the lane's business; `World` and `Hud` are near their caps (`docs/guides/caps.md`).

## Acceptance

`tests/acceptance/test_300_a_journey_you_can_see.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_party_is_seen_on_its_way` | mid-journey: each hero going down has a sprite drawn in the view, in order, in a walking pose, the floor's offset growing; a party with a pet has it there; no fight line is said |
| R2 | `test_r2_the_light_changes_on_the_way` | at a quarter of the way the scene's light is the left area's, at three quarters the arrival's; no sampled frame after the dimming is all black |
| R3 | `test_r3_the_words_stay` | the two titles at their halves, and the title's place |
| R4 | `test_r4_it_begins_and_ends_as_today` | darkness over the first and last half second as today's numbers; a climb's and a revival's darkness and title unchanged |
| R5 | `test_r5_turned_or_caught_up` | a new destination mid-journey: no black frame, heroes' places continuous; a journey stepped while catching up builds nothing |
| R6 | the pull request | the `perf` run |
| R7 | `test_r7_the_showcase_shows_it` | the `journey` moment's evidence still comes |

For Zak's playtest: whether the passage reads as going from one place to another, and whether ten
seconds of it is pleasant to watch.

## Out of scope

- How long a journey takes, what it heals, or any rule of the simulation.
- A change of stage (the ladder and the doorway) and a revival.
- New heroes' poses or new art for the areas: the passage is drawn from tiles, props and lights the
  areas already have. One new small sprite for the passage's own rock is allowed if nothing fits.
- The window layer's size or scaling.

## Paths

- `game/world/zone_crossing.gd`, a new class or two under `game/world/` (with `.uid` files),
  `game/world/world.gd` and `game/world/world_cast.gd` (holding and calling it, no more)
- `game/hud/crossing_veil.gd`
- `game/ambience/` where the passage's light needs an area's look handed out
- `game/dev/showcase_moments.gd` (the journey's moment)
- `tools/godot/perf_steps.gd` if `World.sync` changes
- `assets/sprites/`, `assets/style/deepglow.txt` and `tools/tests/test_121_deepglow_sheets.py` only
  for the one sprite Out of scope allows
- `tests/acceptance/test_300_a_journey_you_can_see.gd` (new); `tests/acceptance/test_054_zones_on_screen.gd`,
  `test_053*`, `test_080_frame_pieces.gd`, `test_099_the_unseen_stage_is_black.gd`,
  `test_198_a_kills_frame_fits.gd` and `test_076_one_pool_for_effects.gd` where one pins the black of a
  journey, a listener's place or a `catching_up()` caller
- `tests/acceptance/test_091_the_party_on_a_winding_stage.gd`: its journey test checks the heroes stand at
  the doorway on every frame of a journey; it checks that on the frames the passage is not shown, and on
  the first frame after the arrival
- `docs/architecture.md`, `docs/guides/world.md`, `docs/wiki/loop.html` (the wiki's page on areas and travel) and its media;
  `tools/wiki_media.py` and `tools/godot/wiki_scene.gd` for the one row and the one stage that retake it
  (spec 263 also edits `wiki_scene.gd`: keep the change to the new stage)

Not `game/hud/hud.gd`, `game/ui/ui_root.gd`, `game/main.gd` or `game/world_view.gd`: spec 263 is
changing them.

## Open questions

None.
