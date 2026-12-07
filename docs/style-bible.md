# Style bible

The rules every sprite, tile, effect and UI element in Colony follows, so all of it looks like one game.
`python tools/art.py lint` (the `art` step of `python tools/dev.py check`) enforces the rules marked
**(lint)**; the rest are for the artist and for Zak's eye.

**This is a first pass.** The palette and these rules are Zak's to change; a change lands here, in
`assets/style/palette.txt` and in `tools/art.py` together.

## Palette

- Use only the 32 colours of the master palette, `assets/style/palette.txt` (ENDESGA 32). Nothing else, no
  tints, no blends. **(lint)** A Deepglow sheet takes its colours from a second list instead (see
  "Deepglow sheets" below).
- Every pixel is fully opaque or fully transparent. **(lint)**
- The game's code does not read this palette (spec 180): it is `tools/art.py`'s, for the pictures and
  icons still drawn in it. A colour in code is a Deepglow or UI colour by name
  (`UiColours.colour(&"gold")`, `Deepglow.of_class(id)`), never a hex literal.

## Categories

The category in a sprite's header fixes its size and whether it is outlined. **(lint)** A Deepglow sheet
has sizes of its own and no outline (see "Deepglow sheets" below).

| Category | Size | Outlined |
|---|---|---|
| `hero` | 32x32 | yes |
| `monster_small` | 24x24 | yes |
| `monster_large` | 32x32 | yes |
| `boss` | 64x64 | yes |
| `item` | 16x16 | yes |
| `tile` | 16x16 | no |
| `fx` | any, up to 64x64 | no |
| `ui` | any, up to 64x64 | no |
| `font` | any | no; `white` only (see Text) |

## Outline

- Outlined sprites have a 1-pixel outline in `ink` (`181425`), inside the canvas: every opaque pixel that
  touches transparency or the canvas edge (up, down, left or right) is `ink`. **(lint)**
- Each part is outlined on its own, so it still reads when it moves away from the others.
- `ink` may also be used inside a shape for slits, seams and deep shadow.

## Light and shading

- Light comes from the top-left: highlights on top and left edges, shadow on the bottom and right.
- At most three tones per material: a base, one shadow, one highlight. For example steel is `steel` with
  `slate` shadow and `silver` highlight; red cloth is `red` with `crimson` and `pink`.
- No dithering, no gradients, no anti-aliasing.

## Characters in parts

- A character is drawn as separate parts on one shared canvas (for a hero: `body`, `head`, `weapon`, `arm`,
  the hand over the grip), and the game moves the parts in code (bob, swing, recoil). Parts are drawn in file
  order, later on top. A part the rig has no motion for (a hero's `cape` or `pet`) stands where the
  sheet puts it and moves only as the body does: it leans, squashes, mirrors, flashes and falls with it.
  A hero's `drone` hovers on its own instead (spec 134, `HeroLife`): it keeps its place beside the hero,
  mirrored with it, bobbing `round(2 sin(3.2 t))` pixels, flashes and tints with the body and falls with
  it, and its blades are a row one pixel above its top in the class's colour, its whole width (canvas x 1
  to 7) and then without its ends and middle (2, 3, 5, 6), changing 22 times a second.
- In a Deepglow sheet `e` and `E` are eyes (in the class's colour or its `_hot`): baking lists them per
  part in the `.json` (`"eyes"`), and a hero's eyes blink to `fill` for 0.11 s once every 3.1, 3.7 or
  4.3 s, never during a hit's flash or a fall. The Tinker's pack lamp, `tinker_hot` at 7,14 of its body,
  shows `tinker_dim` for 1.0 s of every 1.3 s. Both are drawn as a copy of the part's texture with those
  pixels changed, so they ride the part.
- Each hero class has idle extras (spec 135, `HeroSparks.EXTRAS`, one table): a glint up the Knight's and
  the Rogue's blade, the Mage's seven stars, sparks wheeling round the Cleric's sun, the Ranger's
  fireflies and leaves, the Bard's notes, the Tinker's falling sparks, the Witch Doctor's spirits and
  smoke. They are whole pixels in the class's colour, `_hot`, `_dim` and `white` only, at most 24 to a
  hero, never faded: a loose piece blinks out over the last fifth of its life. What sits on the figure
  rides its part; what has left it stays in the world and stops at the floor it left. They take a
  status's tint, a wind-up's glow and a fade with the figure, but not a hit's white.
- Every part keeps its position on the full canvas, so stacking the parts unmoved gives the whole sprite.
- Parts overlap where they meet (a head sits over the top of the body, an arm over the shoulder) so no gap
  opens when one rotates.
- The pivot is the pixel on the ground at the feet's centre, by default the bottom centre of the canvas
  (`15,31` for the Deepglow heroes, whose figures are placed for it). The sprite stands and turns around it.
- A part may name its own pivot, the joint it turns around: `[arm] pivot=18,16` (the shoulder). A part with
  none turns around the sprite's pivot. A pivot outside the canvas is a lint failure. **(lint)**
- Put the pivot where the part joins the rest: the neck for a head, the shoulder for an arm, the hand's grip
  for a weapon (the weapon is carried by the arm and turns again at the grip), the root of a wing, the hip of
  a leg.
- Characters face right; the game mirrors them to face left.
- A hero's part names say how the game moves them (`game/entities/character_sprite.gd`): `head`, `arm`
  and `weapon` bob and swing, the head and arm sinking a pixel as it breathes; a part named `eyes` blinks
  (draw it over closed lids on the body). A monster's parts are moved by its script, whatever they are
  called ("Monsters in Deepglow" below).

### The cast

Each character has its own main colour, so the party and the monsters read apart at 1x.

| Character | Category | Main colour | Parts |
|---|---|---|---|
| `knight` | `hero` | Deepglow: black, `knight` orange | body, head, weapon (sword), arm |
| `rogue` | `hero` | Deepglow: black, `rogue` red | cape, body, head, weapon (dagger), arm |
| `mage` | `hero` | Deepglow: black, `mage` blue | body, head, weapon (staff), arm |
| `cleric` | `hero` | Deepglow: black, `cleric` gold | body, head, weapon, arm |
| `ranger` | `hero` | Deepglow: black, `ranger` green, its tally bar `forest` over `pine` | cape, body, head, weapon, arm, pet |
| `bard` | `hero` | Deepglow: black, `bard` pink, its tally bar `pink` over `plum` | body, head, weapon, arm |
| `tinker` | `hero` | Deepglow: black, `tinker` teal, its tally bar `orange` over `brick` | body, head, weapon, arm, drone |
| `witch_doctor` | `hero` | Deepglow: black, `witch_doctor` violet, its tally bar `tan` over `clay` | body, head, weapon, arm |
| `slime` | `monster_small` | `green` | body, eyes |
| `cave_bat` | `monster_small` | `slate` fur, `plum` wings | wing_back, body, wing |
| `skeleton` | `monster_small` | `sand` bone, rusty `copper` sword | body, head, arm, weapon |
| `spider` | `monster_small` | `red`, on `umber` legs | legs_back, body, legs |
| `ogre` | `monster_large` | `tawny` skin, `umber` club | body, head, arm, weapon (club) |
| `goblin` | `monster_small` | `forest` skin, `clay` leather, `steel` blade | body, head, arm, weapon (blade) |
| `mud_golem` | `monster_large` | `brick` clay with `slate` stones, `yellow` eyes | body, head, arm (fist) |
| `fire_imp` | `monster_small` | `orange` skin, `crimson` wings, `yellow` fireball | wing_back, body, wing, arm, weapon (fireball) |
| `clay_hound` | `monster_small` | `tan` with `umber` stripes, `red` eyes | legs_back, body, legs |
| `ghoul` | `monster_small` | `slate` skin, `navy` rag, `cyan` eyes, `silver` claws | body, head, arm, weapon (claws) |
| `crystal_beetle` | `monster_small` | `cyan` crystals on a `dusk` shell | legs_back, body, legs |
| `wraith` | `monster_small` | `white` and `silver` shroud, `cyan` eyes and orb | body, head, arm, weapon (orb) |
| `deep_horror` | `monster_large` | `deep_teal` and `pine`, `cyan` eyes, `magenta` maw | legs_back, body, eyes, legs, arm (tentacle) |
| `slime_king` | `boss` | `green` slime, `amber` crown with a `red` gem | body, eyes, head (crown), arm (pseudopod) |
| `clay_colossus` | `boss` | `clay` with `slate` stone plates, `orange` glowing cracks, `yellow` eyes | legs_back, body, head, arm (stone fist) |
| `bone_lord` | `boss` | `sand` bone under `dusk` armour, `plum` cloak, `cyan` eyes, `steel` great blade | body, head, arm, weapon (great blade) |
| `deep_maw` | `boss` | `pine` and `deep_teal`, `crimson` and `magenta` maw with `white` teeth, `cyan` eyes | legs_back, body, eyes, legs, arm (tentacle) |

Monsters take colours from their depth band: the loam's are free, the clay's are warm, the stone's are cold,
and the deep's are teal and strange.

## Tiles

The labyrinth (`game/world/labyrinth_view.gd`) is drawn from the sheets in `assets/sprites/tiles/`, all of
category `tile` (16x16, not outlined). Each sheet holds many parts; the view picks a part per tile.

- **Earth strata.** `loam`, `clay`, `stone` and `deep` each cover five levels (1-5, 6-10, 11-15, 16-20, then
  loam again). Each is a Deepglow sheet (`palette = deepglow`) in the cave colours of the area that wears it
  (`loam` Mossy Hollow, `clay` the Claypits, `stone` the Old Crypt, `deep` Ember Deep), and in nothing else.
  A pixel's colour is chosen by what it is, `N` being the area's `<id>_N`:

  | What the pixel is | Colour |
  |---|---|
  | Earth, base | `_1` |
  | Earth, highlight (a feature, a lit face, the floor's crust) | `_2` |
  | Earth, shadow, and the boundary under a ceiling | `_0` |
  | Floor top | `_3` |
  | Back wall | `_4` |
  | A mark, hole or crack on the back wall; shade on the back wall | `_3` |
  | A bite out of a ragged edge (open space showing) | `_4` |

- **The back wall is lighter than the earth**, so a room is a pocket of colour in near-black rock, as on the
  Deepglow world sheet, and the floor is a thin line along its foot.
- **Buried earth** (`buried_0` to `buried_12`) is mostly the plain `buried_0`; the others carry one small
  feature (a speck, a stone, a clod, a streak) kept a pixel clear of the tile's edge. Features are rare and
  sit in different places, so no pattern lines up into a grid. The view picks a variant from the tile's
  position, so a tile always looks the same. `back_0` to `back_5` do the same for the back wall.
- **Edges are overlays**, drawn over the ground tile and named by a bitmask of the open sides (N=1, E=2, S=4,
  W=8): `edge_<mask>_<variant>` on earth next to open space, `shade_<mask>` on back wall next to earth, and
  `corner_<mask>` (NE=1, SE=2, SW=4, NW=8) where a floor meets a wall.
  - A **floor** is flat, with a lit top: a row of the floor-top colour over a crust of highlight.
  - A **ceiling** and the **walls** are bitten ragged by up to two pixels. The bites take the back wall's
    colour; the boundary is the shadow under a ceiling, highlight on a face turned to the left (lit),
    shadow on a face turned to the right. `loam`'s ceilings have no shadow above that boundary, where the
    other three have a pixel of it.
  - **Shade** falls on the back wall under a ceiling and beside the walls, never above a floor.
- **The ladder** (`ladder.px`) is two tiles wide, as shafts are: `left` and `right`, with `top_left` and
  `top_right` standing on the floor above the shaft. Wood is `tan` with `clay` and `umber`.
- **Areas, not strata, on screen** (spec 054). The main game shows one stage at a time, and each area wears
  one stratum's look by its place in the list of areas: Mossy Hollow `loam`, The Claypits `clay`, The Old
  Crypt `stone`, Ember Deep `deep` (with that stratum's mood below). Each stage after an area's first keeps
  2% less of its ambient light, never less than 80%, so later stages read a little darker without becoming
  another place. The ladder and the surface are not drawn there; the ways on and back are doorways.
- **The doorway** (`props/doorway.px`, a Deepglow sheet, category `fx`, 32x44) is a rounded stone arch two
  tiles wide, standing on the floor where a shaft would have met it: blocks of `mid` with `fill` joints, a
  wide `fill` opening so the party can vanish into it, and a threshold of `mid` along the floor. Only the
  stones' edges catch the light: `mossy_hollow_light` on the arch's upper left, `mossy_hollow_light_dim`
  along its top and right and on the edges of the blocks below. It is the same sheet in every area: the
  area's light is swapped in for Mossy Hollow's (`PropLight`, as for the quest props and the gates).
- **The surface** (`surface.px`): `sky` is plain `blue`; `ground` is the grass line in `green`, `forest` and
  `pine`, sitting directly on the first row of earth.

The four stratum sheets share their shapes (but for `loam`'s ceilings, above) and their grids, and differ
only in their `colour` lines: symbols `0` to `4` are the area's `_0` to `_4` (they were written by a
throwaway script, as the `create-sprite` skill allows). Keep them that way: a change to a shape belongs in
all four sheets, and a new stratum is the same grid with a new area's colours.

## Light and decoration

Underground is dark, and light comes from torches, the campfire, gold and glowing things (spec 012,
`game/ambience/`). The light is applied over the sprites on screen.

- **Light thins out into the dark, in fine dither.** A lamp's pool has no ring and no rim: its strength falls
  from full at its centre to nothing at its reach along a smooth curve (`a * a * (3 - 2a)`, `a` the share of
  the way in from the reach; `AmbienceMood.falloff`). On screen it stays pixels: each world pixel shows one of
  16 even levels (`AmbienceMood.LEVELS`), the nearer below or above by a 4x4 ordered dither laid on the
  world's pixel grid, so the pattern stays on the wall as the camera moves and a flicker moves it by whole
  pixels. Where pools overlap the stronger light wins (the maximum, never the sum).
- **Two passes.** A multiply pass darkens the world (and the characters) to the ambient colour and
  lifts it toward the lamp's light in each pool. Multiplying alone can never make the dark back wall look
  lit, so an additive pass puts a little of the area's glow colour back near each flame. Keep the added glow small
  (`AmbienceDarkness.GLOW_STRENGTH`) or the pools turn to pale fog.
- **Light fills open space, not earth.** Light is read per tile: a lamp lights open tiles fully, a tile of earth
  touching open space (a wall face, the floor crust) by half (`AmbienceMood.EDGE_EXPOSURE`), so a lit room's
  floor line and wall faces show, and earth further in not at all. The lit shape is the chamber's shape,
  never a disc laid over the rock. Out of every lamp the earth is as dark as
  unlit open space (`AmbienceMood.EARTH_LIFT` is 0): the rooms read because their back wall is lighter
  than the rock, not because the rock is lifted.
- **The party is always in true colour.** The party's light is white, has a full-strength core covering the
  formation of four and a tile either side, then thins out like a lamp's; it lights open space only and adds
  no glow.
- **Mood by area.** The dark is the same in every area and has no hue of its own: the ambient light is
  0.34, 0.34, 0.37 on stage 1 (`AmbienceMood.AMBIENT`), each later stage keeping 2% less of it down to
  80%. A torch's pool at full strength is the area's light (`Deepglow.of_area(id).colour`) and the glow
  near a flame its first glow colour (`Deepglow.flora(id)[0]`); the campfire's light leans from it toward
  `ember` by 0.3, a vault's gleam is `gold` and a glowing prop's light its flora colour. The un-zoned view
  takes the same four moods by stratum (`AmbienceMood.AREA_OF_BAND`).

  | Stratum | Area | Torchlight | Glow | Flames |
  |---|---|---|---|---|
  | `loam` | Mossy Hollow | `mossy_hollow_light` | `mossy_hollow_flora` | the area's light |
  | `clay` | The Claypits | `claypits_light` | `claypits_flora` | the area's light |
  | `stone` | The Old Crypt | `old_crypt_light` | `old_crypt_flora` | the area's light |
  | `deep` | Ember Deep | `ember_deep_light` | `ember_deep_flora` | the area's light (`teal_` frames) |

- **What glows is drawn over the darkness:** flames, embers, glints and glowing mushrooms and crystals. They are
  never dimmed, so keep them small.
- **Sheets** (`assets/sprites/ambience/`, spec 166) are Deepglow sheets, `fx` (the chest an `item`, the
  buried things a `tile`), with no outline. **A cave's thing is a black shape with the area's light on its
  edge:**
  - bodies in `fill` and `mid`, or the area's cave colours `<area>_0` to `<area>_3` for what is part of the
    rock (dripstone, roots, buried things a step lighter than the earth round them);
  - where the light catches, the area's `_light_dim`, `_light` and `_light_hot`, a pixel wide, on the side
    toward the room (the top of a floor prop, a root's tip, a stalactite's lit edge);
  - what glows on its own in the area's `_flora` or `_flora_2` (Ember Deep's caps and crystals);
  - `gold`, `gold_hot` and `gold_dim` only on gold (the vault's chest and coins, the sparkle);
  - fire: a torch's flame is the area's light (`_light` body, `_light_hot` core, one `white` pixel at its
    heart); the START chamber's campfire burns in `ember`, `ember_hot` and `ember_dim`, the one warm thing
    in a cave; embers are `ember_hot` then `ember`; dust is the area's `_light_dim`, a drip its `_light`;
  - bones and eggs pale in `_light_dim`, never white; eyes in the dark two pixels each of `_light_hot`;
    critters black with one pixel of light.

  A sheet used in every area is drawn in Mossy Hollow's names and shown in each area's own by
  `AmbienceSwap` (the area's light, hot, dim and cave colours `_1` to `_3`, swapped on the level's
  canvases; the eyes take `PropLight`'s swap). A sheet or part used in one area only (roots, urn, crate,
  the crypt's pieces, crystals, Ember Deep's caps, each stratum's dripstone, the `teal_` torch frames) is
  drawn in that area's names. Buried things sit near the middle of their tile.
- **Torches** hang on the back wall two rows above the floor, one per seven tiles of chamber width, never over
  a shaft. In a room the party has not entered a torch is out: the sheet's `unlit` part (the bracket gone
  cold, `fill` and `mid` with no light on it) in place of `bracket`, no flame, no embers and no pool. A torch that catches flares: its pool starts at 0.4 of its size, swells to 1.3 in a
  tenth of a second and settles in 0.3 (`AmbienceRooms`). **Props** stand on the floor (a puddle sinks two pixels into the crust) or hang from the ceiling (two
  pixels sunk into its ragged edge), never over a shaft, and never suggest a wall or a ledge.
- **Each chamber kind has a look:** START a campfire between bedrolls; DEN corner webs, a hanging spider,
  bones, a skull and a nest; VAULT a chest among coin piles with a gold gleam.
- **Each area dresses its rooms its own way** (`AmbienceDecor.TABLE`, one row per kind): Mossy Hollow
  roots, mushrooms, dripstone and puddles; the Claypits urns, pots, crates and squat stalagmites; the Old
  Crypt pillars in even rows, alcoves holding a skull or an unlit candle stub, and corner webs, but no
  dripstone; the Ember Deep crystals singly and in clusters, glowing mushrooms, tall stalagmites and the
  most stalactites. A room holds one decoration to one per two columns, a cache room fewer.
- **Dripstone** is part of the cave, and comes in a part for each stratum (`loam`, `clay`,
  `stone`, `deep`), like the earth, each in its area's cave colours `_1` and `_2`, its lit edge `_light_dim`. Stalagmites are 8, 14 and 22 pixels tall; stalactites three lengths,
  hanging in groups of two to four under a dip of the ceiling. A column (`column.px`) is a `_top` and a
  `_foot` for each stratum and each gap of 4 or 5 rows, meeting between floor and ceiling; the crypt's
  pillar (`crypt.px`) is a capital, a drum repeated down to the base, and a base, in dark dressed stone
  with the Old Crypt's dim light down its lit edge. Nothing on the floor taller than 12 pixels
  stands in the middle third of a room 12 columns wide or less, where the fight is, and no new
  decoration gives light.
- **Quest props** (`assets/sprites/props/`, specs 028 and 164): one prop per quest, each in three looks,
  and the dressing lying round it: `chest` (locked chest, `fx` 22x24), `door` (stuck door, `fx` 24x24),
  `wanderer` (hurt wanderer, `fx` 16x24), `stone` (rune stone, `fx` 24x24) and `wire` (tripwire, `item`),
  and `quest_dressing` (`fx` 8x8). They are Deepglow sheets drawn as the monsters are: **a prop is pale
  like a monster, and anything you can gain from carries gold.** A black shape in `fill` and `mid`, picked
  out in a few thin pixels of Mossy Hollow's light (`_light`, `_light_hot`, `_light_dim`, swapped to the
  area's own by `QuestLooks.material()`), with `gold`, `gold_hot` and `gold_dim` only on the chest's seam and
  lock, the wanderer's lamp and the coins and key of the dressing. No outline. A prop stands on the floor
  line two-thirds of the way across its chamber (spec 106, `QuestProps.spot_in`) and is drawn under the
  darkness like the monsters. Its colours are its burst when the quest is done. Out of the party's light
  (spec 038) it carries a glint (the ambience `sparkle`, its tips in the prop's gold or the area's light and
  its heart in their hot shade) at its opaque box's top corner, drawn above the darkness: a slow pulse
  (small, big, small, then nothing, every 2 s), gone in the light and gone for good when the quest is done.

## Text

Two fonts: the pixel font below, for the world in its 640x360 pixels (names, numbers and titles that rise
over the heroes and monsters), and the UI font (spec 058) for everything on the sharp UI layer, which since
spec 062 is every panel, window and tooltip.

### The UI font

`assets/fonts/ui.px` and its bold `ui_bold.px` (category `font`, 9x12 cells, baked like any sprite and
linted), built into a `FontFile` by `UiText` (`game/ui/ui_text.gd`) at size 12 in UI pixels.

- **Metrics.** Capitals and digits 9 pixels tall (rows 0-8, the baseline under row 8), an x-height of 6,
  ascenders to row 0 and real descenders on rows 9-11. Ascent 10, descent 3, a line 13 UI pixels.
- **Proportional, one-pixel strokes** (no 2x2 block of ink in a letter); a glyph's advance is its drawn
  width plus one; a space is 4. **Digits are all 7 wide**, so numbers keep their width as they change.
- **Look-alikes apart by at least 3 pixels:** `1` flagged with a foot, `l` with a tail, `I` with serifs; `0`
  slashed, `O` round; `5` flat-topped, `S` curved; `rn` and `m` differ.
- **Bold** is the regular thickened one pixel to the right: titles, button text, captions.
- **Colour in code.** `UiText.label(text, &"silver", bold)`; no shadow (the layer always draws on a dark
  panel). `UiText.width(text, bold)` measures.
- Look at both, beside the old font, with
  `python tools/dev.py shot --scene=res://game/ui/font_specimen.tscn --name=font`.

### The pixel font

All world and old-HUD text is drawn in Colony's pixel font, `assets/fonts/pixel.px` (category `font`). The project theme
(`game/ui/theme.tres`) makes it every control's default, so a plain `Label` is already on style.

- **One colour.** Glyphs are `white` on transparency, so text can be tinted to any palette colour. Any other
  colour in a font sheet fails. **(lint)**
- **Metrics.** Each glyph is one part on a 5x8 cell, drawn from the cell's left edge: capitals and digits 5
  pixels tall (rows 0-4, the baseline under row 4), lower case 4 tall with ascenders to row 0, descenders on
  rows 5-6, row 7 always empty. Ascent 5, descent 2: a line is 7 pixels plus the label's line spacing.
- **Proportional.** A glyph's advance is its drawn width plus one column of spacing; a space is 3. The advances
  live in `pixel.png.import` (`character_ranges`, one `'c'-'c' <advance - 5> 0 -1` entry per part, in part
  order). Change a glyph's width and you change its entry; `test_009_pixel_font.gd` fails if they disagree.
- **Native size only.** The font's size is 8 (the cell height). It scales only by whole numbers; never set a
  font size other than 8 or a multiple of it.
- **Tell look-alikes apart.** `0` is square, `O` round; `1` has a flag and a foot, `l` is a bare stroke, `I`
  has serifs; `5` is square, `S` round.
- **Colour in code.** `PixelText.label(text, &"yellow")` gives a tinted label with a 1-pixel `ink` drop shadow
  (down and right), which keeps it readable over light ground. `PixelText.width(text)` measures a string.
- Look at it with `python tools/dev.py shot --scene=res://game/ui/font_specimen.tscn --name=font`.

## Effects

Effects (spec 010, `game/effects/`) are drawn in code from Deepglow colours and a few `fx` sprites under
`assets/sprites/fx/` (`coin`, `mote`, `spark`).

- **Squares, not circles.** A particle is a square of whole pixels (a puff or flash has its corners cut);
  nothing is smooth, blurred or anti-aliased. Positions are rounded to whole pixels every frame.
- **Never fade.** An effect ends by shrinking, blinking or flying away, never by lowering its opacity.
  Two status looks (below) are the only exceptions, because the spec asks for them by name.
- **One rule for a colour in the world's words and bits** (spec 180). A class's colour
  (`Deepglow.of_class`, `UiColours.of_class`) is a thing of that hero; an area's light is a thing of its
  cave, its monsters and its guardian; `gold` is something gained; `white` and `bone` are plain; `soft` is
  a miss or nothing; `fill` is every outline and shadow. Nothing is red for harm, green for healing or
  cyan for experience. No script under `game/` asks the master palette (the `harness` step checks).
- **Tinting.** `spark` is `white` so code can tint it any colour (white times a colour is that colour).
  Coins and motes keep their own colours.
- **Numbers.** Damage and heal numbers are the pixel font at 2x (crits at 3x), with a `fill` shadow one font
  pixel down and right: `white` on a monster, the hero's class colour on a hero, `gold` with `!` for a
  crit (on either), `bone` `+N` for a heal. The number of a burning, bleeding or chilled status is the
  class colour of the hero who put the status there, and as above when no hero did
  (`AbilityEffects.number_color`).
- **Banners** use the same font: `WIPED` is `bone`; `LEVEL UP`, the words of a stage made safe
  (`MOSSY HOLLOW 3 STABLE`) and `GUARDIAN SLAIN` are `gold`. The bits that rise with a level are `gold`
  and `white`. A revival's light is a column of the revived hero's class colour round a `white` core,
  its sparks the same two; the sleeping `z` is `bone`. The landing flash of an XP mote is `bone`.
- **Monster bursts** take their colours from the monster's own sheet.
- **Whose colours** (spec 152, `HitColours`, each class's and area's kept once). A hit's sparks and its
  small flash are the striker's: a hero's class colour, `_hot` and `_dim` (`Deepglow.of_class`), a crit's
  `_hot` and `white`; a monster's the light of the area the fight is in, `<area>_light` and its `_hot`. A
  heal's sparkles are the healer's class colour and `white`, the area's light and `white` for a heal with
  no hero behind it. A monster on a Deepglow sheet bursts in its sheet's colours with every third piece in
  the area's light or `_hot`, a puff in the area's `_dim`, and a round ring of the area's light opening
  from its middle to its width in 0.25 s; a Deepglow guardian's three waves likewise, a ring a wave. A
  burst with no area's light puffs in `soft`.
- **Guardians** (spec 024) are the loudest moments. Their announcement is the name at 4x in `white` with
  `GUARDIAN OF <place>` at 2x in the area's light under it, in the upper middle of the screen. Their death is a hard
  shake, a 0.2 s freeze, a burst in three waves of the guardian's own colours (the first opening with a `white`
  flash, the others with one in the area's light, and a puff in the area's `_dim`), a fountain of coins and
  `GUARDIAN SLAIN` at 4x in `gold`.
  Only a guardian's death may go past the particle cap, and only by its own particles.
- **The fallen** (spec 038) are their own sprite turned a quarter turn about the feet, head away from the
  way they faced, and lifted so the back rests on the floor: a quarter turn keeps every pixel whole, so no
  squashed or smeared death pose. They lie until the fight is won or the party revived; after a wipe
  they rise in 0.8 s under the revival light, where the camera has travelled (eased, 0.6 to 3 s) after
  a 1.5 s hold.
- **Guardian fights** keep melee heroes at the guardian's opaque edge, 2 pixels off, never overlapping it.
- **Quests' words** (spec 180). `QUEST!` over a worker is `gold`. The words of a quest done are `gold`
  when it paid gold, a resource or something learned (`Learned Lockpicker`) and `bone` when it paid
  experience; a miss (`Needs Lockpicker`) is `soft`; `Sprung!` is `bone`. The working bar over a quest is
  `gold` on `fill` with a `fill` outline, the name over it `gold` with a `fill` shadow.
- **Bolts.** A bolt is a streak of its caster's colour (a hero's class's, a monster's area's light) with a
  `white` head, heal or not.
- **The rest of the world's marks.** The target arrow is `gold` with a `fill` outline; the gate's tip is a
  panel as the UI's tip is, `mid` inside an `edge` border, its words `bone` and the line about who opens
  it `soft`; the crossing's veil is `fill` and its title `gold`; a closed crack's draught is the area's
  light; a recruit arrives in a `soft` puff; the world's font (`PixelText`) has a `fill` shadow.

### Abilities and statuses (spec 056)

- **Names.** An ability's name rises 8 px over 1.2 s above the fighter's head, in the pixel font at 1x,
  outlined all round in `fill` (one font pixel) as well as its shadow so it reads against any wall, in the
  fighter's colour (a hero's class colour from Deepglow, a monster's most vivid sheet
  colour). At most two stack over one fighter, the newest nearest the head, 8 px apart. Names, words and damage
  numbers are kept inside the band between the HUD's top and bottom panels.
- **Wind-up.** An action's wind-up lights the sprite, pulsing between a quarter and three-fifths at
  6 Hz, for exactly the wind-up's length. An ordinary strike's wind-up is never lit. A Deepglow hero
  glows in its class's `_hot`, a Deepglow monster in the `_hot` of the area's light, and only their
  lit pixels move toward it: `fill`, `mid`, `_dim` and the rim take its hue at their own brightness,
  so the figure stays dark and its light and rim pulse. A sprite with no colour of its own is lit
  `white` all over.
- **A hit's flash.** A struck sprite flashes for 0.08 s as it flinches. A Deepglow figure's lit
  pixels turn `white` and its dark ones (`fill`, `mid`, `_dim`, the rim) only 0.08 of the way
  there; the glow pass brightens that about threefold, so a black figure flashes dark grey with
  white lights and an ability drawn over it stays clear. A sprite on
  an old sheet flashes solid `white`.
- **Landings.** A heavy blow (an ability whose damage is at least 1.5x a strike's; a stun
  alone does not make it heavy) adds a 15 px flash in the striker's `_hot` and ten shards in its colours
  and `white` (an area's light for a monster) on top of the usual sparks; none for an ability a class's
  drawer draws, whose look is the blow. Damage to many draws a flat ring of
  single-pixel squares (one every 4 px, a third as tall as wide) from the fighter or the target out to the
  ability's reach in 0.4 s, then blinks out. A push leaves dust at the feet of those it
  landed on while they slide, in one of the cave's lighter colours (`Deepglow.ramp`, its seventh) and
  `soft`. `Miss` (`soft`) and `Blocked` (`bone`) are words at 1x; a shield shows at
  most one `Blocked` a second, however many blows it takes.
- **Status marks** (`assets/sprites/ui/status_icons.px`, one 7x7 part per status, named as the status) sit
  in a row 2 px over the head: taunting (a red `!`), marked (a target), mighty (a bright sword), weakened
  (a broken one), hasted (an arrow up), slowed (an arrow down). The same marks are the hero frame's icons.
- **Stunned** is three star marks circling the head, and the sprite stops moving.
- **Shielded** (spec 159, `StatusMarks` and `WardArc`) is a ward, not a box: the upper half of an
  ellipse, 1 px thick, as wide as the body plus 3 px a side, its top 3 px over the head and its two ends
  at the body's middle height; nothing below that. It is the wearer's own light, as `HitColours` keeps
  it: a hero's class colour, a monster's `<area>_light`; never the master palette's `cyan`, `blue` or
  `navy`. It wears by steps, never by opacity: with more than two thirds of the shield left it is whole,
  with one `white` pixel running along it once every 2 s; above a third it is dashed (3 on, 2 off);
  below, dotted (1 on, 3 off) in the same colour: a `_dim` cannot be seen on a cave's wall, so the
  dots alone say it is thin. A shield used up (its end straight after the blow that emptied it)
  breaks into six 2 px motes of its
  colour thrown outward from along the arc, shrinking away in 0.3 s (the ability effects' budget); one
  that times out simply goes. Each arc's shape is worked out once per body size and drawn as one
  picture tinted to its colour.
- **Burning, bleeding, chilled** wash the sprite 40% toward `orange`, `red` or `cyan` (on a Deepglow
  figure only its lit pixels, brightest channel above 0.5; its `fill`, `mid`, `_dim` and rim take the
  colour's hue at their own brightness, so the figure stays dark), with three small motes
  of their colours (bleeding drips down; the others rise); their damage numbers are the class colour of
  the hero who put them there.
  **Mending** is green motes rising.
- **Nimble and untouchable** draw the sprite at half opacity: the one exception to "never fade", since the
  spec names it ("the sprite half faded"). It is a state, not an effect ending, and it is whole again the
  frame the status ends.

### Moves and spells (spec 057)

- **Moves** are made in code from the existing parts, never new sheets: a leap (up 12 px in an arc, 8 px
  forward), a spin (a full turn with a small hop), a dash (back 8, through 10), a heavy swing, a throw, a
  brace (a crouch, shield up), a shout (rear back, puff up), a cast (lift 4 px, thrust as it lands), a
  channel (arms up, lift 6, held), a prayer (head bowed, then arms raised) and a flourish (a short hop or
  flick over whatever the hero is doing). Each squashes on landing (shorter and wider) and stretches in the
  air. The blow lands on the simulation's tick; the recovery after is at most 0.4 s.
- **Bounce.** An ordinary strike draws back 3.5 px and steps in 4.5; a ranged shot recoils 2.5. A kill or a
  crit hops 5 px; after a won fight each living hero cheers (a 6 px hop, weapon raised), 0.12 s apart.
- **Particle caps.** Each kind of effect keeps its own: spec 010's combat effects 300
  (`CombatEffects.MAX_PARTICLES`) and spec 056's ability effects 150 (`AbilityEffects.MAX_PARTICLES`),
  so at most 450 at once; past its cap an effect makes fewer particles, never more.

### Ability drawers (spec 143)

- **Where a class's looks live.** Each class has one drawer, `game/effects/classes/<class_id>_drawer.gd`
  (`KnightDrawer`, `MageDrawer`, ...), all made from `ClassDrawer`. A drawer lists the abilities it draws
  (`abilities()`); for those, nothing else draws: no ring of the abilities' effects. The name over the user, the wind-up glow, the body's move, the
  numbers and the status marks stay the shared ones; a heavy blow throws no flash of its own over them. A class's lane touches only its
  own drawer.
- **Colours.** A drawer draws in whole world pixels in its class's three Deepglow colours (`tone()`: dim,
  colour, hot) and `white`, on the glow's layer, so what it draws glows. Nothing turns translucent: a piece
  ends, blinks out pixel by pixel, or shrinks.
- **Acts and sparks.** What a drawer shows is made of acts and sparks. An act is one thing happening (a
  cut, a column, a patch on the floor): it has a place, an age and a life, and the drawer draws it from its
  age alone, so it can be stepped exactly. A spark is a single pixel that flies, falls and bounces on the
  fight's floor. Both run at the game's speed.
- **Caps.** At most 24 acts and 160 sparks a drawer; one more ends the oldest. With nothing live a drawer
  does not redraw; it redraws once more to clear.
- **A new ability's look** is a function in its class's drawer: add its id to `abilities()`, begin its acts
  in `_used` (or `_started`, `_landed`, `_struck`) and draw them in `_draw_act` by their `look`. The Knight's
  Cinder Cleave is the first: a crescent from behind the head to the floor ahead, white-hot at its leading
  edge and cooling from the tail through hot, the class colour and its dim over 0.8 s, embers lifting off
  it, sixteen sparks from each fighter it strikes, and a dim two-pixel scorch on the floor for 3 s
  (with Scorched Floor, as long as the patch, flaring hot along its length at each landing).
- **The Knight's looks** (`knight_drawer.gd`; a look too big for it gets a `RefCounted` of its own beside
  it, `knight_skyfall.gd`, `knight_guard.gd`, `knight_whirl.gd`, that the drawer hands its acts to).
  Arcs and columns of heat, a line each:
  - *Cinder Cleave*: the crescent cut, the scorch, and Backswing's smaller cut swept back.
  - *Skyfall*: embers rise in the wind-up; at the landing a floor wave to the radius, six wavering columns
    (26 tall, 4 shorter and 0.07 s later each step out), eight black shards, sparks, and a 3 s crack.
  - *Ember Guard*: a 19-pixel wall of heat before the Knight for 1.5 s that flares hot, 2 further out, at the
    blow, sparks and a ring from its face; Bash Back's sheet of flame, Shared Wall's smaller walls.
  - *Whirl of Coals*: a turning ring (17 to 20 out, 230 degrees, an inner one dimmer) over a floor ellipse
    until the last spin, sparks from each struck, and a floor wave at the heavy blow.
- **The Ranger's four** (`RangerDrawer`, a look each in `ranger_longshot.gd`, `ranger_volley.gd`,
  `ranger_pounce.gd`, `ranger_snare.gd`). A look works its shape out once as its act begins (where the
  leaves start, where each volley arrow will come down, each vine's height and lean) and keeps it beside the
  act; a later landing is drawn only if a blow, a heal or a status follows it in its tick.
  - **Longshot:** a hot point grows at the bow through the wind-up; at the use a white-headed streak
    crosses to the target in under 0.1 s and is eaten from its tail by 0.3 s, a dozen leaves shed along it
    drifting down for 1.5 s; an arrow stays in the target (a dim shaft, a hot head) for 1.5 s, ten sparks
    from each fighter struck. Split Shaft: a second streak and arrow beside the first; Pierce: the streak
    runs on past the target to its radius; Thorn Burst: thorns stand up from the floor 2 tiles either side of the target for
    0.65 s; Leaf Whirl: leaves circle low over the floor for the patch's life, hot at each landing.
  - **Skyward Volley:** three streaks go up from the bow into the dark; marks blink on the floor where the
    arrows will come down, two a landing, across the radius held; at each landing its two arrows come down
    steeply onto their marks and stay stuck in the floor (a dim shaft, a hot nock) for 2 s, a few sparks
    and a leaf at each. Second Flight adds its landings' marks and arrows; Wide Sky spreads them; Last
    Arrow is one arrow twice as thick with a ring of the class colour opening under it; with Barbed Heads
    or Pinned Down the shafts stay for the patch's life, their nocks flaring white at each landing.
  - **Pounce:** two rings rise over the Ranger (the whistle); a streak leaves the heel along the floor and
    arcs up onto the target; a claw mark of three parallel cuts crosses it, another the other way at the
    second bite; a dimmer streak bounds home to the heel in two hops (0.4 s). The beast drawn at the heel
    does not move. Third Claw: a third mark; Second Beast: a second streak and claws on the other enemy it
    reached (none when it reached the pounce's own target); Howl: a ring from the heel and a rising ring
    over each living ally.
  - **Thornsnare:** four to six vines climb out of the floor round the target to at most its shoulder over
    0.4 s, wavering; their tips bloom (a hot pixel, a dim cross) a moment before the landing; at it the
    thorns bite inward, short hot lines, and the vines sink over 0.3 s. Spreading Roots stands them across
    the wider radius; Second Bloom keeps them for a second bite; Briar Patch stands low briars 3.5 tiles
    either side for the patch's life, biting at each landing; Healing Blossom opens a bloom over each living ally.
  - What waits on the fight (marks, vines, the whirl, briars, a patch's shafts) ends with it; a streak, an
    arrow coming down and a claw already begun play out.
- **The Rogue's four** (`RogueDrawer`, a look each in `rogue_fangs.gd`, `rogue_knives.gd`, `rogue_step.gd`,
  `rogue_thread.gd`, all made from `RogueLook`). Straight cuts and drops, quick, close and red: a drop is a
  spark that falls and lies on the floor a moment (1.1 s in all).
  - **Crossed Fangs:** three dim afterimages stand between the Rogue and the target, thinning one after
    another in 0.2 s; one cut crosses the target at the use and a second the other way at the second cut;
    the cross stays 0.6 s, hot, then the class colour, then dim, dripping, eight drops sprayed as it
    closes; it goes with the target. Third Fang: a level cut through it; Flurry: four short cuts at four
    angles, a spark each; Deep Cuts: the cross drips for the bleed's 5 s.
  - **Fan of Knives:** five short streaks (dim tail, hot body, white tip) fly from the hand in 0.16 s, 0.04 s
    apart; three stay in the target (a hot edge, a dim hilt) 1.5 s, two in the floor short of it 2 s; each
    other fighter struck takes one. More Knives: a second fan; Knives in the Floor: the floor's knives stay
    for the patch, white then hot at each landing with a short cut rising.
  - **Shadowstep:** a dozen puffs rise at the Rogue; a red streak runs along the floor to 12 pixels behind
    the target in 0.1 s and goes out pixel by pixel by 0.45 s, eight puffs rising there; at the stab a short
    line enters the target from behind, white then hot, eight drops out its front. Cull: a longer line
    beside it, white if the target died of it; Twist the Knife: the line turns a quarter, drops again;
    Smoke Bomb: puffs low across its radius for 1.5 s; Slip Away: thin wisps off the Rogue for the dodge.
  - **Red Thread:** a sagging, swaying line from the hand to the target, a flickering hook in it, drops
    falling along it; at the tearing out it is white and taut, sprays ten drops and whips back to the hand
    in 0.2 s. Barbed: three barbs hot along it at each landing; Rip: a short white tug and a spray; Tangle:
    dim threads from the target to each other fighter it reached; Longer Thread: drops from the target for
    the bleed's 3 s.
  - What waits on the fight (the thread, knives in the floor, the bomb's smoke, the wisps, a bleed's drops)
    ends with it; a cut, a knife in the air, a stab and a thread whipping back play out.
- **The Mage's four** (`MageDrawer`, a look each in `mage_lance.gd`, `mage_comet.gd`, `mage_darts.gd`,
  `mage_rift.gd`, all made from `MageLook`). Starlight: thin straight lines, rings and four-pointed flashes
  whose arms shrink over 0.35 s, drawn from the orb at the staff's tip.
  - **Star Lance:** rays fall inward to the orb through the wind-up, and a dim dashed line marks the aim
    for its last 60%; at the use a beam joins orb and target (three rows wide, then one; white, then the
    class colour; gone by 0.4 s), a 16-pixel flash stands on the target and seven twinkles left along the
    path go out one by one within the second. Piercing Light: a small flash on each other fighter it
    struck; Twin Lance and Third Star: a thinner beam from the orb and an 11-pixel flash at each landing.
  - **Comet Fall:** a dim dashed ring on the floor across the radius for the last 0.6 s before each
    comet; the comet falls steeply from the sky in 0.38 s (white head, hot tail, motes behind) and lands
    on its tick: a hot wave runs along the floor, fourteen sparks, and a crater line dims over 1.5 s.
    Bigger Comets widens ring and crater; Fourth Comet a second comet and crater; Craters keeps them for
    the patch, flaring white at each landing; Smoulder stands low flames along them for 0.5 s.
  - **Orbit Darts:** a faint ring with a star for each dart circles the Mage (five, seven with Seven
    Stars); at each landing one peels off and streaks to the target in 0.15 s, a spark and a small flash
    there; the last one's flash is the largest. Scatter: a spark on each other fighter it struck;
    Supernova: a ring opening across its radius in 0.5 s; Star Ward: eight stars turning round the Mage
    for the shield's seconds; Guiding Star shows through the status marks.
  - **Eventide Rift:** two dashed rings round the target turning opposite ways (half the radius out, the
    inner hot), rays falling into them; they close just before the burst; at it a white cross as wide as
    the radius stands 0.3 s with a halo, a dozen motes drifting down. Wider Rift: wider rings and a third,
    dim one outside; Collapse: a smaller second cross; Star Dust: bright motes drifting for the patch;
    Afterglow: a star rising over each ally reached. The target is not moved or squeezed (Drawn In shows
    through its status mark).
  - What waits on the fight (the aim, the rings, a crater's patch, the stars still circling, the ward)
    ends with it; a beam, a comet in the air, a dart in flight and a cross already begun play out.
- **The Tinker's four** (`TinkerDrawer`, a look each in `tinker_lob.gd`, `tinker_sentry.gd`,
  `tinker_scan.gd`, `tinker_welder.gd`, all made from `TinkerLook`). Machined: squares, corner brackets,
  bars, straight streaks and jagged arcs, painted as rectangles; ones and zeros are drawn digits (a 1x5
  stroke, a 3x5 frame), never a font. A burst is square: an outline opening to the radius held in 0.4 s,
  its corners hard and last, a white square at its heart, ones and zeros drifting up and going out.
  - **Gadget Lob:** over the wind-up's last 0.25 s a 3x3 dark gadget with a blinking hot middle arcs (18
    pixels high) from the hand to the target's feet, a dashed line running from the drone with it; at the
    landing the square burst across the radius. Cluster: a small square popping on the floor at each of
    its three landings, left, right, then in the middle; Big Bang widens the burst; Second Lob: a second
    gadget timed to its landing, bursting the same; Live Wire: short jagged sparks standing on the floor
    across its radius for the patch, bright at each landing.
  - **Sentry:** a small turret (a dark box edged in the class colour on two feet, a hot eye, a barrel)
    is tossed down 14 pixels in front of the Tinker and brackets close round the target's figure where it
    is (a flier's in the air); at each landing a short hot streak
    crosses barrel to target in 0.05 s, the barrel kicks back, the brackets go white and a casing is
    thrown up behind and falls. Long Belt fires the same; Twin Barrels: a second barrel and streak, to
    the fighter it struck; Tracer: a longer white streak leaving a dim line 0.4 s; Last Round: a square
    burst round the target.
  - **Scan Beam:** a drone shape (drawn here; the Tinker's own drone stays put) hovers over the target, a
    thin beam sweeping across it, brackets at its corners, and a 19-pixel bar under the floor fills to the
    heavy shot; at it the bar goes white, a thick white streak strikes from the drone shape and ones and
    zeros scatter. Lock On: a second streak; Wide Scan: brackets round each other fighter it marked;
    Overload: a square burst; Readout: three digits rising over each ally reached.
  - **Arc Welder:** a jagged arc (seven points, jagging anew twelve times a second) joins the wrench's tip
    and the target, sparks showering off the weld point at each landing; at the weld the arc goes white
    and thick for 0.12 s and a square burst opens on the target. Long Arc sparks the same; Chain Arc: a
    second arc to the fighter it struck; Flash: a white square across its radius for 0.1 s; Patch Up: a
    small rising square over each ally mended.
  - What waits on the fight (the turret, the scan, the arc, the wire) ends with it; a gadget in the air,
    a streak, a flare its last landing began and a burst play out.
- **The Cleric's four** (`ClericDrawer`, a look each in `cleric_judgment.gd`, `cleric_mend.gd`,
  `cleric_consecrate.gd`, `cleric_sunburst.gd`, all made from `ClericLook`). Gilt: rings passing down over
  a fighter, upright columns and straight rays, the room as drawn setting how far light reaches. A column
  keeps its bright bands narrow (a one-pixel white core, a hot pixel each side, the class colour at most
  two out, dim to its edges, nine pixels at most): the glow pass shows a wide pale shape as a white
  bar. A piece over a fighter a landing struck (a flame, a spark, a light) stands where that fighter
  stood as the landing was told, so one the landing kills still shows it.
  - **Judgment:** through the wind-up a double dashed ring lies on the floor under the target, turning,
    its front half hot, and a halo (a small ellipse outline) comes down over its head; at the use a
    column stands from the floor up past the target to the ceiling (at most 110 pixels), three pixels
    each side of its core (four with Wider Light), thinning to its core over 0.4 s, and two small rings
    rise off it. Wider Light widens the rings with the radius and stands each fighter beside that it
    struck in a thin light of its own; Second Column stands a column half as wide at its landing; Halo
    sets a halo over each ally it reached. Verdict and Sentence show through the status marks.
  - **Mend:** two gold rings pass down over the ally, from over its head to its feet, 0.15 s apart (0.5 s
    in all, the second smaller and hot), following it; a short white line across its chest closes from
    both ends as the first ring passes, and a few motes rise. Second Ring passes a third ring at its
    landing; Overflow one over every ally it mends there; Ward a dashed ring turning at chest height, its
    front half brighter, while the shield lasts.
  - **Consecrate:** a short white line at the planted staff's foot, and a strip of floor across the
    radius turns gold, plain to see all its life: a hot line on the floor's top row, the class colour
    over it, hot ends two rows high and a dim row over its middle, cut at the room's walls, motes rising
    off it; it stays while landings remain and flares white at each, a short flame over each fighter
    struck within its span.
    Wider Ground widens it; Longer Rite keeps it through seven flares; Pyre stands flames twice as tall
    along it for 0.5 s, and the strip goes after; Blessed Floor and Sanctified raise a small ring over
    each ally they reach.
  - **Sunburst:** a hot disc with a white middle over the Cleric's head, a dim ring round it and short
    rays growing off it, while a ring closes in from 44 pixels out over the wind-up; at the landing
    twelve rays run out to the room's walls, floor and ceiling and are eaten from the disc outward,
    white at first, gone in 0.4 s. Each enemy struck takes a few sparks and each ally healed a small
    rising ring. The Cleric is not lifted. Second Dawn holds the disc until its landing and throws the
    rays again there; with High Noon those rays are white and two pixels thick.
  - What waits on the fight (the disc, the strip, the ward) ends with it; a column, rays thrown, a flare,
    a flame and the rings play out.
- **The Bard's four** (`BardDrawer`, a look each in `bard_ballad.gd`, `bard_crescendo.gd`,
  `bard_earworm.gd`, `bard_bassline.gd`, all made from `BardLook`; its notes are one pool, `BardNotes`).
  Pink: arcs of sound, a staff of lines, notes and bars along the floor. An arc is one run a row, its
  outer pixel hot and, three deep or more, its inner pixel dim, so a wide wave is not a pale bar through
  the glow; nothing is drawn on or under the floor's row.
  - **Ballad:** from the use to its last landing a short arc leaves the instrument every 0.13 s and flies
    to the target's middle in 0.4 s, growing, hot as it leaves and blinking out as it arrives; a halo
    opens on the target at each landing that reaches it. Third Verse and Encore keep the arcs leaving
    through their landings, Third Verse with a note riding among them; Marching Beat, Soothing Verse and
    Rousing Chorus raise a note over each ally they reach.
  - **Crescendo:** three arcs (1, 2 and 3 pixels deep), each faster than the one before, leave the
    instrument so that each reaches the target as its landing is due, notes rising off the Bard as they
    start; each holds there 0.12 s, blinking. The loudest one's landing bursts: a wave along the floor
    under the target and four notes. Fortissimo adds a fourth wave, 4 deep, and the burst is its;
    Resonance widens the burst to its radius and sparks each fighter beside it struck; Echo rolls a wider
    floor wave at its landing; Standing Ovation raises a note over each ally.
  - **Earworm:** a staff of three wavy lines, 3 pixels apart (the middle in the class colour, the outer
    two dim), grows from the instrument to the target (the furthest enemy) in 0.4 s, notes riding along
    it and circling the target's head while landings remain; at each landing a note pops off the target
    and a flat ring pulses on the floor under it. At its last landing it pulls back toward the target
    in 0.2 s, a halo stands at the target's feet and six notes are thrown. Stuck in the Head keeps it
    three landings more; Catchy widens the ring to its radius and pops a note off each fighter it
    weakened; Singalong pops a note off each fighter it struck.
  - **Bassline:** a row of bars, 3 pixels wide and one every 4, races along the floor from the Bard
    toward the target, its front arriving as the landing is due: front bars up to 15 pixels with a hot
    top, those behind low and jittering. At the landing a wave runs along the floor at the target across
    the radius and three notes are thrown; the bars fall over 0.6 s. Sub Bass widens the wave; Reverb
    raises bars again round the boom at its landing; Groove and Feel the Beat raise a note over each ally.
  - What waits on the fight (the staff, arcs still to leave, racing bars) ends with it; an arc or wave
    under way, a burst, falling bars, a halo and the notes play out.
- **The Witch Doctor's four** (`WitchDoctorDrawer`, a look each in `witch_doctor_hex_swarm.gd`,
  `witch_doctor_pinprick.gd`, `witch_doctor_soul_siphon.gd`, `witch_doctor_big_juju.gd`, all made from
  `WitchDoctorLook`; the sheet's doll, skull and curse mark are `WitchDoctorStamp`s, painted as runs).
  Violet: spirits, a doll and its pins, a coil of smoke, a great skull, from the head of the skull staff.
  A stamp forms and dissolves run by run, never translucent.
  - **Hex Swarm:** through the wind-up six spirits (a hot head, a tail fading to dim) leave the staff one
    after another, loop over and circle the target, tightening, as a dashed curse ring closes on its feet;
    at the blow a curse mark (a one-pixel white cross, then the sheet's violet one after 0.13 s), a halo, a
    small floor wave, motes, and a ring round the feet widening over 0.9 s. Spreading Swarm and Plague mark each fighter beside it they reach;
    Lingering Hex flares the mark white at its landing; Second Swarm sends three spirits to the enemy it
    reached, which then wears the mark.
  - **Pinprick:** a doll rises before the Witch Doctor, bobbing, a dotted line crawling to the target; at
    each landing a pin flies into the doll and shows on the target at the same angle (shaft violet, point
    white), the third and Fourth Pin's two pixels wide, with puffs; it dissolves after the last pin.
    Needle Storm adds four quick pins; Shared Pain pins each fighter beside the target it struck.
  - **Soul Siphon:** a double coil of smoke grows from the target to the staff in 0.18 s, waving, beads of
    soul and wisps running up it to a growing disc at the staff; a dot of light on the target at each
    draw, a mote over each ally mended; after the last landing held (a draw, or Shared Soul's mending)
    it pulls in to the staff and a halo stands there. Deep Draw keeps it to the sixth draw; Shared Soul and Soul Feast raise a mote over each ally.
  - **Big Juju:** a great dim skull with lit eyes forms over the target, hovering and smoking, and opens
    its jaw as the landing nears; when it reaches someone it drops and bites, a wave runs across the
    radius and motes fly, and it is gone 0.35 s later (a landing that reached no one lets it dissolve with
    no wave). Bigger Juju widens the wave; Aftershock rolls a second wave where it fell; Skull's Favour
    raises a mote over each ally.
  - What waits on the fight (spirits, the doll, the coil, a hovering skull) ends with it, unless the
    landing that ended it was just handed on: that pin, pull or bite plays out. Marks, rings, halos, waves,
    pins on fighters and motes play out.

## UI

The HUD (`game/hud/`, spec 011) sets the pattern for every screen element.

### The UI in Deepglow

The UI is in the world's look (spec 177): dark panels with a lit corner, bone-white text, gold for what
matters. Its colours are one list, `UiColours` (`game/ui/ui_colours.gd`), read from
`assets/style/deepglow.txt`; a shared piece of the UI holds no colour of its own.

| Name | Hex | For |
|---|---|---|
| `fill` | `#0b0a14` | A panel, a button at rest |
| `mid` | `#1a1a2e` | A title bar, a bar's track, a row or button under the mouse |
| `edge` | `#2f3354` | A border |
| `bone` | `#e6efff` | Text |
| `soft` | `#8d96b8` | Quieter text: a caption, a key, a tab at rest |
| `faint` | `#535a7c` | The quietest text, and what is off |
| `gold` | `#ffc94a` | What you gain or can act on: a title, a lit button, a marker |
| `white` | `#ffffff` | A bar's leading edge and shimmer |

A class's colour (`knight`, `knight_hot`, `knight_dim`) and an area's light are asked by name from the
same place (`UiColours.colour`, `of_class`, `of_area`). An unknown name is magenta.

**The UI says a state in words, brightness and blinking, never in a colour.** There is no red for danger
and no green for good: a thing that is on is lit gold, a thing that is off is faint and dashed, a thing
that wants attention blinks, and what a hero is doing is a word. Nothing on the UI layer glows or blurs:
a lit thing is lit by its colour against `fill`.

- **A panel** (a window, a piece of the frame of the screen, a tooltip) is `fill` with a one-pixel `edge`
  border, a `bone` mark over the border at its top left corner (4 pixels along each side) and a `faint`
  one at its bottom right. It is one stylebox, `UiTheme.PanelBox`, behind `UiTheme.WINDOW`, `FRAME` and
  `TIP`. A window's title bar is `mid` with an `edge` line under it, its name in bold `gold`,
  `<key> or Esc to close` in `faint`, and an `x` button.
- **A button** has four looks: at rest `fill` with an `edge` border and `bone` text; under the mouse `mid`
  with a `bone` border; lit (a toggle that is on, or pressed) a `gold` border, `gold` text and a 2-pixel
  band along its bottom, inside the border, of gold at 30% over `fill` (`gold_hot` text when also under
  the mouse); off, `faint` text and a dashed `edge` border, 2 pixels on and 2 off. At least 4 UI pixels of
  padding round the text and 20 or more tall; a key hint (`Shop  U`) in `soft` after the text.
- **A key cap** is `soft` text on `fill` with an `edge` border, two pixels of it below (`faint` text on a
  button that is off).
- **A marker** (`UiBadge`) is a bold `fill` number on a `gold` tag that pulses between full and 35% in two
  steps, lifting a pixel on the beat.
- **A bar** (`UiBar`) is light in a tube: a `mid` track with an `edge` border, the fill in the colour it is
  given (`bone` if none), a one-pixel `white` leading edge at the fill's end (none when empty or full) and
  a shimmer, slanted bands of white at 34% over the fill, 2 pixels wide every 16, sliding one spacing each
  1.6 s in 8 steps. The thin bar is the experience line: 3 pixels, `bone` on `mid`, nothing more. A bar
  fills in whole pixels and has no darker bottom row.
- **A tooltip** is a panel with `bone` text, its title bold `gold`; a card's kind is `soft`.
- **A tab** at rest is `fill` with an `edge` border and `soft` text; under the mouse `mid` with `bone`
  text; the open one `fill` with a `gold` line along its top and `gold` text; off, `faint`.
- **A scroll bar** is a `fill` track with a `faint` grabber, `soft` under the mouse, `bone` held.

**The frame of the screen (spec 178).** The pieces round the edge of the screen give a colour four
meanings and no others: a class's colour is that hero's; an area's light is that area's guardian's; `gold`
is a gain or something to act on; `bone`, `soft` and `faint` are louder and quieter. Fighting, resting,
down, recovering, safe, within reach and dangerous are said by the words the frame already shows, by
`bone` against `soft` or `faint`, and by blinking. **A blink** is two steps, whole and 35% (as the marker
pulses), 0.4 s each, on the bars' clock (`FramePiece.blink_dim`), so everything that blinks blinks
together. A piece that draws a bar draws it again only as the shimmer steps, and only while it is seen
and holds something.

- **A hero's frame** is its class's: the name in bold in the class's colour, the health bar a tube of the
  class's colour at any health, the portrait in a `mid` box whose border is the class's colour at 45% over
  `edge`, the two corner marks of a panel. The level is `soft`; `gold` for a level just gained or points
  to spend. The experience bar is the thin `bone` line. The health number is `bone` with a one-pixel
  `fill` outline, so it reads on any class's colour and on the bands sliding under it. At a quarter of its
  health or less the bar and the level blink (the level between `bone` and `faint`). A hit flashes the
  border `white` and the portrait's box white at 45% over `mid` for 0.12 s; the fill never changes. The
  chosen hero's frame (its window open) has a border of the class's colour. A hero down is grey: name,
  border and bar `faint`, the word `Down` in `bone`; `Recovering` likewise while the bar fills in `soft`
  as the revival comes. Status icons keep their pictures.
- **The place panel.** The area's name, `Target`, the line of what the party is doing (whatever it is)
  and `Safe N` are `soft`; the stage number, large, and the target are `bone`; a stage just reached is
  `gold` for a moment and `Safe N` steps up in `gold`. `Auto on` is a lit button.
- **The countdown and the catching-up bar** are `gold` tubes; the countdown's note (`Stable` too) is
  `bone` and what comes next `soft`.
- **Goals.** A sentence is `bone`, its detail `soft`, a price `gold`. A goal of reaching has a `gold`
  tube; one of learning (a level, a microskill) the thin `bone` line. A goal met flashes a `gold` border
  on `mid`, then shows a `gold` tick and its sentence in `gold` until it leaves. The `>` of a goal to act
  on is `gold` and blinks.
- **The purse.** Gold is `gold`, `gold_hot` as a coin bumps it; a resource's count is `bone`, its icon
  carrying the colour, and `faint` while it shows none. The speed is `soft` (lit, as a button is, above
  1x).
- **The stage list.** A held stage has a `bone` rung, 2 pixels; any other a `faint` one, 1 pixel. The
  party is a `gold` diamond with its number framed in `bone`; the target's number is framed in `gold`,
  with a `gold` arrow. A stage within reach has its number in `bone`, any other in `soft`, and a dangerous
  one has a 2x9 `bone` tick (`!`) before its number that blinks. A guardian's name is `soft`, `bone` on a
  dangerous stage, `faint` with a `soft` line through it once beaten (its skull `faint` too).
- **The boss bar.** The guardian's name is `bone`; its bar is a tube in its area's light
  (`UiColours.of_area`), a hit flashes it `white`, and lost health drains behind the fill in the light's
  dim. Its number is outlined as a hero's is.
- **The ticker** is `bone`, with the first hero class it names in that class's colour; **the defeat
  note** is `bone`, its first line bold; **a milestone's banner** is a `fill` box with a `gold` border, its
  headline bold `gold`, its line `bone`, its picture in a `mid` box with an `edge` border; **a burst** flashes
  `white` then `bone` and its sparks go `gold_hot`, `gold`, `gold_dim`; **a beaten guardian's tick** on the
  map is `gold`; **a speech bubble** is its own `fill` box with an `edge` border and `bone` text.

**The windows (spec 179).** A window's content gives a colour the same four meanings. A hero's things are
its class's colour, asked by name through `ClassTint` (`game/ui/windows/class_tint.gd`; a class with no
figure of its own is `bone`, its dim `soft`); `gold` is what you can take or afford; what you lack is dim,
and a price you are short of is underlined with dashes; a rank is pips of light. No window's script names
`Palette` or a master-palette colour (the `harness` step, which holds all of `game/` to it, and spec 179's
R1 test check).

- **The hero window.** The title is the class in bold `gold`, as every window's. Under it the class's name
  is the class's colour and the portrait stands in a `mid` box with a border of the class's colour (`edge`
  for a hero down). Role and captions are `soft`, the health number `bone`, the level `soft` and `gold`
  while the hero has a point to spend. The health bar is a tube of the class's colour, drawn again only as
  its bands step, and blinks between whole and 35% over `mid` at a quarter of its health or less;
  experience is the thin `bone` line. The state word (`Fighting`, `Resting`, `Down`) is `bone`, and `Down`
  blinks between `bone` and `faint`. A tab's tag is a marker: `fill` on `gold`.
- **Stats and skills.** A stat's name is `soft`, its number `bone`, what raises it `gold`. A skill the hero
  has is `bone` with what it answers in `soft`; one to come is `faint`, name, level and answers.
- **Talent nodes.** A taken node has a border of the class's colour and a fill of the class's colour at
  16% over `fill`, its tick in the class's colour, its picture at full; a head's name is then the class's
  colour, an augment's `bone`. One that can be taken now has a `gold` border that blinks to `gold_dim`, on
  the one blink's clock, and a `gold` name. One that is open with no point to spend has a steady `bone`
  border and a `bone` name. A closed one is `fill` with an `edge` border, a `faint` padlock, a `soft` name
  and its picture at 25%. `Known` and such lines are `soft`; `Learn: 1 point` is `gold` with a point to
  spend and `faint` with none. Points to spend are `gold`, in big letters; with none the line is `soft`. A
  join is the class's colour once the node it needs is taken, `faint` before. A paragon cell's medallion
  has the same three looks: held, to take, and with no rank and no point a closed node's (`fill`, an
  `edge` border, its picture at 25%, no padlock).
- **A hero's tooltip** (an ability, an augment, a node) names it in bold in the class's colour; its kind
  and timing are `soft` on the line under it; its text is `soft`; what you can do (`Click to learn`) is
  `gold`, what is done (`Known`, `Learned`) `soft`, what stops you (`Needs Fireball`) `faint`. An upgrade's
  card is named in `bone`.
- **A picture's frame** (`UiIcon`) is `mid` with an `edge` border; `gold`, blinking to `gold_dim` on the
  one blink's clock, when it is something to act on (`gold_hot` under the mouse); owned, a `soft` border, or with a tint the tint's
  colour over a fill of it at 16%; closed, `fill` with the picture near black. A padlock is `faint`.
- **The camp.** The card under the mouse is `mid` with an `edge` border, and nothing on it moves. A name is
  `bone`, its key `faint`, rank and numbers `soft`, what the next rank gives `bone` (`Mastered` in `gold`);
  a number counting up after a buy is `gold`. A rank is a row of pips: a whole `bone` rectangle for a rank held, `fill` inside an
  `edge` border for one not, so it shows on the card under the mouse too; a pip just bought flashes `white` then `gold` in a `gold`
  ring. The buy button carries the price: lit `gold` while the party can pay, off and dashed while it
  cannot, with a dashed `faint` line (2 pixels on, 2 off, 2 under the baseline) under each part of the
  price the party is short of, the gold or the resource with its icon. `Needs ...` is `soft`.
- **The roster.** A card's title is the class's colour. A hero in the party has a border of its colour; one
  at camp, or one waiting to be recruited, an `edge` border; the choice a swap starts from a `gold` one.
  Level is `bone`, `At Camp` and a mark `soft`, an artifact's name `gold`, a request `bone`; `Recruit` is
  lit while the party can pay and off while it cannot. The line that says what to choose is `gold`.
- **The map.** An open area's name is its light's colour (`<area>_light`), a closed one's `soft`. The card
  of the area the party is in carries the `gold` diamond before `Here`, which is `bone`; `On the way` is
  `soft`. An open area's level is `bone` and its stages `soft`; a closed one's level `soft` and its stages `faint`. A card
  is `fill` with an `edge` border, `mid` under the mouse, a `gold` border when chosen, no border when
  closed. In the foot the stage is `bone` and its risk `soft` at any risk; a dangerous one has the stage
  list's 2x9 `bone` tick after the word, blinking.
- **The tally.** A hero's name is its class's colour and its bar a tube of it; an ability's bar is a
  smaller tube of the same colour. Numbers are `bone`, shares and captions `soft`. The open line, and the one
  under the mouse, is `mid` with an `edge` border. The open measure and span are lit buttons.
- **The journal and the away report.** A line that tells a gain (a stage reached, a level, a quest done, a
  guardian slain, something found) is `gold`; a loss or a miss (a wipe, a quest missed, a gate left
  sealed) is `soft`, and its words say which; any other is `bone`. The first hero class a line names is
  in that class's colour. Times are `soft`. In the report a hero's row has its name in its class's colour
  and its levels in `gold` (`soft` for none).
- **Orders and help.** The chosen option of an order is a lit button; an order's name is `soft` and what it
  means `bone`. Each key in the help is in a key cap: `soft` bold letters on `fill` in an `edge` border, two
  pixels of it below.

Where the paragraphs below still name a master-palette colour for a window or a piece of the frame of the
screen, the rules above replace it.

**The UI layer (spec 058).** Windows and the button bar are drawn on the sharp layer in UI pixels, themed in
one place (`UiTheme`, `game/ui/ui_theme.gd`), in the looks above. Tooltips are one sentence. The button
bar sits at the bottom right just above the
hero frames: a button per window, 28 tall, with a 16x16 icon (`assets/sprites/ui/window_icons.px`), the
window's one-word name in the plain weight and its key in a key cap, then `Reset`,
which puts the windows back (spec 068). A bar button has less padding than other buttons, 4 pixels at the
sides and 3 above and below, and 2 between buttons, so the row fits. Where the row is short of room
(960x540) each button is its icon over its name, 38 tall, with the key in a smaller cap (one pixel of
`fill` round the letter) on the button's top right corner, over its edge. A bar button's tooltip is
`<title> (<key>): <what the window is for>.` A button's marker is on the top left corner of the button's
icon, reaching
no more than 2 pixels outside the button (so never onto the next button, nor under a window standing
beside the bar) and never on its name or key, on the bar's own
layer: over the bar, under every window (spec 062).

**The management windows (spec 059).** The shop, the area map and the tally are windows. Their numbers and
ranks are `white`, captions and sentences `silver`, hints `steel` or `slate`, a bonus `green`, and what is
missing `orange`. A bar is a `UiBar` (ranks, and the hero's class colour in the tally). A row or card that can be
clicked is a `night` box that lights to `dusk` with a `steel` edge under the mouse; the chosen one has a
`yellow` edge; a closed area's card is sunk (`night` edge) with its text in `slate` and its sprites dimmed.
Numbers in a column are right-aligned; the font's digits are all one width, so they line up.

**Goals, stages and news (spec 062).** The last of the HUD is on the sharp layer, in UI pixels, on the
theme's panels, and windows draw over it as over the world. Their colours are "The frame of the
screen", above.

- **The goals** sit under the place panel at the left: `Goals` in bold `soft` and `G hide` in `faint`
  over up to three rows. A row is a small `soft` square (a tick once done), the sentence, and under it a
  6-pixel place for its bar with its count to its right; a goal to act on has no bar and its price, then
  a `>`. A row under the mouse is lit as a button is.
- **The stage list** stands at the right edge under the purse, 150 pixels wide: the area's name in bold
  `soft` over an `edge` line, then 12 rows of 24 pixels between two `faint` rails, each stage's number in
  bold and, beside a guardian's stage, a skull and the guardian's name. Its hover line is the theme's
  tooltip box, left of the list.
- **The ticker** is one line on a small panel just above the hero frames, centred unless that would put
  it under the button bar; it steps down `bone`, `soft`, `faint` as it goes, and a click on it opens the
  journal.
- **The defeat note** is a panel in the upper middle with its first line in bold, the reason under it
  and up to three theme buttons; it lies over every window and nothing hides it.
- **The away report** is a window in the middle of the room: a two-column list (labels in `silver` or the
  row's colour, values bold and right-aligned) and a `Back to the game` button.
- **The catching-up bar** is a panel in the middle of a `fill` room: `Catching up...` in bold `bone` over
  a `gold` tube.

The rules below were the old HUD's, in the world's pixels; the panels they describe are windows or the
pieces above now, and they stay for their colours and marks.

- **The hero sheet** (spec 026) is the shop's twin on the left: a `HudPanel` dropping from under the top
  band below the depth panel, ending well above the party frames (a 12-pixel strip stays clear above them).
  The portrait is the frame's icon at 2x in an `ink` box with a `dusk` edge, the class name is the font at
  2x in `white`, sections are split by 1-pixel `dusk` lines, stat names are `steel` captions with `white`
  values and an upgrade's bonus in `green` after them. The hero's activity is one word or phrase in the colour
  of the HUD's state word (`orange` fighting, `green` healing or resting, `red` down). The frame whose sheet
  is open has a `yellow` edge with an `amber` bevel. Since spec 034 the sheet is at most 240x150: the header
  (portrait, class, role, level, activity, health and XP with their bars) is always shown, then a row of tab
  buttons (`Stats`, `Talents`, `Skills`) standing on a `dusk` line, the open one lit as a toggle is, with the
  keys in `slate` at the row's right (`Q E tabs   Tab next hero`). Only the open tab's page is shown; the
  panel keeps one size on every tab so it never jumps, except Talents (below). A tab's marker sits beside it,
  against its right edge, not over its name.
- **The talent tree** (spec 055) is the sheet's Talents tab, and the one tab that makes the sheet taller
  (240x278, still clear of the ticker's strip): the whole tree fits with nothing to scroll. The unspent points
  in `yellow` (or when the next comes, in `steel`) over the tree, with `Reset <price>` at the right and, when it
  is greyed, why in `slate` beside it. The trunk's three nodes in a row, then the two paths side by side under
  their names, four nodes each in a column, joined by 1-pixel lines (`silver` between taken nodes, `slate`
  otherwise, `dusk` into a closed path). A node is a box holding its ability's own picture (since spec 063 a
  16x16 picture at 2x in a 34x34 box), its
  ability's name beside it: taken is a `pine` box with a `green` edge, a small `green` tick and the name in
  `white`; one that can be taken now has a `yellow` edge stepping to `amber` once a second and its name in
  `yellow`; a plain one has a `dusk` edge and a `steel` name; a closed one is an `ink` box with no picture and
  a `slate` name, its path's name `slate` with a `silver` line through it, and the chosen path's name `white`.
  Under the tree, past a `dusk` line, one fixed place tells the node under the mouse (or last clicked): its
  name in `white` with its kind at the right in `steel` (`Action, every 8 s`, `Passive`), the description in
  `silver` over two or three lines, and the reason in `red` (`green` `Taken`, `yellow` `Click to take it`);
  a question replaces it in `yellow`, with its two buttons under it. The paragon points come last, past
  another `dusk` line: a `+1` button, the stat's name in `white` and its bonus in `green` for each.
- **Markers** that ask for attention are the UI's marker (above), pinned to a corner of the button they
  belong to.
- **The boss bar** (spec 024) is a top-band panel of its own between the depth panel and the shop tab,
  centred: the guardian's name in capitals over a bar in its area's light ("The frame of the screen",
  above).
- **Reading the party** (spec 027). The depth panel's state is a short sentence in the state's colour
  (`Heading down to depth 5`, `Fighting the Slime King`), and the panel grows to hold it, never into the boss
  bar or the shop tab. The road to stable is the panel's third column, after its own `dusk` divider:
  `Stable in m:ss` in `silver` over a 40x5 bar filling in `yellow`/`amber` on `ink`, and what auto-push does
  next (`then depth N`) in `steel`; a stable depth reads `Stable` in `green`, with no bar. A fallen hero's
  frame reads `Down` in `red` where the level was, and all four read `Recovering` in `pink` during a revival.
- **The journal ticker** is an overlay like the shop (the journal itself is a window on the UI layer since
  spec 058). The ticker is a one-line `HudPanel` centred
  just above the party frames, its sentence in `white`; after 4 s the text steps down `silver`, `steel`,
  `slate` (0.2 s each) and the panel goes. Text never fades by opacity. The journal window (`J`) lists the
  game time in `steel`, the newest line in `white` and the rest in `silver`.
- **Help and tooltips** (spec 030). Help is a window on the UI layer since spec 058: `steel` section
  captions (`The idea`, `Keys`), the idea in `white`, the keys in two columns, each key in `yellow` with what
  it does in `silver`, and a `steel` footer. Its button is on the button bar. An old HUD
  tooltip is one line of `white` text on a 13-pixel `night` panel with a `slate` border: under the top band
  for a top element, just above a bottom one, never over what it explains.
- **The depth ladder** (spec 033) is the one HUD panel that stays up below the top band: 52 pixels wide on the
  right edge, from under the top band to well above the ticker's strip, hidden while the shop (which drops
  into the same place) is open. `Depths` in `steel` over a `dusk` line, then 12 rows of 20 pixels, all drawn
  in code: two `slate` rails with a 3-pixel rung between them per depth, `silver`/`steel` solid when held,
  `green`/`forest` for the safe depth, a `steel` outline when visited, a 1-pixel `dusk` line when never
  reached. The depth number sits left of the rails in the colour of how that depth looks for the party
  (spec 043): `cyan` safe, `orange` within reach, `red` dangerous, never the `white`, `yellow` or `green` of
  the party's, the target's or the safe depth's marks. The party is a 7x7 `white` diamond with an `ink` edge and a `cyan`
  glint, bobbing a pixel; the target is a 4x7 `yellow` arrow left of its number; a guardian is a 5x5 `white`
  skull right of the rails, `slate` and crossed in `red` while beaten. A rung under the mouse gets a `slate`
  outline, and after the tooltips' delay its line shows left of the ladder in the tooltip's box, with
  `Click to send the party here` in `yellow`, and under it, in the risk's colour, `Within reach` or
  `Dangerous: heroes are level L`. It scrolls smoothly, never a whole rung in one frame. Scrolled away by the
  wheel, it shows a 15x8 `night` box with an `ink` edge, holding a 7x4 `white` triangle pointing toward the
  party: in the caption's row just right of `Depths` when the party is above, on the panel's bottom edge over
  the rails when below, never over the party's diamond, which is drawn above everything else on the rungs.
  Since spec 047 the target's number sits in a 21x14 `yellow` frame whose left edge the target's arrow
  touches, and the party's in a 19x12 `white` frame one pixel inside where the two share a rung, so neither
  depends on the number's risk colour.
- **The goals tracker** (spec 037) drops from under the top band at the left, below the depth panel, in the
  place the hero sheet and journal use (it hides while either, or the tally, is open): `Goals` in `steel` and `G hide` in
  `slate` over up to three rows. A row is a small `steel` square (a 7x5 `green` tick drawn in code once
  done), the sentence in `white`, and under it a 4-pixel bar (`cyan`/`blue` for levels and XP,
  `yellow`/`amber` for depth) ending at one column for every row, with its count in `steel` to its right; a
  gold goal has no bar and its price in `yellow` at the sentence's right. A finished row flashes `forest`
  with a `green` edge (text `white`), then its sentence and bar turn `green` for 3 s. Since spec 042 each row
  is a button: under the mouse it is lit as a `HudButton` is (`slate` fill, `steel` bevel, `ink` edge), a
  finished row is not, and a gold goal ends in a 3x5 `>` in `yellow` with an `ink` shadow, drawn in code
  after its price. The depth goal's click flashes its rung on the ladder for 1 s: a `yellow` outline round
  the row with an `amber` one inside it, blinking on and off every quarter second.
- **The defeat note** (spec 041) is an overlay of its own after a wipe: a `HudPanel` centred across the
  screen, its bottom 6 pixels above `WIPED` (popped size) and so below the goals tracker. What beat the party
  in `white`, the reason under it in `silver`, both centred, then a centred row of up to three `HudButton`s 4
  pixels apart; `Holding` is lit as a toggle is, only while the order is Hold. 8 s after the heroes stand (not while
  the mouse is on it or a panel hides it) its text steps down `silver`, `steel`,
  `slate` (0.2 s each), buttons too, and it goes; never by opacity. It hides while any panel is open.
- **The party tally** (spec 045) is a damage meter in the hero sheet's place and at its size (240x150),
  never sharing the screen with the other panels. `Party tally` in `yellow`; the span switch (`Last fight`,
  `Session`) as two buttons left of the `x`, the chosen one lit as a toggle is; three tab buttons (`Damage`,
  `Healing`, `Taken`) on a `dusk` line with `Q E tabs   T close` in `slate`; the fight's line in `silver`
  (`Last fight: 3 ogres, depth 7, 14 s`); then a row per hero in party order: the frame's portrait in a
  20x20 `ink` box with a `dusk` edge, the class in `white`, the number in `white` and the share in `steel` at
  the right, over an 8-pixel bar on `ink` in the class's colour (knight `red`/`crimson`, rogue
  `orchid`/`plum`, mage `blue`/`navy`, cleric `amber`/`copper`), the largest row full and the bars easing as
  every bar does. On the Session span each hero's quests are a `green` line under the bars. Its button
  sits left of the party frames, as tall as one: three small bars in `red`, `blue` and `amber` on `ink`
  edges over a `T`, lit while the tally is open.
- **The area map** (spec 053) is an overlay like the help panel: centred under the top band, left of the
  depth ladder, ending above the ticker's strip, at most 34 pixels a row so six areas fit. `Areas` in
  `yellow`, `W close` in `slate` and an `x` button over a `dusk` line; then a row per area on its own
  `night` panel: the name in `white` with `Here` in `green` or `On the way, 7 s` in `tan` after it, the level
  of the first stage in `silver` and the safe and furthest stage in `steel` under it, and at the right the
  area's monsters standing at rest (at 1x up to 32 pixels tall; a guardian's 64-pixel sprite at half size),
  then, after a `dusk` line, its guardian with the goals' 7x5 `green` tick once beaten. A closed area has no
  panel of its own: its name is `slate`, its line says which guardian opens it, and its sprites are darkened,
  never faded. A row under the mouse is lit as a `HudButton` is; the chosen row has a `yellow` outline with
  an `amber` one inside. Under a `dusk` line the footer shows the chosen area, `-`, the stage in the ladder's
  risk colour (`cyan`, `orange`, `red`), `+`, `Go`, and the risk in words in the same colour. The area's name
  in the depth panel is the map's button: outlined `yellow` under the mouse and `green` while the map is
  open, with the usual amber marker at its top-right while an area has opened since the map was last seen.
- **Frame markers** (spec 037) sit inside a hero frame's top-right corner, not above it (the ticker's strip
  stays clear); the level moves left of the marker.
- **The target arrow** over the party is the one HUD-like mark in the world: a 9x10 arrow drawn in code,
  `gold` (the target's colour) with a `fill` outline, bobbing two pixels, above the effects' darkness.
- **Bars** have an `ink` border and fill from the left in whole pixels, with a darker bottom row: health is
  `green`/`forest` above half, `yellow`/`amber` down to a quarter, `red`/`crimson` below, on `dark_brown`;
  XP is `cyan`/`blue` on `ink`. Bars ease to a new value over about 0.3 s, never jump.
- **Text.** Captions in `steel`, values in `white` or `silver`, levels and the target in `yellow`. Big
  numbers (the depth, the gold) are the font at 2x with a 2-pixel shadow. Dim things are `slate`.
- **Icons** are 16x16: a class's picture is cut from its hero sheet by `HeroPortrait.of` (the parts laid
  over one another, the square round the head, moved to keep every pixel of the class's colour), so a new
  class needs no picture of its own. `assets/sprites/ui/hud_icons.px` (category `ui`) holds the `skull` for a
  fallen hero and the `coin`; its four class portraits are no longer read.
- **Resource icons** (spec 052) are 8x8 parts of `assets/sprites/ui/resource_icons.px` (category `ui`), one
  named for each resource's id: a `cyan` glowing mushroom on a `silver` stalk (glowcaps), a `sand`-to-`umber`
  lump (clay), two crossed `white`/`silver` bones (old bones) and a coal burning `yellow` to `crimson`
  (embers), each drawn with an `ink` edge so it reads on any panel. They stand beside the gold with their count
  in `white`, on the shop's rows (the price `white`, `slate` while the party has too little) and the area map,
  and rise from a monster that drops one. A new resource needs a part named for its id.
- **Pictures** (spec 063, replacing spec 055's eight shared talent pictures) are 16x16 parts of
  `assets/sprites/ui/pictures_<group>.px` (category `ui`; groups `knight`, `rogue`, `mage`, `cleric`,
  `upgrades`, `paragon`, `skills`), one per thing a player can gain, named for its id and found by it
  (`UiIcon.picture(id)`). Each shows what the thing is or does, with an `ink` edge round every shape and
  light from the top-left; the abilities of one class differ in shape and colour so none is mistaken for
  another at a glance. New content needs a part named for its id (spec 063's R1 test fails without one).
  Placeholder art. `python tools/dev.py shot --scene=res://game/ui/picture_specimen.tscn --name=pictures`
  shows them all.
- **The slot** (`UiIcon`) frames a picture: large, at 2x in a 2-pixel bevelled frame (36x36); small, at 1x in
  a 1-pixel frame (18x18). Owned: `amber` edge, `yellow`/`copper` bevel, full colour. Ready: `yellow` edge
  stepping to `white` and back every 1.2 s, `white`/`orange` bevel, full colour. Locked: `slate` edge, the picture dimmed by half.
  Closed: `dusk` edge on `ink`, the picture barely there and a small `silver`/`steel` padlock at the bottom
  right. Under the mouse the edge goes a step brighter, except
  owned's: it keeps its `amber` edge and brightens its picture and its bevel's light to `white`, so owned
  and ready never share an edge colour. A frame is square or has its corners cut. A count
  sits at the bottom right in bold `white` with an `ink` shadow.
- **The card** is a tooltip with the picture at 2x on the left and beside it the title in bold `white`, the
  kind in `steel`, the body in `silver` wrapped at 240 pixels and the stand in the caller's colour.
- **The burst**: the control's frame flashes `white` then `silver`, twelve 3x3 sparks with `ink` edges spread
  in a ring stepping `yellow`, `amber`, `orange`, and the control pops to 1.3 times and settles, 0.6 s in
  all. **The banner**: a `night` panel with an `amber` edge unrolling downward at the top middle under the
  top band, the picture at 3x in a `yellow`-edged `ink` box, the headline in bold `yellow` and the line in
  `silver`; 2.5 s, or until clicked. It is never wider than the room between the middle and the goals or
  the stage list; its line wraps to two lines at most, the second ending `...` when cut short.

## Sound

Sound effects (spec 021) are made like the sprites: each is a small text recipe, `assets/audio/sfx/<name>.sfx`,
baked by `python tools/sfx.py bake` into a 16-bit mono 22050 Hz `.wav` beside it. The recipe format is in
the docstring of `tools/sfx.py`: one or more `[part]`s, each a wave (`square`, `triangle`, `saw`, `sine` or
8-bit `noise`), a start, a length, a pitch with an optional slide, a volume envelope and optional noise.
`python tools/sfx.py lint` (in the check's `art` step) fails on a missing or stale `.wav`, a sound over
1.2 seconds or a peak above -3 dB.

- **Chunky and 8-bit.** Square, triangle and noise waves, short slides and arpeggios; no samples from outside
  the repository.
- **Short.** Most sounds are under 0.3 s; only the beats of the loop (a wipe, a revival, a stable depth, a
  level up, a guardian appearing or slain) run longer, and none past 1.2 s.
- **Never harsh.** Peaks well under -3 dB (most are -5 to -14 dB), a gentle low-pass on every mix, and no
  click: every part rises from silence and falls back to it.
- **Shape matches the moment.** A coin is bright and short, a level up and a revival rise, a wipe and a hero's
  death fall, hits are thumps with a crack of noise (a crit heavier, with a ring), a hero's hurt is duller.
- **Gains** (spec 063): `gain_small` (a twinkle rising a fifth) plays with a burst, `gain_grand` (two quick
  notes up to a held chord with a sparkle) with a banner; neither starts twice within 0.15 s.
- **Quiet in the game.** Everything plays on the `SFX` bus at -12 dB; `M` mutes it. The player
  (`game/audio/sound_player.gd`) never starts the same sound twice within 0.05 s, plays at most 8 at once and
  varies each start's pitch a little.

## Workflow

1. Write the sprite as a `.px` file under `assets/` (the format is below and in
   `specs/002-art-foundation/spec.md`; the `create-sprite` skill is the procedure).
2. Bake it: `python tools/art.py bake <path>` writes the `.png` sheet and `.json` beside it.
3. Lint it: `python tools/art.py lint`.
4. Look at it: `python tools/dev.py shot --scene=res://game/art/gallery.tscn --name=gallery`, at 4x and at 1x.
5. Zak approves new art.

```
# comment
category = hero
size = 32x32
pivot = 16,31

[body]
................................
(32 rows of 32 palette symbols; `.` is transparent)

[head]
...
```

The knight, `assets/sprites/heroes/knight.px`, is the reference sprite.

## Deepglow sheets

The Deepglow look (black figures, one bright colour each, no ink outline) is written as a **Deepglow
sheet**: a `.px` file whose header says `palette = deepglow`. Its colours come from a second list,
`assets/style/deepglow.txt` (`<hex> <name>` on each line, every name and every hex different), not from the
master palette, and the sheet names the colour of each symbol it draws with. The eight hero sheets are
Deepglow sheets (spec 130), and so are the four earth sheets; the art lanes of the Deepglow round write the rest.

- The header holds one `colour <symbol> = <name>` line for each symbol the grid uses. A symbol is one
  printable character other than `.` (still transparent) and a space; a name is one from `deepglow.txt`. A
  name it does not hold, a symbol given twice, a colour for `.` or a grid symbol with no `colour` line fails
  the parse, naming the line. **(lint)**
- Every line after the first `[part]` header that is not itself a part header is a row of the grid, so a row
  may begin with `#`, the mock-ups' symbol for the black fill. A `#` comment is still allowed in the header.
- No outline is asked for. Sizes: `hero` 32x32, `item` and `tile` 16x16; every other category, monsters and
  bosses among them, any size up to 64x64. **(lint)**
- Every opaque pixel of its PNG is a colour of `deepglow.txt` (and of any other sheet's, a colour of
  `palette.txt`). **(lint)**
- Its baked `.json` has `"palette": "deepglow"`; no other sheet's has a `palette` field.

The game reads the same file through `Deepglow` (`game/art/deepglow.gd`): `Deepglow.colour(name)`, a class's
tone with `of_class(id)`, an area's light with `of_area(id)`, its cave colours with `ramp(id)` and its glows
with `flora(id)`. So **a new hero class or area adds its lines to `deepglow.txt`** in the same change:

- A class: `<id>` (its one colour), `<id>_hot` (lighter) and `<id>_dim` (darker).
- An area: `<id>_light`, `<id>_light_hot`, `<id>_light_dim`; eight cave colours `<id>_0` (darkest) to
  `<id>_7`, each no darker than the one before; and two glows, `<id>_flora` and `<id>_flora_2`.

**The rim light** (spec 131, `DeepglowRim`, `game/art/deepglow_rim.gd`). A hero on a Deepglow sheet is
drawn with its outline lifted: take the figure composed at rest; a dark pixel of it (brightest channel 0.5
or less: `fill`, `mid`, a `_dim`) with an empty pixel left, right, above or below (the canvas edge is empty)
is drawn at least as bright, channel by channel, as its class's colour times `EDGE` (0.3), and with the pixel
above it empty also at least the area's fifth cave colour (`ramp(area)[4]`) times `TOP` (0.8). Lit pixels and
those inside the figure are as drawn. So draw a hero's edge in the black and dim colours and let the rim
light it; do not draw an outline in the class's colour by hand. A class's picture in the frames and windows
takes the edge rim only. Monsters and other sheets get no rim yet.

**Trailing cloth** (spec 132, `HeroCloth.CLOTHS`, `game/entities/hero_cloth.gd`). Every hero trails one
ribbon, drawn in code, never in the sheet: a chain of up to 12 links from an anchor pixel of its canvas at
rest (knight 11,14, 12 links of 2.1; mage 18,0, the hat tip, 7 of 1.7; rogue 12,14, 9 of 1.9; cleric 9,17,
6 of 1.6; ranger 11,14, 9 of 1.9; bard 9,16, 6 of 1.6; tinker 8,12, 5 of 1.6; witch doctor 9,11, 7 of
1.8). It is whole pixels in the class's colours: `<id>_hot` at the anchor to `<id>` by three tenths of
its length, then down to `<id>` times 0.45 at its end, with a second row one pixel under it at 0.8 along
its first three quarters (none for the Mage). It is drawn behind every hero's figure, its own and its
neighbours', so in the formation it passes behind the hero it reaches; choose an anchor at the back of the
head or shoulders, where it shows. A cape drawn in a sheet is its own part and is not the ribbon.

**Moving materials** (spec 133, `HeroMaterial`, the constants in `game/entities/flash.gdshader`). A
hero's colour is a material that moves: knight molten metal, mage starlight, rogue blood, cleric gilt,
ranger leaf, bard sound, tinker data, witch doctor spirit smoke (the formulas are
`specs/133-moving-materials/materials.md`). It changes only lit pixels: brightest channel above 0.5 on the
figure, above 0.2 on the ribbon, and not near white (darkest channel above 0.86 of the brightest), so
`fill`, `mid`, `_dim`, the rim and a near-white `_hot` stay as drawn. Its tones keep a pixel's brightest
channel scaled by the tone's own (a dark tone such as the rogue's deep red or the ranger's green
darkens it); the mage's stars, the cleric's shine and the tinker's data change brightness on purpose.
The pattern is laid over the world in whole world pixels, so a hero walks through it. The eyes take it
too: a baked sheet cannot tell an eye from another lit pixel. Monsters and the class
pictures have none.

A class or area missing a line is an error naming it, and every colour asked for it is magenta, so it shows at
once (spec 122's tests check every class and area in `data/`).

Effects drawn by the game itself take their colours from the same tones.

The mock-ups draw with `#` for `fill` (`0b0a14`), `+` for `mid` (`1a1a2e`), and per class `o` for its colour,
`O` and `E` for its `_hot` tint and `m` for its `_dim` one. Rows from a mock-up go in as they are, placed at
their offset on the canvas. The worked example is the knight's head from the Deepglow class sheet, its eleven
rows set at 7,2 on a 32x32 canvas and turning at the neck:

```
category = hero
size = 32x32
pivot = 15,31
palette = deepglow
colour # = fill
colour + = mid
colour o = knight
colour E = knight_hot

[head] pivot=15,14
................................
................................
.............ooo................
...........oooo#####............
..........oo.########...........
.........o...#########..........
.......#.....####+####+.........
.......##....####EE#E#+.........
........###..#########+.........
.........#############..........
...........##########...........
.............#######............
..............#####.............
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
................................
```

Bake and lint it like any other sheet: `python tools/art.py bake <path>`, then `python tools/art.py lint`.

### Monsters in Deepglow

A monster of the world sheet is a Deepglow sheet as above, turned to face right as every sheet does, and
moved by a **script of its own**, `game/entities/monsters/<id>_moves.gd`, extending `MonsterMoves`. Every
monster has one: the `data` check step fails on a monster in `data/monsters/` without, and its sprite is
refused with an error naming it. The script alone poses it; the rig gives it no breath, arm swing or lunge.
A hit (the white flash, the knock back and squash), a death (the pop, the fade), a stun and a status's tint
are still the rig's, and a travelling monster on the floor still hops each step; one that floats does not.
The hop's height is the script's too (`MonsterMoves.hop()`, 1.5 px unless it says otherwise; the slimes,
the ogre, the crystal beetle and the deep maw say 3): a part's name chooses nothing.

**A stunned monster rests.** When a stun begins its attack ends with no blow and it eases, over
`MonsterLife.STUN_SETTLE` (0.15 s of real time), from the pose the stun caught to its script's pose at rest
(`u` 0, `t` stopped where it was): on the floor, or at its hover height if it floats, its step's hop gone
with it. Its pieces are drawn for that pose. Then nothing of it moves, its script is not asked and no bit
begins (those in the air fall on) until the stun ends, when its clock runs on from where it stopped. One
that was idle when stunned is at rest already. A hit or a death still plays over it. The marks of a blow
it had just landed (an arc, a streak, a wave, a ball) are not stopped: they are timed on `struck`, which
runs on, so they play out where the blow was struck and are gone when their life is, as with no stun.

- **Frames.** A part named `<part>_f<k>` is shown in place of `<part>` while the script asks for frame `k`
  and hidden otherwise; a part with no such twin shows in every frame (`MonsterFrames`). Write a twin
  straight after the part it replaces, so the file's order is the draw order for every frame. Wherever the
  monster is drawn at rest (the area map, a milestone, the gallery, its bounds) it is frame 0.
- **The script** sets, each frame it is seen alive and not resting in a stun (`pose`), on its
  `MonsterBody`: a `shift` in pixels, a `lean` in degrees and a `squash`, all about the bottom middle of the pivot pixel; a `frame`;
  and, for any part, a turn in degrees about its pivot and a nudge (`part`). Shifts and nudges are shown in
  whole pixels. `hover()` is how many pixels it floats: the figure, its bounds, what is over its head and
  whatever an effect puts on its body (an impact, a burst, a sparkle, by `SpriteBounds.height_on`) go that
  whole height higher; its feet stay on the floor. `landed` is told once as its blow lands, never for a
  wind-up cancelled before it: that one eases back to its idle over the rig's settle time (0.22 s).
  `draw` draws its pieces.
  It is written as the sheet faces: +x is forward and a positive lean or turn tips the top forward. So a
  mock-up's formula (the mock-up faces left) goes in with its x, lean and turns negated, and a sprite x of
  the mock-up becomes the width less one, less that x.
- **The clock.** `u` is the mock-up's: 2.0 as the blow lands; through the wind-up it runs from
  `2.0 - lead()` up to 2.0 over the monster's wind-up, however long that is; after the blow it runs on in
  seconds at the game's speed until `tail()` has passed or the next wind-up begins; with no attack it is 0.
  So a mock-up's `bump(u, a, b, c)` goes in as written (`MonsterMoves.bump`). Where a mock-up's blow lands
  at another moment (its slime comes down at 2.1), the script maps `u` onto it so it lands on the blow
  (`SlimeMoves._mock`). `t` is the monster's own
  seconds at the game's speed, each monster starting at a different point. `struck` is the seconds, at
  the game's speed, since its last blow landed (`INF` before its first): 0 as `landed` is told, and
  counted on through a stun, which stops `t`. A mark a blow leaves is timed on `struck`, never on a
  record of `t` at the blow; idle and attack formulas keep `t` and `u`.
- **Bits and pieces.** A bit is one pixel the script sheds (`shed`): goo that falls, sticks to the floor
  and cools to the area's second cave colour; a mote that rises; a spark; a black shard that bounces. Each
  kind falls by one gravity (`MonsterBits.GRAVITY`: goo and shards 260 pixels a second a second, sparks
  140, motes none): the mock-up's goo falls by 300 from a splash, 200 as a drip and 220 off a strand, and
  260 stands for all three, as `shed` takes no gravity of its own. A
  monster has at most 32, a new one ending the oldest; none begins while the world catches up or while it
  is stunned, hidden or off screen. A piece is whatever the sheet cannot hold (a strand, a bubble, a wave, an arc),
  drawn by the script each frame in whole pixels with `dot` and `line`, at places `at_pixel` gives. Both
  are drawn in the area's light (`_light`, `_hot`, `_dim`), its cave colours or `fill`, opaque, never
  faded but by going, over the figure and in the glow.
- **The rim.** A Deepglow monster has the rim light of the figure composed in the frame shown: a dark
  pixel with an empty neighbour is at least its area's light times 0.15, and with the pixel above empty at
  least the area's fifth cave colour times 0.8, the area being the one it stands in. It is worked out
  once for each monster, frame and area.
- **Eyes.** Its `e` pixels turn `fill` for 0.11 s every 3.1 s, from a start of its own, and stay open while
  the world catches up.
- **Unseen.** Where the stage is still black nothing of it shows and its script is not run; its eyes in the
  black are the ambience's.

The slime (`slime_moves.gd`) and the cave bat (`cave_bat_moves.gd`) are the worked examples; the notes on
every monster's move, with the mock-up's line numbers, are
`specs/144-monsters-that-move-by-their-own-script/NOTES.md`. The rest of Mossy Hollow:

- **The spider** (`spider_moves.gd`) hangs 16 pixels up on a thread drawn from its back to the ceiling over
  its column as the room is drawn (`MonsterBody.ceiling`, which its `MonsterLife` asks the `LabyrinthView`
  for), never longer than 96 pixels: one dim pixel wide, with a pale bead every 7 pixels, the beads sliding
  down it, from the ceiling toward the spider, 20 pixels a second, as the card has them (the mock-up's code
  moves them the other way). Its bob fades as it drops, so it lands on the floor at the blow.
- **The goblin** (`goblin_moves.gd`) maps its clock as the slime does, so its stab is furthest at the blow.
- **The Slime King** (`slime_king_moves.gd`) maps its clock as the slime does, landing at 2.15; its crown and
  sunken coins are the area's light, and so are the motes off its crown that the mock-up draws in gold.
- A dead monster's script is not asked to draw, and sheds nothing, while its figure topples (its
  `MonsterLife` sees to it, for every scripted monster): a thread, a drip or a bubble would hang where the
  figure was while it falls.

The Claypits:

- **The mud golem** (`mud_golem_moves.gd`) maps its clock to land at 2.05, so its slam is lowest and
  furthest forward at the blow; its chest disc pulses in the area's hot colour and grows through the slam,
  and its small wave runs from 14 pixels ahead of its feet.
- **The clay hound** (`clay_hound_moves.gd`) maps its clock to land at 2.04; its blow is its bite, the
  jaws closing in mid-air, before it lands. Its frame is 1 as it bows and lands, 2 in the leap.
- **The ogre** (`ogre_moves.gd`) maps its clock to land at 2.08, the club's end lowest at the blow; the
  mock-up's white flash where the club strikes is a hot disc, and its crystal's pulse is its rim going hot
  past nine tenths.
- **The Clay Colossus** (`clay_colossus_moves.gd`) maps its clock to land at 2.05; it stomps in place, its
  arms overhead at the top of the wind-up, and its kiln's flames grow through it. The sparks off its kiln
  and shoulders rise, so they are shed as motes. The mock-up's white is the area's hot colour in all four.

Ember Deep:

- **The fire imp** (`fire_imp_moves.gd`) floats 10 pixels up; its blow is on the mock-up's 2.0, as the
  fireball leaves. Its flame, sparks, drool and fireball, ember in the mock-up, are the area's light; the
  ball gathering at its hand is a disc in the area's colour with a hot core (the mock-up's white), and
  the fireball a hot disc with a dotted tail in the area's colour. Its sparks rise, so they are motes.
- **The crystal beetle** (`crystal_beetle_moves.gd`) maps its clock to land at 2.1, so its lunge is
  furthest at the blow; its twinkles, white in the mock-up, are hot pixels drawn over its hot shards (they
  show in the glow), its horn's with two pixels of the area's colour beside it.
- **The deep horror** (`deep_horror_moves.gd`) floats 4 pixels up and lands on 2.0. Its eyes are all
  drawn: the big one a disc in the area's colour, hot within as it brightens, with a `fill` pupil.
  Its tentacles' wind-up adds to their resting splay, so their tips draw together (the mock-up's sign
  spreads them, against its own note).
- **The Deep Maw** (`deep_maw_moves.gd`) maps its clock to land at 2.02, its jaws shut at the blow. It
  stands 3 pixels into the floor. Its jaws rest at 0.45 open and breathe 0.3 either way, so it dips into
  frame 0 as the notes say (the mock-up's numbers never leave frame 1); its lure's disc pulses by its
  rim going hot, and its throat sparks rise as motes.

Old Crypt (the last four: every monster now moves by a script of its own):

- **The skeleton** (`skeleton_moves.gd`) maps its clock to land at 2.05, its blade furthest down and its
  body 7 forward at the blow. The glint on its blade's tip, the drips' last pixels and the trail's outer
  half are hot (the mock-up's white); its eye smoke is drawn from its clock alone, as bits have no smoke.
- **The ghoul** (`ghoul_moves.gd`) maps its clock to land at 2.06, its lunge 10 forward at the blow. The
  mock-up never draws its claw trails (each sweep's angles run the wrong way for its loop); they are
  drawn as the claws move, from low and forward up behind. Its mouth is a bar in the area's colour as tall
  as its jaw hangs open, hot inside, and its eye glares hot as it crouches.
- **The wraith** (`wraith_moves.gd`) floats 5 pixels up and lands on 2.0. The mock-up's numbers lower
  the lamp, lean it forward and drift it forward; the notes and the spec say it lifts the lamp, leans
  back and drifts back 4 as the wisps leave, and the script follows the words. The lamp is a hot disc
  with a pixel of the area's colour over it; its wisps slow as they fly.
- **The Bone Lord** (`bone_lord_moves.gd`) floats 3 pixels up and lands on 2.0. Its two hands circle
  its heart on a flat ring; the one behind is cut wherever the body's sheet is opaque (the runs read once
  from the sheet). Its hands and the cast they make are kept in the body's nudges under names no part
  has, so the ease from a cancelled cast brings them home with the body. Its eye bars and each spike's
  tip are hot; the five spikes rise one after another from the blow, stand and sink.
