# What a frame costs

Read this before writing code that runs per event, per frame or per step of a path, and before measuring
a stutter.

- **Code that runs per event, per frame or per step of a path is hot, and the late game multiplies it.**
  A fight at depth sends dozens of events in a frame and keeps ~40 numbers and hundreds of particles
  alive, so a cost nobody sees in a fresh game stalls a level-250 party (a kill once froze for tens of
  milliseconds this way). Inside such a loop do not measure text (`Font.get_string_size`), search the
  tree (`find_children`), format a string key or read pixels (`Image.get_pixel`): work it out once and
  keep it (`FxText._box`, `SpriteBounds`' reach of a sheet), and lift whatever does not change out of the
  loop (`NumberPlace.place` works out the paths of the numbers showing once, not once per spot it
  tries). Two stalls of a level-60 fight were found this way (spec 193). A sheet's reach is 360
  poses played on a copy, 10 to 16 ms: asked for as a fight began, three sheets froze one frame for
  40 ms. Work done once a sheet is done before the fight, a little a frame: `World` plays 30 poses a
  `sync` from the frame a sprite is added (`SpriteBounds.measure_ahead`). Placing a number worked out
  ~90 boxes of its path for each of up to 30 spots, 1 to 10 ms a number with others showing: a
  path's shape does not depend on where it starts, so work the shape out once and slide it
  (`NumberPlace`'s `Arc`), and keep what a thing showing will do next between askers
  (`FxText.rects_ahead`). Call `queue_redraw` only while something drawn is changing
  (`UiMoment.advance`).
  A piece that paints a tube itself (`UiBar.draw_bar` in its `_draw`) is not a `UiBar`: it keeps
  its own glint and whatever trails, has its `ShownValues` see them (`HeroFrameView.glint_place`,
  `HeroFrameShown.trail`), and blinks on the shared clock by seeing `FramePiece.blink_dim()` only while something
  on it blinks, never `UiBar.step()` itself: a still hero frame is drawn 0 times (spec 208). Such
  a piece records what it paints while `UiBar.recording` is on (`HeroFrameView._paint`), so a test
  reads every stroke of it.
  A still frame is most frames, so what runs in one is weighed first (spec 194): a view's
  `ShownValues` sees what it shows, never `Simulation.tick` (at 15 ticks a second that is a
  rewording every fourth frame); a node whose `_draw` paints still things beside moving ones is
  redrawn whole for the moving ones, so give what moves a child of its own (`AmbienceLevel`'s
  `Motes`, `Glow`, `Sparks`); `UiText.width` looks up every character, some 6 microseconds a line, so a
  frame piece that lays out on a kill asks `FrameInk.of` (kept widths); and a sprite out of sight
  is not posed (`CharacterSprite` poses it as it shows). To see which step fills a slow frame,
  print from a scratch copy of `tools/godot/perf_steps.gd` at the end of a body, not inside
  `_lap`: a print there is timed into the next step. Whether the world is catching up is asked by the
  homes of the harness's rule "a late event" alone: the rest ask `World.may_animate`.
  A kill's frame (spec 198) is some thirty events and a hundred small things, none large: each of
  thirty-two listeners was called for every event, most returning at once (a listener now names
  its kinds, `World.listeners`); each number placed merged the box around every showing number's
  path again and worked out its arc twice, asking its box at every moment (the box is kept with
  the path, `FxText.bounds_ahead`; the other side is the arc turned about, `NumberPlace.Arc.turned`;
  a step is tried with `FxText.position_from`, not by moving the number). What is left is mostly
  nodes: a kill makes about 130 particles, coins and motes, some 5 to 20 microseconds each in play
  (3 alone, the rest the glow's and `perf`'s own hooks on the tree).
  In a `_draw` that paints single pixels, the number of canvas commands is not the cost (a few
  thousand `draw_rect` calls are about 15 microseconds to the renderer); each GDScript call is, about
  200 ns a pixel and 1000 ns if a callable is asked for its colour (spec 149 measured it): cut calls
  a pixel and paint runs as rectangles before reaching for a mesh or a texture. A shape of many points that turns
  or grows is a table of them, made as its drawer is set up and walked by index under the frame's `Transform2D`
  (`ShellbackSpiral`: at most 1,200 points, 0.34 ms in its heaviest frame). `Transform2D * PackedVector2Array` and
  `slice` are as quick, but each makes an array a frame.

## What hangs on a hero

A ribbon, the idle extras and a companion cost a hero 40 to 70 microseconds a frame in play, half of it the
ribbon. The eight with companions are held to what the Tinker's drone, sparks and ribbon cost.

- **A resting hero is posed anew every frame**, so neither `CharacterSprite.posed` nor a part's transform tells
  that it stands still: only a stunned one is left as it is. What hangs on a hero moves at its beat
  (`RiderBeat`), and in the frame between it rides along as a child of the sprite. Only what is on the figure
  may: a leaf or a drip that belongs to the world goes a pixel forward with a walking hero and jumps back,
  thirty times a second, which no still picture shows. Give it a canvas whose transform is the inverse of the
  sprite's (`HeroSparks._keep_aloft`), and look at the frames of a 60 fps clip with the ground held still.
- **A picture of more than a few runs is cheapest as a texture made while the drawer is set up**, one for each set of
  inks (`DruidStamp`): an oak's crown and the shade it throws took 180 microseconds a frame as lines and 95 as
  textures. What a test records (`DrawerCanvas.recording`) is still painted run by run, and so is what thins out.
  What such a picture costs to work out is paid by everybody as the game starts, where every class's drawer is made: go
  over a thing's own pixels and not its whole box, and time the drawer's `new()` beside another class's.
- **`draw_multiline_colors` with a width makes one primitive a line**, some 0.1 microseconds each, a transparent
  one too: hand it shorter arrays (`PixelTube`), not clear colours. A run of one colour is one line (`PixelInk.run`).
- **What moves a pixel a few times a second is laid when it does**: keep the step it was laid for (a floored
  clock, the world's column) and leave at once while that is the same. What only turns through a few states
  (a flame's strengths, a dither's four places, a band's seven steps) is laid for each of them when its colours
  change and picked from then on.
- **Weigh one class with the others left alone.** `perf` adds the four heroes' parts up, and the same hero
  reads half as much again in one place of the party as in another. A scratch copy of `perf.gd` with a meter
  that extends `PerfMeter` and adds the hero's class to `_process_label` and `_draw_label_of` tells them
  apart (`look.hero_class` of the `CharacterSprite` above the node), and setting a class's `role` in memory
  before the save is read puts it in any place. Take turns with the class you compare it to: another lane's
  run on the machine moves both by a third.
- To see which function it is, the engine's profiler over a scene of sixteen of one hero (below) counts
  the calls and the time of each.
- **Weigh one script by itself, in play.** `perf`'s totals swing by a fifth with the other lanes' runs, and a
  canvas drawn by a function connected to its `draw` counts for the item drawn before it. A script made in
  memory that extends the one to weigh, times each function others call around its `super()`, and stands in
  the list it is loaded from (`HeroStrike._scripts`, `ClassDrawers._scripts`) before the world is made tells
  it to a few microseconds. Weigh a drawer of today the same way to have something to hold it against, take
  turns, and go by the least of the rounds. An arc of two hundred pixels that asks a `Callable` for each
  costs twice what the same arc does gone through in place. Rims laid pixel by pixel were half a frame of the
  Lamplighter's Dazzle (0.35 ms); laid as upright runs, a tenth of it.
- **Some things that read like a question make an object each time.** `LabyrinthView.zone_look()` makes a
  `ZoneLook`, and `HeroLooks.tone_of` a tone at the first ask for a colourway: ask as the drawer is set up and
  keep the answer. `for x in [a, b]` makes an array at every pass (0.16 microseconds; `range(a, b, step)` 0.05).

## Measuring a stutter

Measure it, do not guess: `python tools/dev.py perf` plays the main scene headless at 60 fps for
`--seconds` (60) at the game's pace and prints, as JSON, each part's average and worst
milliseconds a frame (the driver, `World.sync` without its listeners, the effects, every other
script's `_process`, each `sim_event` listener by event kind, each script's `_draw` with its calls a
frame), the steps of `World.sync` and `Hud.advance`, and every frame over `--slow` (8 ms) with its
three largest parts and the events heard in it. `--top=N` prints the N largest parts as a table.
The party `perf` raises is a new game's four, so it never draws a Mage, Tinker or Witch
Doctor: to weigh one of their looks, pass a `--save` whose party holds the class (and, for a new game,
its artifact alone in `artifacts`: a starting class there is refused).
A fresh game hides most costs: without `--save` it plays a new game whose party is raised to
`--level` (60) with every node that level pays for; for a real one, pass `--save=` a copy of Zak's save
(`%APPDATA%/Godot/app_userdata/Colony/colony.save`, copied into `.shots/`, never the file itself;
the run reads it and writes nothing). Traps: the steps are timed from outside, by copies of the two
bodies in `tools/godot/perf_steps.gd` (`PerfSteps`). A change to `World.sync` or `Hud.advance`
fails nothing: `perf` times that body as one whole (the game's own function), leaves its steps
out, lists it under `"stale"` and names on stderr the copy to refresh and its new fingerprint. A
lane that renames a private member of `World` or `Hud` the copy reads fixes the copy so `compile`
passes (the file is always the lane's to touch); a `_draw` is an
estimate (its item's `draw` signal to the next), and a node drawn in its notification (a `Label`)
lands on the item drawn before it; `Performance.TIME_PROCESS` is not script time; each hero
or monster sheet's reach is measured once, 30 poses a `sync` over the 12 frames after its first
sprite is added (`SpriteBounds.measure_ahead`, the "reaches ahead" step), so do not mistake those
frames for a frame-by-frame cost; a change of stage is not a slow frame (the stage ahead, its
decoration and its monsters' sprites are made a part a frame before it: `docs/architecture.md`, "A
stage's view is built ahead"), so one over 8 ms at a crossing is a fault to find, unless the
party was sent there or fell seconds before; in situ a part costs about twice what a tight loop
measures, so set a budget from a `perf` run; and timings taken while another lane runs the suite
are rough.

`perf` opens no window. What an open one costs a frame is weighed in a throwaway test on its fixture that times
the window's `advance` over some hundred frames, in turns with what it is compared to. End it with `fail_test`:
`dev.py test` keeps what a script printed only when it fails (`.shots/tests_1.log`). Then delete it and its `.uid`.
What is hidden never draws, and `draws_of(item)` hears that item and none of its children, so a count of a window's
own draws can hold 0 to 0. A test that something costs little holds that what does not show is not moved: read the
clocks of its whole branch before and after a frame (`CastFixture._clocks_of`, `test_416`'s `test_r4_what_it_costs`).

What is not a frame of play (a window being made, a test) is weighed with the engine's own profiler, which
works headless: `godot_console --headless -d --profiling --path . -s <script.gd> < /dev/null` prints, about
once a second and for each long frame, every function's calls and its time, with and without what it calls.
