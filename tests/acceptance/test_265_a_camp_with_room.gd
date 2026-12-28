extends MainFixture
## Acceptance tests for specs/265-a-camp-with-room/spec.md, one per requirement.
##
## Each runs the main scene with its processing off at 960x540, recruits two heroes onto the
## bench, builds the kiln to its potter's level and the Beacon's first stage, gives every upgrade
## a rank, opens the Camp, widens the camp to [constant WIDE_REACH] (unless it says otherwise) and
## plays it a frame at a time.

const WIDE_REACH: float = 520.0
## The pan's room at that reach: 520 less half of a 396-pixel view.
const WIDE_ROOM: float = 322.0
const EMBER_DEEP: StringName = &"ember_deep"
const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const BLADES: StringName = &"sharp_blades"
const TWO: Array[StringName] = [&"tinker", &"mage"]
## Frames over which an ease of 0.2 seconds has surely arrived, at 60 a second.
const EASED: int = 14
## The scene's size as its backdrop is put on record.
const RECORD_SIZE: Vector2 = Vector2(792, 149)

# --- Helpers -------------------------------------------------------------------


## The main scene at 960x540, two heroes on the bench, the kiln at level 3, the Beacon at stage
## 1, every upgrade at rank 1, the Camp open and drawn, its reach [param reach].
func _wide_camp(reach: float = WIDE_REACH) -> Main:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	bring_to_camp(sim, TWO)
	assert_eq(sim.party.bench.size(), TWO.size(), "setup: the bench recruited")
	sim.expedition.travel.open[EMBER_DEEP] = true
	sim.works.restore_workshop(KILN, 3, 0, 0, 0)
	sim.works.great.restore(BEACON, 1)
	for id: StringName in Content.upgrade_ids():
		sim.upgrades.set_rank(id, 1)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var scene: CampScene = main.hud.shop.campsite
	scene.reach = reach
	scene.refresh()
	_frame(main, 0)
	await _frames()
	assert_eq(scene.size.x, 792.0, "setup: the scene 792 wide")
	return main


## [param count] frames of [param main], each drawn.
func _camp_frames(main: Main, count: int) -> void:
	for i: int in count:
		_frame(main, 0)
		await get_tree().process_frame


## A point of [param scene] in UI pixels of the layer: [param at] in its own.
static func _on_scene(scene: CampScene, at: Vector2) -> Vector2:
	return scene.get_global_rect().position + at


## A notch of the wheel at [param at], a point of the UI layer: down when [param down].
func _notch(main: Main, at: Vector2, down: bool = true) -> void:
	var wheel: MouseButton = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	var point: Vector2 = main.ui.ui_to_world(at)
	mouse_move(point)
	mouse_button(point, true, wheel)
	mouse_button(point, false, wheel)


## The left button pressed at [param at], a point of the UI layer, moved by [param by] in eight
## steps, and let go there.
func _drag_by(main: Main, at: Vector2, by: Vector2) -> void:
	mouse_move(main.ui.ui_to_world(at))
	mouse_button(main.ui.ui_to_world(at), true)
	for step: int in range(1, 9):
		mouse_move(main.ui.ui_to_world(at + by * step / 8.0), true)
	mouse_button(main.ui.ui_to_world(at + by), false)


## The rects the backdrop painted last into [param layer].
static func _layer_rects(scene: CampScene, layer: StringName) -> Array[Rect2]:
	var at: int = CampBackdrop.LAYERS.find(layer)
	var last: bool = at + 1 >= scene.painted_from.size()
	var end: int = scene.painted.size() if last else scene.painted_from[at + 1]
	return scene.painted.slice(scene.painted_from[at], end)


## [param rects] each moved [param by] UI pixels across.
static func _moved(rects: Array[Rect2], by: float) -> Array[Rect2]:
	var moved: Array[Rect2] = []
	for rect: Rect2 in rects:
		moved.append(Rect2(rect.position + Vector2(by, 0), rect.size))
	return moved


## The positions of what stands in [param scene] that R2 follows, by name.
static func _camp_places(scene: CampScene) -> Dictionary[String, Vector2]:
	return {
		"figure": scene.figures[0].position,
		"name": scene.names[0].position,
		"figure box": scene.figure_boxes[0].position,
		"thing": scene.things.things[BLADES].position,
		"thing box": scene.things.boxes[BLADES].position,
		"kiln box": scene.kiln.box.position,
		"potter": scene.kiln.keeper.position,
		"Beacon box": scene.beacon.box.position,
	}


# --- R1 ------------------------------------------------------------------------


func test_r1_a_reach() -> void:
	for spot: StringName in CampSpots.SPOTS:
		assert_lt(CampSpots.at(spot), CampSpots.REACH, "the camp reaches past its %s" % spot)
	var main: Main = await _wide_camp(198.0)
	var scene: CampScene = main.hud.shop.campsite
	assert_eq(scene.reach, 198.0, "setup: a reach of half the view")
	assert_eq(scene.pan_room(), 0.0, "198: no room to pan")
	assert_eq(scene.pan_arrows.size(), 2, "two arrows")
	for arrow: UiButton in scene.pan_arrows:
		assert_false(arrow.is_visible_in_tree(), "198: no arrow shows")
	await _camp_frames(main, 2)
	var painted: int = scene.backdrops
	var sky: Vector2 = _on_scene(scene, Vector2(scene.size.x / 2.0 + 60.0, 30.0))
	_drag_by(main, sky, Vector2(-60, 0))
	_notch(main, sky)
	scene.pan_to(50.0)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 0.0, "198: a drag, a notch and pan_to leave the pan at 0")
	assert_eq(scene.backdrops, painted, "198: the backdrop not painted again")
	main.free()
	# Wider: room, held to its range.
	main = await _wide_camp()
	scene = main.hud.shop.campsite
	assert_eq(scene.pan_room(), WIDE_ROOM, "520: room of 322")
	scene.pan_to(-5.0)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 0.0, "pan_to(-5) ends at 0")
	scene.pan_to(999.0)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, WIDE_ROOM, "pan_to(999) ends at 322")
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_everything_stands_by_the_pan() -> void:
	var main: Main = await _wide_camp()
	var scene: CampScene = main.hud.shop.campsite
	assert_not_null(scene.kiln.keeper, "setup: the potter stands")
	assert_true(scene.beacon.box.is_visible_in_tree(), "setup: the Beacon answers")
	var before: Dictionary[String, Vector2] = _camp_places(scene)
	scene.pan_to(100.0)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 100.0, "setup: the pan at 100")
	assert_eq(
		scene.place_of(&"fire").x, floorf(scene.size.x / 2.0) - 200.0, "the fire 200 to the left"
	)
	var after: Dictionary[String, Vector2] = _camp_places(scene)
	for what: String in before:
		var by: float = 0.0 if what == "party line" else -200.0
		assert_eq(after[what], before[what] + Vector2(by, 0), "%s moved %d" % [what, by])
	# A click on the thing's box where it stands now picks it.
	var picked: Array[StringName] = []
	scene.things.thing_picked.connect(func(id: StringName) -> void: picked.append(id))
	var box: Control = scene.things.boxes[BLADES]
	assert_true(scene.get_global_rect().encloses(box.get_global_rect()), "setup: the rack in view")
	_click(main, box)
	assert_eq(picked, [BLADES] as Array[StringName], "the rack picked where it stands")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_a_backdrop_with_depth() -> void:
	var main: Main = await _wide_camp()
	var scene: CampScene = main.hud.shop.campsite
	await _camp_frames(main, 2)
	# The window gives the scene less height than the record was painted at.
	scene.size = RECORD_SIZE
	await _frames()
	assert_eq(scene.size, RECORD_SIZE, "setup: the size the record was painted at")
	assert_as_recorded("the backdrop at rest", "%s|%s" % [scene.painted, scene.painted_colours])
	var layers: Array[StringName] = [
		&"sky", &"stars", &"ridge", &"cliff", &"mouth", &"ground", &"pool"
	]
	var at_rest: Dictionary[StringName, Array] = {}
	for layer: StringName in layers:
		at_rest[layer] = _layer_rects(scene, layer)
		assert_false(at_rest[layer].is_empty(), "setup: the %s painted" % layer)
	scene.pan_to(100.0)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 100.0, "setup: the pan at 100")
	# The sky and the stars stand.
	for layer: StringName in [&"sky", &"stars"]:
		assert_eq(_layer_rects(scene, layer), at_rest[layer], "the %s does not move" % layer)
	# What stands on the ground moves with the pan.
	for layer: StringName in [&"cliff", &"mouth", &"pool"]:
		assert_eq(
			_layer_rects(scene, layer), _moved(at_rest[layer], -200.0), "the %s moved 200" % layer
		)
	var ground: Array[Rect2] = _layer_rects(scene, &"ground")
	assert_eq(ground.size(), at_rest[&"ground"].size(), "the ground as many rects")
	for i: int in ground.size():
		var was: Rect2 = at_rest[&"ground"][i]
		assert_eq(ground[i].position, was.position - Vector2(200, 0), "a ground rect moved 200")
		assert_eq(ground[i].end, was.end, "and still reaches the view's right edge")
	# The ridge at a quarter: each column seen at pan 0 is 50 to the left.
	var shifted: Array[Rect2] = _moved(at_rest[&"ridge"], -50.0)
	var checked: int = 0
	for rect: Rect2 in _layer_rects(scene, &"ridge"):
		if rect.position.x < 0.0 or rect.position.x >= scene.size.x - 50.0:
			continue
		assert_true(shifted.has(rect), "the ridge's %s is 50 to the left" % rect)
		checked += 1
	assert_gt(checked, 150, "setup: the ridge's columns checked")
	# Nothing painted while the pan rests.
	var painted: int = scene.backdrops
	await _camp_frames(main, 30)
	assert_eq(scene.backdrops, painted, "no paint while the pan rests")
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_looking_along_it() -> void:
	var main: Main = await _wide_camp()
	var scene: CampScene = main.hud.shop.campsite
	var picked: Array[int] = []
	scene.hero_picked.connect(func(id: int) -> void: picked.append(id))
	# A drag that began on a figure pans and picks nothing.
	var figure: Vector2 = scene.figure_boxes[0].get_global_rect().get_center()
	_drag_by(main, figure, Vector2(-60, 0))
	await _camp_frames(main, 1)
	assert_eq(scene.pan, 30.0, "a drag of 60 to the left pans 30")
	assert_true(picked.is_empty(), "a drag picks nothing")
	# A click 2 pixels wide picks.
	figure = scene.figure_boxes[0].get_global_rect().get_center()
	_drag_by(main, figure, Vector2(2, 0))
	await _camp_frames(main, 1)
	assert_eq(picked.size(), 1, "a press and release 2 apart picks the figure")
	assert_eq(scene.pan, 30.0, "and pans nothing")
	# A notch of the wheel.
	var sky: Vector2 = _on_scene(scene, Vector2(scene.size.x / 2.0 + 60.0, 30.0))
	_notch(main, sky)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 30.0 + CampPan.NOTCH, "a notch pans by its step")
	_notch(main, sky, false)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 30.0, "a notch up pans back as far")
	# The arrows.
	scene.pan_to(0.0)
	await _camp_frames(main, EASED)
	var left: UiButton = scene.pan_arrows[0]
	var right: UiButton = scene.pan_arrows[1]
	assert_false(left.is_visible_in_tree(), "at 0: no arrow to the left")
	assert_true(right.is_visible_in_tree(), "at 0: an arrow to the right")
	assert_eq(main.hud.shop.tip.text_for(right), "More of the Camp", "its tip")
	assert_gte(right.position.x + right.size.x, scene.size.x - 1.0, "at the right edge")
	_click(main, right)
	await _camp_frames(main, 6)
	assert_between(scene.pan, 1.0, CampPan.ARROW_STEP - 1.0, "halfway, on its way")
	await _camp_frames(main, EASED - 6)
	assert_eq(scene.pan, CampPan.ARROW_STEP, "an arrow press pans by its step")
	scene.pan_to(0.0)
	await _camp_frames(main, EASED)
	_click(main, right)
	await _camp_frames(main, 2)
	_click(main, right)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 2.0 * CampPan.ARROW_STEP, "two presses pan twice as far")
	assert_true(left.is_visible_in_tree(), "past 0: an arrow to the left")
	assert_eq(left.position.x, 0.0, "at the left edge")
	_click(main, right)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, WIDE_ROOM, "it stops at the right end")
	assert_false(right.is_visible_in_tree(), "at the end: no arrow to the right")
	_notch(main, sky)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, WIDE_ROOM, "a notch past the end stays")
	_drag_by(main, sky, Vector2(-100, 0))
	await _camp_frames(main, 1)
	assert_eq(scene.pan, WIDE_ROOM, "a drag past the end stays")
	for i: int in 3:
		_click(main, left)
		await _camp_frames(main, 2)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 0.0, "it stops at the left end")
	assert_false(left.is_visible_in_tree(), "back at 0: no arrow to the left")
	_drag_by(main, sky, Vector2(100, 0))
	await _camp_frames(main, 1)
	assert_eq(scene.pan, 0.0, "a drag past the left end stays")
	# A press whose release went elsewhere: the mouse moving with the button up pans nothing.
	mouse_move(main.ui.ui_to_world(sky))
	mouse_button(main.ui.ui_to_world(sky), true)
	mouse_move(main.ui.ui_to_world(sky - Vector2(60, 0)))
	await _camp_frames(main, 1)
	assert_eq(scene.pan, 0.0, "a hover with the button up pans nothing")
	mouse_move(main.ui.ui_to_world(sky - Vector2(120, 0)), true)
	await _camp_frames(main, 1)
	assert_eq(scene.pan, 0.0, "nor does the press come back")
	assert_true(picked.size() == 1, "nothing else picked")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_shown_on_request() -> void:
	var main: Main = await _wide_camp()
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	var middle: float = floorf(scene.size.x / 2.0)
	# The Trade Post at 187 stands 11 sprite pixels inside the right edge: not wholly in view.
	var spot: StringName = &"thing_trade_post"
	scene.show_spot(spot)
	await _camp_frames(main, EASED)
	assert_eq(scene.place_of(spot).x, middle, "the spot eased to the view's middle")
	assert_eq(scene.pan, 187.0, "the pan at the spot")
	# As near as the range lets.
	scene.show_spot(&"thing_deep_lore")
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 0.0, "a spot left of the range's reach: the pan at 0")
	# The fire, in view: nothing.
	var painted: int = scene.backdrops
	scene.show_spot(&"fire")
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 0.0, "the fire in view: the pan stays")
	assert_eq(scene.backdrops, painted, "nothing eased")
	# A spot 30 inside the right edge is in view.
	scene.pan_to(100.0)
	await _camp_frames(main, EASED)
	scene.show_spot(&"thing_trade_post")
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 100.0, "a spot well in view: the pan stays")
	# A thing clicked is in view where it stands: its tab comes up, and the pan stays.
	shop.set_page(ShopWindow.Page.HEROES)
	await _camp_frames(main, 2)
	_click(main, scene.things.boxes[BLADES])
	await _camp_frames(main, EASED)
	assert_eq(shop.page(), ShopWindow.Page.UPGRADES, "setup: the rack's tab")
	assert_eq(scene.pan, 100.0, "a thing clicked: the pan stays")
	# A tab that builds nothing keeps it (what the others do is spec 416's R6).
	for page: ShopWindow.Page in [ShopWindow.Page.HEROES, ShopWindow.Page.PETS]:
		_click(main, shop.tab_buttons[page])
		await _camp_frames(main, EASED)
		assert_eq(shop.page(), page, "setup: on another tab")
		assert_eq(scene.pan, 100.0, "the pan kept on tab %d" % page)
	# An upgrade asked for is brought into view with its row.
	scene.pan_to(0.0)
	await _camp_frames(main, EASED)
	shop.open_at(&"trade_post")
	await _camp_frames(main, EASED)
	assert_eq(scene.place_of(spot).x, middle, "the Trade Post asked for, in the view's middle")
	# Closing and opening forgets it.
	shop.set_page(ShopWindow.Page.PETS)
	shop.close()
	await _camp_frames(main, 2)
	shop.open()
	await _camp_frames(main, 2)
	assert_eq(scene.pan, 0.0, "opened again at 0")
	middle = floorf(scene.size.x / 2.0)
	assert_eq(scene.place_of(&"fire").x, middle, "the fire in the middle")
	# Reopened while its close still eases out: at 0 too.
	scene.pan_to(100.0)
	await _camp_frames(main, EASED)
	assert_eq(scene.pan, 100.0, "setup: panned again")
	UiWindow.eases = true
	shop.close()
	await _camp_frames(main, 1)
	assert_true(shop.window().is_closing(), "setup: the close eases out")
	assert_true(shop.window().visible, "setup: still shown")
	shop.open()
	await _camp_frames(main, 2)
	UiWindow.eases = false
	assert_eq(scene.pan, 0.0, "reopened mid-close: at 0")
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_cost() -> void:
	var main: Main = await _wide_camp()
	var scene: CampScene = main.hud.shop.campsite
	scene.pan_to(100.0)
	await _camp_frames(main, EASED)
	var nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var painted: int = scene.backdrops
	var placed: int = scene.placings
	var textured: int = scene.things.textured
	for i: int in 60:
		_frame(main, 0)
	await get_tree().process_frame
	assert_eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes, "no node made")
	assert_eq(scene.backdrops, painted, "no backdrop painted")
	assert_eq(scene.placings, placed, "nothing placed again")
	assert_eq(scene.things.textured, textured, "no thing shown again")
	# In motion: one backdrop and one placing a frame it moves, and nothing worded or measured.
	var worded: int = scene.wordings
	var measured: int = scene.kiln.measured + scene.beacon.measured
	scene.pan_to(0.0)
	var moved: int = 0
	for i: int in EASED:
		var was: float = scene.pan
		painted = scene.backdrops
		placed = scene.placings
		_frame(main, 0)
		await get_tree().process_frame
		var moving: int = 1 if scene.pan != was else 0
		moved += moving
		assert_eq(scene.backdrops - painted, moving, "frame %d: a backdrop if it moved" % i)
		assert_eq(scene.placings - placed, moving, "frame %d: placed if it moved" % i)
	assert_gt(moved, 6, "setup: the pan moved over most frames")
	assert_eq(scene.pan, 0.0, "setup: arrived")
	assert_eq(scene.wordings, worded, "a pan words no name")
	assert_eq(scene.kiln.measured + scene.beacon.measured, measured, "and copies no image")
	assert_eq(scene.things.textured, textured, "nor shows a thing again")
	main.free()
