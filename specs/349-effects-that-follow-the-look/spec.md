# 349 — Effects that follow the look

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 320
- **Pull request:** [#349](https://github.com/zakpruitt/colony/pull/349)

## Intent

A close read of `game/effects/` and `game/ambience/` found the part sound (nothing left pointing at a
freed node, nothing handed back to the pool twice) with four places where an effect does not follow
what the player chose or the frame rate, and a handful of things written twice or never called. The
Knight's landing sparks keep the colour of the colourway worn when the first blow landed. Parts of
several abilities draw in the class's colour where the rest draws in the look's own tone, so a skin on
those abilities would come out half skinned. The dust under a pushed fighter is one puff a frame: 21
puffs at 60 frames a second, about 50 at 144, enough with five fighters pushed to use up the 150
particles the other ability effects share. And a room's torches that are going out as the Beacon's
last stage is raised go out after everything was lit.

## Requirements

- **R1. Sparks take the colourway worn now.** After the Knight changes colourway, the sparks of Whirl
  of Coals, Ember Guard and Skyfall are in the new one from the next blow. No look keeps a table of
  colours past a change of looks.
- **R2. A look is one tone throughout.** Every part of an ability's look takes its colour from the
  look's own `tone()`: the lines the review names in `knight_whirl.gd`, `knight_guard.gd`,
  `knight_skyfall.gd`, `knight_drawer.gd` (`draw_wave`, `_ember`), `rogue_step.gd`, `ranger_snare.gd`
  and `ranger_volley.gd`. The drawers' helpers that take a tone (`spray`, `drop`, `burst`, `shower`,
  `leaf`, `floor_wave`) require it; none falls back to the class's colour.
- **R3. Push dust falls at one rate.** A pushed fighter sheds its dust on a fixed interval, about
  the 21 puffs of 60 frames a second, at any frame rate.
- **R4. A stage lit whole stays lit.** `AmbienceRooms.light_all` first settles any torch catching or
  going out, as `strip` and `follow` do.
- **R5. Said once, or not at all.**
  - One helper answers which effect an augment added, `DrawerEffects.added_by`; `TinkerLook.held`
    and `_alike` and `RogueLook.added_unchanged` go.
  - `AbilityLook.laid` and `status_ended` are called for every class by `ClassDrawer`; the Cleric's
    and the Mage's identical overrides go. `PAST_LAST` is declared once, on `AbilityLook`.
  - `FxCling.is_going` and `AbilityEffects.keep_text_in_band` (it always answers true) go.
  - The bolt trails walk the bolts in flight (`World.bolts.flying`), not a copy of every child of the
    effects layer each frame, and do nothing with none in flight and none fading.
  - The status marks redraw while a mark shows and once after, not every frame.
- **R6. Nothing else on screen changes.** Pose hashes and the effects' older tests stand; one that
  must change is listed in the pull request with why.

## Interfaces

Nothing in `sim/` changes. The six drawer helpers lose their default tone.

## Acceptance

`tests/acceptance/test_349_effects_that_follow_the_look.gd`. R1 lands Skyfall, changes the Knight's
colourway, lands it again and asserts the second blow's sparks are in the new tone and none in the
old. R2 gives a look a tone no class has and asserts every particle and drawn part of a Whirl is in
it. R3 pushes a fighter and steps the effects at 60 and at 144 frames a second for 0.35 s: the same
number of puffs within one. R4 starts a room's torches going out, lights all, advances and asserts
every lamp lit. R5's removals are read by the reviewer; a test counts the trails' and the marks' draws
over frames with nothing to show: none. R6 is the older tests.

## Out of scope

Sharing the ring, line and halo painters between the class drawers (a slanted line may move a pixel:
its own spec). The Knight drawer's `begin_look`. The view that is not zoned, kept for two demos.
Functions only tests call.

## Paths

`game/effects/`, `game/ambience/ambience_rooms.gd`, `tests/`, `docs/`,
`specs/349-effects-that-follow-the-look/`

## Open questions

None.
