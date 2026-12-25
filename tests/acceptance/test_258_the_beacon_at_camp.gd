extends MainFixture
## Acceptance tests for specs/258-the-beacon-at-camp/spec.md, one per requirement.
##
## Each runs the main scene with its processing off, laid out for a chosen room, gives the kiln
## and the Beacon the state it wants by hand (as a save would), opens the Camp and plays it a
## frame at a time.

const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const FIREBRICK: StringName = &"firebrick"
const EMBER_DEEP: StringName = &"ember_deep"
const NAMES: Array[String] = ["Footing", "Tower", "Lamp room", "The light"]
const PARTS: Array[String] = [
	"plot", "stage_1", "stage_2", "stage_3", "stage_4", "beam_0", "beam_1", "beam_2", "beam_3"
]
## An hour of play, in frames of many ticks each.
const HOUR_FRAMES: int = 60
const HOUR_TICKS: int = 36_000

# --- Helpers -------------------------------------------------------------------


## The main scene in [param room], Ember Deep open, the kiln at [param level], the Beacon at
## [param stage] with [param firebrick] in store, the Camp open on [param page] and drawn.
func _beacon_camp(
	room: Vector2i,
	level: int,
	stage: int,
	firebrick: int = 0,
	page: ShopWindow.Page = ShopWindow.Page.UPGRADES
) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[EMBER_DEEP] = true
	if level > 0:
		sim.works.restore_workshop(KILN, level, 0, 0, 0)
	sim.works.great.restore(BEACON, stage)
	sim.works.restore_material(FIREBRICK, firebrick)
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(page)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main


func _beacon_of(main: Main) -> CampBeacon:
	return main.hud.shop.campsite.beacon


static func _beacon_sheet() -> PixelSheet:
	return PixelSheet.load_sheet(CampGreatWork.SHEETS[BEACON])


## The opaque pixels of [param texture].
static func _opaque_count(texture: Texture2D) -> int:
	var bits := BitMap.new()
	bits.create_from_image_alpha(texture.get_image(), 0.0)
	return bits.get_true_bit_count()


## Sprite pixels the part's ink reaches above its sheet's pivot row.
static func _reach(sheet: PixelSheet, part: StringName) -> int:
	var used: Rect2i = sheet.part(part).get_image().get_used_rect()
	return sheet.pivot.y - used.position.y


## Where the opaque pixels of [param sprite] cover, in [param scene]'s own pixels.
static func _inked_rect(sprite: Sprite2D, scene: CampScene) -> Rect2:
	var used: Rect2i = sprite.texture.get_image().get_used_rect()
	var to_scene: Transform2D = scene.get_global_transform().affine_inverse()
	to_scene *= sprite.get_global_transform()
	var corner: Vector2 = to_scene * (sprite.offset + Vector2(used.position))
	var far: Vector2 = to_scene * (sprite.offset + Vector2(used.end))
	return Rect2(corner, far - corner).abs()


## How much larger than at rest the Beacon is: 1 at rest.
static func _beacon_swell(beacon: CampBeacon) -> float:
	return (beacon.body.get_parent() as Node2D).scale.x / CampScene.SCALE


## The Beacon's panel on the Works tab of [param main], the Beacon chosen and drawn.
func _beacon_panel(main: Main) -> GreatWorkPanel:
	main.hud.shop.works.choose(BEACON)
	_frame(main, 0)
	await _frames()
	return main.hud.shop.works.great_work_panel(BEACON)


## Stage row [param index]'s part [param part].
static func _row_part(tab: GreatWorkPanel, index: int, part: String) -> Node:
	return tab.stage_rows[index].find_child(part, true, false)


func _beacon_tip(main: Main, box: Control) -> PackedStringArray:
	var tip: UiTip = main.hud.shop.tip
	tip.point_at(box.get_global_rect().get_center())
	tip.advance(UiTip.DELAY + 0.05)
	var said := PackedStringArray([tip.shown_title(), tip.shown_text()])
	tip.point_at(UiTip.NOWHERE)
	tip.advance(0.0)
	return said


# --- R1 ------------------------------------------------------------------------


func test_r1_its_rows_on_the_works_tab() -> void:
	var def: GreatWorkDef = Content.great_work(BEACON)
	assert_eq(def.stage_names, NAMES, "(the Beacon's stages)")
	assert_eq(def.stage_prices, [20, 120, 300, 720] as Array[int], "(their prices)")
	# Before the kiln is built none of it shows.
	var main: Main = await _beacon_camp(ROOM_LARGE, 0, 0, 0, ShopWindow.Page.WORKS)
	assert_true(main.hud.shop.works.is_visible_in_tree(), "setup: the Works tab shows")
	assert_false(main.hud.shop.works.works_offered().has(BEACON), "no kiln: not offered")
	var tab: GreatWorkPanel = await _beacon_panel(main)
	for part: Control in [tab.heading, tab.stage_label, tab.line]:
		assert_false(part.is_visible_in_tree(), "no kiln: %s hidden" % part.name)
	assert_eq(tab.stage_rows.size(), 4, "a row a stage")
	for row: Control in tab.stage_rows:
		assert_false(row.is_visible_in_tree(), "no kiln: no stage rows")
	main.free()
	# Two built, the Lamp room next, at 0, 30, 290 and 300 firebrick.
	var lines: Dictionary[int, String] = {
		0: "30 more batches.",
		30: "27 more batches.",
		290: "1 more batch.",
		300: "",
	}
	for held: int in lines:
		main = await _beacon_camp(ROOM_LARGE, 1, 2, held, ShopWindow.Page.WORKS)
		tab = await _beacon_panel(main)
		var what: String = "%d firebrick" % held
		_says(tab.heading, "The Beacon", UiColours.BONE, what + ": the heading")
		_says(tab.stage_label, "stage 2 of 4", UiColours.SOFT, what + ": the stage")
		for i: int in 4:
			var at: String = "%s, %s" % [what, NAMES[i]]
			_says(_row_part(tab, i, "Name") as Label, NAMES[i], UiColours.BONE, at + "'s name")
			_says(_row_part(tab, i, "Line") as Label, def.stage_lines[i], UiColours.SOFT, at)
			var tick: CheckMark = _row_part(tab, i, "Check") as CheckMark
			assert_eq(tick.is_visible_in_tree(), i < 2, "%s: a tick while built" % at)
			var later := _row_part(tab, i, "Later") as GreatWorkPanel.LaterPrice
			if i == 3:
				assert_true(later.is_visible_in_tree(), at + ": its price shows")
				assert_eq(later.part.words, "720", at + ": its price")
				var faint: Color = UiColours.colour(UiColours.FAINT)
				assert_eq(later.part.ink_drawn, faint, at + ": its price, faint")
			else:
				assert_false(later.is_visible_in_tree(), "%s: no faint price" % at)
			if i != 2:
				assert_null(tab.stage_buttons[i], "%s: no button" % at)
		var button: UiButton = tab.stage_buttons[2]
		assert_not_null(button, "%s: the Lamp room's button" % what)
		if button != null:
			assert_true(button.is_visible_in_tree(), "%s: it shows" % what)
			assert_false(button is PriceButton, "%s: a plain button, no coin" % what)
			var price: String = "300" if held >= 300 else "%d/300" % held
			assert_eq(
				(button as DraughtsPanel.PourButton).words_drawn, price, "%s: its price" % what
			)
			assert_eq(button.offers, held >= 300, "%s: offering while it can be raised" % what)
			assert_eq(button.disabled, held < 300, "%s: off while it cannot" % what)
		assert_eq(tab.line.text, lines[held], "%s: the line under the rows" % what)
		assert_true(tab.line.is_visible_in_tree(), "%s: the line shows" % what)
		# In the large room all of it shows, alone on the tab and as wide as it.
		var shown: Rect2 = main.hud.shop.works_scroll.get_global_rect().grow(0.5)
		for part: Control in [tab.heading, tab.line, tab.stage_rows[3]]:
			assert_true(shown.encloses(part.get_global_rect()), "%s: %s seen" % [what, part.name])
		var kiln: WorkshopPanel = main.hud.shop.works.workshop_panel(KILN)
		assert_false(kiln.is_visible_in_tree(), "%s: alone" % what)
		var row: Rect2 = tab.stage_rows[0].get_global_rect()
		var last: Rect2 = tab.stage_rows[-1].get_global_rect()
		assert_eq(last.end.x - row.position.x, ShopWindow.WIDE, "%s: track spans the tab" % what)
		main.free()
	# None built: stage 0 of 4, the Footing's button.
	main = await _beacon_camp(ROOM_LARGE, 1, 0, 0, ShopWindow.Page.WORKS)
	tab = await _beacon_panel(main)
	_says(tab.stage_label, "stage 0 of 4", UiColours.SOFT, "none built")
	var footing := tab.stage_buttons[0] as DraughtsPanel.PourButton
	assert_eq(footing.words_drawn, "0/20", "none built: the Footing's price")
	assert_eq(tab.line.text, "2 more batches. " + GreatWorkPanel.TRADER_LINE, "none built")
	main.free()
	# All built: every tick, no button, no line.
	main = await _beacon_camp(ROOM_LARGE, 1, 4, 0, ShopWindow.Page.WORKS)
	tab = await _beacon_panel(main)
	_says(tab.stage_label, "stage 4 of 4", UiColours.SOFT, "all built")
	for i: int in 4:
		assert_true((_row_part(tab, i, "Check") as CheckMark).is_visible_in_tree(), "ticked")
		assert_null(tab.stage_buttons[i], "all built: no button")
	assert_false(tab.line.is_visible_in_tree(), "all built: no line")
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_asking() -> void:
	var main: Main = await _beacon_camp(ROOM_LARGE, 1, 2, 310, ShopWindow.Page.WORKS)
	var sim: Simulation = main.simulation
	var tab: GreatWorkPanel = await _beacon_panel(main)
	var button: UiButton = tab.stage_buttons[2]
	_click_on(main, button)
	_click_on(main, button)
	assert_eq(sim.works._asked.size(), 1, "one raise asked")
	_frame(main, 1)
	assert_eq(sim.works.stage(BEACON), 3, "the Lamp room is built")
	assert_eq(sim.works.material(FIREBRICK), 10, "paid once")
	# Off: nothing asked.
	_frame(main, 0)
	button = tab.stage_buttons[3]
	assert_true(button.disabled, "(10 of 720: off)")
	_click_on(main, button)
	button.pressed.emit()
	assert_eq(sim.works._asked.size(), 0, "an off button asks nothing")
	_frame(main, 1)
	assert_eq(sim.works.stage(BEACON), 3, "nothing raised")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_it_stands_in_the_camp() -> void:
	var sheet: PixelSheet = _beacon_sheet()
	assert_not_null(sheet, "the sheet is baked")
	if sheet == null:
		return
	for part: String in PARTS:
		assert_true(sheet.has_part(StringName(part)), "the sheet has %s" % part)
	# Nothing stands while the kiln is not built.
	var main: Main = await _beacon_camp(ROOM_SMALL, 0, 0)
	var beacon: CampBeacon = _beacon_of(main)
	assert_not_null(beacon, "the scene has its Beacon")
	if beacon == null:
		main.free()
		return
	assert_false(beacon.body.is_visible_in_tree(), "no kiln: nothing stands")
	main.free()
	# Each look plainly more than the last, the last the tallest thing in the camp.
	var looks: Array[StringName] = [&"plot", &"stage_1", &"stage_2", &"stage_3", &"stage_4"]
	var counts: Array[int] = []
	for look: StringName in looks:
		counts.append(_opaque_count(sheet.part(look)))
	for i: int in range(1, looks.size()):
		assert_gt(
			counts[i], counts[i - 1] + 30, "%s plainly more than %s" % [looks[i], looks[i - 1]]
		)
	var tallest: int = _reach(sheet, &"stage_4")
	var kiln_sheet := String(CampWorkshop.row_of(KILN).sheet)
	var others: Dictionary[String, PixelSheet] = {
		kiln_sheet: PixelSheet.load_sheet(kiln_sheet),
		String(CampScene.TENT_SHEET): PixelSheet.load_sheet(String(CampScene.TENT_SHEET)),
		String(CampScene.FIRE_SHEET): PixelSheet.load_sheet(String(CampScene.FIRE_SHEET)),
		String(CampThings.SHEET): PixelSheet.load_sheet(String(CampThings.SHEET)),
	}
	for path: String in others:
		var other: PixelSheet = others[path]
		for part: String in other.part_names:
			# The colony's banner is a cloth on a pole, not a thing standing: it may rise higher.
			if part.begins_with("colony_banner"):
				continue
			var reach: int = _reach(other, StringName(part))
			assert_gt(tallest, reach, "the Beacon taller than %s's %s" % [path.get_file(), part])
	# The look of each state, inside its room in both rooms.
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		for stage: int in 5:
			main = await _beacon_camp(room, 1, stage)
			beacon = _beacon_of(main)
			var scene: CampScene = main.hud.shop.campsite
			var what: String = "%s stage %d" % [room, stage]
			assert_true(beacon.body.is_visible_in_tree(), "%s: it stands" % what)
			assert_eq(beacon.body.texture, sheet.part(looks[stage]), "%s: its look" % what)
			var at: Vector2 = scene.place_of(BEACON)
			var half: float = 20.0 * CampScene.SCALE
			var least_top: float = at.y - (CampScene.LEAST_TALL - CampScene.GROUND_RISE)
			var rect: Rect2 = _inked_rect(beacon.body, scene)
			assert_gte(rect.position.x, at.x - half, "%s: in its room" % what)
			assert_lte(rect.end.x, at.x + half, "%s: in its room" % what)
			assert_almost_eq(rect.end.y, at.y + CampScene.SCALE, 0.01, "%s: on the ground" % what)
			assert_gte(rect.position.y, least_top, "%s: under the least height" % what)
			main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_the_light() -> void:
	var sheet: PixelSheet = _beacon_sheet()
	var main: Main = await _beacon_camp(ROOM_SMALL, 1, 3)
	var beacon: CampBeacon = _beacon_of(main)
	assert_false(beacon.beam.is_visible_in_tree(), "stage 3: no beam")
	for i: int in 30:
		_frame(main, 0)
	assert_false(beacon.beam.is_visible_in_tree(), "stage 3: still no beam")
	main.free()
	main = await _beacon_camp(ROOM_SMALL, 1, 4)
	beacon = _beacon_of(main)
	var scene: CampScene = main.hud.shop.campsite
	assert_true(beacon.beam.is_visible_in_tree(), "stage 4: the beam")
	var frames: Array[Texture2D] = []
	for i: int in 4:
		frames.append(sheet.part(StringName("beam_%d" % i)))
	assert_true(beacon.beam.texture in frames, "a frame of the beam")
	# Over the sky (the scene's own drawing) and under the figures, tents and fire.
	assert_lt(beacon.get_index(), scene.tents[0].get_index(), "under the tents")
	assert_lt(beacon.get_index(), scene.flame.get_index(), "under the fire")
	# Its frame changes within a second; four seconds show all four, a little over a change a second.
	var before: Texture2D = beacon.beam.texture
	var changed: bool = false
	for i: int in 60:
		_frame(main, 0)
		changed = changed or beacon.beam.texture != before
	assert_true(changed, "the beam's frame changes within a second")
	var seen: Dictionary[Texture2D, int] = {}
	var changes: int = 0
	var last: Texture2D = beacon.beam.texture
	for i: int in 240:
		_frame(main, 0)
		seen[beacon.beam.texture] = 1
		if beacon.beam.texture != last:
			changes += 1
			last = beacon.beam.texture
	assert_eq(seen.size(), 4, "four frames in four seconds")
	assert_between(changes, 4, 6, "a little over a change a second")
	# The lamp's glow pulses with it: the glow about the lamp differs between frames.
	var glows: Dictionary[int, int] = {}
	for frame: Texture2D in frames:
		glows[_opaque_count(frame)] = 1
	assert_gt(glows.size(), 1, "the frames' glow is not all one")
	# Closed: it stands.
	main.hud.shop.close()
	_frame(main, 0)
	before = beacon.beam.texture
	for i: int in 90:
		_frame(main, 0)
	assert_eq(beacon.beam.texture, before, "closed: the beam stands")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_stage_built_is_seen() -> void:
	var sheet: PixelSheet = _beacon_sheet()
	var def: GreatWorkDef = Content.great_work(BEACON)
	var main: Main = await _beacon_camp(ROOM_SMALL, 1, 1, 1000)
	var sim: Simulation = main.simulation
	var beacon: CampBeacon = _beacon_of(main)
	var moment: UiMoment = main.hud.shop.moment
	assert_not_null(moment, "setup: the window's moment")
	sim.works.raise(BEACON)
	_frame(main, 1)
	assert_eq(sim.works.stage(BEACON), 2, "setup: the Tower raised")
	assert_eq(beacon.body.texture, sheet.part(&"stage_2"), "the new look at once")
	assert_true(moment.holds("Tower"), "a banner headed with the stage's name")
	var most: float = _beacon_swell(beacon)
	var seconds: float = STEP
	var line_seen: String = ""
	while seconds < 0.3 - STEP:
		_frame(main, 0)
		seconds += STEP
		most = maxf(most, _beacon_swell(beacon))
		if moment.shown_headline() == "Tower":
			line_seen = moment.banner_line.text
	assert_gt(most, 1.1, "it swells within 0.3 s")
	for i: int in 3:
		_frame(main, 0)
	assert_eq(_beacon_swell(beacon), 1.0, "and is back after")
	for i: int in 120:
		if moment.shown_headline() == "Tower":
			line_seen = moment.banner_line.text
		_frame(main, 0, STEP, [&"hud", &"moment"])
	# The banner breaks a long line where it wraps.
	assert_eq(line_seen.replace("\n", " "), def.stage_lines[1], "the stage's line under it")
	# Stale: the truth, no swell, no banner.
	sim.works.raise(BEACON)
	_frame(main, 300)
	assert_eq(sim.works.stage(BEACON), 3, "setup: a stale Lamp room")
	assert_eq(beacon.body.texture, sheet.part(&"stage_3"), "the truth shows")
	assert_false(moment.holds("Lamp room"), "no banner for a stale stage")
	for i: int in 20:
		assert_eq(_beacon_swell(beacon), 1.0, "no swell for a stale stage")
		_frame(main, 0)
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_it_answers_the_mouse() -> void:
	var main: Main = await _beacon_camp(ROOM_SMALL, 1, 2)
	var shop: ShopWindow = main.hud.shop
	var beacon: CampBeacon = _beacon_of(main)
	await _frames()
	assert_true(beacon.box.is_visible_in_tree(), "setup: the Beacon answers")
	assert_eq(
		_beacon_tip(main, beacon.box),
		PackedStringArray(
			["The Beacon", "Stage 2 of 4: Tower. Next: Lamp room for 300 firebrick."]
		),
		"the tip at stage 2"
	)
	_click(main, beacon.box)
	assert_eq(shop.page(), ShopWindow.Page.WORKS, "a click shows the Works tab")
	main.free()
	# The plot answers too.
	main = await _beacon_camp(ROOM_SMALL, 1, 0)
	shop = main.hud.shop
	beacon = _beacon_of(main)
	await _frames()
	assert_eq(
		_beacon_tip(main, beacon.box),
		PackedStringArray(["The Beacon", "Stage 0 of 4. Next: Footing for 20 firebrick."]),
		"the plot's tip"
	)
	_click(main, beacon.box)
	assert_eq(shop.page(), ShopWindow.Page.WORKS, "the plot clicked shows the Works tab")
	main.free()


# --- R7 ------------------------------------------------------------------------


func test_r7_cheap_and_nothing_counted() -> void:
	var main: Main = await _beacon_camp(ROOM_SMALL, 1, 4)
	var shop: ShopWindow = main.hud.shop
	var beacon: CampBeacon = _beacon_of(main)
	var given: Array[String] = []
	for sprite: Sprite2D in [beacon.body, beacon.beam]:
		sprite.texture_changed.connect(func() -> void: given.append(sprite.name))
	shop.close()
	_frame(main, 0)
	await _frames()
	given.clear()
	var advances: int = beacon.advances
	var shown: int = beacon.shown
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(beacon.advances, advances, "closed: nothing advanced")
	assert_eq(beacon.shown, shown, "closed: nothing shown anew")
	assert_eq(given, [] as Array[String], "closed: no texture or frame set")
	main.free()
	# Open, at rest below stage 4: nothing is set again.
	main = await _beacon_camp(ROOM_SMALL, 1, 3, 20)
	beacon = _beacon_of(main)
	given.clear()
	for sprite: Sprite2D in [beacon.body, beacon.beam]:
		sprite.texture_changed.connect(func() -> void: given.append(sprite.name))
	shown = beacon.shown
	advances = beacon.advances
	var holder: Node2D = beacon.body.get_parent() as Node2D
	var scale: Vector2 = holder.scale
	for i: int in 60:
		_frame(main, 0)
	assert_gt(beacon.advances, advances, "(open: it is advanced)")
	assert_eq(beacon.shown, shown, "at rest: nothing shown anew")
	assert_eq(given, [] as Array[String], "at rest: no texture set")
	assert_eq(holder.scale, scale, "at rest: no swell")
	main.free()
	# An hour with the Camp open counts what an hour closed does.
	var hashes: Array[int] = []
	for camp_open: bool in [true, false]:
		main = _main(ROOM_SMALL)
		var sim: Simulation = main.simulation
		sim.expedition.travel.open[EMBER_DEEP] = true
		sim.works.restore_workshop(KILN, 4, 4, 100, 30)
		sim.works.great.restore(BEACON, 3)
		sim.works.restore_material(FIREBRICK, 140)
		if camp_open:
			main.ui.windows.open_window(ShopWindow.ID)
		for i: int in HOUR_FRAMES:
			_frame(main, HOUR_TICKS / HOUR_FRAMES)
		assert_eq(main.hud.shop.is_open(), camp_open, "setup: the Camp open is %s" % camp_open)
		if camp_open:
			assert_true(_beacon_of(main).body.visible, "setup: the Beacon shows")
		hashes.append(sim.state_hash())
		main.free()
	assert_eq(hashes[0], hashes[1], "an hour with the Camp open counts what one without does")
