class_name Hud
extends Control
## The HUD: what the screen tells of the party, around the world. It draws nothing in the world's
## pixels but the dark of a crossing ([CrossingVeil], with the world's own title): everything else
## is on the sharp layer.
##
## The HUD only reads the simulation, and listens to [signal World.sim_event] for hits and
## level-ups; the player's choices reach the simulation through [method Simulation.set_target_depth]
## and [method Simulation.set_auto_push]. It keeps to the top [constant HudFrame.TOP_BAND] and the
## bottom [constant HudFrame.BOTTOM_BAND] pixels of the 640x360 screen. It answers its own keys
## only (the target's, Auto's and the clock's, as [KeyBook] has them); the windows' are
## [WindowKeys]'.
##
## The place panel says what the party is doing and why ([method status_text]) and how long until
## this stage is stable, or until auto-push's next push once it is ([method stable_text]); a
## [Journal] keeps the last happenings, with a ticker over the frames (its list is the Journal
## window on the UI layer).
##
## The frame of the screen is on the sharp layer, in the UI font. Its panels are [FramePiece]s,
## held in [member pieces] and driven alike (advanced every frame, caught up after a stall, given
## their tooltips once): the [PlacePanel] and the [Countdown] at the top left, the [Purse] at the
## top right, the [BossBarView] between them in a guardian fight, the goals ([GoalsView]) under the
## place panel, the stage list ([StageList]) at the right edge and the [Ticker] over the hero
## frames. Beside them are a [HeroFrameView] per hero along the bottom and the note after a defeat
## ([DefeatNoteView]), which [UiRoot] lifts over every window. They hang from
## [member screen_frame], which [UiRoot] takes onto its layer; a HUD on its own (a test) keeps it,
## scaled so that its 960x540 UI pixels cover the 640x360 screen. The frame is laid out when the
## room changes or a piece's size or visibility does, not on an idle frame. The place's texts are
## made here, worded only when what they say changed, and only drawn there; the tooltips are
## [member frame_tip]. [Goals], [Journal] and [DefeatNote] decide what they say; they draw nothing,
## and are handed in their setup what they reach. It also makes and advances the shop, the map and
## the tally, windows' content, and the dark of a crossing ([CrossingVeil]).

## Space between the HUD and the screen's edge.
const MARGIN: float = 4.0
## Seconds after the last coin before a shown gold count that is still behind catches up.
const GOLD_CATCH_UP_SECONDS: float = 3.0
## Seconds the depth number is emphasised after a change of depth.
const DEPTH_EMPHASIS_SECONDS: float = 0.6

## The frame of the screen: the room-sized control its pieces hang from.
var screen_frame: Control
## The frame's panels, in the order they are advanced and given their tooltips.
var pieces: Array[FramePiece] = []
## How many times the frame has been laid out, and how many times the place's status line and road
## to stable have been worded: a frame where nothing changed adds to neither.
var layouts: int = 0
var worded: int = 0
## Where the party is: the area, the stage, the safe stage, the target, Auto and the status line.
var place_panel: PlacePanel
## The road to stable, along the place plate's foot.
var countdown: Countdown
## The draught running, on the place plate.
var draught_mark: DraughtMark
## The gold and the resources.
var purse: Purse
## One frame per hero, in formation order, left to right.
var frames: Array[HeroFrameView] = []
## The guardian's health during a guardian fight.
var boss_bar: BossBarView
## The tooltips of the frame's pieces.
var frame_tip: UiTip
## Main's tick readout, for developers: bottom right, dim, hidden until F3; null without one.
var clock_label: Label
## The upgrade shop: the content of the Shop window on the UI layer, made here so it hears the
## simulation from the start; [UiRoot] puts it in its window.
var shop: ShopWindow
## The last happenings, behind the ticker over the party frames and the Journal window.
var journal: Journal
## The journal's newest line over the hero frames; a click opens the Journal.
var ticker: Ticker
## The dark of a crossing and its title: the world's own, all the HUD draws in the world's pixels.
var veil: CrossingVeil
## A window per hero on the UI layer, opened by clicking its frame or with Tab; null
## when there is no UI layer (a HUD on its own in a test). Set by [method UiRoot.setup], and handed
## on to the goals and the note after a defeat, which open them.
var hero_windows: HeroWindows:
	set(value):
		hero_windows = value
		if goals != null:
			goals.hero_windows = value
			defeat_note.hero_windows = value
		if value != null:
			value.changed.connect(_mark_frames)
			_mark_frames()
## The stages of this area down the right edge; L hides it.
var ladder: StageList
## The next few things within reach; G hides them. [member goals_view] draws them under the place
## panel.
var goals: Goals
var goals_view: GoalsView
## What the Camp has running, under the goals.
var camp_watch: CampWatch
## The windows on the UI layer, which hold help, the journal's list and the orders;
## null when there is no UI layer (a HUD on its own in a test). Handed on to the goals and the
## note after a defeat.
var windows: UiWindows:
	set(value):
		windows = value
		if goals != null:
			goals.windows = value
			defeat_note.windows = value
		if frame_tip != null and value != null:
			frame_tip.covered = _covered
## What beat the party and what would help; its [member DefeatNote.panel] is drawn over every
## window.
var defeat_note: DefeatNote
## The party tally: who deals, heals and takes the damage; the content of the Party tally window,
## made here so it counts from the start.
var tally: TallyWindow
## The area map: where the party can go, opened with W or the area's name; the content of the
## Area map window.
var area_map: AreaMapWindow

## What colour each hero is drawn in, the world's: its frames' and the tally's portraits wear it.
var looks: HeroLooks

var _simulation: Simulation
var _world: World
var _effects: CombatEffects
## The UI layer the frame of the screen is on, or null.
var _ui: UiRoot
var _icons: PixelSheet
var _frames_by_id: Dictionary[int, HeroFrameView] = {}
## The gold count on show: it rolls to a new value where it would jump ([Purse.Roll]).
var _gold: Purse.Roll = Purse.Roll.new()
var _since_coin: float = 0.0
var _depth: int = 0
var _depth_emphasis: float = 0.0
var _auto_on: bool = false
## The room the frame of the screen is laid out in, in UI pixels.
var _frame_room: Vector2 = Vector2(UiRoot.MIN_ROOM)
## The simulation's tick at the last [method advance] (-1 before the first): more ticks than a
## stall since then and the frame shows where things are, not how they got there.
var _seen_tick: int = -1
## True once [method lift_tip] has put the frame's tooltip on the UI layer.
var _tip_lifted: bool = false
## True once the pieces have been given their tooltips.
var _tips_given: bool = false
## The gold count's words and the count they were made for: worded again only on a change.
var _gold_text: String = ""
var _gold_text_of: int = 0
## What the frame was last laid out from: each piece's size and visibility, and where the coin is.
var _laid_from: ShownValues = ShownValues.new()
## What the place's words were last made from, and those words: the area's name, the status line
## and the road to stable's two parts.
var _worded_from: ShownValues = ShownValues.new()
var _area_text: String = ""
var _status: String = ""
## The line while a quest is worked, and the quest and size it names: made once a quest.
var _working: String = ""
var _working_quest: QuestDef
var _working_grade: int = 0
var _road: PackedStringArray = PackedStringArray(["", ""])
## What the road's fill was last worked out from, how far its line has filled, and the game seconds
## its note counts, or -1.0 while it counts none.
var _filled_from: ShownValues = ShownValues.new()
var _road_filled: float = 0.0
var _road_left: float = -1.0


func _ready() -> void:
	process_priority = 3  # after the world and the effects
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = KeyBook.fresh_key(event)
	if key == null or _simulation == null:
		return
	var target: PackedStringArray = KeyBook.label(&"target").split(" ")  # back, then further
	if KeyBook.stands_for(key, target[0]):
		_step_target(-1)
	elif KeyBook.stands_for(key, target[1]):
		_step_target(1)
	elif KeyBook.stands_for(key, KeyBook.label(&"auto")):
		_toggle_auto()
	elif KeyBook.stands_for(key, KeyBook.label(&"clock")):
		if clock_label != null:
			clock_label.visible = not clock_label.visible
	else:
		return
	get_viewport().set_input_as_handled()


## The world the HUD was set up with, or null before [method setup].
func world_view() -> World:
	return _world


## Adds [param piece] to the frame: on [member screen_frame], in [member pieces], given its tooltips
## (at once if the frame's are given already). [method _lay_out_frame] says where it goes.
func add_piece(piece: FramePiece) -> void:
	pieces.append(piece)
	screen_frame.add_child(piece)
	if _tips_given:
		piece.add_tips(frame_tip)
		if not _tip_lifted:
			screen_frame.move_child(frame_tip, -1)  # the tooltips over everything else


## Call once, before the first advance. [param clock] is Main's tick readout, which the HUD dims
## and hides until F3 (null for none).
func setup(
	simulation: Simulation, world: World, effects: CombatEffects, clock: Label = null
) -> void:
	_simulation = simulation
	_world = world
	_effects = effects
	looks = world.looks if world != null else null
	_icons = PixelSheet.load_sheet(HudFrame.ICONS_PATH)
	veil = CrossingVeil.new()
	add_child(veil)
	veil.setup(world)
	_build_screen_frame()
	_build_shop()
	_adopt_clock(clock)
	journal = Journal.new()
	add_child(journal)
	journal.setup(simulation, world)
	_build_ladder()
	# The tally and the area map are the content of windows on the UI layer, which [UiRoot] makes.
	tally = TallyWindow.new()
	tally.setup(simulation, world)
	area_map = AreaMapWindow.new()
	area_map.setup(simulation, world, ladder, journal)
	area_map.target_asked.connect(_on_ladder_target)
	goals = Goals.new()
	add_child(goals)
	goals.setup(simulation, world, journal, shop, area_map, ladder)
	_build_news()
	place_panel.area_button.pressed.connect(area_map.toggle)
	purse.setup(simulation, effects.resource_effects if effects != null else null)
	defeat_note = DefeatNote.new()
	add_child(defeat_note)
	defeat_note.setup(simulation, world, shop, frame_tip, screen_frame)
	journal.defeat_note = defeat_note
	screen_frame.add_child(defeat_note.panel)
	screen_frame.move_child(frame_tip, -1)  # the tooltips over everything else
	_tip_frame()
	_gold.set_at(simulation.party.gold)
	_depth = simulation.expedition.depth
	if world != null:
		world.listeners.hear(
			_on_sim_event,
			[
				SimEvent.Kind.HERO_FIELDED,
				SimEvent.Kind.UPGRADE_BOUGHT,
				SimEvent.Kind.HIT,
				SimEvent.Kind.LEVEL_UP
			]
		)
	if effects != null:
		effects.coin_collected.connect(_on_coin_collected)
	advance(0.0)


## Brings the HUD up to date and advances its animations. Called every frame; tests call it.
func advance(delta: float) -> void:
	if _simulation == null:
		return
	var stalled: bool = _seen_tick >= 0 and _simulation.tick - _seen_tick > World.STALL_TICKS
	_seen_tick = _simulation.tick
	var reviving: bool = _simulation.expedition.state == Expedition.State.REVIVING
	var recovery: float = 0.0
	if reviving:
		var whole: float = Combatant.seconds_to_ticks(Expedition.REVIVE_SECONDS)
		var left: float = _simulation.expedition.revive_tick - _simulation.tick
		recovery = clampf(1.0 - left / maxf(whole, 1.0), 0.0, 1.0)
	var battle: Battle = _simulation.expedition.battle
	var fighting: bool = _simulation.expedition.state == Expedition.State.FIGHTING
	for hero: Hero in _simulation.party.heroes:
		var frame: HeroFrameView = _frames_by_id.get(hero.id, null)
		if frame != null:
			frame.recovering = reviving
			frame.recovery = recovery
			frame.fighter = battle.combatant(hero.id) if fighting and battle != null else null
			frame.refresh(hero, delta)
			if stalled:
				frame.snap()
	if stalled:
		_gold.set_at(_simulation.party.gold)
		_depth_emphasis = 0.0
		_depth = _simulation.expedition.depth
	# The journal before the stage list, which writes to it; the goals before their view, so a
	# row moves on in the frame its goals change; the purse before the gold and the resources
	# are shown from its counts.
	journal.advance(delta)
	goals.advance(delta)
	for piece: FramePiece in pieces:
		piece.advance(delta)
		if stalled:
			piece.catch_up()
	_advance_gold(delta)
	_advance_depth(delta)
	_advance_shop(delta)
	if hero_windows != null:
		hero_windows.advance(delta)
	tally.advance(delta)
	area_map.advance(delta)
	_light_area()
	if _frame_moved():
		_lay_out_frame()
	defeat_note.advance(delta)
	frame_tip.advance(delta)
	veil.refresh()


## Puts the frame of the screen on [param ui]'s layer, under its windows, filling its
## room; its tooltip treats a point under a window as nowhere. Called by [method UiRoot.setup].
func adopt_frame(ui: UiRoot) -> void:
	_ui = ui
	screen_frame.reparent(ui.frame, false)
	ui.frame.move_child(screen_frame, 0)
	screen_frame.theme = null  # the layer's frame carries the theme
	screen_frame.scale = Vector2.ONE
	fit_frame(ui.room())


## Gives the frame of the screen a room of [param room] UI pixels, and lays it out. A room smaller
## than [constant UiRoot.MIN_ROOM] (a window under 960x540, as a headless test's is) has the frame
## laid out at that size and scaled down to fit, so it still keeps to the two bands.
func fit_frame(room: Vector2i) -> void:
	var fit: float = HudFrame.fit(room)
	screen_frame.position = Vector2.ZERO
	screen_frame.scale = Vector2.ONE * fit
	_frame_room = Vector2(room) / fit
	# Lifted onto the layer ([method lift_tip]), the tip keeps to the layer's own room.
	frame_tip.room = Vector2(room) if _tip_lifted else _frame_room
	_lay_out_frame()


## Puts the note after a defeat over every window on [param ui]'s layer ([method DefeatNote.lift]),
## and the frame's tooltip over everything else (the button bar, every window and the note),
## unscaled, in the layer's room. Called by [method UiRoot.setup] once all is on it.
func lift_tip(ui: UiRoot) -> void:
	defeat_note.lift(ui)
	frame_tip.reparent(ui.frame, false)
	ui.frame.move_child(frame_tip, -1)
	frame_tip.scale = Vector2.ONE
	frame_tip.z_index = 2  # over the stage list's line, which draws at 1
	frame_tip.room = Vector2(ui.room())
	_tip_lifted = true


## What the party is doing and why, as the place panel shows it: "Heading on to stage 5",
## "Fighting 3 monsters", "Resting, 64% health", "On the way to The Claypits 3" and so on (the
## area's name names the area the stages are in); on a side path "Exploring a side path", or
## what is being done to its gate ("Picking a lock").
func status_text() -> String:
	var e: Expedition = _simulation.expedition
	var line: String = HudFrame.STATE_WORDS.get(e.state, "")
	match e.state:
		Expedition.State.TRAVELLING:
			line = "Hunting on stage %d" % e.depth
			if e.is_holding():
				var held: int = e.depth if e.target_depth > e.depth else e.depth - 1
				line = (
					"Holding at the %s" % Content.monster(e.chambers.guardian_of(held)).display_name
				)
			elif e.target_depth > e.depth:
				line = "Heading on to stage %d" % e.target_depth
			elif e.target_depth < e.depth:
				line = "Heading back to stage %d" % e.target_depth
			if e.side_path >= 0:
				line = SidePathWords.EXPLORING
		Expedition.State.FIGHTING:
			line = _fight_text(e.battle)
		Expedition.State.RESTING:
			line = "Resting, %d%% health" % _party_health_percent()
		Expedition.State.CLIMBING:
			var to: int = ClimbProgress.stage_to(e)  # on or back, never down or up
			line = ("Going on to stage %d" if to > e.depth else "Going back to stage %d") % to
		Expedition.State.REVIVING:
			line = (
				"Out of time! Regrouping"
				if e.last_wipe.is_out_of_time()
				else "Chased home! Regrouping"
			)
		Expedition.State.WORKING:
			var quest: QuestDef = Content.quest(e.work.quest())
			if quest != null:
				line = _working_text(quest, e.work.grade())
			elif e.side_path >= 0:
				var path: SidePath = e.labyrinth.level(e.depth).side_paths[e.side_path]
				line = SidePathWords.working(Content.gate(path.gate))
		Expedition.State.JOURNEYING:
			line = "On the way to " + PlaceText.of(e.area, e.travel.journey_stage(e))
	return line


## "Working: grand Locked Chest": what the place panel says while [param quest] of size
## [param grade] is worked. It is asked every tick, so it is kept until either changes.
func _working_text(quest: QuestDef, grade: int) -> String:
	if quest != _working_quest or grade != _working_grade:
		_working_quest = quest
		_working_grade = grade
		_working = "Working: %s" % Journal.sized(quest.display_name, grade)
	return _working


## The road to stable: "Stable in m:ss" while the party must still hold
## this depth, "Further in m:ss" while auto-push counts down to the next, "Stable" otherwise, or
## "Holding" where a guardian keeps the party, followed by what happens next (", then stage N",
## ", staying on stage N", ", Orders (O) to go in"). Empty on a journey and while reviving.
func stable_text() -> String:
	var parts: PackedStringArray = _stable_parts()
	return parts[0] if parts[1].is_empty() else "%s, %s" % [parts[0], parts[1]]


## How far the bar beside the note has filled, from 0 to 1: toward stable on this depth, or, once
## it is stable, toward auto-push's next push.
func stable_progress() -> float:
	var e: Expedition = _simulation.expedition
	if e.stable_seconds <= 0.0:
		return 1.0
	var left: float = e.seconds_to_push() if _pushing() else e.seconds_to_stable()
	return clampf(1.0 - left / e.stable_seconds, 0.0, 1.0)


## The gold count currently displayed: rolling while it runs to a new value.
func shown_gold() -> int:
	return _gold.shown


## The texture of one part of the HUD icon sheet ([code]skull[/code] or [code]coin[/code]); a
## class's picture is [method HeroPortrait.of].
func icon(part: StringName) -> Texture2D:
	if _icons == null or not _icons.has_part(part):
		return null
	return _icons.part(part)


## True when the HUD shows auto-push as on.
func auto_on() -> bool:
	return _auto_on


## Seconds of the depth number's emphasis left; 0 when still.
func depth_emphasis() -> float:
	return _depth_emphasis


# --- Building ------------------------------------------------------------------


## The frame of the screen: its pieces, on a room-sized control that [UiRoot] takes
## onto its layer, or that stays on the HUD scaled to the screen when there is no UI layer.
func _build_screen_frame() -> void:
	screen_frame = Control.new()
	screen_frame.name = "ScreenFrame"
	screen_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_frame.theme = UiTheme.theme()
	# It draws nothing itself and takes no room: its pieces are laid out in [member _frame_room].
	_frame_room = Vector2(UiRoot.MIN_ROOM)
	screen_frame.scale = HudFrame.SCREEN / Vector2(UiRoot.MIN_ROOM)
	add_child(screen_frame)
	place_panel = PlacePanel.new()
	add_piece(place_panel)
	place_panel.minus_button.pressed.connect(_step_target.bind(-1))
	place_panel.plus_button.pressed.connect(_step_target.bind(1))
	place_panel.auto_button.pressed.connect(_toggle_auto)
	place_panel.widened.connect(_on_place_widened)
	countdown = Countdown.new()
	add_piece(countdown)
	draught_mark = DraughtMark.new()
	add_piece(draught_mark)
	draught_mark.setup(_simulation)
	boss_bar = BossBarView.new()
	add_piece(boss_bar)
	boss_bar.setup(_simulation, _world)
	purse = Purse.new(icon(&"coin"))
	add_piece(purse)
	for hero: Hero in _simulation.party.heroes:
		var frame := HeroFrameView.new(hero, self)
		screen_frame.add_child(frame)
		frames.append(frame)
		_frames_by_id[hero.id] = frame
		frame.clicked.connect(_on_frame_clicked)
	frame_tip = UiTip.new()
	frame_tip.name = "FrameTip"
	frame_tip.follows_mouse = true
	frame_tip.set_process(false)  # advanced with the HUD
	frame_tip.room = _frame_room
	screen_frame.add_child(frame_tip)


## Gives each piece of the frame its tooltips, then each hero frame its own. The first control
## under the mouse wins: a piece gives its small controls theirs before its panel's.
func _tip_frame() -> void:
	for piece: FramePiece in pieces:
		piece.add_tips(frame_tip)
	for frame: HeroFrameView in frames:
		# The class, then the statuses.
		frame_tip.attach(frame, frame.tip, frame.tip_title)
	_tips_given = true


## The shop: the content of the Shop window, which [UiRoot] puts in its window (the Shop button is
## on the bar).
func _build_shop() -> void:
	shop = ShopWindow.new()
	shop.setup(_simulation, _world)


## A click on hero [param hero_id]'s frame opens or closes its window.
func _on_frame_clicked(hero_id: int) -> void:
	if hero_windows != null:
		hero_windows.toggle(hero_id)


## The stage list: it hides itself on L, and windows are drawn over it; a click on a row asks for a
## target, which the target number shows at once, as the - and + buttons do.
func _build_ladder() -> void:
	ladder = StageList.new()
	add_piece(ladder)
	ladder.setup(_simulation, journal)
	ladder.target_asked.connect(_on_ladder_target)


func _on_ladder_target(_asked: int) -> void:
	_advance_depth(0.0)


## The goals and the ticker on the frame of the screen.
func _build_news() -> void:
	goals_view = GoalsView.new()
	add_piece(goals_view)
	goals_view.setup(goals)
	camp_watch = CampWatch.new()
	add_piece(camp_watch)
	camp_watch.setup(_simulation, goals, shop)
	camp_watch.picked.connect(_on_watch_picked)
	ticker = Ticker.new()
	add_piece(ticker)
	ticker.clicked.connect(_on_ticker_clicked)
	journal.ticker_changed.connect(_show_ticker)


## Shows the journal's newest line in the ticker, just above the hero frames, clear of the button
## bar beside it. Called as the frame is laid out and whenever the line changes.
func _show_ticker() -> void:
	var room: Vector2 = _frame_room
	var frames_y: float = room.y - HudFrame.FRAME_EDGE - HeroFrameView.SIZE.y
	var bar_left: float = room.x
	if _ui != null and _ui.bar != null:
		var bar_at: Vector2 = _ui.bar.rect_in(Vector2i(_ui.room())).position
		bar_left = (screen_frame.get_transform().affine_inverse() * bar_at).x
	ticker.show_line(journal.ticker_text(), journal.ticker_colour(), room.x, frames_y, bar_left)


## True when [param at] (the viewport's coordinates) lies on a window or the button bar and not on
## the note after a defeat, which is drawn over them: the frame's tip treats such a
## point as nowhere.
func _covered(at: Vector2) -> bool:
	if windows == null or not windows.covers(at):
		return false
	return not (defeat_note.is_shown() and UiFormat.on_screen(defeat_note.panel).has_point(at))


## A click on the ticker opens the Journal window.
func _on_ticker_clicked() -> void:
	if windows != null:
		windows.open_window(UiRoot.JOURNAL)


## Opens the Camp at the thing called [param id]. The shop is advanced between the two, as its
## first advance open looks back to the fire.
func _on_watch_picked(id: StringName) -> void:
	if windows == null:
		return
	windows.open_window(ShopWindow.ID)
	_advance_shop(0.0)
	shop.show_thing(id)


func _mark_frames() -> void:
	for hero: Hero in _simulation.party.heroes:
		var frame: HeroFrameView = _frames_by_id.get(hero.id, null)
		if frame != null:
			frame.marked = hero_windows != null and hero_windows.is_open(hero.id)
			frame.refresh(hero, 0.0)
	_advance_shop(0.0)


## Takes over Main's tick readout, [param clock], if there is one: faint, on a fill backing,
## hidden.
func _adopt_clock(clock: Label) -> void:
	clock_label = clock
	if clock_label == null:
		return
	WindowText.set_colour(clock_label, UiColours.FAINT)
	var backing := StyleBoxFlat.new()
	backing.bg_color = UiColours.colour(UiColours.FILL)
	backing.set_content_margin_all(2)
	backing.anti_aliasing = false
	clock_label.add_theme_stylebox_override(&"normal", backing)
	clock_label.visible = false


# --- Updating ------------------------------------------------------------------


## Gold spent rolls the count down at once; gold still behind rolls it up
## [constant GOLD_CATCH_UP_SECONDS] after the last coin.
func _advance_gold(delta: float) -> void:
	var gold: int = _simulation.party.gold
	_gold.advance(delta)
	if _gold.goal() > gold:
		_gold.roll_to(gold)
		_since_coin = 0.0
	elif _gold.goal() < gold:
		_since_coin += delta
		if _since_coin >= GOLD_CATCH_UP_SECONDS:
			_gold.roll_to(gold)
			_since_coin = 0.0
	else:
		_since_coin = 0.0
	_show_gold()


func _show_gold() -> void:
	if _gold_text.is_empty() or _gold.shown != _gold_text_of:
		_gold_text_of = _gold.shown
		_gold_text = UiFormat.short_count(_gold.shown)  # short, so the resources fit beside it
	purse.show_gold(_gold_text)


func _advance_depth(delta: float) -> void:
	var expedition: Expedition = _simulation.expedition
	_depth_emphasis = maxf(_depth_emphasis - delta, 0.0)
	if expedition.depth != _depth:
		_depth = expedition.depth
		_depth_emphasis = DEPTH_EMPHASIS_SECONDS
	_auto_on = expedition.auto_push
	var emphasis: bool = _depth_emphasis > 0.0
	var lift: float = 1.0 if _depth_emphasis > DEPTH_EMPHASIS_SECONDS - 0.15 else 0.0
	if _follow_road() and _place_changed():
		worded += 1
		_area_text = PlaceText.area_name(expedition.place)
		_status = status_text()
		_road = _stable_parts()
		countdown.reason = _road_reason()
	place_panel.show_place(
		_area_text,
		_depth,
		UiColours.GOLD if emphasis else UiColours.BONE,
		lift,
		expedition.last_stable_depth,
		ladder.shown_target(),
		_auto_on,
		_status,
		UiColours.BONE,
		Countdown.room() + draught_mark.room()
	)
	_show_road()
	_match_column()


## The road to stable on the place plate's foot, and the draught running at its right, where the
## plate stands now.
func _show_road() -> void:
	if countdown == null:
		return
	var plate := Rect2(_place_at(), place_panel.size)
	countdown.show_road(_road[0], _road[1], _road_filled, plate, draught_mark.room())
	draught_mark.place(plate)


## The place plate and the goals' plate under it are as wide as the wider of the two.
func _match_column() -> void:
	if goals_view == null:
		return
	var width: float = maxf(place_panel.needed_width(), goals_view.needed_width())
	place_panel.match_width(width)
	goals_view.match_width(width)
	camp_watch.match_width(goals_view.size.x)


## The place plate changed width (a new word, the area's mark, Safe N's step): what stands on it
## and under it follows in the same frame.
func _on_place_widened() -> void:
	_show_road()
	_match_column()


## Works out how far the road's line has filled and the seconds its note counts, on a tick or a
## command: they move with every tick, the words with few. False in a frame where neither came, when
## nothing the place shows can have moved.
func _follow_road() -> bool:
	var e: Expedition = _simulation.expedition
	_filled_from.begin()
	_filled_from.see(_simulation.tick)
	_filled_from.see(e.state)
	_filled_from.see(e.depth)
	_filled_from.see(e.target_depth)
	_filled_from.see(e.last_stable_depth)
	_filled_from.see(e.auto_push)
	_filled_from.see(e.guardian_order)
	_filled_from.see(e.stable_seconds)
	if not _filled_from.changed():
		return false
	_road_filled = stable_progress()
	_road_left = -1.0
	if e.depth > e.last_stable_depth:
		_road_left = e.seconds_to_stable()
	elif _pushing():
		_road_left = e.seconds_to_push()
	return true


## True when anything the status line and the road to stable are made from has changed since they
## were last worded. A count is seen by its whole real seconds and the party's health by its whole
## percentage, as they are shown, and the tick not at all. Asked only when [method _follow_road]
## says a tick or a command came: much of this is worked out to be seen.
func _place_changed() -> bool:
	var e: Expedition = _simulation.expedition
	_worded_from.begin()
	_worded_from.see(e.state)
	_worded_from.see(e.place)
	_worded_from.see(e.area)
	_worded_from.see(e.travel.journey_stage(e))
	_worded_from.see(e.depth)
	_worded_from.see(ClimbProgress.stage_to(e))
	_worded_from.see(e.target_depth)
	_worded_from.see(e.last_stable_depth)
	_worded_from.see(e.auto_push)
	_worded_from.see(e.guardian_order)
	var holding: bool = e.is_holding()
	_worded_from.see(holding)
	_worded_from.see(_stays_here())
	var counts: bool = _road_left >= 0.0 and not holding and e.state != Expedition.State.REVIVING
	_worded_from.see(ceili(GamePace.real(_road_left)) if counts else -1)
	_worded_from.see(e.side_path)
	_worded_from.see(e.work.quest())
	_worded_from.see(e.work.grade())
	_worded_from.see(e.last_wipe.is_out_of_time())
	var resting: bool = e.state == Expedition.State.RESTING
	_worded_from.see(_party_health_percent() if resting else -1)
	_worded_from.see(e.battle != null)
	_worded_from.see(_alive_monsters(e.battle))
	var guardian: Combatant = CombatEffects.battle_guardian(_simulation)
	_worded_from.see(guardian.def_id if guardian != null and guardian.is_alive() else &"")
	return _worded_from.changed()


## The area's name is lit while the map is open.
func _light_area() -> void:
	place_panel.area_button.lit = area_map.is_open()


## Lays the frame of the screen out in its room: the place plate (the countdown its foot) at
## the top left, the purse at the top right, the boss bar centred between them, and the hero frames
## in a row along the bottom. Everything stays in the two bands; the effects are told where the
## counters and frames are. A new piece is placed here.
func _lay_out_frame() -> void:
	layouts += 1
	var room: Vector2 = _frame_room
	place_panel.position = _place_at()
	# The purse closes its gaps before it pushes the boss bar narrower than it would be.
	var boss_wants: float = floorf(minf(BossBarView.MAX_WIDTH, room.x * BossBarView.ROOM_SHARE))
	var place_end: float = place_panel.position.x + place_panel.size.x
	purse.fit_within(
		room.x - HudFrame.FRAME_EDGE - place_end - HudFrame.FRAME_GAP * 2.0 - boss_wants
	)
	purse.position = Vector2(room.x - HudFrame.FRAME_EDGE - purse.size.x, HudFrame.FRAME_TOP)
	var row: float = (
		frames.size() * HeroFrameView.SIZE.x + maxi(frames.size() - 1, 0) * HudFrame.FRAME_GAP
	)
	var x: float = floorf((room.x - row) / 2.0)
	for frame: HeroFrameView in frames:
		frame.position = Vector2(x, room.y - HudFrame.FRAME_EDGE - HeroFrameView.SIZE.y)
		x += HeroFrameView.SIZE.x + HudFrame.FRAME_GAP
	# The boss bar: centred on the room when it can be, between the place plate and the purse.
	var left: float = place_panel.position.x + place_panel.size.x + HudFrame.FRAME_GAP
	var right: float = purse.position.x - HudFrame.FRAME_GAP
	var widest: float = minf(BossBarView.MAX_WIDTH, room.x * BossBarView.ROOM_SHARE)
	var width_bar: float = floorf(minf(widest, right - left))
	var bar_x: float = clampf(floorf((room.x - width_bar) / 2.0), left, right - width_bar)
	boss_bar.place(Vector2(bar_x, HudFrame.FRAME_TOP), width_bar, PlacePanel.HEIGHT)
	# The goals under the place panel, the stage list under the purse with its right edge on the
	# purse's, and the ticker just above the hero frames.
	var under: float = HudFrame.FRAME_TOP + PlacePanel.HEIGHT + HudFrame.FRAME_GAP
	goals_view.position = Vector2(HudFrame.FRAME_EDGE, under)
	camp_watch.match_width(goals_view.size.x)
	under += goals_view.size.y + HudFrame.FRAME_GAP
	camp_watch.position = Vector2(HudFrame.FRAME_EDGE, under)
	var under_purse: float = HudFrame.FRAME_TOP + Purse.HEIGHT + HudFrame.FRAME_GAP
	ladder.position = Vector2(room.x - HudFrame.FRAME_EDGE - ladder.size.x, under_purse)
	_show_ticker()
	_aim_effects()
	_frame_moved()  # what it was laid out from, so the next frame lays it out only on a change


## Where the place plate stands: the frame's top left corner, the countdown along its foot.
func _place_at() -> Vector2:
	return Vector2(HudFrame.FRAME_EDGE, HudFrame.FRAME_TOP)


## True when a piece's size or visibility, or the coin in the purse, has moved since the frame was
## last laid out.
func _frame_moved() -> bool:
	_laid_from.begin()
	for piece: FramePiece in pieces:
		_laid_from.see(piece.size)
		_laid_from.see(piece.visible)
	_laid_from.see(purse.coin_icon.position)
	return _laid_from.changed()


## Tells the effects where the frame's counters and frames are in the world's view: coins fly to
## the coin, a resource's icons to its counter and XP motes to their hero's frame.
func _aim_effects() -> void:
	if _effects == null:
		return
	_effects.gold_screen_target = _in_view(purse.coin_icon)
	var ids: Array[StringName] = Content.resource_ids()
	for i: int in ids.size() if _effects.resource_effects != null else 0:
		_effects.resource_effects.targets[i] = _in_view(purse.icons[ids[i]])
	for frame: HeroFrameView in frames:
		_effects.frame_screen_targets[frame.hero_id] = _in_view(frame)


## The middle of [param control] in the world's 640x360 view, which may start further in than the
## window does.
func _in_view(control: Control) -> Vector2:
	var at: Vector2 = UiFormat.on_screen(control).get_center()
	return _ui.ui_to_view(_ui.world_to_ui(at)) if _ui != null else at


## The road to stable's two parts: the note ("Stable in m:ss" while this depth is
## not yet stable, "Further in m:ss" while auto-push counts down to the next, "Stable", or
## "Holding" where a guardian keeps the party) and what happens next at the target
## ("then stage N", "staying on stage N", "Orders (O) to go in", or ""). Both empty on a journey
## and while reviving.
func _stable_parts() -> PackedStringArray:
	var e: Expedition = _simulation.expedition
	if e.is_holding() or _stays_here():
		return PackedStringArray(["Holding", HudFrame.holding_next()])
	if e.state == Expedition.State.REVIVING or e.state == Expedition.State.JOURNEYING:
		return PackedStringArray(["", ""])
	var at_target: bool = e.depth == e.target_depth
	var next: String = "then stage %d" % (e.depth + 1) if at_target and e.auto_push else ""
	if e.depth > e.last_stable_depth:
		return PackedStringArray(
			["Stable in " + UiFormat.clock(GamePace.real(e.seconds_to_stable())), next]
		)
	if _pushing():
		return PackedStringArray(
			["Further in " + UiFormat.clock(GamePace.real(e.seconds_to_push())), next]
		)
	if at_target and not e.auto_push:
		next = "staying on stage %d" % e.depth
	return PackedStringArray(["Stable", next])


## True while this depth is stable and auto-push is counting down to a next the party will go to.
func _pushing() -> bool:
	return _push_counts() and not _stays_here()


## True while auto-push is counting down on this depth, whose own guardian the party keeps from:
## the target will rise and the party will stay. Never on a journey.
func _stays_here() -> bool:
	var e: Expedition = _simulation.expedition
	if e.state == Expedition.State.JOURNEYING:
		return false
	return _push_counts() and e.wariness.keeps_from(e, e.depth)


## Why the road to stable stands as it does, for its tooltip: a party that stays where it is has
## the reason of one already held.
func _road_reason() -> String:
	var e: Expedition = _simulation.expedition
	if not _stays_here():
		return HudFrame.road_reason(e)
	var ordered: bool = e.guardian_order == Expedition.GuardianOrder.HOLD
	return HudFrame.holding_tip() if ordered else Goals.wary_hint()


## True while this depth is stable and auto-push is counting down on it.
func _push_counts() -> bool:
	var e: Expedition = _simulation.expedition
	return (
		e.auto_push
		and e.depth == e.target_depth
		and e.depth <= e.last_stable_depth
		and e.state != Expedition.State.REVIVING
	)


func _fight_text(battle: Battle) -> String:
	if battle == null:
		return HudFrame.STATE_WORDS[Expedition.State.FIGHTING]
	var guardian: Combatant = CombatEffects.battle_guardian(_simulation)
	if guardian != null and guardian.is_alive():
		return "Fighting the %s" % Content.monster(guardian.def_id).display_name
	var alive: int = _alive_monsters(battle)
	return "Fighting %d monster%s" % [alive, "" if alive == 1 else "s"]


## How many of [param battle]'s monsters are alive; 0 with no battle.
func _alive_monsters(battle: Battle) -> int:
	var alive: int = 0
	if battle == null:
		return alive
	for monster: Combatant in battle.monsters:
		if monster.is_alive():
			alive += 1
	return alive


## The party's health together, as a whole percentage of its most.
func _party_health_percent() -> int:
	var health: int = 0
	var most: int = 0
	for hero: Hero in _simulation.party.heroes:
		health += hero.health
		most += hero.max_health()
	return floori(100.0 * health / maxi(most, 1))


func _advance_shop(delta: float) -> void:
	shop.advance(delta)


# --- Reacting ------------------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.HERO_FIELDED:
		_follow_party()
		return
	if event.kind == SimEvent.Kind.UPGRADE_BOUGHT:
		# The purchase spent gold: the count rolls down to the real gold.
		_gold.roll_to(_simulation.party.gold)
		_since_coin = 0.0
		_show_gold()
		return
	if not _fresh(event):
		return
	var frame: HeroFrameView = _frames_by_id.get(event.target_id, null)
	if frame == null:
		return
	match event.kind:
		SimEvent.Kind.HIT:
			frame.hit()
		SimEvent.Kind.LEVEL_UP:
			frame.level_up()


## Each hero frame shows the hero now going down at its place, and the effects aim at them.
func _follow_party() -> void:
	var heroes: Array[Hero] = _simulation.party.heroes
	_frames_by_id.clear()
	for i: int in mini(heroes.size(), frames.size()):
		if frames[i].hero_id != heroes[i].id:
			frames[i].show_hero(heroes[i])
		_frames_by_id[heroes[i].id] = frames[i]
	_aim_effects()
	_mark_frames()


## True when [param event] may start a flash: it is recent and the world is not catching up.
func _fresh(event: SimEvent) -> bool:
	return _world == null or _world.may_animate(event)


func _on_coin_collected(amount: int) -> void:
	_gold.add(maxi(amount, 0), _simulation.party.gold)
	_since_coin = 0.0
	_show_gold()
	purse.landed()  # a stale coin comes in a catch-up, whose stall ends it this frame


## The target [param by] stages further; nothing while none can be chosen
## ([method DepthLadder.can_target]).
func _step_target(by: int) -> void:
	if not ladder.ladder.can_target(1):
		return
	_simulation.set_target_depth(_simulation.expedition.wanted_target + by)
	_advance_depth(0.0)


func _toggle_auto() -> void:
	_simulation.set_auto_push(not _simulation.expedition.auto_push)
	_advance_depth(0.0)
