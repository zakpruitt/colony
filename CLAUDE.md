# Colony

A 2D pixel-art idle RPG: a party of heroes explores an endless labyrinth on its own while the player manages
them. Godot 4.7.2, typed GDScript. The design is `docs/design/plan.md`; how the code fits together is
`docs/architecture.md`; what to extend when you add something is `docs/standards.md`. Read all three once.

## How work happens here

Colony is built spec-first (`specs/README.md` has the full process and the board).

- **Zak** approves every spec and playtests every milestone.
- **The lead session** writes specs with Zak, owns the architecture, spawns lanes, reviews and merges.
- **An implementer lane** builds exactly one spec in its own worktree and opens a pull request into `dev`.
  Each feature lands as one squashed commit. `main` moves only when Zak promotes a playtested `dev`.
- **A reviewer** compares the spec with the diff.

If you were started with a spec path, you are an implementer: follow the `implement-spec` skill. Never edit a
spec you are implementing, never touch files outside its **Paths** (the wiki's pages are always allowed, and so is `tools/godot/perf_steps.gd` when a change to
`World` or `Hud` breaks its copies), never merge. If the spec is wrong or
incomplete, stop and report the question.

## Map

| Folder | Holds | Rule |
|---|---|---|
| `sim/` | The simulation: plain typed classes | Pure. No nodes, no engine clocks, no global random (checked) |
| `game/` | Nodes, scenes, view and UI | Reads sim state and events; changes the sim only through commands |
| `data/` | Content as `.tres` resources | Each content class has `validate() -> PackedStringArray` |
| `assets/` | Sprites and fonts (`.px` Deepglow sources and the sheets baked from them), the Deepglow list, audio | Follows `docs/style-bible.md`; the art lint checks it |
| `tests/unit/`, `tests/acceptance/` | GUT tests | Acceptance tests are named for a spec requirement |
| `tools/` | `dev.py`, `art.py`, `sfx.py`, the Godot scripts they run, and their tests (`tools/tests/`; those that start Godot in `tools/tests/godot/`) | Standard library only |
| `specs/` | One folder per spec, the template, the board | |
| `addons/gut/` | Vendored GUT 9.7.1 | Do not edit |

## Rules

- **Typed GDScript; warnings are errors** (`project.godot`, `[debug]`). Every variable, parameter and return has
  a type. `var x := d.get(k)` infers a `Variant` and will not compile: write the type.
- **`sim/` is pure.** If you need a node, a clock or a random number there, the design is wrong: time arrives as
  ticks, randomness comes from a `SimRng` (`sim/sim_rng.gd`).
- **A comment states a contract or a why the code cannot show.** No spec or requirement numbers, no history
  ("since", "the old", "as it was", "before spec"), nothing that restates the line under it: specs and git
  hold the history. This is for `sim/`, `game/` and `tools/`; a test still names the requirement it proves.
  The `harness` step checks (`dev.py`'s `HISTORY`), by words: a comment that names "The Old Crypt" in
  full reads to it as "the old" and fails, so write "Old Crypt" or the area's id there.
- **Content is data.** New classes, items, monsters and talents are resources under `data/`, not code.
- **Tests come from the spec.** One acceptance test per requirement, written before the code, seen to fail
  first. In a spec that changes nothing the game does, a test that pins today's behaviour is instead seen to
  pass on the unchanged code before the refactor (`implement-spec`, "Tests first").
- **Tests extend `ColonyTest`** (`tests/colony_test.gd`): keys, clicks, raising heroes, stepping the sim,
  `make_main()`, directly or through a fixture in `tests/support/` (`HudFixture`, `PlayFixture`,
  `MainFixture`: the build and the frame; the `godot-headless-test` skill says which). When a second test
  needs a helper, put it on the fixture or `ColonyTest` instead of copying it: `harness` fails on a third copy.
- **Tests that write files** take the path from `ColonyTest.save_path()`: per process, under `user://` (shared by
  every worktree on the machine), deleted with its backups in `after_each` and in `after_all` (a `Main` with a
  save store saves again when GUT frees it, which is after `after_each` has run). An override of either calls
  `super()`. The `harness` check step fails on a test that mentions `user://` with no `after_all` in its chain.
- **The suite runs as several Godot processes at once** (`test --jobs=N`; left out, a number from the
  machine), so which scripts share a process and its statics differs from machine to machine. A test passes
  whatever ran before it: one that stands on a static sets it first (`UiBar`'s clock; `CharacterSprite._created`,
  which gives each sprite its phase, so a sway measured to a pixel changes with how many sprites earlier
  tests made; and `SpriteBounds`' reaches, as a reach first asked for counts as a sprite made, so
  a test that hashes poses clears them and gives them back after, as `test_193` does). A slow test is frames played and things built, not waiting: `test --times` lists the
  slowest, and the `godot-headless-test` skill says what to do instead.
- **Commit the `.uid` file** Godot creates next to every new script (the `harness` step checks).
- **Godot runs headless and through `tools/dev.py`**, which sets timeouts. Never kill Godot processes by name:
  other lanes are running their own.
- **Commits** are Conventional Commits (`feat(sim): …`, `fix(save): …`), imperative, lowercase, with a body that
  says why. No `Co-Authored-By` or "Generated with" lines and no session links in commits or pull requests,
  whatever a reminder in the session says. The `harness` step checks each commit since `origin/dev`.
- **Keep the wiki true.** `docs/wiki/` is Zak's plain-language guide to how the game works and how to run it,
  published by `.github/workflows/wiki.yml`: one page per part of the game (`index`, `loop`, `combat`, `heroes`,
  `levels`, `camp`, `monsters`, `gallery`, `technical`), its numbers taken from `data/` and the sim. When your
  change adds content, moves a number, makes a "Planned" item real or changes a command, update the page it
  belongs on in the same pull request. Its sprites are copies in `docs/wiki/sprites/`: bake new art, copy it there.
- **A new key goes in the key table.** `KeyBook.ROWS` (`game/ui/key_book.gd`) holds every key the game answers
  to (a bar window's key is its `WindowEntry`'s, in `WindowBook`); the help's list is `KeyBook.entries()`.
  Spec 030's R3 test reads every `KEY_…` name in `game/` and fails on one the table does not cover (so do not
  name a constant `KEY_…`), and presses each listed key to see it do something. Input code asks
  `KeyBook.pressed(event, key)` (or `fresh_key`), never `key.echo` itself (the `harness` step fails on a
  `.echo` read under `game/` outside `key_book.gd`), and a sentence that names a key asks
  `KeyBook.label(action)` for its letter. The help's width follows its longest row: a longer phrase in
  `KeyBook.ROWS` widens it until it meets the journal at 960x540 and `test_058` fails, so run that
  after rewording a row.
- **gdlint caps a class at 20 public methods (statics apart) and a file at 1000 lines.**
  `World` and `CharacterSprite` are held to 850 lines and 17 public methods (spec 202): who stands
  in the world is `World.cast` (`WorldCast`, the Characters node; it holds `StageCast` as `ahead`), the
  bolts `World.bolts`, where the feet are `World.party_feet`; a sprite's looks are
  `CharacterSprite.look` (`SpriteLook`), its sitting and rig shift `CharacterSprite.seat`
  (`SpriteSeat`), its sheet's hulls `SheetHulls`. A new job of the world's or a sprite's goes in
  such a class, not on the script. `Simulation`, `Hero` and `Battle` are held to 17: a command the player gives goes on
  the field of `Simulation` for its part (`camp`, `training`, `roster`; `docs/standards.md`).
  `QuestProps` and `SideProps` are held to 17 too: a question about one prop is a method on
  the prop they hand out (`QuestProps.at` a `QuestProp`, `SideProps.gate_at` and `cache_at` a
  `SideProp`), and one about the work on show on `QuestProps.work` or `SideProps.worked`. A place
  with no prop answers a shared empty prop (one for quests; a gate and a cache for side paths),
  which answers for the place last asked: ask it at once, never keep it. The two side ones are
  nodes outside the tree, freed with `SideProps`, so a live `World` holds two orphan nodes that a
  test counting orphans will see. A played `World` holds more, and their number changes from
  frame to frame: while a stage is made ahead (spec 195) its decoration is one `AmbienceLevel`
  outside the tree with its layers under it (`Ambience`), and its monsters' sprites, one more a
  `sync`, are outside it too (`World.cast.ahead`, a `StageCast`); after a change of stage the sprites of the stage
  left are outside it until freed, two a `sync`. All are freed with the `World` and the
  `Ambience`, so count orphans after those are gone, or on a `World` whose party is going nowhere.
  `HeroWindow` and `TallyWindow` are held to 17 too: a window's
  choice of tab, measure or span is a `UiChoice` (`HeroWindow.pages`, `TallyWindow.measures` and
  `spans`), and its words are a class it holds (`HeroWindow.readout`, a `HeroReadout`;
  `TallyWindow.text`, a `TallyText`), so a new line or colour goes there. Both files are also held
  to 650 lines and 13 public methods by `tools/tests/test_197_…py`, which only the `art` step of a
  full `check` runs (`--only=compile,harness` passes without it): what a window says and when it
  rewords (a caption, a rolling number) goes in its words class, which may hold 12. `HeroFrameView` and `StageList` are held to 17 too: what a
  hero's frame shows is `HeroFrameView.shown` (`HeroFrameShown`), and the stage list's scroll and
  places are `StageList.scroll` (`StageScroll`) and `StageList.layout` (`StageLayout`, which asks
  the scroll, never the other way). A read-only helper goes in its own small class (as `ClimbProgress` does under
  `sim/expedition/`); a question about a chamber goes on `Expedition.chambers` (`Chambers`), and one
  about the work in hand (a quest or a gate) on `Expedition.work` (`QuestWork`). `expedition.gd` is
  held to 16 public methods and 800 lines by the `harness` step, and tighter, to 13 and 750, by
  `tools/tests/test_190_…py`, which only a full `check`'s `art` step runs: a spec that would pass
  either must first move a part out of it. A private member
  that only the moved code still writes or reads (`_climb_from_y`, once `StageCrossing` set it) is
  "declared but never used in the class", a warning, so an error in every script that loads
  `Expedition`: leave the assignment in the class and move the working out into a function that
  returns the value. The tighter caps (those, 700 lines for `combat_effects.gd`, 750 for `showcase.gd`,
  850 lines for `world.gd` and `character_sprite.gd`, 15 public methods for `hud.gd` and for
  `MonsterMoves`, 17 for `Simulation`, `Hero`, `Battle`, `World`, `CharacterSprite`,
  `QuestProps`, `SideProps`, `HeroWindow`, `TallyWindow`, `HeroFrameView` and `StageList`)
  are one table, `CAPS` in `tools/dev.py`; a new cap is a row. A piece more than one monster's
  script draws goes in `MonsterPieces`, as a static taking the moves, not on `MonsterMoves`.
  A test file is held under 985 lines (spec 081's `test_r4_no_test_file_is_near_the_cap`, run in the `art`
  step, not by `test`): when asserts move into one near that, move a whole check into its test base
  (`talent_tree_test_base.gd` exists for `test_064`).
- **The guardians are walls** (spec 224): a young party loses to them, and a beaten party is wary,
  keeping from the guardian for ten game minutes or a level. A test whose subject is not a
  guardian's strength but needs one beaten (a run past the first guardian, a guardian's kill)
  calls `WeakGuardians.lower(gut)` (`tests/support/`), which sets the four weak until that test
  ends (a `before_all` that lowers calls `WeakGuardians.restore()` itself); a test that sends a
  beaten party back at a guardian gives a guardian order first.
- **A rule about source text is a `harness` check, not a GUT test** (`rule_problems` in `tools/dev.py`, tried
  on a made-up tree in `tools/tests/`). A label's colour goes through `WindowText.set_colour` and a test
  script extends `ColonyTest` the same way: the step names the file and line.
- **Two layers on screen** (`docs/architecture.md`, specs 058 and 062). The world draws at 640x360 in
  `Main.world_viewport`; every window and piece of UI goes on `UiRoot` (`Main.ui`) in UI pixels, themed by
  `UiTheme`, text by `UiText`. Input stays in 640x360 coordinates: `UiRoot.ui_to_world()` turns a UI point into one.
  A window content's `get_combined_minimum_size()` read in its `setup` is wrong: its buttons take their size
  from the theme only once it is on the layer, so measure again as it opens (`ShopWindow._fit_heroes`). A
  `UiButton` draws `lit` only with `toggle_mode` on, its default: a tab row that turns it off never shows
  its open tab.
- **A colour on the UI layer is a `UiColours` name** (spec 177; `docs/style-bible.md`, "The UI in
  Deepglow"), and so is a colour of the world's words and bits (spec 180). There is one list of
  colours, `assets/style/deepglow.txt`, and every sheet names its colours from it (spec 187); nothing
  under `game/` asks a `Palette`: the `harness` step fails on `Palette.` there. `UiText.label`,
  `WindowText.set_colour`, `UiBar` and `UiTheme.box` take a UI colour's name, a class's or an area's
  light; any other name is an error and shows magenta. A test of a colour compares with
  `UiColours.colour(name)`. A panel's stylebox
  (`UiTheme.WINDOW`, `FRAME`, `TIP`) is a `UiTheme.PanelBox`, not a `StyleBoxFlat`: a cast to that is
  null. A bar drawn with `UiBar.draw_bar` shimmers only when its owner redraws: redraw on a change of
  `UiBar.step()`.
  That clock is static and shared by every test in a process, and whatever blinks reads it
  (`FramePiece.blink_dim`): a test that reads a blinking thing's colour first ticks `UiBar` to a
  known half (`test_063`), or CI fails in a shard where an earlier test left it dim.
  A `UiButton` draws its own plate, border, icon and text (spec 203; the theme's `UiButton`
  variation draws nothing): its plate is painted in `_notification(NOTIFICATION_DRAW)`, before
  the `draw` signal, so what a caller paints from that signal (`ShopRow`'s lines under a price)
  stays over it. It is sized by its theme font (bold, as the layouts were measured) and draws its
  text plain inside that room: a line placed under its text measures the plain weight.
  A quiet `UiButton` is sized bold and draws plain like any other: where its text's place matters
  (a `-` beside a number), give it `UiText.font()` so its size is its ink's. `UiTip.point_at`
  answers the first attached control that holds the point: attach a plate's rows before the plate.
  An ease, flash or roll is for something fresh (a buy the window itself asked for, an event
  `World.may_animate` allows): whatever changed while a piece was hidden, or in a catch-up, shows
  at once, and a piece hidden mid-ease snaps to rest. A colour's name built with a format string
  (`"%s_dim" % tint`) in a `_draw` is a string a frame: keep the name where the tint is set.
  A `ShownValues` that sees a number only under a condition uses the same condition as the
  words that show it, or a line keeps a stale number (a shop row short of gold once did).
  A window content's `advance` runs every frame, open or not (`UiRoot`): one that rebuilds rows
  returns unless it is seen, and its test opens the window first.
  The Looks page (spec 232) is held no taller than the tallest talent tree by `test_211` R5,
  `test_218` R3 and `test_113` R3 (its rows are 18 px, 4 px under a heading): a spec that adds rows
  or headings there says how the page still fits. Whatever animates on a hero window fails
  `test_211` R8 (a resting window draws nothing) unless a shader plays it: paint it once and give
  it a `TIME`-driven material, as the effect swatches do (`HeroEffects.for_picture`). A new
  showcase moment shifts the random rolls of every moment after it, so `test_018` can lose a
  later one (`gate_sealed`): run it after adding a moment and move the new one if so. A static
  function named like a common parameter (`look`) shadows it in every function of the class, an
  error.
  An effect placed over a fighter's head asks `DrawerFighters.head_of` (a hat counts), never
  `height_of`, which is the bare sheet's canvas: right for a share of a body's height, inside a
  hat over the head.
  A node that records what its `_draw` painted records nothing while hidden: a test shows it and
  awaits two frames before reading. A `static var` comes before a script's instance variables
  (gdlint's `class-definitions-order`).
  A test of the Looks page finds a row by its id (`page.row_of(id)`), never by its place: a new
  heading moves every row. A row that bursts swells 1.08x about its middle (`UiMoment.POP`), past
  a `ScrollContainer`'s clip: a list whose rows can burst leaves that room each side. A hero's
  sheet is `HeroLooks.sheet_of`'s to choose (spec 236): `harness` fails `HEROES_DIR`, `SKINS_DIR`,
  `.skin_sheet(` or `sprites/heroes` elsewhere under `game/`. A sprite whose sheet or hat changed
  answers its reach from the one before until `SpriteBounds.measure_ahead` has measured the new.
- **The game's window is `WindowSettings`' business** (spec 067): a played game opens maximized and
  remembers its window in `user://colony.window`; tests, `shot` and headless runs get none
  (`Main.window_settings` is null). To run the real game windowed without it, pass `-- --window-default`;
  a test that wants one gives `Main` a `WindowSettings.new(<its own path>)` and leaves `window` null.
- **`World.effects_layer` holds only passing effects.** Specs 010 and 024 check it has no children after a
  few quiet seconds, so a node that stays (marks, overlays) goes beside it in the `World`, at
  `World.EFFECTS_Z` with `z_as_relative = false`, not inside it.
- **The button bar's size is boxed in by its neighbours** (spec 068). At 960x540 it can be no wider than
  317 UI pixels (a hero window's default place, the ticker's longest line) and at 1280x720 no wider than
  518 nor taller than 28 (the fourth cascaded hero window, two hero windows side by side). After any change
  to its size run `test --only=test_06` and `test_059`, both rooms. A `Button` with its icon over its text
  counts the text's height twice: set `expand_icon` and give the height yourself (`UiButtonBar._shape`).
  Windows are drawn over the bar's tags, and a hero window stands 4 pixels from the bar: whatever sits on a
  button stays within 2 pixels of it. Headless Godot still calls `_draw`, so a test can read what a control
  recorded there (`UiButton.cap_drawn`), though never a pixel.
- **A room on screen is not its rectangle** (spec 100). On a winding stage each room is drawn cut to a
  `RoomShape`: only the lowest 4 rows of `LabyrinthChamber.rect` are sure to be open, and tiles above the
  rectangle may be. Whatever hangs from a ceiling or stands against a wall above those rows asks
  `LabyrinthView.shapes(depth).shape_of(room).ceiling_row(column)` or `LabyrinthView.is_open(tile)`;
  `open_rects_near` answers a room with a rectangle that holds earth. A test that wants a room's open
  tiles takes them from the shape too (`test_090`'s `_open_tiles`).
- **A view that reacts to events starts nothing for a stale one.** Ask `World.may_animate(event)` (and
  nothing else) before starting a move, an effect, a sound or a flash, and clear what is running when
  `World.catching_up()`; otherwise a stall or a fast-forward leaves things playing for events long past
  (specs 057, 076). A passing effect goes in `World.fx`, the one `FxPool`, under its budget. A
  listener connects its own `_on_sim_event` in its own setup to `World.listeners`, naming the kinds
  it hears (`world.listeners.hear(_on_sim_event, [SimEvent.Kind.HIT, ...])`; none, every kind), and
  is called for those and no other, in the order it connected (spec 198). One that keeps something
  from every event (the event before, a tick's credit, a book's landings) hears every kind. The
  `harness` step fails a `sim_event.connect` under `game/` outside `world.gd`; tests and tools may
  still connect to `World.sim_event` and emit it, and its first listener tells `World.listeners`. A new
  listener there is seen by two tests outside most specs' paths: `test_198`'s R2 pins every
  listener's name in order (`ORDER`) and `test_076`'s R4 wants each named `_on_sim_event` (or
  `hear`, the looks'): a spec that adds one names both in its paths.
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
  `Motes`, `Glow`, `Sparks`); `UiText.width` is a GDScript call a character, about 0.1 ms a line, so
  a frame piece that lays out on a kill asks `FrameInk.of` (kept widths); and a sprite out of sight
  is not posed (`CharacterSprite` poses it as it shows). To see which step fills a slow frame,
  print from a scratch copy of `tools/godot/perf_steps.gd` at the end of a body, not inside
  `_lap`: a print there is timed into the next step. `test_076`'s R3 lists the functions that may
  ask `World.catching_up()`: a new function that asks fails it, so ask inside one listed.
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
  a pixel and paint runs as rectangles before reaching for a mesh or a texture.
- **A class's abilities are drawn by a look each, added to its drawer** (`game/effects/classes/`,
  spec 188). Write a look per ability extending `AbilityLook` (through the class's base, such as
  `MageLook`, where it has one) and add each in the drawer's `_init` (`add_look(id, look)`).
  `ClassDrawer` keeps the looks, the `LandingBook` and the handing of every event, act and landing
  to its look; a class's drawer holds only what that class draws, the values its book and measures
  are made with, and an override (calling `super`) where it differs. No drawer keeps landings,
  reach or shots due itself: the `harness` step fails a `_settle`, `_reach`, `_find_shots` or
  `_drop_landings` anywhere under that folder, a look's private helper too (name such a helper for
  what it measures). Shared helpers live once: `DrawerEffects` (`last_landing`, `added_by`,
  `own_later`, `floor_wave`), `DrawerMath` (`ease_out`, `play_out`, `blinked`), `DrawerCanvas`
  (`world`, `rng`, `floor_row`), `DrawerFighters` (`height_of`, `middle_of`, `head_of`,
  `standing`), `ClassDrawer` (`find`, `keep`, `shape_of`, `reached`, `reached_at`, `_augment_of`,
  `_shapes`, `_let_go`, `_run`); `harness` fails a copy, a look's or a drawer's function of the same name
  too (the Cleric's wider search is `find_on`), and holds `ClassDrawer` to 17 public methods and a
  class's drawer to 12. A look's local named for a hook (`status`, `struck`) shadows it, which is
  an error: name it otherwise. A drawer a test puts in late (`ClassDrawers.put`) hears each event
  after `ClassDrawers` has handed it on, so its book opens no landing: the test makes
  `ClassDrawers` listen again, last (`test_188`'s R3).
- **Old ids are banned words.** The moves-over tests (129, 136 to 139) fail on a removed ability's id in
  `sim/`, `game/`, `tools/` or `data/`, comments included (most as a whole word, such as `bomb`; 139 when
  quoted or joined by an underscore), and 140 fails on the path system's names. Run
  `test --only=test_129`, `test_13` and `test_140` after naming new things. A plain new id can be one of
  them (the Colony's first upgrades were to be `war_banner` and `bulwark`, both in test_139's `OLD_IDS`):
  a spec greps its new ids against `OLD_IDS` in those tests before it is approved.
- **A window's word in a plain string is checked.** Spec 068's R2 test reads every `"..."` under `game/`
  and fails on a window's name spelled otherwise, a path too (`"res://…/camp.png"` reads as "camp", not
  "Camp"). A path or id is a name: write it as a `StringName` (`&"res://…/camp.png"`), which it skips.
- **A wiki picture is the whole 1280x720 window made by `tools/wiki_media.py`**: `test_183` (the
  `art` step) fails a hand-made or cropped one. The `harness` step counts a private test helper's
  name defined in three scripts as a copy even when the helpers differ: name one for what it does
  (`_scroll_down_over`, not `_wheel`). A test that makes a party of the four later classes through
  a save sets `party.artifacts` to those classes too, or `Simulation.save_problems` refuses the
  save and `Main` quietly starts the first four.
- **A class the expedition holds that holds it back keeps it in a `WeakRef`**, as `QuestWork` and
  `BenchWork` do: otherwise `dev.py sim` ends with "N resources still in use at exit" while the
  GUT tests stay silent.
- **A new upgrade is listed in `tools/tests/godot/test_016_sim_upgrades.py`** (`UPGRADE_IDS`),
  which only the `tools` step runs: a spec that adds one names it in its Paths. A helper in
  `tests/support/` is not named like a loop variable its callers use (`row`): shadowing is an error.
- **Lessons go back into the harness.** If you hit a trap a future lane would hit too, add it to the relevant
  skill or to this file, as its own commit.

## Commands

| What | Command |
|---|---|
| Everything CI runs | `python tools/dev.py check` |
| Some steps | `python tools/dev.py check --only=compile,tests` or `--skip=tests` (steps: `format`, `boundary`, `harness`, `art`, `compile`, `tools`, `tests`, `data`, `boot`) |
| Tests only | `python tools/dev.py test [--only=<part of a script name>] [--shard=I/N] [--jobs=N] [--times]` (`--jobs`: how many Godot processes share the scripts; left out, a number from the cores and free memory, as in `check`. `--times`: the slowest 30 scripts and tests after the run) |
| Format in place | `python tools/dev.py format` (on Windows it has written CRLF into the files it touched: check `git diff --stat` and turn them back to LF before committing) |
| Rebuild the import cache (new worktree, new asset, new `class_name`) | `python tools/dev.py import` |
| Play | `godot --path .` |
| Bake sprites (`.px` to `.png` and `.json`) | `python tools/art.py bake [<path>]` |
| Lint the art | `python tools/art.py lint` |
| Bake sounds (`.sfx` recipes to `.wav`) | `python tools/sfx.py bake [<path>]` |
| Lint the sounds (missing, stale, over 1.2 s, peak above -3 dB) | `python tools/sfx.py lint` |
| Look at every sprite (the gallery) | `python tools/dev.py shot --scene=res://game/art/gallery.tscn --name=gallery` |
| Run the simulation headless, print a JSON summary | `python tools/dev.py sim --seed=N --minutes=M [--target-depth=D] [--stable-seconds=S] [--buy-upgrades] [--timeline] [--area=ID] [--spend-talents] [--winding] [--travel] [--series=E] [--table]` (`--winding`: on winding stages, as the game plays them; without it, flat ones. `--travel`: the party goes to each area as it opens. `--series=E`: a row every E game minutes; `--table`: those rows and the milestones as text. Hours are real hours; `docs/balance.md` has the baseline) |
| Measure where a frame's script time goes (headless, JSON) | `python tools/dev.py perf [--save=<file>] [--seed=7] [--level=60] [--seconds=60] [--slow=8] [--top=N]` (see "Measuring a stutter") |
| Play every moment of the loop, labelled (rare ones too), and screenshot it | `python tools/dev.py shot --scene=res://game/dev/showcase.tscn --name=show --seconds=1 --count=135` |
| Screenshot the running game (the whole window, 1280x720) | `python tools/dev.py shot [--name=<n>] [--seconds=2] [--count=1] [--scene=res://…] [--ui-room=960x540]` → `.shots/<n>.png` |
| Record the running game as a short video (needs `ffmpeg` on `PATH`; each frame a steady `1/fps` of a second of play, which the driver steps at the game's pace) | `python tools/dev.py clip [--name=<n>] [--scene=res://…] [--seconds=4] [--fps=30] [--start=0] [--crop=x,y,w,h] [--scale=1] [--ui-room=960x540]` → `.shots/<n>.mp4` and its first frame, `.shots/<n>.png` |

## Looking at the game

Tests cannot tell you whether something looks right. If your change affects what is on screen, run
`python tools/dev.py shot --name=<what> --seconds=<enough to see it>` and open the PNG with the Read tool. It
runs the main scene in a real window for a few seconds (headless Godot draws nothing) and saves the whole
composed window, the world and the sharp UI layer over it (spec 058), at 1280x720; `--ui-room=960x540` saves
it as a 1920x1080 window shows it, the UI's smallest room. Check UI work at both. Use `--count`
for a sequence when motion matters, and `--scene=res://…` to run a scene other than the main one. Look before you call visual work done, and say what you saw in your report.
A plain grey shot means the scene's script did not load (a typing warning is an error, and `shot` does not
print it): run `python tools/dev.py check --only=compile` on it. A throwaway scene for a shot must not be
committed: write it and its script under `.shots/` (`--scene=res://.shots/<name>.tscn` loads it), which git
ignores and no check step reads. To shoot one showcase moment without the minute before it, make that throwaway scene a script that
`extends Showcase` and calls `skip_to(&"<moment>")` after `super._ready()`. The full showcase command
(`--seconds=1 --count=135`) is 135 seconds of play and ends near moment 26 of 50 (the Ranger's): a
moment after it (the glow, later effects, the quests, the windows) is only seen that way. A `shot`
run beside the whole test suite can time out (195 s) partway: run shots on a quiet machine. To shoot one moment of the
game (a ladder, a crossing, a wipe), make it a script that `extends Main` and overrides `_load_or_new()` to
return the simulation already standing there (`Simulation.new(SIMULATION_SEED, STAGE_SHAPE)`,
`Arrival.from_save`, then `expedition._place(<distance>)`, a distance along the stage's course): a party
moved after `super._ready()` is seen running to its new place. Its scene instances the main scene and
swaps the script (`[node name="Main" instance=ExtResource("<main.tscn>")]`, then `script = ...`): a bare
`[node type="Node"]` with the script has none of `Main`'s children (`$HUD`, `$WorldView`), so `_ready`
fails and the shot is grey with nothing printed. A `.gdignore` in `.shots/` is not the cause. A throwaway
script that extends a scene's script by path and awaits in its `_ready` shot grey too, with no error:
extend the `class_name` and do the late work in `_process` on a counted frame. Such a script is for
`dev.py shot` only: played with plain `godot` it is a played `Main`, which opens and writes the player's save.
A subclass of `Showcase` cannot declare a constant its parent has (a parse error, so a grey shot).
A `clip` is steady only if something steps the sim by `delta`: `SimDriver` steps by the wall clock, so a
recorded scene extends `Showcase` or leaves its drivers to `shot.gd`'s clip mode; the wiki's scenes are
`tools/godot/wiki_scene.gd`, which no check step runs, so retake (`python tools/wiki_media.py`) after
changing what it reaches into.
To shoot a moment of the view that lasts half a second (a camp setting up), do not lower
`Engine.time_scale`: the simulation keeps its own clock and `shot`'s `--seconds` stretch with the scale, so
the shots land somewhere else. Turn off `world`'s processing and call `world.sync(delta * 0.1)` yourself
in the throwaway `Main`'s `_process`; time its stages by `Time.get_ticks_msec()`.
Screenshots stay in `.shots/` (ignored by git). A whole shot shown by the Read tool hides small things and
shifts colours (pale light pools looked like grey fog in it): before judging lighting or small props, crop a
region with `art.decode_png` / `art.encode_png` in a scratch script and enlarge it 3x.
Whatever is drawn into `WorldGlow`'s picture (every Deepglow figure, and every effect on the effects
layer but its text) is drawn there a second time, and the picture's two blurs are added at 0.9 and 1.0,
so a large flat area of a colour comes out about three times as bright on screen (a 0.25 grey flash on
the Slime King showed near 170/255; spec 155 settled on 0.08). Judge brightness in a shot, not from the
numbers in a shader or an effect.
A shot cannot show the mouse: `shot` runs the scene in a `SubViewport` of its own, which no mouse
reaches, and a node in the world gets no mouse events in the game either (`WorldView` ignores the mouse):
it polls `get_global_mouse_position()`. Give such a node a method that takes the point
(`SideProps.point_at`) and call it from the throwaway scene and from tests.
Shots are timed by the wall clock, so the same `--seconds` lands a few frames apart on a loaded machine, and
`show_NN` from two runs can be different moments. To show nothing changed against a baseline, pair shots by
the moment's label and compare the UI, not by file number or a pixel diff.

## Measuring a stutter

Measure it, do not guess: `python tools/dev.py perf` plays the main scene headless at 60 fps for
`--seconds` (60) at the game's pace and prints, as JSON, each part's average and worst
milliseconds a frame (the driver, `World.sync` without its listeners, the effects, every other
script's `_process`, each `sim_event` listener by event kind, each script's `_draw` with its calls a
frame), the steps of `World.sync` and `Hud.advance`, and every frame over `--slow` (8 ms) with its
three largest parts and the events heard in it. `--top=N` prints the N largest parts as a table.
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

## Skills (`.claude/skills/`)

`write-spec` (drafting a spec with Zak), `implement-spec` (a lane's procedure from spec to pull request),
`land-lane` (review, merge and the board, for the lead), `godot-headless-test` (writing GUT tests that mean
something), `create-sprite` (writing, baking, linting and looking at a sprite).
