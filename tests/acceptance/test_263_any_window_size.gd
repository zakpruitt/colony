extends MainFixture
## Acceptance tests for specs/263-any-window-size/spec.md, one per requirement (R8's are in
## tools/tests/test_263_shot_any_window.py and tools/tests/godot/, R9 is read by the reviewer).
##
## Each runs the main scene in the test's own window, given the size asked for, so the window's
## real stretch is what is measured: a point "on screen" is in the window's pixels.

## R4's table: a window, its world scale, its UI scale, its room, and its picture in UI pixels.
const TABLE: Array[Array] = [
	[Vector2i(800, 450), 1.25, 1, Vector2i(800, 450), Rect2(0, 0, 800, 450)],
	[Vector2i(1366, 768), 2.1333, 1, Vector2i(1366, 768), Rect2(0, 0, 1366, 768)],
	[Vector2i(1600, 900), 2.5, 1, Vector2i(1600, 900), Rect2(0, 0, 1600, 900)],
	[Vector2i(1920, 1080), 3.0, 2, Vector2i(960, 540), Rect2(0, 0, 960, 540)],
	[Vector2i(2560, 1080), 3.0, 2, Vector2i(1280, 540), Rect2(160, 0, 960, 540)],
	[Vector2i(3440, 1440), 4.0, 2, Vector2i(1720, 720), Rect2(220, 0, 1280, 720)],
	[Vector2i(1000, 1000), 1.5625, 1, Vector2i(1000, 1000), Rect2(0, 219, 1000, 562)],
]
## R2's windows as they were before any size filled the window: the world's scale, the UI's, the
## room.
const WHOLE: Array[Array] = [
	[Vector2i(640, 360), 1.0, 1, Vector2i(640, 360)],
	[Vector2i(1280, 720), 2.0, 1, Vector2i(1280, 720)],
	[Vector2i(1920, 1080), 3.0, 2, Vector2i(960, 540)],
	[Vector2i(2560, 1440), 4.0, 2, Vector2i(1280, 720)],
	[Vector2i(3200, 1800), 5.0, 3, Vector2i(1066, 600)],
]
## Windows of every shape for what follows the picture.
const SHAPES: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(2560, 1080), Vector2i(1000, 1000)
]
## Sizes a window is dragged through: none a whole multiple of 640x360, few of them 16:9.
const DRAGGED: Array[Vector2i] = [
	Vector2i(1300, 731),
	Vector2i(1444, 1012),
	Vector2i(1919, 1079),
	Vector2i(2001, 1111),
	Vector2i(2701, 1103),
	Vector2i(1011, 1301),
	Vector2i(970, 550),
	Vector2i(1200, 900),
]
const VIEW: Rect2 = Rect2(0, 0, 640, 360)
const KNIGHT: int = 1
## How far a bubble's tail may be from its speaker's head, in UI pixels: a bubble stands on whole
## ones.
const NEAR: float = 2.0

var _real_size: Vector2i


func before_all() -> void:
	_real_size = get_window().size


func after_each() -> void:
	super()
	get_window().size = _real_size


func after_all() -> void:
	super()
	get_window().size = _real_size


## A main scene with its own processing off, that follows the test's real window.
func _in_the_window() -> Main:
	var main: Main = make_main()
	add_child_autofree(main)
	for part: Node in [main.driver, main.world, main.effects, main.hud]:
		part.set_process(false)
	main.hud_layer.layer = 129  # above GUT's runner, as MainFixture has it
	main.ui.layer = 130
	return main


## Gives the test's window [param size] and lets the layers settle.
func _resize(main: Main, size: Vector2i) -> void:
	get_window().size = size
	await _frames()
	main.hud.advance(STEP)
	await _frames()


## From the world's view to the window's pixels, as the world's picture is really shown.
func _view_on_screen(main: Main) -> Transform2D:
	var view: SubViewportContainer = main.world_view
	var stretched := Transform2D(0.0, view.size / VIEW.size, 0.0, Vector2.ZERO)
	return get_window().get_final_transform() * view.get_global_transform_with_canvas() * stretched


## From UI pixels to the window's pixels, as the UI layer is really drawn.
func _ui_on_screen(main: Main) -> Transform2D:
	return get_window().get_final_transform() * main.ui.get_final_transform()


## [param rect] is [param wanted] to a hundredth of a pixel.
func _assert_rect(rect: Rect2, wanted: Rect2, what: String) -> void:
	assert_almost_eq(rect.position, wanted.position, Vector2.ONE * 0.01, "%s: from" % what)
	assert_almost_eq(rect.end, wanted.end, Vector2.ONE * 0.01, "%s: to" % what)


## A left click at [param at], in the window's own pixels, as the system sends one.
func _click_screen(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_window().push_input(event)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_world_fills_the_window() -> void:
	for row: Array in TABLE:
		var window: Vector2i = row[0]
		var world_scale: float = row[1]
		var picture: Rect2 = row[4]
		assert_almost_eq(UiRoot.world_scale_for(window), world_scale, 0.0001, "%s" % window)
		assert_eq(UiRoot.picture_for(window), picture, "%s: where the picture is" % window)
	assert_eq(UiRoot.world_scale_for(Vector2i(300, 200)), 1.0, "never under 1")

	var main: Main = _in_the_window()
	await _resize(main, Vector2i(1600, 900))
	assert_eq(main.world_viewport.size, Vector2i(640, 360), "still drawn at 640x360")
	var shown: Transform2D = _view_on_screen(main)
	assert_almost_eq(shown.get_scale(), Vector2.ONE * 2.5, Vector2.ONE * 0.0001, "2.5x")
	assert_eq(main.ui.world_scale(), 2.5, "as the layer says")
	_assert_rect(shown * VIEW, Rect2(0, 0, 1600, 900), "corner to corner")

	await _resize(main, Vector2i(1000, 1000))
	_assert_rect(_view_on_screen(main) * VIEW, Rect2(0, 219, 1000, 562), "1000x1000")


# --- R2 ------------------------------------------------------------------------


func test_r2_whole_multiples_are_unchanged() -> void:
	var main: Main = _in_the_window()
	for row: Array in WHOLE:
		var window: Vector2i = row[0]
		var world_scale: float = row[1]
		var ui_scale: int = row[2]
		var room: Vector2i = row[3]
		assert_eq(UiRoot.world_scale_for(window), world_scale, "%s: the world's scale" % window)
		assert_eq(UiRoot.ui_scale_for(window), ui_scale, "%s: the UI's scale" % window)
		assert_eq(UiRoot.room_for(window), room, "%s: the room" % window)
		await _resize(main, window)
		assert_eq(main.ui.room(), room, "%s: the layer's room" % window)
		var world: Transform2D = _view_on_screen(main)
		var near: Vector2 = Vector2.ONE * 0.0001
		assert_almost_eq(world.get_scale(), Vector2.ONE * world_scale, near, "%s: world" % window)
		assert_almost_eq(world.origin, Vector2.ZERO, near, "%s: with no offset" % window)
		var layer: Transform2D = _ui_on_screen(main)
		assert_almost_eq(layer.get_scale(), Vector2.ONE * ui_scale, near, "%s: UI" % window)
		assert_almost_eq(layer.origin, Vector2.ZERO, near, "%s: with no offset" % window)
		assert_eq(
			main.world_view.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "%s: hard" % window
		)
		assert_null(main.world_view.material, "%s: with nothing between" % window)


# --- R3 ------------------------------------------------------------------------


func test_r3_a_part_scale_is_filtered() -> void:
	var main: Main = _in_the_window()
	var view: SubViewportContainer = main.world_view
	await _resize(main, Vector2i(1280, 720))
	assert_eq(view.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "1280x720: hard-edged")
	assert_null(view.material, "1280x720: unfiltered")

	await _resize(main, Vector2i(1600, 900))
	var filter: ShaderMaterial = view.material as ShaderMaterial
	assert_not_null(filter, "1600x900: through the filter")
	if filter == null:
		return
	assert_eq(filter.shader, WorldView.FILTER, "the world's")
	var told: Vector2 = filter.get_shader_parameter(WorldView.SHOWN_SCALE)
	assert_almost_eq(told, Vector2.ONE * 2.5, Vector2.ONE * 0.0001, "told the scale")
	assert_eq(view.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR, "which mixes two pixels")

	await _resize(main, Vector2i(2560, 1080))
	assert_null(view.material, "2560x1080 shows the world at 3x: hard-edged, bars or none")
	assert_eq(view.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


# --- R4 ------------------------------------------------------------------------


func test_r4_the_ui_has_the_whole_window() -> void:
	var main: Main = _in_the_window()
	var ui: UiRoot = main.ui
	ui.windows.open_window(UiRoot.HELP)
	for row: Array in TABLE:
		var window: Vector2i = row[0]
		var ui_scale: int = row[2]
		var room: Vector2i = row[3]
		assert_eq(UiRoot.ui_scale_for(window), ui_scale, "%s: the UI's scale" % window)
		assert_eq(UiRoot.room_for(window), room, "%s: the room" % window)
		await _resize(main, window)
		_assert_rect(
			_ui_on_screen(main) * ui.frame.get_global_rect(),
			Rect2(Vector2.ZERO, room * ui_scale),
			"%s: the layer covers the window" % window
		)
		var bar: Rect2 = ui.bar.get_global_rect()
		assert_almost_eq(bar.end.x, room.x - UiButtonBar.MARGIN, 0.5, "%s: the bar" % window)
		var fit: float = HudFrame.fit(room)
		var foot: float = main.hud.frames[0].get_global_rect().end.y
		var edge: float = HudFrame.FRAME_EDGE * fit
		assert_almost_eq(foot, room.y - edge, 0.5, "%s: the hero frames' foot" % window)
		var purse: Rect2 = main.hud.purse.get_global_rect()
		assert_almost_eq(purse.end.x, room.x - edge, 1.0, "%s: the purse" % window)
		if fit < 1.0:
			continue  # the frame is shrunk to fit, so not on whole pixels
		var controls: Array[Control] = []
		_controls(ui.frame, controls)
		assert_gt(controls.size(), 50, "%s: the layer is full of controls" % window)
		for control: Control in controls:
			if control.is_visible_in_tree():
				var at: Vector2 = control.get_global_rect().position
				assert_eq(at, at.round(), "%s: %s" % [window, control.get_path()])

	# Beside the picture is room like any other: a window dragged there stays.
	await _resize(main, Vector2i(2560, 1080))
	var help: UiWindow = ui.windows.window(UiRoot.HELP)
	_drag(ui, help, Vector2(12.0 - help.position.x, 0.0))
	await _frames()
	assert_eq(help.position.x, 12.0, "over the left bar")
	assert_lt(help.position.x, ui.picture().position.x, "which the picture does not reach")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_worlds_things_follow_the_picture() -> void:
	var main: Main = _in_the_window()
	var ui: UiRoot = main.ui
	for i: int in 20:
		_frame(main)
	for window: Vector2i in SHAPES:
		await _resize(main, window)
		main.world.say(KNIGHT, "Hold still, friend.", 30.0)
		_frame(main, 0)
		var sprite: CharacterSprite = main.world.character(KNIGHT)
		var top: float = SpriteBounds.body_rect(sprite, Vector2.ZERO).position.y
		var head: Vector2 = sprite.position + Vector2(0, top)
		var in_view: Vector2 = main.world.get_global_transform_with_canvas() * head
		assert_true(VIEW.has_point(in_view), "%s: set up: the knight is in view" % window)
		# Where the head is really drawn, in the window's pixels, and where the tail is.
		var drawn: Vector2 = _view_on_screen(main) * in_view
		var tail: Vector2 = _ui_on_screen(main) * ui.bubbles.bubble_of(KNIGHT).tip()
		assert_lt(tail.distance_to(drawn), NEAR * ui.ui_scale(), "%s: over its speaker" % window)
		assert_almost_eq(
			_ui_on_screen(main) * ui.view_to_ui(in_view), drawn, Vector2.ONE * 0.02, "%s" % window
		)
		assert_almost_eq(
			ui.ui_to_view(ui.view_to_ui(in_view)), in_view, Vector2.ONE * 0.01, "and back"
		)
		# What the mouse is over in the world is asked through the viewport's own place on screen.
		assert_almost_eq(
			main.world_viewport.get_screen_transform() * in_view,
			drawn,
			Vector2.ONE * 0.02,
			"%s: the mouse over the world" % window
		)
		# A coin flies to where the purse's coin is drawn.
		var coin: Vector2 = main.hud.purse.coin_icon.get_global_rect().get_center()
		assert_almost_eq(
			_view_on_screen(main) * main.effects.gold_screen_target,
			_ui_on_screen(main) * coin,
			Vector2.ONE * 0.02,
			"%s: coins fly to the purse's" % window
		)
		var button: Control = ui.bar.buttons[UiRoot.JOURNAL]
		var open: bool = ui.windows.window(UiRoot.JOURNAL).is_open()
		_click_screen(_ui_on_screen(main) * button.get_global_rect().get_center())
		assert_ne(ui.windows.window(UiRoot.JOURNAL).is_open(), open, "%s: pressed" % window)

	# The window's own coordinates are not the view's beside a picture that starts further in.
	await _resize(main, Vector2i(2560, 1080))
	var point := Vector2(320, 180)
	var off: Vector2 = ui.view_to_ui(point) - ui.world_to_ui(point)
	assert_almost_eq(off, ui.picture().position, Vector2.ONE * 0.2, "off by the picture's offset")
	assert_eq(ui.view_to_ui(point), Vector2(640, 270), "the view's middle is the room's")


## Rests the mouse at [param at], in the window's own pixels, where what polls it reads it.
func _rest_mouse(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_r5_a_gate_is_hovered_on_the_picture_only() -> void:
	var main: Main = _in_the_window()
	_frame(main)
	var props: SideProps = main.world.side_props
	assert_true(props.follows_mouse, "the gates poll the mouse, as in play")
	main.world.ambience.seen.see_all(true, true)  # no gate is hidden for standing in the black
	var gate: Sprite2D = null
	for stage: int in range(1, 4):
		for index: int in main.simulation.labyrinth.level(stage).side_paths.size():
			var there: Sprite2D = props.gate_at(stage, index).sprite
			if gate == null and SideProps.part_of(there) == SideProps.CLOSED:
				gate = there
	assert_not_null(gate, "set up: a closed gate")
	if gate == null:
		return
	var middle: Vector2 = SideProps._rect_of(gate).get_center()
	var camera: WorldCamera = main.world.camera
	# In each window, a place for the gate in the view, and one just past the view's edge that the
	# window has backdrop at.
	for row: Array in [
		[Vector2i(1600, 900), Vector2(400, 200), Vector2.INF],
		[Vector2i(2560, 1080), Vector2(400, 200), Vector2(-30, 200)],
		[Vector2i(1000, 1000), Vector2(400, 200), Vector2(400, 390)],
	]:
		var window: Vector2i = row[0]
		await _resize(main, window)
		for place: Vector2 in [row[1], row[2]]:
			if not place.is_finite():
				continue
			camera.position = Vector2.ZERO
			camera.force_update_scroll()
			var from: Vector2 = main.world.get_global_transform_with_canvas() * middle
			camera.position = (from - place) / camera.zoom
			camera.force_update_scroll()
			var in_view: Vector2 = main.world.get_global_transform_with_canvas() * middle
			assert_almost_eq(in_view, place, Vector2.ONE * 2.0, "set up: the gate's place")
			var at: Vector2 = _view_on_screen(main) * in_view
			assert_true(Rect2(Vector2.ZERO, window).has_point(at), "set up: in the window")
			_rest_mouse(at)
			props.animate(STEP)
			assert_eq(
				props.tip.visible,
				VIEW.has_point(in_view),
				"%s: the mouse on a gate at %s of the view" % [window, place]
			)
	_rest_mouse(Vector2.ZERO)


func test_r5_the_defeat_note_stands_over_the_words() -> void:
	var main: Main = _in_the_window()
	var note: DefeatNote = main.hud.defeat_note
	for i: int in LIMIT_TICKS:
		_frame(main)
		if main.simulation.expedition.battle != null:
			break
	var battle: Battle = main.simulation.expedition.battle
	assert_not_null(battle, "set up: a fight")
	if battle == null:
		return
	for hero: Hero in main.simulation.party.heroes:
		battle.combatant(hero.id).health = 0
	for i: int in 60:
		if note.is_shown():
			break
		_frame(main)
	assert_true(note.is_shown(), "set up: the party is beaten and the note tells it")
	# The note's foot is this much over WIPED, which the world draws in the middle of its view.
	var wiped: Rect2 = FxText.box("WIPED", PixelText.SIZE * (DefeatNote.WIPED_SCALE + 1))
	var over := Vector2(VIEW.get_center().x, wiped.position.y - DefeatNote.WIPED_GAP)
	over.y += VIEW.get_center().y
	for window: Vector2i in SHAPES:
		await _resize(main, window)
		assert_true(note.is_shown(), "%s: set up: still told" % window)
		var drawn: Vector2 = _view_on_screen(main) * over
		var panel: Rect2 = _ui_on_screen(main) * note.panel.get_global_rect()
		var foot := Vector2(panel.get_center().x, panel.end.y)
		assert_almost_eq(foot, drawn, Vector2.ONE * main.ui.ui_scale(), "%s: over WIPED" % window)


# --- R6 ------------------------------------------------------------------------


func test_r6_a_backdrop_beside_the_picture() -> void:
	var main: Main = _in_the_window()
	await _resize(main, Vector2i(2560, 1080))
	var backdrop: ColorRect = main.backdrop
	assert_true(backdrop.is_visible_in_tree(), "there is a backdrop")
	assert_eq(backdrop.color, UiColours.colour(UiColours.FILL), "one flat dark colour of the list")
	var stretch: Transform2D = get_window().get_final_transform()
	var covered: Rect2 = stretch * backdrop.get_global_rect()
	_assert_rect(covered, Rect2(0, 0, 2560, 1080), "it covers the window")
	assert_null(backdrop.get_canvas_layer_node(), "on the window's own canvas")
	assert_gt(main.world_layer.layer, 0, "under the world's")
	assert_lt(main.world_layer.layer, main.ui.layer, "which is under the UI's")
	# All of the world, its glow and its veil is in the viewport, which draws nothing outside
	# itself: what is shown of it is the picture and no more.
	for part: Node in [main.world, main.world.glow, main.effects]:
		assert_eq(part.get_viewport(), main.world_viewport, "%s is in the picture" % part.name)
	assert_eq(main.hud.veil.get_canvas_layer_node(), main.hud_layer, "the veil is on its layer")
	assert_eq(main.hud_layer.custom_viewport, main.world_viewport, "which draws there too")
	_assert_rect(_view_on_screen(main) * VIEW, Rect2(320, 0, 1920, 1080), "the picture")
	assert_eq(main.world_view.size, VIEW.size, "and the control that shows it is no bigger")


# --- R7 ------------------------------------------------------------------------


## The UI layer fills a window of [param size]: every open window reachable, and whole where the
## room allows.
func _assert_fills(main: Main, size: Vector2i, held: UiWindow = null) -> void:
	var ui: UiRoot = main.ui
	var room: Vector2i = UiRoot.room_for(size)
	assert_eq(ui.room(), room, "%s: the room" % size)
	assert_eq(ui.frame.size, Vector2(room), "%s: the layer is as big" % size)
	var whole := Rect2(Vector2.ZERO, room)
	assert_true(whole.encloses(ui.bar.get_global_rect()), "%s: the bar is not cut" % size)
	for id: StringName in ui.windows.ids():
		var shown: UiWindow = ui.windows.window(id)
		if not shown.is_open():
			continue
		var title: Rect2 = shown.title_bar.get_global_rect()
		assert_true(whole.intersects(title), "%s: %s can be reached" % [size, id])
		assert_true(title.position.y >= 0.0 and title.end.y <= room.y + 0.5, "%s %s" % [size, id])
		if shown != held:
			var rect: Rect2 = shown.get_global_rect()
			assert_true(whole.grow(0.5).encloses(rect), "%s: %s is not cut" % [size, id])


func test_r7_resizing_follows() -> void:
	var main: Main = _in_the_window()
	var ui: UiRoot = main.ui
	assert_eq(get_window().min_size, Vector2i(640, 360), "the least size")
	for id: StringName in [UiRoot.HELP, UiRoot.JOURNAL, ShopWindow.ID]:
		ui.windows.open_window(id)
	await _resize(main, Vector2i(1600, 900))
	_drag(ui, ui.windows.window(UiRoot.JOURNAL), Vector2(300, 200))
	for size: Vector2i in DRAGGED:
		await _resize(main, size)
		_assert_fills(main, size)
		_assert_rect(
			_view_on_screen(main) * VIEW,
			_ui_on_screen(main) * UiRoot.picture_for(size),
			"%s: the picture" % size
		)

	await _resize(main, Vector2i(1600, 900))
	var help: UiWindow = ui.windows.window(UiRoot.HELP)
	ui.windows.raise(help)
	var grip: Vector2 = help.title_bar.get_global_rect().position + Vector2(12, 6)
	var pulled: Vector2 = Vector2(320, 120) - help.position  # to where every room has it whole
	mouse_move(ui.ui_to_world(grip))
	mouse_button(ui.ui_to_world(grip), true)
	mouse_move(ui.ui_to_world(grip + pulled), true)
	assert_true(help.is_dragging(), "set up: help is held")
	var held_at: Vector2 = help.position
	for size: Vector2i in DRAGGED:
		await _resize(main, size)
		assert_true(help.is_dragging(), "%s: still held" % size)
		_assert_fills(main, size, help)
	await _resize(main, Vector2i(1600, 900))
	assert_eq(help.position, held_at, "back at the size it was held in: where it was held")
	mouse_button(ui.ui_to_world(grip + pulled), false)
	assert_false(help.is_dragging(), "and let go")
	assert_engine_error_count(0)
