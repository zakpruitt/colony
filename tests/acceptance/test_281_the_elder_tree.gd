extends CampFixture
## Acceptance tests for specs/281-the-elder-tree/spec.md, one per requirement.

const TREE: StringName = &"elder_tree"
const PRICES: Array[int] = [12, 30, 80, 200]


## A game with every area open, the apothecary at [param level], the tree at [param stage] and
## [param tonics] in store.
func _with_tree(stage: int, tonics: int = 0, level: int = 1, room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	if level > 0:
		sim.works.restore_workshop(&"apothecary", level, 0, 0, 0)
	sim.works.great.restore(TREE, stage)
	sim.works.restore_material(&"tonic", tonics)
	return main


func _see_tree(main: Main) -> CampTree:
	main.ui.windows.open_window(ShopWindow.ID)
	for i: int in 3:
		_frame(main, 0)
		await _frames()
	return main.hud.shop.campsite.tree


func test_r1_the_tree_is_data() -> void:
	var def: GreatWorkDef = Content.great_work(TREE)
	assert_eq(def.display_name, "The Elder Tree")
	assert_eq(def.material, &"tonic")
	assert_eq(def.stage_prices, PRICES)
	assert_eq(def.stage_names, ["Seedling", "Young tree", "Full crown", "In blossom"])
	assert_eq(Array(def.validate()), [])
	var sim := Simulation.new(7)
	sim.works.restore_workshop(&"apothecary", 1, 0, 0, 0)
	sim.works.restore_material(&"tonic", 11)
	assert_false(sim.works.can_raise(TREE), "one tonic short")
	for stage: int in PRICES.size():
		sim.works.restore_material(&"tonic", PRICES[stage] + 1)
		sim.works.raise(TREE)
		sim.step()
		assert_eq(sim.works.stage(TREE), stage + 1)
		assert_eq(sim.works.material(&"tonic"), 1, "paid from the store")
	assert_false(sim.works.can_raise(TREE), "no fifth")
	var data: Dictionary = JSON.parse_string(JSON.stringify(sim.to_save()))
	assert_eq(Array(Simulation.save_problems(data)), [])
	assert_eq(Simulation.from_save(data).works.stage(TREE), 4, "saved")


func test_r2_the_trader_knows() -> void:
	var tonics: int = 0
	for seed_value: int in range(1, 25):
		var sim := Simulation.new(seed_value)
		for area: StringName in Content.area_ids():
			sim.expedition.travel.open[area] = true
		for id: StringName in Content.workshop_ids():
			sim.works.restore_workshop(id, 1, 0, 0, 0)
		sim.works.great.restore(TREE, 4)
		sim.trader.restore(
			false, 1, [&"", &"", &""] as Array[StringName], [false, false, false] as Array[bool]
		)
		sim.trader.apply(1)
		assert_true(sim.trader.is_here(), "setup: he came")
		for place: int in Trader.PLACES:
			tonics += int(Content.trade(sim.trader.offer_at(place)).gives == &"tonic")
	assert_gt(tonics, 0, "tonics are still poured, so still offered")


func test_r3_at_the_camp() -> void:
	var main: Main = _with_tree(0, 0, 0)
	var tree: CampTree = await _see_tree(main)
	assert_false(tree.is_visible_in_tree(), "no apothecary, nothing")
	main.free()
	var sheet: PixelSheet = PixelSheet.load_sheet(CampGreatWork.SHEETS[TREE])
	var tall: float = 0.0
	for stage: int in 5:
		main = _with_tree(stage, 15)
		tree = await _see_tree(main)
		assert_true(tree.body.is_visible_in_tree())
		var part: StringName = &"plot" if stage == 0 else StringName("stage_%d" % stage)
		assert_eq(tree.body.texture, sheet.part(part), "its look")
		assert_gt(tree.box.size.y, tall, "stage %d is taller than the last" % stage)
		tall = tree.box.size.y
		assert_eq(tree.life.visible, stage >= 3, "fireflies from the third")
		var scene: CampScene = main.hud.shop.campsite
		assert_eq(scene.bars.bars[TREE].visible, stage < 4, "a bar while there is a next")
		if stage == 1:
			assert_eq(scene.bars.words[TREE].text, "15 / 30")
			assert_almost_eq(scene.bars.bars[TREE].fraction, 0.5, 0.02)
			scene.pan_to(CampSpots.at(TREE))
			for i: int in PAN_FRAMES:
				_frame(main, 0)
			assert_eq(
				_camp_tip(main, tree.box),
				PackedStringArray(
					["The Elder Tree", "Stage 1 of 4: Seedling. Next: Young tree for 30 tonics."]
				)
			)
			tree.picked.emit()
			assert_eq(main.hud.shop.page(), ShopWindow.Page.WORKS)
			assert_eq(main.hud.shop.works.chosen(), TREE, "a click opens its panel")
			_check_raised(main, tree)
		main.free()
	for index: int in CampTree.PETALS:
		for time: float in [0.0, 1.7, 40.0]:
			assert_between(CampTree.petal_at(index, time).y, -CampTree.CROWN_FOOT, 0.0)
			assert_lt(CampTree.fly_at(index, time).y, 0.0, "over the ground")


## Raises [param main]'s tree while the Camp is open: it swells and its stage is announced.
func _check_raised(main: Main, tree: CampTree) -> void:
	main.simulation.works.restore_material(&"tonic", 30)
	main.simulation.works.raise(TREE)
	assert_false(main.hud.shop.moment.holds("Young tree"))
	_frame(main, 1)
	assert_eq(main.simulation.works.stage(TREE), 2, "setup: raised")
	_frame(main, 0, 0.1)
	assert_gt(tree._holder.scale.x, float(CampScene.SCALE), "it swells")
	assert_true(main.hud.shop.moment.holds("Young tree"), "and a banner names the stage")


func test_r3_nothing_is_written_over_what_stands() -> void:
	var main: Main = _with_tree(4, 0, 1, ROOM_SMALL)
	var tree: CampTree = await _see_tree(main)
	var scene: CampScene = main.hud.shop.campsite
	assert_true(scene.party_line.visible, "said as the Camp opens")
	scene.pan_to(CampSpots.at(TREE))
	_frame(main, 0)
	await _frames()
	assert_gt(scene.pan, 0.0, "setup: slid along")
	assert_false(scene.party_line.visible, "not over the Beacon's lamp")
	assert_false(scene.rank_plate.get_rect().intersects(tree.box.get_rect()), "nor the rank")
	scene.look_from_start()
	_frame(main, 0)
	assert_true(scene.party_line.visible, "back at the start")


func test_r4_on_the_works_tab() -> void:
	var main: Main = _with_tree(0, 0, 0)
	assert_false(main.hud.shop.works.works_offered().has(TREE), "not before the apothecary")
	main.free()
	main = _with_tree(1, 29)
	await _see_tree(main)
	var shop: ShopWindow = main.hud.shop
	shop.show_work(TREE)
	_frame(main, 0)
	var panel: GreatWorkPanel = shop.works.great_work_panel(TREE)
	assert_true(panel.is_visible_in_tree())
	assert_eq(panel.stage_rows.size(), 4)
	assert_eq(panel._pictures.size(), 4, "a picture a stage")
	assert_true(panel.stage_buttons[1].disabled, "a tonic short")
	assert_eq(panel.line.text, "Have 29 of 30 tonics. 1 more batch.")
	assert_false(shop.works.tag_of(TREE).visible, "nothing waits")
	main.free()
	# Raised with the next stage's price left over: the next waits at once.
	main = _with_tree(0, 42)
	shop = main.hud.shop
	main.simulation.works.raise(TREE)
	_frame(main, 1)
	assert_eq(main.simulation.works.material(&"tonic"), 30, "setup: the next can be paid")
	assert_true(shop._payable.has(TREE))
	var badge: int = shop.badge()
	main.simulation.works.raise(TREE)
	_frame(main, 1)
	assert_eq(shop.badge(), badge - 2, "it counted on the Camp button, as the draught did")
	main.simulation.works.restore_material(&"tonic", 80)
	main.simulation.works.raise(TREE)
	main.simulation.works.restore_material(&"tonic", 280)
	_frame(main, 1)
	await _see_tree(main)
	shop.show_work(TREE)
	_frame(main, 0)
	assert_eq(shop.works.great_work_panel(TREE).stage_buttons[3].look(), &"offers")
	assert_true(shop.works.tag_of(TREE).visible, "it waits")


func test_r5_in_the_labyrinth() -> void:
	var main: Main = _with_tree(0, 12)
	var drift: TreeDrift = main.world.ambience.drift
	drift._read()
	assert_false(drift.visible, "none raised, none in the air")
	main.simulation.works.raise(TREE)
	_frame(main, 1)
	assert_eq(drift.count(), 1, "heard as it is raised")
	assert_true(drift.visible)
	assert_eq(TreeDrift.COUNTS, [0, 1, 3, 6, 14])
	assert_lt(drift.z_index, Ambience.DARKNESS_Z, "under the darkness")
	var leaf: Color = drift._colour
	main.simulation.works.great.restore(TREE, 4)
	drift._read()
	assert_eq(drift.count(), 14)
	assert_ne(drift._colour, leaf, "petals, not leaves")
	var about := Vector2(500, 200)
	for index: int in 14:
		for time: float in [0.0, 3.3, 900.0]:
			var at: Vector2 = TreeDrift.place_of(index, time, about)
			assert_between(at.x, about.x - TreeDrift.HALF_WIDE, about.x + TreeDrift.HALF_WIDE)
			assert_between(at.y, about.y - TreeDrift.HIGH, about.y + TreeDrift.TALL)
	# One step of the party leaves them where they were in the world, but for those it wraps.
	var stayed: int = 0
	for index: int in 14:
		var before: Vector2 = TreeDrift.place_of(index, 5.0, about)
		var after: Vector2 = TreeDrift.place_of(index, 5.0, about + Vector2(4, 0))
		stayed += int(absf(before.x - after.x) < 0.01)
	assert_gte(stayed, 12, "the party walks past them")


func test_r6_still_frames_cost_nothing() -> void:
	var main: Main = _with_tree(4)
	var tree: CampTree = await _see_tree(main)
	var shop: ShopWindow = main.hud.shop
	var drift: TreeDrift = main.world.ambience.drift
	drift._read()
	var shown: int = tree.shown
	var measured: int = tree.measured
	var changes: int = WindowText.changes
	var nodes: int = main.get_tree().get_node_count()
	for i: int in 20:
		_frame(main, 0)
	assert_eq(tree.shown, shown)
	assert_eq(tree.measured, measured)
	assert_eq(WindowText.changes, changes, "no word is set")
	assert_eq(main.get_tree().get_node_count(), nodes, "no node is made")
	assert_eq(drift.get_child_count(), 0)
	shop.close()
	_frame(main, 0)
	var advances: int = tree.advances
	for i: int in 10:
		_frame(main, 0)
	assert_eq(tree.advances, advances, "a closed Camp moves nothing")
