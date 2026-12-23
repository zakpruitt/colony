extends CampFixture
## Spec 289: what burns in the camp lights it, and what stands there catches the light.

const KILN: StringName = &"kiln"
const TRADER: StringName = &"trader"
const BEACON: StringName = &"beacon"


static func _spots_lit(scene: CampScene) -> Array[StringName]:
	var spots: Array[StringName] = []
	for light: CampLight.Light in scene.light.lights:
		spots.append(light.spot)
	return spots


func test_r1_what_burns_gives_light() -> void:
	var main: Main = _both_built(0, 0)
	var sim: Simulation = main.simulation
	var scene: CampScene = await _opened_camp(main)
	assert_eq(_spots_lit(scene), [&"fire", &"mouth"] as Array[StringName], "nothing at work")
	sim.works.restore_workshop(KILN, 1, 1, BATCH_LONG, 0)
	sim.works.great.restore(BEACON, 4)
	sim.works.great.restore(&"elder_tree", 3)
	sim.trader.restore(
		true, BATCH_LONG, Content.trade_ids().slice(0, 3), [false, false, false] as Array[bool]
	)
	await _play_still(main)
	var lit: Array[StringName] = _spots_lit(scene)
	for spot: StringName in [KILN, BEACON, &"elder_tree", TRADER]:
		assert_true(lit.has(spot), "%s gives light" % spot)
	assert_false(lit.has(&"apothecary"), "idle: dark")
	assert_lt(scene.light.get_index(), scene.things.get_index(), "behind all that stands there")
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	await _play_still(main)
	assert_false(_spots_lit(scene).has(KILN), "its batch done, its light is out")
	# A flame flickers, a lamp stands.
	for i: int in scene.light.lights.size():
		var strengths: Dictionary[float, bool] = {}
		for beat: int in 12:
			strengths[scene.light.strength_at(i, beat)] = true
			assert_between(
				scene.light.strength_at(i, beat),
				scene.light.lights[i].strength * (1.0 - CampLight.LOSS),
				scene.light.lights[i].strength
			)
		assert_eq(strengths.size() > 1, scene.light.lights[i].flame, "light %d" % i)


func test_r2_black_shapes_catch_it() -> void:
	var main: Main = _both_built(0, 0)
	var scene: CampScene = await _opened_camp(main)
	var worn: Array[Sprite2D] = [scene.board.body]
	worn.append_array(scene.tents)
	worn.append_array(scene.bedrolls)
	worn.append_array(scene.things.things.values())
	for workshop: CampWorkshop in scene.workshop_list:
		worn.append(workshop.body)
		assert_ne(workshop.door.material, scene.light.rim, "a fire is not lit by a fire")
	for work: CampGreatWork in scene.great_works:
		worn.append(work.body)
	for holder: Node2D in scene.trophies.holders:
		worn.append(holder.get_child(0) as Sprite2D)
	for sprite: Sprite2D in worn:
		assert_eq(sprite.material, scene.light.rim, "%s" % sprite.get_path())
	# The rim is placed on the canvas, so it follows the window.
	main.hud.shop.position += Vector2(10, 6)
	_frame(main, 0)
	var origin: Vector2 = scene.light.rim.get_shader_parameter(&"origin")
	assert_eq(origin, scene.global_position)


func test_r3_the_beam_turns() -> void:
	var main: Main = _both_built(0, 0)
	main.simulation.works.great.restore(BEACON, 3)
	var scene: CampScene = await _opened_camp(main)
	assert_eq(scene.beacon.beam_turn(), 0.0, "no lamp, no beam")
	main.simulation.works.great.restore(BEACON, 4)
	var least: float = 0.0
	var most: float = 0.0
	for i: int in 240:
		_frame(main, 0)
		least = minf(least, scene.beacon.beam_turn())
		most = maxf(most, scene.beacon.beam_turn())
	assert_lt(least, -0.95, "it reaches to the left")
	assert_gt(most, 0.95, "and to the right")
	assert_eq(CampBeacon.lamp_at(1), null, "a footing gives no light")


func test_r4_a_darker_sky() -> void:
	var before: float = UiColours.colour(&"old_crypt_5").get_luminance()
	for i: int in range(1, CampBackdrop.SKY.size()):
		assert_lt(UiColours.colour(CampBackdrop.SKY[i]).get_luminance(), before)
	assert_eq(CampBackdrop.SKY.size(), CampBackdrop.SKY_RISE.size())


func test_r5_the_works_pictures_are_lit() -> void:
	var main: Main = _both_built(0, 0)
	var shop: ShopWindow = main.hud.shop
	main.ui.windows.open_window(ShopWindow.ID)
	var levels: Dictionary[StringName, int] = {KILN: 4, BEACON: 4}
	for work: StringName in levels:
		shop.show_work(work)
		await _play_still(main)
		var pictures: Array[WorkPicture] = []
		for node: Node in shop.find_children("*", "Control", true, false):
			if node is WorkPicture and (node as WorkPicture).is_visible_in_tree():
				pictures.append(node as WorkPicture)
		assert_eq(pictures.size(), levels[work], "a picture for each step of the %s" % work)
		for picture: WorkPicture in pictures:
			var rim: ShaderMaterial = picture.material as ShaderMaterial
			assert_eq(rim.shader.resource_path, String(CampLight.RIM))
			var alone: bool = rim.get_shader_parameter(&"alone")
			assert_true(alone)
		var last: ShaderMaterial = pictures[-1].material as ShaderMaterial
		var count: int = last.get_shader_parameter(&"count")
		assert_eq(count, 1, "its light")


func test_r6_a_still_camp_costs_little() -> void:
	var main: Main = _both_built(0, 0)
	var scene: CampScene = await _opened_camp(main)
	await _play_still(main)
	var told: int = scene.light.told
	var painted: int = scene.backdrops
	for i: int in 60:
		_frame(main, 0)
	await _frames()
	assert_between(scene.light.told - told, 4, 8, "a second of flicker")
	assert_eq(scene.backdrops, painted)
	main.hud.shop.close()
	_frame(main, 0)
	told = scene.light.told
	for i: int in 60:
		_frame(main, 0)
	assert_eq(scene.light.told, told, "closed: nothing told")
