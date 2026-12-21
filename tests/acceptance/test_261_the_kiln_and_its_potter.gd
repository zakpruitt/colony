extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/261-the-kiln-and-its-potter/spec.md, one per requirement.
##
## Each runs the main scene with its processing off, laid out for a chosen room, gives the kiln
## the state it wants by hand (as a save would), opens the Camp and plays it a frame at a time.

const KILN: StringName = &"kiln"
const EMBER_DEEP: StringName = &"ember_deep"
const RICH: int = 1_000_000_000
## Real seconds of a batch left that read "0:48".
const LEFT_048: float = 48 * 60.0
## Ticks a firing batch has left that no test plays through.
const LONG: int = 1_000_000
## An hour of play, in frames of many ticks each.
const HOUR_FRAMES: int = 60
const HOUR_TICKS: int = 36_000

# --- Helpers -------------------------------------------------------------------


## The main scene in [param room], Ember Deep open, the kiln at [param level] holding
## [param held] batches (the one firing with [param left] ticks to go) and having fired
## [param fired], the Camp open and drawn.
func _camp_with(
	room: Vector2i, level: int, held: int = 0, fired: int = 0, left: int = LONG
) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[EMBER_DEEP] = true
	if level > 0:
		sim.works.restore_workshop(KILN, level, held, left, fired)
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()
	return main


func _kiln_of(main: Main) -> CampWorkshop:
	return main.hud.shop.campsite.kiln


static func _kiln_sheet() -> PixelSheet:
	return PixelSheet.load_sheet(String(CampKiln.SHEET))


## The opaque pixels of [param texture].
static func _inked_pixels(texture: Texture2D) -> int:
	var image: Image = texture.get_image()
	var count: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				count += 1
	return count


## Where the opaque pixels of [param sprite] cover, in [param scene]'s own pixels.
static func _inked_rect(sprite: Sprite2D, scene: CampScene) -> Rect2:
	var used: Rect2i = sprite.texture.get_image().get_used_rect()
	var to_scene: Transform2D = scene.get_global_transform().affine_inverse()
	to_scene *= sprite.get_global_transform()
	var corner: Vector2 = to_scene * (sprite.offset + Vector2(used.position))
	var far: Vector2 = to_scene * (sprite.offset + Vector2(used.end))
	return Rect2(corner, far - corner).abs()


## How much larger than at rest the kiln is: 1 at rest.
static func _swell_of(kiln: CampWorkshop) -> float:
	return (kiln.body.get_parent() as Node2D).scale.x / CampScene.SCALE


## The seconds, from now, at which [param potter] begins an attack over [param seconds] of
## frames of [param main].
func _attack_starts(main: Main, potter: CharacterSprite, seconds: float) -> Array[float]:
	var starts: Array[float] = []
	var was: bool = potter.is_attacking()
	for i: int in roundi(seconds / STEP):
		_frame(main, 0)
		var now: bool = potter.is_attacking()
		if now and not was:
			starts.append((i + 1) * STEP)
		was = now
	return starts


## Plays a fresh fired batch's puff at [param level] in [param room] to its end: its first
## frame on the smoke, every frame inside the scene and under its least height.
func _check_puff(room: Vector2i, level: int) -> void:
	var main: Main = await _camp_with(room, level, 1, 0, 1)
	var kiln: CampWorkshop = _kiln_of(main)
	var scene: CampScene = main.hud.shop.campsite
	var what: String = "%s level %d" % [room, level]
	var smoke: Rect2 = _inked_rect(kiln.smoke, scene)
	_frame(main, 1)
	assert_true(kiln.puff.visible, "%s: a puff" % what)
	assert_true(
		_inked_rect(kiln.puff, scene).intersects(smoke), "%s: it starts on the smoke" % what
	)
	var at: Vector2 = scene.place_of(KILN)
	var least_top: float = at.y - (CampScene.LEAST_TALL - CampScene.GROUND_RISE)
	var frames: int = 0
	while kiln.puff.visible and frames < 120:
		var rect: Rect2 = _inked_rect(kiln.puff, scene)
		assert_true(
			Rect2(Vector2.ZERO, scene.size).encloses(rect), "%s: %s in the scene" % [what, rect]
		)
		assert_gte(rect.position.y, least_top, "%s: under the least height" % what)
		_frame(main, 0)
		frames += 1
	assert_false(kiln.puff.visible, "%s: and gone" % what)
	main.free()


func _kiln_tip(main: Main, box: Control) -> PackedStringArray:
	var tip: UiTip = main.hud.shop.tip
	tip.point_at(box.get_global_rect().get_center())
	tip.advance(UiTip.DELAY + 0.05)
	var said := PackedStringArray([tip.shown_title(), tip.shown_text()])
	tip.point_at(UiTip.NOWHERE)
	tip.advance(0.0)
	return said


# --- R1 ------------------------------------------------------------------------


func test_r1_four_looks() -> void:
	var sheet: PixelSheet = _kiln_sheet()
	assert_not_null(sheet, "the sheet is baked")
	if sheet == null:
		return
	for part: String in [
		"kiln_1",
		"kiln_2",
		"kiln_3",
		"kiln_4",
		"door_lit",
		"smoke_0",
		"smoke_1",
		"smoke_2",
		"smoke_3",
		"soot",
		"lintel",
		"trim",
	]:
		assert_true(sheet.has_part(StringName(part)), "the sheet has %s" % part)
	# Nothing stands while it is not built.
	var main: Main = await _camp_with(ROOM_SMALL, 0)
	var kiln: CampWorkshop = _kiln_of(main)
	assert_not_null(kiln, "the scene has its kiln")
	if kiln == null:
		main.free()
		return
	assert_false(kiln.body.is_visible_in_tree(), "not built: nothing stands")
	main.free()
	# Each look plainly more than the last.
	var counts: Array[int] = []
	for look: int in [1, 2, 3, 4]:
		counts.append(_inked_pixels(sheet.part(StringName("kiln_%d" % look))))
	for i: int in [1, 2, 3]:
		assert_gt(counts[i], counts[i - 1], "look %d more than look %d" % [i + 1, i])
	# The fire door at the same place in all four: every lit pixel over the look's own.
	var lit: Image = sheet.part(&"door_lit").get_image()
	for look: int in [1, 2, 3, 4]:
		var drawn: Image = sheet.part(StringName("kiln_%d" % look)).get_image()
		var over: bool = true
		for y: int in lit.get_height():
			for x: int in lit.get_width():
				if lit.get_pixel(x, y).a > 0.0 and drawn.get_pixel(x, y).a == 0.0:
					over = false
		assert_true(over, "look %d has its door under the lit door" % look)
	# The part of each level, inside its room in both rooms, smoke and all.
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		for level: int in [1, 2, 3, 4]:
			main = await _camp_with(room, level, 1)
			kiln = _kiln_of(main)
			var scene: CampScene = main.hud.shop.campsite
			var what: String = "%s level %d" % [room, level]
			assert_true(kiln.body.is_visible_in_tree(), "%s: it stands" % what)
			assert_eq(kiln.body.texture, sheet.part(StringName("kiln_%d" % level)), what)
			var at: Vector2 = scene.place_of(KILN)
			var half: float = 24.0 * CampScene.SCALE
			var least_top: float = at.y - (CampScene.LEAST_TALL - CampScene.GROUND_RISE)
			for sprite: Sprite2D in [kiln.body, kiln.door, kiln.smoke]:
				assert_true(sprite.is_visible_in_tree(), "%s: %s shows" % [what, sprite.name])
				var rect: Rect2 = _inked_rect(sprite, scene)
				assert_gte(rect.position.x, at.x - half, "%s: %s in its room" % [what, sprite.name])
				assert_lte(rect.end.x, at.x + half, "%s: %s in its room" % [what, sprite.name])
				# The bottom row stands on the ground line, a pixel deep.
				var foot: float = at.y + CampScene.SCALE + 0.01
				assert_lte(rect.end.y, foot, "%s: %s on the ground" % [what, sprite.name])
				assert_gte(
					rect.position.y,
					least_top,
					"%s: %s under the least height" % [what, sprite.name]
				)
			main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_firing_is_seen() -> void:
	var sheet: PixelSheet = _kiln_sheet()
	var main: Main = await _camp_with(ROOM_SMALL, 2, 0)
	var sim: Simulation = main.simulation
	var kiln: CampWorkshop = _kiln_of(main)
	assert_true(sim.works.idle(KILN), "setup: idle")
	assert_false(kiln.door.is_visible_in_tree(), "idle: the door is dark")
	assert_false(kiln.smoke.is_visible_in_tree(), "idle: no smoke")
	# A batch queued: on the next refresh, the door glows and smoke rises.
	sim.works.restore_workshop(KILN, 2, 1, LONG, 0)
	_frame(main, 0)
	assert_true(kiln.door.is_visible_in_tree(), "firing: the door glows")
	assert_eq(kiln.door.texture, sheet.part(&"door_lit"), "the lit door")
	assert_true(kiln.smoke.is_visible_in_tree(), "firing: smoke")
	var frames: Array[Texture2D] = []
	for i: int in 4:
		frames.append(sheet.part(StringName("smoke_%d" % i)))
	var before: Texture2D = kiln.smoke.texture
	assert_true(before in frames, "a frame of the smoke")
	var changed: bool = false
	for i: int in 15:
		_frame(main, 0)
		changed = changed or kiln.smoke.texture != before
	assert_true(changed, "the smoke's frame changes within a quarter second")
	# A second of smoke shows each frame, four a second.
	var seen: Dictionary[Texture2D, int] = {}
	var changes: int = 0
	var last: Texture2D = kiln.smoke.texture
	for i: int in 60:
		_frame(main, 0)
		seen[kiln.smoke.texture] = 1
		if kiln.smoke.texture != last:
			changes += 1
			last = kiln.smoke.texture
	assert_eq(seen.size(), 4, "four frames in a second")
	assert_between(changes, 3, 5, "about four changes a second")
	# Idle again.
	sim.works.restore_workshop(KILN, 2, 0, 0, 1)
	_frame(main, 0)
	assert_false(kiln.door.is_visible_in_tree(), "idle again: dark")
	assert_false(kiln.smoke.is_visible_in_tree(), "idle again: no smoke")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_use_adds_finish() -> void:
	var sheet: PixelSheet = _kiln_sheet()
	var names: Array[StringName] = [&"soot", &"lintel", &"trim"]
	var cases: Dictionary[int, int] = {24: 0, 25: 1, 100: 2, 400: 3}
	for fired: int in cases:
		for level: int in [1, 4]:
			var main: Main = await _camp_with(ROOM_SMALL, level, 0, fired)
			var kiln: CampWorkshop = _kiln_of(main)
			assert_eq(main.simulation.works.finish(KILN), cases[fired], "setup: finish")
			assert_eq(kiln.finish.size(), 3, "three finish parts")
			for i: int in kiln.finish.size():
				var part: Sprite2D = kiln.finish[i]
				assert_eq(part.texture, sheet.part(names[i]), "%s's part" % names[i])
				assert_eq(
					part.is_visible_in_tree(),
					i < cases[fired],
					(
						"%d fired, level %d: %s shown is %s"
						% [fired, level, names[i], i < cases[fired]]
					)
				)
			main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_the_potter() -> void:
	var main: Main = await _camp_with(ROOM_SMALL, 2, 1)
	assert_null(_kiln_of(main).keeper, "level 2: no potter")
	main.free()
	main = await _camp_with(ROOM_SMALL, 3, 1)
	var kiln: CampWorkshop = _kiln_of(main)
	var potter: CharacterSprite = kiln.keeper
	assert_not_null(potter, "level 3: the potter")
	if potter == null:
		main.free()
		return
	assert_true(potter.is_visible_in_tree(), "he stands")
	var door_x: float = _inked_rect(kiln.door, main.hud.shop.campsite).get_center().x
	assert_gt(potter.position.x, door_x, "he stands right of the door")
	assert_eq(potter.seat.facing, -1, "facing it")
	# Firing: he works within 2.5 s, and again every 2.5 s.
	var starts: Array[float] = _attack_starts(main, potter, CampWorkshop.WORK_EVERY * 2.0 + 0.5)
	assert_gte(starts.size(), 2, "strokes while firing: %s" % [starts])
	if starts.size() >= 2:
		assert_lte(starts[0], CampWorkshop.WORK_EVERY, "the first within 2.5 s")
		assert_almost_eq(starts[1] - starts[0], CampWorkshop.WORK_EVERY, STEP * 1.5, "2.5 s apart")
	# Idle: none in ten seconds, and he moves at CALM.
	main.simulation.works.restore_workshop(KILN, 3, 0, 0, 1)
	_frame(main, 0)
	for i: int in 120:
		_frame(main, 0)
	var clock: float = potter._time
	var idle_starts: Array[float] = _attack_starts(main, potter, 10.0)
	assert_eq(idle_starts, [] as Array[float], "no attack in 10 s idle")
	assert_almost_eq(potter._time - clock, 600 * STEP * CampScene.CALM, 0.001, "at CALM")
	# Closed: his clock stands.
	main.hud.shop.close()
	_frame(main, 0)
	clock = potter._time
	for i: int in 60:
		_frame(main, 0)
	assert_eq(potter._time, clock, "closed: his clock stands")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_they_answer_the_mouse() -> void:
	var main: Main = await _camp_with(ROOM_SMALL, 3, 2, 0, GamePace.ticks_in(LEFT_048))
	var shop: ShopWindow = main.hud.shop
	var kiln: CampWorkshop = _kiln_of(main)
	await _frames()
	assert_true(kiln.box.is_visible_in_tree(), "setup: the kiln answers")
	assert_eq(
		_kiln_tip(main, kiln.box),
		PackedStringArray(["Kiln, Potter", "Firing a batch, done in 0:48, 1 more waiting"]),
		"the kiln firing"
	)
	main.simulation.works.restore_workshop(KILN, 2, 0, 0, 1)
	_frame(main, 0)
	await _frames()
	assert_eq(_kiln_tip(main, kiln.box), PackedStringArray(["Kiln, Woodpile", "Idle"]), "idle")
	main.simulation.works.restore_workshop(KILN, 3, 0, 0, 1)
	_frame(main, 0)
	await _frames()
	assert_true(kiln.keeper_box.is_visible_in_tree(), "setup: the potter answers")
	assert_eq(
		_kiln_tip(main, kiln.keeper_box),
		PackedStringArray(["The potter", "Keeps the kiln: a batch takes 1:30"]),
		"the potter"
	)
	# A click on either shows the Works tab.
	for box: Control in [kiln.box, kiln.keeper_box]:
		shop.set_page(ShopWindow.Page.UPGRADES)
		_frame(main, 0)
		_click(main, box)
		assert_eq(shop.page(), ShopWindow.Page.WORKS, "%s: the Works tab" % box.name)
	main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_a_level_bought_is_seen() -> void:
	var sheet: PixelSheet = _kiln_sheet()
	var main: Main = await _camp_with(ROOM_SMALL, 1)
	var sim: Simulation = main.simulation
	var kiln: CampWorkshop = _kiln_of(main)
	sim.party.gold = RICH
	sim.works.build(KILN)
	_frame(main, 1)
	assert_eq(sim.works.level(KILN), 2, "setup: level 2 bought")
	assert_eq(kiln.body.texture, sheet.part(&"kiln_2"), "the new look at once")
	var most: float = _swell_of(kiln)
	var seconds: float = STEP
	while seconds < 0.3 - STEP:
		_frame(main, 0)
		seconds += STEP
		most = maxf(most, _swell_of(kiln))
	assert_gt(most, 1.1, "it swells within 0.3 s")
	for i: int in 3:
		_frame(main, 0)
	assert_eq(_swell_of(kiln), 1.0, "and is back after")
	# Stale: the truth, no swell.
	sim.works.build(KILN)
	_frame(main, 300)
	assert_eq(sim.works.level(KILN), 3, "setup: a stale level 3")
	assert_eq(kiln.body.texture, sheet.part(&"kiln_3"), "the truth shows")
	for i: int in 20:
		assert_eq(_swell_of(kiln), 1.0, "no swell for a stale level")
		_frame(main, 0)
	# A batch fired, heard fresh: one larger puff.
	sim.works.restore_workshop(KILN, 3, 1, 1, 0)
	_frame(main, 0)
	assert_false(kiln.puff.visible, "setup: no puff")
	_frame(main, 1)
	assert_eq(sim.works.fired(KILN), 1, "setup: a batch fired")
	assert_true(kiln.puff.visible, "a puff")
	assert_gt(kiln.puff.scale.x, kiln.smoke.scale.x, "larger than the smoke")
	for i: int in 120:
		_frame(main, 0)
	assert_false(kiln.puff.visible, "and gone")
	# Fired, stale: no puff.
	sim.works.restore_workshop(KILN, 3, 1, 1, 1)
	_frame(main, 300)
	assert_eq(sim.works.fired(KILN), 2, "setup: a stale batch fired")
	for i: int in 20:
		assert_false(kiln.puff.visible, "no puff for a stale batch")
		_frame(main, 0)
	main.free()
	# The puff rises from the smoke and stays in the scene.
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		for level: int in [1, 4]:
			await _check_puff(room, level)


# --- R7 ------------------------------------------------------------------------


func test_r7_cheap_and_nothing_counted() -> void:
	var main: Main = await _camp_with(ROOM_SMALL, 4, 2)
	var shop: ShopWindow = main.hud.shop
	var kiln: CampWorkshop = _kiln_of(main)
	var given: Array[String] = []
	for sprite: Sprite2D in [kiln.body, kiln.door, kiln.smoke, kiln.puff]:
		sprite.texture_changed.connect(func() -> void: given.append(sprite.name))
	shop.close()
	_frame(main, 0)
	await _frames()
	given.clear()
	var advances: int = kiln.advances
	var clock: float = kiln.keeper._time
	var smoke: Texture2D = kiln.smoke.texture
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(kiln.advances, advances, "closed: nothing advanced")
	assert_eq(kiln.keeper._time, clock, "closed: the potter stands")
	assert_eq(kiln.smoke.texture, smoke, "closed: the smoke stands")
	assert_eq(given, [] as Array[String], "closed: no texture or frame set")
	main.free()
	# An hour with the Camp open counts what an hour closed does.
	var hashes: Array[int] = []
	for camp_open: bool in [true, false]:
		main = _main(ROOM_SMALL)
		var sim: Simulation = main.simulation
		sim.expedition.travel.open[EMBER_DEEP] = true
		sim.works.restore_workshop(KILN, 4, 4, 100, 30)
		if camp_open:
			main.ui.windows.open_window(ShopWindow.ID)
		for i: int in HOUR_FRAMES:
			_frame(main, HOUR_TICKS / HOUR_FRAMES)
		assert_eq(main.hud.shop.is_open(), camp_open, "setup: the Camp open is %s" % camp_open)
		if camp_open:
			assert_true(_kiln_of(main).body.visible, "setup: the kiln shows")
		hashes.append(sim.state_hash())
		main.free()
	assert_eq(hashes[0], hashes[1], "an hour with the Camp open counts what one without does")
