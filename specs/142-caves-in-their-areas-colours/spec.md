# 142 — Caves in their area's colours

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 121, 122, 131
- **Pull request:** [#144](https://github.com/zakpruitt/colony/pull/144)

## Intent

The heroes are Deepglow figures standing in the old brown caves. This spec turns the caves themselves:
each area's earth, floor and back wall are drawn in that area's eight cave colours, very dark, and its
lamplight and glow take the area's light. The shapes of the tiles, the rooms and the light's rings do
not change; only what colour they are. What stands in a cave (torches, dripstone, props) and the far
ridges of the mock-up's back wall are later lanes.

## Requirements

- **R1.** The four earth sheets (`loam`, `clay`, `stone`, `deep`) are Deepglow sheets, each in the cave
  colours of the area that wears it (`loam` Mossy Hollow, `clay` the Claypits, `stone` the Old Crypt,
  `deep` Ember Deep), and in nothing else. Every part keeps its name, its place in the file and its
  shape: a part is opaque exactly where it is today.
- **R2.** A sheet's colours by what the pixel is, `N` being the area's `<id>_N`:

  | Today's role (style bible, Tiles) | Colour |
  |---|---|
  | Earth, base | 1 |
  | Earth, highlight (features, a lit face, the floor's crust) | 2 |
  | Earth, shadow, and the boundary under a ceiling | 0 |
  | Floor top | 3 |
  | Back wall | 4 |
  | A mark, hole or crack on the back wall | 3 |
  | Shade on the back wall | 3 |
  | A bite out of a ragged edge (open space showing) | 4 |

  Two roles share a colour in today's sheets (in `loam` the back wall and the earth's shadow are both
  `dark_brown`), so the colour is chosen by role and part, not by replacing one colour with another.
  So the back wall is now lighter than the earth: a room is a pocket of colour in black rock, as on
  the world sheet. The four sheets still share every shape and differ only in colour.
- **R3.** With no lamp near, every area is as dark as the others and without a hue of its own: the
  ambient light is 0.34, 0.34, 0.37 on stage 1 (the world sheet's), and each later stage keeps 2% less
  of it down to 80%, as today. Earth is not lifted above open space (`EARTH_LIFT` 0 for all four).
- **R4.** Lamplight in an area is that area's light: a torch's pool at full strength is
  `Deepglow.of_area(id).colour`, and the glow added near a flame is `Deepglow.flora(id)[0]`. The camp
  fire and a room prop's light lean from it toward orange by the shares they do today.
- **R5.** The party's light stays white and the heroes stay in true colour; rings, radii, flicker, the
  share of light a tile of earth takes, the black over the unseen and the rooms' shapes are as today.
- **R6.** The un-zoned view (the labyrinth demo and the old tests) draws with the same four sheets and
  the same four moods by depth, so it changes with them. The `ladder` and `surface` sheets are not
  redrawn.
- **R7.** `docs/style-bible.md` (Tiles; Light and decoration, the mood table) says what is now true, and
  the wiki's copies of the four sheets in `docs/wiki/sprites/tiles/` are the new ones.

The numbers of R3 and the table of R2 are data (`AmbienceMood`'s tables, the sheets' `colour` lines).
If, looking at the shots, a room's floor line or walls cannot be told from the rock, or the back wall
is too bright to set a black figure against, the lane says so with the shot and proposes the number; it
does not tune by eye past these.

## Interfaces

```gdscript
# game/ambience/ambience_mood.gd
## The area whose colours each stratum wears, in LabyrinthTiles.STRATA order.
const AREA_OF_BAND: Array[StringName] = [&"mossy_hollow", &"claypits", &"old_crypt", &"ember_deep"]
static func band_ambient(index: int) -> Color   # as today; now the same for all four
static func band_tint(index: int) -> Color      # as today; now the area's light
static func band_glow(index: int) -> Color      # the area's first flora colour
```

`AMBIENT_HUE`, `AMBIENT_SATURATION`, `LIGHT_HUE`, `LIGHT_SATURATION` and `GLOW_HUE` go, and
`ZoneLook.light_hue()` with them (only `test_054` reads it; it compares `band_tint` instead).

## Acceptance

In `tests/acceptance/test_142_caves_in_their_areas_colours.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_each_sheet_is_in_its_areas_cave_colours` | Each sheet's `.json` names the Deepglow palette; every opaque pixel of its PNG is one of its area's `_0` to `_4`; none is another area's |
| R1 | `test_r1_no_shape_moved` | The part names in order, and a checksum of each sheet's opaque pixels, equal the ones recorded from `dev` before the sheets were touched (the test is first seen to pass on the old sheets) |
| R2 | `test_r2_a_room_is_lighter_than_the_rock` | In each sheet `back_0` is all `_4`, `buried_0` all `_1`, and the top row of the floor's edge overlay `_3` |
| R3 | `test_r3_the_dark_is_the_same_everywhere` | `band_ambient` of the four is equal and is 0.34, 0.34, 0.37; `ZoneLook.of(area, 6).ambient()` is 90% of it and stage 30's 80%; `light_at` in earth with no lamp equals it in open space |
| R4 | `test_r4_lamplight_is_the_areas_light` | For each area, `band_tint` is `Deepglow.of_area(id).colour` and `band_glow` its first flora colour; a torch's light in a made stage of that area has that colour |
| R5 | `test_r5_the_party_is_still_lit_white` | In a `Main`, the party's light is white and a pixel in its core is unlit; the unseen stage is still black |
| R6 | none | The old tests of the un-zoned view pass, following the colours |
| R7 | none | Zak reads the pages |

For Zak's playtest: the lane shoots stage 1 of each of the four areas with the party in a fight and with
it walking a tunnel, at both rooms, crops a room 3x, and sets each beside the world sheet's picture of
that area. It says what it saw: is the floor readable, do the heroes stand out, are the old props and
monsters (still in the master palette) lost or garish against it.

## Out of scope

- The far ridges, haze bands and gradient of the world sheet's back wall, and its hanging vines.
- Torches, flames, motes, dripstone, columns, decoration, the doorway, the ladder, the surface, quest
  props and the camp: they stay in the master palette until their own lanes.
- Monsters, effects, numbers and the windows.
- The shapes of tiles or rooms, `RoomCut`, the light's formula or its shaders' structure.
- Removing the un-zoned view or the stratum names.

## Paths

- `assets/sprites/tiles/loam.*`, `clay.*`, `stone.*`, `deep.*`
- `game/ambience/ambience_mood.gd`, `game/ambience/ambience_darkness.gd`,
  `game/ambience/ambience.gd`, `game/ambience/ambience_level.gd`,
  `game/ambience/ambience_room_props.gd` (only where one asks the mood for a colour)
- `game/world/zone_look.gd`
- `tests/acceptance/test_142_caves_in_their_areas_colours.gd`, and its `.uid`
- Tests that pin a tile's colour or a mood's hue may follow: `tests/unit/test_ambience_mood.gd`,
  `tests/unit/test_labyrinth_view.gd`, `tests/acceptance/test_006_labyrinth_view.gd`,
  `test_012_ambient_life.gd`, `test_054_zones_on_screen.gd`, `test_090`, `test_099`, `test_100`,
  `test_101`, `tools/tests/test_art.py` (the lane lists each assert it changed and why; an assert about
  a shape, a ring or what is lit is kept and re-pinned, not dropped)
- `docs/style-bible.md`, `docs/wiki/sprites/tiles/`, `docs/wiki/gallery.html`, `docs/wiki/loop.html`

## Open questions

None.
