# Style bible

The rules every sprite, tile, effect and piece of UI in Colony follows, so all of it looks like one game.
`python tools/art.py lint` (the `art` step of `python tools/dev.py check`) enforces the rules marked
**(lint)**; the rest are for the artist and for Zak's eye. The rules are Zak's to change: a change lands
here, in `assets/style/deepglow.txt` and in `tools/art.py` together.

## The look

The game is drawn in **Deepglow**.

- **Black figures, one colour a class.** Every hero is a black silhouette (`fill` and `mid`) with a few
  pixels of its class's one colour, which glow. The colour is the hero's everywhere: its figure, its
  ribbon, its abilities, its numbers, its frame and its window.

  | Class | Colour | Hex |
  |---|---|---|
  | Knight | `knight`, orange | `#ff7a2c` |
  | Rogue | `rogue`, blood red | `#e3183c` |
  | Mage | `mage`, blue | `#4aa8ff` |
  | Cleric | `cleric`, pale gold | `#ffe08a` |
  | Bard | `bard`, pink | `#ff6fd0` |
  | Tinker | `tinker`, teal | `#2ff5d0` |
  | Witch Doctor | `witch_doctor`, violet | `#b07bff` |
  | Shellback | `shellback`, amber | `#ffae10` |
  | Charmer | `charmer`, snake green | `#b8d020` |
  | Reaper | `reaper`, pale blue | `#8494ff` |
  | Enforcer | `enforcer`, ice | `#dcf1ff` |
  | Lamplighter | `lamplighter`, cyan | `#35e4ff` |
  | Clockmaker | `clockmaker`, rose | `#ffaebe` |
  | Druid | `druid`, leaf green | `#7dff5a` |
  | Shepherd | `shepherd`, lilac | `#ccb0ff` |

  A party has one hero of each role, so two of one role may be near in colour (the Reaper's is near the
  Mage's); two of different roles stand side by side and are told apart at a glance.

- **Very dark caves, each with a pale light.** The rock is near black and each room is a pocket of the
  area's cave colours. Torches burn in the area's light, and that light picks out the edges of the cave's
  things, its monsters and its guardian.

  | Area | Light | Hex | Earth |
  |---|---|---|---|
  | Mossy Hollow | `mossy_hollow_light`, pale green-yellow | `#e2ffa8` | moss green |
  | The Claypits | `claypits_light`, pale peach | `#ffd2a6` | red-brown clay |
  | Old Crypt | `old_crypt_light`, pale lilac | `#cfd4ff` | dusky violet stone |
  | Ember Deep | `ember_deep_light`, pale ice blue | `#aef2ff` | deep blue rock |

- **Bright effects.** What happens is light on the dark: sparks, streaks, rings and columns in whole
  pixels, which glow and never fade by opacity.
- **The UI's eight colours.** Dark panels with a lit corner, bone-white text, gold for what matters
  (`UiColours`, `game/ui/ui_colours.gd`):

  | Name | Hex | Means |
  |---|---|---|
  | `fill` | `#0b0a14` | A panel, a button at rest; every outline and shadow |
  | `mid` | `#1a1a2e` | A title bar, a bar's track, a row or button under the mouse |
  | `edge` | `#2f3354` | A border |
  | `bone` | `#e6efff` | Text |
  | `soft` | `#8d96b8` | Quieter text: a caption, a key, a tab at rest, a miss |
  | `faint` | `#535a7c` | The quietest text, and what is off |
  | `gold` | `#ffc94a` | What you gain or can act on: a title, a lit button, a marker |
  | `white` | `#ffffff` | A bar's leading edge and shimmer |

- **One rule for a colour in the world's words and bits** (spec 180). A class's colour
  (`Deepglow.of_class`, `UiColours.of_class`) is a thing of that hero; an area's light is a thing of its
  cave, its monsters and its guardian; `gold` is something gained; `white` and `bone` are plain; `soft` is
  a miss or nothing; `fill` is every outline and shadow. Nothing is red for harm, green for healing or
  cyan for experience. The UI says a state in words, brightness and blinking, never in a colour.

## Colours

### The Deepglow list

Every colour the game draws is a name in `assets/style/deepglow.txt` (`<hex> <name>` on each line, every
name and every hex different). The game reads it through `Deepglow` (`game/art/deepglow.gd`):
`Deepglow.colour(name)`, a class's tone with `of_class(id)`, an area's light with `of_area(id)`, its cave
colours with `ramp(id)` and its glows with `flora(id)`. The UI asks the same list through `UiColours`
(`colour`, `of_class`, `of_area`). A colour in code is a name, never a hex literal, and no script under
`game/` asks a `Palette` (the `harness` step checks). It is the one list of colours: the art tool reads
no other.

- **Shared:** `fill`, `mid`, `edge`, `bone`, `soft`, `faint`, `white`; `gold`, `gold_hot`, `gold_dim`
  (only on what is gained); `ember`, `ember_hot`, `ember_dim` (the campfire, burning).
- **A class:** `<id>` (its one colour), `<id>_hot` (lighter) and `<id>_dim` (darker).
- **An area:** `<id>_light`, `<id>_light_hot`, `<id>_light_dim`; eight cave colours `<id>_0` (darkest) to
  `<id>_7`, each no darker than the one before; and two glows, `<id>_flora` and `<id>_flora_2`.
- **A pet:** `<id>`, `<id>_hot` and `<id>_dim` (`Deepglow.of_pet(id)`), as a class's tone is.

**A new hero class or area adds its lines to `deepglow.txt`** in the same change (all that a new hero takes, in
order: `docs/standards.md`, "Hero class"). A class or area missing a line is an error naming it, and every colour
asked for it is magenta, so it shows at once (spec 122's tests check every class and area in `data/`).

### Deepglow sheets

Every sprite, font and icon is a Deepglow sheet: a `.px` file whose header says `palette = deepglow`. A
source without that line fails, naming the file. **(lint)**

- The header holds one `colour <symbol> = <name>` line for each symbol the grid uses. A symbol is one
  printable character other than `.` (transparent) and a space; a name is one from `deepglow.txt`. A
  name it does not hold, a symbol given twice, a colour for `.` or a grid symbol with no `colour` line fails
  the parse, naming the line. **(lint)**
- Every line after the first `[part]` header that is not itself a part header is a row of the grid, so a row
  may begin with `#`, the mock-ups' symbol for the black fill. A `#` comment is allowed in the header.
- No outline. Sizes: `hero` and `pose` 32x32, `item` and `tile` 16x16; a `font` any size; every other category,
  monsters and bosses among them, any size up to 64x64. **(lint)**
- Every opaque pixel of its PNG is a colour of `deepglow.txt`. **(lint)** Every pixel is fully opaque or
  fully transparent. **(lint)**
- Its baked `.json` has `"palette": "deepglow"`.
- `e` and `E` are eyes: baking lists them per part in the `.json` (`"eyes"`).

The mock-ups draw with `#` for `fill`, `+` for `mid`, and per class `o` for its colour, `O` and `E` for its
`_hot` and `m` for its `_dim`. Rows from a mock-up go in as they are, placed at their offset on the canvas.
The worked example is in "Workflow".

## Figures

### The cast

| Class | Sheet | Parts | Ribbon anchor, links x length |
|---|---|---|---|
| `knight` | `heroes/knight.px` | body, head, weapon (sword), arm | 11,14, 12 x 2.1 |
| `rogue` | `heroes/rogue.px` | cape, body, head, weapon (dagger), arm | 12,14, 9 x 1.9 |
| `mage` | `heroes/mage.px` | body, head, weapon (staff), arm | 18,0 (the hat tip), 7 x 1.7 |
| `cleric` | `heroes/cleric.px` | body, head, weapon, arm | 9,17, 6 x 1.6 |
| `bard` | `heroes/bard.px` | body, head, weapon, arm | 9,16, 6 x 1.6 |
| `tinker` | `heroes/tinker.px` | body, head, weapon, arm, drone | 8,12, 5 x 1.6 |
| `witch_doctor` | `heroes/witch_doctor.px` | body, head, weapon, arm | 9,11, 7 x 1.8 |
| `shellback` | `heroes/shellback.px` | body, stalks (its eyes), head, weapon, arm (its shell) | 12,14, 11 x 2.0 |
| `charmer` | `heroes/charmer.px` | body, head, weapon (flute), arm | none: its scarf is alive |
| `reaper` | `heroes/reaper.px` | body, head, weapon (scythe), arm | 10,15, 12 x 2.0 |
| `enforcer` | `heroes/enforcer.px` | body, head, weapon (stick), arm | 8,16, 11 x 2.0 |
| `lamplighter` | `heroes/lamplighter.px` | body, head, weapon (lamp on its pole), arm | 11,14, 10 x 1.9 |
| `clockmaker` | `heroes/clockmaker.px` | body, head, weapon (watch), arm | 10,14, 9 x 1.9 |
| `druid` | `heroes/druid.px` | body, head, weapon (staff), arm | 9,15, 8 x 1.8 |
| `shepherd` | `heroes/shepherd.px` | body, head, weapon (crook), arm, pet (its lamb) | 10,14, 9 x 1.8 |

Each is a 32x32 Deepglow sheet in `fill`, `mid` and its class's three colours (and `white` for the middle of the
Lamplighter's flame).

### Characters in parts

- A character is drawn as separate parts on one shared canvas (for a hero: `body`, `head`, `weapon`, `arm`,
  the hand over the grip), and the game moves the parts in code (bob, swing, recoil). Parts are drawn in file
  order, later on top. A part the rig has no motion for (a hero's `cape` or `pet`) stands where the
  sheet puts it and moves only as the body does: it leans, squashes, mirrors, flashes and falls with it.
- A `stalks` part rides the `head`: the Shellback's eyes are at the tips of its own, and `CharacterSprite` gives
  them the head's place and turn in every pose, so they bob, turn and lie down as if drawn on it.
- A hero's `drone` hovers on its own (spec 134, `HeroLife`): it keeps its place beside the hero,
  mirrored with it, bobbing `round(2 sin(3.2 t))` pixels, flashes and tints with the body and falls with
  it, and its blades are a row one pixel above its top in the class's colour, its whole width (canvas x 1
  to 7) and then without its ends and middle (2, 3, 5, 6), changing 22 times a second.
- Every part keeps its position on the full canvas, so stacking the parts unmoved gives the whole sprite.
- Parts overlap where they meet (a head over the top of the body, an arm over the shoulder) so no gap
  opens when one turns.
- The pivot is the pixel on the ground at the feet's centre, by default the bottom centre of the canvas
  (`15,31` for the heroes, whose figures are placed for it). The sprite stands and turns around it.
- A part may name its own pivot, the joint it turns around: `[arm] pivot=18,16` (the shoulder). A part with
  none turns around the sprite's pivot. A pivot outside the canvas is a lint failure. **(lint)**
- Put the pivot where the part joins the rest: the neck for a head, the shoulder for an arm, the hand's grip
  for a weapon (the weapon is carried by the arm and turns again at the grip), the root of a wing, the hip of
  a leg.
- Characters face right; the game mirrors them to face left.
- A hero's part names say how the game moves them (`game/entities/character_sprite.gd`): `head`, `arm`
  and `weapon` bob and swing, each sinking a pixel as it breathes, but for a staff that stands on the floor:
  the hand moves on that. A monster's parts are moved by its script, whatever they are called ("Monsters in
  Deepglow").

### Poses

`HeroPoses` (`game/entities/hero_poses.gd`). A class whose abilities need the figure in another pose has a second
sheet beside its own, `heroes/<id>_poses.px` (category `pose`): the parts that change, and no others. Its header is
the figure's: the same canvas and pivot, and the class's colours **(lint)**. A part `<pose>_<part>` stands in for the
figure's own `<part>` while that pose is held, and names a pivot of its own where it joins the body in that pose; a
part the pose does not name stays as it is. So a pose is drawn over the figure it belongs to, and must meet the parts
it leaves. Draw a part that is gone as one `fill` pixel on a black part (the Enforcer's `bare_weapon`, on its body).

| Class | Its poses |
|---|---|
| `shellback` | `bare`: its shell is off its back |
| `charmer` | `play`: the flute at its mouth |
| `clockmaker` | `bare`: its watch is out of its hand |
| `enforcer` | `wind`: the stick drawn back; `swing`: struck; `up`: raised; `bare`: neither stick nor gloves |

An ability's drawer holds one with `CharacterSprite.hold_pose(pose)`, asked for again in every frame that needs it
(`SpriteLoans`): in the first frame in which nobody asks the figure is itself, as it is once the hero falls or is put
away. `&""` lets go at once. A pose moves, blinks, flashes, takes a tint and wears the hero's colourway, skin, hat and
effect as the figure does, and is rimmed round the outline it then has. The gallery shows each on its figure.

A figure that is somewhere else for a moment (in its shell, in the mist, in a snake) isn't drawn, or is squeezed about
its feet on its way there (`SpriteLoans.hide_figure`, `squeeze`), and is lent the same way. What it went into is drawn
by the look, as big as the figure or bigger: a fighter is never gone from the picture. Its marks stay over it. One
that is knocked over, slips or is lifted is itself, drawn there (`move_figure`): a quarter turn keeps its pixels whole.

### Eyes, lamps and extras

- A hero's `e` and `E` pixels (in the class's colour or its `_hot`), on whichever part they are drawn, blink to
  `fill` for 0.11 s once every 3.1, 3.7 or 4.3 s, never during a hit's flash or a fall. The Tinker's pack
  lamp, `tinker_hot` at 7,14 of its body, shows `tinker_dim` for 1.0 s of every 1.3 s. Both are drawn as a
  copy of the part's texture with those pixels changed, so they ride the part.
- Each class has idle extras (spec 135, `HeroExtras.ROWS`, one table): a glint up the Knight's and
  the Rogue's blade, the Mage's seven stars, sparks wheeling round the Cleric's sun, the Bard's
  notes, the Tinker's falling sparks, the Witch Doctor's spirits and smoke; a light round the Shellback's
  spiral and one down its back, and drips; a glint up the Reaper's blade and the cold air off it; the
  Enforcer's breath and chips of ice; motes from the Lamplighter's lamp; the flash of the Clockmaker's eyeglass;
  the Druid's six tips, each lighting in its own time, and its leaves; the Shepherd's tufts of wool. The Charmer
  has none: its snake is never still. They are whole pixels in
  the class's colour, `_hot`, `_dim` and `white` only, at most 24 to a hero, never faded: a loose piece
  blinks out over the last fifth of its life. What sits on the figure rides its part; what has left it
  stays in the world and stops at the floor it left. They take a status's tint, a wind-up's glow and a
  fade with the figure, but not a hit's white.
- What of a hero is alive beside it, or moves in a way no row of that table says, is its **companion**
  (spec 405, `HeroCompanion`, a script a class in `game/entities/companions/`):

  | Class | Its companion |
  |---|---|
  | Shellback | its eyes, each on its own way and blinking on its own, a wave along its foot, 13 pixels of slime behind it |
  | Charmer | the snake that is its scarf: over the hood, its head over the Charmer's, a tail of 15 links of 2 pixels |
  | Reaper | the mist it stands in, 22 pixels to each side and up to 12 high, into which its hem and its ribbon come apart |
  | Enforcer | ice on the floor's top row where it stands, 15 pixels behind it and 19 before, and a puck under its stick |
  | Lamplighter | three moths round the lamp, its flame, and its light on the floor, 13 pixels to each side |
  | Clockmaker | the hand of its watch, two steps a second |
  | Shepherd | its lamb: it runs when the Shepherd walks, hops twice every 5 seconds when it stands |

  It is drawn as the figure is, in whole pixels of the class's tone and `fill`, a `fill` edge lifted as
  the rim lifts one, and it is part of the hero: it mirrors with it, wears its colourway, its material and
  its effect, and takes a tint and a hit's white (the mist as thinly as it stands, or a blow would show a
  white mound and no hero). It keeps to the floor, and it lies down, or goes out, as its hero falls. What
  lies on the floor thins in the world's dither (`HeroCompanion.dither`) by the world's own columns, so the
  floor shows through and the pattern stays where it is as the hero walks. A wide pale thing (the mist, the
  ice) is kept off the glow (`WorldGlow.LAYER`), which would make a white slab of it.

### The rim light

`DeepglowRim` (`game/art/deepglow_rim.gd`, spec 131). A hero is drawn with its outline lifted: take the
figure composed at rest; a dark pixel of it (brightest channel 0.5 or less: `fill`, `mid`, a `_dim`) with an
empty pixel left, right, above or below (the canvas edge is empty) is drawn at least as bright, channel by
channel, as its class's colour times `EDGE` (0.3), and with the pixel above it empty also at least the
area's fifth cave colour (`ramp(area)[4]`) times `TOP` (0.8). Lit pixels and those inside the figure are as
drawn. So draw a hero's edge in the black and dim colours and let the rim light it; do not draw an outline in
the class's colour by hand. A class's picture in the frames and windows takes the edge rim only. A monster's
rim is its own ("Monsters in Deepglow").

### Trailing cloth

`HeroCloth.CLOTHS` (`game/entities/hero_cloth.gd`, spec 132). Every hero but the Charmer, whose snake
trails in its place (the companions, above), trails one ribbon, drawn in
code, never in the sheet: a chain of up to 12 links from an anchor pixel of its canvas at rest (the table above).
It is whole pixels in the class's colours: `<id>_hot` at the anchor to `<id>` by three tenths of its length,
then down to `<id>` times 0.45 at its end, with a second row one pixel under it at 0.8 along its first three
quarters (none for the Mage). It is drawn behind every hero's figure, its own and its neighbours', so in the
formation it passes behind the hero it reaches; choose an anchor at the back of the head or shoulders,
where it shows. A cape drawn in a sheet is its own part and is not the ribbon.

### Moving materials

`HeroMaterial`, the constants in `game/entities/flash.gdshader` (spec 133). A hero's colour is a material
that moves: knight molten metal, mage starlight, rogue blood, cleric gilt, bard sound, tinker
data, witch doctor spirit smoke (the formulas are `specs/133-moving-materials/materials.md`); shellback
horn, charmer scales, reaper moonlight, enforcer ice, lamplighter wisp fire, clockmaker clockwork, druid
leaf, shepherd wool (`specs/405-how-the-eight-stand/materials.md`). It changes
only lit pixels: brightest channel above 0.5 on the figure, above 0.2 on the ribbon, and not near white
(darkest channel above 0.86 of the brightest; the Enforcer's own colour is, and its ice alone is laid on it
all the same), so `fill`, `mid`, `_dim`, the rim and a near-white `_hot`
stay as drawn. Its tones keep a pixel's brightest channel scaled by the tone's own (a dark tone such as the
rogue's deep red darkens it); the mage's stars, the cleric's shine and the tinker's
data change brightness on purpose. The pattern is laid over the world in whole world pixels, so a hero
walks through it. The eyes take it too: a baked sheet cannot tell an eye from another lit pixel. Monsters
and the class pictures have none.

### Colourways

`HeroLooks` (`game/art/hero_looks.gd`, spec 231). A colourway is a cosmetic that puts a class's heroes
in another colour: a line `<id>`, `<id>_hot` and `<id>_dim` in the Deepglow list, made as a class's
are (`_hot` 72% of the way to white, `_dim` 42% of the colour). Worn, it stands wherever the class's
colour stood on the hero: the sheet's class colours, eyes and the Tinker's lamp included (a copy of
the sheet with those three colours swapped, made once a colourway), the rim, the ribbon, the idle
extras, the drone's blades, and the moving material, whose hue is turned by the
angle from the class's colour to the colourway's while its pattern stays the class's. What a hero
throws takes it too: its strike, its numbers, its ability's name, its wind-up glow, its abilities' drawn colour
and a quest's mending light. Its picture in the frames, windows, camp cards and tally wears it. A
status's colour stays the status's, and the class's name in text, its recruit picture and its colour
in a list (`UiColours`) stay the class's: a colourway dresses a hero, it does not rename a class.
Choose a colourway's colour far enough round from its class's that the two do not read as one at a
glance, and bright enough (brightest channel near 255) that its `_dim` still shows on the black.

### Hats

`HeroHat` (`game/entities/hero_hat.gd`, spec 233). A hat changes a hero's outline, the stronger mark
in Deepglow. It is a sheet of its own, `assets/sprites/cosmetics/hats/<id>.px` (category `hat`), one
part at most 16x12, its pivot the middle of its base (the default: `width / 2`, the last row), drawn
in black (`fill`) and the stand-in tone `hat`, `hat_hot` and `hat_dim` **(lint)**. Draw it as a figure
is drawn: a black silhouette whose lit lines (a band, a brim's edge, a crown's points, a cap's spots)
are the stand-in's colour and hot; the wearer's colour, hot and dim replace those three byte for byte,
its colourway's if it wears one. Keep the lit lines where the shape turns, so the hat still reads on
a black head over the black of a cave at 1x.

Every hero sheet names its **crown** in its header, `crown = x,y` **(lint)**: a pixel of its head
part, in a column the head has pixels in, which a hat's base row covers. Choose it on the top of the
head as it is drawn (a helm's crown, a hood's top, the tip of a mage's hat), so a hat sits on the
figure and not in the air; two rows lower where something of the figure stands over its head, so the
Shellback's eyes look out over a hat and the Reaper's blade hides none of one. The hat is a node under
the head part: it turns, bobs, sways, falls and rises with the head, mirrors with the figure, takes its
flash, tint and glow, and is rimmed as the figure is (its edges lifted to the wearer's colour, its top to
the cave's light). A class's picture
in a hat (in the frames, windows, tally and Camp cards) is cut to hold the hat's top row and the
head down to two rows under its eyes, a tall head losing its chin; where both cannot fit, the eyes
win and the hat's top is cut. A class in no hat keeps its own cut, pixel for pixel. A crown high on
a tall head leaves the picture little of a hat: the Mage's and the Cleric's (their eyes twelve rows
under their crowns) show a hat's lowest two rows, the Witch Doctor's five.

### Effects

`HeroEffects` (`game/entities/hero_effects.gd`, spec 234). An effect changes how a hero's colour
behaves, not which colour it is: it works on the colours the hero would wear (its colourway's or
its class's), over the moving material and under a status's tint, on the figure, its hat, eyes,
drone, ribbon and idle extras, and on its pictures. It **may** turn hue (Prism: every pixel brighter
than the figure's black, 0.2, through the whole wheel once in 8 seconds, saturation and brightness
kept, heroes a quarter turn apart by place), push saturation and brightness (Neon: lit lines toward
full saturation, x1.25, its dark coloured pixels, the rim and the `_dim`, x1.8, so its glow reaches
wider), and dim the whole figure briefly (Neon's flicker: steady, then two or three dips to 0.45 a
4-second cycle, 0.4 s apart and 0.1 s long). It **may not** touch `fill` or `mid` (a black figure
stays black), turn a grey or a bone eye a colour (Neon pushes saturation only from 0.1 up), go fully
dark, flash the figure more than three times a second, change a pixel's alpha or the figure's
outline, or reach what the hero throws: its numbers, bolts, abilities and words keep its steady
colour. It is done in the shader from `TIME`; a new effect is a row in `HeroEffects.KINDS`, a
branch in `effected`, and its numbers in both places.

### Ability skins

`HeroLooks.ability_tone` (`game/art/hero_looks.gd`, spec 235). An ability skin is a tone for one
ability of one class: three lines of the Deepglow list, `<id>`, `<id>_hot` and `<id>_dim`, made by
the colourway rule (`_hot` 70% of the way to white, `_dim` at 42%); a skin in `data/` without its
three lines fails `test_235`. It **may** change the colour of everything that ability draws: its
shapes, sparks, floor marks and bolts, the sparks and numbers of its blows, and the name in its
callout. It **may not** change the ability's shapes, timing or sound, anything else the hero draws
(its figure, its other abilities, its plain strikes and its picture in the frames all keep the
colourway's or the class's colour), or what the ability does. Choose a skin's colour far
round the wheel from its class's colour and both of that class's colourways (so a skinned cast never
reads as an ordinary one), and bright, its brightest channel near 255, so its `_dim` still shows on
the black.

### Skins

`HeroLooks.sheet_of` (`game/art/hero_looks.gd`, spec 236). A skin is a class's figure drawn anew:
a sheet of its own, `assets/sprites/cosmetics/skins/<id>.px`, that names its class in its header
(`class = <id>`) and is baked as a hero's is. It **must** keep the class's rig, because every pose,
hat, colourway, effect, ability look and portrait is worked out on it **(lint)**: the class sheet's
category and canvas, its parts in the same order, the same pivot, part pivots and crown, and its
eyes on the same pixels (a blink shuts the class's eyes). It is drawn in the colours the class's
sheet uses and the class's own tone, `<class>`, `_hot` and `_dim`, and no other **(lint)**, so a
colourway dyes it as it dyes the class. It **may** redraw any part's pixels inside that rig: a head
(a helm, a hood, a hat of its own), a weapon, a body or an arm. Keep its outline readable at 1x and
different from the class's own where it is redrawn (the placeholders, the Knight's Warden and the
Mage's Stargazer, redraw the head and weapon and keep the body and arm row for row), keep the crown
on the head's top so a hat still sits on it, and keep it as slim as the class: the ribbon, idle
extras and drone are the class's and are placed for the class's body. It **may not** bring parts,
pivots, moves, a ribbon, sounds or ability looks of its own.

### Pets

A pet (spec 240) is a sheet of its own, `assets/sprites/pets/<id>.px`, category `pet`, no larger than
16x16 **(lint)**, its pivot the middle of its feet. It is drawn as a hero is, a black `fill` silhouette
lit in one colour of its own, the tone `<id>`, `<id>_hot` and `<id>_dim` in `deepglow.txt`, and in
nothing else **(lint)**: Gloop a slime's green, Wick a pale grave blue, Singe an ember orange, each
unlike the monster that drops it. A pet in `data/pets/` with no baked sheet fails the `data` step.
Its parts are its poses, not layers: the figure (`PetFigure`, `game/entities/pets/`) shows one at a
time, its first at rest. Gloop's are `rest`, `squash` and `stretch`; Wick's `flame`, `lean` and
`dim`; Singe's `stand`, `step`, `sit` and `spit`. Keep it half a hero's height or less, readable at
1x beside one (the gallery stands each at the Knight's heels at 4x and 1x), and draw its eyes `e`.
What it sends in a fight (`PetEffects`) is drawn in its tone too.

## Monsters in Deepglow

| Monster | Area (its light) | Sheet size | Parts |
|---|---|---|---|
| `slime` | Mossy Hollow | 24x24 | body |
| `cave_bat` | Mossy Hollow | 36x22 | wing_back, wing, body |
| `spider` | Mossy Hollow | 30x18 | body |
| `goblin` | Mossy Hollow | 30x26 | body, head, arm |
| `slime_king` (guardian) | Mossy Hollow | 48x46 | body, crown |
| `mud_golem` | The Claypits | 36x32 | body, head, arm |
| `clay_hound` | The Claypits | 30x24 | tail, body, head |
| `ogre` | The Claypits | 60x53 | body, head_r, head_l, club, arm_r |
| `clay_colossus` (guardian) | The Claypits | 56x48 | arm_r, body, head, arm_l |
| `skeleton` | Old Crypt | 32x38 | body, jaw, head, blade |
| `ghoul` | Old Crypt | 30x24 | claw_back, body, jaw, head, claw |
| `wraith` | Old Crypt | 26x30 | body, arm |
| `bone_lord` (guardian) | Old Crypt | 64x58 | body |
| `fire_imp` | Ember Deep | 30x26 | wing_back, wing, body, head |
| `crystal_beetle` | Ember Deep | 38x18 | body |
| `deep_horror` | Ember Deep | 36x36 | t1, t2, t3, t4, body |
| `deep_maw` (guardian) | Ember Deep | 64x50 | tail, fin, body, eye |

Frame twins (`body_f1`, `wing_f2`, ...) are left out of the list. A monster is a black shape in `fill` and
`mid` picked out in its area's light (`_light`, `_light_hot`, `_light_dim`): pale, as a cave's things are.

### Moved by a script of its own

A monster's sheet is a Deepglow sheet, turned to face right as every sheet is, and moved by a **script of
its own**, `game/entities/monsters/<id>_moves.gd`, extending `MonsterMoves`. Every monster has one: the
`data` check step fails on a monster in `data/monsters/` without, and its sprite is refused with an error
naming it. The script alone poses it; the rig gives it no breath, arm swing or lunge. A hit (the white
flash, the knock back and squash), a death (the pop and the collapse), a stun and a status's tint are the
rig's, and a travelling monster on the floor hops each step; one that floats does not. The hop's height is
the script's (`MonsterMoves.hop()`, 1.5 px unless it says otherwise; the slimes, the ogre, the crystal beetle
and the deep maw say 3): a part's name chooses nothing.

**A stunned monster rests.** When a stun begins its attack ends with no blow and it eases, over
`MonsterLife.STUN_SETTLE` (0.15 s of real time), from the pose the stun caught to its script's pose at rest
(`u` 0, `t` stopped where it was): on the floor, or at its hover height if it floats, its step's hop gone
with it. Its pieces are drawn for that pose. Then nothing of it moves, its script is not asked and no bit
begins (those in the air fall on) until the stun ends, when its clock runs on from where it stopped. One
that was idle when stunned is at rest already. A hit or a death plays over it. The marks of a blow it had
just landed (an arc, a streak, a wave, a ball) are not stopped: they are timed on `struck`, which runs on,
so they play out where the blow was struck and are gone when their life is, as with no stun.

- **Frames.** A part named `<part>_f<k>` is shown in place of `<part>` while the script asks for frame `k`
  and hidden otherwise; a part with no such twin shows in every frame (`MonsterFrames`). Write a twin
  straight after the part it replaces, so the file's order is the draw order for every frame. Wherever the
  monster is drawn at rest (the area map, a milestone, the gallery, its bounds) it is frame 0.
- **The script** sets, each frame it is seen alive and not resting in a stun (`pose`), on its
  `MonsterBody`: a `shift` in pixels, a `lean` in degrees and a `squash`, all about the bottom middle of the
  pivot pixel; a `frame`; and, for any part, a turn in degrees about its pivot and a nudge (`part`). Shifts
  and nudges are shown in whole pixels. `hover()` is how many pixels it floats: the figure, its bounds,
  what is over its head and whatever an effect puts on its body (an impact, a burst, a sparkle, by
  `SpriteBounds.height_on`) go that whole height higher; its feet stay on the floor. `landed` is told once
  as its blow lands, never for a wind-up cancelled before it: that one eases back to its idle over the
  rig's settle time (0.22 s). `draw` draws its pieces.
  It is written as the sheet faces: +x is forward and a positive lean or turn tips the top forward. So a
  mock-up's formula (the mock-up faces left) goes in with its x, lean and turns negated, and a sprite x of
  the mock-up becomes the width less one, less that x.
- **The clock.** `u` is the mock-up's: 2.0 as the blow lands; through the wind-up it runs from
  `2.0 - lead()` up to 2.0 over the monster's wind-up, however long that is; after the blow it runs on in
  seconds of game time until `tail()` has passed or the next wind-up begins; with no attack it is 0.
  So a mock-up's `bump(u, a, b, c)` goes in as written (`MonsterMoves.bump`). Where a mock-up's blow lands
  at another moment (its slime comes down at 2.1), the script maps `u` onto it so it lands on the blow
  (`SlimeMoves._mock`). `t` is the monster's own seconds of game time, each monster starting at a
  different point. `struck` is the seconds of game time since its last blow landed (`INF` before
  its first): 0 as `landed` is told, and counted on through a stun, which stops `t`. A mark a blow leaves is
  timed on `struck`, never on a record of `t` at the blow; idle and attack formulas keep `t` and `u`.
- **Bits and pieces.** A bit is one pixel the script sheds (`shed`): goo that falls, sticks to the floor
  and cools to the area's second cave colour; a mote that rises; a spark; a black shard that bounces. Each
  kind falls by one gravity (`MonsterBits.GRAVITY`: goo and shards 260 pixels a second a second, sparks
  140, motes none): the mock-up's goo falls by 300 from a splash, 200 as a drip and 220 off a strand, and
  260 stands for all three, as `shed` takes no gravity of its own. A monster has at most 32
  (`MonsterMoves.MOST_BITS`), a new one ending the oldest; none begins while the world catches up or while
  it is stunned, hidden or off screen. A piece is whatever the sheet cannot hold (a strand, a bubble, a
  wave, an arc), drawn by the script each frame in whole pixels with `dot` and `line`, at places `at_pixel`
  gives. Both are drawn in the area's light (`_light`, `_hot`, `_dim`), its cave colours or `fill`, opaque,
  never faded but by going, over the figure and in the glow.
- **The rim.** A monster has the rim light of the figure composed in the frame shown: a dark pixel with an
  empty neighbour is at least its area's light times 0.15 (`MonsterLife.EDGE`), and with the pixel above
  empty at least the area's fifth cave colour times 0.8, the area being the one it stands in. It is worked
  out once for each monster, frame and area.
- **Eyes.** Its `e` pixels turn `fill` for 0.11 s every 3.1 s, from a start of its own, and stay open while
  the world catches up.
- **Unseen.** Where the stage is black nothing of it shows and its script is not run; its eyes in the
  black are the ambience's.
- A dead monster's script is not asked to draw, and sheds nothing, while its figure topples (its
  `MonsterLife` sees to it): a thread, a drip or a bubble would hang where the figure was while it falls.

The slime (`slime_moves.gd`) and the cave bat (`cave_bat_moves.gd`) are the worked examples; the notes on
every monster's move, with the mock-up's line numbers, are
`specs/144-monsters-that-move-by-their-own-script/NOTES.md`.

Mossy Hollow:

- **The spider** (`spider_moves.gd`) hangs 16 pixels up on a thread drawn from its back to the ceiling over
  its column as the room is drawn (`MonsterBody.ceiling`, which its `MonsterLife` asks the `LabyrinthView`
  for), never longer than 96 pixels: one dim pixel wide, with a pale bead every 7 pixels, the beads sliding
  down it, from the ceiling toward the spider, 20 pixels a second, as the card has them (the mock-up's code
  moves them the other way). Its bob fades as it drops, so it lands on the floor at the blow.
- **The goblin** (`goblin_moves.gd`) maps its clock as the slime does, so its stab is furthest at the blow.
- **The Slime King** (`slime_king_moves.gd`) maps its clock as the slime does, landing at 2.15; its crown and
  sunken coins are the area's light, and so are the motes off its crown that the mock-up draws in gold.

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

Old Crypt:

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

## Caves and props

### Tiles

The labyrinth (`game/world/labyrinth_view.gd`) is drawn from the sheets in `assets/sprites/tiles/`, all of
category `tile` (16x16, not outlined). Each sheet holds many parts; the view picks a part per tile.

- **Earth strata.** `loam`, `clay`, `stone` and `deep` are Deepglow sheets in the cave colours of the area
  that wears each (`loam` Mossy Hollow, `clay` the Claypits, `stone` Old Crypt, `deep` Ember Deep), and in
  nothing else. A pixel's colour is chosen by what it is, `N` being the area's `<id>_N`:

  | What the pixel is | Colour |
  |---|---|
  | Earth, base | `_1` |
  | Earth, highlight (a feature, a lit face, the floor's crust) | `_2` |
  | Earth, shadow, and the boundary under a ceiling | `_0` |
  | Floor top | `_3` |
  | Back wall | `_4` |
  | A mark, hole or crack on the back wall; shade on the back wall | `_3` |
  | A bite out of a ragged edge (open space showing) | `_4` |

- **The back wall is lighter than the earth**, so a room is a pocket of colour in near-black rock, and the
  floor is a thin line along its foot.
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
- The four stratum sheets share their shapes (but for `loam`'s ceilings) and their grids, and differ
  only in their `colour` lines: symbols `0` to `4` are the area's `_0` to `_4` (written by a throwaway
  script, as the `create-sprite` skill allows). Keep them that way: a change to a shape belongs in all four
  sheets, and a new stratum is the same grid with a new area's colours.
- **Areas on screen** (spec 054). The main game shows one stage at a time, and each area wears one
  stratum's look by its place in the list of areas: Mossy Hollow `loam`, The Claypits `clay`, Old Crypt
  `stone`, Ember Deep `deep`. Each stage after an area's first keeps 2% less of its light, never less than
  80% (`ZoneLook.STAGE_DIM`, `MOST_DIM`), so later stages read a little darker without becoming another
  place. The ways on and back are doorways.
- **The ladder** (`ladder.px`, a Deepglow sheet) stands in each shaft between a stage's floors and up to a
  side path. It is two tiles wide, as shafts are: `left` and `right`, with `top_left` and `top_right`
  standing on the floor above the shaft. It is dark and caught by the light on the top left: a rail
  is `fill` then `mossy_hollow_2` across and a rung `fill` over `mossy_hollow_2` (a cave step, so the
  shadow side takes the area's hue too; `mid` read navy on the Claypits' wall), with one pixel of `mossy_hollow_light_dim`
  along the left of each rail and the top of each rung, and one of `mossy_hollow_light` on a rail's top. It is drawn in Mossy Hollow's
  names and shown in each area's own: the view's Ladder layer wears `AmbienceSwap.material` of the
  stage's area, as the caves' things do.
- **The surface** (`surface.px`, a Deepglow sheet) is drawn only in the un-zoned view, which the game
  itself never shows (the labyrinth demo does): `sky` plain `fill`, a night; `ground` the same sky over
  tufts and a lit edge of `mossy_hollow_light_dim` (tips of `mossy_hollow_light`) on dark earth,
  `mossy_hollow_2` then `mossy_hollow_1`.
- **The doorway** (`props/doorway.px`, a Deepglow sheet, category `fx`, 32x44) is a rounded stone arch two
  tiles wide, standing on the floor: blocks of `mid` with `fill` joints, a wide `fill` opening so the party
  can vanish into it, and a threshold of `mid` along the floor. Only the stones' edges catch the light:
  `mossy_hollow_light` on the arch's upper left, `mossy_hollow_light_dim` along its top and right and on the
  edges of the blocks below. It is the same sheet in every area: the area's light is swapped in for Mossy
  Hollow's (`PropLight`, as for the quest props and the gates).

### Light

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
  lit, so an additive pass puts a little of the area's glow colour back near each flame. Keep the added glow
  small (`AmbienceDarkness.GLOW_STRENGTH`, 0.2) or the pools turn to pale fog.
- **Light fills open space, not earth.** Light is read per tile: a lamp lights open tiles fully, a tile of
  earth touching open space (a wall face, the floor crust) by half (`AmbienceMood.EDGE_EXPOSURE`), so a lit
  room's floor line and wall faces show, and earth further in not at all. The lit shape is the chamber's
  shape, never a disc laid over the rock. Out of every lamp the earth is as dark as unlit open space
  (`AmbienceMood.EARTH_LIFT` is 0): the rooms read because their back wall is lighter than the rock, not
  because the rock is lifted.
- **The party is always in true colour.** The party's light is white, has a full-strength core covering the
  formation of four and a tile either side, then thins out like a lamp's; it lights open space only and adds
  no glow.
- **Mood by area.** The dark is the same in every area and has no hue of its own: the ambient light is
  0.34, 0.34, 0.37 on stage 1 (`AmbienceMood.AMBIENT`), each later stage keeping 2% less of it down to
  80%. A torch's pool at full strength is the area's light (`Deepglow.of_area(id).colour`) and the glow
  near a flame its first glow colour (`Deepglow.flora(id)[0]`); the campfire's light leans from it toward
  `ember` by 0.3 (`Ambience.CAMP_EMBER`), a vault's gleam is `gold` and a glowing prop's light its flora
  colour. The un-zoned view takes the same four moods by stratum (`AmbienceMood.AREA_OF_BAND`).

  | Stratum | Area | Torchlight | Glow | Flames |
  |---|---|---|---|---|
  | `loam` | Mossy Hollow | `mossy_hollow_light` | `mossy_hollow_flora` | the area's light |
  | `clay` | The Claypits | `claypits_light` | `claypits_flora` | the area's light |
  | `stone` | Old Crypt | `old_crypt_light` | `old_crypt_flora` | the area's light |
  | `deep` | Ember Deep | `ember_deep_light` | `ember_deep_flora` | the area's light (`teal_` frames) |

- **The camp has light, not darkness** (`CampLight`, `game/ui/windows/camp/`). Over the dusk and behind
  everything that stands there, each fire and lamp adds a pool of its own colour, dithered on the scene's
  pixels, flatter and a little brighter on the ground; each black shape has the edge that faces a light lit
  by it, and its top edges by the dusk (`old_crypt_5` at 0.7). Keep a pool under 0.35 at its heart: past
  that the dusk turns to pale fog and the black loses its edge. An open fire's light is `claypits_flora`,
  not `ember`, which reads pink over violet. A thing added to the camp wears `CampLight.wear`; one that
  burns gives a `CampLight.Light`. The Works tab's pictures (`WorkPicture`) are lit the same way.
- **What glows is drawn over the darkness:** flames, embers, glints and glowing mushrooms and crystals. They
  are never dimmed, so keep them small.

### What stands in a cave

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
    in a cave; embers are `ember_hot` then `ember`; a drip is the area's `_light`; the dust is each area's own (below);
  - bones and eggs pale in `_light_dim`, never white; eyes in the dark two pixels each of `_light_hot` (a
    guardian's pair set wider); critters black with one pixel of light.

  A sheet used in every area is drawn in Mossy Hollow's names and shown in each area's own by
  `AmbienceSwap` (the area's light, hot, dim and cave colours `_1` to `_3`, swapped on the level's
  canvases; the eyes take `PropLight`'s swap). A sheet or part used in one area only (roots, urn, crate,
  the crypt's pieces, crystals, Ember Deep's caps, each stratum's dripstone, the `teal_` torch frames) is
  drawn in that area's names. Buried things sit near the middle of their tile.
- **The back wall** (`hollow`, `far` and `wall`, a part or more for each stratum) is the one place drawn in
  all of an area's cave colours. **Work** on the wall (moss, bands of clay, courses of brick, tall facets)
  is a step or two from the wall's own `_4`: `_3` for a mark, `_5` for a lit edge, in patches with plain
  wall between them, so a fight before it still reads. **Holes** show a further place in `_0` to `_3`,
  nearly as dark as the rock, with a pixel or two of light at most; the rim is cut the area's own way
  (a torn gap with roots, a timbered gallery, a barred window, a split). A hole stands at least 50 pixels
  over the floor, never behind a fighter.
- **A torch shines on the rock's edges** (`AmbienceSheen`): one pixel along the floor line, the walls and the
  ceiling, `_light` near the flame, then `_light_dim`, then `_5`, thinning in the world's dither to nothing
  at 84 pixels.
- **Each area has its own air and ground** (`AmbienceAir.TABLE`): spores rise in Mossy Hollow, dust sinks in
  the Claypits, streaks of mist lie along Old Crypt's floor, cold sparks climb in Ember Deep. They are lit as
  the wall is, single pixels (mist a line one pixel high), and a step throws up two flecks of the ground.
- **What the party passes answers once** (`AmbienceStirs.TABLE`): two to six flecks, in the thing's own
  colours, gone within two seconds. Nothing there is bright: it is seen by whoever looks for it.
- **Torches** hang on the back wall two rows above the floor, one per seven tiles of chamber width, never
  over a shaft. In a room the party has not entered a torch is out: the sheet's `unlit` part (the bracket
  gone cold, `fill` and `mid` with no light on it) in place of `bracket`, no flame, no embers and no pool. A
  torch that catches flares: its pool starts at 0.4 of its size, swells to 1.3 in a tenth of a second and
  settles in 0.3 (`AmbienceRooms`).
- **Props** stand on the floor (a puddle sinks two pixels into the crust) or hang from the ceiling (two
  pixels sunk into its ragged edge), never over a shaft, and never suggest a wall or a ledge.
- **Each chamber kind has a look:** START a campfire between bedrolls; DEN corner webs, a hanging spider,
  bones, a skull and a nest; VAULT a chest among coin piles with a gold gleam.
- **Each area dresses its rooms its own way** (`AmbienceDecor.TABLE`, one row per kind): Mossy Hollow
  roots, mushrooms, dripstone and puddles; the Claypits urns, pots, crates and squat stalagmites; Old Crypt
  pillars in even rows, alcoves holding a skull or an unlit candle stub, and corner webs, but no dripstone;
  Ember Deep crystals singly and in clusters, glowing mushrooms, tall stalagmites and the most stalactites. A
  room holds one decoration to one per two columns, a cache room fewer.
- **Tunnels** hold small things of their area (`AmbienceWays.TABLE`), nothing on the floor taller than 14
  pixels, clear of ladders, doorways and gates.
- **Dripstone** is part of the cave, and comes in a part for each stratum (`loam`, `clay`, `stone`,
  `deep`), like the earth, each in its area's cave colours `_1` and `_2`, its lit edge `_light_dim`.
  Stalagmites are 8, 14 and 22 pixels tall; stalactites three lengths, hanging in groups of two to four
  under a dip of the ceiling. A column (`column.px`) is a `_top` and a `_foot` for each stratum and each gap
  of 4 or 5 rows, meeting between floor and ceiling; the crypt's pillar (`crypt.px`) is a capital, a drum
  repeated down to the base, and a base, in dark dressed stone with Old Crypt's dim light down its lit edge.
  Nothing on the floor taller than 12 pixels stands in the middle third of a room 12 columns wide or less,
  where the fight is, and no decoration but the glowing ones gives light.

### Quest props, gates and caches

- **Quest props** (`assets/sprites/props/`, specs 028 and 164): one prop per quest, each in three looks,
  and the dressing lying round it: `chest` (locked chest, `fx` 22x24), `door` (stuck door, `fx` 24x24),
  `wanderer` (hurt wanderer, `fx` 16x24), `stone` (rune stone, `fx` 24x24) and `wire` (tripwire, `item`),
  and `quest_dressing` (`fx` 8x8). They are drawn as the monsters are: **a prop is pale like a monster, and
  anything you can gain from carries gold.** A black shape in `fill` and `mid`, picked out in a few thin
  pixels of Mossy Hollow's light (`_light`, `_light_hot`, `_light_dim`, swapped to the area's own by
  `QuestLooks.material()`), with `gold`, `gold_hot` and `gold_dim` only on the chest's seam and lock, the
  wanderer's lamp and the coins and key of the dressing. No outline. A prop stands on the floor line
  two-thirds of the way across its chamber (spec 106, `QuestProps.spot_in`) and is drawn under the
  darkness like the monsters. Its colours are its burst when the quest is done. Out of the party's light
  (spec 038) it carries a glint (the ambience `sparkle`, its tips in the prop's gold or the area's light and
  its heart in their hot shade) at its opaque box's top corner, drawn above the darkness: a slow pulse
  (small, big, small, then nothing, every 2 s), gone in the light and gone for good when the quest is done.
- **Gates and caches** (`locked_gate`, `rubble`, `rune_seal`, `hidden_crack`, `cache`) and the camp's tent
  (`camp`) are drawn the same way: dark shapes in Mossy Hollow's light, swapped to the area's own, gold only
  on the locked gate's lock and a full cache's seam and lock.

## Effects

Effects (spec 010, `game/effects/`) are drawn in code from Deepglow colours and three `fx` sprites under
`assets/sprites/fx/`: `coin` (in gold), `mote` (the XP mote: `bone` with a `white` core, as experience is the `bone` line in
the frames) and `spark` (`white`), all Deepglow sheets.

- **Squares, not circles.** A particle is a square of whole pixels (a puff or flash has its corners cut);
  nothing is smooth, blurred or anti-aliased. Positions are rounded to whole pixels every frame.
- **Never fade.** An effect ends by shrinking, blinking or flying away, never by lowering its opacity. The
  half-faded look of a nimble or untouchable fighter (below) is the one exception: the spec asks for it by
  name.
- **It glows.** Whatever is drawn on the effects layer but its text is drawn a second time into
  `WorldGlow`'s picture, blurred and added back at 0.9 and 1.0 (past 0.4 of full it gives way,
  never over 0.62), so a large flat area of a colour comes out much brighter on screen. Judge brightness in a shot.
- **Tinting.** `spark` is `white` so code can tint it any colour (white times a colour is that colour).
  Coins and motes keep their own colours. Coins spill and rest behind the figures and fly in front of them.
- **Numbers.** Damage and heal numbers are the pixel font at 2x, with a `fill` shadow one font
  pixel down and right: `white` on a monster, the hero's class colour on a hero, `gold` with `!` for a
  crit (on either), `bone` `+N` for a heal. Of the crits' numbers that show only the biggest is large, at
  3x: one that comes and is bigger takes the size over, and the one that had it goes on at 2x, as after a
  pop; one that came smaller stays at 2x when it has gone. Where many hits are crits, the names and the
  other numbers so keep their room. The number of a burning or bleeding status is the class colour of the
  hero who put the status there, and as above when no hero did (`AbilityEffects.number_color`). Start
  above the status marks. With six numbers already visible, a new one at 2x starts without its pop and
  lasts 0.52 s. The large one and joined totals keep theirs.
- **Banners** use the same font: `WIPED` is `bone`; `LEVEL UP`, the words of a stage made safe
  (`MOSSY HOLLOW 3 STABLE`) and `GUARDIAN SLAIN` are `gold`. The bits that rise with a level are `gold`
  and `white`. A revival's light is a column of the revived hero's class colour round a `white` core,
  its sparks the same two; the sleeping `z` is `bone`. The landing flash of an XP mote is `bone`.
- **Whose colours** (spec 152, `HitColours`, each class's and area's kept once). A hit's sparks and its
  small flash are the striker's: a hero's class colour, `_hot` and `_dim` (`Deepglow.of_class`), a crit's
  `_hot` and `white`; a monster's the light of the area the fight is in, `<area>_light` and its `_hot`. A
  heal's sparkles are the healer's class colour and `white`, the area's light and `white` for a heal with
  no hero behind it. A monster bursts in its sheet's colours with every third piece in the area's light or
  `_hot`, a puff in the area's `_dim`, and a round ring of the area's light opening from its middle to its
  width in 0.25 s; a guardian's three waves likewise, a ring a wave. A burst with no area's light puffs in
  `soft`. A kill's coins flash in the area's `_hot` for their first tenth of a second, then spin gold.
- **Guardians** (spec 024) are the loudest moments. Their announcement is the name at 4x in `white` with
  `GUARDIAN OF <place>` at 2x in the area's light under it, in the upper middle of the screen. Their death
  is a hard shake, a 0.2 s freeze, a burst in three waves of the guardian's own colours (the first opening
  with a `white` flash, the others with one in the area's light, and a puff in the area's `_dim`), a
  fountain of coins and `GUARDIAN SLAIN` at 4x in `gold`.
- **The fallen** (spec 038) are their own sprite turned a quarter turn about the feet, head away from the
  way they faced, and lifted so the back rests on the floor: a quarter turn keeps every pixel whole, so no
  squashed or smeared death pose. They lie until the fight is won or the party revived; after a wipe
  they rise in 0.8 s under the revival light, where the camera has travelled (eased, 0.6 to 3 s) after
  a 1.5 s hold.
- **Guardian fights** keep melee heroes at the guardian's opaque edge, 2 pixels off, never overlapping it.
- **Quests' words** (spec 180). `QUEST!` over a worker is `gold`. The words of a quest done are `gold`
  when it paid gold, a resource or something learned (`Learned Lockpicker`) and `bone` when it paid
  experience; a miss (`Needs Lockpicker`) is `soft`; `Sprung!` is `bone`. The working bar over a quest is
  `gold` on `fill` with a `fill` outline, the name over it `gold` with a `fill` shadow. The work's dust,
  flares, sparks and puffs are in the light of the area the party is in; whatever pays is gold.
- **Bolts.** A bolt is a streak of its caster's colour (a hero's class's, a monster's area's light) with a
  `white` head. A shot bows up to 5 px and a heal up to 14 px. A heal carries a small cross.
  The tail follows the tangent in whole pixels.
- **Strikes of their own** (spec 419, `HeroStrike`, a script a class in `game/effects/classes/`). Eight classes
  throw no bolt; the thing they are known by strikes for them:

  | Class | Its strike |
  |---|---|
  | Shellback | its shell, spinning, on a string of slime from its bare hand: taut on its way out, sagging and dripping once it has struck; reeled in, and caught with a small step back |
  | Charmer | its snake: the head drawn back 7 px over the hood, then out over its hero in the last tick and a half, jaws open, the body stretched behind it |
  | Reaper | it fades into its mist until two eyes are left, comes out of it 31 px from the one it strikes, scythe up, and chops: an arc of 25 px from over its head to the floor. It fades home; from under 16 px it slides |
  | Enforcer | its puck, along a track of ice on the floor's top row, up only for the last 0.4 of its way; it hops off and finds its way home, the ice melting behind it |
  | Lamplighter | a flame of 3 px that swells in the lantern and hops 12 px high, four pixels of tail and a spark every 7 px; nothing comes back |
  | Clockmaker | its watch, once round the hand on its chain, then out and back; the hand is bare until it is |
  | Druid | its log, in an arc of 24 px from behind its head to before it, which flies on to one further off. A friend it mends gets it on the head: squashed for a moment, eight leaves flying |
  | Shepherd | its lamb: a step back, head down, a run past its hero with dust of the area's own ground at each bound, a butt; it drops, turns round and trots home |

  Whatever flies is in the class's three tones and its own black, with `white` for fangs, eyes or a flame's heart. Its
  front edge touches the body where a blow strikes it, on the tick the blow lands, and it is home before its hero winds
  up again. When the one it was for falls to another it goes home from where it is, to a hero that walks on as well, and
  a flame or an arc goes out there; nothing vanishes from one frame to the next but with a hero that falls, is stunned or
  uses an ability. What it leaves (drops, chips, sparks, dust) falls, and is gone in about half a second. What runs on
  the floor stands on it as a figure does, and is up in the air only to hit one that floats or stands higher. The number,
  the flash and the small burst of a hit are as for any other blow.
- **The rest of the world's marks.** The target arrow (`TargetMarker`, 9x10, drawn in code) is `gold` with
  a `fill` outline, bobbing two pixels, above the effects' darkness. The gate's tip is a panel as the UI's
  tip is, `mid` inside an `edge` border, its words `bone` and the line about who opens it `soft`; the
  crossing's veil is `fill` and its title `gold`; a closed crack's draught is the area's light; a recruit
  arrives in a `soft` puff; the world's font (`PixelText`) has a `fill` shadow.

### Abilities and statuses

- **Names.** An ability's name rises 8 px over 1.2 s above the fighter's head, in the pixel font at 1x,
  outlined all round in `fill` (one font pixel) as well as its shadow so it reads against any wall, in the
  fighter's colour (a hero's class colour, a monster's most vivid sheet colour). At most two stack over one
  fighter. Leave at least 8 px between their baselines. At wind-up a name can take a higher row
  to clear a neighbour and keeps that offset as it rises. A name has been read after 0.5 s
  (`AbilityEffects.NAME_READ`): from then on it goes as soon as it lies over a damage or heal number, from where
  it is, in one blink of 0.1 s (`NAME_GOES`) where any other word has two. A younger one stays, and one over no
  number has its 1.2 s. Names, words and damage numbers are kept inside the band between the frame's top and
  bottom bands (`HudFrame.TOP_BAND`, `BOTTOM_BAND`).
- **Wind-up.** An action's wind-up lights the sprite, pulsing between a quarter and three-fifths at
  6 Hz, for exactly the wind-up's length. An ordinary strike's wind-up is never lit. A hero glows in its
  class's `_hot`, a monster in the `_hot` of the area's light, and only their lit pixels move toward it:
  `fill`, `mid`, `_dim` and the rim take its hue at their own brightness, so the figure stays dark and its
  light and rim pulse.
- **A hit's flash.** A struck sprite flashes for 0.08 s as it flinches. Its lit pixels turn `white` and
  its dark ones (`fill`, `mid`, `_dim`, the rim) only 0.08 of the way there; the glow pass brightens that
  about threefold, so a black figure flashes dark grey with white lights and an ability drawn over it
  stays clear.
- **Landings.** A heavy blow (an ability whose damage is at least 1.5x a strike's; a stun alone does not
  make it heavy) adds a 15 px flash in the striker's `_hot` and ten shards in its colours and `white` (an
  area's light for a monster) on top of the usual sparks; none for an ability a class's drawer draws,
  whose look is the blow. Damage to many from an ability no class's drawer draws (a monster's) draws a
  flat ring on the floor in the striker's colour (a monster's most vivid sheet colour), of squares (one every 4 px, a third as tall
  as wide; 2 px for the first three fifths of its life, then 1 px), from the fighter, or the target for one that lands round it,
  out to the ability's reach (4 tiles for one on every enemy) in 0.4 s, then blinks out
  (`AbilityEffects._ring`, `RING_LIFE`, `RING_EVERYONE`; `FxRing`). A push leaves dust at the feet of those it landed on while they slide, in one of
  the cave's lighter colours (`Deepglow.ramp`, its seventh) and `soft`. `Miss` (`soft`) and `Blocked`
  (`bone`) are words at 1x; a shield shows at most one `Blocked` a second, however many blows it takes.
- **Status marks** (`assets/sprites/ui/status_icons.px`, one 7x7 part per status, named as the status, in
  the colour its status has in the world or `bone`; see "Pictures and icons") sit in a row 2 px over the
  head: stopped (a clock), marked (a target), mighty (a sword), weakened (a broken one), hasted (an arrow
  up), slowed (an arrow down), keen (an open eye), blinded (a shut one). The same marks are the hero frame's
  icons.
- **Stunned** is three stars circling the head, and the sprite stops moving. A star is drawn in code
  (`StatusMarks.STAR_RUNS`), the shape of the `stunned` mark: `bone` with a `white` centre. **Stopped** holds
  the sprite still in the same way, under its clock alone: one that is both has no stars.
- **Shielded** (spec 159, `StatusMarks` and `WardArc`) is a ward, not a box: the upper half of an
  ellipse, 1 px thick, as wide as the body plus 3 px a side, its top 3 px over the head and its two ends
  at the body's middle height; nothing below that. It is the wearer's own light, as `HitColours` keeps
  it: a hero's class colour, a monster's `<area>_light`. It wears by steps, never by opacity: with more
  than two thirds of the shield left it is whole, with one `white` pixel running along it once every 2 s;
  above a third it is dashed (3 on, 2 off); below, dotted (1 on, 3 off) in the same colour: a `_dim`
  cannot be seen on a cave's wall, so the dots alone say it is thin. A shield used up (its end straight
  after the blow that emptied it) breaks into six 2 px motes of its colour thrown outward from along the
  arc, shrinking away in 0.3 s (the ability effects' budget); one that times out simply goes. Each arc's
  shape is worked out once per body size and drawn as one picture tinted to its colour.
- **Burning and bleeding** wash the sprite 40% toward `ember` or `rogue`
  (`AbilityEffects.STATUS_COLORS`; only its lit pixels, brightest channel above 0.5; its `fill`, `mid`,
  `_dim` and rim take the colour's hue at their own brightness, so the figure stays dark), with three small
  motes of their colours (`StatusMarks.MOTE_COLORS`: bleeding drips down; the others rise); their damage
  numbers are the class colour of the hero who put them there. **Mending** is motes rising in the light of
  whoever put it on (a hero's class colour, as `HitColours` keeps it; the area's light for anyone else),
  `white` and that light again, with no wash.
- **Nimble and untouchable** draw the sprite at half opacity (`StatusMarks.FADE`): the one exception to
  "never fade", since the spec names it ("the sprite half faded"). It is a state, not an effect ending, and
  it is whole again the frame the status ends.

### Moves and spells

- **Moves** (spec 057) are made in code from the existing parts, never new sheets: a leap (up 12 px in an
  arc, 8 px forward), a spin (a full turn with a small hop), a dash (back 8, through 10), a heavy swing, a
  throw, a brace (a crouch, shield up), a shout (rear back, puff up), a cast (lift 4 px, thrust as it
  lands), a channel (arms up, lift 6, held), a prayer (head bowed, then arms raised) and a flourish (a short
  hop or flick over whatever the hero is doing). Each squashes on landing (shorter and wider) and stretches
  in the air. The blow lands on the simulation's tick; the recovery after is at most 0.4 s.
- **Bounce.** An ordinary strike draws back 3.5 px and steps in 4.5; a ranged shot recoils 2.5. A kill or a
  crit hops 5 px; after a won fight each living hero cheers (a 6 px hop, weapon raised), 0.12 s apart.
- **Particle caps.** Every passing effect goes in the one pool, `World.fx` (`FxPool`), under a budget, and
  three budgets are capped (`FxPool.CAPS`): combat 300, ability 150 and quest 120 particles at once. Past
  its cap an effect makes fewer particles, never more. Only a guardian's death may go past combat's, and
  only by its own three waves (`CombatEffects.GUARDIAN_ALLOWANCE`, 82). A class's drawer keeps its own cap
  (below).

### Ability drawers

The [combat checklists](combat/README.md) describe each action and how its five augments change
its shape, movement, timing or recipients.

- **Where a class's looks live** (spec 143). Each class has one drawer,
  `game/effects/classes/<class_id>_drawer.gd` (`KnightDrawer`, `MageDrawer`, ...), all made from
  `ClassDrawer`. A drawer lists the abilities it draws (`abilities()`); it owns each of their shapes. The
  name over the user, the wind-up glow, the body's move, the numbers and the status marks are the shared
  ones. A short directional glint or rising cross behind the action marks contact.
  Under every caster two short runs of light in the ability's tone close along the floor on its feet through
  the wind-up and are thrown out at the use: from 24 pixels for a heavy ability, 13 for a light one. A blow
  of at least 1.5 times its striker's damage bites: black opens where it lands for its first tenth of a second
  and hot spikes stand out of it. With more than two contacts showing it is an ordinary glint, so a wide
  blast does not turn to white noise. Black cut into the light is how a big shape is kept apart from what is
  behind it, never more brightness. A class's lane touches only its own drawer.
- **Colours.** A drawer draws in whole world pixels in its class's three Deepglow colours (`tone()`: dim,
  colour, hot) and `white`, on the glow's layer, so what it draws glows. Nothing turns translucent: a piece
  ends, blinks out pixel by pixel, or shrinks.
- **Acts and sparks.** What a drawer shows is made of acts and sparks. An act is one thing happening (a
  cut, a column, a patch on the floor): it has a place, an age and a life, and the drawer draws it from its
  age alone, so it can be stepped exactly. A spark is a single pixel that flies, falls and bounces on the
  fight's floor. Both run in game time (`GamePace`).
- **Caps.** At most 24 acts and 160 sparks a drawer (`ClassDrawer.MOST_ACTS`, `MOST_SPARKS`); one more ends
  the oldest. With nothing live a drawer does not redraw; it redraws once more to clear.
- **A new ability's look** is a function in its class's drawer: add its id to `abilities()`, begin its acts
  in `_used` (or `_started`, `_landed`, `_struck`) and draw them in `_draw_act` by their `look`. A later
  landing is the drawer's `LandingBook`'s to hand it (`docs/guides/world.md`).
- **The Knight's looks** (`knight_drawer.gd`; a look too big for it gets a `RefCounted` of its own beside
  it, `knight_skyfall.gd`, `knight_guard.gd`, `knight_whirl.gd`, that the drawer hands its acts to).
  Arcs and columns of heat, a line each:
  - *Cinder Cleave*: a crescent from behind the head to the floor ahead, white-hot at its leading edge and
    cooling from the tail through hot, the class colour and its dim over 0.8 s, embers lifting off it,
    sixteen sparks from each fighter it strikes, and a dim two-pixel scorch on the floor for 3 s (with
    Scorched Floor, as long as the patch, flaring hot along its length at each landing); Backswing's
    smaller cut swept back.
  - *Skyfall*: embers rise in the wind-up; at the landing a floor wave to the radius, six wavering columns
    (26 tall, 4 shorter and 0.07 s later each step out), eight black shards, sparks, and a 3 s crack.
    A crown of five flame tongues (the middle 38 tall, rimmed in black at first) stands at the landing at
    once and tears off the floor by 0.34 s.
  - *Ember Guard*: a 19-pixel wall of heat before the Knight for 1.5 s that flares hot, 2 further out, at the
    blow, sparks and a ring from its face; Bash Back's sheet of flame, Shared Wall's smaller walls.
  - *Whirl of Coals*: a turning ring (17 to 20 out, 230 degrees, an inner one dimmer) over a floor ellipse
    until the last spin, sparks from each struck, and a floor wave at the heavy blow,
    when the ring flies apart outward in six pieces, gone in 0.3 s.
- **The Rogue's four** (`RogueDrawer`, a look each in `rogue_fangs.gd`, `rogue_knives.gd`, `rogue_step.gd`,
  `rogue_thread.gd`, all made from `RogueLook`). Straight cuts and drops, quick, close and red: a drop is a
  spark that falls and lies on the floor a moment (1.1 s in all).
  - **Crossed Fangs:** three dim afterimages stand between the Rogue and the target, thinning one after
    another in 0.2 s; one cut crosses the target at the use and a second the other way at the second cut;
    the cross stays 0.6 s, hot, then the class colour, then dim, dripping, eight drops sprayed as it
    closes; it goes with the target. Third Fang: a level cut through it; Flurry: four short cuts at four
    angles, a spark each; Deep Cuts: the cross drips for the bleed's 5 s.
  - **Fan of Knives:** five short streaks (dim tail, hot body, white tip) fly from the hand in 0.16 s, 0.04 s
    apart; each leaves its line in the air until 0.42 s, eaten from the hand, and a white
    nick where it goes in; three stay in the target (a hot edge, a hilt soon dim) 1.5 s, two in the floor short of it 2 s; each
    other fighter struck takes one. More Knives: a second fan; Knives in the Floor: the floor's knives stay
    for the patch, white then hot at each landing with a short cut rising.
  - **Shadowstep:** a dozen puffs rise at the Rogue; a red streak runs along the floor to 12 pixels behind
    the target in 0.1 s and goes out pixel by pixel by 0.45 s, eight puffs rising there; at the stab a dim
    shape of the Rogue stands in that smoke (solid above, every other row below, gone row by row by
    0.32 s), a black slash 28 pixels wide with a hot leading edge crosses the target from behind in 0.09 s
    and is eaten by 0.3 s, and a short line enters it, white then hot, eight drops out its front. Cull: a longer line
    beside it, white if the target died of it; Twist the Knife: the line turns a quarter, drops again;
    Smoke Bomb: puffs low across its radius for 1.5 s; Slip Away: thin wisps off the Rogue for the dodge.
  - **Red Thread:** a sagging, swaying line from the hand to the target, a flickering hook in it, drops
    falling along it; at the tearing out it is white and taut for 0.12 s while a black cut 22 pixels long,
    hot-edged, opens across the target along it (closed by 0.36 s) and fourteen drops are thrown back along
    it to the Rogue, gone before they could lie; then it whips back to the hand in 0.2 s. Barbed: three barbs hot along it at each landing; Rip: a short white tug and a spray; Tangle:
    dim threads from the target to each other fighter it reached; Longer Thread: drops from the target for
    the bleed's 3 s.
  - The cut and the slash are the black a heavy blow opens (`RogueLook.gash`), and are left out if
    more than two contacts show as they land (`RogueLook.held_back`).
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
    on its tick: a fan of seven straight rays and a white star stand there for 0.32 s, a hot wave runs along the floor, fourteen sparks, and a crater line dims over 1.5 s.
    Bigger Comets widens ring and crater; Fourth Comet a second comet and crater; Craters keeps them for
    the patch, flaring white at each landing; Smoulder stands low flames along them for 0.5 s.
  - **Orbit Darts:** a faint ring with a star for each dart circles the Mage (five, seven with Seven
    Stars); at each landing one peels off and flies to the target in 0.15 s, a straight 16-pixel streak behind it
    in its last third; it ends in sparks and a four-pointed star 13 pixels across with hollow sides, the
    last one's 25, gone in 0.24 s. Scatter: a spark on each other fighter it struck;
    Supernova: a ring opening across its radius in 0.5 s; Star Ward: eight stars turning round the Mage
    for the shield's seconds; Guiding Star shows through the status marks.
  - **Eventide Rift:** two dashed rings round the target turning opposite ways (half the radius out, the
    inner hot), rays falling into them; they close just before the burst; at it a white cross as wide as
    the radius stands 0.3 s with a halo, a dozen motes drifting down. Wider Rift: wider rings and a third,
    dim one outside; Collapse: a smaller second cross; Star Dust: bright motes drifting for the patch;
    Afterglow: a star rising over each ally reached. The target is not moved or squeezed (Drawn In shows
    through its status mark).
  - What waits on the fight (the aim, the rings, a crater's patch, the stars circling, the ward) ends with
    it; a beam, a comet in the air, a dart in flight and a cross already begun play out.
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
    is (a flier's in the air); at each landing a short hot streak, the class colour either side of it, crosses
    barrel to target in 0.05 s, a square opens where it goes in, the barrel kicks back, the brackets go white and a casing is thrown up behind and falls. Long Belt fires the
    same; Twin Barrels: a second barrel and streak, to the fighter it struck; Tracer: a longer white streak
    leaving a dim line 0.4 s; Last Round: a square burst round the target.
  - **Scan Beam:** a drone shape (drawn here; the Tinker's own drone stays put) hovers over the target, a
    thin beam sweeping across it, brackets at its corners, and a 19-pixel bar under the floor fills to the
    heavy shot; at it the bar goes white, a thick white streak strikes from the drone shape and ones and
    zeros scatter. Lock On: a second streak; Wide Scan: brackets round each other fighter it marked;
    Overload: a square burst; Readout: three digits rising over each ally reached.
  - **Arc Welder:** a jagged arc (seven points, jagging anew twelve times a second) joins the wrench's tip
    and the target, sparks showering off the weld point at each landing; at the weld the arc goes white
    and thick for 0.12 s and a square burst opens on the target. Long Arc sparks the same; Chain Arc: a
    second arc to the fighter it struck; Flash: a white square across its radius for 0.1 s; Tune Up: a
    small cog at each ally's hands, turning ever faster until it flings two chevrons forward.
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
    off it; it stays while landings remain and flares white at each, thin rays of light standing up along it
    from its middle outward for 0.3 s and a short flame over each fighter struck within its span. Wider Ground widens it; Longer Rite keeps it through seven flares; Pyre stands
    flames twice as tall along it for 0.5 s, and the strip goes after; Blessed Floor and Sanctified raise a
    small ring over each ally they reach.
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
    opens on the target at each landing that reaches it and a deep arc opens out of its far side. Its haste is
    one picture on each ally a song: a note over it and a chevron run forward at its feet; three chevrons
    with Marching Beat, and played twice with Held Note. Third Verse and Encore keep the arcs leaving
    through their landings, Third Verse with a note riding among them; Rousing Chorus raises two pipes at
    each of an ally's shoulders.
  - **Crescendo:** three arcs (1, 2 and 3 pixels deep), each faster than the one before, leave the
    instrument so that each reaches the target as its landing is due, notes rising off the Bard as they
    start; each holds there 0.12 s, blinking. The loudest one's landing bursts: a wave along the floor
    under the target and four notes. With the third a pipe rises at each of an ally's shoulders, bright as
    it is alone, and a note over it. Fortissimo adds a fourth wave, 4 deep, and the burst is its;
    Resonance widens the burst to its radius and sparks each fighter beside it struck; Echo rolls a wider
    floor wave at its landing; Standing Ovation raises three pipes a shoulder and a note over each ally.
  - **Earworm:** a staff of three wavy lines, 3 pixels apart (the middle in the class colour, the outer
    two dim), grows from the instrument to the target (the furthest enemy) in 0.4 s, notes riding along
    it and circling the target's head while landings remain; at each landing a note pops off the target
    and a flat ring pulses on the floor under it. At its last landing it pulls back toward the target
    in 0.2 s, a halo stands at the target's feet and six notes are thrown. Stuck in the Head keeps it
    three landings more; Catchy widens the ring to its radius and pops a note off each fighter it
    weakened; Singalong pops a note off each fighter it struck.
  - **Bassline:** a row of bars, 3 pixels wide and one every 4, races along the floor from the Bard
    toward the target, its front arriving as the landing is due: front bars up to 15 pixels with a hot
    top, those behind low and jittering. At the landing a column of bars stands at the target,
    32 pixels in the middle and stepping down to 8 at the radius, down by 0.37 s with its hot tops falling
    last (thin dim rungs under two full steps, so it is not a pale slab through the glow); a flat ring and a
    wave run along the floor to the radius and three notes are thrown; the racing bars fall over 0.6 s. Sub
    Bass widens the column, the ring and the wave; Reverb
    raises bars again round the boom at its landing; Groove and Feel the Beat raise a note over each ally,
    Groove with three bouncing chevrons at its feet, Feel the Beat with two stacks of bars jumping at each
    shoulder. What the Bard gives the party is speed, at the feet, and strength, at the shoulders: nothing
    of its is a cross or a shield.
  - What waits on the fight (the staff, arcs still to leave, racing bars) ends with it; an arc or wave
    under way, a burst, falling bars, a halo and the notes play out.
- **The Witch Doctor's four** (`WitchDoctorDrawer`, a look each in `witch_doctor_hex_swarm.gd`,
  `witch_doctor_pinprick.gd`, `witch_doctor_soul_siphon.gd`, `witch_doctor_big_juju.gd`, all made from
  `WitchDoctorLook`; the sheet's doll, skull and curse mark are `WitchDoctorStamp`s, painted as runs).
  Violet: spirits, a doll and its pins, a coil of smoke, a great skull, from the head of the skull staff.
  A stamp forms and dissolves run by run, never translucent. What is drawn on a target is drawn on its
  figure: over a flier's own foot, in the air, never on the floor beneath it.
  - **Hex Swarm:** through the wind-up six spirits (a hot head, a tail fading to dim) leave the staff one
    after another, loop over and circle the target, tightening, as a dashed curse ring closes on its feet;
    at the blow a curse mark (a one-pixel white cross, then the sheet's violet one after 0.13 s), a halo, a
    small floor wave, motes, and a ring round the feet widening over 0.9 s. Spreading Swarm and Plague mark
    each fighter beside it they reach; Lingering Hex flares the mark white at its landing; Second Swarm
    sends three spirits to the enemy it reached, which then wears the mark.
  - **Pinprick:** a doll rises before the Witch Doctor, bobbing, a dotted line crawling to the target; at
    each landing a pin flies into the doll and shows on the target at the same angle (shaft violet, point
    white), the third and Fourth Pin's two pixels wide, with puffs, and the doll jerks away from each; it dissolves after the last pin.
    Needle Storm adds four quick pins; Shared Pain pins each fighter beside the target it struck.
  - **Soul Siphon:** a double coil of smoke grows from the target to the staff in 0.18 s, waving, beads of
    soul and wisps running up it to a growing disc at the staff; a dot of light on the target at each
    draw, a mote over each ally mended; after the last landing held (a draw, or Shared Soul's mending)
    it pulls in to the staff and a halo stands there. Deep Draw keeps it to the sixth draw; Shared Soul and
    Soul Feast raise a mote over each ally.
  - **Big Juju:** a great dim skull with lit eyes forms over the target, hovering and smoking, and opens
    its jaw as the landing nears; when it reaches someone it drops and bites, a wave runs across the
    radius and motes fly, and it is gone 0.35 s later (a landing that reached no one lets it dissolve with
    no wave). Bigger Juju widens the wave; Aftershock rolls a second wave where it fell; Skull's Favour
    raises a mote over each ally.
  - What waits on the fight (spirits, the doll, the coil, a hovering skull) ends with it, unless the
    landing that ended it was just handed on: that pin, pull or bite plays out. Marks, rings, halos, waves,
    pins on fighters and motes play out.
- **The Shellback's four** (`ShellbackDrawer`, a look each in `shellback_duck_in.gd`, `shellback_rollout.gd`,
  `shellback_slick.gd`, `shellback_give_it_back.gd`, all made from `ShellbackLook`; the closed shell is
  `ShellbackShell`, the slime `ShellbackSlime`, and `ShellbackFigure` takes the figure in and out).
  Amber: a shell as big as a hero, slime along the floor, light in a spiral. The closed shell is a black disc
  with a dim rim and the coil in the class colour, hot from the rim inwards as far as the count goes: the
  share of its health the hero has kept. The shell on its arm shows the same count all through a fight
  (`ShellbackCompanion.light_up`), nearer to white than hot, as what moves in the horn recolours a light that
  is not. A figure that is in its shell is not drawn: the shell stands at the hero's own place and rolls to
  where the fight takes it, and an ordinary strike flies out of it.
  - **Duck In:** through the wind-up the eyes go in and the rest is squeezed in after them; at the use the
    shell swells to 23 pixels in 0.2 s and sheds six drops. It rocks for 0.5 s at a blow, under a short arc;
    from 0.12 s after one two eyes stand over the rim, and look back every 1.1 s. With the shock the figure
    hops out, the eyes last, and a ring and a wave 3 pixels tall run out to the radius. Room for One More
    closes a shell from round the ally down to one on its back, there for the seconds of its shield and
    broken with it if that gives out sooner; Hard Edge spins it round in 0.36 s at each cut, its rim white,
    and a flat edge runs out; Sleep It Off lets a z rise at each heal; Spring Back's wave is 6 tall and throws
    drops; Twice Shy has only the eyes out, far, which look back and then ahead for 0.7 s.
  - **Rollout:** the shell, 21 pixels, rolls back 8 for a run, is in the middle of the enemies as each
    blow lands, at the end of the fight (two tiles past the furthest, or the wall) between the two, and home
    0.4 s after the last, where the figure hops out. Each enemy hops 9 as it goes through, a big one less;
    a guardian does no more than that, whatever befalls the others. A wet line with glints lies all along its
    way and dries in 0.8 s. Slime Trail keeps the line while they are slowed, its strings on their feet;
    Bowled Over lays them on their backs until the stun ends; Rolling Faster makes the coil a blur of rings,
    with four lines behind it and sparks off the floor; Off the Wall goes out in three bounces (6, 13 and 21
    high) and flies home in an arc 36 high; Flattened has them flat for 0.38 s and wear a printed spiral, a
    light running along it, until the mark ends.
  - **Slick:** the figure sits down into the film it pours, which runs out to the radius through the
    wind-up, with glints and slow bubbles in it. Whoever it slows loses its footing for 0.45 s. The hero
    slides back 8 to 20 for a run, then in behind its shell, held out and growing, which is at the nearest
    as the shove lands, and home; a crest runs on ahead. The film dries as the slow ends. Stuck Fast's ropes
    pull at the nearest as it tries to lift its feet, twice a second; Bubbles sends two up to each enemy in
    reach, to burst as the landing comes; Slippery's feet slide 4 to and fro; Second Coat runs a breaking
    wave out over the film and splashes each; Cool Slime runs the film back under the party, and three pale
    drops rise at each heal.
  - **Give It Back:** the hero leans back as the light runs on to the middle and turns white. At the use a
    spiral of light, not quite three turns, unwinds out of the shell: the end of its arm is at the furthest
    enemy as the blow lands, which throws each up 11, a big one less, and it comes apart into points by
    0.75 s. For the Others runs a thread to each ally; Twice Round unwinds a flatter spiral the other way;
    Too Bright has them white and two pixels thick, and leaves three spots at the eyes of each it blinds,
    white, then hot, then the class colour; Bill for the Boss whips an arm out at the strongest, sticks and
    tugs; Small Change drops light on each ally that closes round it.
  - What holds the figure lets go of it at once, whatever cut the move short. The film and the line dry up
    where they lie, a spiral on its way plays out, and what still lands is drawn as it lands.

## The UI in Deepglow

The UI is in the world's look (spec 177) and calm (spec 203): dark plates, bone-white text, and gold only
for what you can take. Its colours are the eight of "The look", read from `assets/style/deepglow.txt`
through `UiColours`; a shared piece of the UI holds no colour of its own. A class's colour (`knight`,
`knight_hot`, `knight_dim`) and an area's light are asked by name from the same place (`UiColours.colour`,
`of_class`, `of_area`). An unknown name is magenta.

**The UI says a state in words, brightness and blinking, never in a colour.** There is no red for danger
and no green for good. **Gold is what you can take or have just gained** (a thing you can afford, a
point to spend, a gain that just arrived); **what is chosen or on is `bone` with a line under it**; a
thing that is off is faint and dashed, a thing that wants attention blinks, and what a hero is doing is a
word. Nothing on the UI layer glows or blurs but the camp's scene and its works' pictures ("Light"): a lit thing is lit by its colour against `fill`. A tooltip
fades in as it shows; nothing else is see-through.

### The pieces

- **A plate** (a piece of the frame of the screen, a tooltip) is `fill` with a one-pixel `edge` border and
  nothing more: no corner marks. It is one stylebox, `UiTheme.PanelBox`, behind `UiTheme.FRAME` and
  `TIP`.
- **A window** is a plate lifted (`UiTheme.WINDOW`): a one-pixel black line outside its border all round
  and, under that, a hard shadow 3 pixels tall, the window's width, black at 45%. The open window in front
  of the others (`UiWindows.front()`) has a `soft` border and a `bone` title; one that is not in front
  (`UiTheme.WINDOW_BACK`) the plate's `edge` border and a `soft` title. No corner is marked: a mark on
  one corner alone reads as a stray pixel. The looks change as a window is
  raised, opened or closed, never in a frame where the order stands. A window's title bar is `mid` with an
  `edge` line under it: its name in bold, then its key in a key cap 6 pixels after the name (none for a
  window with no key), then at the right a quiet `x` button whose tooltip is `Close (<key> or Esc)`
  (`Close (Esc)` with no key). A window opened eases in over 0.12 s (`UiWindow.OPEN_SECONDS`), rising
  from 6 pixels below its place as it fades in from clear; one closed sinks 4 pixels as it fades out over
  0.08 s (`CLOSE_SECONDS`), then hides. It is open or closed at once (it takes clicks, keys and the front
  from the first frame, or none); only the drawing moves, and its place is never lowered. Opened again
  while closing, it eases back from the look it has. The windows put back as play starts, and any opened
  or closed while the world catches up, open and close in one frame; a resting window does no work.
- **A button** (`UiButton`) draws itself, its text in the plain weight, in five looks:

  | Look | Plate | Border | Text | More |
  |---|---|---|---|---|
  | at rest | `fill` | `edge` | `bone` | |
  | under the mouse | `mid` | `soft` | `bone` | |
  | chosen (`lit`) | `mid` | `edge` | `bone` | a 2-pixel `bone` line along its bottom, inside the border |
  | offering (`offers`) | `fill` | `gold` | `gold` | under the mouse: `mid`, `gold_hot` border and text |
  | off (disabled) | `fill` | `edge`, dashed 2 on 2 off | `faint` | |

  A button that offers gives the player something when pressed (Buy in the shop, Recruit on the roster,
  while the party can pay); one both chosen and offering looks offering. From at rest to under the mouse
  and back its plate, border and text ease over 0.08 s (`UiButton.EASE_SECONDS`); while the left button
  is held on it, its text, icon and key sink one pixel. A button that is not easing does no work in a
  frame and is drawn again only when its look changes; one that is off neither eases nor sinks. At least
  4 UI pixels of padding round the text and 20 or more tall; a key hint (`Camp  U`) in `faint` after the
  text.
- **A quiet button** (`UiButton.quiet`, for a button that shares a plate with its neighbours: a tab, a
  button of the bar) has no box: at rest `soft` text alone; under the mouse a `mid` plate and `bone` text;
  chosen, `bone` text over a 2-pixel `bone` line as wide as the text (and its icon beside it), 2 pixels
  above the button's bottom; off, `faint` text and no dashes. It is padded and sized as any button.
- **A key cap** is `soft` text on `fill` with an `edge` border, two pixels of it below (`faint` text on a
  button that is off).
- **A marker** (`UiBadge`) is a bold `fill` number on a `gold` tag that pulses between full and 65% in two
  steps, lifting a pixel on the beat.
- **A bar** (`UiBar`) is thin light on a track, and still: a `mid` track with no border, the fill in the
  colour it is given (`bone` if none) from the left in whole pixels (at least one for any fraction above
  0) and a one-pixel `white` leading edge at the fill's end (none when empty or full). Nothing slides on
  it: it is drawn again only when its value or colour changes. A glint (`UiBar.glint()`) is one band, 3
  pixels wide, of white at 60% over the fill, that crosses the fill from its left end to its leading
  edge in 0.4 s and is gone; `UiBar.draw_bar` takes where one is, so a piece that paints its own tube
  can show one. The thin bar is the experience line: 3 pixels, `bone` on `mid`, nothing more. A bar
  eases to a new value, never jumps: a hero's bars (the frame, its window, the tally) over 0.3 s
  (`HeroFrameView.EASE_SECONDS`) and the boss bar (`BossBarView.EASE_SECONDS`).
- **A tooltip** is a plate with the window's black line outside its border and no shadow, 8 by 5 UI
  pixels of room inside (`UiTheme.TIP_PAD`), `bone` text and its title bold `bone`; a card's kind is
  `soft`. Its text is one or two plain sentences wrapped at 240 UI pixels, shown after the mouse rests
  0.12 s (`UiTip.DELAY`), fading in over 0.05 s (`UiTip.FADE_SECONDS`) and hidden at once, above its
  control (below it when there is no room above), inside the room and never over the control. While a
  tip shows, and for 0.5 s after it hides (`UiTip.WARM_SECONDS`), the next control's tip shows on the
  next frame, whole, with no rest and no fade, a click or a turn of the wheel between them or not;
  a control that goes away under the mouse (its window closed) leaves the next one to rest. **A card** is a
  tooltip with the picture at 2x (32x32) on the left, the title beside it and the stand in the caller's
  colour.
- **A tab** is a quiet button: no box; at rest `soft` text, under the mouse `bone` on `mid`, the open
  one `bone` text over a 2-pixel `bone` line, off `faint`; the plain weight.
- **A scroll bar** is a `fill` track with a grabber 3 pixels wide: `edge`, `faint` under the mouse,
  `soft` held.
- **A blink** is two steps, whole and 35%, 0.4 s each, on the bars' clock
  (`UiBar.step()`, `FramePiece.blink_dim`), so everything that blinks blinks together. A bar does not
  follow the clock; a piece of the frame that paints its own tube still draws it again as the clock
  steps, while it is seen and holds something.

### The UI layer

Windows, the frame of the screen and the button bar are drawn on the sharp layer (spec 058, `UiRoot`) in
UI pixels, themed in one place (`UiTheme`, `game/ui/ui_theme.gd`). Nothing on it is see-through but a
window or a tooltip while it fades in or out.

- **The button bar** sits at the bottom right just above the hero frames: one plate (`fill`, an `edge`
  border, no marks) with 2 pixels of padding inside its border, 28 tall, and in it a button per window
  side by side with no gap, `Settings` last (spec 302), parted from the others
  by a one-pixel `edge` line 14 tall (spec 208). Each button is quiet: no box of its own, its 16x16 icon
  (`assets/sprites/ui/window_icons.px`) and the window's one-word name in the plain weight, `soft` at
  rest, `bone` on a `mid` plate under the mouse, `bone` with the 2-pixel line under it while its window
  is open. Its key follows the name as a bare `faint` letter. A bar button keeps 4 pixels at the sides
  and 3 above and below. Where the row is short of room (960x540) each button is its icon over its name,
  38 tall with the plate, with the key a bare `faint` letter at the button's top right corner, 2 pixels
  in from the top and the right. A bar button's tooltip is
  `<title> (<key>): <what the window is for>.` A button's marker is on the top left corner of the
  button's icon, inside its button at the sides (so clear of the next button's key) and raised over the
  plate's top edge, no more than 2 pixels above it, never on its name or key, on the bar's own layer: over the bar, under every window (spec 062).
- Numbers in a column are right-aligned; the UI font's digits are all one width, so they line up.

### The frame of the screen

Spec 178. The pieces round the edge of the screen give a colour four meanings and no others: a class's
colour is that hero's; an area's light is that area's guardian's; `gold` is a gain or something to act on;
`bone`, `soft` and `faint` are louder and quieter. Fighting, resting, down, recovering, safe, within reach
and dangerous are said by the words the frame shows, by `bone` against `soft` or `faint`, and by blinking.

- **A hero's frame** (214x48, spec 208) is a plain plate, `fill` with an `edge` border and no marks, and
  its class's: the portrait in a 28x28 `mid` box at the top left whose border is the class's colour at
  45% over `edge`; right of it the name in bold in the class's colour with the status icons after it, and
  at the right the level as `Lv N`, plain `soft` (`gold` for a level just gained or a point to spend),
  the marker right of it; under that the health, a line 6 tall of the class's colour at any health; under
  the line its number, plain, `34 / 40`, the first number `bone` and the rest `faint`, with no outline.
  The experience line is one `soft` pixel on `mid` along the inside of the plate's bottom edge. Health
  lost stays behind the fill in the class's dim (`<class>_dim`) for 0.35 s, then eases down to it over
  0.3 s; a rise of a tenth of the most or more in one step (a heal, a revival) sends one glint along the
  line. At a quarter of its health or less the line and the number blink, whole and 35%. A hit flashes
  the border `white` and the portrait's box white at 45% over `mid` for 0.12 s; the fill never changes. A
  level gained flashes the border `gold_hot`, `gold`, `gold_dim` over 0.6 s, steps the level up in
  `gold`, glints the line and starts the experience line again from empty. The chosen hero's frame (its
  window open) has a border of the class's colour. A hero down is grey: name, border and line `faint`,
  the skull for a portrait, the word `Down` in `bone` where the number was; `Recovering` likewise while
  the line fills in `soft` as the revival comes. Status icons keep their pictures. The frame is drawn
  only when what it shows changes: never while still, once a turn of a blink.
- **The place plate** (spec 206) stands 6 pixels from the room's top and left, as every piece of the
  frame stands 6 pixels from the room's edge and from its neighbour (`HudFrame.FRAME_TOP`,
  `FRAME_EDGE`, `FRAME_GAP`). It is one plate, 36 pixels tall (`PlacePanel.HEIGHT`), of two rows. At
  its left the stage number, bold `bone` at twice the font's size, stands across both rows (`gold` and
  lifted a pixel for a moment when a stage is reached). Right of it, the first row: the area's name, a
  quiet button (`soft`; chosen, with its line, while the map is open; a click opens the map), then
  `Safe N` in `faint`, stepping up in `gold` for a new safe stage. At the first row's right end: the
  target as `-`, the number in bold `bone`, `+` (two quiet buttons; the word Target is in their
  tooltips), a one-pixel `edge` line 14 tall, and the Auto switch, a quiet button reading `Auto on`
  (chosen) or `Auto off`. The second row says what the party is doing in plain `bone` from the left,
  with the countdown's note at its right, in the room of the widest note (`Countdown.room()`), kept
  even when there is no note, so the plate does not change width on a journey. No button on the plate
  has a border at rest. The plate is as wide as its two rows need, or as the goals' plate under it if
  that is wider, and never wider than 330 (`PlacePanel.MAX_WIDTH`); a status that would run under the
  note ends in `...`.
- **The countdown is the place plate's foot**, with no plate of its own. Its note (`Further in 0:34`,
  `Stable in 8:29`, `Stable`, `Holding`) stands right-aligned on the plate's second row, `soft` with the
  time in `bone`. While the note counts, a line 2 pixels tall runs along the inside of the plate's bottom
  edge, the plate's inner width: `mid` with a `gold` fill, drawn again only when its fill moves a whole
  pixel. What comes next (`then stage 4`, `staying on stage 3`) is the second sentence of its
  tooltip; under `Holding` one sentence says why the party holds and what sends it in. On the way to
  another area and while the party is reviving the note and the line are gone, and the plate keeps their room.
- **The catching-up bar** is a plain plate, 220x40 with no marks, in the middle of a `fill` room:
  `Catching up...` in plain `bone`, and under it a bar 6 pixels tall, `gold` on `mid`, the plate's inner
  width.
- **The goals** are one plate under the place plate, its left edge on the same line and as wide as it
  (both take the wider of the two, so the left column has one edge), with no title (`G` hides them; the
  key ends every row's tooltip, and is in the help). A row has no border: a 3x3 `soft` square (a tick
  once met), the sentence in plain `bone`, the detail right-aligned in `soft`, and along its foot a
  one-pixel `edge` hairline the row's whole width, which parts it from the next. The last row's hairline
  stands a pixel above the plate's border. That hairline is the track of a goal with progress, filled
  from the left in `soft`, 1 pixel tall: a full `bone` line under text reads as "chosen", which a goal is
  not. A goal to act on has no fill but its price in `gold` and a `gold` `>` that blinks. The row under
  the mouse is `mid`. A goal met flashes a `gold` border on `mid` for 0.5 s, then shows a `gold` tick
  and its sentence in `gold` for 3 s before the next takes its place (`Goals.FLASH_SECONDS`,
  `CELEBRATE_SECONDS`). When the goals change, each row that stays eases to its new place over 0.15 s
  and the plate's height with them (`GoalsView.MOVE_SECONDS`); a new row is at its place at once, and so
  is every row after a stall. A goal of reaching, clicked, flashes its stage's
  row on the stage list.
- **The purse** (spec 207) is one line on a plate 24 pixels tall (`Purse.HEIGHT`) at the top right:
  the gold beside the coin from `hud_icons.px`, then every resource the party holds beside its icon,
  however many, the 16-pixel icons 4 pixels from the plate's top and foot and `Purse.PAD` from its
  ends. The gold's count is bold `gold`; a resource's count is plain `bone`, its icon carrying the
  colour, and `faint` while it shows none. As a coin lands (spec 215) the coin is drawn a pixel up and
  the gold's count is `gold_hot` for 0.12 s (`Purse.LAND_SECONDS`); a resource's icon landing lifts that
  icon a pixel and shows its count `bone`. A landing while one runs starts it again; nothing lands for
  a stale coin or in a catch-up.
  Counts are shortened from 10,000 (`12.3k`). Entries stand 8 pixels apart; short of room beside the
  place plate and the boss bar, the gaps close to no less than 4 before the boss bar narrows. A count
  that falls (a purchase) or catches up after 3 s behind runs to its new value over 0.4 s, easing out,
  in whole numbers (`Purse.ROLL_SECONDS`); a coin or an icon landing adds at once, and after a stall
  the count is its new value at once. The plate is laid out again only when a count's words change
  width, and is never drawn while still.
- **The stage list** (spec 207) stands under the purse, 6 pixels below it, its right edge on the
  purse's: no heading (the place plate names the area), 12 rows of 20 pixels with 4 of padding above
  and below (248 tall), as wide as the longest of every area's guardian's name needs beside its stage,
  never wider than 150 (`StageList.MAX_WIDTH`); a longer name ends in `...`. The rows hang on one
  `edge` line, the spine, and each row has a tick across it: a held stage's `bone`, 8 wide and 1 tall;
  any other's `faint`, 4 wide. Each stage's number is plain: `bone` for a stage within reach, `soft`
  for any other. The party's stage has the `gold` diamond on the spine (bobbing) and its number in bold
  `bone`; the target's number is bold `bone` with a `gold` arrow left of it. No number has a frame
  round it. A dangerous stage has a 2x9 `bone` tick (`!`) before its number that blinks. Right of the
  spine, a guardian's stage has a skull and the guardian's name, `soft`, `bone` on a dangerous stage,
  `faint` with a `soft` line through it once beaten (its skull `faint` too). Its hover line is the
  theme's tooltip box, left of the list. It scrolls smoothly to a new stage, never a whole row in one
  frame. Scrolled away by the wheel, a quiet `soft` arrow with no border, in a 17x10 box at the right
  end of the list's top or bottom edge, points toward the party, never over its diamond; a click on it,
  or 5 s without the mouse over the list, brings the list back to the party
  (`StageList.RETURN_SECONDS`). A clicked goal of reaching flashes its stage's row for 1 s, a `gold`
  outline with a dimmer one inside it blinking every 0.25 s (`FLASH_SECONDS`, `BLINK_SECONDS`),
  scrolled onto the list first if it is off it. Still, it is drawn again only as its diamond bobs and a
  dangerous tick blinks.
- **The boss bar** is a plain plate 34 pixels tall (`BossBarView.HEIGHT`): the guardian's name bold in
  its area's light (`UiColours.of_area`) at the left of the top row, its health at the right, plain,
  `1,234` in `bone` and ` / 2,000` in `faint`, no outline; under the row a bar 6 pixels tall, the plate's
  inner width, the light on `mid`. It behaves as a hero's line: lost health stays behind the fill in the
  light's dim and closes over 0.35 s (`TRAIL_SECONDS`), a hit flashes it `white` for 0.08 s, and a heal of
  a tenth or more glints once. Two pixels under the bar a row of 12 pips 2 pixels tall and 2 apart, as wide
  as the bar in all (`BossBarView.pips_rect`), is the guardian's fury: one lights in `gold` each time it
  rises, `white` for its first 0.3 s (`PIP_SECONDS`), and the unlit are `mid`; past the twelfth the row stays
  full. A guardian that won keeps the health it was last seen with. While the guardian winds its own
  move up, the move's name, bold in `white`, stands in place of the guardian's, and two pixels under the
  pips a strip 2 pixels tall and as wide (`BossBarView.count_rect`) fills on `mid` in the light's hot
  until the blow; it flashes `white` for 0.14 s as the move lands, or empties in 0.2 s if it is lost, and
  the plate is as it was. As a guardian's fight begins the plate fades in over 0.12 s while
  dropping 4 pixels to its place; as it ends (once the bar has emptied, on a kill) it fades out over
  0.2 s; while the world catches up it is simply there or gone. A still bar is not drawn again.
  In the world the guardian flares as its fury rises (`LoopBeats._flare`): one round ring of its area's light
  opens from its middle to 10 pixels past its body in 0.25 s, and 16 sparks of the light's colour, hot and dim rise off
  it for under a second. No word, shake or sound goes with it.
- **The ticker** is one line on a small plain plate (`fill`, an `edge` border, no marks) just above the
  hero frames, centred unless that would put it under the button bar. It is `bone`, with the first hero class it names in that class's colour;
  after 4 s it steps down `bone`, `soft`, `faint`, 0.2 s a step, never by opacity, and goes
  (`Journal.TICKER_SECONDS`, `FADE_STEP`). A click on it opens the journal.
- **The defeat note** is a plain plate in the upper middle: its headline bold `bone`, the reason under it
  plain `soft`, and up to three ordinary buttons at rest (`Spend talent points`, `Train <hero>`,
  `Buy an upgrade`, those that apply, in that order; with none, the lines alone), the first (the one the
  game suggests) offering in `gold`; none is drawn lit. It fades in over 0.12 s as it shows (`DefeatNoteView.SHOW_SECONDS`); it
  lies over every window and nothing hides it. It stays while the heroes are down and 8 s after they stand, waiting while the
  mouse is on it; then its text steps down `bone`, `soft`, `faint`, 0.2 s each, never by opacity, and it
  goes (`DefeatNote.LINGER_SECONDS`, `FADE_COLOURS`, `FADE_STEP`).
- **A milestone's banner** (spec 215) is a plate of the frame (`UiTheme.FRAME`) at the top middle with a
  2-pixel `gold` line down its left edge inside the border, its picture at 3x in a 1-pixel `edge` box on
  `mid` 2 pixels larger each way, its headline bold `bone`, its line plain `soft`. It arrives as a window
  opens: drawn 6 pixels above its place and clear, it comes down whole over 0.12 s, easing out; it stays
  2.5 s, taking no click (a click lands on what is under it), and fades over 0.08 s before the next arrives (`UiWindow.RISE`,
  `OPEN_SECONDS`, `CLOSE_SECONDS`). It moves by its canvas transform, so its layout never changes. It is
  never wider than the room between the middle and the goals or the stage list; its line wraps to two
  lines at most, the second ending `...` when cut short. **A burst** (`UiMoment`) is light on the piece
  and six sparks, 0.4 s in all: a 1-pixel outline on the control's rectangle in `gold_hot`, `gold`,
  `gold_dim`, a third each, and six 2x2 sparks with no dark round them that leave its top edge evenly
  spaced and rise 10 pixels, easing out, in the outline's colour. The control swells to 1.08 times at
  0.08 s and is back by 0.2 s, drawn larger by its canvas transform while its layout stays. A level on a
  hero's frame has the sparks alone: the frame flashes its own border. The moment is drawn only when its
  colour, a spark's whole-pixel place or the swell changes, and never once the burst ends. **A beaten
  guardian's tick** on the map is `gold`; **a speech bubble** is its own `fill` box with an `edge` border
  and `bone` text.

### The windows

Spec 179. A window's content gives a colour the same four meanings. A hero's things are its class's colour,
asked by name through `ClassTint` (`game/ui/windows/class_tint.gd`; a class with no figure of its own is
`bone`, its dim `soft`); `gold` is what you can take or afford; what you lack is dim, but in a
price the part you are short of is `bone` among dim ones: an upgrade's says what is held of what is
asked there, its tooltip the rest in words.

- **The hero window** (spec 211). The title bar carries the class's name in bold, the class's colour in
  front and `soft` behind; the name is not written again. Under it one header block, as the hero's frame:
  the portrait at its own size in a 28x28 `mid` box with a border of the class's colour at 45% over `edge`
  (`edge` for a hero down); right of it the role `soft` and what the hero does `bone` on one line, and
  `Level N` at the right in plain `bone`, never `gold`. Health and experience share the next row: health's
  `Health` caption `soft`, its number now `bone` and ` / most` `faint`, over a 6-pixel line of the class's
  colour on `mid` that trails in the class's dim and glints on a rise of a tenth, and blinks between whole
  and 35% over `mid` at a quarter or less; experience `XP` and its words `soft` over a 2-pixel `soft` line.
  The state word (`Fighting`, `Resting`, `Down`) is `bone`, and `Down` blinks between `bone` and `faint`.
  The tabs are the only row under the header; their keys live in their tooltips. The Talents tab's count
  is a `UiBadge`: `fill` on `gold`. At rest the window draws nothing.
- **The Hero page** (spec 219): the first of three tabs, Hero, Talents and Looks. Hero is two columns with a 1-pixel `edge`
  hairline between them at two fifths of the width, each column 12 pixels clear of it, each under a plain
  `soft` heading (`Stats`, `Skills`) with 6 pixels under it. A stat's name is `soft`, its number plain
  `bone`, what raises it `gold` beside it, or under the number, wrapped to the column, when it will not
  fit; the rows a line and four pixels apart with no box. The five skills stand in a row of 28x28 boxes:
  the one held owned in the class's colour, the rest a `choice`, a small diamond in the class's colour
  under the natural one. Below it the held one is named in bold `bone`, what it does plain `bone`, what it
  answers and how the hero stands with it `soft`; one to come is `faint` but for `From level 3`, `soft`.
  Last, what nobody going down carries is `gold`, shown only while two of them have learned one skill. A skill learned and a
  stat's number changed while the page shows flash `gold_hot`, then `gold`, back to `bone` over 0.4 s;
  what changed while it was hidden shows at rest. The badge counting new skills is on the Hero tab.
  A full figure stands beside the stats against a class-coloured moon and a stepped skyline.
  Below the skills, four ability shortcuts show their pictures and five marks each for the augments
  already learned. With two skills, the shortcuts share one row and timing moves into the tooltip.
  A click jumps to the matching tree and briefly outlines its head. With room to spare the
  columns run to the window's foot, and each shortcut says what its ability does.
- **The Looks page** (spec 232): the third tab. The hero's figure as it stands in the world (its
  ribbon, extras and material), at three UI pixels to a sheet pixel, facing right and breathing,
  in the middle of the left two fifths with an `edge` hairline after them, as on the Hero page; under it,
  while a row is pointed at, `Trying on: <name>` in plain `soft`, and nothing at rest. At the
  right, for each kind that has any, a plain `soft` heading (`Colourways`, `Hats`), then a row 22 pixels
  tall for each cosmetic that fits the class, with no box, an `edge` hairline between two and the
  row `mid` under the mouse: its swatch (a colourway's colour, hot and dim as three 8x8 squares 2
  apart; a hat's sheet at two UI pixels to a pixel, in the colours the hero wears, centred where the
  squares stand), its name bold `bone` 8 pixels after, and its state at the right: the price `gold` when
  the party can pay it and `faint` when not, `Owned` in `soft`, `Worn` in `bone` over a 2-pixel
  `bone` line as wide as the word. A first click on a row the party can pay for reads
  `Buy for 300,000?` in `gold` for 3 seconds; one it cannot pay for reads `Needs 120,000 more
  gold` in `soft` as long. A buy from the page bursts its row as any gain does.
- **Talent nodes.** A hero window is three quarters of the room wide and each column a quarter of
  it. No plate stands round a column: an `edge` hairline at each quarter parts two. Each column is a
  cluster, 16 pixels under the top row: the ability's picture at 3x in a square `UiIcon` (52x52)
  centred at the top, its name bold on one line centred 4 pixels under it (the class's colour once
  known, `soft` before). The skyline behind it lights when learned. Its description and five
  augment marks sit between the name and the branches. Augments appear at 2x in cut-cornered `UiIcon`s (36x36), the three that
  need nothing in a row about the column's middle, their middles (the column's width - 52) / 2 apart
  held between 52 and 76 (64 at 960x540, 76 at 1280x720), and each other straight under the one it
  needs, 28 pixels lower; 8 pixels stay under the lowest thing on the page. Nothing shrinks to fit a
  room: a page taller than its window scrolls under the points row. The paragon band, once a hero
  has points or ranks, is under the lowest node: 12 pixels, an `edge` rule across the page, 10
  pixels, the points' line centred on the page (`gold` with points, `soft` with none), 6 pixels,
  the medallions in one row centred as a group, 16 pixels between cells. No augment's name is written on the page. One-pixel
  lines in dim grooves run from the marks to a bar and down to each first augment, then down to
  dependent nodes. Arrowheads point towards the next unlock. Learned paths use the class colour
  and the rest use `edge`. Hover traces the prerequisites in `bone`. A check marks a learned node,
  a gold plus marks a purchase available now and a lock marks a closed branch. Open nodes without
  a point to spend have a `soft` border. The node asked about wears a `gold_hot` ring until answered.
  A purchase from this page sends out eight short rays. The ring returns to its resting colour
  over 0.4 s and the path lights at once. A node taken any other way (auto-buy, a catch-up)
  shows at once, and a tab hidden mid-flash comes back at rest. Points to spend are bold `gold` at the
  font's one size in a row a button tall, `soft` with none, and roll down to a new number over the same
  0.4 s on that buy alone; `Reset` is an ordinary button. A paragon cell's medallion has the same three
  looks: held, to take, and with no rank and no point a closed node's (`fill`, an `edge` border, its
  picture at 25%, no padlock).
- **A hero's tooltip** (an ability, an augment, a node) names it in bold in the class's colour; its kind
  and timing are `soft` on the line under it; its text is `soft`; what you can do (`Click to learn`) is
  `gold`, what is done (`Known`, `Learned`) `soft`, what stops you (`Needs Fireball`) `faint`; a
  node you can take now adds `Double-click to learn at once` under it in `soft`, and a medallion's tip, while
  the hero has more than one point, `Shift: ten at once`, `soft`, under its sentence. An upgrade's
  card is named in `bone`.
- **A picture's frame** (`UiIcon`). The picture lifts a pixel on hover and dips on press.
  The hit area and frame stay put. In a large frame, the picture at 2x in a 2-pixel frame (36x36), or at 3x
  in the same (52x52, a talent tree's ability); small, at 1x in a 1-pixel frame (18x18); square or
  with its corners cut. It is `mid` with an `edge` border; `gold`,
  blinking to `gold_dim` on the one blink's clock, when it is something to act on (`gold_hot` under the
  mouse); owned, a `soft` border, or with a tint the tint's colour over a fill of it at 16%; a choice (one of several to
  pick from, not the one picked), a `faint` border and the picture at 70%, `bone` and whole under the
  mouse; closed, `fill` with the picture near black. A padlock is `faint`, its cells a pixel for every 18 of the frame's
  width (1 small, 2 at 2x, 3 at 3x). A count sits at the bottom right in bold.
- **The camp** (spec 212). An upgrade is one row 44 pixels tall with no box round it, an `edge`
  hairline between rows. Its picture stands in a 28x28 `mid` box with an `edge` border, the rank a
  small `soft` number at the box's lower right. The number key is `faint`, the name bold `bone`,
  `rank / most` `soft` at the right of the text column. Under the first line the ranks are a 2-pixel
  line across the column (`ShopPips`): `soft` for the ranks held on `mid` for the rest, with a
  1-pixel `fill` notch after every fifth rank. The second line is what it gives now in plain
  `bone`, `>` in `faint` and what the next rank gives, `gold` when it can be bought now and `soft`
  otherwise, whatever the party holds. The price is a button at the right, 106 wide (147 for a
  building): the coin and the gold, and under them each resource that will be paid (a swap's in place
  of what is short), its icon and its amount, in one line or two to a line. It offers while the party can pay and is off (dashed `edge`, `faint`) while
  it cannot. A part held is in the button's own colour, its icon dim while the button is off. A part
  lacking says what is held of what is asked (`3/8`) in `bone`, its icon whole. Missing is bright and
  held is quiet: short of gold, the gold's amount is `bone` and its coin whole, and short of gold alone a
  2-pixel bar at the button's foot, `soft` on `mid`, shows the gold held too. An upgrade mastered
  while its tab shows stays whole where it is, a tick and `Mastered` in `soft` in the button's place. From the next time the tab is shown it
  is one line 23 pixels tall, after the rows for sale: its picture at 16x16 with no box, then in `soft` its
  name, what it gives, a tick and `Mastered`, with no key, rank, pips or button. A buy glints the pips line once (a bar's glint) and rolls the
  rank on the box; no row moves while the tab shows, not even one just mastered. A row is drawn again only when its rank, the mouse over it
  or a roll changes its box: gold arriving fills a button's bar or changes its look, never
  the row. Under the mouse the whole row is `mid`, with no border.
  The Auto-buy switch is a quiet button, lit while on.
- **The roster** (spec 212). A card is a plain plate, `fill` with an `edge` border, whatever the
  class: the class's colour is on its name alone, bold. The portrait stands in a 28x28 `mid` box
  whose border is the class's colour at 45% over `edge`. `Level N`, `At Camp` and a waiting swap's
  mark are `soft`; `Swap` is a quiet button at the card's right. The choice a swap starts from is
  lit: a 2-pixel `bone` line along its bottom. The headings are bold `soft` with an `edge` hairline
  after them. A waiting class's row shows its trade in `soft` and its request in `bone`, the part
  the party is short of in `soft`; `Recruit` offers while the party can pay and is off while it
  cannot. The line that says what to choose is `gold`, shown only while a swap is chosen; the
  groups follow each other with one gap. The window grows to hold the cards down to
  `HudFrame.FRAME_GAP` above the button bar, and scrolls only past that.
- **The map** (spec 213). An area is a row with no box, an `edge` hairline between two. At its left the
  name bold in its light (`<area>_light`), the first stage's level in plain `bone`, `Safe N, furthest M`
  in `soft` and under them the resource's icon and count in plain `bone`; at its right the monsters at
  rest in a line with no box, at 1x up to 32 pixels tall and at half size when taller (a guardian), the
  guardian last past a 1-pixel `edge` tick, with a `gold` tick once beaten. The area the party is in has
  a 2-pixel line in its light down its left and `Here` in plain `soft` at the right of its name's line
  (no gold: being here is not a gain); `On the way` is `soft`. An open row is `mid` under the mouse,
  sinks a pixel while held, and while chosen stays `mid` with a 2-pixel `bone` line down its left. A shut
  area's row is `faint`, what opens it `soft`, its monsters darkened, never faded (`MonsterThumb.DIM`).
  The chooser stands at the foot after an `edge` hairline: `-` and `+` quiet buttons, the stage `bone`
  and its risk `soft` at any risk (a dangerous one with the stage list's 2x9 `bone` tick after the word,
  blinking), and `Go` at the right, offering.
- **The tally** (spec 213). Two short rows of choices: the measures as tabs; under them the spans as
  two quiet buttons, the chosen one lit, with the span's caption in `soft` at the right of that row:
  what follows the span's name, never the name the lit button says again (cut with `...` where it
  would pass the window, nothing if its first word will not fit, the whole line in its tooltip); the keys are in the tabs'
  tooltips, and the window is no wider than the rows need. A hero's row: a 16x16 portrait, the name bold in its class's colour, the number
  plain `bone` right-aligned in a column and the share `soft` in the next, over a 2-pixel line in the
  class's colour on `mid` (no lead) as long as its share of the largest; the line eases over 0.3 s and
  the number rolls over 0.4 s; a 0 is `faint`, with no line. An ability's bar is a smaller tube of the
  class's colour. The open line, and the one under the mouse, is `mid` with an `edge` border.
- **The journal.** An entry is a row of one sentence: a 3x3 marker at its left in the colour of the
  class it names, else of its tone (`gold` for a gain: a stage reached, a level, a quest done, a guardian
  slain, something found; `soft` for a loss or a miss: a wipe, a quest missed, a gate left sealed;
  `bone` for any other); the sentence plain `bone`, or `soft` when that is its tone (a gain's `gold` is on
  the marker only), a long one on two or more lines in its column, the window never wider for it; when it
  happened in `faint` at the right, level with the first line. An `edge` hairline parts two entries. With
  no entries the window is one `soft` line tall; it grows with its entries to the room above the button
  bar, then scrolls.
- **The away report.** A window in the middle of the room, 480 wide. From the top: a picture 104 tall
  (`AwayBanner`), a cave in the area's darkest steps with a dithered pool of the area's light, the party's
  figures at twice their size before it, right of the middle, and over its dark left the headline (how
  long away) bold `bone` with where they went `soft` under it; a `mid` plate for the gold and one for each
  resource, an icon (16x16) and a `gold` count (the gold's bold), counting up from zero over 0.6 s as it
  opens (at once when windows do not ease); the counts in a column at the left, each label `soft` and its
  value plain `bone`, right-aligned; beside them each hero's portrait, name and levels in the same two
  colours, a pet found over them in `gold`, and what else happened under them as `soft` sentences; `At the Camp`
  in bold `bone` over what waits there, a `gold` line each with a `Show` button; its `Back to the game`
  button offers. Only the counts, heroes and sentences ever scroll.
- **Orders and help.** An order is a row: its name bold `bone` in a column, its choices as buttons all
  as wide as the widest (the one in force lit), and what it means in `soft` after them; with the mouse on
  a choice that line is the choice's, and back as the mouse leaves. An `edge` hairline parts two rows.
  Help's headings (`The idea`, `Keys`) are bold `soft` with an `edge` hairline after; the idea's lines
  plain `bone`; each key is a key cap as a button's (`UiButton.paint_cap`: `soft` letters on `fill` in an
  `edge` border, two pixels of it below) followed by what it does in plain `bone`, in two columns of rows
  a button's height less two; the closing line `soft`. A window past the room above the button bar
  scrolls.

### Pictures and icons

Every one of these sheets is a Deepglow sheet ("Deepglow sheets"): `palette = deepglow`, its colours
named from `assets/style/deepglow.txt`, no outline. Spec 184's tests check what follows.

- **A picture is a dark shape lit by one colour.** Its body is `fill` and `mid`; its light is one
  colour's steps (`_dim`, the colour, `_hot`), with `white` for one to three pixels of the hottest point.
  The lit edge carries the shape, light from the top-left: the upper and left edges in the colour, the
  lower and right in its `_dim`. A picture reads on a `fill` panel and on a `mid` one, so a shape of
  `fill` is never left without its lit edge. A thing that is light itself (a sun, a beam, a flame) may
  be mostly its colour's steps.
- **Pictures** (spec 063) are 16x16 parts of `assets/sprites/ui/pictures_<group>.px` (category `ui`;
  a group for each class, by its id, which `UiIcon.class_sheet` finds, and the shared `upgrades`,
  `paragon`, `skills` and `artifacts`, listed in `UiIcon.SHEETS`), one per thing a player can gain, named for
  its id and found by it (`UiIcon.picture(id)`). Each shows what the thing is or does. New content needs
  a part named for its id (spec 063's R1 test fails without one).
  `python tools/dev.py shot --scene=res://game/ui/picture_specimen.tscn --name=pictures` shows them all.
- **Whose colour.** A class's ability pictures are lit in that class's colour and nothing else, so the
  four of one class differ by shape alone and none is mistaken for another at 1x. Upgrades are lit in
  `bone` (`soft` its dim step), with `gold` only on what is gold in the thing itself (the purse's coin).
  Paragon and artifacts are lit in `gold`. Microskills (`pictures_skills`) are lit in `bone`.
- **A class's picture** is cut from its hero sheet by `HeroPortrait.of` (the parts laid over one another,
  the square round the head, moved to keep every pixel of the class's colour on it and then its eyes, on the
  head or, with none there, on whatever part has them), so a new class needs no picture of its own. A head
  whose colours span more than the square is centred on them (the Druid's antlers). What names a hero more than
  its face does, and stands too far to one side to be held with it, is a box in `HeroPortrait.NAMED_BY` (the
  Lamplighter's lamp, the curl of the Shepherd's crook): the square holds it whole and both eyes, the face to
  one side.
  `assets/sprites/ui/hud_icons.px` (category `ui`) holds the `skull` for a fallen hero, `bone` shaded in
  `soft` with sockets of `fill`, and the `coin` by the gold, in `gold`'s steps.
- **Augment pictures** (`assets/sprites/ui/pictures_augments.px`, 16x16, one of the shared sheets) stand
  for an augment with no picture of its own id (`AugmentPicture.of`), by what its first added effect
  does: `augment_strike`, `augment_strikes`, `augment_burst`, `augment_bursts`, `augment_heal`,
  `augment_push`, `augment_revive`, `augment_repeat` (a blade in a turning ring), `augment_undo` (an arrow
  curving back) and one `augment_<status>` for each status; for one that adds nothing by what it changes,
  the first of these that it does: `augment_crits` (a blade with a glint at its point), `augment_strengthens` (an
  arrow up off a bar) and `augment_wider`. They are lit in `bone` (`soft` its dim step) like the microskills, so a tint washes
  them; the damage and heal ones stand on one dark seal, the mark on it saying which.
- **Window icons** (`assets/sprites/ui/window_icons.px`, 16x16) are the button bar's, one per window and
  one (`reset`) for `Put back` in the settings: each one flat shape in `bone` with `soft` shading at its lower right, no body and no
  outline, so it reads on the button lit and unlit.
- **Camp icons** (`assets/sprites/ui/camp_icons.px`, 16x16) are drawn as the window icons are: one a tab of the
  Camp in `bone` and `soft` alone, and one a work, with one part of it in the work's own light (the kiln's fire in
  `ember`, the Beacon's lamp in `gold`).
- **Status icons** (`assets/sprites/ui/status_icons.px`, 7x7, one per status) are a shape in the colour
  the status has in the world (`StatusMarks`: burning `ember`, bleeding `rogue`) or in
  `bone` where the world gives it none (mending among them). The
  fifteen differ in shape, as several share a colour.
- **Resource icons** (spec 052) are 8x8 parts of `assets/sprites/ui/resource_icons.px`, a Deepglow sheet,
  one named for each resource's id, each in the light of the area it comes from (glowcaps Mossy Hollow's,
  clay the Claypits', old bones Old Crypt's), embers in `ember` on a dark coal, so a price tells you where to
  go. They stand beside the gold with their count, on the camp's rows and the area map, and rise from a
  monster that drops one. A new resource needs a part named for its id.

## Text

Two fonts: the pixel font, for the world in its 640x360 pixels (names, numbers and titles that rise over
the heroes and monsters, banners, a crossing's title), and the UI font (spec 058) for everything on the
sharp UI layer: every panel, window and tooltip. Both are category `font` Deepglow sheets in `white` only
(`colour j = white`), so text can be tinted to any colour; any other colour in a font sheet fails.
**(lint)**
`python tools/dev.py shot --scene=res://game/ui/font_specimen.tscn --name=font` shows both side by side.

### The UI font

`assets/fonts/ui.px` and its bold `ui_bold.px` (9x12 cells, baked like any sprite and linted), built into a
`FontFile` by `UiText` (`game/ui/ui_text.gd`) at size 12 in UI pixels.

- **Metrics.** Capitals and digits 9 pixels tall (rows 0-8, the baseline under row 8), an x-height of 6,
  ascenders to row 0 and real descenders on rows 9-11. Ascent 10, descent 3, a line 13 UI pixels.
- **Proportional, one-pixel strokes** (no 2x2 block of ink in a letter); a glyph's advance is its drawn
  width plus one; a space is 4. **Digits are all 7 wide**, so numbers keep their width as they change.
- **Look-alikes apart by at least 3 pixels:** `1` flagged with a foot, `l` with a tail, `I` with serifs; `0`
  slashed, `O` round; `5` flat-topped, `S` curved; `rn` and `m` differ.
- **Bold** is the regular thickened one pixel to the right: titles, button text, captions.
- **Colour in code.** `UiText.label(text, &"soft", bold)`, a `UiColours` name; no shadow (the layer always
  draws on a dark panel). A label's colour changes through `WindowText.set_colour` (the `harness` step
  checks). `UiText.width(text, bold)` measures.

### The pixel font

`assets/fonts/pixel.px`. The project theme (`game/ui/theme.tres`) makes it every control's default, so a
plain `Label` in the world is already on style.

- **Metrics.** Each glyph is one part on a 5x8 cell, drawn from the cell's left edge: capitals and digits 5
  pixels tall (rows 0-4, the baseline under row 4), lower case 4 tall with ascenders to row 0, descenders on
  rows 5-6, row 7 always empty. Ascent 5, descent 2: a line is 7 pixels plus the label's line spacing.
- **Proportional.** A glyph's advance is its drawn width plus one column of spacing; a space is 3. The
  advances live in `pixel.png.import` (`character_ranges`, one `'c'-'c' <advance - 5> 0 -1` entry per part,
  in part order). Change a glyph's width and you change its entry; `test_009_pixel_font.gd` fails if they
  disagree.
- **Native size only.** The font's size is 8 (the cell height). It scales only by whole numbers; never set a
  font size other than 8 or a multiple of it.
- **Tell look-alikes apart.** `0` is square, `O` round; `1` has a flag and a foot, `l` is a bare stroke, `I`
  has serifs; `5` is square, `S` round.
- **Colour in code.** `PixelText.label(text, &"gold")` gives a label tinted to a `UiColours` name with a
  1-pixel `fill` shadow (down and right), which keeps it readable over any wall. `PixelText.width(text)`
  measures a string.

## Sound

Sound effects (spec 021) are made like the sprites: each is a small text recipe, `assets/audio/sfx/<name>.sfx`,
baked by `python tools/sfx.py bake` into a 16-bit mono 22050 Hz `.wav` beside it. The recipe format is in
the docstring of `tools/sfx.py`: one or more `[part]`s, each a wave (`square`, `triangle`, `saw`, `sine` or
8-bit `noise`), a start, a length, a pitch with an optional slide, a volume envelope and optional noise.
`python tools/sfx.py lint` (in the check's `art` step) fails on a missing or stale `.wav`, a sound over
1.2 seconds or a peak above -3 dB.

- **Chunky and 8-bit.** Square, triangle and noise waves, short slides and arpeggios; no samples from outside
  the repository.
- **Short.** Most sounds are under 0.3 s; only the beats of the loop (a wipe, a revival, a stable stage, a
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
   `specs/002-art-foundation/spec.md`; the `create-sprite` skill is the procedure). A new sprite is a
   Deepglow sheet.
2. Bake it: `python tools/art.py bake <path>` writes the `.png` sheet and `.json` beside it.
3. Lint it: `python tools/art.py lint`.
4. Look at it: `python tools/dev.py shot --scene=res://game/art/gallery.tscn --name=gallery`, at 4x and at 1x,
   and in the game with a shot (`docs/guides/looking.md`). Copy the baked sheet to
   `docs/wiki/sprites/` for the wiki.
5. Zak approves new art.

### Categories

The category in a sheet's header names what it is, and fixes its size **(lint)**. No sheet is outlined.

| Category | Size |
|---|---|
| `hero` | 32x32 |
| `pose` | 32x32; `heroes/<id>_poses.px`, on the pivot and in the colours of its class's figure |
| `item` | 16x16 |
| `tile` | 16x16 |
| `monster_small`, `monster_large`, `boss` | any, up to 64x64 |
| `fx` | any, up to 64x64 |
| `ui` | any, up to 64x64 |
| `font` | any; `white` only |
| `hat` | any, up to 16x12; `fill` and the `hat` tone only; pivot the middle of its base |
| `pet` | any, up to 16x16; `fill` and the pet's own tone only, under `sprites/pets/` |

### The worked example

The knight's head from the Deepglow class sheet, its rows set at 7,2 on a 32x32 canvas and turning at the
neck:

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
(32 rows in all; `.` is transparent)
```

`assets/sprites/heroes/knight.px` is the reference sheet.
