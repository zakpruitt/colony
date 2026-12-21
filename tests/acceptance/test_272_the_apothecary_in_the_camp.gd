extends CampFixture
## Acceptance tests for specs/272-the-apothecary-in-the-camp/spec.md, one per requirement.
##
## Each runs the main scene with its processing off, laid out for a chosen room, gives a
## workshop the state it wants by hand (as a save would), opens the Camp, looks along it to the
## workshop and plays it a frame at a time.

const APOTHECARY: StringName = &"apothecary"
const KILN: StringName = &"kiln"
const OLD_CRYPT: StringName = &"old_crypt"
const EMBER_DEEP: StringName = &"ember_deep"
const HERBALIST: StringName = &"res://assets/sprites/keepers/herbalist.png"
const POTTER: StringName = &"res://assets/sprites/keepers/potter.png"
const RICH: int = 1_000_000_000
## Ticks a brewing batch has left that no test plays through.
const LONG: int = 1_000_000
## Ticks of a batch with 48 real minutes and 40 seconds left: "0:48".
const LEFT_048: int = roundi((48 * 60 + 40) * GamePace.TICKS_A_SECOND)
## Half the room kept for the apothecary, in sprite pixels.
const HALF: float = 28.0
const BUBBLES: Array[StringName] = [&"bubbles_0", &"bubbles_1", &"bubbles_2", &"bubbles_3"]
const MARKS: Array[StringName] = [&"stains", &"sign", &"gilt"]
const HOUR_FRAMES: int = 60
const HOUR_TICKS: int = 36_000

# --- Helpers -------------------------------------------------------------------


func _shop_of(main: Main) -> CampWorkshop:
	return main.hud.shop.campsite.workshops.get(APOTHECARY, null)


## The main scene in [param room], the apothecary at [param level] holding [param held] batches
## (the one brewing with [param left] ticks to go) and having brewed [param brewed], the Camp
## open, drawn and looking at the apothecary.
func _apothecary_in_view(
	room: Vector2i, level: int, held: int = 0, brewed: int = 0, left: int = LONG
) -> Main:
	return await _workshop_camp(room, APOTHECARY, level, held, brewed, left, true)


## The button of [param work] in the Works tab's row.
static func _work_button(tab: WorksTab, work: StringName) -> UiButton:
	for button: UiButton in tab.work_buttons:
		if button.name == "%sWork" % String(work).to_pascal_case():
			return button
	return null


# --- R1 ------------------------------------------------------------------------


func test_r1_one_class_for_a_workshop() -> void:
	var main: Main = await _workshop_camp(ROOM_SMALL, KILN, 3, 1)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	assert_true(scene.workshops.has(KILN), "the kiln is a workshop of the scene")
	assert_true(scene.workshops.has(APOTHECARY), "and so is the apothecary")
	var kiln: CampWorkshop = scene.workshops.get(KILN, null)
	assert_not_null(kiln, "the kiln is a CampWorkshop")
	if kiln == null:
		main.free()
		return
	assert_same(scene.kiln, kiln, "the scene's kiln is its workshop kiln")
	var sheet: PixelSheet = PixelSheet.load_sheet(String(CampKiln.SHEET))
	assert_eq(kiln.body.texture, sheet.part(&"kiln_3"), "the kiln's look")
	assert_true(kiln.door.is_visible_in_tree(), "its lit door")
	assert_true(kiln.smoke.is_visible_in_tree(), "its smoke")
	assert_eq(kiln.finish.size(), 3, "its finish")
	assert_not_null(kiln.keeper, "its keeper")
	var weapon: Sprite2D = sprite_part(kiln.keeper, &"weapon")
	assert_eq(weapon.texture, PixelSheet.load_sheet(String(POTTER)).part(&"weapon"), "the potter")
	await _frames()
	var state: String = WorkshopPanel.state_text(
		Content.workshop(KILN), sim.works.held(KILN), sim.works.ticks_left(KILN)
	)
	assert_eq(
		_camp_tip(main, kiln.box), PackedStringArray(["Kiln, Potter", state]), "the kiln's tip"
	)
	assert_eq(
		_camp_tip(main, kiln.keeper_box),
		PackedStringArray(["The potter", "Keeps the kiln: a batch takes 1:30"]),
		"the potter's tip"
	)
	for box: Control in [kiln.box, kiln.keeper_box]:
		shop.set_page(ShopWindow.Page.UPGRADES)
		_frame(main, 0)
		_click(main, box)
		assert_eq(shop.page(), ShopWindow.Page.WORKS, "%s: the Works tab" % box.name)
		assert_eq(shop.works.chosen(), KILN, "%s: on the kiln" % box.name)
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_apothecarys_four_looks() -> void:
	assert_gte(CampSpots.REACH, 350, "the camp reaches 350 or more")
	assert_eq(CampSpots.at(APOTHECARY), 300, "the apothecary stands 300 right of the fire")
	var sheet: PixelSheet = _workshop_sheet(APOTHECARY)
	assert_not_null(sheet, "the sheet is baked")
	if sheet == null:
		return
	assert_eq(
		sheet.size, Vector2i(56, 44), "a canvas as wide as its room, no taller than the least"
	)
	assert_eq(sheet.pivot, Vector2i(28, 43), "pivoted at its bottom middle")
	var parts: Array[StringName] = [
		&"apothecary_1", &"apothecary_2", &"apothecary_3", &"apothecary_4", &"glow"
	]
	parts.append_array(BUBBLES)
	parts.append_array(MARKS)
	for part: StringName in parts:
		assert_true(sheet.has_part(part), "the sheet has %s" % part)
	# Nothing stands while it is not built.
	var main: Main = await _apothecary_in_view(ROOM_SMALL, 0)
	var shop: CampWorkshop = _shop_of(main)
	assert_not_null(shop, "the scene has its apothecary")
	if shop == null:
		main.free()
		return
	assert_false(shop.body.is_visible_in_tree(), "not built: nothing stands")
	assert_null(shop.keeper, "not built: no keeper")
	main.free()
	# Each look plainly more than the last.
	var counts: Array[int] = []
	for look: int in [1, 2, 3, 4]:
		var bits := BitMap.new()
		bits.create_from_image_alpha(sheet.part(StringName("apothecary_%d" % look)).get_image())
		counts.append(bits.get_true_bit_count())
	for i: int in [1, 2, 3]:
		assert_gt(counts[i], counts[i - 1] + 30, "look %d plainly more than %d" % [i + 1, i])
	# The cauldron's mouth at one place in all four: every glowing pixel over the look's own.
	var lit: Image = sheet.part(&"glow").get_image()
	for look: int in [1, 2, 3, 4]:
		var drawn: Image = sheet.part(StringName("apothecary_%d" % look)).get_image()
		var over: bool = true
		for y: int in lit.get_height():
			for x: int in lit.get_width():
				if lit.get_pixel(x, y).a > 0.0 and drawn.get_pixel(x, y).a == 0.0:
					over = false
		assert_true(over, "look %d has its cauldron under the glow" % look)
	# And the cauldron under it the same in all four, row for row.
	var mouth: Rect2i = lit.get_used_rect()
	var first: PackedByteArray = (
		sheet.part(&"apothecary_1").get_image().get_region(mouth).get_data()
	)
	for look: int in [2, 3, 4]:
		var drawn: Image = sheet.part(StringName("apothecary_%d" % look)).get_image()
		assert_eq(
			drawn.get_region(mouth).get_data(), first, "look %d's cauldron as look 1's" % look
		)
	# The part of each level, inside its room in both rooms, bubbles and all.
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		for level: int in [1, 2, 3, 4]:
			main = await _apothecary_in_view(room, level, 1)
			shop = _shop_of(main)
			var scene: CampScene = main.hud.shop.campsite
			var what: String = "%s level %d" % [room, level]
			assert_true(shop.body.is_visible_in_tree(), "%s: it stands" % what)
			assert_eq(shop.body.texture, sheet.part(StringName("apothecary_%d" % level)), what)
			var at: Vector2 = scene.place_of(APOTHECARY)
			var half: float = HALF * CampScene.SCALE
			var least_top: float = at.y - (CampScene.LEAST_TALL - CampScene.GROUND_RISE)
			for sprite: Sprite2D in [shop.body, shop.door, shop.smoke]:
				var named: String = "%s: %s" % [what, sprite.name]
				assert_true(sprite.is_visible_in_tree(), "%s shows" % named)
				var rect: Rect2 = _inked_rect(sprite, scene)
				assert_gte(rect.position.x, at.x - half, "%s in its room" % named)
				assert_lte(rect.end.x, at.x + half, "%s in its room" % named)
				assert_lte(rect.end.y, at.y + CampScene.SCALE + 0.01, "%s on the ground" % named)
				assert_gte(rect.position.y, least_top, "%s under the least height" % named)
			var body: Rect2 = _inked_rect(shop.body, scene)
			assert_almost_eq(body.end.y, at.y + CampScene.SCALE, 0.01, "%s: stands" % what)
			assert_eq(shop.box.get_rect(), body, "%s: its box over its look" % what)
			main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_brewing_is_seen() -> void:
	var sheet: PixelSheet = _workshop_sheet(APOTHECARY)
	var main: Main = await _apothecary_in_view(ROOM_SMALL, 2, 0)
	var sim: Simulation = main.simulation
	var shop: CampWorkshop = _shop_of(main)
	assert_true(sim.works.idle(APOTHECARY), "setup: idle")
	assert_false(shop.door.is_visible_in_tree(), "idle: the cauldron is dark")
	assert_false(shop.smoke.is_visible_in_tree(), "idle: no bubbles")
	var still: Texture2D = shop.smoke.texture
	for i: int in 30:
		_frame(main, 0)
	assert_eq(shop.smoke.texture, still, "idle: still")
	# A batch queued: on the next refresh the cauldron glows and bubbles rise.
	sim.works.restore_workshop(APOTHECARY, 2, 1, LONG, 0)
	_frame(main, 0)
	assert_true(shop.door.is_visible_in_tree(), "brewing: the cauldron glows")
	assert_eq(shop.door.texture, sheet.part(&"glow"), "the glow")
	assert_true(shop.smoke.is_visible_in_tree(), "brewing: bubbles")
	var frames: Array[Texture2D] = []
	for part: StringName in BUBBLES:
		frames.append(sheet.part(part))
	assert_true(shop.smoke.texture in frames, "a frame of the bubbles")
	var seen: Dictionary[Texture2D, int] = {}
	var changes: int = 0
	var last: Texture2D = shop.smoke.texture
	for i: int in 60:
		_frame(main, 0)
		seen[shop.smoke.texture] = 1
		if shop.smoke.texture != last:
			changes += 1
			last = shop.smoke.texture
	assert_eq(seen.size(), 4, "four frames in a second")
	assert_between(changes, 3, 5, "about four changes a second")
	# The bubbles are the green's.
	var green: Array[Color] = [
		Deepglow.colour(&"mossy_hollow_light"),
		Deepglow.colour(&"mossy_hollow_light_hot"),
		Deepglow.colour(&"mossy_hollow_light_dim"),
	]
	for part: StringName in BUBBLES:
		var image: Image = sheet.part(part).get_image()
		for y: int in image.get_height():
			for x: int in image.get_width():
				var colour: Color = image.get_pixel(x, y)
				if colour.a > 0.0 and not colour in green:
					fail_test("%s at %d,%d is %s, not the green" % [part, x, y, colour])
					return
	# A batch done, heard fresh: a larger burst, then gone.
	sim.works.restore_workshop(APOTHECARY, 2, 1, 1, 0)
	_frame(main, 0)
	assert_false(shop.puff.visible, "setup: no puff")
	_frame(main, 1)
	assert_eq(sim.works.fired(APOTHECARY), 1, "setup: a batch brewed")
	assert_true(shop.puff.visible, "a burst")
	assert_gt(shop.puff.scale.x, shop.smoke.scale.x, "larger than the bubbles")
	var scene: CampScene = main.hud.shop.campsite
	var least_top: float = (
		scene.place_of(APOTHECARY).y - (CampScene.LEAST_TALL - CampScene.GROUND_RISE)
	)
	for i: int in 120:
		if shop.puff.visible:
			var top: float = _inked_rect(shop.puff, scene).position.y
			assert_gte(top, least_top, "under the least height")
		_frame(main, 0)
	assert_false(shop.puff.visible, "and gone")
	# Idle again: dark.
	assert_false(shop.door.is_visible_in_tree(), "idle again: dark")
	assert_false(shop.smoke.is_visible_in_tree(), "idle again: no bubbles")
	main.free()
	# The marks of long use.
	var cases: Dictionary[int, int] = {24: 0, 25: 1, 100: 2, 400: 3}
	for brewed: int in cases:
		for level: int in [1, 4]:
			main = await _apothecary_in_view(ROOM_SMALL, level, 0, brewed)
			shop = _shop_of(main)
			assert_eq(main.simulation.works.finish(APOTHECARY), cases[brewed], "setup: finish")
			assert_eq(shop.finish.size(), 3, "three marks")
			for i: int in shop.finish.size():
				assert_eq(shop.finish[i].texture, sheet.part(MARKS[i]), "%s's part" % MARKS[i])
				assert_eq(
					shop.finish[i].is_visible_in_tree(),
					i < cases[brewed],
					"%d brewed, level %d: %s shown" % [brewed, level, MARKS[i]]
				)
			main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_the_herbalist() -> void:
	var main: Main = await _apothecary_in_view(ROOM_SMALL, 2, 1)
	assert_null(_shop_of(main).keeper, "level 2: no herbalist")
	main.free()
	main = await _apothecary_in_view(ROOM_SMALL, 3, 1)
	var shop: CampWorkshop = _shop_of(main)
	var keeper: CharacterSprite = shop.keeper
	assert_not_null(keeper, "level 3: the herbalist")
	if keeper == null:
		main.free()
		return
	assert_true(keeper.is_visible_in_tree(), "she stands")
	var herbalist: PixelSheet = PixelSheet.load_sheet(String(HERBALIST))
	assert_not_null(herbalist, "her sheet is baked")
	assert_eq(herbalist.category, "hero", "on the heroes' rig")
	for part: StringName in [&"body", &"head", &"weapon", &"arm"]:
		assert_eq(sprite_part(keeper, part).texture, herbalist.part(part), "her %s" % part)
	var mouth_x: float = _inked_rect(shop.door, main.hud.shop.campsite).get_center().x
	assert_gt(keeper.position.x, mouth_x, "she stands right of the cauldron")
	assert_lt(
		keeper.position.x - mouth_x, HALF * CampScene.SCALE, "at the cauldron, inside its room"
	)
	assert_eq(keeper.seat.facing, -1, "facing it")
	# Brewing: she works within 2.5 s, and again every 2.5 s.
	var starts: Array[float] = _attack_starts(main, keeper, CampWorkshop.WORK_EVERY * 2.0 + 0.5)
	assert_gte(starts.size(), 2, "strokes while brewing: %s" % [starts])
	if starts.size() >= 2:
		assert_lte(starts[0], CampWorkshop.WORK_EVERY, "the first within 2.5 s")
		assert_almost_eq(starts[1] - starts[0], CampWorkshop.WORK_EVERY, STEP * 1.5, "2.5 s apart")
	# Idle: none in ten seconds, at CALM.
	main.simulation.works.restore_workshop(APOTHECARY, 3, 0, 0, 1)
	_frame(main, 0)
	for i: int in 120:
		_frame(main, 0)
	var clock: float = keeper._time
	assert_eq(_attack_starts(main, keeper, 10.0), [] as Array[float], "no work in 10 s idle")
	assert_almost_eq(keeper._time - clock, 600 * STEP * CampScene.CALM, 0.001, "at CALM")
	# Closed: her clock stands.
	main.hud.shop.close()
	_frame(main, 0)
	clock = keeper._time
	for i: int in 60:
		_frame(main, 0)
	assert_eq(keeper._time, clock, "closed: her clock stands")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_they_answer_the_mouse() -> void:
	var main: Main = await _apothecary_in_view(ROOM_SMALL, 3, 2, 0, LEFT_048)
	var shop: ShopWindow = main.hud.shop
	var workshop: CampWorkshop = _shop_of(main)
	await _frames()
	assert_true(workshop.box.is_visible_in_tree(), "setup: the apothecary answers")
	assert_eq(
		_camp_tip(main, workshop.box),
		PackedStringArray(
			["Apothecary, Herbalist", "Brewing a batch, done in 0:48, 1 more waiting"]
		),
		"the apothecary brewing"
	)
	main.simulation.works.restore_workshop(APOTHECARY, 2, 0, 0, 1)
	_frame(main, 0)
	await _frames()
	assert_eq(
		_camp_tip(main, workshop.box),
		PackedStringArray(["Apothecary, Drying rack", "Idle"]),
		"idle"
	)
	main.simulation.works.restore_workshop(APOTHECARY, 3, 0, 0, 1)
	_frame(main, 0)
	await _frames()
	assert_true(workshop.keeper_box.is_visible_in_tree(), "setup: the herbalist answers")
	assert_eq(
		_camp_tip(main, workshop.keeper_box),
		PackedStringArray(["The herbalist", "Keeps the apothecary: a batch takes 1:30"]),
		"the herbalist"
	)
	# A click on either shows the Works tab on the apothecary.
	for box: Control in [workshop.box, workshop.keeper_box]:
		shop.set_page(ShopWindow.Page.UPGRADES)
		shop.works.choose(KILN)
		_frame(main, 0)
		_click(main, box)
		assert_eq(shop.page(), ShopWindow.Page.WORKS, "%s: the Works tab" % box.name)
		assert_eq(shop.works.chosen(), APOTHECARY, "%s: the apothecary chosen" % box.name)
	main.free()
	# A level bought while open swells it in its new look; a stale one does not.
	var sheet: PixelSheet = _workshop_sheet(APOTHECARY)
	main = await _apothecary_in_view(ROOM_SMALL, 1)
	var sim: Simulation = main.simulation
	workshop = _shop_of(main)
	sim.party.gold = RICH
	sim.works.build(APOTHECARY)
	_frame(main, 1)
	assert_eq(sim.works.level(APOTHECARY), 2, "setup: level 2 bought")
	assert_eq(workshop.body.texture, sheet.part(&"apothecary_2"), "the new look at once")
	var most: float = _workshop_swell(workshop)
	for i: int in 17:
		_frame(main, 0)
		most = maxf(most, _workshop_swell(workshop))
	assert_gt(most, 1.1, "it swells within 0.3 s")
	for i: int in 3:
		_frame(main, 0)
	assert_eq(_workshop_swell(workshop), 1.0, "and is back after")
	sim.works.build(APOTHECARY)
	_frame(main, 300)
	assert_eq(sim.works.level(APOTHECARY), 3, "setup: a stale level 3")
	assert_eq(workshop.body.texture, sheet.part(&"apothecary_3"), "the truth shows")
	for i: int in 20:
		assert_eq(_workshop_swell(workshop), 1.0, "no swell for a stale level")
		_frame(main, 0)
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_found() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _main(room)
		var sim: Simulation = main.simulation
		sim.expedition.travel.open[EMBER_DEEP] = true
		sim.expedition.travel.open[OLD_CRYPT] = true
		sim.works.restore_workshop(KILN, 2, 0, 0, 0)
		sim.works.restore_workshop(APOTHECARY, 2, 0, 0, 0)
		var shop: ShopWindow = main.hud.shop
		main.ui.windows.open_window(ShopWindow.ID)
		shop.set_page(ShopWindow.Page.WORKS)
		shop.works.choose(KILN)
		_frame(main, 0)
		await _frames()
		_frame(main, 0)
		await _frames()
		var scene: CampScene = shop.campsite
		var view := Rect2(Vector2.ZERO, scene.size)
		var apothecary: CampWorkshop = scene.workshops[APOTHECARY]
		assert_eq(scene.pan, 0.0, "%s setup: at the fire" % room)
		assert_false(
			view.encloses(_inked_rect(apothecary.body, scene)), "%s setup: not in view" % room
		)
		# A work already wholly in view: the pan stays.
		var painted: int = scene.backdrops
		_click(main, _work_button(shop.works, KILN))
		for i: int in PAN_FRAMES:
			_frame(main, 0)
		await _frames()
		assert_eq(shop.works.chosen(), KILN, "%s: the kiln chosen again" % room)
		assert_eq(scene.pan, 0.0, "%s: the kiln in view, the pan stays" % room)
		assert_eq(scene.backdrops, painted, "%s: nothing eased" % room)
		for work: StringName in [APOTHECARY, KILN, APOTHECARY]:
			var button: UiButton = _work_button(shop.works, work)
			_click(main, button)
			assert_eq(shop.works.chosen(), work, "%s: %s chosen" % [room, work])
			for i: int in PAN_FRAMES:
				_frame(main, 0)
			await _frames()
			assert_true(
				view.encloses(_inked_rect(scene.workshops[work].body, scene)),
				"%s: %s wholly in view at pan %s" % [room, work, scene.pan]
			)
		main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_cost() -> void:
	var main: Main = await _apothecary_in_view(ROOM_SMALL, 4, 2)
	var shop: ShopWindow = main.hud.shop
	var workshop: CampWorkshop = _shop_of(main)
	var given: Array[String] = []
	var sprites: Array[Sprite2D] = [workshop.body, workshop.door, workshop.smoke, workshop.puff]
	sprites.append_array(workshop.finish)
	for sprite: Sprite2D in sprites:
		sprite.texture_changed.connect(func() -> void: given.append(sprite.name))
	shop.close()
	_frame(main, 0)
	await _frames()
	given.clear()
	var advances: int = workshop.advances
	var clock: float = workshop.keeper._time
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(workshop.advances, advances, "closed: nothing advanced")
	assert_eq(workshop.keeper._time, clock, "closed: the herbalist stands")
	assert_eq(given, [] as Array[String], "closed: no texture set")
	main.free()
	# Open and still, idle: the workshop sets nothing a frame.
	main = await _apothecary_in_view(ROOM_SMALL, 4, 0)
	workshop = _shop_of(main)
	var holder: Node2D = workshop.body.get_parent() as Node2D
	var placings: int = main.hud.shop.campsite.placings
	given.clear()
	sprites = [workshop.body, workshop.door, workshop.smoke, workshop.puff]
	sprites.append_array(workshop.finish)
	var states: Array[Array] = []
	for sprite: Sprite2D in sprites:
		sprite.texture_changed.connect(func() -> void: given.append(sprite.name))
		states.append([sprite.visible, sprite.position, sprite.scale, sprite.modulate])
	var held: Transform2D = holder.transform
	advances = workshop.advances
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(workshop.advances, advances + 60, "setup: open, it advanced")
	assert_eq(given, [] as Array[String], "still: no texture set")
	for i: int in sprites.size():
		var sprite: Sprite2D = sprites[i]
		assert_eq(
			[sprite.visible, sprite.position, sprite.scale, sprite.modulate],
			states[i],
			"still: %s unchanged" % sprite.name
		)
	assert_eq(holder.transform, held, "still: not moved")
	assert_eq(main.hud.shop.campsite.placings, placings, "still: nothing placed")
	main.free()
	# An hour with the Camp open counts what an hour closed does.
	var hashes: Array[int] = []
	for camp_open: bool in [true, false]:
		main = _main(ROOM_SMALL)
		var sim: Simulation = main.simulation
		sim.expedition.travel.open[OLD_CRYPT] = true
		sim.works.restore_workshop(APOTHECARY, 4, 4, 100, 30)
		if camp_open:
			main.ui.windows.open_window(ShopWindow.ID)
		for i: int in HOUR_FRAMES:
			_frame(main, HOUR_TICKS / HOUR_FRAMES)
		assert_eq(main.hud.shop.is_open(), camp_open, "setup: the Camp open is %s" % camp_open)
		hashes.append(sim.state_hash())
		main.free()
	assert_eq(hashes[0], hashes[1], "an hour with the Camp open counts what one without does")
