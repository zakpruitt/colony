extends DrawnAbilitiesFixture
## Acceptance tests for specs/153-the-mages-abilities-drawn/spec.md, one per requirement (R1 is
## every drawer's, in test_380_every_drawer; R11 was the lane's measurement, R12 Zak's reading of
## the pages).

const SEED: int = 153
const LANCE: StringName = &"star_lance"
const COMET: StringName = &"comet_fall"
const DARTS: StringName = &"orbit_darts"
const RIFT: StringName = &"eventide_rift"


func before_all() -> void:
	_of_class(&"mage", SEED)


func _drawer() -> MageDrawer:
	return super() as MageDrawer


# --- R2 ------------------------------------------------------------------------


func test_r2_star_lance() -> void:
	_fight()
	var started: SimEvent = _cast(LANCE, SimEvent.Kind.ABILITY_STARTED)
	if started == null:
		return
	_play_to(started.tick + Combatant.seconds_to_ticks(Content.ability(LANCE).windup) - 1)
	var aim: ClassDrawer.Act = _sole(&"aim")
	if aim == null:
		return
	var target: int = aim.target
	var orb: Vector2 = MageDrawer.orb(_world.character(_user).position, 1.0)
	var to: Vector2 = _drawer().middle_of(target)
	var winding: Dictionary[Vector2i, Color] = await _snap()
	var near_orb := Rect2i(roundi(orb.x) - 24, roundi(orb.y) - 24, 49, 49)
	var bright: Array[Color] = [Color.WHITE, _tone().colour]
	assert_gt(_lit(winding, near_orb, bright), 4, "rays falling in to the orb")
	var dim: Array[Color] = [_tone().dim]
	var path := Rect2i(roundi(orb.x) + 8, mini(roundi(orb.y), roundi(to.y)) - 1, 0, 0)
	path = path.expand(Vector2i(roundi(to.x) - 8, maxi(roundi(orb.y), roundi(to.y)) + 1))
	var dashes: int = _lit(winding, path, dim)
	assert_gt(dashes, 3, "a dim line marks the aim")
	assert_lt(dashes, path.size.x * 0.5, "dashed")
	_play_tick()
	var lance: ClassDrawer.Act = _sole(&"lance")
	if lance == null:
		return
	assert_eq(lance.target, target, "at the target")
	var shot: Dictionary[Vector2i, Color] = await _snap()
	var long: int = roundi(to.x - orb.x)
	assert_gt(_lit(shot, path), long * 0.8, "a beam joins orb and target")
	var tm: Vector2i = _mid(target)
	var arms: Array[Color] = [Color.WHITE]
	var first: Vector2i = _row_extent(shot, tm.x, tm.y, arms)
	assert_gt(_lit(shot, Rect2i(tm.x - 1, tm.y - 14, 3, 6), arms), 0, "four arms: one up")
	var kept: MageLance.Lance = _drawer().shape_of(lance) as MageLance.Lance
	assert_eq(kept.twinkle_at.size(), 7, "seven twinkles")
	for spot: Vector2 in kept.twinkle_at:
		var share: float = (spot.x - orb.x) / (to.x - orb.x)
		assert_between(share, 0.0, 1.0, "along the beam")
		assert_almost_eq(spot.y, lerpf(orb.y, to.y, share), 1.5, "on its path")
	_hold_for(0.2)
	var later: Dictionary[Vector2i, Color] = await _snap()
	var after: Vector2i = _row_extent(later, tm.x, tm.y, arms)
	assert_gt(first.y, 10, "a flash with long arms on the target")
	assert_lt(after.y, first.y, "shrinking")
	var showing: int = _twinkling(kept, later)
	_hold_for(0.25)
	var gone: Dictionary[Vector2i, Color] = await _snap()
	var clear: int = _clear_columns(path, kept)
	assert_gt(_beam_left(shot, path, kept), clear * 0.8, "the beam, twinkles apart")
	assert_eq(_beam_left(gone, path, kept), 0, "the beam gone by 0.4 s")
	_hold_for(0.4)
	var late: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(showing, 0, "twinkles shine")
	assert_lt(_twinkling(kept, late), showing, "fewer a moment later")
	_hold_for(0.2)
	assert_false(_drawer().acts().has(lance), "all out within a second")


## How many pixels of [param drawn] in [param path] lie clear of [param kept]'s twinkles.
static func _beam_left(
	drawn: Dictionary[Vector2i, Color], path: Rect2i, kept: MageLance.Lance
) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		if not path.has_point(place):
			continue
		var clear: bool = true
		for spot: Vector2 in kept.twinkle_at:
			clear = clear and Vector2(place).distance_to(spot) > 2.9
		found += 1 if clear else 0
	return found


## How many columns of [param path] have none of [param kept]'s twinkles near.
static func _clear_columns(path: Rect2i, kept: MageLance.Lance) -> int:
	var found: int = 0
	for x: int in range(path.position.x, path.end.x):
		var clear: bool = true
		for spot: Vector2 in kept.twinkle_at:
			clear = clear and absf(spot.x - x) > 2.9
		found += 1 if clear else 0
	return found


## How many of [param kept]'s twinkles [param drawn] shows.
static func _twinkling(kept: MageLance.Lance, drawn: Dictionary[Vector2i, Color]) -> int:
	var found: int = 0
	for spot: Vector2 in kept.twinkle_at:
		found += 1 if drawn.has(Vector2i(roundi(spot.x), roundi(spot.y))) else 0
	return found


# --- R3 ------------------------------------------------------------------------


func test_r3_lances_augments() -> void:
	_fight([&"piercing_light", &"twin_lance", &"third_star"])
	var used: SimEvent = _cast(LANCE)
	if used == null:
		return
	var lance: ClassDrawer.Act = _sole(&"lance")
	if lance == null:
		return
	var kept: MageLance.Lance = _drawer().shape_of(lance) as MageLance.Lance
	var struck: Array[int] = _named_at(used.tick)
	var beside: int = 0
	var untouched: int = 0
	for id: int in _foe_ids():
		if id == used.target_id:
			continue
		if struck.has(id):
			beside += 1
			assert_has(kept.flash_on, id, "Piercing Light: a flash on %d, struck" % id)
		else:
			untouched += 1
			assert_does_not_have(kept.flash_on, id, "none on %d, out of reach" % id)
	assert_gt(beside, 0, "a second enemy struck")
	assert_gt(untouched, 0, "and one out of reach")
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for id: int in struck:
		var at: Vector2i = _mid(id)
		var box := Rect2i(at.x - 3, at.y - 3, 7, 7)
		assert_gt(_lit(drawn, box, [Color.WHITE]), 2, "flash drawn on %d" % id)
	for augment: StringName in [&"twin_lance", &"third_star"]:
		var due: int = _tick_of(_added_effect(LANCE, augment), used.tick)
		_play_to(due - 1)
		assert_eq(_acts_of(&"bolt").size(), 0, "%s: nothing before its landing" % augment)
		_play_tick()
		var bolt: ClassDrawer.Act = _sole(&"bolt")
		if bolt == null:
			continue
		assert_eq(bolt.target, used.target_id, "%s: a beam to the target" % augment)
		var beam: Dictionary[Vector2i, Color] = await _snap()
		var at: Vector2i = _mid(used.target_id)
		var row: Vector2i = _row_extent(beam, at.x, at.y, [Color.WHITE])
		assert_gt(row.y, 4, "%s: a flash at its landing" % augment)
		var middle: Vector2 = bolt.from.lerp(bolt.at, 0.5)
		var mid := Rect2i(roundi(middle.x) - 3, roundi(middle.y) - 2, 7, 5)
		assert_gt(_lit(beam, mid), 2, "%s: a beam drawn" % augment)
	_fight()
	used = _cast(LANCE)
	if used == null:
		return
	var bolts: int = 0
	for i: int in 15:
		_play_tick()
		bolts += _acts_of(&"bolt").size()
	assert_eq(bolts, 0, "with neither held, no later beam")


# --- R4 ------------------------------------------------------------------------


func test_r4_comet_fall() -> void:
	_fight()
	var used: SimEvent = _cast(COMET)
	if used == null:
		return
	var comets: ClassDrawer.Act = _sole(&"comets")
	if comets == null:
		return
	var floor_y: int = _floor_row()
	var reach: float = Content.ability(COMET).effects[0].radius * World.TILE
	var x: int = roundi(_world.character(used.target_id).position.x)
	_hold_for(0.05)
	var marked: Dictionary[Vector2i, Color] = await _snap()
	var ring_colours: Array[Color] = [_tone().dim, _tone().colour]
	var across: Vector2i = Vector2i.ZERO
	for y: int in range(floor_y - 4, floor_y):
		var row: Vector2i = _row_extent(marked, x, y, ring_colours)
		across = Vector2i(maxi(across.x, row.x), maxi(across.y, row.y))
	assert_almost_eq(float(across.x), reach, 2.0, "a ring on the floor across the radius, left")
	assert_almost_eq(float(across.y), reach, 2.0, "and right")
	var due: int = _tick_of(_added_effect(COMET, &""), used.tick)
	_play_to(due - 2)
	var falling: Dictionary[Vector2i, Color] = await _snap()
	var sky := Rect2i(x - 60, floor_y - 90, 61, 80)
	assert_gt(_lit(falling, sky, [Color.WHITE]), 4, "a white head above")
	var kept: MageComet.Comets = _drawer().shape_of(comets) as MageComet.Comets
	_play_to(due - 1)
	assert_eq(kept.landed[0], -1.0, "not landed a tick early")
	_play_tick()
	assert_gte(kept.landed[0], 0.0, "landed at the landing's tick")
	assert_almost_eq(kept.landed[0], kept.due[0], 0.1, "as the fall ends on it")
	assert_almost_eq(kept.x[0], float(x), 2.0, "on the ring")
	_hold_for(0.1)
	var waved: Dictionary[Vector2i, Color] = await _snap()
	var wave: Vector2i = _row_extent(waved, x, floor_y - 1, [_tone().hot])
	assert_gt(mini(wave.x, wave.y), 12, "a wave runs along the floor")
	assert_gt(_drawer().sparks(), 6, "sparks fly")
	var crater: ClassDrawer.Act = _sole(&"crater")
	if crater == null:
		return
	assert_almost_eq(crater.life, 1.5, 0.05, "a crater for 1.5 s")
	_hold_for(1.3)
	var dimming: Dictionary[Vector2i, Color] = await _snap()
	var line := Rect2i(x - 20, floor_y - 1, 41, 1)
	assert_gt(_lit(dimming, line, [_tone().dim]), 2, "dim by the end")
	_hold_for(0.2)
	assert_false(_drawer().acts().has(crater), "and gone")


# --- R5 ------------------------------------------------------------------------


func test_r5_comets_augments() -> void:
	var all: Array[StringName] = [
		&"bigger_comets", &"craters", &"impact", &"fourth_comet", &"smoulder"
	]
	_fight(all)
	var used: SimEvent = _cast(COMET)
	if used == null:
		return
	var floor_y: int = _floor_row()
	var x: int = roundi(_world.character(used.target_id).position.x)
	_hold_for(0.05)
	var marked: Dictionary[Vector2i, Color] = await _snap()
	var across: int = 0
	for y: int in range(floor_y - 4, floor_y):
		var colours: Array[Color] = [_tone().dim, _tone().colour]
		across = maxi(across, _row_extent(marked, x, y, colours).y)
	var wider: float = (Content.ability(COMET).effects[0].radius + 1.0) * World.TILE
	assert_almost_eq(float(across), wider, 2.0, "Bigger Comets: the ring is wider")
	var comets: ClassDrawer.Act = _sole(&"comets")
	if comets == null:
		return
	var kept: MageComet.Comets = _drawer().shape_of(comets) as MageComet.Comets
	assert_eq(kept.due.size(), 2, "Fourth Comet: a second comet")
	var fourth: int = _tick_of(_added_effect(COMET, &"fourth_comet"), used.tick)
	_play_to(fourth - 1)
	assert_eq(kept.landed[1], -1.0, "falling, not landed")
	_play_tick()
	assert_gte(kept.landed[1], 0.0, "landed at its landing")
	var crater: ClassDrawer.Act = _sole(&"crater")
	if crater == null:
		return
	var holes: MageComet.Crater = _drawer().shape_of(crater) as MageComet.Crater
	assert_eq(holes.x.size(), 2, "a crater of its own")
	var halves: float = holes.half[0]
	assert_gt(halves, Content.ability(COMET).effects[0].radius * World.TILE * 0.35, "wider too")
	var craters: AbilityEffect = _added_effect(COMET, &"craters")
	var smoulder: int = _tick_of(_added_effect(COMET, &"smoulder"), used.tick)
	assert_eq(crater.end_tick, smoulder + MageLook.PAST_LAST, "Craters: as long as the patch")
	var hot: Array[Color] = [Color.WHITE]
	for k: int in craters.repeats:
		_play_to(_tick_of(craters, used.tick, k))
		assert_almost_eq(holes.flared, crater.age, 0.1, "Craters: it flares at landing %d" % k)
		var flaring: Dictionary[Vector2i, Color] = await _snap()
		var line := Rect2i(roundi(holes.x[0]) - 20, floor_y - 1, 41, 1)
		assert_gt(_lit(flaring, line, hot), 2, "hot at landing %d" % k)
	_play_to(smoulder)
	assert_true(_drawer().acts().has(crater), "still there at Smoulder's landing")
	_hold_for(0.15)
	var flames: Dictionary[Vector2i, Color] = await _snap()
	var above := Rect2i(x - 60, floor_y - 14, 121, 12)
	assert_gt(_lit(flames, above, [_tone().hot]), 6, "Smoulder: flames")
	_hold_for(0.6)
	assert_false(_drawer().acts().has(crater), "and the crater goes after them")


# --- R6 ------------------------------------------------------------------------


func test_r6_orbit_darts() -> void:
	_fight()
	var used: SimEvent = _cast(DARTS)
	if used == null:
		return
	var orbit: ClassDrawer.Act = _sole(&"orbit")
	if orbit == null:
		return
	var look: MageDarts = _drawer()._looks[DARTS] as MageDarts
	var kept: MageDarts.Orbit = _drawer().shape_of(orbit) as MageDarts.Orbit
	assert_eq(look.circling(orbit), 5, "five stars circle the Mage")
	var circling: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = MageDarts.ring_middle(_world.character(_user).position, 1.0)
	var round_ring := Rect2i(roundi(middle.x) - 17, roundi(middle.y) - 10, 35, 21)
	assert_gte(_lit(circling, round_ring, [Color.WHITE]), 5, "five stars drawn")
	assert_gt(_lit(circling, round_ring, [_tone().dim]), 8, "a faint ring")
	var darts: AbilityEffect = _added_effect(DARTS, &"")
	var target: Vector2i = _mid(used.target_id)
	var arms: Array[int] = []
	for k: int in darts.repeats:
		_play_to(_tick_of(darts, used.tick, k))
		assert_eq(look.circling(orbit), darts.repeats - k - 1, "one fewer after landing %d" % k)
		_hold_for(MageDarts.FLIGHT + 0.02)
		var head: Vector2 = look.dart_at(kept.from[k], orbit.at, orbit.facing, 1.0)
		assert_almost_eq(head.distance_to(Vector2(target)), 0.0, 1.0, "dart %d ends there" % k)
		assert_gte(_drawer().sparks(), MageDarts.SPARKS, "dart %d ends in a spark" % k)
		var flashing: Dictionary[Vector2i, Color] = await _snap()
		arms.append(_row_extent(flashing, target.x, target.y, [Color.WHITE]).y)
	var last: int = arms[arms.size() - 1]
	for k: int in arms.size() - 1:
		assert_gt(last, arms[k], "the last landing's flash is the largest (%s)" % [arms])
	_hold_for(0.4)
	assert_false(_drawer().acts().has(orbit), "and then it is done")


# --- R7 ------------------------------------------------------------------------


func test_r7_darts_augments() -> void:
	var all: Array[StringName] = [
		&"seven_stars", &"scatter", &"guiding_star", &"supernova", &"star_ward"
	]
	_fight(all)
	var used: SimEvent = _cast(DARTS)
	if used == null:
		return
	var orbit: ClassDrawer.Act = _sole(&"orbit")
	var ward: ClassDrawer.Act = _sole(&"ward")
	if orbit == null or ward == null:
		return
	var look: MageDarts = _drawer()._looks[DARTS] as MageDarts
	var kept: MageDarts.Orbit = _drawer().shape_of(orbit) as MageDarts.Orbit
	assert_eq(look.circling(orbit), 7, "Seven Stars: seven circle")
	var shield: float = _added_effect(DARTS, &"star_ward").seconds
	assert_eq(ward.end_tick, used.tick + Combatant.seconds_to_ticks(shield), "for the shield")
	var warded: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = _drawer().middle_of(_user)
	var shown: int = 0
	for i: int in MageDarts.WARD_STARS:  # each at its place on the ward's own ring, not the darts'
		var angle: float = ward.age * MageDarts.WARD_TURN + TAU * i / MageDarts.WARD_STARS
		var at: Vector2 = middle + Vector2(cos(angle), sin(angle)) * MageDarts.WARD
		shown += 1 if warded.get(Vector2i(roundi(at.x), roundi(at.y))) == Color.WHITE else 0
	assert_eq(shown, MageDarts.WARD_STARS, "Star Ward's stars, round the Mage's middle")
	var seven: AbilityEffect = _added_effect(DARTS, &"seven_stars")
	_play_to(_tick_of(seven, used.tick, seven.repeats - 1))
	assert_eq(look.circling(orbit), 0, "and seven leave")
	var left: int = 0
	for since: float in kept.left:
		left += 1 if since >= 0.0 else 0
	assert_eq(left, 7, "each at a landing")
	var first: int = _tick_of(_added_effect(DARTS, &""), used.tick)
	var struck: Array[int] = _named_at(first)
	var beside: int = 0
	for id: int in _foe_ids():
		if id == used.target_id:
			continue
		if struck.has(id):
			beside += 1
			assert_has(kept.beside, id, "Scatter: a spark on %d, struck" % id)
		else:
			assert_does_not_have(kept.beside, id, "none on %d, out of reach" % id)
	assert_gt(beside, 0, "a second enemy struck")
	var nova_tick: int = _tick_of(_added_effect(DARTS, &"supernova"), used.tick)
	_play_to(nova_tick)
	var nova: ClassDrawer.Act = _sole(&"nova")
	if nova != null:
		var reach: float = _added_effect(DARTS, &"supernova").radius * World.TILE
		assert_almost_eq(nova.reach, reach, 0.5, "Supernova: across its radius")
		_hold_for(0.4)
		var opened: Dictionary[Vector2i, Color] = await _snap()
		var at: Vector2i = _mid(used.target_id)
		var colours: Array[Color] = [_tone().dim, _tone().colour]
		var out: int = _row_extent(opened, at.x, at.y, colours, 4).y
		assert_almost_eq(float(out), reach, 3.0, "a ring opened to it")
	_play_to(ward.end_tick - 1)
	assert_true(_drawer().acts().has(ward), "the ward stands as long as the shield")
	_play_to(ward.end_tick + 1)
	assert_false(_drawer().acts().has(ward), "and goes as it ends")


# --- R8 ------------------------------------------------------------------------


func test_r8_eventide_rift() -> void:
	_fight()
	var used: SimEvent = _cast(RIFT)
	if used == null:
		return
	var target: CharacterSprite = _world.character(used.target_id)
	var stands: Vector2 = target.position
	var scale: Vector2 = target.scale
	var rift: ClassDrawer.Act = _sole(&"rift")
	if rift == null:
		return
	var look: MageRift = _drawer()._looks[RIFT] as MageRift
	var reach: float = Content.ability(RIFT).effects[1].radius * World.TILE
	var burst: int = _tick_of(_added_effect(RIFT, &""), used.tick)
	_play_into(used.tick + 5)
	var held: Dictionary[Vector2i, Color] = await _snap()
	_hold_for(0.05)
	var turned: Dictionary[Vector2i, Color] = await _snap()
	var at: Vector2i = _mid(used.target_id)
	var box := Rect2i(at.x - 30, at.y - 30, 61, 61)
	var outer: Array[Color] = [_tone().colour]
	var inner: Array[Color] = [_tone().hot]
	assert_gt(_lit(held, box, outer), 10, "an outer ring round the target")
	assert_gt(_lit(held, box, inner), 6, "and one inside it")
	assert_lt(
		_row_extent(held, at.x, at.y, inner).y, _row_extent(held, at.x, at.y, outer).y, "inside"
	)
	var radius: float = look.ring_radius(rift, rift.age)
	var ring := Vector2(radius, radius * MageRift.OUTER_FLAT)
	var outer_turn: int = _turned_by(held, turned, outer, at, ring, 12)
	var inner_turn: int = _turned_by(held, turned, inner, at, ring * MageRift.INNER, 16)
	assert_ne(outer_turn, 0, "the outer turns")
	assert_eq(inner_turn, -outer_turn, "the inner the other way")
	_play_into(burst - 1)  # the rings are ahead of the ticks by the frames held above
	assert_gt(look.ring_radius(rift, rift.age), 0.0, "they hold to just before the burst")
	assert_lt(look.ring_radius(rift, rift.age + 0.06), look.ring_radius(rift, rift.age), "closing")
	_play_tick()
	assert_eq(look.ring_radius(rift, rift.age), 0.0, "gone at the burst")
	var falling: PackedVector2Array = _drawer()._spark_at.duplicate()
	_hold_for(0.15)
	var crossed: Dictionary[Vector2i, Color] = await _snap()
	var wide: Vector2i = _row_extent(crossed, at.x, at.y, [Color.WHITE])
	assert_almost_eq(float(wide.x), reach, 3.0, "a cross as wide as the radius, left")
	assert_almost_eq(float(wide.y), reach, 3.0, "and right")
	assert_gt(_lit(crossed, Rect2i(at.x - 1, at.y - 20, 3, 10), [Color.WHITE]), 2, "upright")
	_hold_for(0.1)
	var after: Dictionary[Vector2i, Color] = await _snap()
	var thin: Vector2i = _row_extent(after, at.x, at.y, [Color.WHITE])
	assert_eq(thin, Vector2i.ZERO, "gone 0.3 s after")
	assert_gte(falling.size(), MageRift.MOTES, "a dozen motes of dust, and sparks")
	assert_gt(_mean_y(_drawer()._spark_at), _mean_y(falling), "drifting down")
	assert_eq(target.scale, scale, "the target is not squeezed")
	assert_eq(target.position, stands, "nor moved")


## Which way [param colours]' dashed ring of [param radius] round [param at] turned from
## [param before] to [param now] (1 or -1, 0 for not at all), its dashes repeating [param fold]
## times round.
static func _turned_by(
	before: Dictionary[Vector2i, Color],
	now: Dictionary[Vector2i, Color],
	colours: Array[Color],
	at: Vector2i,
	radius: Vector2,
	fold: int
) -> int:
	var then: float = _dash_phase(before, colours, at, radius, fold)
	var turn: float = wrapf(_dash_phase(now, colours, at, radius, fold) - then, -PI, PI)
	if absf(turn) < 0.05:
		return 0
	return 1 if turn > 0.0 else -1


## Where the dashes of [param colours]' ring of [param radius] round [param at] stand: the angle
## of their pattern, [param fold] times round.
static func _dash_phase(
	drawn: Dictionary[Vector2i, Color],
	colours: Array[Color],
	at: Vector2i,
	radius: Vector2,
	fold: int
) -> float:
	var sum := Vector2.ZERO
	for place: Vector2i in drawn:
		if not colours.has(drawn[place]):
			continue
		var offset := Vector2(place - at)
		var round_out := Vector2(offset.x / radius.x, offset.y / radius.y)
		if round_out.length() < 0.8 or round_out.length() > 1.2:
			continue
		var angle: float = round_out.angle()
		sum += Vector2(cos(angle * fold), sin(angle * fold))
	return sum.angle()


static func _mean_y(points: PackedVector2Array) -> float:
	var total: float = 0.0
	for point: Vector2 in points:
		total += point.y
	return total / maxi(points.size(), 1)


# --- R9 ------------------------------------------------------------------------


func test_r9_rifts_augments() -> void:
	var all: Array[StringName] = [
		&"wider_rift", &"drawn_in", &"star_dust", &"collapse", &"afterglow"
	]
	_fight(all)
	var used: SimEvent = _cast(RIFT)
	if used == null:
		return
	var rift: ClassDrawer.Act = _sole(&"rift")
	if rift == null:
		return
	var wider: float = (Content.ability(RIFT).effects[1].radius + 1.0) * World.TILE
	assert_almost_eq(rift.reach, wider, 0.5, "Wider Rift: across the wider radius")
	_play_to(used.tick + 5)
	var held: Dictionary[Vector2i, Color] = await _snap()
	var at: Vector2i = _mid(used.target_id)
	var dim: Array[Color] = [_tone().dim]
	var look: MageRift = _drawer()._looks[RIFT] as MageRift
	var outer: float = look.ring_radius(rift, rift.age)
	assert_almost_eq(outer, wider * MageRift.RING_SHARE, 1.0, "wider rings")
	var third: float = float(_row_extent(held, at.x, at.y, dim, 3).y)
	assert_almost_eq(third, outer * MageRift.OUTSIDE, 2.0, "a third, dim ring outside them")
	var kept: MageRift.Rift = _drawer().shape_of(rift) as MageRift.Rift
	var collapse: int = _tick_of(_added_effect(RIFT, &"collapse"), used.tick)
	_play_to(collapse)
	assert_eq(kept.cross_since.size(), 2, "Collapse: a second cross at its landing")
	if kept.cross_size.size() == 2:
		assert_lt(kept.cross_size[1], kept.cross_size[0], "smaller")
	var glow: ClassDrawer.Act = _sole(&"glow")
	var allies: Array[int] = []
	for hero: Combatant in _battle.heroes:
		if hero.is_alive():
			allies.append(hero.id)
	if glow != null:
		var risen: MageRift.Glow = _drawer().shape_of(glow) as MageRift.Glow
		for id: int in allies:
			assert_has(risen.allies, id, "Afterglow: a star over %d" % id)
		var lit: Dictionary[Vector2i, Color] = await _snap()
		for id: int in allies:
			var feet: Vector2 = _world.character(id).position
			var head := Rect2i(roundi(feet.x) - 2, roundi(feet.y) - 48, 5, 26)
			assert_gt(_lit(lit, head), 2, "drawn over %d" % id)
	var dust: ClassDrawer.Act = _sole(&"dust")
	if dust == null:
		return
	var patch: AbilityEffect = _added_effect(RIFT, &"star_dust")
	var last: int = _tick_of(patch, used.tick, patch.repeats - 1)
	assert_eq(dust.end_tick, last + MageLook.PAST_LAST, "Star Dust: for the patch's ticks")
	_play_to(last - 2)
	assert_true(_drawer().acts().has(dust), "still drifting near its end")
	assert_gt(_drawer().sparks(), 3, "dust in the air")
	_play_to(last + 1)
	_hold_for(MageRift.DUST_AFTER + 0.1)
	assert_false(_drawer().acts().has(dust), "and done after its last")


# --- R10 -----------------------------------------------------------------------


func test_r10_what_waits_ends_with_the_fight() -> void:
	_ended_on_a_landing()
	_waiting_ends(COMET, [&"bigger_comets", &"fourth_comet", &"craters"])
	_waiting_ends(RIFT, [])
	_waiting_ends(DARTS, [&"guiding_star", &"star_ward"])


## A real fight that ends on Comet Fall's landing, every monster falling to it: the landing is
## heard after the fight is over, and still drawn.
func _ended_on_a_landing() -> void:
	_fight()
	var used: SimEvent = _cast(COMET)
	if used == null:
		return
	var due: int = _tick_of(_added_effect(COMET, &""), used.tick)
	_play_to(due - 1)
	for monster: Combatant in _battle.monsters:
		monster.health = 1
	_play_tick()
	var ended: bool = false
	for event: SimEvent in _heard:
		ended = ended or event.kind == SimEvent.Kind.ENCOUNTER_ENDED
	assert_true(ended, "the landing ends the fight")
	assert_null(_battle, "the fight is over as its landing is heard")
	assert_eq(_acts_of(&"crater").size(), 1, "the landing that ended it is drawn")


## The fight ends while [param ability]'s use (with [param augments]) waits on it: the rings,
## the crater's patch, the circling stars and the ward end; a comet in the air and a dart in the
## air play out.
func _waiting_ends(ability: StringName, augments: Array[StringName]) -> void:
	_fight(augments)
	var used: SimEvent = _cast(ability)
	if used == null:
		return
	match ability:
		COMET:
			var fourth: int = _tick_of(_added_effect(COMET, &"fourth_comet"), used.tick)
			_play_to(fourth - 2)  # the crater's patch laid, the fourth comet in the air
			var comets: ClassDrawer.Act = _sole(&"comets")
			_fell_all()
			_play_tick()
			assert_eq(_acts_of(&"crater").size(), 0, "the crater's patch ends with the fight")
			assert_true(_drawer().acts().has(comets), "a comet in the air plays out")
			_hold_for(0.4)
			assert_false(_drawer().acts().has(comets), "then lands no more")
		RIFT:
			_play_to(used.tick + 4)
			_fell_all()
			_play_tick()
			assert_eq(_acts_of(&"rift").size(), 0, "the rift's rings end with the fight")
		DARTS:
			var darts: AbilityEffect = _added_effect(DARTS, &"")
			_play_to(_tick_of(darts, used.tick, 1))
			var orbit: ClassDrawer.Act = _sole(&"orbit")
			_fell_all()
			_play_frames()
			var look: MageDarts = _drawer()._looks[DARTS] as MageDarts
			assert_eq(look.circling(orbit), 0, "the stars still circling end with the fight")
			assert_eq(_acts_of(&"ward").size(), 0, "as does Star Ward")
			assert_true(_drawer().acts().has(orbit), "a dart in the air plays out")
			_hold_for(0.6)
			assert_false(_drawer().acts().has(orbit), "and is gone")
