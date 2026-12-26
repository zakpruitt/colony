extends CampFixture
## Acceptance tests for specs/379-game-pieces-said-once/spec.md. What the class drawers, the
## monsters, the Camp and the panels show is what they showed, held by their own tests; these hold
## what a new one is made with.

const FRAME: float = 0.1
## A hero's sheet with a ribbon and sparks of its own.
const SHEET: String = "res://assets/sprites/heroes/witch_doctor.png"


## A piece of the camp's scene that is a box at the fire, and counts what the scene asks of it.
class Stall:
	extends CampPiece
	const ABOUT: Rect2 = Rect2(-20.0, -30.0, 40.0, 30.0)
	var box: Control
	var asked: Dictionary[StringName, int] = {}
	var picks: int = 0

	func _init(node_name: String) -> void:
		super()
		name = node_name

	func setup(simulation: Simulation, scene: CampScene) -> void:
		super(simulation, scene)
		box = _box(name + "Box", func() -> void: picks += 1)

	func times(hook: StringName) -> int:
		return asked.get(hook, 0)

	func add_tips(tips: UiTip) -> void:
		_note(&"add_tips")
		tips.attach(box, String(name))

	func opened() -> void:
		_note(&"opened")

	func refresh() -> void:
		_note(&"refresh")

	func advance(_delta: float) -> void:
		_note(&"advance")

	func place() -> void:
		_note(&"place")
		_cover(box, _scene.place_of(&"fire"), ABOUT)

	func stop() -> void:
		_note(&"stop")

	func _note(hook: StringName) -> void:
		asked[hook] = times(hook) + 1


## The camp's scene on its own, as the window makes it, with [param stalls] stood in it: on a layer
## over GUT's own, whose panel would take the mouse.
func _scene_with(stalls: Array[Stall]) -> CampScene:
	var layer := CanvasLayer.new()
	layer.layer = 1000
	add_child_autofree(layer)
	var scene := CampScene.new()
	layer.add_child(scene)
	scene.setup(Simulation.new(7), null)
	for stall: Stall in stalls:
		scene._stand(stall)
	scene.size = Vector2(704, 200)
	scene.refresh()
	return scene


func test_r1_a_new_piece_of_the_camp_is_a_class_and_a_line() -> void:
	var stall := Stall.new("Stall")
	var scene: CampScene = _scene_with([stall])
	assert_eq(scene.pieces[-1], stall, "it is a piece like the rest")
	assert_eq(stall.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it takes no click")
	assert_gt(stall.times(&"place"), 0, "placed as the scene takes its size")
	assert_eq(stall.box.position, scene.place_of(&"fire") + Stall.ABOUT.position)

	stall.asked.clear()
	scene.look_from_start()
	scene.refresh()
	scene.advance(FRAME)
	assert_eq(
		stall.asked,
		{&"opened": 1, &"refresh": 1, &"advance": 1} as Dictionary[StringName, int],
		"the scene opens it, shows it and moves it, and places it only when something moved"
	)

	stall.asked.clear()
	scene.reach = 2000.0
	scene.refresh()
	scene.pan_to(40.0)
	for i: int in PAN_FRAMES:
		scene.advance(FRAME)
	assert_gt(scene.pan, 0.0, "the camp was looked along")
	assert_gt(stall.times(&"place"), 0, "it moves with the pan")
	assert_eq(stall.box.position, scene.place_of(&"fire") + Stall.ABOUT.position)

	stall.asked.clear()
	scene.visible = false
	assert_eq(stall.times(&"stop"), 1, "hidden, it ends what lasts a moment")


func test_r1_a_click_on_its_box_is_heard_by_the_pan_first() -> void:
	var stall := Stall.new("Stall")
	var scene: CampScene = _scene_with([stall])
	scene.reach = 0.0
	scene.refresh()
	assert_eq(scene.pan_room(), 0.0, "the whole camp in view")
	await _frames()
	mouse_button(stall.box.get_global_rect().get_center(), true)
	assert_eq(stall.picks, 1, "with nowhere to pan a press picks at once")
	mouse_button(stall.box.get_global_rect().get_center(), false)
	scene.reach = 2000.0
	scene.refresh()
	mouse_button(stall.box.get_global_rect().get_center(), true)
	assert_eq(stall.picks, 1, "with room to pan a press may begin a drag")
	mouse_button(stall.box.get_global_rect().get_center(), false)
	assert_eq(stall.picks, 2, "and picks as it is let go where it was")


func test_r1_the_piece_in_front_answers_the_mouse() -> void:
	var behind := Stall.new("Behind")
	var before := Stall.new("Before")
	var scene: CampScene = _scene_with([behind, before])
	var tip := UiTip.new()
	add_child_autofree(tip)
	scene.add_tips(tip)
	assert_eq(behind.times(&"add_tips"), 1, "each gives its tip once")
	assert_eq(before.times(&"add_tips"), 1)
	tip.point_at(before.box.get_global_rect().get_center())
	assert_eq(tip.hovered(), before.box, "where two boxes are, the one drawn in front")


func test_r4_a_figure_in_a_window_takes_its_order_and_no_time() -> void:
	assert_null(
		WindowFigure.create("res://assets/sprites/heroes/nobody.png"), "no sheet, no figure"
	)
	var figure: CharacterSprite = WindowFigure.create(SHEET)
	add_child_autofree(figure)
	WindowFigure.scale_to(figure, 3.0)
	assert_eq(figure.scale, Vector2(3.0, 3.0))
	assert_eq(figure.process_mode, Node.PROCESS_MODE_DISABLED, "nothing moves it but its window")
	assert_true(figure.get_child(0) is HeroCloth, "its ribbon is drawn first, behind it")
	for item: CanvasItem in [figure, figure.get_child(0)]:
		assert_eq(item.z_index, 0)
		assert_true(item.z_as_relative, "%s is in its window's order" % item.name)
	var kinds: Array[String] = []
	for extra: Node in WindowFigure.extras_of(figure):
		kinds.append((extra.get_script() as Script).get_global_name())
	kinds.sort()
	assert_eq(
		kinds, ["HeroCloth", "HeroLife", "HeroSparks"] as Array[String], "all that hangs on it"
	)
