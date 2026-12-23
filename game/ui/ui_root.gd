class_name UiRoot
extends CanvasLayer
## The sharp UI layer: drawn over the world in UI pixels, each a whole number of
## screen pixels, so text and windows are finer than the 640x360 world under them.
##
## While a UiRoot is in the tree the game window draws in
## [constant Window.CONTENT_SCALE_MODE_CANVAS_ITEMS] mode, stretched by any amount and expanded to
## the window's shape: its own coordinates, which every input event is in, are world pixels from
## its top left corner, but it renders at its own size. (A [SubViewport] stretched the same way, as
## the screenshot tool's is, is left as it is and its size fitted.)
##
## The world is a 640x360 picture, shown as big as fits in the middle of the window
## ([method picture], placed by [WorldView]). In a 16:9 window that is all of it, so the window's
## coordinates are the picture's too; in any other the picture starts at an offset in them. This
## layer covers the whole window ([method room]), each UI pixel [method ui_scale] screen pixels: the
## largest whole number that still leaves [constant MIN_ROOM] of room.
##
## Everything on the layer is a child of [member frame], a [Control] as big as [method room] that
## carries the theme ([UiTheme]). Windows ([member windows]), the button bar ([member bar]) and the
## bubbles characters speak in ([member bubbles]) are made by [method setup].

## Emitted when the layer is laid out for a window: its scales, its room and where the world's
## picture is may have changed.
signal fitted

## The world's own size in its pixels, and the least size of the window.
const WORLD_SIZE: Vector2i = Vector2i(640, 360)
## The least room the UI is given, in UI pixels, when the window is big enough for it.
const MIN_ROOM: Vector2i = Vector2i(960, 540)
## The canvas layer the UI is drawn on: above the HUD's layer (10) and the effects.
const LAYER: int = 20
## The ids of help, the journal and the orders, whose entries [WindowBook] holds.
const HELP: StringName = &"help"
const JOURNAL: StringName = &"journal"
const ORDERS: StringName = &"orders"
## The window icons' sheet: a part per window id.
const ICONS_PATH: String = "res://assets/sprites/ui/window_icons.png"
## UI pixels between default places, and between them and the room's edges and the HUD's bands.
const PLACE_GAP: float = 8.0

## How many windows' worth of UiRoots are in the tree, and how the window stretched before the
## first.
static var _users: int = 0
static var _saved_mode: Window.ContentScaleMode = Window.CONTENT_SCALE_MODE_VIEWPORT
static var _saved_stretch: Window.ContentScaleStretch = Window.CONTENT_SCALE_STRETCH_INTEGER
static var _saved_aspect: Window.ContentScaleAspect = Window.CONTENT_SCALE_ASPECT_KEEP

## The room-sized control everything on the layer hangs from, themed by [UiTheme].
var frame: Control
## The windows on this layer, made by [method setup].
var windows: UiWindows
## The row of buttons that open and close the windows, made by [method setup].
var bar: UiButtonBar
## A window per hero, made by [method setup] when there is a HUD.
var hero_windows: HeroWindows
## The keys the front window answers, made by [method setup] when there is a HUD.
var keys: WindowKeys
## The lines characters say, over the frame of the screen and under the bar and every window,
## made by [method setup].
var bubbles: SpeechBubbles

## The windows on the bar as [WindowBook] lists them, each with a window, made by
## [method setup].
var entries: Array[WindowEntry] = []
## The tooltip the windows and the button bar share, made by [method setup].
var tip: UiTip
## The moment a gain is marked, above the windows, made by [method setup].
var moment: UiMoment
## What marks the run's milestones through [member moment], given by [Main]; advanced right after
## the moment, so a banner it queues drops in on the next frame. Null for none.
var milestones: Milestones

## The HUD whose frame of the screen is on this layer, or null.
var _hud: Hud
## The contents this layer made and advances (help, the journal, the orders, any added).
var _advanced: Array[WindowContent] = []
## The report after time away while it is up.
var _away: AwayWindow
var _world_scale: float = 1.0
var _ui_scale: int = 1
var _room: Vector2i = WORLD_SIZE
var _picture: Rect2 = Rect2(Vector2.ZERO, WORLD_SIZE)
## How many screen pixels one of the window's own units is. Not quite [member _world_scale]: the
## engine gives the window a whole number of units each way, so the two sides differ by a hair.
var _unit: Vector2 = Vector2.ONE
## True once a test has chosen the room: the window's own size is then ignored.
var _for_test: bool = false


func _init() -> void:
	name = "UI"
	layer = LAYER
	frame = Control.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.theme = UiTheme.theme()
	add_child(frame)


func _enter_tree() -> void:
	var host: Viewport = get_viewport()
	var window: Window = host as Window
	if window != null:
		if _users == 0:
			_saved_mode = window.content_scale_mode
			_saved_stretch = window.content_scale_stretch
			_saved_aspect = window.content_scale_aspect
		_users += 1
		window.min_size = WORLD_SIZE
		window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if not host.size_changed.is_connected(_refit):
		host.size_changed.connect(_refit)
	_refit()


func _exit_tree() -> void:
	var host: Viewport = get_viewport()
	if host.size_changed.is_connected(_refit):
		host.size_changed.disconnect(_refit)
	var window: Window = host as Window
	if window == null:
		return
	_users = maxi(_users - 1, 0)
	# Not now: changing the mode while a scene leaves the tree makes the window rebuild its canvas
	# in the middle of the scene's exit, and the controls still leaving it then fail to let go.
	UiRoot._restore_mode.call_deferred()


## Gives the game window back the stretch it had before the first UiRoot, if none is left.
## (It looks the window up again: when the game quits, the window may be gone by then.)
static func _restore_mode() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if _users == 0 and tree != null and is_instance_valid(tree.root):
		tree.root.content_scale_mode = _saved_mode
		tree.root.content_scale_stretch = _saved_stretch
		tree.root.content_scale_aspect = _saved_aspect


## Makes the windows of [WindowBook] and the button bar, puts each window back where
## [param settings] last had it (null: nowhere, as in tests and screenshots) and tells [param hud]
## of them. Call once, after the layer is in the tree.
func setup(simulation: Simulation, hud: Hud, settings: SoundSettings) -> void:
	windows = UiWindows.new()
	windows.setup(self, settings)
	if hud != null:  # a window opened or closed as the world catches up does not ease
		windows.world = hud.world_view()
	if hud != null:  # the frame of the screen, under everything else on the layer
		_hud = hud
		hud.adopt_frame(self)
	bubbles = SpeechBubbles.new()  # over the frame of the screen, under the bar and the windows
	frame.add_child(bubbles)
	bubbles.setup(self)
	bar = UiButtonBar.new()
	frame.add_child(bar)
	frame.add_child(windows)  # over the bar
	windows.fit_room(_room)
	tip = UiTip.new()  # the windows' controls share the bar's look of tooltip
	var made_here: Array[UiWindow] = _make_windows(simulation, hud)
	if hud != null:  # the hero windows, each opened from its hero's frame
		hero_windows = HeroWindows.new()
		frame.add_child(hero_windows)
		hero_windows.setup(simulation, self, tip, hud.world_view())
		hud.hero_windows = hero_windows
		hud.shop.heroes.hero_windows = hero_windows  # a hero card's picture opens its window
		keys = WindowKeys.new()
		add_child(keys)
		keys.setup(windows, hero_windows, hud.shop, hud.tally)
	moment = UiMoment.new()  # over the windows, under the tips and the defeat note
	frame.add_child(moment)
	moment.fit_room(_room)
	bar.setup(self, windows)
	place_defaults()  # once the bar has its size: the windows keep clear of it
	for made: UiWindow in made_here:
		made.place_at(made.default_place, Vector2(_room))
	frame.add_child(tip)
	if hud != null:
		hud.lift_tip(self)  # over the bar, the windows and their own tip
	windows.restore()
	if hud != null:
		hud.windows = windows


## Advances the contents this layer made, the bars' shimmer, its bar, its [member moment] and
## then its [member milestones] by [param delta] seconds. Called every frame; tests call it.
func advance(delta: float) -> void:
	for content: WindowContent in _advanced:
		if is_instance_valid(content):
			content.advance(delta)
	UiBar.tick(delta)
	if bar != null:
		bar.advance(delta)
	if moment != null:
		moment.advance(delta)
	if milestones != null:
		milestones.advance(delta)


func _process(delta: float) -> void:
	advance(delta)


## Opens the report after time away telling of [param report]: a window in the middle
## of the room, in front of every other, its heroes in what [param looks] has them wear. Call after
## [method setup].
func show_away(report: AwayReport, party: Party, looks: HeroLooks = null) -> AwayWindow:
	var made := AwayWindow.new(report, party, looks)
	windows.add_child(made)  # not registered: never saved, no button on the bar
	made.centre_in(Vector2(_room))
	made.open()
	windows.raise(made)
	_away = made
	return made


## A window for each entry of [WindowBook] whose content there is, registered in the list's
## order, each with its icon and its key; the bar's own list is kept as [member entries].
func _make_windows(simulation: Simulation, hud: Hud) -> Array[UiWindow]:
	var icons: PixelSheet = PixelSheet.load_sheet(ICONS_PATH)
	var made: Array[UiWindow] = []
	entries.clear()
	for entry: WindowEntry in WindowBook.entries(simulation, hud, tip):
		var content: WindowContent = entry.make_content.call()
		if content == null:
			continue
		var shown := UiWindow.new(
			entry.id, entry.title, content, KeyBook.key_name(entry.key), entry.key
		)
		shown.short_name = entry.short_name
		if icons != null and icons.has_part(entry.icon_part):
			shown.icon = icons.part(entry.icon_part)
		if not entry.advanced_elsewhere:
			_advanced.append(content)
		entries.append(entry)
		windows.register(shown)
		made.append(shown)
	return made


## Works out each window's default place for the room and the frame it has now, as its
## [WindowEntry] says, in the list's order; then the hero windows'.
func place_defaults() -> void:
	if windows == null:
		return
	var area: Rect2 = window_area()
	for entry: WindowEntry in entries:
		var shown: UiWindow = windows.window(entry.id)
		if shown != null:
			shown.default_place = entry.place.call(shown, area, windows)
	if hero_windows != null:
		hero_windows.place_defaults()


## The part of the room a window's first place keeps to, in UI pixels, as the frame stands now:
## right of the left column (the place plate and the goals plate) and under the top band
## ([constant HudFrame.TOP_BAND], which the place plate, the purse and the boss bar keep inside),
## each by [constant HudFrame.FRAME_GAP], and as far above the foot (the ticker's line, the
## button bar, the hero frames); [constant PLACE_GAP] in from the room's right edge. With no HUD,
## from the room's left.
func window_area() -> Rect2:
	var top: float = ceilf(world_to_ui(Vector2(0, HudFrame.TOP_BAND)).y) + HudFrame.FRAME_GAP
	var left: float = PLACE_GAP
	if _hud != null:
		left = _hud.place_panel.get_global_rect().end.x
		if _hud.goals_view.is_visible_in_tree():
			left = maxf(left, _hud.goals_view.get_global_rect().end.x)
		left += HudFrame.FRAME_GAP
	var fit: float = HudFrame.fit(_room)
	var foot: float = HudFrame.frames_line(_room) - (Ticker.GAP + Ticker.HEIGHT) * fit
	var bar_rect: Rect2 = bar.rect_in(_room) if bar != null else Rect2()
	if bar_rect.has_area():
		foot = minf(foot, bar_rect.position.y)
	var right: float = _room.x - PLACE_GAP
	return Rect2(left, top, right - left, foot - HudFrame.FRAME_GAP - top)


## Where [param window], one of the bar's, stands as it opens never moved, clear of the windows
## [param others] where it can: its [WindowEntry]'s place in [method window_area]. Where that
## meets one of them it stands under one (in line with its own place or with that window) or
## beside it (right of it for a window on the left, left of it for one on the right): the first
## such place clear of them all inside the area, or failing that anywhere under the top band and
## above the foot, from the room's left edge (the goals covered). Where none is clear, the first
## place that leaves every one of their title bars showing, a title bar's height under one; its
## place alone when none does.
func first_place(window: UiWindow, others: Array[UiWindow]) -> Vector2:
	var area: Rect2 = window_area()
	var alone: Vector2 = window.default_place
	for entry: WindowEntry in entries:
		if entry.id == window.window_id:
			alone = entry.place.call(window, area, windows)
			break
	area = area.expand(alone)  # a window on the right stands a little higher
	var rects: Array[Rect2] = []
	for other: UiWindow in others:
		if other != window:
			rects.append(other.get_rect())
	var on_left: bool = alone.x <= area.position.x
	var spots: Array[Vector2] = [alone]
	for other: Rect2 in rects:
		spots.append(Vector2(alone.x, other.end.y + PLACE_GAP))
		spots.append(Vector2(other.position.x, other.end.y + PLACE_GAP))
		var x: float = (
			other.end.x + PLACE_GAP if on_left else other.position.x - PLACE_GAP - window.size.x
		)
		spots.append(Vector2(x, other.position.y))
	spots.append(Vector2(PLACE_GAP, area.position.y))
	var wide := Rect2(PLACE_GAP, area.position.y, area.end.x - PLACE_GAP, area.size.y)
	for within: Rect2 in [area, wide]:
		for spot: Vector2 in spots:
			if _clear(Rect2(spot, window.size), within, rects):
				return spot
	# Over the others, but under their title bars.
	var title: float = (
		window.title_bar.get_global_rect().end.y - window.get_global_rect().position.y
	)
	title = maxf(title, HeroWindows.CASCADE.y - 3.0)
	var titles: Array[Rect2] = []
	for other: Rect2 in rects:
		titles.append(Rect2(other.position, Vector2(other.size.x, title)))
		spots.append(Vector2(alone.x, other.position.y + title + 3.0))
	for spot: Vector2 in spots:
		if _clear(Rect2(spot, window.size), wide, titles):
			return spot
	return alone


## True when [param rect] lies inside [param within] and meets none of [param others].
static func _clear(rect: Rect2, within: Rect2, others: Array[Rect2]) -> bool:
	if not within.encloses(rect):
		return false
	for other: Rect2 in others:
		if rect.intersects(other):
			return false
	return true


## The top of the hero frames' line in this layer's room, in the window's own coordinates.
func frames_top() -> float:
	return ui_to_world(Vector2(0, HudFrame.frames_line(_room))).y


## How many screen pixels one UI pixel is.
func ui_scale() -> int:
	return _ui_scale


## How many screen pixels one world pixel is: any number, at least 1.
func world_scale() -> float:
	return _world_scale


## The UI's room in UI pixels: the whole window, divided by [method ui_scale].
func room() -> Vector2i:
	return _room


## Where the world's picture is in the room, in UI pixels.
func picture() -> Rect2:
	return _picture


## [param world_px], a point in the window's own coordinates (world pixels from its top left
## corner, where input events are), in UI pixels. For a point of the world's view, which may start
## further in, use [method view_to_ui].
func world_to_ui(world_px: Vector2) -> Vector2:
	return world_px * _unit / float(_ui_scale)


## [param ui_px], a point in UI pixels, in the window's own coordinates.
func ui_to_world(ui_px: Vector2) -> Vector2:
	return ui_px * float(_ui_scale) / _unit


## A point of the world's 640x360 view (what the world's viewport draws), in UI pixels: on the
## picture, wherever it stands in the room.
func view_to_ui(view_px: Vector2) -> Vector2:
	return _picture.position + view_px * _picture.size / Vector2(WORLD_SIZE)


## [param ui_px], a point in UI pixels, in the world's 640x360 view: outside it for a point beside
## the picture.
func ui_to_view(ui_px: Vector2) -> Vector2:
	return (ui_px - _picture.position) * Vector2(WORLD_SIZE) / _picture.size


## Lays the layer out as a window whose UI room is [param ui_room] would (for tests and
## screenshots): 1280x720 as a 1280x720 window, 960x540 as a 1920x1080 one, the smallest that shows
## the world at a whole scale if there is one. The window's own size is ignored from then on.
func set_room_for_test(ui_room: Vector2i) -> void:
	var window: Vector2i = ui_room
	for times: int in range(4, 0, -1):
		var tried: Vector2i = ui_room * times
		if room_for(tried) == ui_room and tried % WORLD_SIZE == Vector2i.ZERO:
			window = tried
	set_window_for_test(window)


## Lays the layer out as a window of [param window] screen pixels would (for tests and
## screenshots). The window's own size is ignored from then on.
func set_window_for_test(window: Vector2i) -> void:
	_for_test = true
	_fit(window)
	_unit = Vector2.ONE * _world_scale
	_apply()


## The world's scale in a window of [param window] screen pixels: the most that fits 640x360 in
## it, whole or not, at least 1.
static func world_scale_for(window: Vector2i) -> float:
	var most: Vector2 = Vector2(window) / Vector2(WORLD_SIZE)
	return maxf(1.0, minf(most.x, most.y))


## The UI's scale in a window of [param window] screen pixels: the largest whole number that still
## leaves [constant MIN_ROOM] of room, at least 1.
static func ui_scale_for(window: Vector2i) -> int:
	return maxi(1, mini(window.x / MIN_ROOM.x, window.y / MIN_ROOM.y))


## The UI's room in a window of [param window] screen pixels, in UI pixels.
static func room_for(window: Vector2i) -> Vector2i:
	return window / ui_scale_for(window)


## Where the world's picture is in the room of a window of [param window] screen pixels, in UI
## pixels: in the middle, its edges on whole screen pixels. A gap of less than one screen pixel
## (1366x768 is not quite 16:9) is taken into the picture, so no line of backdrop shows.
static func picture_for(window: Vector2i) -> Rect2:
	var exact: Vector2 = Vector2(WORLD_SIZE) * world_scale_for(window)
	var shown := Vector2i((exact - Vector2.ONE * 0.5).ceil())
	if absf(window.x - exact.x) < 1.0:
		shown.x = window.x
	if absf(window.y - exact.y) < 1.0:
		shown.y = window.y
	var scale_by: float = ui_scale_for(window)
	return Rect2(Vector2((window - shown) / 2) / scale_by, Vector2(shown) / scale_by)


func _refit() -> void:
	if _for_test or not is_inside_tree():
		return
	var host: Viewport = get_viewport()
	var window: Window = host as Window
	_fit(window.size if window != null else (host as SubViewport).size)
	_unit = host.get_stretch_transform().get_scale()
	_apply()


func _fit(window: Vector2i) -> void:
	_world_scale = world_scale_for(window)
	_ui_scale = ui_scale_for(window)
	_room = room_for(window)
	_picture = picture_for(window)


## The window whose title bar the mouse holds now (the away report too), or null.
func _held() -> UiWindow:
	if is_instance_valid(_away) and _away.is_dragging():
		return _away
	if windows == null:
		return null
	for id: StringName in windows.ids():
		if windows.window(id).is_dragging():
			return windows.window(id)
	return null


func _apply() -> void:
	fitted.emit()
	scale = Vector2.ONE * float(_ui_scale) / _unit
	frame.position = Vector2.ZERO
	frame.size = Vector2(_room)
	var held: UiWindow = _held()
	var held_at: Vector2 = held.position if held != null else Vector2.ZERO
	if bar != null:
		bar.fit_room(_room)
	if _hud != null:
		_hud.fit_frame(_room)
	if windows != null:  # after the frame and the bar, which their places keep clear of
		place_defaults()
		windows.fit_room(_room)
	if moment != null:
		moment.fit_room(_room)
	if bubbles != null:
		bubbles.fit_room(_room)
	if is_instance_valid(_away) and not _away.is_queued_for_deletion():
		# Centred until the player drags it; then kept where it was, moved back on screen if need be.
		if _away.placed:
			_away.fit_in(Vector2(_room))
		else:
			_away.centre_in(Vector2(_room))
	if held != null:  # it stays in the hand, not back at its default or the middle
		held.place_at(held_at, Vector2(_room))
