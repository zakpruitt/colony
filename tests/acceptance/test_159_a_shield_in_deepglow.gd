extends "res://tests/support/hud_fixture.gd"
## Spec 159: a shield in Deepglow. A shielded fighter has a thin dome over it in its own colours,
## whole with a glint, then dashed, then dotted and dim as the shield is used, and a shield used up
## breaks into motes.
##
## Each test builds a World on a seeded simulation (the starting four in Mossy Hollow) with the
## CombatEffects on it, both their _process off, feeds events through World.sim_event and steps
## the effects with advance. Headless Godot still calls _draw, so the tests read the words
## StatusMarks noted and the pixels it recorded painting ([member StatusMarks.recorded]).

const SEED: int = 1
const FRAME: float = 1.0 / 60.0
const KNIGHT: int = 1
const MAGE: int = 3
const AREA: StringName = &"mossy_hollow"
## Ids for monsters a test puts in the world itself, far enough apart that their wards do not meet.
const BAT: int = 950
const SLIME: int = 951
## An ability whose first status is a shield measured by its bearer's health, so the shield's
## strength, and the share of it left, can be known.
const SHIELDING: StringName = &"ember_guard"
## A status's length in ticks, long enough not to time out during a test.
const LONG: int = 6000
const SIDE: int = 3
const OVER: int = 3
## An event's tick unless a test gives one: the simulation's own, now.
const NOW: int = -(1 << 40)
const WORDS: Array[String] = ["ward:whole", "ward:worn", "ward:thin"]


func before_each() -> void:
	_sim = Simulation.new(SEED)
	_build_world()
	_marks().recording = true


# --- Helpers -------------------------------------------------------------------


func _marks() -> StatusMarks:
	return _fx.ability_effects.marks


func _hear_ward(
	kind: SimEvent.Kind,
	target: int,
	status: int = -1,
	amount: int = 0,
	flag: bool = false,
	tick: int = NOW
) -> void:
	var event := SimEvent.new(
		kind, _sim.tick if tick == NOW else tick, KNIGHT, target, amount, flag
	)
	event.status = status
	if kind == SimEvent.Kind.STATUS_BEGAN or kind == SimEvent.Kind.STATUS_ENDED:
		event.ability_id = SHIELDING if status == AbilityEffect.Status.SHIELDED else &""
	_world.sim_event.emit(event)


func _shield(id: int, tick: int = NOW) -> void:
	_hear_ward(SimEvent.Kind.STATUS_BEGAN, id, AbilityEffect.Status.SHIELDED, LONG, false, tick)


## A blow on fighter [param id]'s shield that leaves [param left] of it.
func _wear_to(id: int, left: float, tick: int = NOW) -> void:
	var shield: ShownStatus = _marks().book.find(id, AbilityEffect.Status.SHIELDED)
	var taken: int = roundi(shield.amount - shield.full * left)
	_hear_ward(SimEvent.Kind.MISSED, id, -1, taken, true, tick)


## Moves the effects on by [param seconds] and lets the marks draw.
func _let_draw(seconds: float = FRAME) -> void:
	_fx.advance(seconds)
	await get_tree().process_frame


## Monster [param monster_id] put in the world as fighter [param id], [param tiles] ahead of the
## Knight on the heroes' floor.
func _set_monster_at(monster_id: StringName, id: int, tiles: float) -> CharacterSprite:
	var def: MonsterDef = Content.monster(monster_id)
	var fighter: Combatant = Combatant.from_monster(def, 1, id)
	fighter.x = _sim.party.heroes[0].combatant().x + tiles
	_world._add_monster(fighter, _world.feet_position(KNIGHT).y)
	return _world.character(id)


func _body_box(id: int) -> Rect2i:
	var body: Rect2 = SpriteBounds.body_rect(_world.character(id))
	return Rect2i(Vector2i(body.position.round()), Vector2i(body.size.round()))


## The pixels painted around fighter [param id]'s body (its ward's reach and a margin), by place.
func _painted_near(id: int) -> Dictionary[Vector2i, Color]:
	var body: Rect2i = _body_box(id)
	var reach := Rect2i(body.position - Vector2i(SIDE + 2, OVER + 2), body.size + Vector2i(10, 10))
	var found: Dictionary[Vector2i, Color] = {}
	for at: Vector2i in _marks().recorded:
		if reach.has_point(at):
			found[at] = _marks().recorded[at]
	return found


## Fighter [param id]'s arc's pixels, from its left end over the top to its right end.
func _arc_points(id: int) -> Array[Vector2i]:
	var body: Rect2i = _body_box(id)
	var origin: Vector2i = body.position - Vector2i(SIDE, OVER)
	var found: Array[Vector2i] = []
	for at: Vector2 in WardArc.of(body.size).points:
		found.append(origin + Vector2i(at))
	return found


## Checks the shape of fighter [param id]'s ward as painted now.
func _check_dome(id: int, label: String) -> void:
	var body: Rect2i = _body_box(id)
	var painted: Dictionary[Vector2i, Color] = _painted_near(id)
	assert_gt(painted.size(), body.size.x, "%s: an arc is painted" % label)
	var left: int = 100000
	var right: int = -100000
	var top: int = 100000
	var bottom: int = -100000
	var columns: Dictionary[int, Array] = {}
	for at: Vector2i in painted:
		left = mini(left, at.x)
		right = maxi(right, at.x)
		top = mini(top, at.y)
		bottom = maxi(bottom, at.y)
		var column: Array = columns.get(at.x, [])
		column.append(at.y)
		columns[at.x] = column
	var middle: int = body.position.y + floori(body.size.y / 2.0)
	assert_eq(
		right - left + 1, body.size.x + 2 * SIDE, "%s: as wide as its body and 3 a side" % label
	)
	assert_eq(left, body.position.x - SIDE, "%s: 3 left of its body" % label)
	assert_eq(top, body.position.y - OVER, "%s: 3 over its head" % label)
	assert_eq(bottom, middle, "%s: down to its middle height and no lower" % label)
	var longest: int = 0
	for x: int in columns:
		var ys: Array = columns[x]
		ys.sort()
		var run: int = 1
		for i: int in range(1, ys.size()):
			run = run + 1 if ys[i] == ys[i - 1] + 1 else 1
			longest = maxi(longest, run)
	assert_lt(longest, body.size.y, "%s: no side as tall as the body, no box" % label)
	# Its two ends at the middle height, its top centred over the body.
	assert_true(painted.has(Vector2i(left, middle)), "%s: its left end at the middle" % label)
	assert_true(painted.has(Vector2i(right, middle)), "%s: its right end at the middle" % label)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_dome_not_a_box() -> void:
	var bat_sprite: CharacterSprite = _set_monster_at(&"cave_bat", BAT, 4.0)
	assert_gt(SpriteBounds.hover(bat_sprite), 0.0, "the bat hovers")
	_shield(KNIGHT)
	_shield(BAT)
	await _let_draw()
	_check_dome(KNIGHT, "the Knight")
	_check_dome(BAT, "the bat")
	var bat_body: Rect2i = _body_box(BAT)
	var feet_y: int = roundi(bat_sprite.position.y)
	assert_lt(bat_body.end.y, feet_y - 10, "the bat's ward rides its hover, high over its feet")
	# Moved, the ward goes with it.
	var knight: CharacterSprite = _world.character(KNIGHT)
	var before: Rect2i = _body_box(KNIGHT)
	var old_top := Vector2i(
		before.position.x + floori(before.size.x / 2.0), before.position.y - OVER
	)
	assert_true(_marks().recorded.has(old_top), "the arc's top over the middle of the body")
	knight.position += Vector2(7, 5)
	await _let_draw()
	assert_eq(_body_box(KNIGHT).position, before.position + Vector2i(7, 5), "the body moved")
	_check_dome(KNIGHT, "the Knight, moved")
	assert_false(_marks().recorded.has(old_top), "nothing left where it was")


# --- R2 ------------------------------------------------------------------------


func test_r2_in_its_own_light() -> void:
	_set_monster_at(&"slime", SLIME, 5.0)
	var forbidden: Dictionary[String, bool] = {}
	for colour_name: StringName in [&"cyan", &"blue", &"navy"]:
		forbidden[master_palette()[colour_name].to_html(false)] = true
	var lights: Dictionary[int, Color] = {
		KNIGHT: Deepglow.of_class(&"knight").colour,
		MAGE: Deepglow.of_class(&"mage").colour,
		SLIME: Deepglow.of_area(AREA).colour,
	}
	var names: Dictionary[int, String] = {KNIGHT: "Knight", MAGE: "Mage", SLIME: "slime"}
	for id: int in lights:
		_shield(id)
	await _let_draw()
	for id: int in lights:
		var colours: Dictionary[String, int] = {}
		for at: Vector2i in _arc_points(id):
			var colour: Color = _marks().recorded.get(at, Color.TRANSPARENT)
			var key: String = colour.to_html(false)
			colours[key] = colours.get(key, 0) + 1
		var light: String = lights[id].to_html(false)
		var lit: int = colours.get(light, 0)
		assert_gt(lit, 0, "the %s's arc is its own light" % names[id])
		for key: String in colours:
			assert_true(
				key == light or key == Color.WHITE.to_html(false),
				"the %s's arc holds only its light and the glint, not %s" % [names[id], key]
			)
	for at: Vector2i in _marks().recorded:
		assert_false(
			forbidden.has(_marks().recorded[at].to_html(false)), "no cyan, blue or navy at %s" % at
		)


# --- R3 ------------------------------------------------------------------------


func test_r3_it_wears_away() -> void:
	var light: Color = Deepglow.of_class(&"knight").colour
	_shield(KNIGHT)
	await _let_draw()
	var full: float = _marks().book.find(KNIGHT, AbilityEffect.Status.SHIELDED).full
	assert_eq(fmod(full, 3.0), 0.0, "a shield in thirds, so its steps can be met exactly")
	var arc: Array[Vector2i] = _arc_points(KNIGHT)
	_check_pictures(_body_box(KNIGHT).size)
	# Whole: every pixel of the arc, one of them white, the white one moving along it.
	var glints: Dictionary[Vector2i, bool] = {}
	for frame: int in 120:
		var whites: int = 0
		for at: Vector2i in arc:
			assert_true(_marks().recorded.has(at), "whole: unbroken at %s" % at)
			var colour: Color = _marks().recorded.get(at, Color.TRANSPARENT)
			if colour.is_equal_approx(Color.WHITE):
				whites += 1
				glints[at] = true
			else:
				assert_true(colour.is_equal_approx(light), "whole: in its light")
		assert_eq(whites, 1, "whole: one white glint")
		if whites != 1 or frame == 119:
			break
		await _let_draw()
	assert_gt(
		glints.size(), floori(arc.size() / 3.0), "the glint runs along the arc over two seconds"
	)
	await _check_step(KNIGHT, 0.7, 0)
	await _check_step(KNIGHT, 2.0 / 3.0, 1)  # more than two thirds is whole; two thirds is not
	await _check_step(KNIGHT, 0.5, 1)
	await _let_draw()
	_check_gaps(arc, 2, 3, light, "worn")
	await _check_step(KNIGHT, 0.4, 1)
	await _check_step(KNIGHT, 1.0 / 3.0, 2)  # more than a third is worn; a third is thin
	await _check_step(KNIGHT, 0.2, 2)
	await _let_draw()
	_check_gaps(arc, 3, 1, light, "thin, in the same colour")


## Checks that the picture drawn for each step of a ward over a body [param size] big holds
## exactly the pixels of that step's runs, all white (tinted as it is drawn).
func _check_pictures(size: Vector2i) -> void:
	var ward: WardArc = WardArc.of(size)
	for step: int in WardArc.Step.size():
		var wanted: Dictionary[Vector2i, bool] = {}
		for run: Rect2 in ward.runs(step):
			for y: int in range(int(run.position.y), int(run.end.y)):
				for x: int in range(int(run.position.x), int(run.end.x)):
					wanted[Vector2i(x, y)] = true
		var picture: Image = ward.texture(step).get_image()
		assert_not_null(picture, "step %d: its picture can be read" % step)
		if picture == null:
			continue
		var found: int = 0
		var stray: int = 0
		for y: int in picture.get_height():
			for x: int in picture.get_width():
				var colour: Color = picture.get_pixel(x, y)
				if colour.a < 0.5:
					continue
				if wanted.has(Vector2i(x, y)) and colour.is_equal_approx(Color.WHITE):
					found += 1
				else:
					stray += 1
		assert_eq(found, wanted.size(), "step %d: every pixel of its runs in its picture" % step)
		assert_eq(stray, 0, "step %d: nothing else in its picture" % step)


## A blow leaving [param left] of fighter [param id]'s shield, which then shows as [param step].
func _check_step(id: int, left: float, step: int) -> void:
	_wear_to(id, left)
	_fx.advance(FRAME)
	await get_tree().process_frame
	assert_has(_marks().drawn(id), WORDS[step], "%d%% left: %s" % [roundi(left * 100), WORDS[step]])


## Checks that [param arc] is painted in [param colour] in runs of [param on] pixels with gaps
## of [param off] between them.
func _check_gaps(arc: Array[Vector2i], off: int, on: int, colour: Color, label: String) -> void:
	var gap: int = 0
	var run: int = 0
	var gaps: Array[int] = []
	var runs: Array[int] = []
	for at: Vector2i in arc:
		if _marks().recorded.has(at):
			assert_true(_marks().recorded[at].is_equal_approx(colour), "%s: its colour" % label)
			if gap > 0:
				gaps.append(gap)
			gap = 0
			run += 1
		else:
			if run > 0:
				runs.append(run)
			run = 0
			gap += 1
	assert_gt(gaps.size(), 3, "%s: broken" % label)
	for length: int in gaps:
		assert_eq(length, off, "%s: gaps of %d" % [label, off])
	for i: int in runs.size():
		if i > 0:  # the first may be cut by the arc's end
			assert_eq(runs[i], on, "%s: runs of %d" % [label, on])


# --- R4 ------------------------------------------------------------------------


func test_r4_it_breaks() -> void:
	var light: Color = Deepglow.of_class(&"knight").colour
	_shield(KNIGHT)
	await _let_draw()
	var arc: Array[Vector2i] = _arc_points(KNIGHT)
	var budget_before: int = _world.fx.count(&"ability")
	_wear_to(KNIGHT, 0.0)
	_hear_ward(SimEvent.Kind.STATUS_ENDED, KNIGHT, AbilityEffect.Status.SHIELDED)
	var motes: Array[FxParticle] = _motes()
	assert_eq(motes.size(), StatusMarks.BREAK_MOTES, "a shield used up throws six motes")
	assert_eq(StatusMarks.BREAK_MOTES, 6, "six")
	assert_eq(_world.fx.count(&"ability"), budget_before + 6, "counted in their budget")
	var body: Rect2 = SpriteBounds.body_rect(_world.character(KNIGHT))
	var centre: Vector2 = body.get_center()
	var first: Dictionary[FxParticle, float] = {}
	for mote: FxParticle in motes:
		assert_true(mote.color.is_equal_approx(light), "a mote in the arc's colour")
		assert_has(arc, Vector2i(mote.position), "a mote starts where the arc was")
		first[mote] = mote.position.distance_to(centre)
	_fx.advance(0.1)
	for mote: FxParticle in _motes():
		assert_gt(mote.position.distance_to(centre), first[mote], "a mote flies outward")
	_fx.advance(0.2 + 0.001)
	assert_eq(_motes().size(), 0, "gone by 0.3 s")

	# A shield that times out simply goes.
	_shield(KNIGHT)
	await _let_draw()
	_wear_to(KNIGHT, 0.5)
	_hear_ward(
		SimEvent.Kind.STATUS_ENDED, KNIGHT, AbilityEffect.Status.SHIELDED, 0, false, _sim.tick + 5
	)
	assert_eq(_motes().size(), 0, "a shield timed out throws none")

	# A blow that uses it up, however much the book thought was left, then its end: a break.
	_shield(KNIGHT)
	await _let_draw()
	_hear_ward(SimEvent.Kind.MISSED, KNIGHT, -1, 1, true)
	assert_gt(_marks().shield_left(KNIGHT), 0.5, "the book thinks most of it is left")
	_hear_ward(SimEvent.Kind.STATUS_ENDED, KNIGHT, AbilityEffect.Status.SHIELDED)
	assert_eq(_motes().size(), StatusMarks.BREAK_MOTES, "the end straight after the blow breaks it")
	_fx.advance(0.31)
	assert_eq(_motes().size(), 0, "and they go")

	# A shield of unknown strength that times out after a partial block simply goes.
	var unknown := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, _sim.tick, KNIGHT, KNIGHT, LONG)
	unknown.status = AbilityEffect.Status.SHIELDED
	_world.sim_event.emit(unknown)
	await _let_draw()
	_hear_ward(SimEvent.Kind.MISSED, KNIGHT, -1, 3, true)
	_hear_ward(
		SimEvent.Kind.STATUS_ENDED, KNIGHT, AbilityEffect.Status.SHIELDED, 0, false, _sim.tick + 5
	)
	assert_eq(_motes().size(), 0, "unknown strength, timed out later: none")
	_world.sim_event.emit(unknown)
	await _let_draw()
	_hear_ward(SimEvent.Kind.MISSED, KNIGHT, -1, 3, true)
	_hear_ward(SimEvent.Kind.HIT, KNIGHT, -1, 2)
	_hear_ward(SimEvent.Kind.STATUS_ENDED, KNIGHT, AbilityEffect.Status.SHIELDED)
	assert_eq(_motes().size(), 0, "unknown strength, an end not straight after the blow: none")

	# A stale shield's end throws none.
	var old: int = _sim.tick - 900
	_shield(KNIGHT, old)
	_wear_to(KNIGHT, 0.0, old)
	_hear_ward(SimEvent.Kind.STATUS_ENDED, KNIGHT, AbilityEffect.Status.SHIELDED, 0, false, old)
	assert_eq(_motes().size(), 0, "a stale end throws none")


func _motes() -> Array[FxParticle]:
	var found: Array[FxParticle] = []
	for node: Node2D in _world.fx.nodes(&"ability"):
		var particle: FxParticle = node as FxParticle
		if particle.kind == StatusMarks.BREAK_KIND:
			found.append(particle)
	return found


# --- R5 ------------------------------------------------------------------------


func test_r5_the_words() -> void:
	_shield(KNIGHT)
	await _let_draw()
	assert_eq(_marks().drawn(KNIGHT), ["ward:whole"] as Array[String], "whole")
	_wear_to(KNIGHT, 0.5)
	await _let_draw()
	assert_eq(_marks().drawn(KNIGHT), ["ward:worn"] as Array[String], "worn")
	_wear_to(KNIGHT, 0.2)
	await _let_draw()
	assert_eq(_marks().drawn(KNIGHT), ["ward:thin"] as Array[String], "thin")
	for kind: int in [
		AbilityEffect.Status.BURNING, AbilityEffect.Status.STUNNED, AbilityEffect.Status.TAUNTING
	]:
		_hear_ward(SimEvent.Kind.STATUS_BEGAN, KNIGHT, kind, LONG)
	await _let_draw()
	assert_eq(
		_marks().drawn(KNIGHT),
		["ward:thin", "mote:burning", "mark:taunting", "star", "star", "star"] as Array[String],
		"the other words as on dev"
	)
	for word: String in _marks().drawn(KNIGHT):
		assert_false(word.begins_with("outline:"), "no outline")


# --- R6 ------------------------------------------------------------------------


func test_r6_nothing_built_each_frame() -> void:
	WardArc.asks = 0
	_marks().colour_asks = 0
	_shield(KNIGHT)
	for frame: int in 60:
		await _let_draw()
	assert_has(_marks().drawn(KNIGHT), "ward:whole", "drawn all along")
	assert_eq(WardArc.asks, 1, "its arc's points asked for once")
	assert_eq(_marks().colour_asks, 1, "its colours fetched once")
