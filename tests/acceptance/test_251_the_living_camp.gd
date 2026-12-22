extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/251-the-living-camp/spec.md, one per requirement.
##
## Each runs the main scene with its processing off, laid out for a chosen room, recruits the
## heroes it wants onto the bench through the roster, opens the Camp and plays it a frame at a
## time (helpers in MainFixture).

const FOUR: Array[StringName] = [&"ranger", &"bard", &"tinker", &"witch_doctor"]
const RICH: int = 10_000_000
## An hour of play, in frames of many ticks each.
const HOUR_FRAMES: int = 60
const HOUR_TICKS: int = 36_000
const FIRE_SHEET: StringName = &"res://assets/sprites/ambience/campfire.png"
const TENT_SHEET: StringName = &"res://assets/sprites/props/camp.png"
const BED_SHEET: StringName = &"res://assets/sprites/ambience/bedroll.png"

# --- Helpers -------------------------------------------------------------------


## Recruits the heroes of [param classes] onto [param main]'s bench, in order, each through the
## roster as the game does; the gold and resources it took are given back as they were.
func _seat_bench(main: Main, classes: Array[StringName]) -> void:
	var sim: Simulation = main.simulation
	var gold: int = sim.party.gold
	for class_id: StringName in classes:
		sim.party.artifacts.append(class_id)
		var def: HeroClassDef = Content.hero_class(class_id)
		sim.party.gold = def.recruit_gold
		if def.recruit_resource != &"":
			sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		sim.roster.recruit(class_id)
		sim.step()
	sim.drain_events()
	sim.party.gold = gold
	assert_eq(sim.party.bench.size(), classes.size(), "setup: the bench recruited")


## The main scene in [param room], [param classes] on its bench, the Camp open and drawn.
func _camp_open(room: Vector2i, classes: Array[StringName] = []) -> Main:
	var main: Main = _main(room)
	_seat_bench(main, classes)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main


## The colour the backdrop painted last at [param at], a point in the scene's own pixels;
## transparent where it painted nothing.
static func _painted_at(scene: CampScene, at: Vector2) -> Color:
	for i: int in range(scene.painted.size() - 1, -1, -1):
		if scene.painted[i].has_point(at):
			return scene.painted_colours[i]
	return Color.TRANSPARENT


## The first cosmetic of [param kind] that class [param class_id] can wear.
static func _fitting(kind: CosmeticDef.Kind, class_id: StringName) -> StringName:
	for id: StringName in Content.cosmetic_ids():
		var def: CosmeticDef = Content.cosmetic(id)
		if def.kind == kind and def.fits(class_id):
			return id
	return &""


## Frames of [param main] that start nothing new, each drawn.
func _still_frames(main: Main, count: int) -> void:
	for i: int in count:
		_frame(main, 0)
		await get_tree().process_frame


# --- R1 ------------------------------------------------------------------------


func test_r1_nothing_counted_changes() -> void:
	var hashes: Array[int] = []
	for camp_open: bool in [true, false]:
		var main: Main = _main(ROOM_SMALL)
		_seat_bench(main, [&"ranger", &"bard"])
		if camp_open:
			main.ui.windows.open_window(ShopWindow.ID)
		for i: int in HOUR_FRAMES:
			_frame(main, HOUR_TICKS / HOUR_FRAMES)
		assert_eq(main.hud.shop.is_open(), camp_open, "setup: the Camp open is %s" % camp_open)
		assert_eq(main.simulation.tick, HOUR_TICKS + 2, "setup: an hour played")
		hashes.append(main.simulation.state_hash())
		main.free()
	assert_eq(hashes[0], hashes[1], "an hour with the Camp open counts what an hour without does")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_big_window() -> void:
	var alone_tall: float = 0.0
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = await _camp_open(room, FOUR)
		var sim: Simulation = main.simulation
		var ui: UiRoot = main.ui
		var shop: ShopWindow = main.hud.shop
		var window: UiWindow = shop.window()
		var scene: CampScene = shop.campsite
		var what: String = "%s" % room
		assert_eq(shop.size.x, 792.0, "%s: the content 792 wide" % what)
		assert_eq(scene.size.x, 792.0, "%s: the scene across it" % what)
		# The scene on top, then the tabs.
		var top: float = shop.get_global_rect().position.y
		assert_eq(scene.get_global_rect().position.y, top, "%s: the scene on top" % what)
		assert_gte(scene.size.y, CampScene.LEAST_TALL, "%s: the scene no shorter" % what)
		assert_lte(scene.size.y, CampScene.MOST_TALL, "%s: the scene no taller" % what)
		if room == ROOM_SMALL:
			assert_almost_eq(scene.size.y, 121.0, 1.0, "%s: 121 tall" % what)
			alone_tall = scene.size.y
		var tabs_top: float = shop.tab_buttons[0].get_global_rect().position.y
		assert_gte(tabs_top, scene.get_global_rect().end.y, "%s: the tabs under it" % what)
		# The rows in two columns, down the left first, in shop order.
		var rows: Array[ShopRow] = Shelves.camp_rows(shop)
		var left: int = ceili(rows.size() / 2.0)
		var first: Rect2 = rows[0].get_global_rect()
		for i: int in rows.size():
			var at: Rect2 = rows[i].get_global_rect()
			var x: float = first.position.x + (0.0 if i < left else ShopRow.WIDTH + 12.0)
			assert_eq(at.position.x, x, "%s: %s in its column" % [what, rows[i].id])
			assert_eq(at.size.x, float(ShopRow.WIDTH), "%s: %s as wide" % [what, rows[i].id])
			if i == left:
				assert_eq(at.position.y, first.position.y, "%s: the right column level" % what)
			elif i > 0:
				var above: Rect2 = rows[i - 1].get_global_rect()
				assert_gt(
					at.position.y,
					above.position.y,
					"%s: %s under the one before" % [what, rows[i].id]
				)
			# Three rows and the foot unscrolled.
			assert_true(
				window.get_global_rect().encloses(at),
				"%s: %s whole in the window" % [what, rows[i].id]
			)
		assert_false(
			shop.upgrades_scroll.get_v_scroll_bar().visible, "%s: three rows unscrolled" % what
		)
		var foot: Rect2 = shop.auto_buy_button.get_global_rect()
		assert_true(shop.auto_buy_button.is_visible_in_tree(), "%s: the foot shows" % what)
		assert_true(window.get_global_rect().encloses(foot), "%s: the foot whole" % what)
		assert_gt(
			foot.position.y, rows[left - 1].get_global_rect().end.y, "%s: under the rows" % what
		)
		# The window at its default place, inside the room, under the top band, over the bar.
		var bar_top: float = ui.bar.rect_in(ui.room()).position.y
		var band: float = ceilf(ui.world_to_ui(Vector2(0, HudFrame.TOP_BAND)).y)
		var rect: Rect2 = window.get_global_rect()
		assert_eq(window.position, window.default_place, "%s: at its default place" % what)
		assert_gte(rect.position.x, UiRoot.PLACE_GAP, "%s: in from the left" % what)
		assert_lte(rect.end.x, room.x - UiRoot.PLACE_GAP, "%s: in from the right" % what)
		assert_gte(rect.position.y, band, "%s: under the top band" % what)
		# Every tab down to the bar's gap.
		for page: ShopWindow.Page in [
			ShopWindow.Page.UPGRADES,
			ShopWindow.Page.COLONY,
			ShopWindow.Page.HEROES,
			ShopWindow.Page.PETS,
			ShopWindow.Page.WORKS
		]:
			shop.set_page(page)
			_frame(main, 0)
			await _frames()
			await _frames()
			var on: String = "%s, %s" % [what, ShopWindow.TAB_NAMES[page]]
			assert_almost_eq(
				window.get_global_rect().end.y,
				bar_top - HudFrame.FRAME_GAP,
				1.0,
				"%s: down to the bar's gap" % on
			)
			if page == ShopWindow.Page.COLONY and room == ROOM_SMALL:
				assert_true(shop.colony_scroll.get_v_scroll_bar().visible, "%s: scrolls" % on)
		assert_eq(shop.heroes.size.x, 792.0 - ShopWindow.SCROLL_ROOM, "%s: Heroes across" % what)
		assert_eq(shop.pets.size.x, 792.0 - ShopWindow.SCROLL_ROOM, "%s: Pets across" % what)
		# The longest words: none cut, none over another.
		for id: StringName in Content.upgrade_ids():
			sim.upgrades.set_rank(id, Content.upgrade(id).max_rank - 1)
		sim.party.gold = 0
		for id: StringName in Content.resource_ids():
			sim.party.set_resource(id, 0)
		shop.set_page(ShopWindow.Page.UPGRADES)
		_frame(main, 0)
		await _frames()
		_check_words(window, what)
		# The number keys keep shop order: 4 buys the right column's first row.
		shop.set_page(ShopWindow.Page.UPGRADES)
		sim.party.gold = RICH
		for id: StringName in Content.resource_ids():
			sim.party.set_resource(id, RICH)
		_frame(main, 0)
		var fourth: StringName = rows[left].id
		var rank: int = sim.upgrades.rank(fourth)
		_press(main, KEY_4)
		_frame(main, 1)
		assert_eq(sim.upgrades.rank(fourth), rank + 1, "%s: 4 buys %s" % [what, fourth])
		main.free()
	# Under two cascaded hero windows the scene still shows; the tab gives way.
	var cascaded: Main = _main(ROOM_SMALL)
	for hero: Hero in cascaded.simulation.party.heroes.slice(0, 2):
		cascaded.hud.hero_windows.open(hero.id)
	cascaded.ui.windows.open_window(ShopWindow.ID)
	_frame(cascaded, 0)
	await _frames()
	await _frames()
	var shown: ShopWindow = cascaded.hud.shop
	assert_true(shown.campsite.is_visible_in_tree(), "cascaded: the scene shows")
	assert_eq(shown.campsite.size.y, alone_tall, "cascaded: the scene as tall as opened alone")
	var first_row: ShopRow = Shelves.camp_rows(shown)[0]
	assert_true(
		shown.window().get_global_rect().encloses(first_row.get_global_rect()),
		"cascaded: a row at the least"
	)


## No label of [param window] cut, outside it, or over another.
func _check_words(window: UiWindow, what: String) -> void:
	var labels: Array[Label] = []
	_labels(window.content, labels)
	var inside: Rect2 = window.get_global_rect()
	for label: Label in labels:
		var at: Rect2 = label.get_global_rect()
		var where: String = "%s: '%s' %s" % [what, label.text, at]
		if label.text.is_empty():
			continue
		assert_true(inside.encloses(at), "%s inside its window" % where)
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var bold: bool = label.get_theme_font(&"font") == UiText.font(true)
			assert_gte(
				at.size.x,
				float(UiText.width(label.text, bold) - UiText.SPACING),
				"%s not cut" % where
			)
	for a: int in labels.size():
		for b: int in range(a + 1, labels.size()):
			if labels[a].text.is_empty() or labels[b].text.is_empty():
				continue
			assert_false(
				labels[a].get_global_rect().intersects(labels[b].get_global_rect()),
				"%s: '%s' and '%s' overlap" % [what, labels[a].text, labels[b].text]
			)


# --- R3 ------------------------------------------------------------------------


## Where [param sprite] covers, in its parent's pixels.
static func _box_of(sprite: Sprite2D) -> Rect2:
	var shown: Vector2 = sprite.texture.get_size() * sprite.scale
	return Rect2(sprite.position + sprite.offset * sprite.scale, shown)


## The Camp opened and closed, then the Map opened alone with every area open: its rows' art,
## laid out with no width at first, draws nothing, not a script error.
func test_r2_the_map_after_the_camp() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _main(room)
		for id: StringName in Content.area_ids():
			main.simulation.expedition.travel.open[id] = true
		main.hud.advance(STEP)
		main.ui.windows.open_window(ShopWindow.ID)
		main.hud.advance(STEP)
		await _frames()
		main.ui.windows.close_window(ShopWindow.ID)
		main.ui.windows.open_window(AreaMapWindow.ID)
		main.hud.advance(STEP)
		await _frames()
		assert_true(main.ui.windows.is_open(AreaMapWindow.ID), "%s: the Map open alone" % room)
		assert_false(main.ui.windows.is_open(ShopWindow.ID), "%s: the Camp closed" % room)
		main.free()


func test_r3_a_camp_under_an_open_sky() -> void:
	var main: Main = await _camp_open(ROOM_SMALL)
	var scene: CampScene = main.hud.shop.campsite
	var fire: PixelSheet = PixelSheet.load_sheet(String(FIRE_SHEET))
	var tent: PixelSheet = PixelSheet.load_sheet(String(TENT_SHEET))
	var beds: PixelSheet = PixelSheet.load_sheet(String(BED_SHEET))
	var mid: float = floorf(scene.size.x / 2.0)
	assert_eq(scene.place_of(&"fire").x, mid, "the fire's spot at the middle")
	assert_eq(scene.place_of(&"tent_left").x, mid - 64 * CampScene.SCALE, "a spot in sprite pixels")
	assert_eq(scene.logs.texture, fire.part(&"logs"), "the fire's logs")
	assert_eq(scene.logs.position, scene.place_of(&"fire"), "the logs at the fire")
	assert_eq(scene.flame.position, scene.place_of(&"fire"), "the flame at the fire")
	assert_eq(scene.logs.scale, Vector2(2, 2), "at SCALE")
	assert_eq(scene.tents.size(), 2, "two tents")
	assert_eq(scene.bedrolls.size(), 2, "two bedrolls")
	var spots: Array[StringName] = [&"tent_left", &"tent_right"]
	var rolls: Array[StringName] = [&"bedroll_left", &"bedroll_right"]
	var seats: Array[StringName] = [&"seat_0", &"seat_1", &"seat_2", &"seat_3"]
	for i: int in 2:
		assert_eq(scene.tents[i].texture, tent.part(&"tent"), "a tent")
		assert_eq(scene.tents[i].position, scene.place_of(spots[i]), "the tent at %s" % spots[i])
		assert_eq(scene.bedrolls[i].position, scene.place_of(rolls[i]), "at %s" % rolls[i])
		assert_true(
			scene.bedrolls[i].texture in [beds.part(&"red"), beds.part(&"green")], "a bedroll"
		)
		# Beside its tent, away from the fire: clear of the tent's door and of every seat.
		var roll: Rect2 = _box_of(scene.bedrolls[i])
		var door: Rect2 = _box_of(scene.tents[i])
		var fire_x: float = scene.place_of(&"fire").x
		assert_gt(
			absf(roll.get_center().x - fire_x),
			absf(door.get_center().x - fire_x),
			"%s further from the fire than its tent" % rolls[i]
		)
		assert_false(
			roll.intersects(door), "%s clear of the tent at %s (%s)" % [rolls[i], door, roll]
		)
		for seat: StringName in seats:
			var feet: Vector2 = scene.place_of(seat)
			var stood := Rect2(
				feet - Vector2(CampScene.FIGURE_BOX.x / 2.0, 0.0) * CampScene.SCALE,
				Vector2(CampScene.FIGURE_BOX.x * CampScene.SCALE, 1.0)
			)
			assert_false(
				roll.intersects(
					Rect2(stood.position.x, roll.position.y, stood.size.x, roll.size.y)
				),
				"%s clear of %s" % [rolls[i], seat]
			)
	# The flame changes within a quarter second.
	var flames: Array[Texture2D] = []
	for i: int in 4:
		flames.append(fire.part(StringName("flame_%d" % i)))
	var before: Texture2D = scene.flame.texture
	assert_true(before in flames, "a flame of the campfire")
	var changed: bool = false
	for i: int in 15:
		_frame(main, 0)
		changed = changed or scene.flame.texture != before
	assert_true(changed, "the flame changes within a quarter second")
	# Nothing stands at the kiln's or the Beacon's spot.
	for spot: StringName in [&"kiln", &"beacon"]:
		var at: Vector2 = scene.place_of(spot)
		for child: Node in scene.get_children():
			var node: Node2D = child as Node2D
			if node != null and node.visible:
				assert_gt(
					absf(node.position.x - at.x),
					12.0 * CampScene.SCALE,
					"%s clear of %s" % [node.name, spot]
				)
			var control: Control = child as Control
			if control != null and control.visible:
				assert_false(
					control.get_rect().has_point(at + Vector2(0, -4)),
					"%s clear of %s" % [control.name, spot]
				)
	# The sky behind a figure is lighter than mid.
	assert_gt(scene.painted.size(), 0, "the backdrop is painted")
	var mid_light: float = UiColours.colour(UiColours.MID).get_luminance()
	for seat: int in 4:
		var feet: Vector2 = scene.place_of(StringName("seat_%d" % seat))
		for up: float in [6.0, 16.0, 28.0]:
			var sky: Color = _painted_at(scene, feet + Vector2(1, -up * CampScene.SCALE))
			assert_gt(
				sky.get_luminance(),
				mid_light,
				"seat %d, %d up: %s lighter than mid" % [seat, up, sky]
			)
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_the_bench_at_the_fire() -> void:
	var main: Main = _main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	_seat_bench(main, [&"ranger", &"bard", &"tinker"])
	var colourway: StringName = _fitting(CosmeticDef.Kind.COLOURWAY, &"ranger")
	var hat: StringName = _fitting(CosmeticDef.Kind.HAT, &"bard")
	assert_ne(colourway, &"", "setup: a colourway for the ranger")
	assert_ne(hat, &"", "setup: a hat for the bard")
	wear_colourway(sim, &"ranger", colourway)
	wear_colourway(sim, &"bard", hat)
	_frame(main, 2)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	var scene: CampScene = main.hud.shop.campsite
	var looks: HeroLooks = main.world.looks
	assert_eq(looks.colourway_of(&"ranger"), colourway, "setup: the ranger wears it")
	assert_eq(looks.hat_of(&"bard"), hat, "setup: the bard wears it")
	assert_eq(scene.figures.size(), 3, "three at the fire")
	for i: int in 3:
		var hero: Hero = sim.party.bench[i]
		var figure: CharacterSprite = scene.figures[i]
		var what: String = "seat %d, %s" % [i, hero.class_id]
		assert_eq(
			figure.position, scene.place_of(StringName("seat_%d" % i)), "%s: at its seat" % what
		)
		assert_eq(figure.seat.facing, 1 if i < 2 else -1, "%s: facing the fire" % what)
		assert_eq(figure.scale, Vector2(2, 2), "%s: at SCALE" % what)
		assert_eq(figure.look.hero_class, hero.class_id, "%s: its class's sheet" % what)
		assert_eq(
			figure.look.colourway, looks.colourway_of(hero.class_id), "%s: its colourway" % what
		)
		assert_eq(figure.look.hat, looks.hat_of(hero.class_id), "%s: its hat" % what)
		assert_eq(scene.names[i].text, hero.def().display_name, "%s: its name under it" % what)
		assert_eq(
			scene.names[i].get_theme_color(&"font_color"),
			UiColours.colour(hero.class_id),
			"%s: in its class's colour" % what
		)
		assert_gt(scene.names[i].position.y, figure.position.y, "%s: under it" % what)
	assert_eq(scene.figures[0].look.colourway, colourway, "the ranger in its colourway")
	assert_eq(scene.figures[1].look.hat, hat, "the bard in its hat")
	# A look bought shows at once.
	var tinker_hat: StringName = _fitting(CosmeticDef.Kind.HAT, &"tinker")
	wear_colourway(sim, &"tinker", tinker_hat)
	_frame(main, 2)
	assert_eq(scene.figures[2].look.hat, tinker_hat, "the tinker's hat on at once")
	# A figure advanced 1 s has moved its breath 0.6 s.
	var breath: float = scene.figures[0]._time
	scene.advance(1.0)
	assert_almost_eq(scene.figures[0]._time - breath, 0.6, 0.0001, "breathing at 0.6 pace")
	# A swap: the ranger goes down, a hero of the four comes to the fire.
	var ranger: Hero = sim.party.bench[0]
	var leaving: Hero = sim.party.heroes[0]
	sim.party.bench.erase(ranger)
	sim.party.heroes.erase(leaving)
	sim.party.heroes.append(ranger)
	sim.party.bench.append(leaving)
	sim.party.bench.sort_custom(func(a: Hero, b: Hero) -> bool: return a.id < b.id)
	_frame(main, 0)
	assert_eq(scene.figures.size(), 3, "three still")
	for i: int in 3:
		assert_eq(
			scene.figures[i].look.hero_class, sim.party.bench[i].class_id, "seat %d follows" % i
		)
		assert_eq(scene.seated[i], sim.party.bench[i].id, "seat %d's hero" % i)
	assert_false(scene.seated.has(ranger.id), "the ranger left its seat")
	# No bench: the fire burns with no one at it.
	sim.party.bench.clear()
	_frame(main, 0)
	assert_eq(scene.figures.size(), 0, "no one at the fire")
	for i: int in 4:
		assert_false(scene.names[i].visible, "no name %d" % i)
	assert_true(scene.flame.visible, "the fire burns")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_where_the_party_is() -> void:
	var main: Main = await _camp_open(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var line: Label = main.hud.shop.campsite.party_line
	assert_eq(line.text, "The party is in Mossy Hollow 1", "where it starts")
	assert_eq(line.get_theme_color(&"font_color"), UiColours.colour(UiColours.SOFT), "in soft")
	var scene_top: Vector2 = main.hud.shop.campsite.get_global_rect().position
	var rank: Rect2 = main.hud.shop.campsite.rank_plate.get_global_rect()
	assert_between(line.get_global_rect().position.x - rank.end.x, 0.0, 12.0, "by the rank")
	assert_lt(line.get_global_rect().position.y - scene_top.y, 12.0, "at the top")
	Arrival.from_save(sim.expedition, sim.tick, 3, 3, 3, false)
	_frame(main, 0)
	assert_eq(line.text, "The party is in Mossy Hollow 3", "another stage")
	sim.expedition.travel.open[&"claypits"] = true
	sim.set_destination(&"claypits", 1)
	var there: bool = step_until(
		sim, func() -> bool: return sim.expedition.place == &"claypits", LIMIT_TICKS_5_MIN
	)
	assert_true(there, "setup: the party went to the Claypits")
	_frame(main, 0)
	assert_eq(
		line.text,
		"The party is in %s" % PlaceText.of(&"claypits", sim.expedition.depth),
		"another area"
	)
	assert_string_contains(line.text, "Claypits")
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_a_figure_answers() -> void:
	var main: Main = await _camp_open(ROOM_SMALL, [&"ranger", &"bard"])
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	var ranger: Hero = main.simulation.party.bench[0]
	assert_eq(shop.page(), ShopWindow.Page.UPGRADES, "setup: on Upgrades")
	var box: Control = scene.figure_boxes[0]
	assert_true(box.is_visible_in_tree(), "setup: the ranger's figure answers")
	assert_true(
		box.get_global_rect().has_point(
			scene.get_global_rect().position + scene.figures[0].position + Vector2(0, -20)
		),
		"its box over the figure"
	)
	# Its tip.
	shop.tip.point_at(box.get_global_rect().get_center())
	shop.tip.advance(UiTip.DELAY + 0.05)
	assert_eq(shop.tip.shown_title(), "Ranger, level %d" % ranger.level, "the class and level")
	assert_eq(shop.tip.shown_text(), "At Camp", "and where it is")
	shop.tip.point_at(UiTip.NOWHERE)
	# A click on the sky does nothing.
	var sky: Vector2 = scene.get_global_rect().position + Vector2(scene.size.x - 60, 30)
	_click_ui(main.ui, sky)
	main.hud.advance(STEP)
	assert_eq(shop.page(), ShopWindow.Page.UPGRADES, "the sky does nothing")
	assert_true(shop.is_open(), "the Camp stays open")
	# A click on the figure shows the Heroes tab.
	_click(main, box)
	assert_eq(shop.page(), ShopWindow.Page.HEROES, "a figure clicked shows the Heroes tab")
	_frame(main, 0)
	await _frames()
	# A tab button still works.
	_click(main, shop.tab_buttons[ShopWindow.Page.COLONY])
	assert_eq(shop.page(), ShopWindow.Page.COLONY, "a tab button still answers")
	main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_a_still_camp() -> void:
	var main: Main = await _camp_open(ROOM_SMALL, [&"ranger", &"bard"])
	var shop: ShopWindow = main.hud.shop
	var scene: CampScene = shop.campsite
	assert_eq(scene.figures.size(), 2, "setup: two at the fire")
	var draws: Array[int] = []
	scene.draw.connect(func() -> void: draws.append(1))
	# Closed: nothing moves, nothing draws.
	shop.close()
	_frame(main, 0)
	await _frames()
	draws.clear()
	var figure: CharacterSprite = scene.figures[0]
	var clock: float = figure._time
	var flame: Texture2D = scene.flame.texture
	var painted: int = scene.backdrops
	await _still_frames(main, 60)
	assert_eq(figure._time, clock, "closed: the figure's clock stands")
	assert_eq(scene.flame.texture, flame, "closed: the flame stands")
	assert_eq(scene.backdrops, painted, "closed: no backdrop painted")
	assert_true(draws.is_empty(), "closed: nothing drawn")
	# Open and quiet: the figures move, the backdrop is not painted again.
	shop.open()
	_frame(main, 0)
	await _frames()
	await _frames()
	draws.clear()
	painted = scene.backdrops
	clock = figure._time
	await _still_frames(main, 60)
	assert_eq(scene.backdrops, painted, "open: no backdrop painted again")
	assert_true(draws.is_empty(), "open: the scene itself not redrawn")
	assert_almost_eq(figure._time - clock, 60 * STEP * CampScene.CALM, 0.001, "open: it breathes")
	main.free()
