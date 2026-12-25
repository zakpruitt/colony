class_name Main
extends Node
## The main scene: one simulation, the driver that runs it, the world that shows it, and the HUD
## layer above, which holds a small clock readout and the dark of a crossing.
##
## It has two layers. The world and its effects are drawn into [member world_viewport], 640x360
## pixels scaled up to fill the window ([WorldView]); the HUD layer draws into that viewport too,
## and only what belongs to the world (the dark of a crossing, the tick readout). Over it,
## [member ui] is the sharp UI layer with all the player reads: the frame of the screen, the
## windows and the button bar.

## Emitted when the replay of the time away has ended, before the world is made: the
## simulation is then exactly where the replay left it.
signal caught_up(report: AwayReport)

## The seed of a new game.
const SIMULATION_SEED: int = 1
## The shape of every stage the game plays, new or loaded. No save holds it.
const STAGE_SHAPE: Labyrinth.Shape = Labyrinth.Shape.WINDING
## Real seconds between automatic saves.
const SAVE_SECONDS: float = 30.0
## Less time away than this (in seconds) is not replayed.
const MIN_AWAY_SECONDS: float = 60.0
## The key of the save's stamp: the real time it was written, in seconds since 1970.
const SAVED_AT_KEY: String = "saved_at"
## The key of the journal's lines in the save ([method Journal.to_save]). Written as a name: the
## check of window names on screen reads a plain lowercase "journal" as a misspelt Journal.
const JOURNAL_KEY: String = &"journal"
## Real time spent replaying per frame, in microseconds, at 60 frames a second or more. A frame
## waits for the screen's next refresh, so the slice is several refreshes long: what it leaves of
## the last is little beside it at any rate, and the bar still moves some ten times a second.
const SLICE_USEC: int = 90_000
## The share of a frame spent replaying when frames are limited to fewer than 60 a second, and the
## most real time that may come to, in microseconds.
const LIMITED_SHARE: float = 0.6
const MAX_SLICE_USEC: int = 200_000

## The simulation this scene runs.
var simulation: Simulation
## Steps [member simulation] in real time.
var driver: SimDriver
## The labyrinth, the party and the monsters, drawn from [member simulation].
var world: World
## What colour each hero is drawn in, made with the world; handed to whatever draws a hero.
var looks: HeroLooks
## Where progress is kept. Null means this run does not load or save: tests, screenshots and
## headless runs. Set it before the scene enters the tree to choose the file.
var save_store: SaveStore
## Screen-space layer for the HUD, above the world, drawn into [member world_viewport].
var hud_layer: CanvasLayer
## The 640x360 viewport the world, its effects and the HUD are drawn into, the control that shows
## it, and the layer that puts the control in the window.
var world_viewport: SubViewport
var world_view: SubViewportContainer
var world_layer: WorldView
## The flat colour over the window where the world's picture is not.
var backdrop: ColorRect
## The sharp UI layer over everything: the frame of the screen, the windows and the button bar.
var ui: UiRoot
## Numbers, sparks, coins and the other effects of what happens in [member world].
var effects: CombatEffects
## What the screen tells of the party: it lays out the frame of the screen on [member ui] and
## draws the dark of a crossing on [member hud_layer].
var hud: Hud
## Marks the run's milestones on the frame of the screen.
var milestones: Milestones
## If set to 0 or more before the scene enters the tree, used as the time away instead of the
## real clock (for a save that has a stamp; a save without one has no time away).
var away_seconds_override: float = -1.0
## The replay of the time away, the game closed or asleep, while it runs; otherwise null.
var replay: AwayReplay
## Shown while [member replay] runs, on the sharp layer.
var catch_up_bar: CatchUpBar
## What happened while away, once a replay has ended; null if there was none.
var away_report: AwayReport
## The window telling of [member away_report], until it closes.
var away_window: AwayWindow
## Plays the sound effects; made with the world, so null during a replay.
var sound: SoundPlayer
## The player's settings (mute, volume, and whether help has welcomed them). Null means none:
## tests, screenshots and headless runs, which then never open help by themselves. Set it before
## the scene enters the tree to choose the file; a played game uses the default one.
var settings: SoundSettings
## How the window opens and what F11 does. Null means the window is left alone: tests,
## screenshots and headless runs. Set it before the scene enters the tree to choose the file.
var window_settings: WindowSettings

var _save_in: float = SAVE_SECONDS
## What has kept a save from being written since the last that was, each told in the log once.
var _save_troubles: Array[String] = []
## True while the player looks at another window.
var _in_background: bool = false
## The monotonic clock as the replay's bar last moved: a sleep behind the bar shows as a gap.
var _last_slice_usec: int = 0
## The last replay that ended, whose report [member away_window] tells.
var _told: AwayReplay
## True when a saved game was loaded rather than a new one started.
var _loaded_save: bool = false
## The journal's lines while there is no journal to hold them, as the save gave them or as a sleep
## took them from the HUD: [method Journal.restore] reads them.
var _journal_lines: Variant
## The session's counts, which a sleep with the game open takes from the HUD and hands to the next
## one; null until the first.
var _tally: Tally
var _streak: DefeatNote.Streak

@onready var _clock_label: Label = $HUD/ClockLabel


func _ready() -> void:
	hud_layer = $HUD
	world_layer = $WorldView
	world_view = $WorldView/Picture
	world_viewport = $WorldView/Picture/WorldViewport
	backdrop = $Backdrop
	backdrop.color = UiColours.colour(UiColours.FILL)
	ui = _make_ui()
	add_child(ui)
	window_settings = WindowSettings.for_game(self, window_settings)
	if save_store == null and _is_played():
		save_store = SaveStore.new()
	if settings == null and _is_played():
		settings = SoundSettings.new()
	simulation = _load_or_new()
	if replay != null:
		_show_bar()
		return
	_start_play()


func _process(delta: float) -> void:
	if replay != null:
		_catch_up()
		return
	_save_in -= delta
	if _save_in <= 0.0:
		save_now()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		# Closing the window ends here too: saved at the request as well, the backup would be a copy.
		save_now()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_in_background = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_in_background = false
	elif what == NOTIFICATION_SCENE_INSTANTIATED:
		# The HUD's layer draws into the world's viewport, with the world. Set before either is in the
		# tree: set later, freeing Main makes the engine undo a connection that is already gone.
		($HUD as CanvasLayer).custom_viewport = $WorldView/Picture/WorldViewport


## True while the replay is running.
func is_catching_up() -> bool:
	return replay != null


## Writes the party's progress now, stamped with the real time, if this run saves. Also happens
## every [constant SAVE_SECONDS] and when the game closes. Not during a replay: the save on
## disk, with its old stamp, still says what is left to catch up. [param owed] is how many of the
## seconds up to now the party has not played yet: the stamp is that much earlier. A save the game
## would refuse to load is not written.
func save_now(owed: float = 0.0) -> void:
	_save_in = SAVE_SECONDS
	if save_store != null and simulation != null and replay == null:
		var data: Dictionary = simulation.to_save()
		data[SAVED_AT_KEY] = Time.get_unix_time_from_system() - owed
		if hud != null:
			data[JOURNAL_KEY] = hud.journal.to_save()
		var text: String = JSON.stringify(data)
		if not _would_load(text):
			return
		if save_store.write_text(text):
			_save_troubles.clear()
		else:
			_tell_trouble("file: not written")


## True when the game would accept a save holding [param text]; if not, the log says why.
func _would_load(text: String) -> bool:
	# Read back, as names have become text in it and whole numbers floats.
	var read_back: Variant = JSON.parse_string(text)
	if not (read_back is Dictionary):
		_tell_trouble("json: the save cannot be read back")
		return false
	var problems: PackedStringArray = Simulation.save_problems(read_back as Dictionary)
	for problem: String in problems:
		_tell_trouble(problem)
	return problems.is_empty()


## Puts [param words], a field and what is wrong with it, in the log as why the game was not saved,
## the first time since a save was written.
func _tell_trouble(words: String) -> void:
	# Told apart without the numbers after the field, which can be others at every save.
	var field: String = words.get_slice(": ", 0)
	var numbers: RegEx = RegEx.create_from_string("\\d+")
	var key: String = field + numbers.sub(words.substr(field.length()), "", true)
	if _save_troubles.has(key):
		return
	_save_troubles.append(key)
	push_error("The game was not saved: %s" % words)


## Real seconds of time away for a save [param saved] read at [param now] (seconds since 1970): 0 if
## it has no stamp or the stamp is later than now, at most [param cap], the simulation's
## ([method Simulation.away_cap_seconds]).
static func time_away(saved: Dictionary, now: float, cap: float) -> float:
	var stamp: Variant = saved.get(SAVED_AT_KEY)
	if not (stamp is float or stamp is int):
		return 0.0
	var stamp_seconds: float = stamp
	return clampf(now - stamp_seconds, 0.0, cap)


## Shows the bar over an empty screen while [member replay] runs.
func _show_bar() -> void:
	_last_slice_usec = Time.get_ticks_usec()
	catch_up_bar = CatchUpBar.new()
	ui.frame.add_child(catch_up_bar)
	catch_up_bar.fit(Vector2(ui.room()))


## Plays the time the machine slept with the game open, which the driver has just dropped
## [param dropped_usec] of, as time away: the world, the HUD and the windows go, and are made again
## when it ends, but the simulation is the same one. A report still open is added to. Called
## between frames, as it frees what the frame runs; a second drop in one frame is no second sleep.
func _on_time_dropped(dropped_usec: int) -> void:
	if replay != null:
		return
	var slept: float = float(dropped_usec + driver.halt()) / 1_000_000.0
	slept = minf(slept, simulation.away_cap_seconds())
	save_now(slept)
	var lines: Array = hud.journal.to_save()
	if _told != null and is_instance_valid(away_window) and away_window.is_open():
		# Its totals make a new line for all of it, in place of the one told.
		lines = AwayLine.left_out(lines, _told.report)
		replay = _told
		replay.add(slept)
	else:
		replay = AwayReplay.new(simulation, slept)
	_journal_lines = lines
	_tally = hud.tally.tally
	_streak = hud.defeat_note.streak
	replay.count_with(_tally, _streak)
	_end_play()
	_show_bar()


## Frees all that [method _start_play] makes but the driver, whose frame limit is the window's, and
## puts an empty UI layer in the place of the one that was.
func _end_play() -> void:
	away_window = null
	for part: Node in [milestones, sound, hud, effects, world.glow, world]:
		part.free()
	milestones = null
	sound = null
	hud = null
	effects = null
	world = null
	var left: UiRoot = ui
	left.name = "LeftUI"
	ui = _make_ui()
	add_child(ui)  # before the other goes: the last to leave the window undoes its scale mode
	move_child(ui, left.get_index())
	left.free()


## A UI layer that has the world's picture follow it.
func _make_ui() -> UiRoot:
	var made := UiRoot.new()
	made.fitted.connect(world_layer.fit.bind(made))
	return made


## Makes the driver the first time, the world, the effects and the HUD, and starts normal play.
func _start_play() -> void:
	if driver == null:
		driver = SimDriver.new()
		driver.name = "SimDriver"
		driver.simulation = simulation
		driver.starts_in_background = _in_background
		driver.ticked.connect(_on_ticked)
		driver.time_dropped.connect(_on_time_dropped, CONNECT_DEFERRED)
		add_child(driver)
	driver.resume()
	looks = HeroLooks.new(simulation.wardrobe)
	world = World.new()
	world.name = "World"
	world.simulation = simulation
	world.looks = looks
	world_viewport.add_child(world)
	world.glow = WorldGlow.new()  # inside the world's viewport, so drawn before it in a frame
	world.glow.name = "WorldGlow"
	world_viewport.add_child(world.glow)
	world.glow.setup(world, world_viewport)
	effects = CombatEffects.new()
	effects.name = "CombatEffects"
	world_viewport.add_child(effects)
	effects.setup(world, simulation)
	_hand_looks()
	hud = Hud.new()
	hud.name = "Hud"
	hud_layer.add_child(hud)
	hud.setup(simulation, world, effects, _clock_label)
	hud.journal.restore(_journal_lines)
	if _tally != null:
		hud.tally.take_up(_tally)
		hud.defeat_note.streak = _streak
	sound = SoundPlayer.new()
	sound.name = "SoundPlayer"
	sound.settings = settings
	add_child(sound)
	sound.setup(world, effects, simulation, hud.goals)
	_show_clock()
	_save_in = SAVE_SECONDS
	ui.setup(simulation, hud, settings)
	var choices: SettingsPanel = ui.windows.window(SettingsPanel.ID).content as SettingsPanel
	choices.setup(sound, window_settings, world.camera)
	world.bubbles = ui.bubbles  # what characters say, on the sharp layer
	ui.moment.world = world  # moments only for what just happened, with their sounds
	ui.moment.sound = sound
	ui.moment.keep_clear = [hud.goals_view, hud.ladder] as Array[Control]
	hud.shop.moment = ui.moment  # a purchase bursts, a fifth rank gets a banner
	milestones = Milestones.new()  # a guardian, an area, a level, a safe stage
	add_child(milestones)
	milestones.setup(simulation, world, hud, ui.moment)
	ui.milestones = milestones
	ui.windows.open_waiting()  # under the away report, when there is one
	_welcome()


## Gives the effects' colours of a blow, a callout and a wind-up [member looks], so a hero's
## follow what it wears.
func _hand_looks() -> void:
	# One object answers for the combat effects, the abilities' and the status marks.
	effects.hit_colours.looks = looks


## Opens the help window by itself the first time a new game is played, and notes in
## [member settings] that it has, so it never does again. Not over a loaded save, and never
## without settings (tests and screenshot runs).
func _welcome() -> void:
	if settings == null or _loaded_save or settings.help_seen():
		return
	ui.windows.open_window(UiRoot.HELP)
	settings.set_help_seen(true)


## The real time to spend replaying in a frame limited to [param max_fps] a second (0: no limit).
## Under a limit below 60 it is a share of the frame. Only [member driver] sets one, in the
## background, so it holds for a sleep with the game open. After a load there is no driver until the
## replay ends, so no limit: the whole slice is played, with the window in front or behind.
static func slice_usec(max_fps: int) -> int:
	if max_fps <= 0 or max_fps >= 60:
		return SLICE_USEC
	return mini(roundi(LIMITED_SHARE * 1_000_000.0 / max_fps), MAX_SLICE_USEC)


## Runs one slice of the replay; when it is done, shows the report and starts normal play. A gap
## of more than a minute since the last slice is the machine asleep behind the bar: played too.
func _catch_up() -> void:
	var now: int = Time.get_ticks_usec()
	var gap: float = float(now - _last_slice_usec) / 1_000_000.0
	_last_slice_usec = now
	if gap > MIN_AWAY_SECONDS:
		replay.extend(gap, simulation.away_cap_seconds())
	var done: bool = replay.run(slice_usec(Engine.max_fps))
	catch_up_bar.fraction = replay.fraction()
	catch_up_bar.fit(Vector2(ui.room()))
	if not done:
		return
	away_report = replay.report
	_told = replay
	replay = null
	simulation.drain_events()
	catch_up_bar.queue_free()
	catch_up_bar = null
	caught_up.emit(away_report)
	_start_play()
	hud.journal.write_away(away_report)
	away_window = ui.show_away(away_report, simulation.party, looks)
	away_window.asked.connect(hud.camp_watch.picked.emit)


## The saved game if it or its backup is a good one, otherwise a new game. A saved game that
## was away long enough gets a [member replay] of that time.
func _load_or_new() -> Simulation:
	if save_store != null:
		var saved: Dictionary = save_store.read_accepted(_is_good_save)
		var loaded: Simulation = null
		if not saved.is_empty():
			loaded = Simulation.from_save(saved, STAGE_SHAPE)
		if loaded != null:
			var cap: float = loaded.away_cap_seconds()
			var away: float = time_away(saved, Time.get_unix_time_from_system(), cap)
			if away_seconds_override >= 0.0 and saved.has(SAVED_AT_KEY):
				away = minf(away_seconds_override, cap)
			if away >= MIN_AWAY_SECONDS:
				replay = AwayReplay.new(loaded, away)
			_loaded_save = true
			_journal_lines = saved.get(JOURNAL_KEY)
			return loaded
	return Simulation.new(SIMULATION_SEED, STAGE_SHAPE)


## True when the game accepts [param saved].
static func _is_good_save(saved: Dictionary) -> bool:
	return Simulation.save_problems(saved).is_empty()


## True when a person is playing: in a window, and not run by a script (tests and
## the screenshot tool run through `-s`). Only then is the real save file used.
static func _is_played() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	for arg: String in OS.get_cmdline_args():
		if arg == "-s" or arg == "--script":
			return false
	return true


func _on_ticked(_count: int) -> void:
	_show_clock()


func _show_clock() -> void:
	_clock_label.text = ("Tick %d\n%.1f s" % [simulation.tick, GamePace.real(simulation.seconds())])
