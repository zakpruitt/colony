# Architecture

The rules every spec builds on. A spec may refine this document; it changes in the same pull request as the
code that makes it true.

## Two halves

```
 commands                       state + events
game/  ───────────────▶  sim/  ───────────────▶  game/
(input, UI)              (rules, pure)           (sprites, effects, UI)
```

**`sim/` is the game.** It holds every rule: movement, combat, loot, rest, depth. It is plain typed GDScript
(`RefCounted` classes and resources), with no scene tree, no engine clock and no global random state. It can be
created, stepped and inspected from a test with nothing else running.

**`game/` shows it and steers it.** Nodes read the sim's state and the events it reported since the last
frame, and draw them. The player's choices reach the sim as commands. Nothing in `game/` decides a rule, and
nothing in `sim/` knows it is being drawn.

`python tools/dev.py check` enforces the first half (the `boundary` step): a script under `sim/` that names
`Node`, `Engine`, `Time`, `OS`, `Input`, the scene tree, or a global random function fails the check.

## Two layers on screen (spec 058)

The picture is drawn in two layers, each in its own pixels.

- **The world** (the labyrinth, the party, the effects) is drawn at 640x360
  into `Main.world_viewport`, a `SubViewport` inside `Main.world_view` (a stretching
  `SubViewportContainer`, always 640x360, snapped to pixels). The window shows it as big as fits, by any
  amount (`UiRoot.world_scale()`, spec 263), in the middle: `UiRoot.picture_for(window)` is where, its edges
  on whole screen pixels. `Main.world_layer` (`WorldView`, a `CanvasLayer`) puts it there each time
  `UiRoot.fitted` says the window changed: by the layer's transform, as the root viewport snaps a control's
  own place to whole world pixels, which are not whole screen pixels at a part scale. At a whole scale the
  picture is read hard-edged with no material; at any other through `world_view.gdshader`, told the scale,
  which keeps each world pixel flat and mixes two only in the screen pixels their edge crosses. Where the
  picture does not reach (a window that is not 16:9) `Main.backdrop` shows, one flat `UiColours.FILL`. The HUD's `CanvasLayer` stays at `Main/HUD` but draws
  into that viewport (since spec 062 all it draws there is the world's own veil, the dark of a crossing:
  every other piece it makes is on the UI layer) (`custom_viewport`, set on `NOTIFICATION_SCENE_INSTANTIATED`: set any later, freeing
  `Main` makes the engine undo a connection that is already gone).
- **The glow** (spec 123, `WorldGlow`, `game/world/world_glow.gd`, `Main` makes it as `World.glow`). A
  second viewport (`emission_viewport()`, 640x360) shares the world viewport's `World2D` and copies its
  canvas transform each frame once the world has moved its camera (`Camera2D.force_update_scroll`
  first: a moved camera hands the viewport its transform only when the frame's transforms flush), but
  culls to the canvas visibility layer `WorldGlow.LAYER`. A canvas item is drawn there only when it and
  every canvas item above it are on that layer: `World`, its `Characters` and `World.effects_layer` are
  on layers 1 and 2; every child the effects layer gets is put on both except `FxText` (numbers,
  callouts and words keep sharp edges); a `CharacterSprite` of a Deepglow sheet
  (`look.is_deepglow()`, the sheet's `.json` saying `"palette": "deepglow"`, `PixelSheet.palette`) puts
  itself and its parts on both and stands at the absolute z `World.DEEPGLOW_Z` (over the darkness and the
  lamps' glow, under the veil). Everything else stays on layer 1 alone: a new node in the world does not
  glow unless it is put on the layer. The veil blocks the glow of what it hides: it hangs under the
  darkness, which stays out of the picture, so `WorldGlow` draws a stand-in of it (`GlowVeil`, a child of
  the `World` with the veil's own material, shown while the veil shows, over the view) on `LAYER` alone,
  at `VEIL_Z`; the world's viewport culls `LAYER` alone (`canvas_cull_mask`), so only the picture draws
  it, black, over a hidden Deepglow character and under the effects. The picture is blurred in four SubViewport passes
  (`glow_blur.gdshader`; the first weighs colour by alpha, so a transparent pixel adds no haze; on
  this renderer the picture reads back opaque, colour already scaled by coverage, so that weighing
  changes nothing and a half-faded spark's halo is half as bright): narrow
  (sigma 2 world pixels) at full size and wide (sigma 9) at a quarter, and `glow_add.gdshader` adds
  both, by `NARROW` and `WIDE` and held back over `KNEE` so that it never reaches `LIMIT`, on a canvas layer of the world's viewport (`ADD_LAYER`, under the HUD's
  layer, and so under the UI layer). Each pass is inside the one that reads it, and all inside the world's
  viewport, because a viewport is drawn after the viewports inside it: the glow added is of the same
  frame. Size passes by constants, not by a viewport's size in `_ready`; a `TextureRect` in a
  SubViewport draws at the wrong size where a `Sprite2D` does not. It hears no event and keeps no state.
- **The rim light** (spec 131, `DeepglowRim`, `game/art/deepglow_rim.gd`; the rule is the style
  bible's). `DeepglowRim.parts(sheet, edge, top)` copies a sheet's pixels once for each pair of colours,
  lifts the dark edge pixels of the figure composed at rest, and hands back an `AtlasTexture` a part over
  that copy, kept for the process (`DeepglowRim.made` counts them). The copy's `resource_path` is the
  sheet's own (`set_path_cache`, outside the resource cache), and no pixel's alpha changes, so
  `SpriteBounds`, which measures a part by its sheet's path, answers as for the sheet. A `CharacterSprite`
  of a hero's Deepglow sheet (in `HEROES_DIR`) draws its parts rimmed in its class's colour from the start
  and takes its `area`'s top light when told one: `World` sets `area` to `labyrinth_view.area` as it makes
  a hero's sprite and on every sprite as it changes area. Any other sprite ignores `area`. The flash, the
  tint and the glow are the rig's shader over whichever texture a part draws, so they ride the rim.
  `HeroPortrait` cuts a class's picture from the figure with the edge rim alone (top black); where to cut
  is still found on the sheet's own colours, on what else names the hero (`HeroPortrait.NAMED_BY`, a box for
  the few it needs) and on its eyes, whichever part they are on.
- **Poses** (`HeroPoses`, `game/entities/hero_poses.gd`; the rule is the style bible's). A drawer borrows one with
  `CharacterSprite.hold_pose(pose)` ("What a sprite lends"). A pose is a `PixelSheet` of its own (`PosedSheet`): the
  figure's parts in the figure's order, those the pose names taken from the class's second sheet
  (`HeroLooks.poses_for`) with their pivots, in one image. So the dye, the rim, the shut eyes and the hulls are
  worked out for it by the code that works them out for the figure, and its outline is lit round the parts as they
  then stand. Its texture is known by the figure's path, `HeroPoses.MARK` and the pose, since all of those are kept by
  a texture's path. The poses of a sheet (a class's own, or a skin's) are composed as the first hero drawn from it is
  made, and `SpriteLook.draw_rim` dresses every one of them as it dresses the figure: `SpriteLook.pose` then
  only hands over textures, and the sprite rests its parts on the new pivots and floor. In the light of another area
  only the pose on show is dressed at once. The others wait, and `JourneyView` has one of them dressed a frame, over the
  whole party (`SpriteLook.light_next`), as the five of an Enforcer in one frame are a stutter. One held before its turn
  is dressed as it is held. The figure's box (`SpriteBounds`) stays its own in any pose, so its bars do not jump. A pose
  is let go as the hero falls, as its sprite is hidden and as it leaves the tree.
- **Trailing cloth** (spec 132, `HeroCloth`, `game/entities/hero_cloth.gd`). A `CharacterSprite` of a
  hero's sheet whose class has a row in `HeroCloth.CLOTHS` makes a `HeroCloth` as its last child (on
  the glow layer) and hands it the mirror, the rig, the head, the flash material and its own phase,
  which starts the ribbon's wave so two of one class wave apart; the sprite has no method for it. The
  cloth draws at the absolute z `HeroCloth.Z`, one under `World.DEEPGLOW_Z`: behind every hero's figure,
  its own and its neighbours' (no node order could do that, since each ribbon is inside its own
  sprite), over the darkness and the flames' glow, under the veil. The cloth reads the posed head each frame, so its anchor
  leans, squashes, lifts and mirrors with the figure. It moves in its own `_process` at
  `PROCESS_PRIORITY` (after the `World` has placed and posed the heroes) and draws into arrays made once. It
  is no `Sprite2D`, so `SpriteBounds` and everything sized by it never see it; `HeroPortrait` cuts from
  the sheet. Tests move it with `step(delta)` and read `links()`, `pixels()` and `colour_at()`.
  What it is drawn along is a `HeroChain` (`game/entities/hero_chain.gd`), which the Charmer's snake holds
  too: links that hang from an anchor and lag behind it (`follow`, by the frame's time capped at `MAX_STEP`).
  They live in the sprite's parent's pixels
  (the world's), not the sprite's, so gravity is the world's and a lying hero's ribbon lies on the floor:
  it is drawn through the inverse of the sprite's transform. The chain is laid out straight on its first frame, after a jump (more
  than `JUMP` pixels and more than `JUMP_RUNS` times what `World.RUN_SPEED` covers in that frame at the
  game's pace, so a run on a slow frame still drags it) and while `World.catching_up()` (the cloth finds its `World` as it enters the tree).
- **Moving materials** (spec 133, `HeroMaterial`, `game/entities/hero_material.gd`; the formulas are the
  style bible's). The flash shader (`flash.gdshader`, every character's) works a class's material out per
  pixel before the tint, the glow and the flash: from the pixel's place in the world (`MODEL_MATRIX` in
  the vertex step, passed on and floored to whole world pixels, divided by `material_pixel`) and the
  engine's `TIME`, so the pattern stays put as a hero walks, is never mirrored, runs in real time and
  costs no script time. A `CharacterSprite` of a hero's Deepglow sheet sets its kind once as it is
  made (`HeroMaterial.wear`); its ribbon draws with a copy of the figure's material that is lit from a
  lower brightness (`material_overlay`), and the sprite hands both the flash, tint and glow, the flash only
  when it changes. Every other sprite, and `HeroPortrait`, wears `NONE`. The glow picture draws the same
  canvas items, so the glow is of the material's colours. `HeroMaterial.parameters_set` counts what is set
  for it; `HeroMaterial.scale_to` is for a figure drawn bigger than the world (the cast demo).
  The same shader works out the Reaper's mist (`mist`, `in_mist`), which its companion tells how thick it
  is, where the feet are and its clock: on the figure the bank before it, over dark pixels alone, and the
  hem that comes apart; on the ribbon its frayed end; and both banks on one quad behind the figure, which the
  shader knows by a colour no pixel has. The shader is one file with no include: tests read its text whole.
- **Blinks, the drone and the lamp** (spec 134, `HeroLife`, `game/entities/hero_life.gd`). Baking lists
  a Deepglow sheet's eye pixels (`e`, `E`) per part in its `.json`; `PixelSheet.eyes(part)` reads them. A
  `CharacterSprite` of a hero's sheet makes a `HeroLife` (named `Life`, on the glow layer) as the Mirror's
  child after the Rig, drawn with the rig's own material, and gives it the drone part, taken off the rig:
  so the drone mirrors, flashes, tints and fades with the figure but does not lean, squash or lift with
  the body. The life's clock is its own, moved by the frame's time in its own `_process` (at
  `PROCESS_PRIORITY`, after the `World`), never by the sprite: a stunned hero's blink still ends, and
  `FallenParty` posing a rising hero anew each frame never moves it. The sprite calls
  `pose(flashing, fallen, rig transform)` at the end of every pose and leaves the drone out of its
  per-part loop; a fallen hero's life takes the rig's transform, so the drone falls and lies with it. A blink and the lamp give the part its texture with those
  pixels changed: a copy of the rimmed sheet made once for each set of rimmed parts and kept
  (`HeroLife.made` counts them), named for the sheet's path as the rim's copy is, so `SpriteBounds`
  answers as before; `SpriteLook.draw_rim` hands each new rimmed set to `dress`, with the sheet it is drawn from. A frame that changes nothing sets
  nothing: the life is drawn again only as its blades turn. While `World.catching_up()` its clock stands still and its eyes are
  open. `SpriteBounds.parts_of` finds the drone under the life, so a figure's box and reach are as they
  were; the sprite has no new method for it.
- **Idle extras** (spec 135, `HeroSparks`, `game/entities/hero_sparks.gd`; what each class shows is
  one table, `HeroExtras.ROWS`, `game/entities/hero_extras.gd`). A `CharacterSprite` of a hero's sheet makes a `HeroSparks` (named `Sparks`, on
  the glow layer, at the figure's z) as its child before the ribbon, and tells it each pose whether the
  figure flashes or has fallen (`pose(flashing, fallen)`); the sprite has no new method. Its clock is its
  own, as the life's is (`_process` at `PROCESS_PRIORITY`, the frame's time capped at `MAX_STEP`, its
  randomness a seeded `RandomNumberGenerator` of its own). Its pieces, at most `MAX_PIECES`, live in
  packed arrays made once: a piece fixed to the figure (a glint, a star, a spark circling a tip) is
  placed anew each frame through its part's posed transform; a loose one keeps its place in the
  sprite's parent's pixels (divided by the sprite's scale), so it stays in the world as the hero moves.
  All are whole pixels of that grid, drawn through the inverse of the sprite's transform as the ribbon
  is. A fixed piece is kept at or above the row the hero stands on; a loose one at or above the row it
  stood on as the piece started, so a hero climbing on leaves it where it fell. They draw with a
  material of their own lit from the ribbon's lower threshold (`HeroMaterial.wear(look, kind, true)`);
  the sprite hands it the figure's tint and glow as they change (never the flash) and the extras take
  the Mirror's fade. Nothing starts while the hero is
  fallen, hidden or flashing; while `World.catching_up()` every piece is cleared. It asks for a redraw
  only when its pixels or the sprite's place changed. It is no `Sprite2D` and no passing effect: nothing
  a hero's size decides sees it, and it never touches `World.effects_layer` or `World.fx`.
  A row may start its pieces at the hero's companion (`HeroExtras.COMPANION`, at its `head()`), which lets them
  or not (`sheds()`): the chips off the Enforcer's puck, the motes of the Lamplighter's lamp, the wool off the lamb.
- **Companions** (spec 405, `HeroCompanion`, `game/entities/hero_companion.gd`; what each class has is the
  style bible's). A class whose id has a script `game/entities/companions/<id>_companion.gd` has one, and nothing
  else names it. `CharacterSprite` makes it (`HeroCompanion.make`, `CharacterSprite.companion`) from its look, its
  sheet and its parts, before it measures itself, and puts it first under the `Mirror`: behind the figure, mirrored and
  faded with it. It draws in the figure's own material, so a flash, a tint, a colourway's turn and an effect need
  no word to it; what is dyed in colours is painted again in `dye`. The sprite has no method for it: its `HeroLife`
  hands it each frame (`advance`, 0 seconds in a stall), pose (`pose`), blink and dressing (`dress`: the parts'
  textures, in other light, colours or pose), as it does the drone. A script says what it shows in `_move`, draws
  on itself and on canvases it opens (`_open_canvas`: over the figure, or over a part, whose turn, breath and
  poses that canvas then follows), and keeps whole pixels in a `PixelInk`, laid again only as one changes; a
  snake's body is a `PixelTube`, whose bands' every step is painted when its colours change. `_stand` puts a node on the
  floor under a hero that lies or topples. A part of the sheet it plays itself (the lamb) it takes off the
  figure (`_take_part`), so nothing poses, measures or cuts it there; `plays(part)` tells what is left out so to
  whoever goes by the sheet (a ribbon, for the floor its hero lies on). `take()` hides what lives beside the
  hero (`_taken_things`: the snake, the lamb, the moths, the puck, the slime, the mist) and leaves what is on the
  figure or the floor; it lives on, and is back where it would be by now.
- **What a sprite lends** (`SpriteLoans`, `game/entities/sprite_loans.gd`, `CharacterSprite.loans`). Whoever draws a
  move of a hero may borrow its companion (`HeroCompanion.take`), a pose of its figure (`CharacterSprite.hold_pose`)
  and the figure whole, a monster's too: not drawn (`hide_figure`, which hides the Mirror, the ribbon, the extras and
  a monster's bits, and none of what stands for the fighter: the marks, a champion's crown and bar, its box),
  squeezed about its feet (`squeeze`, a factor of the rig's scale), or drawn some pixels from its place and turned over
  about its feet (`move_figure`, which sets the Mirror's turn and place, so that all that hangs on it goes along). All
  of it is lent a frame at a time: it asks in every frame that needs them, and in the first in which nobody does they
  are back. So nothing has to be undone by a move that is cut short, and most are cut short without the look hearing of
  it (a stun, a fall, a stall, another area, one act too many). `World.sync` moves the drawers on before the sprites, so
  the frame ends for it as the first thing of `CharacterSprite.advance`; in a frame that leaves the sprite as it is (a
  hit-stop, a hero that lies fallen), as its `HeroLife` moves on. A look asks `World.character(id)` for the sprite each
  time and never keeps one: it may have been freed or made again. Of two who ask for a pose the last has it.
  `give_back()` and `hold_pose(&"")` let go at once, for whoever else asked too. One that falls, is hidden or leaves the
  tree is whole and in no pose at once (`let_go`), and lends neither as it lies. A companion may lend a part of itself
  the same way: the Charmer's snake its head and neck (`CharmerCompanion.take_head`), the Reaper's mist as much of its
  hero as it is to climb over (`ReaperCompanion.climb`). `is_lent()` says whether anybody has asked for the sprite, or
  for some of it, so far in this frame: a strike asks that before it borrows anything, and gives way.
- **The beat** (`RiderBeat`, `game/entities/rider_beat.gd`). A resting hero is posed anew every frame, so nothing
  that hangs on it can wait for its hero to change. So a companion, a ribbon and the extras move every `EVERY`
  seconds, every other frame at 60 a second, and at once as the hero turns round; in the frame between they go
  along with the sprite, whose children they are. The extras' loose pieces do not: they have a canvas of their own
  (`Aloft`, under the `Sparks`), kept in every frame where the world is, by the inverse of the sprite's transform. The
  ribbons and extras of seven classes (`EVERY_FRAME`) move every frame.
- **Colourways** (spec 231, `HeroLooks`, `game/art/hero_looks.gd`; the rule is the style bible's).
  The one answer to "what colour is this hero": `Main` makes a `HeroLooks` from the simulation's
  `Wardrobe` before the `World` (a `World` made alone makes its own) and hands it to the `World`, the
  `Hud` and the effects' one `HitColours`; as the first of `World.listeners` it hears
  `COSMETIC_WORN` and `COSMETIC_TAKEN_OFF`, and it emits `changed(class_id)`. It keeps no static
  state. A colourway is the class's, kept by class id: `tone_of(class)` is the tone a hero of that
  class wears (its colourway's, or those of the class it looks like, `own_tone`), kept until the
  class changes; `HeroLooks.class_tone(class)` is the class's own, for a class shown rather than a
  hero (a recruit, a class's name in text). Under `game/` nothing else asks `Deepglow.of_class`, but
  `UiColours` (the `harness` step's `CLASS_COLOUR_ASKERS`). `WorldCast` hands a change to the class's
  sprites as `SpriteLook.colourway`: the look swaps the rimmed sheet for a dyed copy (the sheet's
  class colour, `_hot` and `_dim` swapped byte for byte for the colourway's, made once a colourway and
  kept, `SpriteLook.dyed_made` counts them, named for the sheet's path so `SpriteBounds` answers as
  before), rims it in the colourway, hands the tone to `HeroLife`, `HeroSparks` and `HeroCloth`
  (`dye`), and turns the material's hue by `material_turn` (`HeroMaterial.turn`, the angle from the
  class's hue to the colourway's), which the shader undoes before working the material out and does
  again after, so a pixel the material leaves is as drawn. No node is made or freed. A dyed sheet's
  rim is kept by its dye (`DyedSheet.dye`), not its path. Nothing asks for a colourway where it is
  hot: a drawer keeps its `tone()` and `HitColours` a kit and colour name per class, each dropped
  when `changed` names the class. A picture is `HeroPortrait.of(sheet's class, colourway)`, kept per
  sheet and colourway, the colourway the hero's own class wears (`HeroPortrait.worn_by`), so a class
  drawn as another shows its own; the frame and the window cut theirs again on `changed`, never by
  asking each frame. Whoever makes a window or card
  hands it the looks (`HeroWindows` each `HeroWindow`, `RosterRow` each hero's `RosterCard`), and
  one that holds a picture follows `changed` (`HeroPortrait.follow` for a row of them); nothing walks
  up the tree for them. A hero's ordinary bolt asks `HitColours.thrown_by` with the looks.
- **Hats** (spec 233, `HeroHat`, `game/entities/hero_hat.gd`; the rule is the style bible's). A hat
  is a `CosmeticDef` of kind `HAT` whose sheet is `CosmeticDef.sheet()`
  (`assets/sprites/cosmetics/hats/<id>.png`), worn by any class; the wardrobe's `hat` slot holds one
  a class. `HeroLooks.hat_of(class)` answers what a class wears on its head, from the same events as
  a colourway, and `changed` tells of it. `WorldCast` hands it to the class's sprites as
  `SpriteLook.hat`; the look's `crowned` (`HeroHat`) puts one `Sprite2D` named `Hat` under the head
  part, its pivot on the crown the hero's sheet names (`HeroHat.crown_of`, read once from the
  `.json`), drawing in the figure's material and on its visibility layers. Its picture is the hat's
  sheet dyed from the stand-in tone `hat` to the colours the hero is drawn in (`SpriteLook.dyed`)
  and rimmed (`DeepglowRim`), each kept once made (`HeroHat.picture`); `draw_rim` dresses it again
  with the figure on a colourway or an area. Another hat swaps the texture; taking it off frees the
  node; nothing else is made or freed. Each pose, the sprite has it follow the head's breath (a
  part's nudge moves its picture, not its node): a position, nothing else, a frame.
  `SpriteBounds.box_of` merges the hat's box at rest (`HeroHat.box`), so whatever stands over a
  head stands over the hat, and a reach is kept by sheet and hat (`SpriteBounds.HAT_MARK` in its
  key, `HeroHat.reach_key`, made as the hat goes on): a hat put on notes its reach to be measured
  ahead. `HeroPortrait.worn_by` names the colourway and the hat (`HeroPortrait.HAT_MARK` between
  them), and every portrait (frame, window, tally, Camp card) asks it; the portrait lays the hat on
  its crown, from a figure with `HeroPortrait.ROOM` rows over its canvas, and cuts to hold the hat's
  top and the eyes. A hero in no hat is cut as it was. Whatever is placed just over a head counts
  the hat: `DrawerFighters.head_of` is the canvas's top or the hat's (`crowned.box`, a field, so
  nothing is searched), and `StatusMarks` drops a hero's kept body box when `HeroLooks.changed` names
  its class.
- **Effects** (spec 234, `HeroEffects`, `game/entities/hero_effects.gd`; the rule is the style
  bible's). An effect is a `CosmeticDef` of kind `EFFECT` worn by any class; which look its id has
  is `HeroEffects.KINDS` (Prism, Neon), and `CosmeticDef` holds nothing for it.
  `HeroLooks.effect_of(class)` answers what a class wears, from the same events as a hat, and
  `changed` tells of it. `WorldCast` hands it to the class's sprites as `SpriteLook.effect`, with
  `SpriteLook.beat` (`HeroEffects.beat_of(place in the party)`, refreshed as the four change), and
  the look has the figure's material (so its parts, life and hat), the ribbon's and the extras'
  wear it (`HeroEffects.wear`: `hero_effect` and `effect_beat`, counted in
  `HeroMaterial.parameters_set`), once a change. The flash shader does the rest per pixel from
  `TIME`, after the class's material and its colourway's turn and before a status's tint, so a
  still frame sets nothing and no node is made. The numbers the shader uses are `HeroEffects`'
  constants of the same names (`test_234` reads the shader's code for them), and its
  `neon_light`, `prism_turn` and `neon_colour` are the same working in script, for the Looks page's
  swatches (`HeroLooksPage.EffectSwatch`, three squares that process only while the page is seen).
  A still picture (every portrait through `HeroPortrait.look_of`, the gallery) wears one material a
  kind, `HeroEffects.for_picture`, on the first beat. What a hero throws, its numbers and its
  drawers' tones keep `tone_of`: an effect changes no colour anyone asks for.
- **Ability skins** (spec 235; the rule is the style bible's). A skin is a `CosmeticDef` of kind
  `ABILITY_SKIN` naming its `hero_class` and `ability`; a class wears one an ability
  (`Wardrobe.worn_on(class, ability)`). `HeroLooks.ability_tone(class, ability)` answers the skin's
  `DeepglowTone` (`Deepglow.of_colourway(id)`, made once) or else `tone_of(class)`, and
  `skin_on` which skin is worn. A look (`AbilityLook`) asks its own `tone()`, kept from
  `ability_tone` when its drawer is set up and again when `HeroLooks.changed` names its class
  (`ClassDrawer._on_looks_changed`), and with it the colours its bursts of sparks take in turn
  (`spark_colours`); a drawer's shared helpers that paint (a spray, a drop, a shower, a burst, a
  leaf, a floor wave) must be given the look's tone, and only a thrown note may leave it out for
  the class's. The blows:
  `AbilityEffects` tells `HitColours` the blow it is about to show (`telling(source, ability)`, the
  ability its event names, but none for a later landing's, which keeps the hero's colours), and
  `HitColours.of` and `name_of` answer the skin's kit and name for that hero's blows alone, kept per
  ability when the looks change; the callout's name asks the same. Nothing is looked up per frame
  or per event.
- **Skins** (spec 236; the rule is the style bible's). A skin is a `CosmeticDef` of kind `SKIN`
  naming its `hero_class`, whose sheet is `CosmeticDef.skin_sheet()`
  (`assets/sprites/cosmetics/skins/<id>.png`): the class's sheet drawn anew on the class's rig, which
  the art lint holds it to. One question has one answer: the sheet a hero is drawn from is
  `HeroLooks.sheet_of(class)`, kept per class and dropped when `changed` names it (its skin's, or the
  sheet of the class it looks like; `HeroLooks.sheet_for(class, skin)` for a skin not worn, as the
  Looks page tries one on). No other script under `game/` names `HEROES_DIR`, `SKINS_DIR`, a hero
  sheet's folder or `CosmeticDef.skin_sheet()` (the `harness` step's `SHEET_HOME`; the constant's own
  line apart); a sprite in a skin's reach answers by the key it had before while the skin's is
  measured ahead (`SpriteBounds.reach_due`'s stand-in); `CharacterSprite._build` learns a sheet's class from its path
  (`HeroLooks.class_drawn_by`, a skin's class's look) and so makes a hero from a skin's sheet as from
  its class's. `WorldCast` makes a hero from `sheet_of` and hands a change to its sprites as
  `SpriteLook.skin`: the look swaps its sheet, has the sprite rest its parts as that sheet has them
  (`CharacterSprite._rest_on`: their pivots, the weapon's place in the hand and the floor on its hulls,
  whatever the pose) and draws the rim again, in the colourway worn, so the parts take the skin's
  textures (named for the skin's path, so `SpriteBounds`' body box and reach are the skin's: a skin put
  on notes its reach to be measured ahead) and the hat moves to the same crown (`HeroHat.put_on` again on
  a new sheet, the node kept).
  No node is made or freed; `HeroLife`, `HeroSparks`, `HeroCloth`, the moves and the ability looks
  are the class's, as the rig is. `HeroPortrait.worn_by` names the skin after
  `HeroPortrait.SKIN_MARK`, and the portrait is cut from the skin's sheet by the same rule.
- **Monsters** are a sheet and a script. A new one is a `MonsterDef` under `data/monsters/`, a Deepglow
  sheet at `assets/sprites/monsters/<id>.px` (baked) and `game/entities/monsters/<id>_moves.gd`, a class
  extending `MonsterMoves` that poses a `MonsterBody` from its clocks and draws what is not a part (the
  style bible's "Monsters in Deepglow"). `CharacterSprite.for_monster` refuses an id with no script, with
  an error naming it, and the `harness` check step fails on a monster in `data/monsters/` without one
  (`monster_problems` in `tools/devkit/harness.py`). The sprite makes a `MonsterLife` (named `Life`, its `monster`) that
  keeps the script's clocks, asks it for a pose each frame and places the parts (a sprite is posed
  only when its pose could be another: not while out of sight, where the pose is made as it shows
  again, when only a monster's clocks run, nor held by a stun at rest with no hit or death
  playing; `CharacterSprite.posed` counts); from the rig a monster
  takes the hit, the death, the stun, the facing, the looks (flash, tint, glow) and, on the floor, the
  step's hop. The rig has no body plans: whatever a monster's parts are called, its script moves them. The hop's height is the script's (`MonsterMoves.hop()`, 1.5 px by default), asked once as the sprite is made. The helpers scripts share are `MonsterMoves`' own: to draw, `dot`, `line`, `rect` and `on_body`; the clock `mock` (a script's `LEAD` and `LANDS` give it); the numbers `luck_of`, `strand_length`, `cot` and `angle_span`; what a script starts from, its sheet's pivot (`pivot_of`) and, first in `pose`, a draw of luck that is the same for each monster every time (`_seed_luck`); and, in `MonsterPieces` (statics that take the script's moves and draw with its `dot` and `rect`, so tests read them as the script's own), the pieces `strand`, `wave` (the slimes' a column at a time, `ripple`), `smoke`, `halo` (its places a `MonsterRing`, worked out once a script) and `bead`. The band a blade or a club leaves behind its swing is a `MonsterBand`, its pixels worked out once a script. A script calls them and copies none: the `harness` step fails on a monster script that declares one of the names its copies had (`MONSTER_HELPERS` in `tools/devkit/rules.py`), and a helper that differs is the script's own, named for what it does (the skeleton's `_draw_eye_smoke`). A still picture of a monster (the area map's `MonsterThumb`, a milestone banner, the gallery's composed cells) is `MonsterPortrait`'s (`game/hud/monster_portrait.gd`): the sheet's parts as the script's `pose` leaves them at rest and the pieces its `draw` records, painted once into an image the sheet's size and kept; what falls outside the sheet's box is cut.
- **The UI layer** (`UiRoot`, `game/ui/ui_root.gd`, canvas layer 20) is drawn in *UI pixels*: the largest
  whole UI scale that still leaves at least 960x540 of room (`ui_scale()`, `room()`). The room is the
  whole window, not the picture's part of it: 1280x720 gives a scale of 1 and 1280x720 of room, 1600x900 a
  scale of 1 and 1600x900, 1920x1080 a scale of 2 and 960x540, 2560x1080 a scale of 2 and 1280x540 (the
  picture 960x540 of it, at 160, 0). Everything on it hangs from `UiRoot.frame`,
  which carries the one theme (`UiTheme`); text there is `UiText`, the UI font.
- **The UI's colours** are one list, `UiColours` (`game/ui/ui_colours.gd`): `fill`, `mid`, `edge`, `bone`,
  `soft`, `faint`, `gold` and `white`, a class's colour and an area's light, read from
  `assets/style/deepglow.txt` through `Deepglow`. The shared pieces (`UiTheme`, `UiButton`, `UiBar`,
  `UiBadge`, `UiTip`, `UiWindow`, `UiText`, `WindowText`) ask it and nothing else. The world's words and
  bits (numbers, banners, callouts, bolts) ask it too, or `Deepglow`: it is the one list of colours, the
  art tool's too (every sheet names its colours from it), nothing under `game/` asks a `Palette` (the
  `harness` step fails on a script there that does), and a name that is not in `assets/style/deepglow.txt` is an error and shows magenta. A panel's look is one
  stylebox, `UiTheme.PanelBox` (fill, border; a window's black outline and shadow, the front one's soft border), shared
  by `UiTheme.WINDOW`, `WINDOW_BACK`, `FRAME` and `TIP`: it is not a `StyleBoxFlat`, so code that wants a
  panel's colours asks `UiColours`. Everything that blinks shares one clock, `UiBar.tick`, moved on by
  `UiRoot.advance`; a bar itself is still, redrawn only when its value or colour changes or while a
  glint (`UiBar.glint()`) crosses it.
- **Coordinates.** While a `UiRoot` is in the tree the window is in `CONTENT_SCALE_MODE_CANVAS_ITEMS` with
  a content size of 640x360, stretched by any amount and expanded to the window's shape (and never smaller
  than 640x360): the root viewport *thinks* in world pixels from the window's top left corner, where every
  input event is (tests push mouse events there), while drawing is at the window's size. `UiRoot.world_to_ui()`
  and `ui_to_world()` convert between those and UI pixels. In a 16:9 window they are also the coordinates
  of the world's 640x360 view; in any other the view starts at an offset in them, so a point of the view
  (what `World.get_global_transform_with_canvas()` gives) goes through `UiRoot.view_to_ui()`, and a UI point
  the effects fly to through `ui_to_view()`. The UI layer's transform comes from the engine's own stretch,
  which differs from the world's scale by a hair (it gives the window a whole number of units each way).
  A scene with no `UiRoot` (the gallery) keeps the project's viewport mode.
- **The game's window** (spec 067, `WindowSettings`, `game/window_settings.gd`): a node `Main` holds
  (`Main.window_settings`, made by `WindowSettings.for_game`) only in a game someone plays: not headless,
  not run by a script (`-s`: the tests, the shot tool), not told `--window-default`. On a first run
  (`first_mode`) it maximizes the window if 1920x1080 fits inside a maximized window's frame (the usable
  height less the frame's, measured on the window as it opens), goes full screen if only the bare screen
  has that room (a 1920x1080 screen), else leaves the project's 1280x720 and writes nothing; `F11` is
  full screen and back; and the mode, with the windowed size and place, is kept in `user://colony.window`
  (its own file, not the save or the settings; written to a temporary file and renamed, as the save is)
  once a change has held for half a second (`observe`) or as the game closes (`flush`), and read at the
  next start (`decide`; a place off every screen is dropped, a size is cut down to the screen it lands
  on and raised to at least 640x360). Every decision is a plain function of a screen's size and the file; only with
  `WindowSettings.window` set is a real window read or changed, so a test names a file of its own and
  leaves `window` null. `UiRoot` refits on every change of the window's size, and a window held by the
  mouse stays in the hand through it (`UiRoot._held`).
- **Windows** (`UiWindow`, `UiWindows`): a title bar to drag by (the name, the key in a
  `UiWindow.KeyCap`, a quiet close button whose tooltip `UiWindows` gives from the layer's `UiTip`), any
  number open, a click raises one, `Esc` closes the front one, the title bar never leaves
  the room. `UiWindows` gives the front window the front look and the rest the look behind
  (`UiWindow.show_front`) when a window opens, closes or is raised (spec 204). A window opens and closes at
  once (`is_open()`, the front, clicks, keys, the bar and the settings file change in that frame) and
  then eases: its own internal process, on only while easing, fades `modulate.a` and draws it lowered by
  setting its canvas item's transform (`drawn_below()`), so `position`, `window_at` and what is saved
  never hold the rise; a closing window (`is_closing()`) takes no mouse (`mouse_behavior_recursive`) and
  hides when the ease ends. It does not ease while `UiWindow.eases` is off (`ColonyTest` turns it off for
  every test), for the windows `open_waiting` puts back, or while `UiWindows.world` catches up
  (`UiWindow._eases_now`). The rise is drawn in whole UI pixels. The away report frees itself once
it is hidden, at the end of its close ease; a hero window closing keeps its place in `HeroWindows`'
list until then, so one opened meanwhile stands elsewhere. Every key cap is painted by
`UiButton.paint_cap` (a button's, and a window's `UiWindow.KeyCap`). Which are open, and the places of those the player dragged (`placed`), live in the settings
  file under `windows`, beside the sound setting, never in the save; a window that shows one of many (the
  bench's hero window) keeps which one there too (`UiWindows.showing`, and `bring_back`, which says whether it can show
  it again: if not it stays closed); a dragged one is moved wholly
  back in when the room shrinks. An undragged window's place is worked out as it opens, never while
  it is open (spec 210): `UiRoot.window_area()` is the part of the room right of the left column
  (the place plate and the goals plate as they stand then) and under the top band, each by
  `HudFrame.FRAME_GAP`, and as far above the foot (the ticker's line, the button bar, the hero
  frames); its `WindowEntry`'s place in it, `WindowBook.top_left` (beside the goals, moved left only
  as far as the room needs) or `top_right` (`WindowBook.RIGHT_RISE` higher, clear of the purse,
  so the help is whole at 960x540), is its default, and `UiRoot.first_place` stands it under
  or beside an open window it would meet, inside the area or failing that anywhere under the top
  band, or failing that leaving their title bars showing. It is worked out the first time a window
  opens in a room (`UiWindows._opened`); opened again, it is where it was. A change of room and
  `reset_places` work every unmoved open window's place out again, back to front, each clear of
  those before it (`UiWindows._place_unmoved`); the closed ones take theirs as they next open. Windows
  saved open open as the game starts, under the away report if there is one (`UiWindows.open_waiting`). `UiButtonBar` holds a button
  per window, each with a `UiBadge` showing the window's `UiWindow.badge` count (the shop's affordable
  upgrades, the map's newly opened areas); a window with `on_bar` false (a hero window) has no button.
  A count is told, never polled: the content calls `WindowContent._show_badge(count)`, which emits
  `badge_changed(text)` only when the tag's text changes; its `UiWindow` takes the count and the bar
  refreshes its tags. The bar has no `_process`: `UiRoot.advance` runs the tags' pulse.
  Each button says what it opens (spec 068): the window's icon, its `UiWindow.short_name` (one word per
  window, given by its `WindowEntry`, the same in the help's key list, the goals, the notes
  and the tooltips: the shop, titled `Camp`, is `Camp`) and its key in a key cap
  (`UiButton.key_cap`). `UiButtonBar.fit_room` picks the first form that fits: icon, name and key side by
  side where that leaves `LEFT_ROOM` at the bar's left (1280x720); else each icon over its name with the
  key in a smaller cap at the button's top right corner (`UiButton.key_corner`; 960x540, where a hero
  window's default place and the ticker's longest line need `NARROW_LEFT_ROOM`); else the same without the
  keys (`shows_keys`; no room the game has now). A tag stands on the top left corner of its button's icon
  (`UiButtonBar.tag_place`), at most 2 pixels outside the button, because windows are drawn over the tags.
  `UiButton.icon_rect`, `name_rect` and `key_rect` say where a button draws each. A change to the bar's
  width or height moves what stands beside it: run specs 060 and 062's tests.
  A window refits when its content's minimum size changes. Help, the journal, the orders, the shop, the
  area map, the tally, the hero windows and the away report (`AwayWindow`, spec 062: not on the bar,
  centred, closed only by its buttons, `Esc` or another window opened) are windows. `AwayStory.Row.part` says
  which part of the report a row stands in, and a row that waits names its `thing`: its `Show` button closes
  the report and emits `asked`, which `Main` hands to the Camp watch's `picked`, as a click on its tile. `UiTip` and `DefeatNote`
  treat a point on a window or the bar as nowhere (`UiWindows.covers`). A bar button's marker
  (`UiBadge`) is on the bar's own `Tags` layer, just above the bar and under every window (spec 062 R12).
- **Keys and the front window** (specs 059, 060): a window's keys act only while it is the front window
  of all (`UiWindows.front()`): 1 to 5 and B the shop's on its Upgrades tab, 1 to 3 a hero window's on
  its Talents tab, Q and E a hero window's, the tally's or the Camp's tabs (the Camp hears its own Q
  and E, and an Esc that closes the trip panel before `UiWindows` closes it). Tab opens the next hero's window in front whatever is in front,
  Esc closes the front window (`UiWindows`), and a click anywhere on a window brings it to the front.
  `WindowKeys` (`game/ui/windows/window_keys.gd`, made by `UiRoot.setup`) hears them and asks
  `UiWindows.front()`; the `Hud` hears only its own (-, +, A, F3).
- **Window contents made by the HUD** (spec 059): `ShopWindow`, `AreaMapWindow` and `TallyWindow`
  (`game/ui/windows/`, all `WindowContent`) are made and advanced by `Hud.setup` as `hud.shop`,
  `hud.area_map` and `hud.tally`, so they hear the world's events from the start; their entries hand them
  to `UiRoot.setup`, which puts each in a window. `HelpPanel`, `JournalView` and `OrdersPanel` are
  made by their entries and advanced by `UiRoot.advance`; no content runs its own `_process`.
  Help keeps its key data in `KeyBook.help_entries()` order and arranges the caps in four groups by
  action. The journal reads the class and tone already on each entry for its story icon. Its kept lines are a
  step dimmer (`JournalView.DIMMER`), under a row of a rule and `Earlier` when there are newer ones: that row is a
  whole row's pitch tall, so the wheel still stops at lines' tops. The window is one width: a sentence too long for its
  column wraps, its lines `ROW_PITCH` apart, so every line stands on that one pitch and the scroll counts in lines
  (`_lines_over`), and a late hour's wider time takes its room from the sentence's column. Scrolled off its top, the view moves its scroll by the
  lines written since it last worded (`Journal.fresh`), and holds that place until the bar has its new length: the
  first layout pass after rows are added clamps a scroll to the old one.
  The empty journal and the pictured order buttons reuse `hero_landscape.gd`. A separate layer
  draws the order emblem so the sky stays still when the pointer moves or the order changes.
  They open and close through their window (`WindowContent.open`), so without a `UiRoot` (a HUD-only
  test) they never open: such a test adds one. `UiBar` is the UI layer's bar.
  `AreaMapWindow` gives all open rows one stage scale. Each `AreaMapRow.Landscape` paints the
  backdrop separately from its monster thumbs and progress tracks. The map listens for sparks
  on unlocks and mastery gains only while open. `TallyWindow` scales hero bars to the largest
  count in the formation, crowns all tied leaders and shows the party's percentages from
  `Tally.percents`. An empty measure keeps the portraits clickable beside a `hero_landscape.gd`
  scene. The session counts and ability breakdown still come from `Tally`.
- **One list of windows, one table of keys** (spec 074). `WindowBook.entries()`
  (`game/ui/windows/window_book.gd`) lists the bar's windows in order, a `WindowEntry` each: its id,
  title, short name, key, the sentence its tooltip ends with, its icon part, its default place (a
  `place` callable: `WindowBook.top_left`, `top_right` or one of its own) and `make_content`.
  `UiRoot` makes the windows from it (`UiRoot.entries`), the bar takes each button's name, key and
  tooltip from it, and `KeyBook` each window's help line. To add a window, add an entry there and a
  part to `window_icons.px`; nothing else changes (a test adds one with `WindowBook.add`). `KeyBook`
  (`game/ui/key_book.gd`) holds every other key in `ROWS`: its action, label, what it does and when it
  applies, with a window's row standing where its line goes in the help (an entry the table does not
  name goes at the end). `KeyBook.entries()` is every key, `help_entries()` the help's list (all but
  the `TESTING` ones), `KeyBook.pressed(event, key)` and
  `fresh_key(event)` the one test of a fresh press every piece of input code uses (a key with Ctrl, Alt
  or Meta held is none), and
  `KeyBook.label(action)` the letter a sentence writes ("Orders (O) sends it in"). To add a key, add a
  row and handle it where it acts, asking `KeyBook.pressed`.
- **The settings** (spec 302, `SettingsPanel`, `game/ui/windows/settings_panel.gd`): the last window on the
  bar, after its line (`UiButtonBar.LAST`: a window added later still stands before it), opening at the right
  under the stage list. It keeps no choice of its own. `Main` hands it the sound player, the window's
  settings and the world's camera (`setup`, once: after a sleep the UI layer is made again, so a new panel is
  given the new ones); a control calls the same method its key does, and each frame the window is open the panel reads
  the three back, so `M`, `F11` and `Z` move its controls with no signal between them. The volume is a step,
  0 to 10 (`SoundPlayer.set_volume`), put on the `SFX` bus as `BUS_VOLUME_DB` less 3 dB a step and kept
  in the settings file by `SoundSettings`; muted is apart from it. `VolumePips` draws it and says which step is asked
  for. `Put back` is `UiWindows.reset_places`.
- **The frame of the screen** (spec 061, `game/ui/frame/`): `PlacePanel` and `Countdown` at the top left,
  `Purse` at the top right, `BossBarView` between them in a guardian fight, and a
  `HeroFrameView` per hero along the bottom. The `Hud` builds them under `Hud.screen_frame`, hands them
  their texts (the place panel's and the countdown's are `Hud.words`, a `PlaceWords`) and lays them out on a change; `UiRoot.setup`
  moves `screen_frame` onto the layer (`Hud.adopt_frame`, first child of `frame`, so windows draw over it)
  and `UiRoot._apply` sizes it to the room (`Hud.fit_frame`). A window under 960x540 (as a
  headless test's 640x360 is) has the frame laid out at 960x540 and drawn scaled down
  by that fraction. `HudFrame.frames_line(room)` is the hero frames' true top in a room, and
  `UiRoot.frames_top()` the same in the window's coordinates: the button bar, the hero windows and the ticker
  stand on it. The `BossBarView` reads the guardian's `Combatant` each frame, its health and its fury
  (`rises`, which light its pips, and `harder()`, for the tip), and keeps the last health seen once the
  expedition lets the fight go. The guardian's own move being wound up is a `MoveCount` it holds: its name
  and the share of the wind-up gone by, read from the guardian's `pending_action` and `strike_tick`, and
  whether it landed (its `uses` went up) or was lost.
  Spec 062 adds the rest of what the HUD shows: `GoalsView` (rows of `GoalRow`) under the
  place panel, drawing what the `Goals` node decides; `StageList` at the right edge under the purse,
  drawing what `DepthLadder` (a plain `RefCounted` of risks, marks and the target) works out (a stage's risk is
  `StageRisk`'s, which the Map asks too: by the stage's level, or `StageGoals.guardian_level` until its guardian is
  beaten where that is the harder; during a journey there is no target to show, `shown_target()` 0); the
  `Ticker` above the hero frames, clear of the button bar, showing `Journal.ticker_text()`; the
  `DefeatNoteView`, which `DefeatNote` fills (up to three things to spend on, never an order; it lays it out only
  when what it says or its place changes) and
  `Hud.lift_tip` puts over every window (`UiWindows.over`: a press on it raises nothing under it); and
  `CatchUpBar` on `UiRoot.frame`. Windows draw over the goals and the stage list as over the world. A `Hud` built alone in a test keeps the frame as its own child at a scale of 640/960, so its
  pieces' global rects stay in world pixels. Their tooltips are one `UiTip` (`Hud.frame_tip`) that follows
  the mouse itself (`follows_mouse`) and treats a point on a window as nowhere; `UiRoot.setup` lifts it to
  the last child of `frame` (`Hud.lift_tip`), so it draws over the button bar and every window. Each
  piece stops a click on it, so none reaches the world under it. Effects aim at the pieces' places on the screen
  (`UiFormat.on_screen`, through the canvas layer's transform, never a camera's): coins at the purse's coin, resource
  icons at their counts, and XP motes at their hero's frame (`CombatEffects.frame_screen_targets`; with no
  HUD, at the hero's chest as before). After a stall (more than `World.STALL_TICKS` ticks in a frame) every
  piece snaps to the simulation's state.
- **A small HUD, and a screen that sits still** (spec 075). The `Hud` is the frame of the screen: it
  makes, lays out and advances its pieces and the shop, the map and the tally, and has at most 15
  public methods. What others shared from it lives apart: `UiFormat` (`game/ui/ui_format.gd`:
  `group_thousands`, `short_count`, `clock`, `duration`, `on_screen`) and `HudFrame` (`game/hud/hud_frame.gd`: the
  frame's sizes, `frames_line`, `STATE_WORDS` and the frame's tooltips). Nothing finds the `Hud` by
  its parent or looks it up: `Goals`, `Journal`, `AreaMapWindow` and `DefeatNote` are handed the
  pieces they reach in `setup` (the map asks for a target with its own `target_asked`). Each frame a
  view works out the values it shows and words, lays out or redraws only when they changed
  (`ShownValues`, `game/ui/shown_values.gd`); a label's text goes through `WindowText.set_text` and
  its colour through `WindowText.set_colour`, which set only a change and count it in
  `WindowText.changes` (spec 075's test watches an idle screen with it). A closed shop, map, tally or
  hero window words nothing and is brought up to date as it opens; a hero window refreshes only the
  tab showing, and its Hero tab's stats column builds the hero's `Combatant` only when a stat's
  inputs change.
  What a piece sees is what it shows, not the clock: `StageList` words its rows only when a value a
  row is made of changes (`worded` counts; the diamond's bob redraws the marker layer alone),
  `Goals` reads the simulation again on a change of what a goal is worded from, never on the tick
  alone (each frame takes a first look at plain fields, `_may_have_changed`; only when the tick or one
  a command can set has moved is all the rest seen, `readings` counting those; a countdown's bar is
  moved in place and its row told by `Goals.progressed`), `Journal` says
  `ticker_changed` only when the ticker's line or colour is another, and a closed `ShopWindow`
  sums its tag only when the simulation has stepped, and on the frame it closes (`counted`).
  A piece that lays itself out as a word changes asks `FrameInk.of(words, bold)` for a line's
  width (`game/ui/frame/frame_ink.gd`): measured once and kept, as `UiText.width` is a call a
  character; `PlacePanel` sizes its buttons only when a word on one changes.
  Spec 080 gives the frame's panels one base type, `FramePiece` (`game/ui/frame/frame_piece.gd`:
  `advance(delta)`, `catch_up()`, `add_tips(tips)`): `PlacePanel`, `Countdown`, `Purse`,
  `BossBarView`, `Ticker`, `GoalsView` and `StageList`, in `Hud.pieces`, added with `Hud.add_piece`
  (on the frame, in the list, tipped) and placed in `Hud._lay_out_frame`; `Hud` advances them every
  frame, catches them up after a stall and tips them once by walking the list. `HeroFrameView` is
  not one. An idle frame does no work: `Hud` lays the frame out only when the room changes or a
  piece's size or visibility does (`Hud.layouts` counts), words the status line and the road to
  stable only when what they are made from changes (`PlaceWords.worded`), `Goals` reads the goals again
  only then (`Goals.built` counts the goals made) and an open Talents tab words itself and reads
  its nodes' states only then (`HeroAbilitiesTab.worded`). "What they
  are made from" is never the simulation's tick: `PlaceWords._has_changed` sees a countdown by its whole
  real seconds and a rest by its whole percentage, as they are shown, so whatever `status_text`,
  `_road_parts` or `HudFrame.road_reason` starts to read is seen there too, or the words go stale.
  The road's fill does move with the tick, and is worked out apart (`PlaceWords._follow_road`), which also
  says whether a tick or a command came: in a frame without one the words' values are not looked at.
  One owner advances each thing that
  moves: `Hud.advance` refreshes its `CrossingVeil` last, and `UiRoot.advance` runs its `UiMoment`
  after the bar and then the `Milestones` `Main` gives it (`UiRoot.milestones`), so a banner they
  queue drops in on the next frame; none has a `_process` of its own.
- **Hero windows** (spec 060, `game/ui/windows/`): `HeroWindows`, made by `UiRoot.setup` and handed to the
  `Hud`, owns one `HeroWindow` per place in the line, registered as `hero_0` to `hero_3`, and one
  for the bench (spec 113, "Views that follow the party"). Every hero window, the bench's too, is
  as tall as the tallest needs, so lines line up across them, and three quarters of the room
  wide (spec 218, `HeroWindow.width_in`): `HeroWindows.place_defaults` hands each window the
  room's width as the room changes (`HeroWindow.set_width`, which builds its pages again once;
  `HeroWindow.layouts` counts), the Talents tab's columns a quarter each, the Hero page as wide,
  its stats column the left two fifths and its skills the right three (spec 219, `HeroPage`). Places go by what is open: an undragged place window
  takes, as it opens, the first free one of `HeroWindows._places`, worked out then from
  `UiRoot.window_area()` and the room: the first centred in the room's width with its top at the
  area's top (over the goals and the stage list), each after it `CASCADE.y` down and `CASCADE.x`
  right so every title shows, the group moved left as far as the last of those open needs to end
  in the room, the bench's window the cascade's next; as one opens or closes the undragged open
  ones move with the group. One open alone is as tall as its tallest tab, up to the whole area;
  with more open all are short enough that their cascade clears the foot, worked out only as one
  opens or closes and as the room changes, never per frame: a second, third or fourth open
  shortens every one, and as the count falls they grow back and those never dragged take the
  first places again. A window whose content is taller than it (a shortened one, or one open alone
  on a Talents page taller than the area, as at 960x540 with the ability summaries) scrolls it in
  `HeroWindow.scroll` (and the window is `HeroWindow.SCROLL_ROOM` wider), the Talents tab's
  `top_row` standing above it.
  A window lays itself out by hand in 13-pixel lines (`WindowText`),
  sorts its chrome at once (`settle`), refreshes only while open (`advance`, called every frame) and snaps
  its bars as it opens. `HeroPage` joins `HeroStatsTab`, `HeroSkillsTab`, the ability shortcuts
  (`hero_actions.gd`); given more height than they need (`HeroPage.fill`, from
  `HeroWindow._lay_out_scroll`) the columns run to the window's foot: the scene under the stats
  grows, and the shortcuts, standing straight under the skills, take the rest and grow to say what
  each ability does (`stretch`; one a row in a column wide and tall enough). The hero in the scene is
  a `HeroFigure` (spec 306, `game/ui/windows/hero_figure.gd`): a `CharacterSprite` of the window's own,
  made when first seen, standing where and as big as `HeroPortrait.full_picture` would
  (`SpriteBounds.box_of` is that picture's box), or a whole scale or more smaller where one of its
  class's moves would leave the scene (`HeroFigure.reach_of`, worked out once a class, sheet and
  hat on a copy, about 5 ms, as the figure is first put on). Its processing is off: only
  `HeroPage.refresh`, which runs while the window is open on Hero, moves it and its life, sparks and
  cloth. `HeroSkillsTab` is where a skill is chosen (spec 313): `HeroSkillRow`'s five slots, whose click
  calls `Simulation.set_skill` and pops the slot, over the one `Card` of the skill held and the line of
  those no hero going down holds. Pips under each slot and the card's bar and words show the party's rank and
  practice (spec 315, worded by `RankWords`), read from `Party.skills` and redrawn only when a practice changes. Nothing is told between windows: each reads the held skills at its
  own `refresh` and rewords on a change. `hero_actions.gd` tells which ability the mouse is over (`pointed`), and `HeroFigure.point`
  plays that ability's move with the lead, pace and grip `FightMoves` gives it in a fight.
  The scenery (`hero_landscape.gd`) is drawn on resize or reveal and shared with the heads in
  `HeroAbilitiesTab`. Shortcuts select that page and briefly mark a head. Only the tree handles
  learning. Hover paths follow the same prerequisite links the tree uses to paint its lines.
  The class's four abilities and their augments share that page with `TalentPoints` and the
  `ParagonCell` medallions. A node's picture is
  its ability's own (spec 063, below). The paragon medallions sit in a centred band under the
  columns (`HeroAbilitiesTab.base_height()` leaves them out; `TalentPoints.place_paragon`). A click
  on a medallion or a number key with Shift held asks `Training.spend_paragon` for
  `TalentPoints.AT_ONCE` points, one command and one `PARAGON_SPENT`; a double click on a node
  (`UiIcon.double_clicked`, after its `clicked`) is `HeroAbilitiesTab.learn_now`, no question. `HeroWindows.setup` is handed the world and connects its own `_on_sim_event` (to
  `World.listeners`, for the kinds it hears), which turns a
  recent `TALENT_TAKEN`, `PARAGON_SPENT` or `MICROSKILL_LEARNED` into a burst and a banner through
  `UiMoment` (a skill learned at camp has no banner, and its burst no sound); a `PARAGON_SPENT` also starts its cell's flash there, and nothing else hears it for the windows.
- **The Looks page** (spec 232, `HeroLooksPage`, `game/ui/windows/hero_looks_page.gd`; its words
  `HeroLooksWords`, which builds no node; what a row draws round its state, `HeroLooksMarks`). A hero window's third tab, `HeroWindow.looks_page`.
  Its figure (`HeroLooksPage.figure`) is a `CharacterSprite` the page owns, made the first time
  the page shows, at three UI pixels to a sheet pixel (`HeroLooksPage.SCALE`) with `HeroMaterial.scale_to` (and its extras'
  material by hand, as the cast demo does), dressed through `SpriteLook.colourway`; `World.cast`
  never knows it. A Deepglow figure stands at an absolute z over the world's darkness and its
  ribbon one under: on the page both are put back to the window's own drawing order (z 0,
  relative) and the ribbon made the figure's first child, so it still trails behind and a window
  in front covers them. Its processing is off while the page is not visible in the tree
  (`process_mode`), so a hidden page or a closed window costs nothing. What the class wears is
  `HeroLooks.colourway_of` (the window hands the page its looks); a row pointed at
  (`HeroLooksPage.try_on`) dresses the figure alone. A row is the page's inner class
  (`HeroLooksPage.Row`), and a click on it is `press(id)`: `Wardrobe.wear` or `take_off` for one
  owned; for one the wardrobe can sell (`Wardrobe.can_buy`; `short_by` says what a poor row
  lacks, and the buy itself asks the same), the first click arms it and a second within
  `ARM_SECONDS` asks `buy` then `wear`, applied in one step. The time running out, any other click
  (the page's `_input`, on only while a row is armed or saying what is missing), the page hiding
  and the window closing (`HeroWindow._on_open_changed`) disarm it. The headings and rows are a
  `ScrollContainer` (`HeroLooksPage.list`, scrolled by the wheel and a slim bar). Hero and Talents
  set the window's natural height. On Looks, `HeroWindow` passes the visible height to
  `HeroLooksPage.fit_height` so only the list scrolls, even in a short cascade. Rows outside the
  list are hidden and cannot respond to the pointer. An ability
  skin's row tried on has the figure play its ability's move once (`HeroFigure.play`, the Hero page's too) and shows its picture dyed in the
  skin's colours beside the caption (`HeroLooksPage.skin_picture`, made once a skin). `HeroWindows` hears
  `COSMETIC_BOUGHT` and hands it to every page; only the page that asked, on the tick before,
  bursts its row through `UiMoment`. Until the step that applies a buy, its row stays as asked
  and a click on it does nothing (`_buying`). The page words its rows only when a `ShownValues`
  changes (`worded`): the armed row, the worn id of each kind and, a row, one value (owned, or
  whether the gold holds the price the row keeps from its making), the hero asked for once. The
  window calls its `refresh` only while it is open on Looks (`refreshed`).
- **A window's choice and its words** (spec 197). The open tab of a hero window is a `UiChoice`
  (`game/ui/ui_choice.gd`), `HeroWindow.pages`, and the Tally's measure and span are two,
  `TallyWindow.measures` and `spans`: the tabs, the switch and the Q and E keys (`WindowKeys`) call
  `choose`, `next` and `previous`, which wrap, and the window shows the choice when its `picked`
  is heard (a second press of the open tab shows it again, at its top). What each window says is a
  class it holds that reads the simulation and the window and builds no node: `HeroWindow.readout`
  (`HeroReadout`: a line as shown, a bar's fraction, the header's colours, the health bar's and the
  portrait box's, what the hero is doing in words) and `TallyWindow.text` (`TallyText`: the lines
  shown, the side paths', the open hero's breakdown, a fighter's statuses, which the hero frames
  show, the fight in words). The window lays out what they answer; what measures the layout
  (`TallyWindow.bar_goal`, `bar_fraction` and `ability_name_width`) stays on it; what its rows are
  built from (a hero's row, an ability's line, the leader's crown, the scene while nothing is
  counted) is `TallyParts`' (`tally_parts.gd`). Each window is held
  to 17 public methods by the `harness` step (rows in `CAPS`).
- **What a frame piece shows, and where** (spec 199). What a hero's frame shows now is a class it
  holds, `HeroFrameView.shown` (`HeroFrameShown`, `game/ui/frame/hero_frame_shown.gd`): its bars as
  eased, whether its hero is low, hit, down or levelling, its icon and the colours its `_draw`
  paints. The view owns what eases, flashes and pulses and moves it on in `refresh`; the class
  reads it there, keeps no copy and builds no node, and the moments (`hit`, `level_up`,
  `step_level`, `pulse_tag`) stay the view's. The stage list holds two: `StageList.scroll`
  (`StageScroll`: the top row as drawn, eased in the list's `advance`, the top the player scrolled
  to, following the party, the five seconds back to it, a flashed row brought on show) and
  `StageList.layout` (`StageLayout`: a row's rectangle, a mark's, the arrow's and the row under a
  point). The stage list draws guardian keeps with the scrolling rungs, leaving the moving
  diamond on its own layer. `GoalRow` picks a glyph by goal kind. A hit, level or pointer moves
  only the portrait on its pennant, leaving the hero frame's hit area fixed.
  The layout asks the scroll, never the other way. `HeroFrameView` and `StageList` are
  each held to 17 public methods by the `harness` step (rows in `CAPS`).
- **Pictures and the moment** (spec 063, `game/ui/`): every ability, upgrade, paragon stat and microskill
  has a 16x16 picture, a part named for its id in one of `assets/sprites/ui/pictures_<group>.png`;
  `UiIcon.picture(id)` finds it, and no rule or data field names it. The shared sheets are listed in
  `UiIcon.SHEETS`; a class's four pictures stand in `pictures_<class>.png`, which `UiIcon.class_sheet` finds by
  the class's id. All are read at the first picture asked for, as the screen is built. `UiIcon` is the framed slot (owned,
  ready, locked, closed, choice; square or cut; a count; lit under the mouse; `clicked`), its pulse run by its
  owner's `advance`. `UiTip.attach_card` gives a control a card (`UiTip.Card`: picture, title, kind, body,
  stand) in place of a plain tip; a later `attach` replaces it, and a freed control is forgotten. `UiMoment` (`UiRoot.moment`, made by `UiRoot.setup` after the windows, so
  over them and under the tips and the defeat note) marks a gain: `burst(control)` pops the control by its
  `scale` about its middle (nothing in the layout moves; a container's sort resets its children's scale,
  so the moment puts the pop back on the container's `sort_children`) under a flash and a ring of sparks
  it draws itself; `announce(...)` queues a banner (at most three wait; the newest win) that shows from its
  next `advance` under the top band, no wider than the room between the middle and its `keep_clear`
  controls (`Main` gives it the goals and the stage list), its line two lines at most. `Main` gives it the world and the sound player: both take an optional `SimEvent`
  and start nothing for one that is not recent or while the world catches up, and a catch-up drops what
  waits and what runs. Which gains get one is for specs 064 and 065. `PictureSpecimen`
  (`game/ui/picture_specimen.tscn`) shows every picture in every state.
- **Chat bubbles** (spec 105, `game/ui/speech_bubbles.gd`, `speech_bubble.gd`): a line a character
  says goes through `World.say(speaker, text, seconds)` (a listener uses `World.say_for(event, …)`,
  which asks `may_animate`). The speaker is a hero or monster id (the bubble sits on the top of its
  sprite at rest, `SpriteBounds.body_rect`, and goes when the world frees that sprite) or a
  `Callable` returning a point in the world. `UiRoot.setup` makes `UiRoot.bubbles` right after the
  frame of the screen, so it draws over that and under the bar, every window, the moment and the tips,
  and takes no mouse; `Main` hands it to `World.bubbles` (null in a world with no UI layer: `say`
  does nothing). `World.sync` moves it on last, after the camera: each bubble's point goes through
  the world's canvas transform to the 640x360 view and `UiRoot.view_to_ui` to the layer, the panel
  slid sideways to stay in the room while the tail (a child control) keeps under the speaker, and a
  later bubble lifted clear of an earlier one. A speaker has one bubble; at most 8 nodes, reused, the
  oldest first. A line is measured and wrapped once (160 UI pixels, 3 lines; with `two_lines`,
  the camp's bubbles, whole on two of any width) and the panel drawn
  again only then: a frame only moves nodes. A bubble pops in by its `scale` and blinks out, as
  `FxText` does. A catch-up and a change of stage or area clear them all.
- **Shop cards** (spec 065): each `ShopRow` draws its picture at twice native size on the control
  that bursts; the rank is written once, in `rank / most`, where a bought rank rolls
  (`ShopRow._draw_roll`). Its buy button, a `PriceButton`, draws the gold coin
  (`HeroLooksMarks.coin_picture`) and the gold on its first line and, under it, a `PricePart` for each
  resource that will be paid: its icon and the amount. While a swap pays for what is short those are
  what `Upgrades.payment` takes, not what is asked; the row works that out again only when the purse, the
  price or the swap's rate has moved (`ShopRow._work_out_swap`). A price that cannot be paid shows each
  resource asked, `3/8` for one lacking. `PriceButton.show_parts` lays them out once, when what they
  read has changed: one line, or two to a line when they are too long for it, the button growing from
  28 to 38 or 46 pixels in the row's 48. What the row says, its parts and its gold are
  compared apart, so gold coming in moves only the bar. From 1,000 a part is told in thousands, what is asked rounded up and what is held down. The row's
  second line never changes with what is held; the card says the trade or what is missing, whole
  (`PriceWords`). `ShopPips` groups ranks in fives. The row shows
  what the upgrade gives now and next, its stat named by `UpgradeDef.gives` (a view hint no rule reads). The simulation's `UPGRADE_BOUGHT` does not say who bought, so `ShopWindow`
  remembers each ask of the player's with its tick: a purchase heard on the tick after its ask is the
  player's (it bursts through `Main`'s `ShopWindow.moment`), any other auto-buy's. Only a fresh purchase
  flashes, bursts or announces; every fifth rank and the top one get a banner. `UiTip.card_for` reads
  the card a control was given.
- **The Camp window's tabs** (spec 114; the Buildings tab, spec 225; the Pets tab, spec 241; the
  big window, spec 251; the Works tab, spec 256): `ShopWindow` is `ShopWindow.WIDE` (792) UI pixels
  across and `BAR_ROOM` (6) more, which every tab's scroll keeps for its bar (`SCROLL_MODE_RESERVE`), so the
  window is the same on every tab. It opens on the last of its tabs shown; opened with no tab asked for
  (`set_page` while it is closed asks), it turns from a shelf with every row mastered to the next tab that sells
  something (`_leave_finished`). `CampTabs.dim` draws a tab faint until something on it opens (`ShopWindow._dim_shut`,
  which stops asking about a tab once it has). On top stands the camp (`campsite`, a `CampScene`, below), then the
  underlined tabs (`CampTabs`: the buttons, each with its picture from `CampIcons`, their tags, and at the row's
  right end the round's button, `CampRoundButton`). The Upgrades and Buildings tabs (`upgrades_scroll`, `colony_scroll`) each hold a
  `ShopShelf`: the rows in two columns of `ShopRow.WIDTH` with `COLUMN_GAP` between, down the left column
  first, those for sale in shop order, then the mastered ones, each short (`ShopRow.is_short`). It breaks the
  list where the taller column is shortest, and stands the rows again
  (`ShopShelf.stand`) only as the tab is shown (`ShopWindow._come_into_view`): one mastered while it shows stays whole
  where it is, so no row for sale slides under a pointer still clicking. `ShopShelf.rows` keeps
  shop order, so a number key buys the row it is printed on wherever that stands. Only the shelf that shows is brought up to date each
  frame; the other's rows run their glints on, and are right in the frame they come into view.
  Under either shelf stands one foot, outside what
  scrolls, the `AutoBuySwitch` and its sentence. `ShopWindow._fit` sizes everything: the scene is
  as tall as the room under the window's default place leaves once the tab row, `ROWS_SHOWN` rows,
  the foot and the Works tab's row of tiles (`STRIP_TALL`) have theirs, between `CampScene.LEAST_TALL` and `MOST_TALL`; every tab takes the room
  under it down to `HudFrame.FRAME_GAP` above the button bar where the window stands now (never
  under one row) and scrolls past it, so the window keeps its height from tab to tab, and a Camp
  cascaded under a hero window shortens its tab, never its scene. It fits again as it opens, as it
  is moved or the room changes (`WindowContent._follow_room`), on a change of tab and as the cards
  change. Its default place is `WindowBook.top_right`; it may cover the goals, the stage list, the
  map and the tally. Number keys and `buy_row` buy from the shelf showing. The Heroes, Pets and
  Works tabs are given their width once, by `setup`.
  The Heroes tab (`RosterTab`) is four `RosterRow`s (`game/ui/windows/camp/`), one for each role in the
  roles' order, that change neither place nor height. A row stands the card of the hero going down
  (`going`), under the role's name, and beside it one for each other of its role at camp or found
  (`beside`), in the order the game lists its classes as the tab comes into view (`stand_as_listed`).
  While it shows, a card keeps its place: the two of a swap trade theirs and a class found takes the next
  free one. After the last, one line says how many are not found and never who (`hidden_label`). The places
  are as wide in every row (`place_wide`), by how many there are of the fullest role, in play or in this colony
  already: two of 323 pixels, three of 214 once a role has three others. So a new class needs nothing here (what
  it takes: `docs/standards.md`, "Hero class"). After `At Camp` stands how many of `Gathering.PACKS` are taken
  (`packs_label`), once more heroes are at camp than there are packs.
  Every card is `RosterCard.TALL` whatever it holds, so the four rows take 193 of the small room's 196
  pixels in every state; what a taller page has to spare, `_spread` shares among the gaps.
  Cards tint the landscape behind the portrait and show a recruit's artifact and arrival level; a
  recruit's price is its button (`RosterCard.recruit_button`, a `PriceButton`). The card going down has a
  band of its class's colour and no button; one at camp has the frame's tag (`RosterCard.points_tag`) and
  `Swap` only while its hero can go down now. `RosterTab` hears the world's events itself and has the rows
  make their cards again the moment the colony changes (`RosterRow.follow`: `ARTIFACT_FOUND`,
  `HERO_RECRUITED`, `HERO_FIELDED`), open or not, so a burst lands on the new card in the frame it
  is heard in; they word them only while the tab shows, and only when what they show changed. Its
  commands are `Roster.recruit` and `Roster.swap`; a picture opens `HeroWindows.open_hero`
  (`UiRoot.setup` hands it `hero_windows`, and `ShopWindow.moment` hands it the moment). The tag on
  the Camp button is the sum of `waiting_on(page)` over the tabs (specs 259 and 285): the ranks of
  each shelf that can be paid for, `RosterTab.recruitable()`, `PetsTab.unseen()`, the board's, the trader's, `heroes_waiting()` (`Gathering.waiting()`) and
  `works_waiting()` (the works that wait). `CampWaits` (`ShopWindow.waits`) counts those and the
  board's. `CampWaits.work_waits` alone says whether a work waits, for the count and for its tile
  (`CampReadings`), so a tile is gold exactly when it is counted: a workshop that can be built, or is `idle` and
  `can_queue` while something takes its product (`MaterialRules.has_use`), a draught to pour, a great work that `can_raise`. Nothing they
  read moves but in a step, so `CampWaits.refresh`, called every frame, counts all three when
  `Simulation.tick` is not the one it last counted at, whatever events were told, and asks nothing on
  any other frame. The closed window's tag is summed on the same fact, and on the frame the window closes
  (pets and the trader are seen while it is open). While the Camp is open `CampTabs` (`tabs`) shows each
  tab's own count on a `UiBadge` at its button's top right, but for the tab showing. The fourth page, `Pets`, is a `PetsTab` in `pets_scroll` (below, "Pets at
  Camp"); the fifth, `Works`, a `WorksTab` in `works_scroll` (below, "The Works tab").
- **The living camp** (spec 251, `game/ui/windows/camp/`): `CampScene` is the Camp window's scene,
  view only. Everything in it stands at a spot of `CampSpots.SPOTS` (sprite pixels right of the
  fire, which stands in the scene's middle at pan 0, on the ground line; a new thing of the camp adds its spot there), on a grid of
  `CampScene.SCALE` UI pixels to a sprite pixel, the ground line `GROUND_RISE` over the scene's foot
  so a taller scene shows more sky. Its own `_draw` paints the backdrop (`CampBackdrop.paint`: the
  dusk sky in bands of `UiColours` names, the stars, the ridge, the cliff with the mouth, the ground
  and the fire's pool), recorded in `painted` for tests, and runs only when its size changes. The
  tents, bedrolls, logs and flame are `Sprite2D`s of the game's sheets. `refresh` seats
  `Party.bench`, up to `SEATS` (nine), at `SEAT_SPOTS` when the bench or what one of them wears
  (`World.looks`) changes: the first four at the fire, the others about the camp in the order of their
  distance from it, each facing what `CampSpots.FACES` says it stands by. They are drawn from the fire
  outward (`_outward`), so what a hero trails further than its place is wide, a ribbon or a tail, passes
  behind whoever stands there, as in the world. Each is a `CharacterSprite`
  made for a window (`WindowFigure`), with a name `Label` under it (of two seats within `NAME_ROOM` the
  outer one's on the second line, so neighbours never meet) and a box `Control` over it that tips and
  says `hero_picked` (the window shows the Heroes tab). The figures' `process_mode` is disabled: only
  `CampScene.advance`, which `ShopWindow.advance` calls only while the window is open, moves them (at
  `CALM` of the delta, their `HeroLife`, `HeroSparks` and `HeroCloth` too) and the flame
  (`AmbienceLevel.FLAME_RATE`). A figure whose seat is more than `OUT_OF_VIEW` out of view is hidden and
  not moved (`_show_seen`, on a placing), so nine at camp cost what the most in one view do. A closed
  Camp advances and draws nothing; an open, quiet one paints no backdrop.
- **The scene's pieces** (`game/ui/windows/camp/camp_piece.gd`): whatever else stands or speaks in it (the
  upgrades' things, the workshops, the great works, the trophies, the board, the trader, the bars, the pets,
  the tales, the talk) is a class that extends `CampPiece`. `CampScene.setup` makes each in the order they are
  drawn (`_stand`) and keeps them in `pieces`; the scene then calls the same hooks on all: `refresh` and
  `advance` a frame, `place` on a pan, `opened` as the Camp opens and `add_tips` once, from the front of the
  scene to its back, as the box given its tip first answers where two are. A piece has no size and takes no
  click; what it makes with its base does: a `sprite` pivoted at its spot, a box for the mouse (`_box`, whose
  click the scene's pan hears first), `ink_of`, and a `CampSwells` for what grows a moment. Hidden, it ends
  what lasts only a moment (`stop`), so nothing cut off by closing plays its rest later.
- **Upgrades as things** (spec 252, `game/ui/windows/camp/camp_things.gd`): `CampScene.things`, a
  `CampThings`, is the first piece, so every thing stands behind the tents, the fire and
  the figures. It holds a `Sprite2D` per upgrade
  (`things`, the palisade `colony_rampart` first, behind the rest) at `CampSpots`'
  `thing_<upgrade id>`, its texture a part `<id>_1` to `_3` of `props/camp_things.png` chosen by
  `CampRank.look_of(rank, max_rank)`, hidden at rank 0, and a box `Control` over each look's opaque pixels
  (`rect_of`) that tips the upgrade's name and rank and says `thing_picked` (`ShopWindow` shows the
  row's tab and scrolls to it, deferred, as the tab was hidden). `refresh`, from the scene's, sets a
  texture only when a rank changed the look (`textured` counts them); `advance`, from the scene's,
  runs only swells. `ShopWindow._on_sim_event` calls `swell` for a purchase it hears fresh while
  open: the new look at once, then the scale to `CampSwells.MOST` and back over `SECONDS`, about the
  foot (its times are a fixed array: nothing is allocated a frame). No thing's rectangle meets a seat's footprint, the fire, a tent's door (`CampThings.DOOR`)
  or the rooms kept about `kiln` and `beacon`.
- **The workshops and their keepers** (specs 261 and 272, `game/ui/windows/camp/camp_workshop.gd`):
  each workshop that stands in the camp is a `CampWorkshop` in `CampScene.workshops` (by id, in
  `Content.workshop_ids` order; `CampScene.kiln` is the kiln's), after the things and under the
  tents, the fire and the figures. What differs
  between workshops is its row of `CampWorkshop.row_of`: its sheet and the parts on it (the looks
  `<id>_1` to `_4`, the lit part, four rising frames, three marks), `rise_drop` by look, the
  `mouth` a puff grows about, the room it keeps, its keeper's sheet, level, step and tip words, and
  its spot; a new workshop is a sheet, a keeper and a row;
  the ids are `CampWorkshop.KILN` and `APOTHECARY`. Its sprites (`body`, the `finish` marks, the lit `door`, the rising `smoke` and a `puff`)
  are children of one `Node2D` at its spot, at the scene's scale, each a part drawn on one canvas
  pivoted at the spot: the kiln's `props/camp_kiln.png` (48x40, its smoke drawn on look 4's
  chimney and moved down to the others' by `rise_drop`), the apothecary's
  `props/camp_apothecary.png` (56x44 at `apothecary`: a cauldron whose mouth
  is at one place in every look, its `glow`, green `bubbles_0` to `_3`, and `stains`, `sign` and
  `gilt`). `refresh` shows what changed of the level, the work (`Works.held > 0`) and
  `Works.finish`; from the keeper's level it makes the keeper, a `CharacterSprite` of
  `keepers/<keeper>.png` (the potter, the herbalist: the heroes' rig, but no class: no life, rim or
  material), facing the work, its `process_mode` disabled. `advance`, from the scene's, runs the
  rising frames at `RISE_RATE`, the keeper at `CampScene.CALM` (`play_attack` every `WORK_EVERY`
  seconds while a batch is made), the swell and the puff; an idle one sets nothing. `ShopWindow`'s
  listener hears `WORKSHOP_BUILT` and `BATCH_FIRED` too and hands them to every workshop's `hear`
  while open, which keeps its own and asks `World.may_animate`. Two boxes tip the workshop's level and
  state (`WorkshopPanel.state_text`) and the keeper's batch time, and say `picked`, which shows the
  Works tab on that workshop (`ShopWindow.show_work`). As the tab comes up, and as a tile of its row says
  `WorksTab.tile_chose`, `ShopWindow` brings the work into view, the apothecary for the draughts
  (`CampScene.show_spot`, which keeps a workshop's whole room inside the view, `CampWorkshop.half_of`).
- **The great works at camp** (specs 258, 281). `CampGreatWork` (`game/ui/windows/camp/camp_great_work.gd`)
  is what a great work standing in the scene is made of: its sheet (`SHEETS`, by id, a `plot` and a
  `stage_N` a stage, which the Works tab's panel draws too), the look of its stage, its box, tip, swell
  and banner. A new one is a row of `SHEETS`, a spot of `CampSpots` named for its id, and a class of it
  in `CampScene.great_works` that overrides only what it moves (`_make_under`, `_make_over`, `_staged`,
  `_live`). `CampTree`'s fireflies and petals are placed by the time alone and drawn on one node.
- **The Beacon at camp** (`camp_beacon.gd`): `CampScene.beacon`, a
  `CampBeacon`, is the scene's child after the workshops and under the tents, the fire and the
  figures, so its `beam` is over the sky (the scene's own `_draw`) and under them. Its `beam`, then
  its `body`, are children of one `Node2D` at `CampSpots`' `beacon`, each a part of
  `props/camp_beacon.png` on one 64x45 canvas pivoted at the spot: `plot` once the kiln is built,
  `stage_1` to `_4` by `Works.stage`, the looks inside the 40 pixels kept for it and the last
  reaching the scene's least height; the beam's four frames (`BEAM_RATE`, two a second) carry the
  lamp's glow and reach past that room. `refresh` shows only a change of the kiln being built or
  the stage; `advance` turns the beam at stage 4 and runs a swell, and nothing else, so a resting
  Beacon below stage 4 sets nothing. `ShopWindow`'s listener hears `GREAT_WORK_RAISED` too
  (`_raised`): fresh and open, `CampGreatWork.announce`: `swell` (which refreshes first) and a banner through
  `moment.announce_picture` with the new look, the stage's name and its line. On the Works tab the
  Beacon can be shown once the kiln is built, its panel a `GreatWorkPanel` (below, "The
  Works tab"); clicked in the scene it shows the tab on the Beacon.
- **A camp with room** (spec 265, `game/ui/windows/camp/camp_pan.gd`): the camp reaches
  `CampScene.reach` sprite pixels right of the fire (`CampSpots.REACH`, past the Elder Tree;
  whatever stands further right raises it), the cliff its left
  end. The upgrades' things, the heroes at the fire and the trader are in the view it opens on; the
  workshops, the great works, the trophies, the board and the places by them are looked along to.
  `CampScene.pan` is where the view's middle stands right of the fire, a whole sprite pixel
  from 0 to `pan_room()`; `place_of` subtracts it, so everything that stands asks `place_of` and is
  placed again (`_panned`: the scene's `_place_all(false)`, which moves the names without wording
  them, then each piece's `place`, the arrows, one `queue_redraw`) only on a frame `CampScene.advance` moved the pan; `placings` counts them. A
  placing reads only what was kept as a look or a word was set (each thing's and look's inked
  rect, each name's offset, the seats' spot names, each box's pick Callable, bound once), so a pan
  words nothing (`wordings`) and copies no image (`CampWorkshop.measured`, `CampBeacon.measured`). What pans is `CampScene.looking`, a `CampPan`: the wheel and the
  two quiet `pan_arrows` ease the goal over `EASE_SECONDS`, a drag sets it for the next `advance`.
  Every box of the scene that answers a click hands its events to `CampPan.hear` with what a
  click does: with no room a press picks at once, as before; with room a press and release
  within `DRAG_FROM` picks, a further one drags, and the scene itself takes the mouse
  (`MOUSE_FILTER_STOP`, only while there is room). The backdrop (`CampBackdrop.paint`, given the
  pan) moves the ground, the cliff, the mouth and the pool with it, the ridge at `RIDGE_DEPTH`
  and the sky and stars not at all, and notes where each of `CampBackdrop.LAYERS` begins in
  `painted` (`painted_from`); at pan 0 it paints what a camp as wide as its view did.
  `ShopWindow.advance` calls `look_from_start` on the first advance the window is open, so the camp
  opens at the fire even reopened while its close still eases out. A motion heard with the left button
  up forgets a press whose release went elsewhere.
  What a tab builds is in view as it is built, since the works stand out of the view the camp opens on:
  `ShopWindow._look_along` looks to the work chosen on the Works tab (once one can be built), or for a shelf
  back to the fire, and is called where a tab comes up, whatever brought it up: in `set_page`, and in that first
  advance for the tab the window opens on. The other tabs leave the pan as it is. `CampPan.show_spot` moves
  nothing for a spot well in view, and stops an ease under way there: so of two looks asked for in one frame the
  last one counts, and a thing clicked where it stands never slides away.
- **Gathering on screen** (spec 254): a bench card's `trip_button` (`RosterCard.show_trip`) reads
  `Gather`, `Call home` or `Collect` from `Gathering.state_of`; `RosterRow` words it with the rest
  (its `ShownValues` see the state, the real minutes left, `Gathering.called_haul`, the haul
  back and why nobody more can go, `_why_not`, so a running trip rewords about once a minute). The tip of
  `Call home`, and of a `Gather` dull while no pack is free, is the one `show_trip` was given
  (`RosterCard.trip_tip`). What a hero called home would bring is the
  simulation's: `Gathering.called_haul` counts the next step's tick, as the step takes it before
  the command, and shares `Gathering._cut` with the command itself. `Gather` opens
  `RosterTab.trip_panel` (a `TripPanel`, `game/ui/windows/camp/`), whose `sent` signal the tab turns
  into `Gathering.send`; `Esc` (`ShopWindow._input`), `Cancel`, `Send` and leaving the tab close it. While
  it is open the three other rows are hidden (every way of closing goes through `RosterTab.close_panel`,
  which shows them again), so the row and the panel fit the small room. `refresh` closes it when its hero
  can no longer go, as the round's `Send again` sends without the tab and may take the last pack, and leaves it open
  for whatever else the colony does. Every ask
  goes through `RosterTab._first_ask`, so a button pressed twice in a tick asks once. `TripPanel`'s
  statics word a trip for both views (`seconds_left` through `GamePace.real_of_ticks`,
  `haul_text`). `CampScene` sees each seated hero's trip
  state with what seats the bench: a seat whose hero is out keeps its id in `seated` and its box but
  has a null in `figures` and a `CampMark` pennant in `pennants`; one back has its figure and a
  `CampMark` sack in `sacks`. A seat is made again alone when its hero's looks or trip state change
  (`_seat_seen`, one `ShownValues` a seat), so the other figures keep their phase; a change of who
  is benched makes every seat again. The words under a seat (haul or name, none under a pennant) are
  `_word_name`'s, worked out again only when a trip's state or haul changes; the time left is the tip's.
- **Tales told** (spec 267). `TripTale` (`game/ui/windows/camp/`) is the one place a trip's knack,
  chance, find and tale are worded: `told` fills a tale's `{hero}` with `who` (`the Tinker`, a
  capital where a sentence starts) for the card, the bubble, the tips, the journal and the away
  report alike. `TripPanel` stars the knack area's button (an overridden `normal` stylebox moves its
  icon and words `STAR_ROOM` in; the star is painted from the button's `draw` signal and recorded
  in `star_drawn`), says the knack in that button's tip, opens on that area, and ends each trip's row
  with `TripTale.chance_text`. `RosterRow` words a card back with `back_text` and its Collect's tip with
  `collect_tip`, seeing the find and tale among what it is made from, and `RosterTab` bursts the card on a
  fresh `TRIP_FIND`. `CampTales`, a child of `CampScene` over the figures, keeps one `SpeechBubble` (the
  world's own, used without `SpeechBubbles`): `refresh` queues each seated hero back with a tale not
  heard since `opened` (from `look_from_start`), `advance` shows one at a time for 5 s, the first in view
  of those waiting (a tale is told once: out of view it waits, and none begins while the camp is looked
  along, `CampPan.is_moving`, or in an advance of no time, as whatever opens the Camp may look elsewhere in
  the same frame), and stands it at its seat's `place_of`, so it pans and clips with the scene, hidden while the seat is
  out of view (`in_view`, `CampTalk`'s too); with no bubble it does nothing. The
  simulation forgets a trip's tale and find as it gives them, so the `Journal` keeps each hero's
  (`_backs`) from `TRIP_ENDED`, and from the bench as it is set up, and writes one gold line on
  `TRIP_COLLECTED`; a fresh `TRIP_FIND` of gold makes its parent `Hud`'s purse glint
  (`Purse.landed`). `AwayReplay` notes each find in `AwayReport.finds` as its trip ends, and
  `AwayStory` tells up to three after the count of heroes back.
  `CampTalk`, the scene's child over `CampTales`, keeps a second `SpeechBubble` for the heroes'
  talk: a `RandomNumberGenerator` of its own (seeded from a constant and the tick the scene was
  made on) draws a gap of 14 to 22 s from one line's start to the next, a hero standing in view
  and a `CampTalkDef` that fits its class and what `_true_now` finds (asked only as a line is
  chosen), two in three of a `when` other than `ANY` while one fits, never the id said last; a
  reply comes 1 s after its line clears, over another seat in view. A tale showing hushes it, and it waits
  6 s after the tale; `opened` holds it 4 s. Between lines `advance` only counts down. `CampPets`
  stands a `PetFigure` (z reset to the scene's order) for each pet found and not fielded at
  `pet_0` to `pet_2`, made again when which pets are at camp changes, advanced at `CALM`; its boxes
  say `picked`, which `ShopWindow` turns into the Pets tab. `CampTrophies` stands a part of
  `camp_trophies.png` per area at `trophy_0` to `trophy_3` once `AreaTravel.is_beaten`, and swells
  one beaten while the Camp is open (no listener: `refresh` sees the change; the first refresh after
  `opened` does not swell).
  `ShopWindow.strip` (`CampStrip`) is the Works tab's own row: a `CampTile` a work, the chosen one's lit.
  From outside, the Camp is asked for a thing by one call, `ShopWindow.show_thing(id)`: a work's id, or `CampReadings`'
  `GATHERING` (looked along to the first hero back), `BOARD` or `TRADER`. `Hud` makes it, with the Camp open, for a
  click on the frame's watch or on a row of the away report. An id means one thing: a great work's opens that great work.
  `CampRoundButton` (`CampTabs.round_button`) shows `CampRound`; only its `button` hides, while it would do nothing, in a
  holder always laid out, so the row holds still. `CampRound` notes a trip as it is collected (the simulation
  forgets it) so its hero can be sent there again, those noted last first and no more than there are packs free;
  `RosterTab.trips` is the same one. Every share
  comes from `CampProgress`. On the watch the great works share a tile
  (`CampReadings.GREAT_WORK`); `CampReadings.spoken_of` says which one it speaks of, and a click asks for that one. In the scene
  `CampBars` stands the bars, wordless, at the feet of what they measure, and `CampRankPlate` shows `CampRank`, worked out four times a second at most. `CampRank` is the sim's (`sim/party/`): the `Simulation` counts the camp every ten seconds of game time and on loading a save, and hands what the rank gives to `Upgrades.standing`, a factor of its own in `xp_of`. No save holds it. `CampLight`, the scene's first child, is its light: `refresh` lists a `Light` for each thing that burns now, and two shaders share them (`camp_light.gdshaderinc`): `camp_glow` adds the pools and the Beacon's beam over the backdrop, `camp_rim`, worn by everything built (`wear`), lights the edges that face them. The shaders are told at each flicker (seven a second), when the camp is looked along and when the window moves; `WorkPicture` wears the same rim over a pool of its own.
  What a tile says is worded by `CampReadings`, for the row and for `Hud.camp_watch` (`CampWatch`),
  the frame's plate of what runs, which looks at nothing while it is hidden. A tile whose words
  (`CampTile.needed_width`) need more than half its width has a line to itself.
  `CampBoard` stands `camp_board.png` at `board` once
  `Requests.is_open`, a paper part a posted place (`paper_N`, or `done_N` once done), seen in
  `refresh` through a `ShownValues`; a `REQUEST_POSTED` that `ShopWindow`'s listener hands it while
  open flutters its paper; its box's tip is a card (the requests going in the kind line, the done
  ones in the gold stand line) and says `picked`, which shows the Requests tab.
- **Before it is built.** `CampStrip` shows a workshop's `CampTile` from the first, `Closed` until its area opens, and any
  other once it is not `locked`; the round's button shows only while there is something to collect or someone to send again. A closed workshop's panel, the shut board and the
  trader's part each hold a `ComingCard` (a `WorkPicture`, a name, a sentence), made once and only shown or hidden.
- **The Camp among the goals.** `CampGoal` picks the one thing to build next from every `Works` price and
  hands `Goals` a `Kind.CAMP` goal: payable (no bar) after the depth, else last with its share held. What can be
  paid for comes first, then a workshop not built, then a great work not begun, then the largest share.
  `CampGoal.reading` is what `Goals` watches, a hundredth of the price at a time. `CampWatch` leaves out a
  tile that would only repeat it. A new workshop or great work is in it by being in `data/`.
- **The Requests tab** (specs 273, 287) is one scroll (`requests_scroll`) of the `BoardTab`, a hairline and the
  `TraderTab` (below, "The trader"), which hides itself until a great work is `GreatWorkPanel.seen`. Under `ShopWindow.ASKED_ROOM` pixels of height, while the trader is here,
  the notes are `brief`: they leave out who asks. The board (`game/ui/windows/board_tab.gd`, `game/ui/windows/board/`) is a
  `BoardTab` of three `BoardNote`s, worded only on one of the board's four events (heard through
  `ShopWindow`'s one listener and `BoardTab.hear`), the tab shown (`BoardTab.shown`), or a change in
  a place's request, progress, the area the party is in (a note for another area says where the party is in place of
  its story: `RequestWords.line`), the open areas' safe stages, its area's mastery or empty minute, which `refresh` reads at most every `READ_EVERY`
  (0.1 s) while the tab shows; `gold_at` is called only as a note is
  worded. Every wording of a request is `RequestWords` (the note, the camp's board, the journal's
  `REQUEST_DONE` and `REQUEST_PAID` lines); what a note pays is drawn, as a price's parts are
  (`BoardNote.pay_gold`, `pay_count` and their pictures). The room a taller neighbour leaves in a note goes
  above its bar, so the bars and the pay of a row stand level. A material's icon is a part of `camp_board.png` named for
  it, cut to its ink once (`BoardNote.material_icon`). A fresh `REQUEST_PAID` bursts its note through
  `UiMoment` and floats the gold from it; the journal glints the purse. `ShopWindow.board_waiting`
  (`Requests.waiting`) joins the Camp button's count and the Requests tab's marker; `AwayReplay` counts
  `REQUEST_DONE` into `AwayReport.requests_done`, which `AwayStory` tells in gold after the works.
- **Milestones** (spec 066, `game/ui/frame/milestones.gd`): `Main` makes a `Milestones` node that hears
  every event of the world's (`World.listeners`) and marks the run's biggest events through `UiMoment`: a guardian slain
  gets a banner with the guardian's sprite (`Milestones.guardian_picture`, every part of its sheet
  drawn into one texture cut to what is drawn; `UiMoment.announce_picture` takes a `Texture2D` where
  `announce` takes a picture id, and shows it at a whole multiple of its size, `picture_size`, the
  banner growing to hold a sprite larger than the 48 pixel place), held until the next `advance` so that the areas opened on the same tick go
  on it rather than on a banner of their own; a level bursts the hero's frame and steps its level
  number up (`HeroFrameView.step_level`), a talent point pulses its tag (`pulse_tag`), a stage
  further than the safe one it knows bursts and steps `Safe N` (`PlacePanel.step_safe`, run on by
  `PlacePanel.run_step` from `Milestones.advance`, before the world syncs; the HUD gives it no time). All ask `UiMoment.may_start` first
  and are cleared when the world catches up (the hero frames by the HUD's own snap on a stall). Each
  of these events has its own sound, so every burst and banner here passes `quiet` (the last
  argument of `burst` and `announce_picture`) and the moment plays none. A pet found (spec 241)
  is the exception: its banner (`UiMoment.announce` with the pet's id, whose picture `UiIcon`
  finds) plays the grand banner's sound, as a find has none of its own.

## Time

The sim advances only when something calls its step function, one fixed tick at a time. It never asks what
time it is.

The driver in `game/` measures real elapsed time (not rendered frames) and steps the sim as many ticks as have
passed. That one design gives three things the game needs:

- **Background running:** the tick count depends on the clock, so a throttled or hidden window loses no time.
  The driver holds an unfocused window to 10 frames a second; it is made after the catch-up bar, so `Main` tells it
  of a focus lost before (`starts_in_background`).
- **Offline catch-up:** time missed while closed or asleep is more ticks to step (or to estimate, past a cap).
- **Fast tests:** a test steps ten minutes of play in a loop, with no waiting.

**One pace (spec 200).** The game has no speed to choose. `GamePace.RATE` (`game/game_pace.gd`) is the
one number that says how fast game time runs: 1.5 seconds of game time in a second of real time, so 15 ticks
a second and 54,000 an hour. Nothing else under `game/` holds that number or names a speed (the `harness`
step checks both). Three things ask it:

- **The driver.** `SimDriver.advance` adds the real time times the pace to the game time it owes (a float, so
  no part of a microsecond is lost) and steps a tick for each `Simulation.TICK_USEC` of it, at most 50 a
  frame. An hour of frames, even or uneven, is 54,000 ticks to the tick.
- **Time away.** `AwayReplay` replays `GamePace.ticks_in(seconds)` ticks for the real seconds away (at most
  `Simulation.away_cap_seconds()` of them: 8 hours and 2 a rank of Provisions): open or closed, an hour is the same 54,000 ticks. The report
  says the real time, and the gold earned (`GOLD_GAINED`), whatever auto-buy spent of it.
- **What plays along with the simulation.** `World.sync` moves sprites and bolts by `delta * GamePace.RATE`
  (game time), and so do the class drawers' acts and sparks, a monster's own clocks, the wipe's story and
  a wanderer's walk; a move's lead is the real time its ticks last (`GamePace.real_of_ticks`) and its
  recovery is shortened by the pace. `World.ANIMATE_TICKS` and `STALL_TICKS` are half a game second of
  ticks times the pace, rounded up (8). What does not follow the simulation (idle sway, cloth, sparks, the
  UI's own motion) plays in real time.

**A time on screen is by the wall clock.** The simulation and `data/` count game seconds; whatever words a
time for the player turns it through `GamePace` first: `GamePace.real(game_seconds)`,
`GamePace.real_of_ticks(ticks)` and, for a rate, `GamePace.a_second(a_game_second)`. So the countdown
(`Hud._stable_parts`, the goal's "in m:ss"), `Journal.clock`, the Tally's fight length and session, a
status's seconds left (`StatusIcons.describe`), a journey's (`AreaMapRow.journey_seconds`, the map's "On the
way"), an action's "N s cooldown" (`HeroAbilitiesTab.kind_text`), the strikes a second on the stats tab and the
F3 clock all read as a watch would. A sentence written in `data/` (an augment's "for five seconds") is not
turned: it is in game seconds, like the rules it tells of.

## Randomness

Every roll comes from a `SimRng` (`sim/sim_rng.gd`), a seeded stream. A draw by weight is its `weighted(weights)`,
which takes one number and answers the index drawn (requests, trades, finds and encounters). Systems take
their own stream with `fork("label")`, so adding a roll to loot never changes what combat rolls. The same seed
and the same commands give the same run; a test asserts it.

## Content

Classes, talents, items, monsters and gates are custom resource classes with typed `@export` fields, stored as text
`.tres` files under `data/`. Adding content means adding a file, not code. Each content class extends
`ContentDef` (`sim/defs/content_def.gd`), which declares `key()` (what `Content` finds the definition by: its
`id`) and `validate() -> PackedStringArray` (one line per
problem). `ContentDef` has no exported field: each class keeps its own `id` and `display_name`. The `data`
step of the check loads every resource under `data/`, validates each `ContentDef` and fails on any problem.
A number that may be 0 and never less is refused by `DefChecks.negative_problems(def, fields)`: a class with
such numbers names them in a list (`MonsterDef.NOT_NEGATIVE`, `HeroClassDef.NOT_NEGATIVE`).

`Content` (`sim/defs/content.gd`) loads them, once, from one table, `Content.KINDS`: a row per kind with
its folder under `data/`, its definition class and how its ids are listed (`BY_ID`, `BY_ORDER` by the
definitions' `order` then id, `BY_AREA` for resources); each definition is listed under its `key()`. Each
`…_ids()` getter returns the same read-only array every call: a caller that wants to change the list
copies it (`.duplicate()`) first.

Heroes' abilities and monsters' are two kinds of one class (`data/abilities/`, `data/monster_abilities/`),
because `ability_ids()` means the heroes' to everything that lists them. `Content.ability(id)` finds
either, `monster_ability_ids()` lists the monsters', and an id in both folders is an error at load (the
row's `apart_from`).

**Adding a kind of content:** make its class under `sim/defs/` (extending `ContentDef`: typed `@export`
fields, an `id`, `key()` and `validate()`), its folder under `data/`, a value in `Content.Kind` and its row
at the same place in `Content.KINDS` (a kind ordered by another comes after it), and its getters (`thing(id)` and
`thing_ids()`, each one line over `_find` and `_ids_of`). `test_072_content_table` fails until every folder
under `data/` has exactly one row.

## Saving

The save is the party's *progress*, not the exact moment (spec 014). `Simulation.to_save()` returns plain
values: a format version, the seed, the tick, the gold, each hero's class, level and XP, and the expedition's
last stable depth, deepest depth, target depth and auto-push, the rank of each camp upgrade (spec 016), the auto-buy switch (spec 022)
each hero's talents and paragon points (spec 051), the party's orders (spec 035), and the resources it holds
and the guardians it has beaten (spec 052), the bench and the artifacts found (spec 112), and the
hundredths of each resource the foragers keep for its next gain (`forage_kept`, spec 226), and the
monsters killed in each area (`mastery`, spec 227).
Positions, a fight in progress, chamber timers and
random streams are not saved: `Simulation.from_save(data)` makes a new simulation from the seed and stands the
party up the way revival does (`Arrival.from_save`), alive and full at the arrival point of its last
stable depth, or of its target where that is nearer the top, with every chamber freshly populated. A save
made while the party is down holds the target its revival will set (`AreaSave.write`): the stage it stands
up on (`Expedition.falls_back_to`, by the one rule of `Arrival.stage_after`), one nearer the top that it was
on its way to, or another asked for since. The shape of the stages is not saved either: it is
what the caller plays (`from_save(data, shape)`, flat unless told; "Winding stages", below), so a save
loads on either with the same progress.

- **Refused, not guessed at.** `Simulation.save_problems(data)` lists every problem, one line naming the field;
  `from_save` returns `null` if there is any. JSON makes whole numbers floats, so a whole float is read as an
  int; a float past 2^53 is refused, so seeds must stay within ±2^53 to survive a save. Those whole-number
  checks, and a dictionary of counts by known id, are `SaveChecks` (`sim/save_checks.gd`), which every part
  of the save (`Simulation`, `AreaSave`, `ResourceSave`, `TalentSave`, `RosterSave`) shares.
- **Where it bends (spec 325).** A retune of a small content file must not cost the player a whole game, so
  where the content moved and dropping or holding one thing loses nothing else, `save_problems` says nothing and
  the part's `read` makes it fit: a trip's `find` or `tale`, a posted `request` or an offered `trade` whose id
  the content no longer has is dropped (the place on the board fills on the first step); a draught's `ticks_left`
  past its length, a workshop's `held` past what its level holds and a request's `progress` past its count are
  held to them. An area whose opener's guardian is in `guardians_beaten` is open whether or not `open_areas`
  lists it (`ResourceSave.read`), so an area added later opens for a player already past its door. Each is told
  once, as the save is read, by `SaveChecks.tell_bent` with its field; the next save written holds the new
  value. Everything else is refused: a wrong type, a missing part, a number below its least, and an unknown hero,
  class, area, trip, draught, workshop, material or great work, which more of the save stands on.
- **A curve changed under a save (spec 222).** `RosterSave` loads a hero's level as at most
  `Hero.LEVEL_CAP` and its XP as at least that level's cost, then takes the levels its XP pays for; a
  hero whose saved paragon points number more than its level earns (one saved past the cap) gets them all
  back unspent (`TalentSave.read`). None of these refuses a save, and a save written after loads
  unchanged.
- **One version.** `SAVE_VERSION` is 15. A save of any other version, or of none, is refused with a
  problem that names its version (`version: version 14, not 15`), and `Main` goes on from the
  backup if that is accepted, else starts new. Each refused or damaged file is renamed beside the save
  (`colony.save.refused`, then `.refused.2`), where nothing writes over it. Nothing brings an older save forward (spec 140, as Zak decided on 2026-11-30): a new format
  raises the version and leaves the saves before it to be refused. Unknown extra top-level keys are
  tolerated.
- **The fields, and what is refused by name.** `upgrades` is a dictionary of upgrade id to rank (one
  left out is rank 0); a rank that is negative, above the upgrade's maximum or for an unknown upgrade is
  refused (`upgrades.stout_armor`). `auto_buy` is true or false. `pace` (`cautious`, `steady` or `bold`),
  `guardian_order` (`challenge` or `hold`) and `side_paths` (`explore` or `press_on`) are names; any
  other value is refused. `AreaSave` keeps `area` (the area the party is in), `areas` (every other area
  it has been in as `{"safe": s, "furthest": f}`) and `open_areas`; `last_stable_depth`,
  `deepest_depth` and `target_depth` are the stages of the area the party is in. An unknown or closed
  `area`, an unknown id in `open_areas` or `areas`, and a stage below 1 or a safe stage beyond the
  furthest are refused (`areas.claypits.safe`). `ResourceSave` keeps `resources` (resource id to count)
  and `guardians_beaten` (area ids); a count that is not a whole number of at least 0 or names an unknown
  resource, and an unknown area among the beaten, are refused (`resources.clay`,
  `guardians_beaten[1]`); its optional `guardian_stages` (area id to the deepest stage whose guardian was
  beaten) keeps a beaten guardian from being a goal again. `SkillSave` (`sim/skill_save.gd`) keeps the optional `skills`
  (microskill id to practice) and refuses nothing: an unknown skill, or a count that is not above 0, is dropped. `PlansSave` (`sim/plans_save.gd`) keeps the optional
  `plans`: the classes asked down and waiting for a camp, and a destination the party has not left for. `TalentSave` keeps each hero's `talents` (its nodes in the order taken, a legal
  order of its class's `AbilityTree` no longer than its level earns: `heroes[2].talents[4]`,
  `heroes[1].talents`), `used` (its actions, least recently used first) and `paragon` (stat id to
  points, known stats with whole points no more than its level earns: `heroes[2].paragon.luck`,
  `heroes[2].paragon`); a hero that holds `paths` is refused (`heroes[0].paths`). `RosterSave` writes,
  reads and checks `heroes`, `bench` and `artifacts`: `heroes` holds the four going down, one of each role in
  the roles' order, `bench` the benched in id order, each hero saved alike, and `artifacts` the class ids found in
  `Content.hero_class_ids()` order. Ids are not saved: on loading the heroes going down take 1, 2 ...
  and the bench the next ids. Refused by name: `bench` missing or not a list, a benched hero with any
  problem a hero going down would have (`bench[0].level`), `heroes` that are not one of each role in that order
  (`Party.is_one_of_each`, which the roster asks too), a second hero of a
  class anywhere (`bench[1].class`), `artifacts` missing or not a list, an id in it that is not a class, a
  starting class or twice (`artifacts[1]`), and a hero of a new class whose artifact is not in it.
- **The side path order (spec 096).** A third order, `Expedition.side_paths` (`EXPLORE`, the default, or
  `PRESS_ON`), set through `Simulation.set_side_paths` and reported as `ORDER_CHANGED` with order
  `PartyOrders.SIDE_PATHS`. Under Press on `SidePathWalk.travel` turns onto no side path and reports no
  `GATE_SEALED`; a party already on one finishes it. All three orders reach the expedition through
  `Expedition.command_order(which, value)`; the values asked for, their applying on the next tick and their
  part of the state hash are `PendingOrders` (`sim/expedition/pending_orders.gd`). The order has a hash
  part of its own, there only while it is Press on, so a run that never gives it hashes as it did.
- **Orders (spec 035).** `Expedition.pace` and `Expedition.guardian_order`, set through
  `Simulation.set_pace` and `set_guardian_order`, apply on the next step with an `ORDER_CHANGED` event. The
  pace picks the share of health below which a hero makes the party rest (`PartyOrders.rest_below`); under
  Hold the party's walking goal stops short of a living guardian's chamber (`PartyOrders.short_of`), it turns
  there and hunts on that level, and `Expedition.is_holding` says so. At their defaults the orders add nothing
  to the state hash. `EncounterRoll` holds the expedition's encounter roll, guardian lookup and fighters' hash
  parts, kept apart so `expedition.gd` stays under gdlint's 1000 lines. Its rows in `CAPS` hold that
  file to 800 lines and 16 public methods (specs 078 and 190): what a chamber holds on a visit (always
  empty, a guardian's, its quest and its monsters) is `ChamberRules`, and where the heroes stand and
  the anchor walks is `PartyPlaces`, both read-only under `sim/expedition/`. What is remembered of the
  chambers, and every question about one (`is_populated`, `monsters_in`, `quest_in`, `guardian_of`,
  `guardian_alive`), is `Expedition.chambers` (`Chambers`); the quest or gate being worked on, who
  works and since when, is `Expedition.work` (`QuestWork`: `quest`, `worker_id`, `progress`, and
  `QuestWork.workers(run)`; its `walk` is the way in to a quest, `QuestWalk`), and only it writes what it keeps. `PartyPlaces` asks the stage's course (below) for every place:
  `PartyPlaces.anchor(run)` is the anchor's feet in world tiles, `world_facing(run)` the way the party
  faces in the world, `of` a hero's feet (in line behind the anchor along the course) and `walk_goal`
  the distance the anchor walks toward.
- **Wariness (spec 224).** A party that loses a fight holding a guardian is wary of that guardian
  (`Expedition.wariness`, a `GuardianWariness` in `sim/expedition/guardian_wariness.gd`): its
  `keeps_from(run, stage)` is what Hold asks too (`is_holding`, `PartyPlaces.walk_goal` and the turn
  back on a climb), true under Hold or while wary of that stage's guardian, and the guardian alive.
  `check`, each step after the commands, ends it on a level of the lowest of the four, after
  `Expedition.WARY_SECONDS`, in another area or with the guardian dead; `PendingOrders.apply` ends it on
  any guardian order. `WARY_BEGAN` and `WARY_ENDED` carry the guardian's stage. It is not saved, and it is
  a part of the state hash only while it holds, so a run that is never beaten hashes as before. The goal for that
  guardian (`StageGoals.next_guardian`) says the time left by the wall clock and the level that would end it. The
  level a guardian is said to want (that goal's count, the defeat note's reason) is
  `StageGoals.guardian_level(area, stage)`: the area's `AreaDef.guardian_level`, measured, plus the stages past its
  first guardian.
- **Commands by their part (spec 189).** A command the player gives goes to the field of `Simulation`
  for its part of the game, each with its own queue, applied in `Simulation.step` and returning its events
  (a shared read-only empty list on a quiet step): `camp` (`Camp`, `sim/party/camp.gd`), `training`
  (`Training`, `sim/party/training.gd`) and `roster` (below). The step applies, in order: the camp's
  auto-buy switch and the upgrades asked for (`Camp.apply`), the training commands (`Training.apply`),
  `roster.apply`, auto-buy's own purchase (`Camp.buy_by_itself`), then `expedition.step`. Only the orders
  to the party (`set_target_depth`, `set_auto_push`, `set_pace`, `set_guardian_order`, `set_side_paths`,
  `set_destination`, `cancel_destination`) stay on `Simulation`. The areas answer for themselves
  (`expedition.travel.is_open`, `progress_of`, `is_beaten`).
- **Talents and paragon (spec 051).** See "Talents and paragon" below. `training.take_talent`,
  `spend_paragon` and `reset_talents` apply on the next step, like `camp.buy_upgrade`; the queue holds
  typed `Training.Asked` values. A hero with no node and no paragon point spent adds nothing to the state
  hash.
- **Auto-buy (spec 022).** `camp.set_auto_buy` applies on the next step. While on, the step buys the
  cheapest affordable upgrade on each tick that starts a whole `Camp.AUTO_BUY_SECONDS`, through the same
  path as `buy_upgrade`, so nothing about its timing needs saving. Off, it adds nothing to the state hash.
- **The wardrobe (spec 230).** Cosmetics are content (`CosmeticDef`, `data/cosmetics/`,
  `Content.cosmetic_ids()` by `order` then id): a kind (`COLOURWAY`, `EFFECT`, `HAT`, `SKIN`,
  `ABILITY_SKIN`), the class it fits (or any), an ability skin's ability, and a price in gold.
  `Simulation.wardrobe` (`Wardrobe`, `sim/party/wardrobe.gd`) is a command field as `camp` is:
  `buy`, `wear` and `take_off` wait for the next step, where `Wardrobe.apply` runs right after
  `roster.apply` and reports `COSMETIC_BOUGHT`, `COSMETIC_WORN` and `COSMETIC_TAKEN_OFF`. The colony
  owns a cosmetic once, for good; what is worn is kept by class, one a slot (`CosmeticDef.slot()`:
  the kind's name in lower case, or an ability skin's ability id), so it holds for a benched hero
  and for a class not yet recruited. Nothing under `sim/combat/` or `sim/expedition/` reads it (the
  `harness` step's `NO_WARDROBE_FOLDERS`), so a dressed game plays as an undressed one. It adds a
  hash part only once something is owned. `WardrobeSave` (`sim/wardrobe_save.gd`) keeps
  `wardrobe`: `{"owned": [ids in content order], "worn": {class id: {slot: id}}}`; a save without
  the key loads with nothing owned or worn. Refused by name: an unknown id
  or one listed twice (`wardrobe.owned[2]`), an unknown class, and a worn cosmetic that is unknown,
  not owned, does not fit its class or sits in the wrong slot (`wardrobe.worn.knight.hat`).
- **Pets (spec 239).** Pets are content (`PetDef`, `data/pets/`, `Content.pet_ids()` by `order`
  then id): the monsters that drop one and one in how many kills each does (`monsters`, `one_in`),
  how often it acts (`every`, the first `at_start` seconds into a fight) and an `AbilityEffect`.
  `Simulation.pets` (`Pets`, `sim/party/pets.gd`) is a command field as the wardrobe is, and the
  same object as `Expedition.pets`: `field(id)` waits for the next step, where `Pets.apply` runs
  right after `Wardrobe.apply` and reports `PET_FIELDED`; at most one goes down, in place of any
  other, and it takes no hero's place. Each monster killed rolls once for each pet its kind drops
  that is not found (`PetFinds.on_kill`, beside `ResourceDrops.on_kill` in `Expedition._reward`),
  on a stream forked from the expedition's under the pet, the monster's id and the tick (monster
  ids come round, so by id alone a miss would repeat); a find reports `PET_FOUND` and the pet waits
  at camp. A fight is made with the pet fielded as it began (`Battle.new(..., pet_id)`), held as
  `Battle.pet` (`BattlePet`) for the whole fight: no fighter, in neither side's list, so nobody aims
  at it and it changes neither the end nor the winner. Once a tick, after the projectiles land and
  before the fighters act, it uses its effect through `BattleAbilities` as a hero's passive would
  (`lands_any`, then `use`), with `PET_ACTED` first; one that helps lands on the standing hero lowest
  in health while one is hurt, one that hurts on the monster nearest the front hero. Its
  `fighter` (`PetDef.COMBATANT_ID`, 90) answers `Battle.combatant`, so a status it leaves credits
  it, and its damage is the heroes' mean as the fight began. The pets add a hash part only once one
  is found (and the battle's pet one while it fights), and nothing else: a game with a pet found and
  none fielded plays as one with none. `PetSave` (`sim/pet_save.gd`) keeps `pets`:
  `{"found": [ids in content order], "fielded": id or ""}`; a save without the key loads with none.
  Refused by name: an unknown id or one listed twice (`pets.found[1]`) and
  a fielded pet not found (`pets.fielded`).
- **Gathering trips (spec 253).** Trips are content (`TripDef`, `data/trips/`, `Content.trip_ids()`
  by `order`): a length in game minutes (`ticks()`) and the `haul` a level 50 hero brings back.
  `Simulation.gathering` (`Gathering`, `sim/party/gathering.gd`) is a command field applied right
  after `Roster.apply`: `send(hero, area, trip)` starts a trip on the next step (`TRIP_STARTED`) for a
  benched hero with no trip and in no waiting swap, to an open area, while one of the `PACKS` (three) is
  free: a trip takes one until its haul is collected (`packs_out()`), so what trips bring is what the prices
  are fitted to however many wait at camp. The haul is fixed as it starts, `haul * (50 + level) / 100`
  rounded down. Each step first takes a tick off every trip out, so a
  trip sent on tick T is back on T + `ticks()` (`TRIP_ENDED`), then applies the commands in order:
  `call_home` ends one out with the share of its haul its ticks out earned (`TRIP_ENDED`, flag set; a
  share of 0 leaves the hero no trip, and the `Journal` says so),
  `collect` gives the party a waiting haul (`TRIP_COLLECTED`) and marks its resource gathered at
  once (`Camp.note_given`, nothing for a haul of 0), so an auto-buy that spends it all on that step
  does not hide it. A hero with a trip stays in `Party.bench`, so it keeps up with the four
  (`BenchWork.keep_up`) and the Foragers count it; `Roster.swap` refuses it (`Roster.gathering`), and `Gathering` holds the roster
  weakly to ask `swap_waits`. It adds a hash part only while a trip exists. `TripSave`
  (`sim/trip_save.gd`) keeps `trips`, written only while one exists, one entry a hero in bench order:
  `{"hero", "area", "trip", "ticks_left", "haul", "back"}`, where `hero` is the id the hero takes on
  loading (ids are not saved, above). A save without it loads with none.
  Refused by name: more trips than `PACKS`, an unknown hero, one going down or one twice
  (`trips[1].hero`), an unknown area or trip, a negative `ticks_left` or `haul`, and a `back` that is not
  true or false.
- **Trips that tell a story (spec 264).** A class's `knack` (`HeroClassDef`, an area id) adds a
  quarter to a haul from that area: `haul_for(hero, trip, area)` takes the plain haul times
  `KNACK_NUMERATOR` / `KNACK_DENOMINATOR` (5 / 4, rounded down); without an area it counts none.
  Finds (`FindDef`, `data/finds/`, by `order`: a `weight`, a `kind` of GOLD, HAUL or MATERIAL and an
  `amount`) and tales (`TaleDef`, `data/tales/`, by id: a `line` with `{hero}`, and the `area`,
  `class_id`, `find` and `called_home` it fits) are content. On the tick a trip ends (`Gathering._end`)
  it draws from `SimRng.new(seed).fork("trip/<class id>/<tick>")`, a stream nothing else touches:
  a trip that ran its length finds with `TripDef.find_chance`, by weight (`FindDef.draw`; MATERIAL
  weighs 0 while no workshop is built), its amount fixed then (`Gathering._find_amount`: a purse is
  `AreaTravel.kill_gold` times `amount`, as a request's pay is counted); then any
  trip takes a tale drawn evenly from those that fit (`TaleDef.draw`; none fitting is none).
  `Gathering` is given the seed and `Works` as it is made, so `Simulation` makes `works` first.
  `collect` gives a windfall with the haul (one `TRIP_COLLECTED`), a purse to `Party.gold` and
  salvage into `Works`' store (`add_material`), the output of the first built workshop in
  `Content.workshop_ids()` as it is collected, then `TRIP_FIND`. A back trip's hash part gains
  `[find, find_amount, tale]` only when it has a find or a tale, so a game with no trip back hashes
  as before. `TripSave` writes `find`, `find_amount` and `tale` on a back entry, each only when it
  has one; it refuses a find or tale that is not text, a negative amount, and any of the three on a trip out.
- **The kiln (spec 255).** Workshops and materials are content (`WorkshopDef`, `data/workshops/`;
  `MaterialDef`, `data/materials/`; both listed by id). A material is not a resource: it is not in
  `Content.resource_ids()`, no area gives it, no price names it and `Party` does not hold it; the
  store is `Works.material(id)`. A workshop's levels are parallel lists on its def (`level_names`,
  `level_gold`, `level_holds`, `level_minutes`; `validate` refuses uneven ones), its batch is `inputs`
  (resource id to amount) into `amount` of `output`, and `finish_at` the batches fired at which its
  finish steps up. `Simulation.works` (`Works`, `sim/party/works.gd`) is a command field applied right
  after `Gathering.apply`: `build(id)` buys the next level on the next step (`WORKSHOP_BUILT`) once
  `opened_by` is open and the gold is there; `queue(id)` adds a batch (`BATCH_QUEUED`), paid then, while
  the level holds more. What gives or takes a material calls `add_material(material, n)`, at once (a
  negative `n` takes; more than is held is an error and takes nothing). `MaterialRules` says of a
  material which built workshop makes it (`maker_of`) and whether anything still takes it (`has_use`:
  not once every great work that takes it is finished), for the trader, the board and the screen. Each step first takes a tick off the
  batch firing in each workshop, so a batch started on tick T fires on T + its ticks (`BATCH_FIRED`,
  flag set when the workshop is idle after) and the next waiting starts on that tick with the length of
  the level then: a batch keeps the length it started with. It adds a hash part only once a workshop is
  built. `WorksSave` (`sim/works_save.gd`) keeps `works`, written only then:
  `{"workshops": {id: {"level", "held", "ticks_left", "fired"}}, "materials": {id: count}}`. A save
  without it loads with nothing built. Refused by name: an unknown workshop
  or material, a level below 1 or past the last, and any negative
  number (`works.workshops.kiln.held`).
- **The Beacon (spec 257).** A great work is content (`GreatWorkDef`, `data/great_works/`, listed by
  id): the `material` every stage is paid in and its stages as even lists (`stage_names`,
  `stage_lines`, `stage_prices`). `Works.raise(id)` builds the next stage on the next step
  (`GREAT_WORK_RAISED`, `source_id` the work's place in `Content.great_work_ids()`, `amount` the stage
  reached) when the store holds its price, paid then; two in one step build two when both can be paid.
  `stage(id)` is the stages built, `can_raise(id)` whether the next can be paid now. The stages are
  kept by `Works.great` (`GreatWorks`, `sim/party/great_works.gd`), whose `restore` is the only way
  in besides the command (the save calls it); paying from the store stays in `Works`, which stands at
  gdlint's 20 public methods. Nothing outside `Works` reads a stage in the
  simulation: it changes no number of the fight, gold or XP. `Works.any()` is true once a workshop or
  a stage is built, so a stage with no workshop is still hashed and saved; a stage adds a hash part
  only once built. `WorksSave` writes `great_works` (id to stage) beside `workshops` and `materials`,
  only once a stage is built; `works` without it, or no `works`, loads with none. Refused by name: an
  unknown great work, a stage below 0 or past the last (`works.great_works.beacon`).
- **Draughts (spec 268).** A draught is content (`DraughtDef`, `data/draughts/`, listed by `order`):
  the `stat` it raises (one of `DraughtDef.STATS`: `DAMAGE`, `HEALTH`, `GOLD`, `XP`), its `amount`,
  its `game_minutes` and its `price` in a `material`. `Simulation.draughts` (`Draughts`,
  `sim/party/draughts.gd`) is a command field applied right after `Works.apply`. Each step first takes
  a tick off the one running and ends it on the tick its length ends (`DRAUGHT_SPENT`), then applies
  the pours asked: `pour(id)` takes the price out of `Works`' store itself (`add_material`, on the
  step of the pour) and starts the draught whole
  (`DRAUGHT_POURED`, `amount` its ticks). One runs at a time; a pour over a running one ends it with no
  event and nothing given back, and one of the same draught only sets its length whole again, healing nobody. What it does is one factor in `Upgrades`: `set_boon(stat, amount)`
  makes `multiplier(stat)` the ranks' sum times `1 + amount`, so everything that reads the multiplier
  (a hero's damage, healing and maximum health, the gold of kills and caches, `xp_of`) takes it with
  no change of its own; with no boon the factor is the very float it was, and `ranks_factor(stat)` is the ranks' alone for a view that shows them. A stout draught heals the
  heroes going down (and their fighters) by what it adds, as a rank of Stout Armor does, and as any
  draught ends every hero's health, and a fighter's, is held to the maximum it lost. It adds a hash
  part only while one runs. `DraughtSave` (`sim/draught_save.gd`) keeps `draught`
  (`{"id", "ticks_left"}`) only then; read before `RosterSave`, so the heroes stand up full at
  the draught's maximum. Refused by name: an unknown id (`draught.id`) and ticks below 1
  (`draught.ticks_left`).
- **The notice board (spec 271).** A request is content (`RequestDef`, `data/requests/`, by id): a
  `line` (one sentence, at most `LINE_MOST` characters, `{area}` where its area is named), a `kind`
  (`KILLS`, `CHAMPIONS`, `CACHES`, `QUESTS`, `GUARDIAN`), a `count`, a `weight`, `gold_kills` and an
  optional `material` and `material_count`. `Simulation.requests` (`Requests`,
  `sim/party/requests.gd`) holds `PLACES` (3) places and is applied last in `Simulation.step`, after
  the expedition has stepped, with that step's expedition events: it learns of every kill (a `DIED`
  whose source is at least `Expedition.FIRST_MONSTER_ID`), `CHAMPION_SLAIN`, `CACHE_OPENED`,
  `QUEST_DONE` and `GUARDIAN_SLAIN` from them, counted for the area `Expedition.place` names, so
  nothing in `sim/expedition/` calls it and nothing is counted twice. It is shut, returning the
  shared empty list, until `AreaTravel.guardians_beaten` holds one; then each step takes a tick off an
  empty place's wait, answers the hand-ins and take-downs asked (`hand_in`: a done one pays
  `gold_at` to the party and its material into `Works`' store through `add_material`, then waits
  `PAID_MINUTES`; `dismiss`: one not done, `DISMISSED_MINUTES`), counts the events (a request posted
  this step counts from the next), and fills each empty place whose wait is over: a request drawn by
  weight from those not on the board (a `GUARDIAN` one only while an open area's guardian is beaten,
  one with a material only when a built workshop makes it and something still takes it; the four that
  ask for neither always leave one to draw) and an area of the open
  ones (the beaten ones for `GUARDIAN`), the party's own two times in three (`Requests._area_for`), from `SimRng.new(seed).fork("request/<place>/<tick>")`.
  `gold_at` is `gold_kills` average kills at the best of the open areas' last safe stages (`AreaTravel.kill_gold`, the trader's too, so
  walking changes no price; it keeps its last answer until an open area's safe stage or the areas open change), at least 1, grown by the gold multiplier and the mastery of the request's own area. Events:
  `REQUEST_POSTED`, `REQUEST_DONE`, `REQUEST_PAID` (`amount` the gold) and `REQUEST_DISMISSED`, each
  with `source_id` the place and `target_id` the request's place in `Content.request_ids()`. It adds a
  hash part only once open. `RequestSave` (`sim/request_save.gd`) writes `requests`
  (`{"places"}`, each `{"request", "area", "progress", "wait"}`) only once open, and is read after
  `AreaSave`; a save without it that has a beaten guardian opens the board on its first step. Refused by name: an unknown area, a request in two
  places, a progress or a wait below 0, an area not among `open_areas`, and
  a `GUARDIAN` request for an area not in `guardians_beaten` (`requests.places[i].…`).
- **The trader (specs 279, 280).** `Simulation.trader` (`Trader`, `sim/party/trader.gd`) is stepped last
  (`apply`), on ticks alone: unknown until `Works.great.any()`, then gone and here by turns
  (`FIRST_MINUTES`, `STAY_MINUTES`, `AWAY_MINUTES`). As he comes he draws `PLACES` offers from
  `data/trades` (`TradeDef`), forked from the seed and the tick. `trade(place)` is asked and applied on
  the next step. Events: `TRADER_CAME` (`amount` the ticks he stays), `TRADER_LEFT` (`amount` the offers
  taken), `TRADE_DONE` (`source_id` the place, `target_id` the trade's place in `Content.trade_ids()`,
  `amount` what he gave). He adds a hash part, and `TraderSave` a `trader` key, only once known.
  On screen `ShopWindow`'s one listener hands his events to `TraderTab` (three `TradeCard`s, read at
  most four times a second while shown) and, open, to `CampTrader`, his figure in the scene;
  `TradeWords` words him everywhere, and its `named` and `amount` are the one place that names gold, a
  resource or a material after a count, for the whole Camp. A card's bar and `29 / 90` say what is held of what he wants; counts
  too long for the card are told short (`TradeCard.BAR_LEAST`). `CampReadings.TRADER` is a tile of the frame's watch only, as
  Gathering and the board are.
- **The Works tab (specs 256, 266).** `WorksTab` (`game/ui/windows/works_tab.gd`) is the Camp's
  fifth tab, view only: its row of tiles (`CampStrip`) over the one panel they choose. What can be
  shown is `works_offered()`, in `WorksTab.order()`: the workshops, the draughts, then
  every great work in `Content.great_work_ids()` order once `GreatWorkPanel.seen` (its maker, the
  workshop whose `output` is its material, is built). A new work needs a
  name in `CampReadings.NAMES` and a part of `camp_icons.px` named for its id. As the
  tab shows (`opening`, from `ShopWindow._come_into_view`, which a tab
  chosen in the open window and the window opened on it both run; given `CampWaits`, which counts first
  if a step has passed)
  it chooses the first work that waits, else the one it last showed, else the first open workshop,
  else the first; `ShopWindow.show_work` shows it on a given work (the scene's kiln and Beacon).
  There is one panel a work, built once, only the chosen one visible and the only one
  `refresh` words; `worded` counts the frames it did. A great work's panel (`GreatWorkPanel`,
  `game/ui/windows/works/`) is its heading and stages built, a row a stage (`STAGE_TALL`, a
  `CheckMark`, the next stage's price on the draughts' button, `DraughtsPanel.PourButton`, later prices
  painted by the same code, faint and with no button: `LaterPrice`; a button's tooltip is `price_text`) and
  `line_text`, the maker's batches still to make rounded up, then `TRADER_LINE` while no great work is begun. A workshop's panel (`WorkshopPanel`,
  same folder) is worded from its `WorkshopDef`, in two columns of `ShopRow.WIDTH`, 12 between
  (`Columns/Left`, `Columns/Right`), across the whole `WIDE` as the shelves are, so the small room needs
  no scroll. Under the heading, the left is one of two parts. `WorkshopPlan` is a
  workshop whose `opened_by` is closed: the card of what it will do and `state_label` saying what opens
  it. `WorkshopRows` is one whose area is open: five rows (`names`, `contents`), every name
  as wide as the widest so what they say begins at one edge; not built (`word` at level 0), `Makes`
  where a built one has it and under it `For` (`uses`, put together from the great works and draughts that
  ask for the output; not one of `names`), the first level's price the panel's one button. `Makes` is the recipe as icons and numbers
  (`recipe_labels`: each input's amount, worded as a `PricePart` is, `3/150` while short, then the output's) and
  `every` a batch's length; the batch's row is named by the def's `working` or by `WorkshopPanel.rest_word` (`Idle`, or `Done` once
  `MaterialRules.has_use` says nothing takes the product: the tile and `state_text` ask the same), its bar and then
  the countdown or why there is none (`needs 16 more glowcaps, from Mossy Hollow`: `source_of`); `Queue` is the slots (`QueueSlots`, a box a slot for its tooltip),
  the count and the two buttons (what the next batch needs while one is in hand is the note of the batch
  button's tooltip, `next_needs`); then `In store` and `Looks`, whose bar is the batches made of the next
  mark's count (`CampProgress.mark`) and whose words are the batches left until it. A batch's length and countdown both come
  from `UiFormat.duration`, which words every wait and length in minutes and hours. At the right: `level_label` and under it one row a level, faint past the next (a `CheckMark` and a
  `PriceButton` in a fixed holder, the price in `level_buttons` only at the next level). Its buttons
  ask `Works.queue` and `Works.build`, at most once a tick and only while `can_queue` and
  `can_build`. `ShopWindow.advance` calls `WorksTab.refresh` only while the Camp is open on Works:
  the panel words through a `ShownValues` (the countdown at `UiFormat.minutes_up`'s grain, an input's
  count only while short). Through `WorksTab.hear`, passed on by the Camp's own listener (one
  listener for the window), the panel of the event's workshop (`source_id`) takes `BATCH_FIRED`
  (the store's words `white` for `FLASH_SECONDS`) and `WORKSHOP_BUILT` (the level's name rolls from
  the one before, drawn on `level_label`'s `draw` as `ShopRow`'s rank rolls), only while it shows
  and `World.may_animate`; `advance`, called by the Camp every frame, runs both on and stops them
  while hidden. The away report keeps each workshop's batches and material made by id
  (`AwayReport.batches_made`, `material_made`) and tells them in content order
  (`AwayStory.made_line`).
- **Draughts on screen (spec 270).** Every word, picture and colour of a draught is
  `DraughtWords` (`game/ui/windows/works/draught_words.gd`): `gives_for`, `left` (real minutes
  rounded up, so a running draught reads `1 min` at the last), the journal's `poured_line` and
  `spent_line`, the away report's `ran_out_line`, `COLOURS` (a draught's colour from the Deepglow
  list), `picture` and `mark` (`pictures_draughts.png`, `draught_mark.png`), and `offered` (a
  workshop whose output a draught is priced in is built) and `waits` (offered, none running, the
  store pays for the cheapest). `works_offered` has `DraughtsPanel.ID` between the
  workshops and the great works once `offered`. Its panel (`DraughtsPanel`) has the store in its heading,
  drawn as `WorkshopRows` draws a store, and a price on each button (`PourButton`, its inner class) as a
  `PricePart` of the material, its picture at `WorkshopRows.ICON_SCALE`. How one part is drawn is `PricePart.paint`, which
  `PriceButton` calls too. The bar and the foot's warning show only while one runs, in room that is
  always laid out, so no row moves. It words through a
  `ShownValues` (the time at a real minute's grain) and asks `Draughts.pour` once a tick; with one
  running a press first arms its button (`OVER`) for `ARM_SECONDS`. `ShopWindow`'s listener hears
  `DRAUGHT_POURED` and `DRAUGHT_SPENT` (what a request pays may have moved) and hands a pour to the panel to glint
  and roll. `CampWaits` counts a draught that `waits` as one more work, and the tab opens on the
  first work it counts. On the place plate the running draught is a frame piece, `DraughtMark`
  (`game/ui/frame/`): `Hud` adds its `room()` to the note's room the plate keeps and hands it to
  `Countdown.show_road` as `beside`, so the countdown stands left of it. At the party, one node
  draws every mote: `World.draught_motes` (`DraughtMotes`, `game/effects/`), a child of the world
  at `EFFECTS_Z` with its own `_process` after the world, clear while none runs or
  `World.catching_up()`, redrawn only when a mote moves a whole pixel. The away report keeps
  `draughts_spent` and `draught_waits`.
- **The works in the headless run (spec 260).** `dev.py sim --works` plays trips, the kiln and the
  Beacon through `WorksPlayer` (`tools/godot/works_player.gd`, beside `GatherPlayer`; `RunPlayer` plays both):
  a `look(sim)` every two real hours (`--works-look=H`) that only issues the commands a player
  would (`collect`, `send`, `build`, `queue`, `raise`), and a `hear` of each step's events that
  counts what they did and adds `firebrick` and `beacon` to each `--series` row after `SimSeries`
  has made it, so `SimSeries` knows nothing of the works. A command takes effect on the next step,
  so a hero with one tick left at a look is collected as back: the collect and the new send land on
  the step it returns. Without `--works` the run is untouched, to the state hash.
- **A pet on screen (spec 240).** `World.pet` (`PetView`, `game/world/pet_view.gd`) shows the pet
  `Simulation.pets.fielded` names and nothing else. With none fielded and none fading it holds no
  node and `busy()` is false, so `World.sync` skips it and `WorldCast` adds nothing. Its figure
  (`PetFigure`, `game/entities/pets/`, one script a pet: `GloopFigure`, `WickFigure`,
  `SingeFigure`) is a child of the Characters node, put there, shown, faded through doorways and
  hidden in the dark of a crossing by `WorldCast.show_heroes` and freed by `remove_finished`, as a
  hero's sprite is. Its place is the party's: a tile behind the last hero along the course
  (`PartyPlaces.of(run, -1, heroes)`), behind the hindmost in a fight, by the fire at camp
  (`fire_feet`), behind the one fallen while a hero is raised, at the door on a ladder; it heads for
  where that place was a beat earlier (`PetView.LAG`) and runs straight for it when left further
  than two tiles, moving by `LadderRoute` like a hero, and snaps where the heroes snap. Its habits
  come at uneven times from the view's seed (`PetView.SEED` and the pet's id). It hears
  `PET_FIELDED` and `PET_ACTED`; a help that `World.may_animate` allows plays on the figure and
  sends a `PetEffects.Shot` (the abilities' budget of `World.fx`) to the target, which bursts
  there. `HitColours.of(PetDef.COMBATANT_ID)` answers the pet's tone, so a number or status it
  leaves is drawn in its colour and credits no hero.
- **Pets at Camp (spec 241).** The Camp's Pets tab (`PetsTab`, `game/ui/windows/pets_tab.gd`) is
  one `PetRow` per pet in `Content.pet_ids()` order and a count with a segmented `MasteryBar`.
  A heart marks the fielded pet. A row found shows
  `UiIcon.picture(id)` (a pet's picture is the first part of its sheet, read by `UiIcon` beside
  the picture sheets), its name, `PetRow.does_text` (its numbers read from its `PetDef`, its times
  through `GamePace.real`, a burn as all it pays) and a button that asks `Pets.field`; one not found
  shows `UiIcon.silhouette(id)` (its shape in `faint`, made once), `???` and `PetsTab.hint_text`
  (the area of its first drop, worded as a rare drop once `AreaTravel.is_open` says that area is),
  its tooltip then the drops and their odds. The tab hears `PET_FOUND` and `PET_FIELDED` itself and
  words its rows then and while it shows, only when a `ShownValues` of found, fielded and area open
  changes. A find heard while the tab does not show is new
  (`PetsTab.unseen`) until it shows; a tab made after a load has none, and a replay's finds are
  drained before the world exists. The words round a find are `PetsTab`'s statics
  (`dropper`: `the` for an area's guardian, `a` for any other; `banner_line`, `journal_line`,
  `away_line`), used by `Milestones`, the `Journal` (a gold line, as any line, stale or not) and
  `AwayStory`, whose `Row.tone` makes a pet's row gold above the counts. `AwayReplay` keeps each
  find in `AwayReport.pets_found` (the pet's place, the dropper's). It also counts `TRIP_ENDED` and
  `BATCH_FIRED` (`trips_ended`, `batches_made`, `material_made`) and, as the replay ends, notes what
  waits as the Camp counts it, asking `CampWaits.work_waits` of each work (`buildable_workshops`,
  `idle_workshops`, `draught_waits`, `stages_payable`); `AwayStory._works_rows` words
  them last, what waits in gold (spec 259).
- **Champions seen (spec 249).** `WorldCast._add_monster` puts a `ChampionMark`
  (`game/entities/champion_mark.gd`) on the sprite of a monster whose `Combatant.champion` is set,
  as it is made or, crowned later (the showcase), at the next scan; `ChampionMark.put_on` makes it
  once, a child of the sprite before its Mirror, and the sprite keeps it as `CharacterSprite.champion`
  (null on any other). It draws a ring of the crown's gold (`ChampionMark.GOLD`, `UiColours.GOLD`)
  round the feet (under the figure, in
  `WorldGlow.LAYER`, breathing by `self_modulate` alone) and, on a child at `World.EFFECTS_Z`, the
  crown (`assets/sprites/effects/champion_crown.px`) over the head and, while the champion fights,
  a 24x2 bar (the area light's dim, filled in its hot) with the crown at its left end. It moves in
  `advance`, which `CharacterSprite.advance` calls first: the bar's place from the body's box (read
  once) and `SpriteBounds.hover`, its fill from `Expedition.battle`'s combatant; it is drawn again
  only when the fill or its showing changes, and hidden once the sprite is dead. `put_on` also
  takes the figure's lit lines `GOLD_SHARE` of the way to that gold (`SpriteLook.set_champion`,
  handed to the figure, its ribbon and its extras: `flash.gdshader`'s `champion_share` and
  `champion_gold`, on lit pixels only, so its dark lines and shading stay), since its kind's lines
  are all but the area's hot light. The bits its `MonsterLife` draws (a Deep Horror's eye, a
  Spider's dots) are in the light of the area too, so the life draws in `ChampionMark.life_look`,
  the same shader with only the gold set. `ChampionMark.take_off` undoes all of it. Names over a champion (`AbilityEffects._place_name`) stand
  `ChampionMark.room_over` higher. `AbilityEffects` hands a fresh `CHAMPION_MET` to
  `ChampionEffects.call_out` (`Champion!` in the area's hot light, 2x, outlined, over the mark and
  clear of the names, in the pool's `champion_callout` budget; while it shows it steps up clear of
  a name that comes to touch it, found by `FxPool.touching`, which makes nothing); `CombatEffects._died` keeps the id of a
  champion that fell, and the motes that follow and the coins that name it are drawn
  `ChampionEffects.GAINS_SCALE` times their size; its gold, the last of its kill's gains, ends it. The `Journal` writes `champion_line` for every `CHAMPION_SLAIN`, stale or not;
  `AwayReplay` counts them into `AwayReport.champions_slain`, a row under the kills. The showcase's
  last moment is `ShowcaseChampion`'s; the four before it, `ShowcaseGuardians`', put the party
  before each guardian and make its move ready.
- **Files belong to `game/`.** `SaveStore` (`game/save/save_store.gd`) is given its path (default
  `user://colony.save`). It writes JSON to `<path>.tmp` and renames it into place, keeping the previous save as
  `<path>.bak`; the temporary file's length is checked first, and one cut short is deleted and `write` returns false.
  `read_accepted`, the only reader, falls back to the backup, then to an empty dictionary, if a file is missing,
  damaged or refused by its caller, and sets a damaged or refused one aside. A bad save that cannot be renamed is
  never made the backup: the next write tries to set it aside again, and failing that writes over it.
- **When the game saves.** Every 30 s and as `Main` leaves the tree, never at the close request too: a second save
  would make the backup a copy of the first. `save_now` puts the save through JSON and `Simulation.save_problems`
  and writes nothing the game would refuse to load; what kept a save from being written, a failed write too, is
  logged once until a save is written again (`Main._tell_trouble`).
- **Settings are apart from the save.** `SettingsFile` (`game/settings_file.gd`) is the one reader and writer of
  `user://colony.settings` (`SoundSettings`' keys and `UiWindows`' places) and of `WindowSettings`' file: `keep` reads the
  file, changes one key and writes it whole beside the real one, then renames it.
- **The journal is the view's, and `Main` saves it (spec 305).** `save_now` adds `Journal.to_save()` under
  `Main.JOURNAL_KEY`, and `_start_play` hands the lines back to `Journal.restore` once the HUD is made: from the save,
  or, after a sleep with the game open, from the HUD that was freed (`_journal_lines`). A line that is not well formed
  is left out; nothing there can refuse a save. Restored lines are kept lines, from `Journal.older_from()` on.
  The end of a replay writes one line (`AwayLine.words`); when a report still open is added to, the line that
  told it is taken out first (`AwayLine.left_out`), as its totals tell it again.
- **Time away (spec 019).** `Main` adds a `saved_at` key (real seconds since 1970) beside the simulation's
  fields when it writes; the simulation ignores it. On starting with a stamped save, `Main.time_away` gives
  the real time since, clamped to 0 to the loaded simulation's `away_cap_seconds()` (8 hours, and 2 more a
  rank of the Colony's Provisions, `Upgrades.away_hours`, spec 226); from 60 s up, an `AwayReplay` (`game/save/`) steps the loaded
  simulation for that game time in 90 ms slices, one a frame (`Main.slice_usec`: several refreshes of the screen long, as what a
  slice leaves of the last is spent waiting; 60% of the frame under a limit below 60 a second, which only the
  driver sets, in the background: so for a sleep with the game open, while a replay after a load, which has no driver yet, takes
  the whole slice in front or behind), draining and counting events into an `AwayReport`,
  while a `CatchUpBar` (on the UI layer) shows. The driver, world, effects and HUD are made only when it ends (`caught_up`), so
  nothing from the time away is drawn, and an `AwayWindow` reports it (`AwayStory` words the rows). No save is written during a replay, so
  quitting part way loses nothing. **Asleep with the game open:** a gap of more than `SimDriver.MAX_BACKLOG_USEC` between two frames
  (Windows counts a sleep in the engine's clock; other systems may not) emits `time_dropped`, and `Main` plays the whole gap
  the same way on the live simulation: it saves with a stamp that far back, frees the world, the HUD and the UI
  layer (`_end_play`) and makes them again after. Whatever `_start_play` makes, `_end_play` must free. A report
  still open is added to (`AwayReplay.add`). A sleep behind the bar is a gap of more than a minute between two
  slices (`Main._catch_up`): it makes the time being played longer, under the same cap (`AwayReplay.extend`). The
  session outlives a sleep: `Main` takes the HUD's `Tally` and the defeat note's `Streak`, has the replay count its
  events in both (`AwayReplay.count_with`) and hands them to the next HUD (`TallyWindow.take_up`). Tests set `away_seconds_override`; a run with no `save_store` never replays.
  Watching changes nothing (spec 023): the expedition's reads (`chambers.monsters_in`,
  `chambers.is_populated`, `chambers.quest_in`, `chambers.guardian_of`, `work.quest`,
  `work.worker_id`, `work.progress`, `hero_position`, `chamber`, `hash_parts`) never change the state
  hash, so a watched game and the same game run headless stay hash-equal. A chamber's record
  (`ChamberState`, kept by `Chambers`) is made only by stepping, when the party fights or meets a quest
  there (`Chambers.record` and `fill`); a read works out the visit the chamber is on and takes its
  monsters from a roll cache outside the hash. `Chambers` is handed what its answers depend on: the
  area and its labyrinth (`enter`), the expedition's stream, and, set by `Expedition` as it steps, the
  tick and the chamber being fought in.
  Monster ids come from where the monster waits (`Expedition.monster_id`: depth, chamber, visit and place in
  the encounter), not from the order anything was asked for.

## The course

Spec 088. Every `LabyrinthLevel` has a `course`, a `StageCourse` (`sim/labyrinth/stage_course.gd`): the
line a party walks through that stage, built with `begin` and `line_to` from straight runs (level along
a floor, or straight up a ladder), each run in a chamber or in none. A place on it is a **distance**
from its first point. The course knows its two ends (`start`, `end`), where a party from the stage
before arrives (`entry`) and where the way on leaves (`exit`), and answers every question about place:
`point_at` (feet in world tiles), `heading_at` (1 right, -1 left, 0 on a ladder), `on_ladder`,
`chamber_at`, `stretch_of` (the first and last distance inside a chamber) and `distance_in` (the
distance of a world column on a chamber's floor). Feet at column c stand on the tile from c to c + 1:
where two level runs meet, the point belongs to the run on its right, and where a ladder meets a floor,
to the floor.

`Expedition.x` is the party's distance along the course of its stage, and `Expedition.facing` the way
it travels along it (1 toward `end`, -1 toward `start`), not a direction in the world. The expedition's
scripts (`sim/expedition/`) take every place from the course and from a chamber's own rectangle
(`LabyrinthChamber.floor_columns`, `floor_row`): a party revived, loaded or arriving stands at `entry`
facing `exit` (`Arrival`); sent on it walks to `exit`, sent back to `entry`, and at its target from one
end to the other; the guardian's chamber is the one `exit` is in, and the chambers `entry` and `exit`
are in are otherwise always empty (`ChamberRules`); under Hold it turns one tile of course short of the
guardian's chamber's stretch. A fight stays in world columns on its chamber's floor row: the heroes
enter from the side the course brought them (`PartyPlaces.world_facing`), and after a win the anchor is
at `distance_in` of the front hero's column.

On the levels `Labyrinth` makes, the course is the floor row and the distance is the world column, from
the first chamber's first floor column to the last chamber's last, with `exit` the middle of the shaft
down and `entry` the middle of the shaft from above (at depth 1, the middle of the START chamber); a
climb between stages keeps `x`, the shaft being one column through both. `LabyrinthLevel.floor_y`,
`tunnels`, `shaft_down`, `shaft_chamber()` and `Labyrinth.shaft_column()` describe only that shape and
are read by `game/` alone: nothing under `sim/expedition/` names them. The world (`game/world/`) reads
no column from `Expedition.x` and no screen direction from `Expedition.facing` ("The party on a winding
stage", below), and the showcase, when it cuts the party to a place, writes a course distance and the
way along the course (`ShowcaseCuts.stand_before`: so far before a room's `stretch_of`, going on).

## Winding stages

Spec 089. A `Labyrinth` has a `shape`, given when it is made: `FLAT` or `WINDING`.
`Simulation.new(seed, shape)` passes it on, `Simulation.from_save(data, shape)` too, and every area's
labyrinth has the first one's (`AreaTravel.labyrinth`).

**The game plays winding stages** (spec 092). `Main.STAGE_SHAPE` is `WINDING`, and `Main` gives it to
both: a new game, a loaded save and so the replay of time away (`AwayReplay` steps the simulation
`Main` loaded) are winding in every area, and the showcase, which runs a `Main`, is too. `FLAT` is only
the default of `Labyrinth.new`, `Simulation.new` and `Simulation.from_save`, kept for the tests that
make their own simulation and for `python tools/dev.py sim` without `--winding`; nothing a player sees
is flat. The view draws a winding stage ("A winding stage on screen", below) and everything in the
world stands in its own room on one ("The party on a winding stage").

A winding stage is made by `WindingStage` (`sim/labyrinth/winding_stage.gd`) from the level's own
stream alone, so it lines up with no other stage. It lies in a band `Labyrinth.band_height()` (32) rows
tall, `LabyrinthLevel.band`, with three floor rows 10 apart. Its route is two or three **runs**, each a
row of 2 to 5 rooms and the tunnels between them on a floor of its own (7 to 10 rooms in all, on
neighbouring floors, going down in some stages and up in others). The first run is walked one way, the
next the other way, and a ladder stands in the columns the last room of a run shares with the first
room of the next, two tiles inside both rooms' walls and far along the room it leaves.
`LabyrinthLevel.chambers` is in route order, `tunnels` too (one for each pair of neighbours on a
floor), `ladders` holds each ladder from the row under the upper room's floor to the lower room's floor
row (so it runs down through the lower room, the one overlap among `open_rects()`), `floor_y` is the
first room's floor and `shaft_down` has no area. The kinds are rolled as a flat level's: the first and
last rooms are plain (stage 1's first is the START), at most one vault.

The course starts at 0 at the far wall of the first room and runs through every room, tunnel and
ladder to the far wall of the last; `entry` and `exit` are doors 2 to 5 tiles inside those walls. So
the first room is the one a party arrives in and the last the one the way on leaves from, which a
guardian holds on its stages. From `entry` to `exit` is a little over twice a flat stage's walk.

**Changing stage** (`StageCrossing`, `sim/expedition/`). Flat stages are joined by a shaft: the party
climbs its rows and keeps its `x`. Winding stages are joined by doors (`StageCrossing.by_door`): the
party is CLIMBING for as long as `Labyrinth.LEVEL_HEIGHT` rows take (the climb's rows are counted,
`LEVEL_HEIGHT` a stage, not measured between the floors), then stands at the next stage's `entry`
facing its `exit`, or, going back, at the stage before's `exit` facing its `entry`.
`ClimbProgress.share` runs from 0 to 1 over it. For the first half every hero is where it left from, in
line behind the anchor, and from half way where it lands (`StageCrossing.feet`); a party that falls on
the way lies where it left from. Hold turns a party on its way back to a living guardian
(`StageCrossing.turn_back`): it is then leaving the stage before by its `exit`, as far along as it had
come.

`Expedition.monster_id` leaves room for 8 chambers a stage, so a winding stage's rooms 8 and 9 share
ids with rooms 0 and 1 of the next stage. No two of those are in one fight, and the world shows one
stage at a time, forgetting a stage's monsters as it leaves; the span has not been widened.

## Side paths and caches

A winding level has up to three **side paths** (`LabyrinthLevel.side_paths`, `SidePath` in
`sim/labyrinth/`), fitted after its main route by `SidePathLayout.fit` from a stream of their own
(`side/<depth>`), so the route, its rooms and its course are what they are without them. Each leaves a
room that is neither the first nor the last, one a room: by its own ladder to a cache room on a
neighbouring floor, or along the room's floor to a wall nothing joins and through its own tunnel. A
level where none fits has none (none has been seen with fewer than one). The cache room is a
`LabyrinthChamber` of kind `CACHE` with index -1: it is not in `chambers`, holds no monsters and no side
quest. `side_rects()` and `side_ladders()` are what a view cuts out of the earth and draws beside the
route's own.

| Field | Is |
|---|---|
| `gate` | The id of its `GateDef` (`data/gates/`): the microskill that opens it and the seconds it takes |
| `at` | Where it leaves, as a distance along the main course |
| `course` | Its own `StageCourse`, from 0 at `at` to the cache room's far wall |
| `gate_at` | Where the gate stands on that course: 0 at a ladder, the tunnel's mouth otherwise, at least 2 tiles from the route's ladders and doorways |
| `room`, `tunnel`, `ladder` | The cache room and the one of the two that joins it (the other has no area) |

**Walking one** (`SidePathWalk`, held by the `Expedition`; the questions anyone may ask are
`SidePathRules`). Travelling on the main course, a party that reaches `at` with the cache full and a
living hero with the gate's microskill turns off: `Expedition.side_path` is the path's place in the
level's list (else -1), `x` is a distance along the path's course and `PartyPlaces.course(run)` is that
course, so everything that places heroes goes on working. A party not moving along the course this
tick reaches nothing; and the room a path leaves comes first: reached before that room is entered and
clear of monsters, the path waits, and the party walks back to `at` once it is. So does a path a won fight carried
the party beyond (`SidePathWalk.fought_past`, from where the anchor stood as the fight began to where the party
gathers), unless it is ordered to press on. It walks to `gate_at`, is WORKING for the
gate's seconds (`GATE_STARTED`, then `GATE_OPENED`; `work.quest()` is empty), walks to the far wall,
opens the cache as its anchor steps onto the cache room's floor (`CACHE_OPENED`, then `GOLD_GAINED`,
`XP_GAINED` for each hero going down, fallen or not (spec 222), and `RESOURCE_GAINED`, then perhaps `ARTIFACT_FOUND`: "The roster",
below), walks back and stands at `at` again facing
the way it was going. `chamber()` is the cache room while the anchor is in it and null on the rest of
the path. With nobody able the party walks on and `GATE_SEALED` is told once for that gate until the
party next arrives on the stage. An opened cache is passed for `SidePathRules.REFILL_SECONDS`; a wipe or
a change of stage does not fill it, a journey to the area does. A target asked for on a side path waits
until the party is back on the main course. Nothing of this is saved: a loaded party stands on a main
course with every cache full, and the state hash gains a part only once a party has turned onto a side
path.

**On screen.** `LabyrinthView` cuts `side_rects()` out of the earth with the route's rectangles
(`is_open`, `open_rects_near`) and draws `side_ladders()` as it draws the route's; `World` gives a
hero's `LadderRoute` both lists, so a hero climbs a side ladder in its column; `AmbienceClearings`
keeps props off a side ladder's columns and the column by a side tunnel's mouth.

**Gates and caches on screen** (spec 094). `SideProps` (`game/world/side_props.gd`, a child of `World`
beside `QuestProps`) gives every side path of a built stage two sprites, found by id as a quest's
prop is (`assets/sprites/props/<gate id>.png`, `cache.png`), each sheet with a `closed` and an `open`
part: the gate at `course.point_at(gate_at)` and the strongbox at the middle of the cache room's floor.
What they show is read from the state on every scan, never kept from events: a cache is closed while
`SidePathRules.is_full`, and a gate is open while its cache is empty or the party is on that path past
`gate_at` (a `GATE_OPENED` heard covers the tick it stands on it), so a stall or the time away leaves
them true. Each gate and cache is a `SideProp` (`game/world/side_prop.gd`, the sprite itself) that
answers for itself: `SideProps.gate_at(stage, index)` and `cache_at` hand it out (never null: a
place with none answers one of two props kept out of the tree, a gate and a cache, each the same
object every time, its `sprite` null), and it answers
`spot`, `is_open`, `glint_part`, `is_glinting` and `has_draught`. `QuestProps` works a gate as it
works a prop (`SideProps.worked`, a `GateWork` made once: its `spot`, `side`, `height` and `name`;
the worker beside it on the side the heroes behind it are, the bar, the name); `PropGlints` is the one glint both use, on a
quest's prop and on a full cache out of the light. The gains of the tick a cache opens leave from it
(`SideProps.gains_from`, asked by `CombatEffects` and `ResourceEffects`); `QuestEffects` bursts its
sparks under the quest budget and raises `Needs a <microskill>` from a sealed gate; `SoundPlayer` plays
`gate_open` and `cache_open`. A closed gate under the mouse shows `GateTip`, drawn in the world over
the gate (the world polls its own viewport's mouse: `WorldView` passes no mouse events in), worded by
`GateTip.who_line`. The ambience dresses each cache room with one torch and a plain room's props, held
apart in `AmbienceLevel.cache_torches` and `cache_props` (a cache room is no chamber of the route, so
it has no index for `props_in`). The target arrow hides while `Expedition.side_path >= 0`.

**In words** (spec 095). `SidePathWords` (`game/hud/`) holds every sentence about a side path: a gate's
and a microskill's name come from their definitions, and `SENTENCES` has one row per gate for what its
opener did, what the status reads while it is worked and whether its name is counted (rubble takes no
"a" and no "s"; a gate with no row is "opened", and counted). `CacheReader` turns the events that follow
`CACHE_OPENED` on its tick into one `Pay`, complete at the `RESOURCE_GAINED` that ends them; the
`Journal` writes its line then, and `SidePathTally` (`Tally.side_paths`) adds it to the area the events
are in. `AwayReplay` counts `CACHE_OPENED` and `GATE_SEALED` by gate into the `AwayReport`,
the quests done by size, the best of them (`best_find`: the larger size, then gold before XP, then the amount)
and each `SKILL_RANKED` (`skill_ranks`). `Goals`
keeps the gates heard sealed since the party arrived on its stage (cleared on `DEPTH_CHANGED`,
`AREA_CHANGED` and `PARTY_REVIVED`, as the simulation tells them anew then) and its microskill goal
prefers a skill that opens one. The goals are made by who knows their part, each asked by `Goals`:
`StageGoals` (`game/hud/stage_goals.gd`) the guardian and the stage, `CampGoal` what the Camp can pay,
`SkillGoals` (`game/hud/skill_goals.gd`) the skills: the one being learned (`learning()`) and the
two about the skills as a whole. `missing()` counts `QUEST_MISSED` by skill and grade while no hero
going down holds the skill (held is `Hero.skill`, learned or not) and forgets the count of one that is held;
it is null unless two heroes going down have learned the same skill (`doubled()`, which the Hero page's
`Nobody carries:` line asks too), and opens one of those. `next_rank()` is asked once there is no learning
goal. They stand last of all, the rank first, as they nearly always apply. Both are
`Kind.MICROSKILL` (the row's picture and the Hero page a click opens), told apart by `Goal.skill`; `Goal.met` is
the sentence a finished goal shows where its own would no longer be true. A rank reached is worded by
`SkillGoals.reached` everywhere, and the journal writes it from `SKILL_RANKED` alone, never from the goal.
The ranks' names, here and in the report and the tally, are `RankWords`'. `PlaceWords.status_text` reads `Expedition.side_path` for the status.

## Pace by depth

Spec 036. How long things take on a level depends on its depth, in `DepthTiming` (`sim/expedition/`), so a new
game is busy and the deep game keeps its slow pace. A depth is stable after
`DepthTiming.stable_seconds_at(depth)`: 60 s at depth 1, growing by the same factor each level to 600 s at
depth 10 and every depth below. `Expedition.stable_seconds` reads that curve at the party's depth; a value set
by hand (a test, the `sim` tool) holds flat at every depth. A cleared chamber refills after
`DepthTiming.respawn_seconds_at(depth)`: 5 s at depth 1, rising evenly to `Expedition.RESPAWN_SECONDS` (90 s)
at depth 10; a beaten guardian's chamber still waits `GUARDIAN_RESPAWN_SECONDS`. Each `ChamberState` knows its
depth for that. A room whose quest was passed by counts the same time from the miss. No room refills round the
party: `Expedition` tells `Chambers.stood` each step which room the party has not wholly left
(`PartyPlaces.room_held`: the anchor's, the one its side path leaves, or the last one until its last hero is out), and
`ChamberState.has_refilled` is the one place that says whether a room has refilled. Reaching level n takes `20 (n - 1) + 6 (n - 1)² n² / 10` XP,
whole-number division (`Hero.xp_for_level`, specs 222 and 229): 22 for level 2, 320 for level 5, 183,282 for
level 24 and 58,807,980 for level 100, `Hero.LEVEL_CAP`, the last; past it the cap's total. A hero at
the cap gains no level, keeps no XP past that total and is told of none (`BenchWork.give`, through which
`Expedition._give_xp` gives every XP, sends no `XP_GAINED`). A kill pays by the level it is killed at (`KillReward`): its XP times
`KillReward.XP_GROWTH` (1.05) and the gold rolled times `GOLD_GROWTH` (1.08) a level past the monster's
base level, each counted as often as the area's deep pay says on that stage ("Areas", below) and rounded
once, before a champion's factor, a vault's and the gold upgrade; `QuestDef.kill_value` grows each monster
alike, so quests and caches follow, though not the deep pay. Every hero going down is given a kill's XP, and
a rune stone's or a cache's, standing or fallen; a fallen one that levels stays at 0 health until revived. `python tools/dev.py sim
--timeline` prints the game time of each first (level 2 and 5 of every hero, depth 2 and 5, the first
affordable upgrade, the first guardian met and beaten), which is how the opening is measured.

## Areas

Spec 049. The labyrinth is a set of areas (`AreaDef`, `data/areas/`), each with its own monsters (and the
stage each first appears at), its guardian and its guardian stage, a base level, and the area whose guardian
opens it. Inside an area the party moves through stages exactly as it moved through depths, and the code
keeps the old names: `Expedition.depth`, `target_depth`, `last_stable_depth` and `deepest_depth` are stages
of the area the party is in. A stage's level is `base level + stage - 1` (`Expedition.level_at`): monsters
are made at that level (`Combatant.from_monster`, growing from `MonsterDef.base_level`, which kept the
numbers of the old `min_depth`), and `QuestDef.reward_at` reads it. Health and damage grow by 12% a level
(`Combatant.DEPTH_GROWTH`), a guardian's damage by 8% (`GUARDIAN_DAMAGE_GROWTH`): what a party can heal grows
by less than 12% a level, and only a guardian's fight lasts long enough for that to decide it.
The timers to become safe and to refill
a chamber (`DepthTiming`) go by the stage number instead, so every area's first stage is safe in a minute.
A chamber holds only
its area's monsters that have appeared by its stage (`EncounterRoll`), and the guardian stands at its stage
and every `GUARDIAN_EVERY` stages after. `AreaDef.validate` refuses an area with no monster from stage 1 (its
fights would be empty) and a first guardian stage that is not a multiple of `GUARDIAN_EVERY` (the goals on
screen look for a guardian only there).

**Deep pay (spec 396).** A kill pays by the monster's kind and level, and an early area's monsters are worth
little at any level: by that alone an hour held in Mossy Hollow gives under a third of the XP of an hour held
at stages just as hard in Ember Deep. So on an area's deep stages a kill counts more than once:
`AreaDef.deep_xp` times in XP and `deep_gold` times in gold from its `deep_stage` on, for good; once up to its
first guardian's stage (`guardian_stage`), so the first way through is paid as the level says; and evenly more
on each stage between (`AreaDef.xp_times(stage)` and `gold_times(stage)`, which `Expedition._reward` hands to
`KillReward`). A guardian's and a champion's kill count like any other. Ember Deep, which the others are
fitted to, has no deep pay (0, 1 and 1), and `AreaDef.validate` refuses an area with one of the three and not
the rest. Quests, caches and drops take no notice of it: they go by the level and the stage alone.
`docs/balance.md`, "After spec 396", says how an hour's pay is measured and how the numbers were fitted.

**Champions (spec 248).** `ChamberRules.monsters_of` hands each visit's rolled monsters to
`Champions.crown` (`sim/expedition/champions.gd`) with a stream forked beside the encounter's
(`<area label>champion/<stage>/<chamber>/<visit>`): from stage 2 on, one roll for the chamber at its
ordinary monsters' count over `Champions.ONE_IN` (40), then one of them, so each is crowned one time
in 40 and never two; guardians never. The champion is the same `Combatant` with `champion` set, 4
times the health and 1.4 times the damage, so the kinds, count, ids and places are as without it, and
a chamber rolled again from the seed (after a load: nothing new is saved) holds the same champion.
`Expedition._start_battle` reports `CHAMPION_MET` for each, `_reward` reports `CHAMPION_SLAIN` and
multiplies the kill's gold by `Champions.gold_times` (3) and its XP by `xp_times` (2);
`ResourceDrops.on_kill` always drops for one, `DROP_TIMES` (2) as much, and `PetFinds` rolls at `Champions.find_one_in` (a tenth of the
one-in). It is one kill to `AreaMastery`. The fighters' hash part already holds the health and damage,
so a run that meets a champion hashes differently and one that meets none hashes as before.

Each area has its own `Labyrinth`: the first area's is the seed's own, every other's is forked under
`area/<id>/`, as are its encounter and quest rolls. `AreaTravel` (owned by the expedition, read as
`Expedition.travel`) keeps the open areas, every other area's safe and furthest stage, each area's labyrinth
and a journey. `Simulation.set_destination(area, stage)` asks for one, and is ignored if the area is not open
then; `cancel_destination` calls off one the party has not left for yet, as the map does when `Go` names the
area the party is in. Once the party is out of any fight or quest and standing, it leaves (`JOURNEYING`; a rest it
leaves ends with `REST_ENDED`). The journey is a rest: the heroes heal as `AreaTravel.JOURNEY_SECONDS` of
resting would, and the fallen stand. That long after it left, it arrives at the start of the stage asked for
or the area's safe stage if that is nearer, with the stage asked for as its target (or a target chosen on the
way), every chamber fresh, and `AREA_CHANGED` then `DEPTH_CHANGED`. A destination asked for on the way turns
it there and starts the journey again. While it is on its way, `Expedition.area` names the destination and
`Expedition.place` the area it is leaving, whose labyrinth it still stands in. Beating an area's guardian at
its guardian stage for the first time opens the areas it opens, each with `AREA_OPENED`.
`Simulation.labyrinth` is the labyrinth of the area the party stands in. Monster ids do not name the area, so
the view changes area when it reaches `AREA_CHANGED` among the events, never from the live state ahead of
them: the world shows the new labyrinth then, and the journal and tally keep the area the events are in
from that event, as the defeat note does. The screen names a place as an area and a stage (`PlaceText`,
`Mossy Hollow 3`).

## Resources

Spec 052. Each area names one resource (`AreaDef.resource`, a `ResourceDef` under `data/resources/`; its
icon is its part of `assets/sprites/ui/resource_icons.px`). `ResourceDrops` (`sim/expedition/`) gives it:
a monster killed drops some with `DROP_CHANCE` by its size (small 0.3, large 0.8, a guardian always), as much
as `ResourceDrops.amount_at(size, stage)` (1, 2 or 6 on stage 1, a quarter more each stage on), and a quest
finished pays a large monster's drop. Each kill's roll is its own stream,
`fork("<area label>resource/<monster id>")`, so a drop takes nothing from any other roll and leaves nothing to
save. `Party.resource(id)` holds the counts; `RESOURCE_GAINED` reports a drop (the source, the resource's
position in `Content.resource_ids()`, the amount). Each `UpgradeDef` names a resource: from
`resource_from_rank` (3) on, a rank also costs `resource_cost_at(rank)` (growing by its own
`resource_growth`, apart from the gold's `cost_growth`), and `Upgrades.can_pay` is the one rule
the buy, auto-buy, the shop and its marker, the goals and the `sim` tool share. A rank whose gold is
held but whose resource is short is still paid (spec 223): each one missing costs
`Upgrades.SWAP_RATE` (4) of the other resources, the most held first (`Content.resource_ids()`
order on a tie), never a resource's last one. `can_pay` (and `has_resource_for`, which ignores the
gold) sums what the others can spare without building anything, as it is asked every tick;
`Upgrades.payment` names what a buy takes, resource id to count, and is asked only by the buy and
by a Camp row whose words change (`Short 7 old bones: pays 28 embers`). A rank paid wholly by a
swap would make a rank count lie about which resources were found, so the camp keeps them: at the
start of each step (`Camp.apply`, before any command can spend) it notes every resource held, and
`Camp.has_gathered` answers from that and what is held now. The save's optional `gathered` lists
them (`ResourceSave`); a save without it was made before swaps and answers by the older rule (held
now, or an upgrade naming it bought past `resource_from_rank`). With no resource held and no guardian beaten the state hash is
what it was, so the recorded hashes changed only where they now include resources.
`AreaTravel.guardians_beaten` keeps the areas whose guardian has been beaten at least once
(`AreaTravel.is_beaten`); the area map reads it.

**The Colony's shelf** (spec 225). An `UpgradeDef` stands on a shelf (`shelf`, `CAMP` by default or
`COLONY`), may wait for an area's guardian (`opened_by`) and may be priced in every resource
(`every_resource`: each rank costs `resource_cost_at(rank)` of each resource, `resource` empty).
`Upgrades` is not given the expedition: `AreaTravel`, as it is made, hands it its
`guardians_beaten` (`Upgrades.see_beaten`), and `Upgrades.is_open` reads that, so a guardian
beaten or a save loaded opens what it opens at once with nothing to save. A closed upgrade is not
`can_pay` nor `has_resource_for`, so the buy, auto-buy, the shop, its tag, the goals and the defeat
note all pass it by. One priced in every resource is covered when what the others can spare (all
but each one's own price and its last one) pays `Upgrades.swap_rate()` for each one short all told;
`payment` takes the most spare first. `swap_rate()` is `SWAP_RATE` less the ranks of upgrades
raising `SWAP` (Trade Post), never below 2. Every XP a hero is given goes through
`Expedition._give_xp`, which multiplies it by the `XP` stat (Deep Lore). The state hash lists the
Colony's ranks after the Camp's only once one is bought, and the Foragers' and Provisions' (spec 226)
in a part of their own only once one of them is.

The bench at work (specs 226 and 398). `Expedition.bench`, a `BenchWork`, gives any hero its XP and the
events of its levels (`give`). Told each time the four have been given XP (`keep_up`: a kill's in
`_reward`, a quest's in `QuestWork`, a cache's in `SidePathWalk`), it gives each benched hero with less
than the least any of the four has just what it is short of that, on a trip or not, and one with as much or
more nothing: nobody at camp is behind, and none is ahead by it. That `XP_GAINED` has its `flag` set, so a
reader of a reward (`CacheReader`) counts the four alone; the journal writes nothing of a benched hero's
levels, talent points and microskills, and the `SoundPlayer` plays nothing for them.
Two more Colony upgrades raise `FORAGE` and `AWAY`. Every resource the party is given passes through the
`BenchWork` too (`ResourceDrops._give` asks `forage`): times one and `Upgrades.forage_bonus(benched)`, worked in
hundredths, what is left over kept for that resource and added to its next. The kept hundredths are
saved (`forage_kept`, `ResourceSave`) and in the state hash only while one is kept. Provisions lengthens
the time away (`Simulation.away_cap_seconds`). The Buildings tab is as tall as the Upgrades tab and holds
its six rows whole; both scroll only in the smallest room with the Camp opened over hero windows, which stand
it lower. The Camp window's Buildings tab lists the
shelf (`ShopWindow.Page.COLONY`); the journal tells of an upgrade opened once, on the guardian
slain that opened it. On screen, the `Purse` (spec 061) shows
the counts and `ResourceEffects` (made by `CombatEffects`) sends a drop's icons rising from the monster to it.

**Area mastery** (spec 227). `Expedition.mastery`, an `AreaMastery` (`sim/expedition/area_mastery.gd`,
holding the expedition by a `WeakRef` as `BenchWork` does), counts the monsters killed in each area
(`count`, from `Expedition._reward`, after the kill's gold and drop; a guardian counts
`GUARDIAN_KILLS`, 10). An area's rank is the highest `n` up to `RANKS` (20) with
`KILLS * n * n` kills (`rank`, `kills`, `next_at`), and `bonus(area)` is `1 + SHARE * rank`
(`SHARE` 0.04): a kill's gold, a gold quest's and a cache's are multiplied by it after the gold
upgrades, and every resource the party is given there by it and the foragers' share together
(`BenchWork.forage(id, amount, share)`: the two shares in hundredths multiplied exactly, the
hundredths left over kept as the foragers' are, what is under a hundredth let go). XP is not touched. Each rank gained is `MASTERY_GAINED` (the rank, with
`target_id` the area's place in `Content.area_ids()`); the journal writes `Journal.mastery_line`
(`Mossy Hollow mastered to rank 3: +12% gold and resources there`), in the ticker only for a fresh
event, and the away report keeps the rank each area reached (`AwayReport.mastery_ranks`, a row of
`AwayStory` in the same words). The Map's rows show the rank, a `MasteryBar` toward the next (`AreaMastery.share`) and
`+12% found here` (`AreaMapRow.show_mastery`; at rank 0 what rank 1 gives, `next +4% found`), the kills in that line's tooltip; the window's
`ShownValues` sees the rank and the bar's filled pixels, never the kills. `AreaSave` keeps the
optional `mastery` (area id to kills; an unknown area or a count that is not a whole number of at
least 0 is refused by name, `mastery.claypits`); a save without it has none, so the version stays
13. The kills are a part of the state hash only once an area has one.

## Talents and paragon

Every class lists four abilities, and a hero learns things one way: its talent points buy the nodes of
its class's `AbilityTree` (Abilities with augments, below). A `Hero` keeps the nodes it took, in order,
and, in `Hero.paragon` (a `Paragon`), the paragon points it put into each `TrainingDef.Stat`; neither
unspent count is stored:
`AbilityTree.points_at` (one a level after the first, until every node is paid
for at level 24) and `TalentRules.paragon_at` (`AbilityTree.paragon_points_at`: one a level after that)
less what was spent. `Hero.combatant()` hands the fighter its loadout. Of its ready actions with a
target, a fighter uses the one ready the longest; a tie goes to the one it used least recently
(`Hero.used`, the hero's order of use, which every combatant of the hero shares and the battle moves an
action to the end of; saved as `used`), then to that order (`BattleAbilities.choose`). After an action its
next swing is a plain strike (`Combatant.swung_since_action`). Each level adds the class's
`health_per_level`, `damage_per_level` and `heal_per_level` (0 for one that heals nobody;
`Combatant.from_hero`). `Hero.combatant()` also multiplies its
damage and healing, maximum health and attack speed by `1 + points * TrainingDef.per_rank` (3%) of
Power, Toughness and Quickness, after the camp upgrades. Attack speed shortens the wind-up and the wait
after it alike (`Combatant.quicken`); a wait need not be whole ticks, and what rounding one leaves is put on
the next (`Combatant.take_wait`), so haste, slow and Quickness are what they say over a fight. Whatever makes
a hero stronger in the middle of a fight, a level, a paragon point, an upgrade or a draught, reaches its
fighter at once by one way, `Combatant.grow_into(hero.combatant(), heals)`; a node taken waits for the next
fight. A fresh start
(`reset_talents`) costs `Training.reset_price(hero)`, a price per level times the hero's level, is
refused while `Expedition.battle` is set, and leaves paragon points alone. Events: `TALENT_POINT_GAINED`
(from `Expedition._give_xp`, beside the `LEVEL_UP` that earned it), `TALENT_TAKEN` (with `ability_id`),
`PARAGON_SPENT`, `TALENTS_RESET`. Auto-buy never spends a point.
`AbilityDef.Condition.OTHER_ALLY_BELOW` is `ALLY_BELOW` without the fighter itself (no ability uses it now). A use is an `ABILITY_USED` with the fighter as source, strike boosts
included; `Battle.record_use` sends it and counts it in `Combatant.uses` (cleared by `reset_abilities`).
`TalentSpender` (`tools/godot/`) is the headless run's way of spending (`dev.py sim --spend-talents`, and
`dev.py parties` for a hero in no simulation):
for each point, the first node of `AbilityTree.open`, and every paragon point into Power. An
`AbilityEffect`'s damage is its multiplier times what its `damage_from` names: the fighter's damage, its
healing power (the Cleric's Judgment, Consecrate and Sunburst) or the damage a hero has kept (`Scale.KEPT`,
"Abilities in combat").

## Abilities with augments

Every class lives by the shapes spec 124 added: the Tinker (spec 136), the Witch Doctor (spec 137), the
Bard (spec 138), the Knight, the Rogue, the Mage and the Cleric (spec 139). A class lists four abilities (`HeroClassDef.abilities`, `ABILITIES`), all actions, each of one
class only. Each holds five augments (`AbilityDef.augments`, `AUGMENTS`; an `AugmentDef` is a sub-resource
of its ability's `.tres`): an id, a name, a line, the augment of the same ability it `needs` (or none), the
effects it `adds`, the tiles it `widens`, the share by which it `strengthens` the ability's own `DAMAGE`,
`HEAL` and `REPEAT` effects, and whether it `crits`, which makes the own `DAMAGE` effect that lands last
critical. An augment does nothing else: `AbilityDef.augmented(taken)`
gives a copy with the taken augments' effects after its own, in the order the augments stand, and every
effect whose radius is above 0 (the added ones too) wider by their sum; two that strengthen multiply, and
what an augment adds is neither strengthened nor made critical by another. With none taken it is the ability
itself. The copy holds no augments, so augmenting it again changes nothing. `AbilityDef.validate` refuses a tree that is not five, a shared id, a need outside the ability, on
itself or in a loop, an augment that changes nothing or strengthens or crits an ability with nothing of its
own to change so, and an added effect that fails its own check or lands
on the wrong side (the same checks as the ability's own effects); `HeroClassDef.validate` refuses a list
that is not none or four, a repeat, a passive, an id that is not an ability, one without five augments and
one another class lists, and what of its abilities can do nothing for it (`DefChecks.idle_problems`).

`AbilityTree` (`sim/party/`) holds the rules. A class's nodes are its abilities after the first and every
augment, 23 (`<ability id>.<augment id>` for an augment); the first ability is known from the start.
`open(class_def, taken)` offers an ability not yet known, and an augment of a known ability, not taken,
whose need is taken. `points_at(level)` is one a level after the first, up to the node count (all paid
for at level 24); `paragon_points_at(level)` one a level after that. `loadout(class_def, taken)` is what a
hero with those nodes fights with: the first ability and each taken one, in the class's order, each
`augmented` by its taken augments.

Spec 126 makes a hero live by them. `Hero` asks `AbilityTree` in `talents`,
`talent_points`, `can_take`, `take_talent`, `set_talents`, `reset_talents`, `paragon.points` and
`combatant`: its nodes are `AbilityTree` nodes, a node may be taken with a point when `open` offers it,
and it fights with the `loadout`, which the hero keeps and builds again only when `talents_changed`
moves (an augmented ability is a new resource each time). `TalentRules.paragon_at` and
`level_pays` answer by `AbilityTree`; `Hero`, `Expedition` (`TALENT_POINT_GAINED`, at levels 2 to 24)
and `TalentSave` ask them. A hero saves its nodes in the order taken as `talents`, its `used` (which
may hold its first ability) and its paragon; `TalentSave.check` replays the nodes and refuses an id
that is not one of the class's, a repeat, an augment before its ability or before the augment it
needs, and more nodes than the level pays for, and its paragon spent may not pass
`TalentRules.paragon_at`. `TalentSpender` takes the first `open` node on each point.

Spec 127 gives a hero its Talents tab, `HeroAbilitiesTab` (`HeroWindow.abilities`). Its top row
(points, Reset, the question and its two answers) and the paragon medallions under the columns are
`TalentPoints` (`HeroWindow.points`, and the tab's `points`): it builds those controls on the tab,
keeps the question asked (`Ask.RESET` or `Ask.LEARN` with `asked_node`), words the points line from
`AbilityTree` alone (`points_text`, `last_paying_level`), and the tab connects the buttons.
`HeroAbilitiesTab` lays four columns side by side, each an `AbilityNode` head (the ability's `UiIcon`
picture, or a frame filled with the class's colour (`ClassTint`); its name; `Known`
or `Learn: 1 point`) and five `AbilityNode` rows, ordered so an augment that needs another stands
directly under it one `INDENT` further right (`_ordered`), joined by a line the tab draws (`joins()`).
The tab copies no rule of the tree: it asks `AbilityTree`'s read-only statics (`node_of`, `ability_of`,
`augment_of`, `is_known`, `still_needs`, `last_paying_level`, `next_paying_level`), and a name too wide
for its line is broken once, as the node is built (`AbilityNode.broken`, inside a word if need be). An
`AbilityNode` has four states (`TAKEN` with a tick, `OPEN` pulsing, `OPEN_NO_POINT` steady, `CLOSED`
with a padlock), draws itself and emits `clicked`; a click on an open node with a point asks
`Learn <name>?` in the top row, and `Learn` sends `Training.take_talent`. A node taken goes to
`HeroWindows._on_node_taken`: it bursts on that hero's tab when the tab is open, and a banner names it
with the first sentence of its line, under its ability's picture (`Tinker learned Cluster` /
`Three small charges pop on the floor where it lands.`). `HeroAbilitiesTab.title` is a hero's title on its window and its
roster card (its class), and `kind_text` an ability's kind on its card. The made-up four-ability class
the tests use is `FourAbilityClass` (`tests/support/`).

The words name nodes by their names and never a path or a rank: the journal tells every node taken
(`The Tinker learns Cluster, for Gadget Lob`), the frame tip and the titles are the class alone and
`PictureSpecimen` groups a class's four abilities. The showcase has a moment for each finished class
(`tinker_actions`, the class's id before `Showcase.CLASS_MOMENT`), which stands in no table: `Showcase.rows` puts
them after `CLASSES_AFTER`, in the classes' order. It gives the class's hero every node
(`ShowcaseClassMoments._begin_class`, at the level that pays the last), hurts the front hero so that one who mends has
someone to mend, keeps an ally at half its health until every ability that waits for a hurt one has been used
(`_hurt_one_for`), and is seen once the hero has used all four; `ability_trees` opens the Tinker's tab and takes a node
with the tab's own `press_node` and `confirm`. A stand-in's window is shown again as its class
(`ShowcaseClassMoments._redraw`).

**The Tinker moves over (spec 136).** `data/heroes/tinker.tres` lists `gadget_lob`, `sentry`,
`scan_beam` and `arc_welder`, its talent tree and its machines gone with their abilities. The
sentry is drawn, not a fighter: it stands again for each of its later landings on one fighter
(`EFFECT_LANDED`, radius 0). `TinkerDrawer` draws all four.

**The Bard moves over (spec 138).** `data/heroes/bard.tres` lists `ballad`, `crescendo`, `earworm`
and `bassline`; its talent tree and its fifteen songs are gone (Crescendo's id is kept for a new
ability). All four strike enemies, and the Bard heals, mends and shields nobody: what it does for its
party is haste (Ballad's own, Marching Beat, Held Note, Groove) and might (Crescendo's own, Rousing
Chorus, Standing Ovation, Feel the Beat). Two of one status on a hero are one, as strong as the stronger
and as long as the longer, so an augment adds to a song by being stronger or longer than it. The status
marks every hero already carries show them, and a picture of its own on each ally for each song
(`BardLook._chord`). `BardDrawer` draws all four.
A test that tells of a later landing builds its event with `ColonyTest._effect_landed`.

**The Witch Doctor moves over (spec 137).** `data/heroes/witch_doctor.tres` lists `hex_swarm`,
`pinprick`, `soul_siphon` and `big_juju`; its talent tree, its fifteen abilities and its five totems
are gone. It is a `HEALER` whose swing heals no one (it has no `strikes_mend`): its
healing power only sizes the bleeding and mending its abilities give. Soul Siphon draws three hits from
its target and heals every ally three times as it does. `WitchDoctorDrawer` draws all four. In its moment of
the showcase it stands in for the Cleric: a class a new game does not start
with takes the place of the hero of its role. What every class's data is held to is said once, by
`test_380_every_class` over each class's `ClassTable` (`tests/support/classes/`).

**The starters move over (spec 139).** `knight.tres` lists `cinder_cleave`, `skyfall`, `ember_guard`
and `whirl_of_coals`; `rogue.tres` `crossed_fangs`, `fan_of_knives`, `shadowstep` and `red_thread`
(the last two ids of the old Rogue kept for new abilities); `mage.tres` `star_lance`, `comet_fall`,
`orbit_darts` and `eventide_rift`; `cleric.tres` `judgment`, `mend`, `consecrate` and `sunburst`.
`data/abilities/` holds the classes' abilities and no other; no
class has paths, and a new game's four each fight with their first ability from level 1. The swing of a class with
`strikes_mend` (the Cleric) heals while an ally is below 80%, and holds back what is aimed at an enemy; Judgment,
Consecrate and Sunburst measure their damage from the Cleric's healing power (`damage_from`). On screen each
class's drawer draws its four (below). Their pictures are the four parts of each starter's `pictures_<class>` sheet,
each an older picture kept under its new name. A save holding a starter's old talents is refused and the game starts
new.

**Which effect a later landing is** (`LaterLayout`, `game/effects/later_layout.gd`). An
`EFFECT_LANDED`'s index counts its ability's own effects, then each held augment's adds, in order.
A fight keeps the abilities its heroes held as it began (`Hero.combatant()` at `_start_battle`), so
`ClassDrawers` keeps one `LaterLayout`, which reads every hero's nodes when it hears
`ENCOUNTER_STARTED` and answers from them, never from the live battle (gone in the tick the fight
ends) nor from the nodes now (a point spent mid-fight), and hands each drawer the effect a landing is.
An ability as a fighter holds it, augments and all, is `ClassDrawers.held_by`: the drawers are told of a
use with it, and `AbilityEffects` reads a use's and a blow's effects from it (a push an augment adds is
only there). `LaterLayout` does not: a widening augment copies the effects there, and the drawers tell a
landing's effect by its being the data's own. A push has no event, so `AbilityEffects` dusts the foes its
ability's other effects reached and any the simulation has moved off by half the push since the last frame.

## The roster

The colony may hold more heroes than the four who go down (specs 112 and 390). `Party.heroes` is the four going
down: one hero for each role in the roles' order (`HeroClassDef.Role`: `TANK`, `DAMAGE`, `SUPPORT`, `HEALER`),
so a role's number is its hero's place in the list. `Party.is_one_of_each` alone says whether four are that, for
the roster and the save. `Party.bench` holds the rest in id order, any number of a role, `Party.roster()` is
both, and `Party.hero(id)` finds either. A benched hero does no quest and opens no gate, but it keeps up with
the four's XP (`BenchWork.keep_up`, "The bench at work") and takes talent and paragon commands as one going
down does. The colony holds one hero of each class, since every sentence names a hero by its class.

- **A class is built in steps, and comes into play last.** `Content.hero_class_ids()` gives every class in the data. One
  with its four `abilities` is finished (`HeroClassDef.is_finished()`); one with none is still being built, and has
  numbers, a figure and nothing else. A class is in play (`in_play()`, `Content.classes_in_play()`) if a new game starts
  with it or its `artifact_chance` is above 0, and an unfinished one may not be (`validate()`). Whatever a player meets
  goes by the classes in play: what a cache may hold, the Heroes tab with its count of those still hidden
  (`Roster.is_hidden`, `RosterRow`), the most the camp's rank can reach (`CampRank.most`), and the tools that count or
  measure (`sim`, `parties`, `tools/wiki_media.py`). Whatever shows or checks a hero takes any class: a tool, a scene
  or a test may put one not in play into a party, where it fights and is drawn as every other. Its other files stand
  under its id, and no list names it: its drawer ("Each class's abilities, drawn", below), its pictures
  (`UiIcon.class_sheet`), its moment of the showcase. In the tests, "each hero" is `ColonyTest.finished_classes()` or
  `classes_in_play()`.
- **Artifacts.** A class not in `Party.STARTING_CLASSES` names its artifact (`artifact_name`,
  `artifact_picture`), its chance per cache (`artifact_chance`) and its request (`recruit_gold`, and
  optionally `recruit_resource_count` of `recruit_resource`); `looks_like` names a class it is drawn as
  until it has its own figure (`HeroClassDef.look()`). `ArtifactFinds.on_cache` (`sim/expedition/`),
  called once by `SidePathWalk._pay` after the cache's events, forks a stream for that cache alone
  (`artifact/<area>/<stage>/<side path>/<tick>`), draws one number and walks the classes in play not yet found,
  in the classes' order, adding up their chances: the first whose total passes it is found
  (`Party.artifacts`, `ARTIFACT_FOUND`: source the opener, target the class's place). With no class left
  to find nothing is forked, so no roll, hash or baseline changes while the data has none.
- **Commands.** `Simulation.roster` (`Roster`, `sim/party/roster.gd`), applied in `Simulation.step` after
  the training commands. `recruit(class_id)` pays the request on the next step for a class that waits at camp
  (`is_waiting`: found, and none of it in the colony); the hero joins the bench at the level of the
  lowest going down with that level's XP, every point unspent (`HERO_RECRUITED`: source
  the new id, one more than the largest, target the class's place, amount the gold). `swap(bench_id)` asks
  for a hero at camp to go down in its role's spot, the one change of the four there is. It waits
  (`waiting()`, the heroes asked down by id, saved by `PlansSave` as their classes) for the first step on
  which the party rests at camp, stands up after a wipe or sets out on a journey (`SwapCamp.is_now`); then
  each swap still possible is made: the newcomer stands at full health in the place of the one it replaces
  (`HERO_FIELDED`: source in, target out). `_replaced_by` answers who that is, or nobody: for an id of no
  hero at camp, for one with a gathering trip, out or back with its haul not collected ("Gathering trips",
  under "Saving"), and where the four would not be one of each (`Party.is_one_of_each`). A spot already
  asked for is not asked for again.
- **The camp for a swap.** While one waits (`Expedition.swap_camp.waits`, set by `Roster` alone) the party camps after
  its next won fight, hurt or not, unless it is about to leave on a journey, and any camp made with one waiting
  lasts at least `SwapCamp.SECONDS` of game time, so it is seen. On screen a hero who comes in with a revival fades in
  at its place while the others rise (`FallenParty.revived` asks `RosterArrivals.is_new`).
- **Hash.** `Party.hash_parts` adds the bench and the artifacts only while either holds something.

## The parties, measured

`python tools/dev.py parties` (spec 391) measures what the choice of heroes is worth; `docs/guides/simulation.md`
says when to run it and how to read it. `Party.of_each_role(classes)` works out every party of one hero for each
role from `HeroClassDef.role`, so a new class is measured without a change to the tool, and a test that holds the
parties to a spread asks the same function. It is handed the classes in play; with `--hero=<id>`, the four a new game
starts with and that one, in play or not, which make two parties (one, for a starter). With `--pairs`, as the check asks,
it plays only the few of `PartyStand.few_for_all`, in which every two heroes of different roles meet at least once. The
rest is in `tools/`:

- **`PartyStand`** makes a hero as the measured player's game has it at a level: its points spent by
  `TalentSpender.spend_alone` (the nodes `spend` asks a simulation for), under the Camp of `CAMP`, a table of the
  ranks that player holds as each guardian first falls. An area with no row is refused, unless `--camp=0`.
- **`GuardianFights`** sets a `Battle` up as `Expedition` does: the guardian's room in the winding labyrinth of
  the seed's game, its monsters from `ChamberRules.monsters_of`, the heroes on the side the course comes in from,
  and plays it to the battle's own end. `test_r1_a_fight_is_the_games` compares the two line-ups. Its
  dice are a stream no game draws from, the same for every party and level, so what differs is the party.
  `watch`, for `--heroes`, sets up the same fight or one against three ordinary monsters, and plays a minute of
  it in which no foe can fall.
- **`CountedBattle`** counts what each fighter does as `Battle.record` tells it, so no rule of damage is written a
  second time; a shield's maker is read off the status, which still stands when its `MISSED` is recorded.
- **`parties.gd`** numbers the rows of the whole question and makes those of its `--shard=I/N`;
  `tools/devkit/parties.py` starts the processes and puts the rows back in order. Godot hands over whole numbers
  only and Python does the dividing, so the same command prints the same on every machine with any `--jobs`.
  Who fought whom is read off the battles, not off what was asked for, so a test sees a fight with the wrong
  heroes in it.

## The world's parts and a frame's order

Spec 202. `World` (`game/world/world.gd`) is a frame's conductor: `sync` reads, top to bottom, as
the order of the frame's work, and the jobs it orders are classes it holds.

- **The cast** (`WorldCast`, `game/world/world_cast.gd`, `World.cast`) is who stands in the world:
  it is the `Characters` node, and every `CharacterSprite` under the world is one of its `sprites`
  (by hero or monster id), but a hero leaving the four: `remove_unwanted` forgets it and hands it
  to `RosterArrivals.take_leaving`, and it stays under Characters while it fades out
  (`FADE_SECONDS`), then is freed. It makes the heroes going down and the monsters waiting
  in a built level or fighting (`catch_up`, `scan`), hides those the black still covers
  (`hide_unseen`), downs and raises heroes as the simulation has them (`settle_heroes`), kills
  (`fell`) and takes away (`remove`, `remove_unwanted`, `remove_finished`, `leave` on a change of
  stage or area), and keeps each one's `goals`, `ranges`, and a monster's combatant and floor. It
  holds `StageCast` as `ahead`, so the sprites made for the stage ahead and those of the stage
  left are its own too. `World.character(id)` and `feet_position(id)` stay on `World` and ask it.
  Taking one away emits `forgotten(id)`; the world drops that fighter's wind-up then.
- **The bolts** (`Bolts`, `game/world/bolts.gd`, `World.bolts`): launched from `PROJECTILE_LAUNCHED`,
  flown from `sync` after the sprites, freed as they arrive. `flying` lists them. `Bolt` draws a parabolic path
  to the current target and turns the tail with its tangent. The simulation supplies the flight time. The hero of a
  class that draws its own strike throws none: `Bolts` tells that strike instead ("A class's own strike, drawn").
- **Where the feet are** (`PartyFeet`, `World.party_feet`): a hero's place as the simulation has it
  (at the doorway while the party changes stage), the doorway's, the middle of the heroes showing
  and the leader's id.
- **Room at a guardian** (`GuardianSpacing`, in `_follow`): the heroes' goals are moved out of the fighting
  guardian's body, but for one who lies fallen or is getting up (`FallenParty`): it walks over that one.

A frame, in `World.sync`'s order: the stall and snap flags; the events drained; the state caught
up (the stage shown, the stage ahead, the built levels, `cast.catch_up`); each event shown and
emitted; a change of area; the crossing and the journey's passage; `cast.scan` when due; `cast.settle_heroes` and
`remove_unwanted`; the class drawers; the strikes the classes draw (`bolts.advance_strikes`); the guardians'
looks settled; the camp, the quest's stage and the arrivals; `_follow` (every
sprite's goal and place) and `_act` (walking, sitting, facing); the props; `cast.hide_unseen`; every
sprite advanced (or held by a hit-stop); `cast.show_heroes` and `remove_finished`; the reaches
measured ahead; `bolts.fly`; the party's light; the ambience; the eyes and the marker; the camera;
the passage's light; the bubbles. `tools/godot/perf_steps.gd` holds a copy of this body, call for call.

**A sprite's parts.** `CharacterSprite` plays poses. Its looks are `CharacterSprite.look`
(`SpriteLook`): the status's wash and fade, a wind-up's glow, a hit's flash, the figure's material
(and the ribbon's and the extras' copies), a Deepglow figure's place over the dark and a hero's rim.
A look is handed to the shaders only on a change and only while the sprite shows; one given out of
sight is kept and handed once as it shows (`show_due`, from the sprite's visibility notification).
It keeps the path of the sheet the figure is drawn from (`sheet_path`, set as the figure is built and as a
skin goes on), which `SpriteBounds.reach` and `box_of` answer by: no frame searches the sprite's tree.
Its seat is `CharacterSprite.seat` (`SpriteSeat`): how far it sits (`shown`, `snap`) and how far the
rig moved its body (`rig_shift`). A Deepglow sheet's hulls are `SheetHulls` (`CharacterSprite.hulls`):
read once a sheet (`SheetHulls.of`), and for one sprite the floor under them (`tip_lift`, and `stands`: whether
a part is on it at rest, as a staff is).

## Views that follow the party

Spec 113. Every view built for the four going down follows a change of them (`HERO_FIELDED`):
none keeps a hero for good, each keeps a place in the line and shows whoever stands there now.

- **The world.** A hero not going down has no sprite of `World`'s: `World.cast.remove_unwanted` takes it
  away. `RosterArrivals` (`game/world/roster_arrivals.gd`, `World.arrivals`, hearing the events
  itself) is handed the sprite when the change may animate (`take_leaving`) and fades it out over
  `FADE_SECONDS` in a puff (`roster_puff`, in `World.fx`), then frees it; the hero come in stands at
  its place at once (`advance`, before the world moves the heroes), fades in (`WorldCast.show_heroes`
  multiplies by `shown(id)`), puffs and says one of `LINES`. A change heard late or while catching up
  (`catch_up`) changes the sprites at once. `CampView` hands the leaver's place and facing by the fire
  to the hero come in. A hero's sheet, and its picture everywhere, is `HeroClassDef.look()`'s; its name
  is always its own class's.
- **The HUD.** A `HeroFrameView` is a place: on `HERO_FIELDED` the `Hud` calls `show_hero` on each
  frame whose hero changed (no public method added) and re-aims the effects at the frames.
- **Hero windows.** `HeroWindows` holds a window per place (`hero_0` to `hero_3`) and, once a benched
  hero's is asked for (`open_hero`, or as the game starts with a bench), one for the bench
  (`BENCH_ID`, `id_for(-1)`), a hero window in every way. `HeroWindow.show_hero` rebuilds the tabs for
  another hero, keeping the window's place, open tab and height. A benched hero's header says `At
  Camp` with full health. Tab goes round the four only; the bench window closes when its hero goes
  down. Places are held by window, not by hero (`_place_of`); the bench window holds none of them
  and does not count toward them, but has its own default, cascaded on the first place
  (`_place_bench`), so the four place windows sit where they always did.
- **The tally.** `Tally.quests(hero, size)` counts by `QuestDef.Size`; `TallyText.quest_lines` words them, in
  labels the window makes once.
  A blow or a heal is on the line of what its event says dealt it (`AbilityCredit.key`): an ability's name for all
  it did, its later landings too, a status's own, `Strikes` or `Heals` for the ordinary ones and nothing else.
  A hero's blow counts point by point for whoever's it is (`Tally.buffs`, a `BuffCredit`): the buffs of
  others on it (mighty, marked, hasted on an ordinary strike, `SimEvent.is_ordinary`, and keen on a critical
  blow, by how much of its chance to be one was that status's, `SimEvent.keen`) are
  factors, the one who struck keeps the blow divided by all of them, and each giver has its share of the
  rest under `AbilityCredit.BUFFS`. A blow that happens again (`SimEvent.again`) is wholly its user's. The factors
  of a blow on a stopped enemy are taken as it comes (`BLOW_WAITS`) and paid out as the `HIT` of the same number
  (`SimEvent.waited`) falls, once what the stop added is set aside for whoever stopped the enemy. `Tally.observe`
  hands `BuffCredit` each event before `AbilityCredit`, whose `StatusBook` forgets a status as it ends. A tally
  whose blows may be hasted is given the party (`buffs.party`), whose classes say how long a swing is.
  Counts stay by hero id for the session; `HERO_FIELDED` clears only the incoming
  hero's last fight. `TallyWindow` rows are places too (`_row_ids`, a press opens the row's hero).
- **The journal** writes `ARTIFACT_FOUND`, `HERO_RECRUITED` and `HERO_FIELDED`.

## Zones on screen

Spec 054. The simulation still stacks an area's stages as bands of one labyrinth and climbs a shaft between
them; the view shows one stage at a time and never shows the climb. `LabyrinthView.zoned` (set by `World`)
builds only the stage on screen, fills the shafts back with earth, draws a stone doorway where each shaft met
the floor (the way on at `shaft_column(stage)`, the way back at `shaft_column(stage - 1)`) and looks after
the area (`LabyrinthView.area`, `ZoneLook`: one of the four looks by the area's place in the list, each stage
a little darker; the ambience reads it through `zone_look()`). `ZoneCrossing` (a child of `World`) turns the
simulation's own clock into the crossing: the share of the climb done (`ClimbProgress`, a read-only helper
in `sim/expedition/`, added by this spec because `Expedition` is at gdlint's public-method limit), the
journey's `arrive_tick` and the revival tick. The screen is dark from a quarter of the climb to three
quarters, and the world switches to the next stage under it at half (`ZoneCrossing.stage_shown`); the
heroes fade into the doorway as they reach it and stand at the far doorway when the screen opens. Because it
is read from the state, a frame that holds many ticks shows the right stage. The HUD's `CrossingVeil`, drawn
under the rest of the HUD, paints the dark and the title.

## A journey on screen

Spec 300. While the simulation has the party `JOURNEYING` it stands where it left; the view shows it
walking a passage. `JourneyView` (`game/world/journey_view.gd`, `World.journey`) does it with the world's
own hero sprites: while `is_shown()`, `World._follow` puts each at `place_of(id)`, `_act` walks it, the pet is
put behind the last (`place_pet`) and the camera rides with the leader, so cloth, colourways, hats and a
change of the four need nothing of their own.

- **Where it is.** A strip as wide as the camera's band, 64 rows over the labyrinth's first, so the stage left
  stays as it was, out of view. It repeats every `JourneyPassage.PERIOD` columns: a party that has walked
  that far is put back by it with the same picture round it, so a journey turned again and again never ends
  the strip. The `Ambience` is hidden meanwhile (its darkness covers whatever the view shows) and the passage
  has an `AmbienceDarkness` of its own, lit by the party's light and the passage's torches.
- **How it looks.** A `JourneyPassage` is one area's side of it: the area's earth sheet, torches
  (`AmbienceLevel.torch_at`) and their sheen, `AmbienceBackdrop`'s work, and what `AmbienceDresser` stands
  in it from the area's rows. The area ahead's is drawn over the one left, and between 36 and 64 hundredths of
  the way a front goes back along the view from ahead: `journey_passage.gdshader` uncovers the new rock in
  dither behind it, and the lamps go out and catch one by one.
- **When.** It is made `PARTS` parts a frame from the frame the party leaves, shown once
  `ZoneCrossing` is black, the dimming is over and it is whole (after a stall the screen waits in the dark
  for it: nothing is ever made at once), and freed on arrival. Picked up past half way, it starts in the
  light of the area ahead. `ZoneCrossing.update` is told
  when it shows: the dark then lifts, and closes again over the last half second. With no passage shown
  the screen stays black, as in a sync that catches up, which lets the passage go and makes nothing.
- **An arrival is told, not worked out.** `World` changes area on every `AREA_CHANGED`
  (`_arrives_in`, `_change_area`), never by comparing labyrinths: a party turned back to the area it
  left arrives in the same `Labyrinth` object with its rooms filled anew, and the stage, the monsters'
  sprites and the heroes' places are all made anew as for any other area.
- **Turned on the way**, the party walks on. A front under way goes on to its end at its own pace; then
  the area ahead's side becomes the one the party is in, the other is freed, and the new destination's is made.

## A stage's view is built ahead

Spec 195. Building a stage at once took about 100 ms of one frame at level 60 (its tiles 30 to 35, its
decoration 40 to 50, its monsters' sprites 6 to 12), so none of it is done in the frame the stage is
shown. Four things are made a part a frame while the party is still on the stage before, each
hidden until the swap:

- **The picture.** A `StageBuild` (`game/world/stage_build.gd`) makes one stage's node in parts
  (the level, its shapes, its open grid, the node, then a row of tiles at a time, the doorways, the
  ladders); `work(budget)` does up to a budget of them (`LabyrinthView.BUILD_STEPS` a `set_focus`),
  `finish()` the rest at once, to the same node, tile for tile. `World` tells the zoned view which
  stage to make (`LabyrinthView.ahead`, from `StageCast.stage_wanted`, asked every 5 ticks: the stage of
  `ClimbProgress.stage_ahead`, which is where the party climbs to, where it is being revived, or the
  next toward its target, and none where it means to stay), and only once the party is within
  `StageCast.AHEAD_SECONDS` (12 s of game time, by `ClimbProgress.seconds_to_leave`) of leaving for
  it: the whole takes 77 to 95 frames, at most 2.4 s of game time at the game's pace (a level-60
  party's second stage was whole 77 frames after it was begun and 1,040 frames before the swap), and a stage begun on arrival
  was often made for a party that then fell, was sent elsewhere or was held. The node is
  in the tree from the part that makes it, named `Ahead<stage>`, with `visibility_layer` 0: no
  viewport draws it, but its tiles are laid out, which a node hidden by `visible` would do again,
  all at once, in the frame it is shown (7 to 10 ms). A tile layer lays a whole block of 16 rows
  out again in each frame one of its tiles is set, so the rows worked out are kept and set a block
  at a time (`StageBuild.BLOCK`). A call of `set_focus` with nothing to build or free makes no
  list. No answer of the view speaks of the stage ahead and no signal is
  sent; `made_ahead()` says when it is whole. At the swap `set_focus` frees the stage left
  (`level_freed`), shows the one made (`level_built`) and builds nothing; a stage asked for that
  is not whole is finished at once, so nothing is ever seen half-built. One made and not gone to
  (a wipe, a new target, another area) is dropped with neither signal. A stage's node that is left
  is hidden and freed a layer a call, with no build work in a call that frees. Un-zoned (tests,
  the flat world), neighbours within `BUILD_RADIUS` are made the same way and shown, with
  `level_built`, when whole; any question about one (`shapes`, `doorways`, `is_open`, `ceiling_over`,
  `visuals_at`, `open_rects_near`, `built_depths`) finishes it first.
- **The decoration.** `Ambience` keeps one `AmbienceLevel` out of the tree for the stage the view
  has made ahead and places a part of it each `advance` (`AmbienceLevel.begin`, `work`, `finish`:
  eight rows of the lamplight map, the plan, a room's lamps and props, three tries of a room's
  dressing through `AmbienceDresser.begin` and `carry_on`, a cache, the tunnels, one torch's sheen,
  the lists, the motion (`AmbienceMotion`): 52 to 100 parts a stage, each under 1 ms once the sheets are loaded). Out of
  the tree it is not drawn, lit or heard. On `level_built` for that stage the ambience finishes
  and adopts it; for any other stage it builds one at once, as before. The same seed places the
  same decoration either way.
- **The dark's places.** `AmbienceSeen.survey_ahead` lists the next stage's rooms and ways a few a
  frame (`Survey`), and `follow` takes that list when the stage is shown.
- **The monsters.** `StageCast` (`game/world/stage_cast.gd`, `World.cast.ahead`) makes one sprite a
  `sync` for the monsters waiting on the stage ahead, kept in no tree, and the cast takes each by
  its monster's id as it adds the monster; the sprites of the stage left come out of the tree at
  the swap and are freed two a `sync`. A sprite's phase is its place in the count of sprites made,
  so one made ahead is not counted (`CharacterSprite.for_monster_ahead`) until it is taken
  (`count_in`, which gives it and its `MonsterLife` the phase of that moment): every monster sways
  as one built at once does, and a sprite made and never taken moves no other's phase.

A frame with events to show makes nothing ahead. `World.sync` drains the simulation's events before
the state step and sets `LabyrinthView.resting` when there are any: the view then works on and
frees no stage, `Ambience` places and lists nothing, and `StageCast.prepare` is not called. A
fight's frames are the full ones, and the work waits for the quiet frames between them (one frame
in four carries a tick at the game's pace; with a tick in every frame a stage was whole 7 frames
later for it).

The parts are counted, not timed (`StageBuild.worked`, `AmbienceLevel.worked`), so a test can say
how much a frame did. A climb lasts 160 frames at the game's pace and the swap comes at 80. A stage
first wanted less than about 2.4 s of game time from the way on (a target pushed on while the
party stands near it, a wipe) is not whole at the swap, and what is left is finished in that frame.

## A winding stage on screen

Spec 090. The zoned view cuts a winding stage out whole. Everything that asked for
`Labyrinth.LEVEL_HEIGHT` asks the labyrinth's `band_height()` instead, so a stage is 32 rows for a
winding labyrinth and 16 for a flat one, whose picture has not changed: `LabyrinthView.set_focus` takes
the stage from the focus row over it, the level's node holds that many rows and `SURROUND_ROWS` of
earth above and below, and the ambience's open map, exposure map and buried details cover them.

- **Open space** is every chamber, tunnel and ladder of the level (`open_rects_near`), and nothing of
  its neighbours: a winding stage that is built stands alone, so `is_open` and `visuals_at` answer
  earth for the rows drawn round it, whatever the stage above or below holds there.
- **A room is cut to a shape** (spec 100). `RoomShape` (`game/world/room_shape.gd`) is one room as
  drawn: a ceiling row of its own over each column of the rectangle, everything under it open, so some
  tiles of the rectangle are earth and some above it are open. It is drawing only: the simulation's
  room is still `LabyrinthChamber.rect`, the floor is whole, and nothing in `sim/` knows. The shape
  comes from the labyrinth's seed, the stage and the room (`SimRng.fork`), cut by the numbers of the
  area's `RoomCut`, one row of `ZoneLook.CUTS` (reach, step, run width, lean, round corners, raised
  middle, turn, ledge): a new manner is a row there. Three things hold whatever the cut: `STANDING_ROWS` (4) rows
  over the whole floor are open, as tall as the tallest sheet that stands on one (the 64-pixel
  bosses) and a row over a tunnel's mouth and a doorway; a ladder's columns are open for the
  rectangle's height; and nothing opens outside the room's columns, more than `MOST_ROWS` (8) over
  the floor, or beside another place the rectangle does not touch. `StageShapes`
  (`LabyrinthView.shapes(depth)`, null for a flat or un-zoned view, which draw their boxes) holds a
  stage's shapes and its open tiles. **Ask `LabyrinthView.is_open` for the truth of a tile**:
  `open_rects_near` answers a room with its shape's `bounds()`, which holds earth too. Whatever hangs
  from a ceiling asks the shape for its column's (`AmbienceLevel._ceiling_px`); what stands on a floor
  needs nothing, the lowest four rows being open.
- **Ladders** are drawn in each of `LabyrinthLevel.ladders` with the tiles an un-zoned shaft has, the
  top piece standing on the upper room's floor row.
- **Doorways** (`doorways(depth)`) stand where the course leaves (`exit`) and, from stage 2 on, where
  it arrives (`entry`), each centred on `course.point_at` and on the floor of the room that is in. A
  flat stage's stay where its shafts were.
- **The ambience** dresses each chamber on its own floor and ceiling (`AmbienceLevel`), keeping clear
  the columns `AmbienceClearings` gives for that chamber: on a winding stage the ladders that meet that
  room and the doorways in it, on a flat one the two shafts' columns as before. What a room holds by its
  kind (campfire, webs, chest) is `AmbienceRoomProps`'; everything else it is dressed with (spec 101) is
  a row of `AmbienceDecor.TABLE`, one entry per area, stood by `AmbienceDresser` where its rectangle
  meets nothing `AmbienceClearings.standing` names (ladders, doorways, tunnel mouths, gates, the cache,
  a quest prop's place), no torch flame, no other prop and no earth. Decorations are drawing only, give
  no light (but for the area's glowing kinds, under `MAX_GLOW_LIGHTS`) and are rolled from the level's
  seed and the room alone. `AmbienceOpenMap` holds
  the band's open tiles and how much lamplight reaches each. What moves by itself in a level, the dust,
  the drips, the critters, the embers and the glints, is its `motion` (`AmbienceMotion`,
  `game/ambience/ambience_motion.gd`): told as the level is built where each may be, then stepped. The
  level draws it. Its motes are capped by the level's height (`MAX_MOTES` for 16 rows).
- **A room is dark until the party has stood in it** (spec 097). `AmbienceRooms`
  (`game/ambience/ambience_rooms.gd`, `Ambience.rooms`) is the view's memory of the rooms lit on the
  stage shown, a route room by its index and a cache room by `CACHE` plus its side path's place;
  nothing in `sim/` or the save knows of it. `World.sync` ends by calling
  `Ambience.follow_party(expedition, shown stage, arrived, quiet)`, and the memory follows where the
  party is, never events: a room the anchor steps into (`AmbienceRooms.room_of`:
  `Expedition.chamber()`, or the room of the doorway while the party changes stage) lights, its
  torches catching `CATCH_GAP` apart from the nearest to the party, each with a flare
  (`AmbienceLight.swell`), the room's other lamps with the torch nearest them. An arrival (the
  world's first picture, a change of stage or area, a revival heard; the memory also sees for itself
  another stage or another labyrinth) clears the memory and lights the room the party stands in
  whole, with no flare. A sync that catches up on a stall is quiet: what was lit stays lit, the room
  the party stands in now is lit whole with no flare, and the rooms it passed unseen stay dark. A lamp of an unlit room has
  `AmbienceProp.lit` false: `AmbienceLevel` draws a torch's `unlit` part and no flame, throws no
  embers from it, and its light is not in `Ambience.lights()`. The level itself paints only what
  stands still, the brackets and the props, and only when a torch is lit or put out
  (`AmbienceLevel.relit`, which `Ambience` calls when `AmbienceRooms.changes` moves; `repaints`
  counts), with the sheen of each lit torch; what moves has a child each (`Motes`, drawn each frame while there are any; `Glow` for the flames, drawn as a flame
  steps a frame; `Sparks` for embers and glints), `AmbienceLevel.NODES` in all. That list is one array, filled again
  only when `AmbienceRooms.changes` moves, and it is what `AmbienceDarkness` is handed; a frame in
  which nothing catches or flares does nothing for any of this. An `Ambience` never told of a party
  (the demo, a view in a test) has every room lit. Glints are `PropGlints`' own and do not look at
  the rooms.
- **The walls, the air and what answers** (spec 292). Six small classes of `game/ambience/` and
  `game/world/`, all drawing only, all placed from the level's seed:
  - `AmbienceBackdrop` (a level's `Backdrop` child) cuts the holes in the back wall and works the wall in
    patches, in rooms and the route's tunnels. The rims and the work are drawn once with the buried things;
    the node itself draws the holes' masks through `far.gdshader`, which shows the area's square of
    `far.png` by world pixel plus a shift. `Ambience.advance` gives it the view's middle
    (`look_from`): only that shader value moves with the camera, one material an area, and nothing is
    drawn again. A level is drawn over the view's tiles, so the work keeps off what the view draws there:
    ladders, doorways and gates (`AmbienceWays.kept`). A hole is added to its room's `kept`, so no
    decoration stands before it.
  - `AmbienceSheen` bakes one small picture a torch, the edge pixels of the rock in its reach, following the
    bites of the edge tiles; `AmbienceLevel` draws it while the torch is lit (`AmbienceProp.shine`).
  - `AmbienceAir` is a row an area: how the dust motes move and are coloured, and what a step throws up.
  - `AmbienceStirs` is told where the party's light is each frame (`AmbienceLevel.stir`) and answers which
    things it has just come by. A move longer than `PUT` was not walked and stirs nothing. A crypt candle
    it lights stays lit as long as the level's node lives.
  - `AmbienceWays` stands the small things in the route's tunnels (`AmbienceLevel.way_props`).
  - `Footfalls` tells `World._act` when a walking hero's foot comes down; the world passes it to
    `Ambience.tread`.
- **What the party has not seen is black** (spec 099). `AmbienceSeen`
  (`game/ambience/ambience_seen.gd`, `Ambience.seen`) is a second memory beside the rooms', fed by
  `follow_party` from the lit rooms and the level's rectangles only (a room's is the bounds of
  its drawn shape, `RoomShape.bounds()`, or `LabyrinthChamber.rect` with no shape; tunnels,
  ladders, side paths; never which tiles are open): a place is seen if it is a lit room,
  a tunnel or ladder that touches one (`grow(1)` meets its rectangle), or earth within
  `AmbienceSeen.REACH` tiles of those. It keeps one map, a pixel a tile, of how near each tile is
  to something seen; `AmbienceDarkness`'s third rectangle, the Veil (`veil.gdshader`, z `VEIL_Z`,
  over each level's glow), reads it blended between tiles and cut into the darkness's steps, and
  draws black over the rest, but for where the party's own light reaches. `Ambience.light_at` and
  `brightness_at` answer with the veil (`AmbienceMood.unveiled`), and `Ambience.hides(point)` is
  true where the world is drawn black. A room entered comes out over `SHOW_SECONDS`; a lit room
  the party is not in that holds monsters again is forgotten. `AmbienceRooms` never copies the
  refill rule: as the party leaves a room, and as a stall starts or ends, it asks
  `ChamberRules.refill_tick` (read-only) and asks `Expedition.chambers.is_populated` only once that tick
  has passed. A forgotten room's torches go out `GUTTER_GAP` apart and the black
  closes over it in `HIDE_SECONDS`; an arrival or a sync that catches up settles all of it at once.
  The map is one `ImageTexture`, remade only in a frame in which a place fades. What shows in the
  black is drawn at `AmbienceDarkness.HINTS_Z`, over the veil and under the effects: `PropGlints`
  and `UnseenEyes` (`game/world/unseen_eyes.gd`, `World.eyes`), a blinking pair from
  `ambience/eyes.px` at the head of each waiting monster standing where `hides` is true (the
  larger pair for the stage's guardian), redrawn only when a pair comes, goes or blinks.
  `SideProps` shows no `GateTip` for a gate where `hides` is true. A flat labyrinth, an un-zoned
  view and an `Ambience` never told of a party have no veil.
- **The Beacon's light** (spec 262). `BeaconLight` (`game/ambience/beacon_light.gd`,
  `Ambience.beacon`) is the view's copy of `Works.stage(&"beacon")`: `World._ready` sets it up after
  the ambience, and it reads the stage then and on each `GREAT_WORK_RAISED` (a listener, second after
  `HeroLooks`), never in a frame. `Ambience._follow_beacon` compares the stage with the one it last
  lit for, at the top of `advance` and `follow_party`, and hands each step on: the party light's
  reach and core are `PARTY_RADIUS` and `PARTY_CORE` times `torch_scale()` (widening over
  `WIDEN_SECONDS`); `AmbienceSeen.set_reach` lists the level's places again for `seen_reach()`
  tiles, `WIDEN_PLACES` a frame as a stage made ahead is, each kept as shown, then works the
  earth's nearness out from each tile's kept `distance` as the reach widens over `SHOW_SECONDS`; `lights_all()` has `AmbienceRooms.light_all` light every room
  (forgotten by none) and `AmbienceSeen.see_all` lift the whole map, under every place's own share,
  out of the black. `SideProps.gate_glints`, a second `PropGlints`, pulses the gates of the stage
  shown where the seen map is black while `shows_side_paths()` (none while `lights_all()`), listed
  again only when the seen map, the stage shown, the gates or the stage move, in the most
  saturated colour of the gate's baked sheet (found once a sheet; never a `.px`, which an exported
  game does not hold). `PropGlints.in_the_dark` counts the
  wider torch. The first change is applied at once (a loaded save shows its stage on the first
  frame); with the Beacon at 0 every number is today's.
- **The Elder Tree's drift** (spec 281). `TreeDrift` (`game/ambience/tree_drift.gd`, `Ambience.drift`)
  reads the tree's stage as `BeaconLight` does and draws `COUNTS` leaves or petals round the party's light,
  one z under the darkness. Where each is is worked out from the time and the party's place, wrapped in
  the world, so the party walks past them and nothing is kept.
- **The camera** has `WorldCamera.rows`, the world rows its view stays inside (`Vector2.ZERO`: no
  limit). `World` sets it when the stage shown changes, from `WorldCamera.rows_of`: a winding stage's
  band and 4 rows of earth either side, nothing for a flat stage. Inside it the camera follows its
  target up and down as it does sideways.

Tests of the game start `Main` (`ColonyTest.make_main()`), which is winding; a test that wants a
winding simulation or view of its own makes one with `ColonyTest.winding_simulation()` and
`zoned_view()`.

## The party on a winding stage

Spec 091. Nothing in `game/world/` stands on "the level's floor" or reads the party's place as a
column: every place is asked of a room's own rectangle or of the stage's course, so the same code
shows a flat stage (where the answers are what they always were) and a winding one.

- **Places** (`WorldPlaces`, `game/world/world_places.gd`): the feet pixel of a place in tiles, a
  room's floor line, the floor a fight is on (`Expedition.chamber()`'s) and where and facing which
  way the party will be revived (`course.point_at(entry)`, the course's heading there). Waiting
  monsters, fighters, quest props (toward the far side of their room's floor, spec 106) and the revival's camera use
  them; the fallen lie where their sprites fell.
- **Heroes** go where `Expedition.hero_position` says. On a stage with ladders a hero on its feet
  is moved by `LadderRoute` (`game/world/ladder_route.gd`): along its floor, and from one floor to
  another only in the column of the ladder between them, so one that trails round a corner or runs
  to a fight from a ladder never crosses the earth. On a ladder it is drawn walking. Monsters, the
  fallen and every sprite of a flat stage move by its one-floor step (`LadderRoute.step`).
  `World.walked` chooses between the two from the shown stage's ladders, for the heroes and the pet.
- **Facing** on screen is `PartyPlaces.world_facing`: a new sprite, a hero with no one to face,
  the side a hero steps to off a guardian, the side the worker stands by a prop, the camera's look
  ahead. In a room the course walks from right to left the party faces left.
- **The crossing.** While the party changes stage every hero heads for the anchor
  (`PartyPlaces.anchor`): the doorway at `exit` (or `entry`, going back) for the first half, the
  doorway it arrives by for the second, as `StageCrossing` has it; on a flat stage the shaft's
  column on the floor of the stage shown. A hero fades by its distance from that point.
- **The arrow** (`TargetMarker.heading()`) points the way the party travels next along the course
  toward the doorway it leaves by: it looks `AHEAD` (half a tile) along the course, so at the head
  of a ladder it points down (or up) and at its foot along the floor. On the doorway's own floor
  it points at the doorway from where the party is drawn, as on a flat stage. `side()` is its
  sideways part, 0 while it points along a ladder.
- **The camera** follows the leader's sprite up and down inside `WorldCamera.rows` and looks ahead
  the way the party faces in the world. A revival on another stage cuts as the stage shown
  changes, so it lands inside the new stage's rows.

## A camp when they rest

Spec 102, view only. `CampView` (`game/world/camp_view.gd`, `World.camp`) is a child of `World`
beside `QuestProps`, under the characters: four sprites made once (the `campfire` sheet's logs and
flames, a `bedroll` at each end of the line) and reused for every rest. While the expedition is
RESTING it lays the camp out from where the simulation has the heroes as the rest begins: the fire at
the middle of the line on the front hero's floor, each hero there kept at least `CAMP_CLEARANCE` from it,
moved at most `CAMP_REACH` (12 px) and facing it; a hero off that floor stays put, faces it and stands
(`goal_for`, chained by `World._follow` between `QuestStage.goal_for` and `FallenParty.goal_for`;
`facing_of`, read by `World._act`). `World.camp.animate` runs in `sync` before the heroes are placed.
A `REST_STARTED` that `may_animate` allows sets the camp up over `CAMP_SETUP`; a rest found any other
way is whole at once (a rest that ends and another that begins in one frame's ticks: the second's camp is
laid out, `_strike` putting the first's light out), and `World._act` snaps a hero's sit (`CharacterSprite.seat.snap`) on a frame that
snaps every sprite. Packing takes `CAMP_PACK`; the puffs are `&"combat"` particles in `World.fx`. While
the fire burns `Ambience.set_camp_light` keeps one more light in `Ambience.lights()`.

- **Sitting** is a layer of `CharacterSprite`'s pose (`sitting`, eased over `SIT_TIME`, `seat.shown()`):
  the rig shorter and lower about the feet, the head bowed, the weapon laid down behind
  (`SpriteSeat.turns`); a class in `SpriteSeat.HOLDS_ON` keeps hold of its own, which laid down would prop it
  up off the floor. `World._act` sits a hero that stands at its camp place.
- **The fallen of a won fight** lie on while the party rests (`FallenParty.animate` counts RESTING as
  down for a hero; the slain, whom no rest heals, go as after a fight with none). When the simulation has one
  alive again, `WorldCast.settle_heroes` calls `FallenParty.rise_at_camp`, the same rise as a revive in a
  fight, which emits `rose_at_camp`; seen late (`_snap_all`) it is let go upright at once (`FallenParty.let_go`).
- **One revival effect**: `LoopBeats.revival_effect(hero_id)` (two columns of light and
  `REVIVAL_SPARKS` rising sparks at the hero's feet) for `rose_at_camp`, a `REVIVED` and each hero of a
  `PARTY_REVIVED`, each only for an event `may_animate` allows.

## The quest's stage

Spec 106, view only. A quest's prop stands on its room's floor at the column `QuestPlaces.column`
(`sim/expedition/quest_places.gd`) gives it: two-thirds of the way across the floor, the way the
stage's course runs through the room, at least 2 tiles from its walls (the middle of a floor under 6
tiles). Where the course never comes within a tile of there (it leaves or joins the floor by a
ladder, in about one winding quest room in eight), it stands two-thirds of the way along the part of the
course the room has. `QuestPlaces.distance`, asked as `Chambers.quest_place`, is the point of the
course beside it, never more than a tile away, where the party gathers. The view asks through
`QuestProps.spot_in(view, depth, chamber)`, a static that `AmbienceClearings.standing` asks too, so
no decoration stands on a prop or its dressing.

- **Looks** (`QuestLooks`, `game/world/quest_looks.gd`): each prop sheet has three looks, each with
  every state's part (`<look>_<state>`: `iron_open`, `pilgrim_walk_1`), all on one bottom-centre
  pivot. A chamber's look, tint (a palette swap done by a shared `ShaderMaterial` on `COLOR`),
  mirroring (never the door's: its hinge goes on the nearer wall's side) and 1 to 3 pieces of
  dressing (`quest_dressing.png`, clear of every work spot) come from a `RandomNumberGenerator`
  seeded from the area, the stage and the chamber, never the simulation's stream.
- **The stage** (`QuestStage`, `game/world/quest_stage.gd`, `World.quest_stage`, a `RefCounted`
  the world makes): while the party works a quest, `update` (called in `sync` before the heroes
  move) reads `QuestWork.workers`: the lead `WORK_GAP` short of the prop on the side the party came
  from, the second as far past it, a third and fourth `BEHIND` (7) pixels further out, each facing
  it (one whose spot would fall past a wall stands further out on the other side); every other living hero lines up behind the lead in the party's order, `WATCH_GAP` (14) apart
  (past the far side's workers where the floor ends first), and `World._act` sits it
  (`CharacterSprite.sitting`) facing the prop once it has stopped. `goal_for` is chained by
  `World._follow` inside `CampView.goal_for`. A gate keeps its one opener (`QuestProps.goal_for`).
- **Props** (`QuestProps`): each worker works at its spot in its quest's pose (spec 107, below),
  offset by `SWING_OFFSET` a rank; the bar stands over the prop (a gate's opener still swings, with
  the microskill's name over its bar). A stone being read shows `rune_1` to `rune_4` over
  its `dim` part, one more each quarter of the work. On `QUEST_DONE` (heard through `World.listeners`;
  a scan earlier in the same sync keeps what it takes away until `animate`) the prop takes its
  done part and moves to its own table. Each prop is a `QuestProp` (`game/world/quest_prop.gd`,
  the record `QuestProps` keeps of it) that answers for itself: `QuestProps.at(depth, chamber)`
  hands it out, waiting or done, and never null (a place with none answers one shared prop, its
  `sprite` null and its `spot` the static's), so a question about one prop is a method on
  `QuestProp` (`sprite` is a waiting one's only; `part`, `is_done`, `looks`, `overlay`,
  `dressing`, `glint_part`, `is_glinting`, `head`, `spot`). The shared one answers for the place
  last asked: hold it no longer than the question. The bar over the work is `QuestProps.work`
  (`QuestWorkBar`: `bar_fraction`, `worker_label`). `prop_count()` counts waiting props only.
  `QuestProps` and `SideProps` are held to 17 public methods each (rows in `CAPS`)
  and `quest_props.gd` is under 700 lines: a new question about a prop goes on the prop. A done prop stays until its room holds something again or
  the world shows another stage; a mended wanderer stands `STAND_SECONDS`, walks back the way the
  party came at a hero's pace and goes once out of its room. A `QUEST_DONE` `may_animate` refuses,
  or one heard while catching up, is done at once, and its wanderer gone. Nothing of it is saved.

- **The find** (`QuestReveal`, `game/world/quest_reveal.gd`, `QuestProps.reveal`; its pieces are
  `FxQuest`'s, `game/effects/fx_quest.gd`, under the pool's `quest_reveal` budget of
  `FxPool.QUEST_REVEAL`). What stays follows the simulation, not the event: `scan` (at the end of
  `QuestProps.scan`) keeps a record for each waiting prop of the stage on show whose quest is walked to
  (`QuestWork.found`), worked or passed by (`ChamberState.missed`), and `advance` (from `animate`)
  gives and takes its pieces as that changes. So a world made part way or catching up shows them
  whole, and a hero given the skill turns the mark at the next scan.
  - `FxQuest.Light`: a half-round pool in the prop's glint tone, drawn a row at a time round the
    prop's own pixels (`QuestProp.shape`), so the prop stays black in it, and no further than its
    room's walls. On while the party is in the room: it grows over 0.4 s, and fades over 0.6 s.
  - `FxQuest.Mark`: the microskill's picture on a plate (`quest_mark.png`) over the prop, gold while
    a living hero has it and grey with a bar while none has, from the find until the work starts and
    over a passed quest for as long as it waits. `QuestReveal.mark_top` is how high it reaches: words
    from the prop start over it.
  - A fine or a grand quest (`Chambers.quest_size`, so a passed or a loaded one shows it too) wears
    `FxQuest.Dressing` until it is done: pale glints on its edge and a pool a third wider, or gold
    glints, a ring of gold motes and a gold pool two thirds wider. `QuestEffects` reads the size
    from the event (`SimEvent.grade`): the find of a grand one somebody can do puts up
    `A GRAND QUEST`, fixed to the screen and a big word (`BigWords`), and the callouts say
    `FINE QUEST!` or `GRAND QUEST!`.
  - The stir, once, at a `QUEST_FOUND` that may animate, at most `STIR_SECONDS`: the prop's
    `shift`, `light_runes` or `show_part`, a glint run along it (`FxQuest.Run`) or a door's dust. Its
    waiting glint is hushed meanwhile (`PropGlints.hush`). It ends with the walk or a catch-up.

## The quest's story

Spec 107, view only. `QuestStory` (`game/world/quest_story.gd`, `QuestProps.story`, which makes
it, asks `pose` for each worker, and calls `advance` once a frame and `catch_up` when the world
catches up) plays each quest as a short story.

- **Poses**: a quest's `work_move` names a looping work pose of `CharacterMoves` (`LOOPS`:
  `kneel_work`, `push`, `read`, `tend`, one cycle a `SWING_SECONDS`), played in the main slot until
  stopped or replaced, with no vertical shift of its own (the feet stay on the floor line); each
  new cycle (`CharacterMoves.cycles`) is a stroke, and `QuestProps` emits `worked` for it. A worker
  still walking plays none. From three quarters of a wanderer's work each cleric at it prays once,
  and the heal light (two columns, the wide one in the mender's class colour and the narrow one in
  its hot shade, with motes of that colour rising in them, under the `quest` budget) stands on the
  wanderer as the prayer's blow falls; heal sparkles in the same colours and white rise over it while
  tended. The mender is the hero who works the quest; with none known, the light is `bone` and
  `white`.
- **Lines** are data: `QuestDef.lines`, each a `QuestLine` (beat, speaker, class or any, text of at
  most 48 characters), checked by `QuestDef.validate`. They are said through `World.say_for` at the
  beats: the wanderer's plea at `QUEST_FOUND`, over its mark and once a visit, the
  lead's arrival line once it is at its spot and its "QUEST!" is gone (a line due before it is said after it), the workers' in turn at a third and two
  thirds of `work.progress()`, one sitting hero's at a half, the lead's at `QUEST_DONE` and the
  wanderer's thanks 0.4 s later. The beats driven by progress are said for a fresh `SimEvent`
  stamped with the current tick. A line
  for the speaker's class is chosen before one for anyone, at random by a `RandomNumberGenerator`
  seeded from the chamber and the tick. The wanderer speaks through one kept `Callable`
  (`QuestStory.subject()`, over `QuestProp.head`). Who works is told by the lead's first line:
  no name stands over a quest's bar.
- **Payoffs** (`QuestPayout`, `game/effects/quest_payout.gd`, `QuestEffects.payout`): the prop's
  burst, and coins (`FxCoin`) out of an opened chest to its opener, a stone's runes flaring with an
  XP mote (`FxMote`) to each living hero, a snip spark where a wire was, dust at a stuck door's foot
  at each shove, all in `World.fx`'s quest budget.
- **By size** (`SimEvent.grade`): a plain quest throws its pieces once; a fine one twice as many, 1.35
  times as wide, and a grand one four times as many, 1.6 times as wide, in three waves (half at once,
  the rest at 0.45 s and 0.9 s). A bigger door throws dust and a bigger wanderer motes in its
  mender's colours too. A wave to come is a node of the pool (`QuestPayout.Wave`, the `quest_wave`
  budget), so the pool counts it down and `QuestPayout.drop_waves` drops it, in a stall or at a change
  of place. A guardian's second and third bursts wait there too (`CombatEffects._guardian_death`).
  - Words: a bigger one's take the place of `Chest opened`. A fine one's (`Fine find` over what it
    paid) stand still over the prop, above the heroes' bubbles; a grand one's (`GRAND FIND` over what
    it paid) are fixed to the screen, as large on it at either zoom, and raised together over any big
    word there (`QuestEffects._lift_clear`, as the find's are). Both keep a line free under them for
    the resource (`QuestEffects.haul_place`).
  - What would come over the heroes or high on the screen meanwhile (`LEVEL UP`, `Learned ...`,
    `A GRAND QUEST`) waits for them to go (`QuestEffects.after_find`): the close zoom has no room for
    both. A level's sparks still rise at once, and a catch-up drops what waits.
  - The room, for a grand one: `QuestReveal.paid`, called by `QuestProps`, puts a
    `QuestPayout.Flare` in the light's place (twice its width and back over 0.8 s, then out) and
    flies the ring of motes apart (`QuestPayout.RingBurst`). It works from the prop, not the
    reveal's record, which a scan in the same `sync` may have dropped. `QuestStory` has every
    living hero cheer `CHEER_AFTER` the lead's done line.
  - The resource of a fine or grand one is one large picture with its count beside it, rising from
    the prop to the line under the words (`ResourceEffects._haul`, `_carry`), whence the picture flies
    to its place: the drop is told in the same frame as its `QUEST_DONE`.
- **The callout** (`QuestEffects`, spec 108): on `QUEST_STARTED` each of `QuestWork.workers`, and
  on `GATE_STARTED` the opener, gets `QuestEffects.CALLOUT` (a quest's, the one of its size in `CALLOUTS`) in `CALLOUT_COLOUR`, outlined, at 2x,
  under the pool's `quest_callout` budget. It pops by its scale (`FxText.grow_*`: 0.6, 1.25, 1 over
  0.15 s), holds 0.9 s drifting 4 pixels and blinks out, gone before the lead's `arrive` line. It
  follows its hero's feet (`_keep_over_hero`) and keeps clear (`_stack`, giving it an
  `FxText.slot` over what it clears) of the words and ability names over its hero and of every older
  callout: placed STACK_GAP over them when it starts, and moved up over one that overlaps it later
  (a rising name). Never over a younger callout, and a frame moves it only on a real overlap, not
  inside the gap, or two words a rounded pixel apart (a "Learned" stacked over it, two workers
  bobbing as they walk) would leapfrog up the screen. What each callout keeps clear of is kept in
  `QuestEffects._crowds` and worked out again only when the count of quest words, names or callouts
  changes: a frame compares boxes and allocates nothing. A "Learned" starts over every callout.
- **Late events**: nothing starts for an event `may_animate` refuses; a catch-up stops the poses,
  drops what waits to be told, a grand quest's cheer, flare and waves to come, and marks the beats the work is past as told.

## Quests and microskills

Specs 025 and 310. A microskill (`MicroskillDef`, `data/microskills/`) is a minor passive, and every hero, going
down or benched, holds exactly one: `Hero.skill`, its class's natural one (`HeroClassDef.natural_skill()`) until
`Simulation.set_skill(hero_id, skill_id)` gives it another, at any time, told by `SKILL_CHOSEN` (source the hero,
target the skill's place in `Content.microskill_ids()`). It has it from its class's level on
(`HeroClassDef.skill_level()`): `Hero.microskills()` is that one skill, or empty before it, and is what everything
that asks who can do a quest or open a gate reads. Never read `HeroClassDef.microskills` for what a hero can do.
`RosterSave` writes it as `"skill"` on each hero; a save without it, or with an id the game no longer has, loads as
the natural one with no problem. `Party.hash_parts` holds it only while it is not the natural one. A quest (`QuestDef`, `data/quests/`) is what a plain chamber holds
in place of monsters on a visit, with chance `ChamberRules.QUEST_SHARE`, rolled like the monsters from the
seed, depth, chamber and visit only (`fork("sidequest/d/c/v")`). Its size, `QuestDef.Size` (plain, fine or
grand), is rolled from a fork of its own (`questsize/d/c/v`, `ChamberRules.size_on_visit`, chances `FINE_SHARE` and
`GRAND_SHARE`), so it moves no other roll; `Chambers.quest_size` answers it from before the party comes until the quest
is cleared.

A quest begins with the whole party in its room (spec 309), in this order, the walk `QuestWalk`'s (`Expedition.work.walk`), asked by
`Expedition._travel`:

1. The tick the anchor enters the room the quest is found: `QUEST_FOUND` says which, the microskill it needs
   and whether a living hero has it, once a visit (one already passed is walked to again but not told), and
   `Expedition.work.found()` names the chamber until the walk ends.
2. The party walks, `TRAVELLING`, to `Chambers.quest_place`, and on through the room while
   `PartyPlaces.all_in` finds a living hero outside its rectangle, to the last tile of the room's part of the
   course at most. There, in a room with less floor than the line is long, the heroes close up:
   `QuestWalk.spacing` falls from `PartyPlaces.HERO_SPACING` until they fit, and opens again as the party
   walks on. `QuestWalk.goal` stands in for `PartyPlaces.walk_goal`, so a new target depth does not turn the
   party, and a destination waits. The room is not yet the one last entered (`_entered_key`), so a side path
   that leaves it waits for the quest as it does for a fight.
3. With everyone in, `QuestWork.meet`: `QUEST_STARTED`, or `QUEST_MISSED` and the party walks on. Who can do it
   is asked only here.

A wipe, or being put anywhere else, ends the walk with nothing begun. `found()` and a closed-up `spacing` are in
the state hash only while there is one; neither is saved.

Once it begins, every living hero with its
microskill (`Party.heroes_with_microskill`, ascending id) works on it while the expedition is `WORKING`.
The lowest id is the lead: `Expedition.work.worker_id()`, the source of the quest's events and its gold, and the
one the view moves until it shows the others. `QuestWork.workers(run)` reads them all, lead first (only the
opener at a gate), and they are in the state hash. The work, a quest's or a gate's, takes
`QuestWork.work_ticks(def, at_pace, size)`: its `work_seconds`, times a quest's `QuestDef.SIZE_WORK`, divided by `QuestWork.pace(workers, skill)`, which is
`1 + HELPER_SHARE * (n - 1)`, `NATURAL_SHARE` more for each worker whose class's natural skill it is, and what
the skill's rank adds (below). At a gate the rank multiplies the opener's pace instead (`SidePathWalk._start_work`).
Nothing else makes work quicker. It is asked once, as the work begins: a skill changed after that
changes neither the workers nor the ticks. The reward does not depend on how many worked, and work in progress is not saved. The
reward is `QuestDef.reward_at(depth, size)`, a number of average kills of that depth times `SIZE_PAY`, with a large
monster's drop of the resource times `SIZE_HAUL` (`ResourceDrops.on_quest`), and the chamber is cleared
like a fought one. With nobody able the party walks on: a quest stays for a later pass until its room's time to refill has gone by (its
`ChamberState` remembers the miss and its tick, so it is reported once per visit), then the room is on its next
visit (`ChamberRules.is_passed_by` asks whether one still waits), a hazard springs, hurts every living hero (never below
1) and is cleared. Events: `MICROSKILL_LEARNED`, `QUEST_FOUND`, `QUEST_STARTED`, `QUEST_DONE`, `QUEST_MISSED`,
with the usual gold, XP and hit events beside them. The quest kinds carry the size in `SimEvent.grade` (0 on
every other kind), and `Expedition.work.grade()` is the one being worked; a hazard's hurt does not grow with it.

**Ranks** (spec 312). `Party.skills` (`SkillRanks`, `sim/party/skill_ranks.gd`) counts the party's practice at each
microskill, whoever holds it: `SIZE_PRACTICE` for a quest done, by its size, and `GATE_PRACTICE` for a gate opened;
nothing for a miss, a sprung hazard or a sealed gate. `rank(id)` is 1 to `TOP` by `RANK_AT`, and `next_at(id)` the
practice the next one needs (-1 at the top). Each rank past the first adds `RANK_PACE` to the pace (`pace(id)`) and
`RANK_PAY` to a quest's gold or XP (`pay(id)`, times its size's pay and, for gold, the mastery); a cache's pay
never asks it. `QuestWork.practise` adds the practice once the job is paid, so a job is worked and paid at the rank
it began with, and tells `SKILL_RANKED` for a rank reached: after the job's own event, on its tick, with the lead
as source, the skill's place in `Content.microskill_ids()` as target and the rank as amount. The state hash holds
the practice once there is any. On `SKILL_RANKED`, `QuestEffects` raises `Lockpicker: Adept` over the lead as it
does "Learned ..." (`_lesson`), clear of the done quest's own words too, and the lead's `HeroFrameView` counts it
on its tag until the Hero page is open.

A quest and a gate (spec 093) are both a job a microskill does: `QuestDef` and `GateDef` extend `JobDef`
(`sim/defs/job_def.gd`), which holds the id, names, microskill and `work_seconds` and checks them against
each kind's own `work_range()` (8 to 18 seconds for a quest, 3 to 6 for a gate, which one hero opens
alone, `Party.hero_with_microskill`). A quest adds its reward and hazard.

## Abilities in combat

Spec 050. An `AbilityDef` (`data/abilities/`, its `AbilityEffect`s embedded as sub-resources) is an action
or a passive; `Combatant.abilities` lists a fighter's: a hero's talents (spec 051), a monster's
`MonsterDef.abilities` (spec 298: ids of `data/monster_abilities/`, one for each guardian, and one for the Spider, the Ogre, the Wraith
and the Fire imp). A monster uses its own by every rule below, aimed at heroes. What it may not have is augments, and
it alone may leave `move` empty: that hint is for a hero's body.
`Battle` keeps the movement and the strike; the new rules live beside it, stateless, in `BattleAbilities`
(which action is ready and at whom, what sets passives off, what each effect does) and `BattleStatuses`
(putting a status on, its work each second, its end), with the per-fight state on the `Combatant`
(`statuses`, `action_ready_tick`, `spent`, `strikes`, `pending_action`, `chasing`), cleared by
`Combatant.reset_abilities` when a battle starts.

- **Actions** replace an ordinary strike when off cooldown, their condition holds and their aim finds
  someone; the fighter walks into the action's reach as for a strike and keeps that target until the
  action starts (`chasing`); one that reaches anywhere keeps no target and is aimed at the tick its
  wind-up starts. A condition of an enemy within some tiles never makes it walk; one of what it has kept
  (`KEPT_AT_LEAST`) holds from the blow that brings `FightMemory.kept` to that share of its maximum health
  until a use spends it. The cooldown runs from when it lands. A stunned or stopped fighter
  (`Combatant.is_held`, by `AbilityEffect.HOLDING`) does nothing and loses its wind-up. One whose strikes mend
  (`strikes_mend`), with an ally below the healing threshold, uses no action aimed at an enemy: it heals
  first. Another healer holds nothing back.
- **Within a tick heroes act before monsters**, each side in its order, so a hero's stun bites a tick
  sooner than a monster's would: the stunned monster loses the very tick it is stunned on.
- **Passives** answer to triggers. Landing a hit or a crit and being hit come only from ordinary strikes
  and actions; kills, allies' deaths and falling below a share answer any damage, a passive's or a
  status's too, so passives can set off passives, and `BattleAbilities.MAX_CHAIN` bounds how deep. Each
  kill and each share crossed is answered once, for the damage that did it. A
  passive that would land on nobody (its target already dead, say) is not used and reports nothing. A
  passive on a strike may multiply that strike instead of adding a hit (`AbilityEffect.on_strike`); its
  life steal is a share of the whole strike, and a strike that misses sets nothing off.
- **Nothing lands on the dead** but a revive: the receivers of an effect are worked out once, and one
  that an earlier receiver's passive killed is passed over. An **untouchable** fighter takes nothing
  hostile from an enemy, and enemies aim at someone else while anyone else on its side stands
  (`BattleAim.best_enemy`). `Battle.end()` ends every status with its event; the battle calls it as it ends,
  so no monster goes back to its chamber carrying one.
- **A guardian grows furious** (spec 395). Each time `Battle.FURY_SECONDS` of a fight have passed, before anyone
  acts on that tick, a monster with a `MonsterDef.fury` above 0 (every guardian's, and nobody else's: `validate`
  holds both) has its `Combatant.damage` raised by that share of what it came with (`Combatant.enrage`), and
  `FURY_ROSE` says how many times it has risen. Whatever reads `damage` is stronger from then on, strikes and
  moves alike; a status's points were fixed as it was put on. `reset_abilities` calms it for the next fight, so
  until then `rises` and `harder()` still tell of the last one.
- **A guardian shakes off stuns** (spec 420). While one (`Combatant.is_guardian`) is stunned, and for
  `BattleStatuses.SHAKES_OFF_SECONDS` after that stun has ended, `BattleStatuses.apply` puts no other on it:
  the one that is on keeps its end and its giver, and no `STATUS_BEGAN` is told, so nothing that listens
  shows a stun or credits one. Those that land on one tick are one stun, as long as the longest whichever comes
  first (an ability's own effects land before those its augments add): on the tick the one that is on took hold
  (`CombatStatus.begin_tick`), one that lasts longer is put on over it, as on any fighter. All else the ability
  does lands as ever, and its use counts. The end is the only thing kept (`FightMemory.steady_until`, set by
  `BattleStatuses.end`). A stopped clock is no stun: it always takes hold, and a stun may begin beneath it.
- **The heroes win once no monster stands**, though their last fell on the same tick (`Battle._check_end`). Such
  a party rests where it lies and gets up, as one who fell in any won fight does: `Expedition` wipes a party with
  nobody standing only while it walks, climbs or works (`_AFOOT`), never at a camp or on a journey.
- **A fight nobody has won by `Battle.MAX_TICKS` (300 seconds) is lost.** That is all the clock there is, for a
  fight in which neither side can hurt the other. The battle leaves the heroes standing, and
  `Expedition._overwhelm` has them fall, each with its `DIED`. How close a lost fight was is `PARTY_WIPED`'s
  `amount`, the monsters' health left in thousandths of all of theirs together (`LastWipe.left_of`, read before
  the loss heals them; 0 for a wipe outside a fight); `Expedition.last_wipe` keeps it, unhashed and unsaved. The
  defeat note words it (`DefeatNote.share_text`), for a guardian alone.
- **Monsters go for the tank** (spec 392). `BattleAim.nearest_enemy` is whom a fighter strikes. For a
  monster it is the party's tank while it stands (`tank_against`: the first hero of `Role.TANK` alive),
  wherever the others are and whatever the tank has on it: an untouchable one is still struck at, and the blow
  misses. For a hero, and for a monster with no tank before it, it is the nearest it may aim at (`best_enemy`).
  A monster's move for the nearest enemy goes the same way, and turns to a tank stood up again while the
  monster is still walking up to someone else; a wind-up begun lands where it was aimed. A move for the
  furthest or the weakest keeps its aim, and a pet asks `best_enemy`.
- **Nothing on the tick builds a list** (spec 078). `Battle.fighters()` is the one list of both
  sides, made as the battle is; the passives and statuses walk it. A target is chosen in one pass
  (`Battle.aim`, a `BattleAim`: `nearest_enemy`, `best_enemy`, the first in its side's order on a tie;
  it holds the battle's two sides and builds nothing a call), the hurt ally of one whose
  strikes mend is asked for once a tick, and `BattleAbilities.ready_target` says whom one action would
  aim at. How deep passives are setting off passives travels with the blow (`Blow.chain`) and from call to call
  (`BattleAbilities.fire`, `use`), so nothing holds it between them.
- **All damage** is a `Blow` (`sim/combat/blow.gd`: whose, on whom, by what, how hard, critical or not) and
  goes through `Battle.land_blow`; `Battle.deal` makes one of plain numbers. A stopped target keeps it for later
  (`BLOW_WAITS`, below); else a shield absorbs first (a `MISSED` event, flagged), then the
  `HIT` with its true source, then the passives. Whoever deals or heals (the strike, `BattleAbilities._apply`,
  `BattleStatuses._work`) hands `deal` and `heal` what it is, and `HIT`, `HEALED` and `MISSED` say it: the
  ability (`SimEvent.ability_id`), the status that worked (`SimEvent.status`, with the ability by which that
  fighter put it there last), whether a later landing dealt it (`SimEvent.later`), and nothing for an
  ordinary strike or heal (`SimEvent.is_ordinary`). `Battle._tell_blow` has the event of a blow say the rest of the
  `Blow` too (`SimEvent.keen`, `again`, `waited`). No view works it out from the events around it but the
  drawers' `LandingBook`, which tells a hero's own shot from the blows of a landing in the same tick. Ability
  damage and healing carry no roll; an ordinary strike rolls its damage (0.85 to 1.15) and its critical chance.
  The damage of both is multiplied by mighty or weakened and by marked. An ability's blow is critical where its
  effect says so (`critical`, an action's alone) and, as a strike is, by a keen status. Statuses in points (shield,
  burning, bleeding, mending) are a multiple of the fighter's damage or healing, of the receiver's maximum
  health or of the damage the fighter has kept, fixed when they are put on; one worth nothing is not put on. A status put on
  again keeps the stronger amount and the later end, so nothing cuts it short. What works each second
  (`AbilityEffect.EACH_SECOND`) adds up besides: a `CombatStatus.Dose` for each effect of each fighter that
  put it on, with its own strength and end, the same effect again starting its own dose over. The status
  has one clock, and on it each fighter deals one blow (or heal), the sum of its doses still on, so a
  second bleed makes a number bigger rather than one more. That blow names the ability by which its fighter
  put the status there last (`CombatStatus.ability_from`), though the status itself goes by its strongest
  part's. `ShownStatus` keeps by the events how strong a status is (`SimEvent.strength`: no view works it
  out from an ability).
- **A push** moves whoever it lands on as many tiles away from its user (`Battle.push`), or as far as the wall. There each
  takes the first free place from the wall forward (`Battle._first_free`, which one that backs away against a wall takes
  its place by as well), never nearer to the user than it stood. Of several pushed at once the farthest goes first
  (`BattleAbilities.land`): so they stand side by side, `MIN_SPACING` apart, in the order they stood in. It has no event.
- **Effects that come later (spec 125).** An `AbilityEffect` with a `delay` (seconds after its ability
  lands), `repeats` (landings in all, `every` seconds apart, the first at the delay) or that lands on
  `GROUND` (everyone of the target's side within `radius` of where the target stood as the ability
  landed: the place stays put when the target moves or dies) comes later (`comes_later()`). Only an
  action's effects may; never a revive or a multiplied strike (the data check).
  `BattleAbilities.use` hands such an effect to `BattleEchoes.lay` in its place among the others (every
  push, waiting or not, comes after them, so what lands on its tick has landed before anyone is thrown),
  which sends `EFFECT_LAID`
  (source the user, `ability_id`, target the effect's index, amount its life in ticks to the last
  landing, `SimEvent.x` its place and `SimEvent.radius` its size in tiles, as the fighter's own
  augmented copy has it, 0 for one aimed at a single fighter) and keeps it in `Battle.echoes`; with no delay its first
  landing is at once. `Battle.step` calls `BattleEchoes.pulse` after the statuses' pulse and before
  anyone acts, only while something waits. Each landing sends `EFFECT_LANDED` (the same names and
  place) before what it does and is worked out then through `BattleAbilities.land`, as an action's
  effect: the user's damage and statuses now, the receivers standing now, armour, the passives a hit
  sets off. What the ability goes by of its target's past alone is settled with the use, before anything of it lands
  (below, "A blow again, a blow undone"). One on its target alone (`TARGET`, `ITS_STRIKER`) lands on nobody,
  untold, once the target is dead; one around it (`AROUND_TARGET`) lands around where it fell, so a look takes its
  place from the event and not from the target's figure, which may be gone. Any lands though its user has fallen.
  `Battle.end` drops everything still waiting, with no event, and nothing of it is saved.
- **What a fighter remembers** is its `Combatant.memory`, a `FightMemory` made anew for each fight: its own last
  blow and its hardest, the last three strikes and actions that took its health, who struck it last (or whose blow
  on it was last undone, though another's has come at its shield since), the damage it has `kept` (all that came at
  it, what a shield stopped too, up to its maximum health), the blows that wait while it is stopped, whether it has
  been stood up, and until when it shakes off stuns. The battle writes it for every fighter; no roll asks for it and
  the state hash leaves it out. Its readers are `Does.REPEAT`, `Does.UNDO`, `Lands.ITS_STRIKER`, `Scale.KEPT`,
  `Does.REVIVE`, which finds nobody who has been stood up in the same fight, and a stun on a guardian. A `Blow` names
  its two fighters by id, so no memory holds a fighter that holds it.
- **A blow again, a blow undone.** `Does.REPEAT` has an ally's last blow (with `best`, its hardest) happen again
  from the effect's user; `Does.UNDO` heals an ally of the last blow that hurt it and sends as much back to who
  dealt it. Either is as much damage as there was, times the effect's `multiplier`: only a shield or a
  stop changes it as it lands, and it is no blow of the user's own to repeat (`Blow.again`, `SimEvent.again`).
  An action with either on its target is not ready while that one has no such blow (`BattleAbilities.ready_target`):
  whatever else it does, it would be spent for nothing. What it strikes back at is settled in
  `BattleAbilities.use` before the first of its effects, for all of them, those that come later too
  (`BattleAbilities.Past`): the blows each landing of an `UNDO` undoes, which the ally forgets there and then, who
  feels each of them (its dealer, or the nearest enemy when that one has fallen), and with them the enemy that
  `Lands.ITS_STRIKER` names. When the first blow sent back fells that enemy, what is left lands on nobody.
- **Kept damage** is spent whole by the ability that measures by it, as it lands (`BattleAbilities.use`): one
  number for all its effects, handed to those that come later too (`BattleEchoes.Echo.kept`). Only a hero's
  ability may (`AbilityEffect.validate(heros)`).
- **Keen** makes a blow that is not critical so by its chance (`BattleAbilities.sharpen`), after the strike's
  own roll. **Blinded** makes an ordinary strike at an enemy miss by its chance, after a nimble target's.
  **Stopped** has every blow that comes at its bearer wait, a status's too: each is told by `BLOW_WAITS` with
  the damage it came with, and as the status ends they land in turn, each that status's amount times as hard
  (`BattleStatuses.end`). `FightMemory.hold` numbers them through the fight, and a `HIT` or `MISSED` says by
  `SimEvent.waited` which it was, so a view can tell a blow that falls late (`SimEvent.has_waited`) from what
  strikes beside it. The passives a hit sets off answer each as it lands, but none multiplies a strike
  that waits or answers it as an Nth, and life is never stolen by a blow that waited. A death, and the end of
  the fight, drop what waits.
- **The one fighter an effect finds** beside its target has one table, `BattleAbilities.one_found`: from a
  `Lands` that names one fighter to who that is now, by `BattleAim`. Whether an effect may land, whom it
  reaches and where a later landing is told all ask it.
- **Nothing changes without abilities.** Every new roll (a passive's chance, a nimble dodge, a blind miss, a keen
  blow) happens only when an ability or a status asks for it, and every multiplier is exactly 1 without one, so
  the recorded hashes stand. Events: `ABILITY_STARTED`, `ABILITY_USED`, `STATUS_BEGAN`, `STATUS_ENDED`, `MISSED`,
  `REVIVED`, `EFFECT_LAID`, `EFFECT_LANDED`, `BLOW_WAITS`, with `SimEvent.ability_id`, `SimEvent.status`,
  `SimEvent.strength`, `SimEvent.later`, `SimEvent.keen`, `SimEvent.again`, `SimEvent.waited`, `SimEvent.x` and
  `SimEvent.radius`.

## Moves and spells on screen

Spec 057. Every `AbilityDef` names a `move`, one of `AbilityDef.MOVES` (the data check refuses any
other); it is a view hint that no rule reads and the state hash leaves out.

- **`CharacterMoves`** (`game/entities/character_moves.gd`, one `_pose_<move>` function each) works out a
  move's offsets from time alone: a shift, a turn and a scale for the rig, and turns for the parts.
  `CharacterSprite.play_move(move, lead, room, pace)` starts one, or ends every move with `&""`; the
  sprite adds the offsets on top of its own pose and clamps the arm and weapon so layers that add up never
  swing through the floor. The blow falls at `lead` (the wind-up left, in real seconds), then a recovery
  of at most 0.4 s. A move with a lead plays in the main slot; one with none (a passive's flourish, a hop on
  a kill or crit, a cheer) plays in an overlay slot over it without interrupting it.
- **`FightMoves`** (`game/world/fight_moves.gd`), held by the `World`, reads the events `_show` draws:
  `ABILITY_STARTED` starts the move (only for a fresh event, never while catching up), `ABILITY_USED`
  brings its blow forward to that frame (`CharacterMoves.land`, by a tick at most:
  `brought_forward` says how far) so it falls on the simulation's tick, and
  stuns, stops, deaths, the end of a fight, a wipe and a change of stage or area end moves at once. `room` keeps a
  leap or dash in front of its target (the gap less both sprites' reach). A sheet's reach is 360 poses
  played on a copy (`SpriteBounds.ReachMeasure`), too long for the frame a fight begins in: the `World`
  notes each new sprite's sheet and plays `World.REACH_STEPS` poses a `sync`
  (`SpriteBounds.measure_ahead`), so the reach is known before a fight asks; one asked for sooner is
  finished at once, to the same answer. A stall (`World.catching_up`)
  ends every move. An action heard only as it lands moves nothing, and a sprite held by a stun starts
  no move (it would play late).
- **`CombatEffects`** (`game/effects/combat_effects.gd`) shows the blows: numbers, sparks, bursts,
  coins, motes, a guardian's burst; bolts' trails are `BoltTrails`', which it calls each frame
  and which goes through `World.bolts.flying` alone, nothing at all with none in flight. Its
  numbers are `FightNumbers`'
  (`CombatEffects.numbers`, spec 205): a blow or heal on a target that already has a number of its
  kind and colour under 0.15 s old adds its amount to that one, which pops a font multiple
  larger for 0.08 s about its middle, unless the grown number's path would then clash with another
  number's (`NumberPlace.clashes`); otherwise a new number starts where its path clears every
  number showing, which is `NumberPlace`'s (it works a path's boxes out once and slides them to each
  spot it tries, and each number showing keeps the boxes it will pass through, `FxText.rects_ahead`,
  for every number placed in the same frame). A blow with no clear step (or at the cap of 40) joins
  the newest number of its kind and colour over its target, clash or not (`FxText.crowded`); only one whose target has none is shown
  in no number, and `FightNumbers` counts those (`lost`) against every blow and heal it was asked to
  number (`asked`), which `perf` reports as `"numbers"`. A number keeps the true
  amount (`FxText.amount`) and writes it by `UiFormat.short_count`, as it appears and as it grows. Of the critical hits'
  numbers that show (`FxText.critical`) only the one that says the most is large (`CRIT_SCALE`, drawn over the others): one
  that comes, or takes an amount, and says more than every other has the size from then on, and the one that had it goes
  on at the ordinary size; no other takes it up as the large one goes. When six numbers are showing, new ones of the ordinary
  size skip the opening pop and leave after 0.52 s. This is set before path placement. The beats of the loop (a level up, resting
  z's, the WIPED and stable banners, a revival's light, a guardian's coming, its flare as its fury rises
  and its fall) are
  `LoopBeats`', which it makes and advances and which hears its own events. Heroes who level on one
  tick share one `LEVEL UP`, over the middle of them (`LoopBeats._level_words`), as they share a line
  of the journal. `LEVEL UP` and a
  hero's `Learned ...` stack (`LoopBeats.clear_of_words`): each starts 2 pixels above the highest
  such word it would touch, allowing for the two rising at their own speeds, and a `Learned ...` above
  the abilities' names showing too. The big words
  (`LoopBeats`', and `QuestEffects`' lessons and what is twice the font's size or more) are in `BigWords`
  (`game/effects/big_words.gd`, held as `FightNumbers.big_words` and handed to the names' and quests'
  effects): whoever makes one adds it, and it goes as it leaves the world. A number's path
  shares no pixel with the place one keeps (`FxText.cover_at`), a name made after it finds a spot off
  it and steps aside if carried onto it (`AbilityEffects._keep_name`), never onto another name: with no
  place clear of both it touches the word (`BigWords.way_off`). Words fixed to the
  screen are put where the camera is now before anything is placed (`BigWords.settle`). `LEVEL UP`
  takes the first of its place and seven rows above it that is clear of the numbers and names showing
  (`LoopBeats._find_row`): for as long as both show if a row is, or else as they are now. While a big
  word shows, a number's whole path is kept inside the band between the HUD's edges (`WordBand`), as
  the band moves what leaves it, and beside one it tries `NumberPlace.BESIDE_SPOTS`: as many
  steps, more of them past its ends and down over the body. A word that never moves is one box, kept until the camera moves it
  (`FxText.still_box`), and the camera's shake is kept apart from its place (`FxText.jolt`), so
  nothing steps aside for a shake; which came first is told by `FxText.order`, as an age can start again.
- **One pool, one gate, one guardian record** (spec 076). Every passing effect (texts, particles, coins,
  motes, rings, resource icons) is added to the `World`'s `FxPool` (`World.fx`, `game/effects/fx_pool.gd`)
  under a budget name; the pool parents it to `World.effects_layer`, advances it each frame (every
  pooled node is an `FxNode`, whose `advance(delta) -> bool` returns false when it is finished) and
  frees it, tidying its lists in place. Three budgets are capped:
  combat 300, ability 150, quest 120 (`FxPool.CAPS`); a guardian's death may pass combat's
  by its allowance. What a node follows or flies to is a callable on it (`FxText.follow`,
  `FxCoin.target`, ...), and arrivals are its signals. Every view that starts a move, effect, sound or
  flash for an event asks `World.may_animate(event)` (recent, and the world not catching up); only code
  that clears what is running reads `World.catching_up()`. Catching up means a stall only: a sync
  after more than `World.STALL_TICKS` ticks since the last. The world's first sync
  and a move to another stage or area snap every sprite into place, but are not a catch-up, so what
  they bring (an arrival's goal, a level up) still shows. Every listener connects its own
  `_on_sim_event` in its own setup to `World.listeners` (`WorldListeners`), saying the kinds it
  hears, and is called for those and no other, in the order it connected; the world connects
  `WorldListeners.tell` to its own `sim_event` first, so an event a test emits on the signal still
  reaches every listener, and whatever else connects to the signal (tests, tools) hears it after
  them. A fight's busiest frame tells some thirty events to some thirty listeners: most hear a few
  kinds, and those that keep something from every event (`AbilityEffects`' statuses, each
  `ClassDrawer`'s book, `StatusMarks`' event before, the journal, the tally, the milestones, the
  goals) hear every kind (spec 198). `World.guardians` (`GuardianRecord`) knows which fighters are
  guardians, updated from events, for the sounds and the combat effects alike; a change of area empties
  it, as ids do not name the area.
- An ordinary strike draws its hero back and steps it in by the shifts of `CharacterSprite.MELEE_SWING`, and a
  ranged shot recoils by those of `RANGED_SWING`; none of it changes a tick.
- **Each class's abilities, drawn** (specs 143, 160, 188). `ClassDrawers` (`game/effects/classes/`),
  made by the `World` (`World.class_drawers`), holds one `ClassDrawer` a class and tells it of its
  abilities' wind-ups, uses, later landings and the blows a use dealt there and then; nothing else
  draws those abilities. A class's is the script `<class id>_drawer.gd` beside it (`script_of`), loaded as the
  world is set up; the abilities of a class without one get the general effects' rings.
  To draw a class's abilities, write a look for each ability, a class that extends `AbilityLook`
  (`ability_look.gd`: the hooks `started`, `used`, `landed`, `struck`, `status`, `laid`,
  `status_ended`, `dropped`, `tick`, `ending` and `draw`, each doing nothing until overridden), and add each to
  the class's drawer in its `_init` (`add_look(id, look)`). The drawer is then that list, its class's
  name (`class_id`) and what only that class draws; `ClassDrawer` does the rest: it keeps the looks
  by ability id, answers `abilities()` from them, and hands every event, act and landing to its look
  (an act carries its look, `Act.shown_by`). Under it are two layers a look also reaches through its
  drawer: `DrawerCanvas` (`drawer_canvas.gd`: the pixels, a `line` and a `ring`, whole or in `dashes`,
  the sparks, `world`, `rng`, `floor_row`, `tone`) and `DrawerFighters` (`drawer_fighters.gd`: `height_of`, `middle_of`, `head_of`,
  `standing`). A class that differs overrides one hook and calls `super` or sets a value in its `_init` (`_slack`, `_whole_side`
  and `_book_asks_middles` for its book; `_keeps_bare` and `_keeps_fallen` for its measures).
  What a look begins in a wind-up is its use's as that comes (`used_by`). It ends if the use never comes (`lost`): its
  hero is stunned or falls, the fight ends, or its target falls. For the last the fight has no event, and the hero may
  begin the same ability again in the same tick, so the drawer goes by the death (`_lose_aim`). The look is told of
  each act that ends so (`dropped`), and may keep it for an end of its own or hand on what it has up to the next one.
  `ClassDrawer` takes its later landings from a `LandingBook` (`landing_book.gd`), made in `setup`
  for a drawer with a look: it tells the book every event from a `World.listeners` connection for
  every kind, made before `ClassDrawers` listens (`hear`), opens each landing it is handed (`open`), and as the sync settles
  (`advance`) or the fight ends (`fight_over`) the book calls back once for each landing that reached
  someone and the drawer hands it to its look (`landed`), which asks the drawer whom it reached
  (`reached_count`, `reached`, and `reached_at` for where each stood as told). The book tells the
  class's heroes' own shots (a bolt from its PROJECTILE_LAUNCHED, a blow from its wind-up) from a
  landing's reach, and leaves out fighters past a ground or area landing's radius and the drawer's
  slack. A landing on a stopped enemy reached it, though its blow waits (`BLOW_WAITS`), and is drawn as
  it lands; a blow that falls late is no landing's and no shot's. What differs by class (the slack,
  the landings that land on a whole side) is given to the book as it is made. No drawer keeps
  landings of its own (`check`'s `harness` step).
  `ClassDrawers` owns a contact layer (`game/effects/cast_sparks.gd`) behind the drawers. It takes the hits
  and heals a use dealt there and then (`ClassDrawers.dealt_at_once`, by the ability the event names; the
  first landing of an effect with no delay is the use's own), and for delayed effects
  `ClassDrawer._show_landing` forwards only events the book assigned to that landing. One target takes at
  most one flash of each
  kind per frame, with 32 flashes total; a flash is heavy when its hit is at least
  `AbilityEffects.HEAVY` times the striker's damage. While more than two show, a heavy one is drawn as an
  ordinary one, and a look that cuts black at its landing asks `DrawerFighters.crowded` once, as it is first drawn, and
  leaves it out for good if so (`RogueLook.held_back`).
  The layer also holds one `Gather` a caster, the
  light on the floor through a wind-up: begun, thrown and lost by `ClassDrawers` as it hears the ability
  start, be used, or its caster fall, be stunned or be stopped. Catch-up clears the layer. `RecipientPulse` lets a spell draw
  short status accents on several recipients in one act, played again for a status that is held longer. The [combat checklists](combat/README.md)
  describe the shapes and timings.
  The helpers the drawers share have one home each (spec 175): `ClassDrawer` keeps the table from an
  effect to the augment that adds it (`_augment_of`), the shapes a look worked out for each act,
  let go as the act ends (`_shapes`, `_let_go`), and which act has the figure of each of its class's heroes
  (`figures`), taken back by a stun, a fall, another ability and the fight's end; `DrawerEffects` answers the tick of an effect's last
  landing (`last_landing`, the tick of its last `EFFECT_LANDED`) and finds the effect an augment adds
  (`added_by`) or the ability's own later one (`own_later`), and draws the `halo` a kindness opens;
  `TickMarks` keeps a look from marking a fighter twice in a tick; `DrawerMath` holds the curves
  (`ease_out`, `play_out`). The `harness` step fails a second declaration of one of these, or of a
  name a look asks its drawer for (`find`, `keep`, `shape_of`, `height_of` and the rest), under the
  folder (`DRAWER_HELPERS` in `tools/devkit/rules.py`), and holds `ClassDrawer` to 17 public methods and each
  class's drawer to 12 (`CAPS`), so there is room to add to both.
- **A class's own strike, drawn** (spec 419). A class with a script `game/effects/classes/<class id>_strike.gd`
  (`HeroStrike.script_of`) strikes in its own way; nothing else names it. The rest swing
  (`CharacterSprite.play_attack`) and throw a `Bolt`. `Bolts` makes each with the world, so that nothing is made or
  loaded in a fight: what a script works out once it works out as it is made or set up (an arc's points, its class's
  colours, the ground's) or as its hero is dressed (the paint of the snake's body, `CharmerCompanion`).
  `Bolts` tells it of its hero's wind-up (`begin`, with the flight the battle gives it, `Battle.flight_of`), shot
  (`launch`) and blow (`land`). It goes by the simulation's clock, the tick with the part of the next one gone by, and
  never by seconds of its own:
  it is on its way from `leaves`, at its target from the frame in which the tick its blow lands on is stepped (`lands`),
  and back by `home`, before its hero may wind up again. So one heard late is shown from where it would be. A blow that
  lands as the wind-up ends has only the wind-up to get there.
  A strike ends before its time in one of two ways. Its hero falls, is stunned or begins an ability, has its sprite taken
  by another, or the party is put somewhere else (`World._snap_all`): nothing of it is seen in that very frame
  (`let_go`). Or only its point is gone (`turn_back`): its target falls, the fight ends, its wind-up ends with nothing
  thrown. Then what is out (`_is_out`) turns round where it is (`there`, `turned`) and goes home as after a blow, in as
  much of that time as it is far out; a flame or an arc, which has no way home, goes out there. Its hero may walk on and
  face where it goes meanwhile; a shot thrown at one that still stands flies on and lands. When its hero strikes again
  before it is home, the new strike takes it up from where it is (`late`) and has it back by the time it throws.
  The base (`HeroStrike`, `hero_strike.gd`) keeps that clock and, for each frame, where the two stand (`from`, `foot`,
  `mark` where a blow strikes, `half` how far that body reaches, `way`). A class's script says in its `_init` how long
  its ways are and how its figure swings (`_least_out`, `_most_back`, `_swing`), and fills in hooks: `_borrow` asks for
  what it borrows of its hero, `_place` says where what it throws is (`at`), `_draw_strike` paints, and `_began`,
  `_threw`, `_struck` and `_lost` hear of what happens to it. It is a node beside the effects layer, under the class
  drawers and the numbers, that paints whole pixels (`DrawerCanvas`, `DrawerFighters`); one in its hero's own material
  has a canvas of its own (the lamb, the snake).
  `Bolts.advance_strikes` runs after the class drawers and before the sprites: every strike first sees whether a drawer
  has its hero or a part of it (`SpriteLoans.is_lent`), and gives way if so, a swing and a `Bolt` like any other's
  (`declined`); then each asks for what it borrows. `Bolts.fly`, after the sprites, places and paints them. While one
  lasts its hero faces the way it strikes (`Bolts.facing_of`). `BoltTrails` drops no trail behind it and gives it a
  bolt's small flash where it lands (`Bolts.landed`); the number and the contact are every blow's.
- **A guardian's move, drawn** (spec 307). `GuardianLooks` (`game/effects/monsters/`), made by the
  `World` after `ClassDrawers` (`World.guardian_looks`), holds one `GuardianLook` an ability id
  (`SCRIPTS`) and tells it of its wind-up, its landing, the blows of that tick, the statuses it left
  and their end, and of a wind-up lost (its monster stunned, stopped or dead, the hero it was aimed at fallen). A move
  that lands on nobody makes no event, so `World.sync` calls `GuardianLooks.settle` after the events:
  a wind-up the battle no longer has is lost, and the swing with it.
  A look only puts pieces in `World.fx` (`FxMove`, which paints from its age), under the budgets
  `guardian_tell`, `guardian_landing` and `guardian_cling`; its landing goes when its monster dies, and
  plays out when the party is wiped, but for Quake's, which shakes no more and closes (`QuakeLook.fight_over`).
  The wind-up is the base's: `FxGather` (the rim, which redraws the figure's own parts a pixel out in one flat colour
  behind it, and the motes) and an `FxFloorMark` a hero, shown while `MoveReach` says the move
  would land on it now: that asks `BattleAbilities.lands_on`, the question the battle's own
  `_receivers` asks, so the view holds no rule of reach. A landing piece that runs through the party
  is stretched to each hero the events say it struck (`_strike`, `_leave`), the fallen too. A move's own file says its landing. The body is `FightMoves`': the monster's
  own attack stretched over the wind-up (`play_attack`) with `CharacterMoves.GATHER` over it, and
  `KNOCK` for a hero thrown up. `AbilityEffects` draws no ring and no heavy blow for an id
  `GuardianLooks.takes`.

## Conventions

- One class per file, `class_name` in PascalCase, file in snake_case, a `##` doc comment on the class and on
  every public method.
- Signals for things that happened, methods for things to do. The sim does not use signals; it returns events.
- Scenes stay small and are composed in code or by instancing; logic lives in scripts, not in the editor.
- Tuning numbers live in data or in named constants with a comment saying what the number does.
