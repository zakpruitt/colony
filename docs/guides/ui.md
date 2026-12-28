# The UI

Read this before changing anything under `game/ui/` or `game/hud/`, a window, a key or a word on screen.

- **A new key goes in the key table.** `KeyBook.ROWS` (`game/ui/key_book.gd`) holds every key the game answers
  to (a bar window's key is its `WindowEntry`'s, in `WindowBook`); the help's list is `KeyBook.help_entries()`, which leaves
  out the actions in `KeyBook.TESTING`.
  Spec 030's R3 test reads every `KEY_…` name in `game/` and fails on one the table does not cover (so do not
  name a constant `KEY_…`), and presses each listed key to see it do something. Input code asks
  `KeyBook.pressed(event, key)` (or `fresh_key`), never `key.echo` itself (the `harness` step fails on a
  `.echo` read under `game/` outside `key_book.gd`), and a sentence that names a key asks
  `KeyBook.label(action)` for its letter. The help's width follows its longest row: a longer phrase in
  `KeyBook.ROWS` widens it until it meets the journal at 960x540 and `test_058` fails, so run that
  after rewording a row.

- **Two layers on screen** (`docs/architecture.md`, specs 058, 062 and 263). The world draws at 640x360 in
  `Main.world_viewport`; every window and piece of UI goes on `UiRoot` (`Main.ui`) in UI pixels, themed by
  `UiTheme`, text by `UiText`. Input is in the window's
  own coordinates, world pixels from its corner: `UiRoot.ui_to_world()` turns a UI point into one.
  The window can be any size and shape: the UI has all of it, the world a 640x360 picture in the middle
  (`UiRoot.picture()`), any number of times bigger. A point of the world's view goes to the layer through
  `UiRoot.view_to_ui()`, never `world_to_ui()`: the two agree in a 16:9 window and nowhere else, so try
  what follows the world at 2560x1080 and 1000x1000 too (`shot --window=…`). A control's own place
  is snapped to whole units of the window, which are not whole screen pixels at a part scale: what must
  stand on a screen pixel outside the UI layer is placed by its `CanvasLayer`'s transform (`WorldView`),
  and only a shot shows it, never a headless test.
  A window content's `get_combined_minimum_size()` read in its `setup` is wrong: its buttons take their size
  from the theme only once it is on the layer, so measure again as it opens (`ShopWindow._fit`). A
  `UiButton` draws `lit` only with `toggle_mode` on, its default: a tab row that turns it off never shows
  its open tab. A `UiButton` without a key hint sets its own `custom_minimum_size.x` to 0 as it
  enters the tree, so a width given before is lost and, in a container, its words spill past its
  plate: give it a fixed-size holder and anchor it full (`WorkshopPanel`'s level prices). One placed by
  hand, in no container, keeps the size it had in the default font before it was on the layer: set its
  `size` on its `ready` (`RosterCard._button`). The Camp's tab
  row is laid out again after a change of tab: a test that clicks a tab right after `Q` or `E`
  awaits a frame first, or the click lands where the button stood before. So does one that clicks in the
  camp: a tab never shown lies over the scene until then, and takes the click.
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
  A Buildings row has no width to give away (spec 326): `Damage and healing +98% > +100%`
  takes 183 of the text column's 185 pixels and `4 benched: resources +72% > +80%` all 185, so
  `ShopRow.EACH_BUTTON_WIDE` cannot grow. What a price needs more of is height (the row is 48 tall),
  so `PriceButton` folds four long parts two and two.
  A `UiButton` draws its own plate, border, icon and text (spec 203; the theme's `UiButton`
  variation draws nothing): its plate is painted in `_notification(NOTIFICATION_DRAW)`, before
  the `draw` signal, so what a caller paints from that signal
  stays over it. It is sized by its theme font (bold, as the layouts were measured) and draws its
  text plain inside that room: a line placed under its text measures the plain weight.
  A `UiButton` with a 16-pixel icon beside its words is 4 pixels taller than one of words alone, and its
  words float in the room the bold weight measured, so the gap after the icon differs from button to
  button: give it state boxes with `CampTabs.PAD_Y` over and under, and `UiText.font()`.
  A quiet `UiButton` is sized bold and draws plain like any other: where its text's place matters
  (a `-` beside a number), give it `UiText.font()` so its size is its ink's. `UiTip.point_at`
  answers the first attached control that holds the point: attach a plate's rows before the plate.
  A button whose words change (`On`, `Off`) moves whatever stands after it in its row: size it for
  the wider word in `_ready`, plus `UiText.SPACING`, which the engine counts and `hinted_width` does
  not (`SettingsPanel.OnSwitch`).
  An ease, flash or roll is for something fresh (a buy the window itself asked for, an event
  `World.may_animate` allows): whatever changed while a piece was hidden, or in a catch-up, shows
  at once, and a piece hidden mid-ease snaps to rest. A colour's name built with a format string
  (`"%s_dim" % tint`) in a `_draw` is a string a frame: keep the name where the tint is set.
  A `ShownValues` that sees a number only under a condition uses the same condition as the
  words that show it, or a line keeps a stale number (a shop row short of gold once did).
  `WindowContent._hidden` runs once the window has eased shut, and not at all if it is opened again
  before that: what closing must forget goes on `UiWindow.open_changed` (`AreaMapWindow`). The Map's
  mastery line has 157 pixels before it widens the window (`Mastery 0: +4% gold at rank 1` inks 158).
  A window content's `advance` runs every frame, open or not (`UiRoot`): one that rebuilds rows
  returns unless it is seen, and its test opens the window first.
  A `CharacterSprite` on a window moves by its own `_process`, and so do its `HeroLife` (blinks,
  drone), `HeroSparks` and `HeroCloth`, at the real clock, and keeps the world's order. Make one with
  `WindowFigure.create`, which stills it and puts it in its window's order, then advance it and
  `WindowFigure.extras_of` it yourself while it is seen (`CampScene.advance`, `HeroFigure.advance`). Leaving a move part way, `play_move(&"")`
  snaps the pose to rest: to ease it out, run `sprite.moves.advance` alone back to the move's start or
  on to its end first (`HeroFigure._let_go`). A closed window's contents are hidden, so they draw nothing, but
  their `_process` still runs.
  `ScrollContainer.ensure_control_visible` on a tab shown that same moment does nothing: its rows
  have no place until the frame's layout. Defer it (`ShopWindow.show_upgrade`). Overlapping
  boxes answer `UiTip.point_at` by the
  order they were given tips, not their order in the tree: give the hindmost its tip last
  (`CampScene.add_tips` goes through its pieces from the front).
  What stands in the camp scene is a `CampPiece` (one class, one line in `CampScene.setup`). Its box is made
  by `_box` with what a click does, which hands its `gui_input` to `CampScene.looking.hear`
  (`CampPan`), and stands at `place_of`, never at a spot's own pixels: a box
  that picks on its own press picks at the start of every drag across it, and one placed without
  the pan stands in the wrong place once the camp is wider than its view. A test widens it by
  setting `reach` and calling `refresh()`. Its pick is a Callable bound once in `setup` (a
  `.bind` in the handler is one made for every mouse move), and its `place` runs every frame of a
  pan: it reads what was kept as its look was set, never `get_image()`, a format or a measure. A
  private method named `_set` (or `_get`) overrides `Object`'s and fails to parse.
  Where a thing of the camp stands is `CampSpots`' to say and no test's, as one that comes moves its neighbours:
  a test asks `CampSpots.at`, and looks along to the thing before it clicks it or waits for the hero by it to
  speak (a click out of view hits nothing, and a hero there is hidden and says nothing). Which ground is a
  hero's, at every rank of everything, `test_416`'s `test_r3_clear_of_everything_at_every_rank` tells, with the
  widest figure of the data on every place: a shot shows only who happens to stand there.
  A fixture that looks along first (`CampFixture._workshop_camp`) shows what a thing looks like, never that the
  player sees it: with the kiln moved out of the opening view every test of its swell passed, and nobody saw one.
  What a player is to see is tested from the view he comes from, by each way he comes (`test_416`'s
  `test_r6_what_is_built_is_seen`).
  A `SpeechBubble` works alone, outside `SpeechBubbles`: `start`, `advance` each frame and `place`
  with the holder's size as its room (`CampTales`, a child of the scene, so the scene clips it). To
  draw a mark before a `UiButton`'s icon, give it a copy of its `normal` stylebox with a wider left
  margin as it readies (its icon and words both start there) and paint the mark from its `draw`
  signal (`TripPanel`'s star). The simulation forgets a trip's tale and find as it gives them: words
  for `TRIP_COLLECTED` come from what was kept at `TRIP_ENDED` (`Journal._backs`).
  A piece of the camp scene that reacts to an event (a workshop's swell and puff) is handed it by
  `ShopWindow`'s one listener, which names the kinds it hears; a listener of its own would move
  `test_198`'s pinned order. What waits at the Camp is counted when the simulation has stepped, not on
  an event: a new thing to count needs no list to join, and a test that changes the simulation by hand
  steps it (`_frame(main, 1)`) before it reads a tag. A `CharacterSprite` made from a sheet outside the heroes' folder (the
  potter, `keepers/`) is on the heroes' rig but has no class: no blinks, rim, material or cloth.
  A `PetFigure` made for a window keeps the world's `z_index` (`World.DEEPGLOW_Z`, absolute) and
  ignores its scene's order until `WindowFigure.keep_order` is told of it, as `CampPets` does. A scene piece that reacts to a change of the simulation
  with no event of its own (a trophy for a guardian beaten) sees it in `refresh`, which runs only
  while the Camp is open, and lets the first refresh after `opened` show it without a swell
  (`CampTrophies`).
  `CampWatch.tile_of` an id the watch has no tile for answers its last tile, the trader's, not null: the great
  works' tile there is `CampReadings.GREAT_WORK`, and a test that asks for `beacon` and asserts it hidden passes
  on the wrong tile.
  How far along a thing of the camp is comes from `CampProgress`, never worked out in a panel, and goes
  to a bar through `CampProgress.in_pixels`: a share set raw redraws its bar every frame. A `UiBar` on a
  `mid` plate or on the camp's ground sets its `track`, or the empty part cannot be seen. A button that
  comes and goes beside another stands in a plain holder that is always laid out (`WorkshopRows`'
  `Aside`): shown for the first time in a row, it lies a frame over the first and takes its click. The
  Camp in the small room has no height to spare (its scene is at 121 of a least 120): a new line in a
  panel goes inside one already there (`WorkshopPanel.heading_bar`).
  The UI fonts (`assets/fonts/ui.px`, `ui_bold.px`) hold printable ASCII only: a `·`, `—`,
  `…` or curly quote in a word on screen draws as a box, and no check catches it. Look at a shot
  of any new punctuation.
  A scroll whose horizontal mode is off is as wide as its content plus its bar while the bar shows, so
  a window that must not shift from tab to tab keeps the bar's room on every one
  (`SCROLL_MODE_RESERVE`, `ShopWindow.BAR_ROOM`): a new Camp tab's scroll comes from
  `ShopWindow._scroll`. A mastered shelf row moves the next time its tab is shown (`ShopShelf.stand`), never while it shows, or
  a row for sale would slide under a pointer still clicking: find it by its id, not by its
  place, and a test that opens the Camp with a shelf wholly mastered asks for its tab. Size the Works pictures
  from the scroll's height (`WorksTab._fit_panels`). Its child can stay as tall as the pictures when
  the room shrinks.
  `MainFixture._frame`
  moves only the HUD: a banner of `UiMoment` waits until a frame names `&"moment"` among its parts,
  and a banner breaks a long line with `\n` where it wraps. A test that counts a sprite's opaque
  pixels asks `BitMap.create_from_image_alpha` and `get_true_bit_count`, not a loop of its own.
  A test that counts `WindowText.changes` over played ticks counts every window's rewords: the
  Camp's shop rows reword as gold comes in on every tab, and a hero card as a hero levels. To show
  one thing rewords nothing, move only that thing on (set its state, then advance its window), as
  `test_254`'s R6 does.
  On Looks, the figure stays put while the list scrolls. Its rows are 22 px tall, 6 px under a
  heading. Keep the list fitted to the visible page when windows cascade. Check `test_235` R5
  in both rooms, including pointing at a partly clipped row. Whatever animates on a hero window fails
  `test_211` R8 (a resting window draws nothing) unless a shader plays it: paint it once and give
  it a `TIME`-driven material, as the effect swatches do (`HeroEffects.for_picture`). A new
  showcase moment shifts the random rolls of every moment after it, so `test_018` can lose a
  later one (`gate_sealed`): run it after adding a moment and move the new one if so. A static
  function named like a common parameter (`look`) shadows it in every function of the class, an
  error.
  An effect placed over a fighter's head asks `DrawerFighters.head_of` (a hat counts), never
  `height_of`, which is the bare sheet's canvas: right for a share of a body's height, inside a
  hat over the head.
  A new piece of the frame of the screen (`Hud.add_piece`) moves `test_080`'s R3, which lists
  every piece and counts them: a spec that adds one names that test in its paths. A local or
  parameter called `material` in a `Control` or `Node2D` shadows `CanvasItem.material`, an
  error: call it `material_id`.
  A plain tip is one colour: for a line in gold, give a card and put it in its `stand`
  (`CampBoard`); a card's `kind` takes lines broken with `\n` as they are, its `body` rewraps.
  A node that records what its `_draw` painted records nothing while hidden: a test shows it and
  awaits two frames before reading. A `static var` comes before a script's instance variables
  (gdlint's `class-definitions-order`).
  A test of the Looks page finds a row by its id (`page.row_of(id)`), never by its place: a new
  heading moves every row. A row that bursts swells 1.08x about its middle (`UiMoment.POP`), past
  a `ScrollContainer`'s clip: a list whose rows can burst leaves that room each side. A hero's
  sheet is `HeroLooks.sheet_of`'s to choose (spec 236): `harness` fails `HEROES_DIR`, `SKINS_DIR`,
  `.skin_sheet(` or `sprites/heroes` elsewhere under `game/`. A sprite whose sheet or hat changed
  answers its reach from the one before until `SpriteBounds.measure_ahead` has measured the new.
- **A scroll set right after rows are added goes back.** The bar has its old length until the list is laid out,
  and a first layout pass clamps to it even if you raised `max_value` yourself. Keep the place and set it again
  from the bar's `changed` signal (`JournalView._scroll_to`). A test shows it only at the end of a list that
  still grows, after two awaited frames.
- **A wait or a length is worded by `UiFormat.duration`** (`50 min`, `1 h 24 min`), a countdown of seconds by
  `clock`: `harness` fails on `%d:%02d` elsewhere under `game/`. `10 h 59 min` inks 61 UI pixels, so a place for a
  time is measured with that, not with digits. The frame's column can be as narrow as
  `GoalsView.MIN_WIDTH` (230): try a watch tile there, as a wider column hides words that meet. A
  workshop's recipe row, short of both inputs, has 73 pixels to spare from its third level (`WorkshopRows.RECIPE_GAP`).
  The Heroes tab is full: its four rows take 193 of the 196 pixels of its page at 960x540 whatever they hold (143
  with the trip panel under the one row left), so nothing goes over or under a row. A word goes on a card, a line
  more in `TripPanel` beside one already there. With three beside in a row a card is 214 pixels wide, and
  its line starts 3 in: `Back with 67 old bones and a lost purse` inks 210, `In the Old Crypt, back in 10 h 59 min`
  193. Try a new word on that tab with everybody in the data on it: they need not be in play to stand at camp, and
  the row then makes room for three (`test_416`'s `test_r2_thirteen_fit`, `RosterFixture._fits`).
  Words an upgrade or a draught gives go inside a sentence through `UiFormat.lower_first`, never
  `to_lower()`, which writes `xp`.
- **A goal about something new** goes in a small class `Goals` asks (`StageGoals`, `CampGoal`, `SkillGoals`), handing it a
  `Goals.Goal`. A new `Goals.Kind` must have a picture in `GoalRow.SYMBOLS`, or its row fails as it is first
  shown; a goal about a skill is `Kind.MICROSKILL`, told apart by `Goal.skill`. `Goals` reads again only when
  something `_read_from_changed` sees has changed: add what the goal is worded from there. That is asked
  only after a step or when the first look (`_may_have_changed`) finds a plain field moved: what a command
  or a test sets without a step goes in the first look too, and nothing worked out ever does. A
  goal that nearly always applies (the next rank) goes last, or it pushes off the list what the player can do
  now. While a goal celebrates nothing is read again (`Goals._run_celebrations`): what must follow a change
  then is seen in `_read_from_changed` too, never left to the celebration's frames.
  What the counting bar needs on every frame between two reads is kept by the last read (`StageGoals.counts`): one
  question more asked in `_follow_count` made the whole `goals` step 5% dearer.
- **A hero's skill is chosen on its Hero page** (spec 313, `HeroSkillsTab`): a row of five slots
  (`HeroSkillRow`), a card for the one held, a line for what nobody going down holds while
  `SkillGoals.doubled`. A click calls
  `Simulation.set_skill` and nothing else: every open window reads the change at its next `refresh`,
  which rewords only when the skill, the learning or the mix changed. One of several to pick from is
  `UiIcon.State.CHOICE`, not `LOCKED`. At 960x540 the page has 277 pixels of height and the section
  takes 123 of the 134 it may: a new line fits only by joining one there (`From level 3` stands at the end of the
  first), and `test_313`'s R6 and `test_315`'s R5 fail when the page scrolls or two parts meet. The card keeps room for the longest answers of any
  skill, so a choice moves nothing under it.
  **A skill's rank** (spec 315) is worded by `RankWords` (`game/effects/rank_words.gd`) wherever it is told: its
  name, what it gives and the practice to the next, all worked out from `SkillRanks`. The `·` between a skill and
  its rank on the card is painted (`Card.dot`), as the font has none. The pips under a slot are the row's own
  strokes (`HeroSkillRow.pips`), apart from the natural mark's (`painted`). A hero's frame tag counts points to
  spend and nothing else (spec 364); a rank is told by its words over the hero and the journal, and a skill
  learned by the window's Hero tab tag too.
- **What the HUD holds is lost when `Main` frees it for a sleep** (`_end_play`), and with every closing: a piece
  that must outlive either gives plain values that `Main` saves and hands to the next HUD, as the journal's lines are
  (`Journal.to_save` and `restore`). One that must outlive only the sleep, and count what it played, is a plain object the
  replay tells of its events (`AwayReplay.count_with`), as the tally's counts and the defeat streak are. A row added between the journal's lines is `ROW_PITCH` tall in all, or the wheel
  stops mid-row.
- **The frame after a lost fight the guardian is already healed to full**, every hero is at 0 health and
  `Expedition.battle` is null: a view that shows how a fight ended keeps what it last saw, as the `BossBarView`
  does its health. The guardian's fury (`Combatant.rises`, `harder()`) can still be read until its next fight begins.

- **The game's window is `WindowSettings`' business** (spec 067): a played game opens maximized and
  remembers its window in `user://colony.window`; tests, `shot` and headless runs get none
  (`Main.window_settings` is null). To run the real game windowed without it, pass `-- --window-default`;
  a test that wants one gives `Main` a `WindowSettings.new(<its own path>)` and leaves `window` null.

- **The button bar's size is boxed in by its neighbours** (spec 068). At 960x540 it can be no wider than
  317 UI pixels (a hero window's default place, the ticker's longest line) and at 1280x720 no wider than
  518 nor taller than 28 (the fourth cascaded hero window, two hero windows side by side). With Settings on it, it
  is 516 wide there: another window's button, or a longer word, does not fit until room is found. After any change
  to its size run `test --only=test_06` and `test_059`, both rooms. A `Button` with its icon over its text
  counts the text's height twice: set `expand_icon` and give the height yourself (`UiButtonBar._shape`).
  Windows are drawn over the bar's tags, and a hero window stands 4 pixels from the bar: whatever sits on a
  button stays within 2 pixels of it. Headless Godot still calls `_draw`, so a test can read what a control
  recorded there (`UiButton.cap_drawn`), though never a pixel.

- **A window's word in a plain string is checked.** Spec 068's R2 test reads every `"..."` under `game/`
  and fails on a window's name spelled otherwise, a path too (`"res://…/camp.png"` reads as "camp", not
  "Camp"). A path or id is a name: write it as a `StringName` (`&"res://…/camp.png"`), which it skips.

- **An event's amount is not always what was given.** `QUEST_DONE` tells what an XP quest is worth even when
  every hero going down is at the level cap and gets none of it; `XP_GAINED` is told only for a hero who does,
  which is why a cache's pay reads 0 there. A line that says a reward asks `Hero.at_cap()` or counts the gains,
  and its test plays the moment: one that hands the view a made-up amount of 0 passes on a state the game never
  reaches.
