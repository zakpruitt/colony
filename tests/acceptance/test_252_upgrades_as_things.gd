extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/252-upgrades-as-things/spec.md, one per requirement.
##
## Each runs the main scene with its processing off, laid out for a chosen room, sets the ranks it
## wants by hand, opens the Camp and plays it a frame at a time (helpers in MainFixture).

const RICH: int = 1_000_000_000
const BLADES: StringName = &"sharp_blades"
const ARMOR: StringName = &"stout_armor"
const TRADE: StringName = &"trade_post"
const RAMPART: StringName = &"colony_rampart"
const FIRE_SHEET: StringName = &"res://assets/sprites/ambience/campfire.png"
## An hour of play, in frames of many ticks each.
const HOUR_FRAMES: int = 60
const HOUR_TICKS: int = 36_000

# --- Helpers -------------------------------------------------------------------


## The main scene in [param room], every upgrade at [param rank] (-1: its top), [param bench]
## recruited onto the bench, the Camp open and drawn.
func _camp_ranked(room: Vector2i, rank: int = 0, bench: Array[StringName] = []) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	_set_all(sim, rank)
	for class_id: StringName in bench:
		sim.party.artifacts.append(class_id)
		var def: HeroClassDef = Content.hero_class(class_id)
		sim.party.gold = def.recruit_gold
		if def.recruit_resource != &"":
			sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		sim.roster.recruit(class_id)
		sim.step()
	sim.drain_events()
	sim.party.gold = 0
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main


## Every upgrade of [param sim] at [param rank]; -1 for each one's top.
static func _set_all(sim: Simulation, rank: int) -> void:
	for id: StringName in Content.upgrade_ids():
		sim.upgrades.set_rank(id, Content.upgrade(id).max_rank if rank < 0 else rank)


## Gold and every resource enough for any rank.
static func _pay_for_all(sim: Simulation) -> void:
	sim.party.gold = RICH
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, RICH)


## The opaque pixels of [param texture].
static func _inked_pixels(texture: Texture2D) -> int:
	var image: Image = texture.get_image()
	var count: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				count += 1
	return count


## The thing of [param id]'s size against the scene's scale: 1 at rest.
static func _swell_of(things: CampThings, id: StringName) -> float:
	return things.things[id].scale.x / CampScene.SCALE


## Where the foot of [param sprite], a part of [param sheet], stands on screen: its pivot's pixel.
static func _foot_of(sprite: Sprite2D, sheet: PixelSheet) -> Vector2:
	return sprite.get_global_transform() * (sprite.offset + Vector2(sheet.pivot))


## Where the top left of [param sprite]'s canvas stands on screen.
static func _top_of(sprite: Sprite2D) -> Vector2:
	return sprite.get_global_transform() * sprite.offset


## Where [param sprite] covers, in its parent's pixels.
static func _box_of(sprite: Sprite2D) -> Rect2:
	return Rect2(
		sprite.position + sprite.offset * sprite.scale, sprite.texture.get_size() * sprite.scale
	)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_thing_for_each() -> void:
	var sheet: PixelSheet = PixelSheet.load_sheet(String(CampThings.SHEET))
	assert_not_null(sheet, "the sheet is baked")
	if sheet == null:
		return
	assert_eq(sheet.part_names.size(), 36, "36 parts")
	for id: StringName in Content.upgrade_ids():
		for look: int in [1, 2, 3]:
			assert_true(sheet.has_part(StringName("%s_%d" % [id, look])), "%s_%d" % [id, look])
	var main: Main = await _camp_ranked(ROOM_SMALL, 1)
	var things: CampThings = main.hud.shop.campsite.things
	assert_not_null(things, "the scene has its things")
	if things == null:
		return
	assert_eq(things.things.size(), Content.upgrade_ids().size(), "one thing an upgrade")
	for id: StringName in Content.upgrade_ids():
		assert_true(things.things.has(id), "%s has a thing" % id)
		assert_true(CampSpots.SPOTS.has(StringName("thing_%s" % id)), "%s has a spot" % id)
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_owned_things_grow() -> void:
	assert_eq(CampThings.look_of(0, 30), 0, "rank 0: none")
	assert_eq(CampThings.look_of(1, 30), 1, "rank 1 of 30: the first")
	assert_eq(CampThings.look_of(14, 30), 1, "rank 14 of 30: the first")
	assert_eq(CampThings.look_of(15, 30), 2, "rank 15 of 30: the second")
	assert_eq(CampThings.look_of(29, 30), 2, "rank 29 of 30: the second")
	assert_eq(CampThings.look_of(30, 30), 3, "rank 30 of 30: the third")
	assert_eq(CampThings.look_of(1, 2), 2, "rank 1 of 2: the second")
	assert_eq(CampThings.look_of(2, 2), 3, "rank 2 of 2: the third")
	var main: Main = await _camp_ranked(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var things: CampThings = main.hud.shop.campsite.things
	var sheet: PixelSheet = PixelSheet.load_sheet(String(CampThings.SHEET))
	for id: StringName in Content.upgrade_ids():
		assert_false(things.things[id].visible, "%s hidden at rank 0" % id)
	for id: StringName in [BLADES, TRADE]:
		var top: int = Content.upgrade(id).max_rank
		var ranks: Array[int] = [1, top / 2, top]
		var looks: Array[int] = [1 if top > 2 else 2, 2, 3]
		for i: int in ranks.size():
			sim.upgrades.set_rank(id, ranks[i])
			_frame(main, 0)
			var sprite: Sprite2D = things.things[id]
			assert_true(sprite.visible, "%s shows at rank %d" % [id, ranks[i]])
			assert_eq(
				sprite.texture,
				sheet.part(StringName("%s_%d" % [id, looks[i]])),
				"%s at rank %d: look %d" % [id, ranks[i], looks[i]]
			)
		sim.upgrades.set_rank(id, 0)
		_frame(main, 0)
		assert_false(things.things[id].visible, "%s hidden again at rank 0" % id)
	# Each look plainly more than the one before.
	for id: StringName in Content.upgrade_ids():
		var counts: Array[int] = []
		for look: int in [1, 2, 3]:
			counts.append(_inked_pixels(sheet.part(StringName("%s_%d" % [id, look]))))
		assert_gt(counts[1], counts[0], "%s: the second more than the first" % id)
		assert_gt(counts[2], counts[1], "%s: the third more than the second" % id)
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_its_own_spot() -> void:
	var four: Array[StringName] = [&"ranger", &"bard", &"tinker", &"witch_doctor"]
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = await _camp_ranked(room, -1, four)
		var scene: CampScene = main.hud.shop.campsite
		var things: CampThings = scene.things
		var what: String = "%s" % room
		var kept: Array[Rect2] = []
		var kept_names: Array[String] = []
		for seat: int in CampScene.SEATS:
			var feet: Vector2 = scene.place_of(StringName("seat_%d" % seat))
			kept.append(
				Rect2(
					feet - Vector2(CampScene.FIGURE_BOX.x / 2.0, 0.0) * CampScene.SCALE,
					Vector2(CampScene.FIGURE_BOX.x * CampScene.SCALE, 1.0)
				)
			)
			kept_names.append("seat %d" % seat)
		kept.append(_box_of(scene.logs))
		kept_names.append("the fire")
		for tent: Sprite2D in scene.tents:
			var door := Rect2(CampThings.DOOR)
			kept.append(
				Rect2(tent.position + door.position * CampScene.SCALE, door.size * CampScene.SCALE)
			)
			kept_names.append("%s's door" % tent.name)
		var rooms: Dictionary[StringName, float] = {&"kiln": 48.0, &"beacon": 40.0}
		for spot: StringName in rooms:
			var at: float = scene.place_of(spot).x
			var half: float = rooms[spot] / 2.0 * CampScene.SCALE
			kept.append(Rect2(at - half, 0.0, half * 2.0, scene.size.y))
			kept_names.append("the %s's room" % spot)
		var ground: Array[StringName] = []
		for id: StringName in Content.upgrade_ids():
			var sprite: Sprite2D = things.things[id]
			assert_true(sprite.visible, "%s: %s shows at its top" % [what, id])
			assert_eq(
				sprite.position,
				scene.place_of(StringName("thing_%s" % id)),
				"%s: %s at its spot" % [what, id]
			)
			assert_eq(sprite.scale, Vector2(CampScene.SCALE, CampScene.SCALE), "at SCALE")
			var rect: Rect2 = things.rect_of(id)
			assert_gt(rect.get_area(), 0.0, "%s: %s covers something" % [what, id])
			assert_gte(rect.position.x, 0.0, "%s: %s inside the scene" % [what, id])
			assert_lte(rect.end.x, scene.size.x, "%s: %s inside the scene" % [what, id])
			for i: int in kept.size():
				assert_false(
					rect.intersects(kept[i]),
					"%s: %s %s clear of %s %s" % [what, id, rect, kept_names[i], kept[i]]
				)
			if id != RAMPART:
				ground.append(id)
		for a: int in ground.size():
			for b: int in range(a + 1, ground.size()):
				assert_false(
					things.rect_of(ground[a]).intersects(things.rect_of(ground[b])),
					"%s: %s and %s apart" % [what, ground[a], ground[b]]
				)
		# Under the figures, and the palisade behind every other thing.
		assert_eq(scene.figures.size(), 4, "setup: four at the fire")
		for figure: CharacterSprite in scene.figures:
			assert_lt(things.get_index(), figure.get_index(), "%s: under %s" % [what, figure.name])
		for tent: Sprite2D in scene.tents:
			assert_lt(things.get_index(), tent.get_index(), "%s: behind %s" % [what, tent.name])
		for id: StringName in ground:
			assert_lt(
				things.things[RAMPART].get_index(),
				things.things[id].get_index(),
				"%s: the palisade behind %s" % [what, id]
			)
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_rank_bought_is_seen() -> void:
	var main: Main = await _camp_ranked(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var things: CampThings = shop.campsite.things
	var sheet: PixelSheet = PixelSheet.load_sheet(String(CampThings.SHEET))
	_pay_for_all(sim)
	sim.upgrades.set_rank(BLADES, 14)
	_frame(main, 0)
	assert_eq(things.things[BLADES].texture, sheet.part(&"sharp_blades_1"), "setup: the first")
	# Bought with the Camp open: the new look at once, a swell, then at rest.
	sim.camp.buy_upgrade(BLADES)
	_frame(main, 1)
	assert_eq(sim.upgrades.rank(BLADES), 15, "setup: rank 15 bought")
	assert_eq(things.things[BLADES].texture, sheet.part(&"sharp_blades_2"), "the second at once")
	var sprite: Sprite2D = things.things[BLADES]
	var foot: Vector2 = _foot_of(sprite, sheet)
	var top: Vector2 = _top_of(sprite)
	var most: float = _swell_of(things, BLADES)
	var seconds: float = STEP
	while seconds < CampThings.SWELL_SECONDS - STEP:
		_frame(main, 0)
		seconds += STEP
		most = maxf(most, _swell_of(things, BLADES))
		if _swell_of(things, BLADES) > 1.1:
			assert_true(_foot_of(sprite, sheet).is_equal_approx(foot), "its foot stays put")
			assert_lt(_top_of(sprite).y, top.y, "while its top rises")
	assert_gt(most, 1.1, "it swells within the 0.3 s")
	assert_lte(most, 1.2 + 0.0001, "to no more than 1.2")
	for i: int in 3:
		_frame(main, 0)
	assert_eq(_swell_of(things, BLADES), 1.0, "and is back after")
	# A swell cut off by closing the Camp does not play its rest when it opens again.
	sim.upgrades.set_rank(BLADES, 20)
	_frame(main, 0)
	sim.camp.buy_upgrade(BLADES)
	_frame(main, 1)
	_frame(main, 0)
	assert_gt(_swell_of(things, BLADES), 1.0, "setup: swelling")
	shop.close()
	_frame(main, 0)
	for i: int in 60:
		_frame(main, 0)
	shop.open()
	for i: int in 20:
		assert_eq(_swell_of(things, BLADES), 1.0, "reopened: the cut swell is gone")
		_frame(main, 0)
	# A stale purchase: the top look, no swell.
	sim.upgrades.set_rank(BLADES, 29)
	_frame(main, 0)
	sim.camp.buy_upgrade(BLADES)
	_frame(main, 300)
	assert_eq(sim.upgrades.rank(BLADES), 30, "setup: a stale rank 30")
	assert_eq(things.things[BLADES].texture, sheet.part(&"sharp_blades_3"), "the truth shows")
	for i: int in 20:
		assert_eq(_swell_of(things, BLADES), 1.0, "no swell for a stale purchase")
		_frame(main, 0)
	# Bought with the Camp closed: nothing moves; opened, the truth shows at rest.
	sim.upgrades.set_rank(ARMOR, 14)
	_frame(main, 0)
	shop.close()
	_frame(main, 0)
	sim.camp.buy_upgrade(ARMOR)
	_frame(main, 1)
	assert_eq(sim.upgrades.rank(ARMOR), 15, "setup: rank 15 bought, closed")
	assert_eq(_swell_of(things, ARMOR), 1.0, "closed: no swell")
	shop.open()
	for i: int in 20:
		_frame(main, 0)
		assert_eq(_swell_of(things, ARMOR), 1.0, "opened: no swell")
	assert_eq(things.things[ARMOR].texture, sheet.part(&"stout_armor_2"), "opened: the truth")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_thing_answers() -> void:
	var main: Main = await _camp_ranked(ROOM_SMALL, 0, [&"ranger"])
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	var things: CampThings = scene.things
	_set_all(sim, 1)
	sim.upgrades.set_rank(BLADES, 12)
	_frame(main, 0)
	await _frames()
	# The tip.
	var blades: Control = things.boxes[BLADES]
	assert_true(blades.is_visible_in_tree(), "setup: the rack answers")
	shop.tip.point_at(blades.get_global_rect().get_center())
	shop.tip.advance(UiTip.DELAY + 0.05)
	assert_eq(shop.tip.shown_title(), "Sharp Blades", "its upgrade's name")
	assert_eq(shop.tip.shown_text(), "Rank 12 of 30", "and its rank")
	shop.tip.point_at(UiTip.NOWHERE)
	# A Colony thing clicked: the Colony tab, its row in view. The shelf's first row, scrolled
	# out of view first.
	var first: ShopRow = null
	for row: ShopRow in shop.rows:
		if first == null and Content.upgrade(row.id).shelf == UpgradeDef.Shelf.COLONY:
			first = row
	shop.set_page(ShopWindow.Page.COLONY)
	_frame(main, 0)
	await _frames()
	shop.colony_scroll.scroll_vertical = int(shop.colony_scroll.get_v_scroll_bar().max_value)
	await _frames()
	var view: Rect2 = shop.colony_scroll.get_global_rect()
	assert_false(view.encloses(first.get_global_rect()), "setup: %s's row out of view" % first.id)
	shop.set_page(ShopWindow.Page.UPGRADES)
	_frame(main, 0)
	await _frames()
	_click(main, things.boxes[first.id])
	assert_eq(shop.page(), ShopWindow.Page.COLONY, "the Colony tab")
	_frame(main, 0)
	await _frames()
	await _frames()
	view = shop.colony_scroll.get_global_rect()
	assert_true(
		view.encloses(first.get_global_rect()),
		"%s's row %s in the view %s" % [first.id, first.get_global_rect(), view]
	)
	# A thing clicked on the Upgrades tab's shelf shows that tab.
	_click(main, things.boxes[ARMOR])
	assert_eq(shop.page(), ShopWindow.Page.UPGRADES, "the Upgrades tab")
	# A figure in front of a thing takes the click.
	var figure: Control = scene.figure_boxes[0]
	assert_true(figure.is_visible_in_tree(), "setup: the ranger stands")
	var under: Control = things.boxes[first.id]
	under.position = figure.position
	under.size = figure.size
	_click(main, figure)
	assert_eq(shop.page(), ShopWindow.Page.HEROES, "the figure takes the click")
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_a_still_camp() -> void:
	var main: Main = await _camp_ranked(ROOM_SMALL, 1)
	var shop: ShopWindow = main.hud.shop
	var things: CampThings = shop.campsite.things
	var draws: Array[StringName] = []
	for id: StringName in things.things:
		var sprite: Sprite2D = things.things[id]
		sprite.draw.connect(func() -> void: draws.append(id))
	# Closed: nothing advanced, nothing drawn.
	shop.close()
	_frame(main, 0)
	await _frames()
	draws.clear()
	var advances: int = things.advances
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(things.advances, advances, "closed: nothing advanced")
	assert_eq(draws, [] as Array[StringName], "closed: nothing drawn")
	# Open and quiet: advanced, but no texture set and nothing redrawn.
	shop.open()
	_frame(main, 0)
	await _frames()
	await _frames()
	draws.clear()
	advances = things.advances
	var textured: int = things.textured
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(things.advances, advances + 60, "open: advanced each frame")
	assert_eq(things.textured, textured, "open: no texture set")
	assert_eq(draws, [] as Array[StringName], "open: nothing redrawn")
	# A rank that changes the look sets one texture, on the next refresh.
	main.simulation.upgrades.set_rank(BLADES, 15)
	_frame(main, 0)
	assert_eq(things.textured, textured + 1, "a new look: one texture")
	main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_nothing_counted_changes() -> void:
	var hashes: Array[int] = []
	for camp_open: bool in [true, false]:
		var main: Main = _main(ROOM_SMALL)
		_set_all(main.simulation, -1)
		if camp_open:
			main.ui.windows.open_window(ShopWindow.ID)
		for i: int in HOUR_FRAMES:
			_frame(main, HOUR_TICKS / HOUR_FRAMES)
		assert_eq(main.hud.shop.is_open(), camp_open, "setup: the Camp open is %s" % camp_open)
		if camp_open:
			assert_true(
				main.hud.shop.campsite.things.things[BLADES].visible, "setup: the things show"
			)
		hashes.append(main.simulation.state_hash())
		main.free()
	assert_eq(hashes[0], hashes[1], "an hour with the Camp open counts what an hour without does")
