extends DrawnAbilitiesFixture
## Acceptance tests for specs/163-the-witch-doctors-abilities-drawn/spec.md, one per requirement
## (R1 is every drawer's, in test_380_every_drawer; R11 was the lane's measurement, R12 the moved
## tests, R13 Zak's reading of the pages).

const SEED: int = 163
const HEX: StringName = &"hex_swarm"
const PIN: StringName = &"pinprick"
const SOUL: StringName = &"soul_siphon"
const JUJU: StringName = &"big_juju"


func before_all() -> void:
	_of_class(&"witch_doctor", SEED)


func _drawer() -> WitchDoctorDrawer:
	return super() as WitchDoctorDrawer


# --- Helpers -------------------------------------------------------------------


## The farthest of [param drawn]'s pixels in [param box] from column [param x], either way.
static func _farthest(drawn: Dictionary[Vector2i, Color], box: Rect2i, x: int) -> int:
	var far: int = -1
	for place: Vector2i in drawn:
		if box.has_point(place):
			far = maxi(far, absi(place.x - x))
	return far


## The mean distance from column [param x] of [param drawn]'s pixels in [param box] of
## [param colours]; INF for none.
static func _mean_from(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color], x: float
) -> float:
	var sum: float = 0.0
	var count: int = 0
	for place: Vector2i in drawn:
		if box.has_point(place) and colours.has(drawn[place]):
			sum += absf(place.x - x)
			count += 1
	return sum / count if count > 0 else INF


## The foot of a fighter's figure: its feet, or as far over them as a flying one floats.
func _figure_foot(id: int) -> Vector2:
	return _feet_of(id) - Vector2(0.0, roundf(SpriteBounds.hover(_world.character(id))))


func _sparks_in(box: Rect2) -> int:
	var drawer: WitchDoctorDrawer = _drawer()
	var found: int = 0
	for i: int in drawer.sparks():
		found += 1 if box.has_point(drawer._spark_at[i]) else 0
	return found


## The motes over fighter [param id]'s head.
func _motes_over(id: int) -> int:
	var head: Vector2 = _drawer().head_of(id)
	return _sparks_in(Rect2(head.x - 4.0, head.y - 12.0, 8.0, 12.0))


## A mote over each living ally's head.
func _mote_over_allies(what: String) -> void:
	for id: int in _ally_ids():
		assert_gt(_motes_over(id), 0, "%s: a mote over %d" % [what, id])


## The violet colours of the drawer, its hot, its dim and white.
func _any() -> Array[Color]:
	return [_tone().colour, _tone().hot, _tone().dim, Color.WHITE]


# --- R2 ------------------------------------------------------------------------


func test_r2_hex_swarm() -> void:
	_fight()
	var started: SimEvent = _cast(HEX, SimEvent.Kind.ABILITY_STARTED)
	if started == null:
		return
	var act: ClassDrawer.Act = _sole(&"swarm")
	if act == null:
		return
	var swarm: WitchDoctorHexSwarm.Swarm = _drawer().shape_of(act) as WitchDoctorHexSwarm.Swarm
	var aim_x: float = _feet_of(started.target_id).x
	var floor_y: int = _floor_row()
	var hot: Array[Color] = [_tone().hot]
	var lo: int = roundi(minf(swarm.staff.x, aim_x)) - 16
	var way := Rect2i(lo, floor_y - 50, roundi(absf(aim_x - swarm.staff.x)) + 32, 50)
	_end_tick()  # its frames keep to the ticks, so the wind-up's act ages as the simulation does
	var early: Dictionary[Vector2i, Color] = await _snap()
	var first: float = _mean_from(early, way, hot, aim_x)
	assert_lt(first, INF, "spirits leave the staff")
	_play_tick()
	var later: Dictionary[Vector2i, Color] = await _snap()
	assert_lt(_mean_from(later, way, hot, aim_x), first, "nearer the target a moment later")
	# Reading the pixels lets a few frames pass too: the act runs a little ahead of the ticks.
	while act.age + 1.0 / Simulation.TICKS_PER_SECOND < swarm.windup - 0.04:
		_play_tick()
	_hold_for(maxf(0.0, swarm.windup - 0.04 - act.age))
	var round_it: Dictionary[Vector2i, Color] = await _snap()
	var foot_y: int = roundi(_figure_foot(started.target_id).y)
	var orbit := Rect2i(roundi(aim_x) - 16, foot_y - 18, 33, 15)
	var heads: int = 0
	for i: int in WitchDoctorHexSwarm.SPIRITS:
		var at: Vector2 = WitchDoctorHexSwarm.spirit_at(swarm, i, act.age)
		heads += 1 if at != Vector2.INF and orbit.has_point(Vector2i(at.round())) else 0
	assert_eq(heads, 6, "six spirits round the target")
	assert_gte(_lit(round_it, orbit, hot), 12, "drawn there")
	var feet_band := Rect2i(roundi(aim_x) - 22, floor_y - 24, 45, 24)
	var ringed: Array[Color] = [_tone().colour]
	assert_gt(_lit(round_it, feet_band, ringed), 8, "a curse ring closing on its feet")
	var used: SimEvent = _cast(HEX)
	assert_gt(swarm.hit_since, -INF, "the blow reached the target")
	assert_eq(_acts_of(&"swarm").size(), 1, "the wind-up's act is the use's")
	var marked: Dictionary[Vector2i, Color] = await _snap()
	var feet: Vector2i = Vector2i(swarm.hit_at.round())
	var mark := Rect2i(feet.x - 3, feet.y - 11, 6, 6)
	var white: Array[Color] = [Color.WHITE]
	assert_gte(_lit(marked, mark, white), 10, "the curse mark white at first, thin")
	_hold_for(0.1)
	_no_sparks()
	var opened: Dictionary[Vector2i, Color] = await _snap()
	var floor_row := Rect2i(feet.x - 30, floor_y - 2, 61, 2)
	assert_gt(_lit(opened, floor_row), 2, "a small wave along the floor")
	var halo := Rect2i(feet.x - 8, feet.y - 14, 17, 10)
	assert_gt(_lit(opened, halo), 6, "a halo on it")
	var widest := Rect2i(feet.x - 20, feet.y - 9, 41, 3)
	var near: int = _farthest(opened, widest, feet.x)
	_hold_for(0.4)
	_no_sparks()
	var wide: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_farthest(wide, widest, feet.x), near, "the ring round its feet wider")
	var violet: Array[Color] = [_tone().colour]
	assert_gte(_lit(wide, mark, violet), 16, "the mark violet after its first moment")
	_hold_for(0.45)
	var gone: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(gone, Rect2i(feet.x - 20, floor_y - 30, 41, 30)), 0, "gone by 0.9 s")
	assert_eq(used.target_id, act.target, "on the target it aimed at")


# --- R3 ------------------------------------------------------------------------


func test_r3_hex_swarms_augments() -> void:
	_fight([&"spreading_swarm", &"lingering_hex", &"second_swarm"])
	var used: SimEvent = _cast(HEX)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"swarm")
	if act == null:
		return
	var swarm: WitchDoctorHexSwarm.Swarm = _drawer().shape_of(act) as WitchDoctorHexSwarm.Swarm
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var bled: Array[int] = _named_at(used.tick, SimEvent.Kind.STATUS_BEGAN)
	bled.erase(used.target_id)
	var beside: int = 0
	var away: int = 0
	for monster: Combatant in _battle.monsters:
		var feet: Vector2 = _figure_foot(monster.id)
		var mark := Rect2i(roundi(feet.x) - 3, roundi(feet.y) - 11, 6, 6)
		if bled.has(monster.id):
			beside += 1
			assert_gte(_lit(drawn, mark), 10, "Spreading Swarm: the mark on %d" % monster.id)
		elif monster.id != used.target_id:
			var clear: bool = absf(feet.x - _feet_of(used.target_id).x) > 24.0
			for other: int in bled:
				clear = clear and absf(_feet_of(other).x - feet.x) > 24.0
			if clear:
				away += 1
				assert_eq(_lit(drawn, mark), 0, "none on %d, out of reach" % monster.id)
	assert_gt(beside, 0, "a second enemy reached")
	assert_gt(away, 0, "and one out of reach")
	var second: AbilityEffect = _added_effect(HEX, &"second_swarm")
	_play_to(_tick_of(second, used.tick) - 1)
	assert_eq(swarm.second_since, -INF, "no Second Swarm before its landing")
	_play_tick()
	assert_gt(swarm.second_since, -INF, "Second Swarm at its landing")
	_hold_for(0.05)
	var flying: Dictionary[Vector2i, Color] = await _snap()
	var to: Vector2 = swarm.second_at
	var lo: int = roundi(minf(swarm.staff.x, to.x))
	var span := Rect2i(lo, _floor_row() - 50, roundi(absf(to.x - swarm.staff.x)) + 1, 50)
	var hot: Array[Color] = [_tone().hot]
	assert_gte(_lit(flying, span, hot), 4, "spirits toward the enemy it reached")
	_hold_for(WitchDoctorHexSwarm.SECOND_FLY)
	var stood: Dictionary[Vector2i, Color] = await _snap()
	var on := Rect2i(roundi(to.x) - 3, roundi(to.y) - 11, 6, 6)
	assert_gte(_lit(stood, on), 10, "and the mark stands on it")
	var lingering: AbilityEffect = _added_effect(HEX, &"lingering_hex")
	_play_to(_tick_of(lingering, used.tick) - 1)
	assert_true(_drawer().acts().has(act), "the swarm waits for Lingering Hex")
	assert_eq(swarm.again_since, -INF, "no flare before Lingering Hex lands")
	_play_tick()
	assert_gt(swarm.again_since, -INF, "Lingering Hex: the mark again at its landing")
	var again: Dictionary[Vector2i, Color] = await _snap()
	var at: Vector2i = Vector2i(swarm.again_at.round())
	var flare := Rect2i(at.x - 3, at.y - 11, 6, 6)
	assert_gte(_lit(again, flare, [Color.WHITE]), 10, "flaring white")


# --- R4 ------------------------------------------------------------------------


func test_r4_pinprick() -> void:
	_fight()
	var used: SimEvent = _cast(PIN)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"doll")
	if act == null:
		return
	var look: WitchDoctorPinprick = _drawer()._looks[PIN] as WitchDoctorPinprick
	var doll: WitchDoctorPinprick.Doll = _drawer().shape_of(act) as WitchDoctorPinprick.Doll
	_hold_for(0.35)
	_no_sparks()
	var up: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = look.doll_middle(doll, act.age)
	var doll_box := Rect2i(roundi(middle.x) - 5, roundi(middle.y) - 8, 10, 16)
	var doctor: Vector2 = _feet_of(_user)
	assert_gt((middle.x - doctor.x) * doll.facing, 8.0, "a doll before the Witch Doctor")
	assert_gte(_lit(up, doll_box), 40, "drawn there")
	var target: Vector2 = _feet_of(used.target_id)
	var lo: int = roundi(minf(middle.x, target.x)) + 10
	var between := Rect2i(lo, roundi(middle.y) - 10, roundi(absf(target.x - middle.x)) - 20, 30)
	var dots: Array[Color] = [_tone().dim]
	assert_gt(_lit(up, between, dots), 3, "a dotted line to the target")
	var hard_wide: int = 0
	var small_wide: int = 0
	var landings: Array[int] = []
	for k: int in 2:
		landings.append(_tick_of(_added_effect(PIN), used.tick, k))
	landings.append(_tick_of(Content.ability(PIN).effects[1], used.tick))
	for n: int in landings.size():
		_play_to(landings[n] - 1)
		assert_eq(doll.pins, n, "%d pins before landing %d" % [n, n])
		_play_tick()
		assert_eq(doll.pins, n + 1, "a pin at landing %d" % n)
		assert_eq(doll.in_doll[n], 1, "in the doll")
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var way := Vector2(cos(doll.angle[n]) * doll.facing, sin(doll.angle[n]))
		var mid: Vector2 = look.doll_middle(doll, act.age)
		var head: Vector2 = (mid + way * (WitchDoctorPinprick.PIN_TO + 7.0)).round()
		var at_head: Color = drawn.get(Vector2i(head), Color.BLACK)
		assert_eq(at_head, Color.WHITE, "its white point in the doll")
		var point: Vector2 = WitchDoctorPinprick.point_on(doll.on[n], way)
		var at_point: Color = drawn.get(Vector2i(point), Color.BLACK)
		assert_eq(at_point, Color.WHITE, "on the target the same")
		var shaft := Rect2i(roundi(point.x) - 8, roundi(point.y) - 8, 17, 17)
		var wide: int = _lit(drawn, shaft, [_tone().colour])
		if n == 2:
			hard_wide = wide
		else:
			small_wide = maxi(small_wide, wide)
	assert_eq(doll.hard[2], 1, "the third is hard")
	assert_gt(hard_wide, small_wide, "and drawn wider")
	assert_true(_drawer().acts().has(act), "the doll stands for its pin")
	_hold_for(WitchDoctorPinprick.PIN_FLY + WitchDoctorPinprick.FADE + 0.02)
	var after: Dictionary[Vector2i, Color] = await _snap()
	var middle_now: Vector2 = look.doll_middle(doll, act.age)
	var box := Rect2i(roundi(middle_now.x) - 6, roundi(middle_now.y) - 10, 12, 20)
	assert_eq(_lit(after, box), 0, "the doll gone after")
	_hold_for(WitchDoctorPinprick.PIN_LIFE)
	assert_false(_drawer().acts().has(act), "and its pins")


# --- R5 ------------------------------------------------------------------------


func test_r5_pinpricks_augments() -> void:
	_fight([&"fourth_pin", &"needle_storm", &"voodoo_mark", &"shared_pain"])
	var used: SimEvent = _cast(PIN)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"doll")
	if act == null:
		return
	var doll: WitchDoctorPinprick.Doll = _drawer().shape_of(act) as WitchDoctorPinprick.Doll
	var shared: AbilityEffect = _added_effect(PIN, &"shared_pain")
	var hard: int = _tick_of(shared, used.tick)
	_play_to(hard - 1)
	var stood: Dictionary[int, Vector2] = {}
	for monster: Combatant in _battle.monsters:
		stood[monster.id] = _figure_foot(monster.id)
	_play_tick()
	var struck: Array[int] = _named_at(hard)
	var beside: int = 0
	var away: int = 0
	for id: int in stood:
		if id == used.target_id:
			continue
		var on_it: int = 0
		for i: int in doll.pins:
			var here: bool = doll.on[i].distance_to(stood[id]) < 4.0
			on_it += 1 if doll.in_doll[i] == 0 and here else 0
		if struck.has(id):
			beside += 1
			assert_eq(on_it, 1, "Shared Pain: a pin on %d, struck" % id)
			continue
		var clear: bool = true
		for other: int in struck:
			clear = clear and absf(stood[other].x - stood[id].x) > 12.0
		if clear:
			away += 1
			assert_eq(on_it, 0, "none on %d, out of reach" % id)
	assert_gt(beside, 0, "a second enemy struck")
	assert_gt(away, 0, "and one out of reach")
	var fourth: AbilityEffect = _added_effect(PIN, &"fourth_pin")
	_play_to(_tick_of(fourth, used.tick))
	var in_doll: int = 0
	for i: int in doll.pins:
		in_doll += doll.in_doll[i]
	assert_eq(in_doll, 4, "Fourth Pin: four pins in the doll")
	var storm: AbilityEffect = _added_effect(PIN, &"needle_storm")
	var last: int = _tick_of(storm, used.tick, storm.repeats - 1)
	_play_to(last - 1)
	assert_true(_drawer().acts().has(act), "Needle Storm: the doll stands")
	assert_eq(doll.fade_since, INF, "not fading before its last pin")
	assert_eq(
		in_doll + storm.repeats - 1, _in_doll(doll), "a pin at each storm landing but the last"
	)
	_play_tick()
	assert_lt(doll.fade_since, INF, "it goes after the last")
	assert_eq(_in_doll(doll), in_doll + storm.repeats, "the last pin in it")


static func _in_doll(doll: WitchDoctorPinprick.Doll) -> int:
	var found: int = 0
	for i: int in doll.pins:
		found += doll.in_doll[i]
	return found


# --- R6 ------------------------------------------------------------------------


func test_r6_soul_siphon() -> void:
	_fight([], true)
	var used: SimEvent = _cast(SOUL)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"coil")
	if act == null:
		return
	var look: WitchDoctorSoulSiphon = _drawer()._looks[SOUL] as WitchDoctorSoulSiphon
	var coil: WitchDoctorSoulSiphon.Coil = _drawer().shape_of(act) as WitchDoctorSoulSiphon.Coil
	var target: CharacterSprite = _world.character(used.target_id)
	var scale: Vector2 = target.scale
	var lo: int = roundi(minf(coil.from.x, coil.staff.x))
	var long: int = roundi(absf(coil.staff.x - coil.from.x))
	var between := Rect2i(
		lo, roundi(coil.staff.y) - 6, long + 1, roundi(coil.from.y - coil.staff.y) + 12
	)
	_hold_for(0.03)
	var short: Dictionary[Vector2i, Color] = await _snap()
	_hold_for(0.12)
	var longer: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(
		_columns(longer, between), _columns(short, between) + 4, "the coil longer a moment later"
	)
	assert_gt(_columns(longer, between), long * 3 / 4, "between the target and the staff")
	var hot: Array[Color] = [_tone().hot]
	var bead: Vector2 = look.bead_at(coil, 0, act.age)
	var at_bead: Color = longer.get(Vector2i(bead.round()), Color.BLACK)
	assert_eq(at_bead, _tone().hot, "a bead on it")
	var bead_then: float = absf(bead.x - coil.staff.x)
	_hold_for(0.05)
	var moved: Vector2 = look.bead_at(coil, 0, act.age)
	assert_lt(absf(moved.x - coil.staff.x), bead_then, "nearer the staff a moment later")
	var own: AbilityEffect = _added_effect(SOUL)
	for k: int in own.repeats:
		_play_to(_tick_of(own, used.tick, k) - 1)
		var dots: int = coil.dots
		_play_tick()
		assert_eq(coil.dots, dots + 1, "a dot on the target at landing %d" % k)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var dot: Vector2i = Vector2i(coil.dot_at[dots].round())
		assert_gt(_lit(drawn, Rect2i(dot.x - 1, dot.y - 1, 2, 2), hot), 0, "drawn there")
		_mote_over_allies("landing %d" % k)
		if k < own.repeats - 1:
			assert_eq(coil.pulled, INF, "the coil stands")
	assert_lt(coil.pulled, INF, "pulled in at the last")
	_hold_for(WitchDoctorSoulSiphon.PULL + 0.05)
	_no_sparks()
	var halo: Dictionary[Vector2i, Color] = await _snap()
	var mid := Rect2i(lo + long / 4, between.position.y, long / 2, between.size.y)
	assert_eq(_lit(halo, mid), 0, "the coil gone")
	var staff := Rect2i(roundi(coil.staff.x) - 11, roundi(coil.staff.y) - 6, 23, 13)
	assert_gt(_lit(halo, staff), 4, "a halo at the staff")
	assert_eq(target.scale, scale, "the target's sprite not scaled")


func test_r6_the_fallen_are_not_mended() -> void:
	_fight()
	var fallen: int = _battle.heroes[0].id
	_fell(fallen)
	_use(SOUL)
	var told: Array[SimEvent] = [_landing(SOUL)]
	for hero: Combatant in _battle.heroes:
		told.append(_by_hero(SimEvent.Kind.HEALED, SOUL, hero.id, 5))
	_hear(told)
	assert_false(_ally_ids().has(fallen), "(the Knight has fallen)")
	assert_eq(_motes_over(fallen), 0, "no mote over it, though a heal is told on it")
	_mote_over_allies("those who stand")


## How many columns of [param drawn] in [param box] have a pixel.
static func _columns(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> int:
	var columns: Dictionary[int, bool] = {}
	for place: Vector2i in drawn:
		if box.has_point(place):
			columns[place.x] = true
	return columns.size()


# --- R7 ------------------------------------------------------------------------


func test_r7_soul_siphons_augments() -> void:
	_fight([&"deep_draw", &"shared_soul"], true)
	var used: SimEvent = _cast(SOUL)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"coil")
	if act == null:
		return
	var coil: WitchDoctorSoulSiphon.Coil = _drawer().shape_of(act) as WitchDoctorSoulSiphon.Coil
	var deep: AbilityEffect = _added_effect(SOUL, &"deep_draw")
	var sixth: int = _tick_of(deep, used.tick, deep.repeats - 1)
	assert_eq(coil.last_tick, sixth, "Deep Draw: until the sixth landing")
	var soul: AbilityEffect = _added_effect(SOUL, &"shared_soul")
	_play_to(_tick_of(soul, used.tick))
	_mote_over_allies("Shared Soul")
	_play_to(sixth - 1)
	assert_true(_drawer().acts().has(act), "the coil stands at the fifth")
	assert_eq(coil.pulled, INF, "not pulled in")
	assert_eq(coil.dots, 5, "a dot at each of five")
	_play_tick()
	assert_lt(coil.pulled, INF, "pulled in at the sixth")
	# Shared Soul alone: its mending, after the last draw, is the last landing the coil waits for.
	_fight([&"shared_soul"], true)
	used = _cast(SOUL)
	coil = _drawer().shape_of(_sole(&"coil")) as WitchDoctorSoulSiphon.Coil
	if used == null or coil == null:
		return
	var mended: int = _tick_of(soul, used.tick)
	assert_gt(mended, _tick_of(_added_effect(SOUL), used.tick, 2), "after the last draw")
	assert_eq(coil.last_tick, mended, "Shared Soul: until its mending")
	_play_to(mended - 1)
	assert_eq(coil.pulled, INF, "the coil stands for Shared Soul's mending")
	_play_tick()
	assert_lt(coil.pulled, INF, "pulled in at its mending")


# --- R8 ------------------------------------------------------------------------


func test_r8_big_juju() -> void:
	_fight()
	var used: SimEvent = _cast(JUJU)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"skull")
	if act == null:
		return
	var look: WitchDoctorBigJuju = _drawer()._looks[JUJU] as WitchDoctorBigJuju
	var skull: WitchDoctorBigJuju.Skull = _drawer().shape_of(act) as WitchDoctorBigJuju.Skull
	var x: int = roundi(_feet_of(used.target_id).x)
	var floor_y: int = _floor_row()
	var over := Rect2i(x - 12, floor_y - 70, 25, 66)
	var dim: Array[Color] = [_tone().dim]
	_hold_for(0.3)
	var formed: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(formed, over, dim), 150, "a great skull over the target")
	assert_lt(_lowest(formed, over), floor_y - 26, "hanging over it")
	var shut: int = _lowest(formed, over)
	_play_to(skull.due_tick - 1)
	var opened: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lowest(opened, over), shut + 4, "its jaw open a moment later")
	var top: float = look.skull_top(skull, act.age)
	_play_tick()
	assert_gt(skull.bite_since, -INF, "it bites at the landing")
	_hold_for(WitchDoctorBigJuju.DROP)
	_no_sparks()
	var bit: Dictionary[Vector2i, Color] = await _snap()
	assert_gte(look.skull_top(skull, act.age), top + WitchDoctorBigJuju.DROP_BY - 3.5, "lower")
	var half: float = _added_effect(JUJU).radius * World.TILE
	_hold_for(0.25)
	_no_sparks()
	var waved: Dictionary[Vector2i, Color] = await _snap()
	var floor_row := Rect2i(x - 60, floor_y - 2, 121, 2)
	assert_gt(_farthest(waved, floor_row, roundi(skull.x)), roundi(half * 0.8), "a wave across")
	assert_gt(_lit(bit, over, dim), 100, "the skull still there as it bites")
	_hold_for(WitchDoctorBigJuju.GONE - WitchDoctorBigJuju.DROP - 0.25 + 0.02)
	var gone: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(gone, over, dim), 0, "gone by 0.35 s")
	# A Big Juju told by hand whose landing reaches no one: the skull fades with no wave.
	_hold_for(0.5)
	var foe: int = used.target_id
	var told := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, _user, foe)
	told.ability_id = JUJU
	_world.sim_event.emit(told)
	_frame(0)
	var alone: ClassDrawer.Act = _drawer().find(&"skull", _user)
	var empty: WitchDoctorBigJuju.Skull = _drawer().shape_of(alone) as WitchDoctorBigJuju.Skull
	_play_to(empty.due_tick)
	var landing: SimEvent = _effect_landed(_sim, _user, JUJU, 0, _battle.combatant(foe).x)
	landing.radius = 1.5
	_world.sim_event.emit(landing)
	_frame(0)
	_play_tick()
	_play_tick()
	assert_eq(empty.bite_since, -INF, "no bite when the landing reached no one")
	assert_gt(empty.fade_since, -INF, "the skull fades where it hangs")
	_no_sparks()
	var quiet: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(quiet, floor_row), 0, "with no wave")
	_hold_for(WitchDoctorBigJuju.GONE)
	assert_false(_drawer().acts().has(alone), "and is gone")


## The lowest row of [param drawn] in [param box], or -1.
static func _lowest(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> int:
	var low: int = -1
	for place: Vector2i in drawn:
		if box.has_point(place):
			low = maxi(low, place.y)
	return low


# --- R9 ------------------------------------------------------------------------


func test_r9_big_jujus_augments() -> void:
	_fight([&"bigger_juju", &"aftershock", &"dread", &"skulls_favour"])
	var used: SimEvent = _cast(JUJU)
	if used == null:
		return
	var act: ClassDrawer.Act = _sole(&"skull")
	if act == null:
		return
	var skull: WitchDoctorBigJuju.Skull = _drawer().shape_of(act) as WitchDoctorBigJuju.Skull
	_play_to(skull.due_tick)
	var plain: float = _added_effect(JUJU).radius * World.TILE
	assert_almost_eq(skull.wave_half, plain + World.TILE, 0.5, "Bigger Juju: a wider wave")
	_mote_over_allies("Skull's Favour")
	var shock: AbilityEffect = _added_effect(JUJU, &"aftershock")
	_play_to(_tick_of(shock, used.tick) - 1)
	assert_eq(skull.shock_since, -INF, "no Aftershock before its landing")
	_play_tick()
	assert_gt(skull.shock_since, -INF, "Aftershock at its landing")
	_hold_for(0.2)
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var floor_y: int = _floor_row()
	var x: int = roundi(skull.shock_x)
	assert_gt(_lit(drawn, Rect2i(x - 40, floor_y - 2, 81, 2)), 2, "a wave where it fell")
	var above := Rect2i(x - 14, floor_y - 70, 29, 60)
	assert_eq(_lit(drawn, above, [_tone().dim]), 0, "with no skull")


# --- R10 -----------------------------------------------------------------------


func test_r10_the_landing_that_ends_the_fight_is_drawn() -> void:
	for ability: StringName in _four:
		await _killing(ability)


func test_r10_what_waits_ends_with_the_fight() -> void:
	for ability: StringName in _four:
		await _ends_with_fight(ability)


## [param ability]'s blow or landing kills the last monster and ends the fight: it is drawn, and
## what it starts plays out.
func _killing(ability: StringName) -> void:
	_fight([], true)
	if ability == HEX:
		var started: SimEvent = _cast(HEX, SimEvent.Kind.ABILITY_STARTED)
		var swarm := _drawer().shape_of(_sole(&"swarm")) as WitchDoctorHexSwarm.Swarm
		_play_to(started.tick + Combatant.seconds_to_ticks(swarm.windup) - 1)
		_last_left(started.target_id)
		_cast(HEX)
		_play_tick()
		assert_null(_battle, "Hex Swarm's blow ended the fight")
		assert_gt(swarm.hit_since, -INF, "and its blow is drawn")
		var marked: Dictionary[Vector2i, Color] = await _snap()
		var feet: Vector2i = Vector2i(swarm.hit_at.round())
		assert_gt(_lit(marked, Rect2i(feet.x - 3, feet.y - 11, 6, 6)), 8, "its mark plays out")
		return
	var used: SimEvent = _cast(ability)
	if used == null:
		return
	var look: StringName = {PIN: &"doll", SOUL: &"coil", JUJU: &"skull"}[ability]
	var act: ClassDrawer.Act = _sole(look)
	_play_to(_tick_of(_added_effect(ability), used.tick) - 1)
	_last_left(used.target_id)
	_play_tick()
	assert_null(_battle, "%s's landing ended the fight" % ability)
	assert_true(_drawer().acts().has(act), "%s: its look is kept" % ability)
	_hold_for(0.05)
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	match ability:
		PIN:
			var doll := _drawer().shape_of(act) as WitchDoctorPinprick.Doll
			assert_eq(doll.pins, 1, "the killing pin is drawn")
			var look_of: WitchDoctorPinprick = _drawer()._looks[PIN] as WitchDoctorPinprick
			var mid: Vector2 = look_of.doll_middle(doll, act.age)
			var box := Rect2i(roundi(mid.x) - 5, roundi(mid.y) - 8, 10, 16)
			assert_gt(_lit(drawn, box), 20, "in the doll, which stands for it")
		SOUL:
			var coil := _drawer().shape_of(act) as WitchDoctorSoulSiphon.Coil
			assert_eq(coil.dots, 1, "the killing draw is drawn")
			assert_lt(coil.pulled, INF, "and the coil pulls in")
			_hold_for(WitchDoctorSoulSiphon.PULL)
			var halo: Dictionary[Vector2i, Color] = await _snap()
			var at := Rect2i(roundi(coil.staff.x) - 11, roundi(coil.staff.y) - 6, 23, 13)
			assert_gt(_lit(halo, at), 4, "its halo at the staff")
		JUJU:
			var skull := _drawer().shape_of(act) as WitchDoctorBigJuju.Skull
			assert_gt(skull.bite_since, -INF, "the killing bite is drawn")
			var x: int = roundi(skull.x)
			var row := Rect2i(x - 40, _floor_row() - 2, 81, 2)
			assert_gt(_lit(drawn, row), 2, "its wave plays out")


## The fight ends while [param ability]'s use waits on it.
func _ends_with_fight(ability: StringName) -> void:
	_fight()
	if ability == HEX:
		_cast(HEX, SimEvent.Kind.ABILITY_STARTED)
		_fell_all()
		_play_tick()
		assert_eq(_acts_of(&"swarm").size(), 0, "the spirits end with the fight")
		return
	var used: SimEvent = _cast(ability)
	if used == null:
		return
	var look: StringName = {PIN: &"doll", SOUL: &"coil", JUJU: &"skull"}[ability]
	var act: ClassDrawer.Act = _sole(look)
	if ability == JUJU:
		var skull := _drawer().shape_of(act) as WitchDoctorBigJuju.Skull
		_play_to(used.tick + 2)
		_fell_all()
		_play_tick()
		assert_null(_battle, "the fight is over")
		assert_false(_drawer().acts().has(act), "the hovering skull ends with the fight")
		_fight()
		used = _cast(JUJU)
		act = _sole(look)
		skull = _drawer().shape_of(act) as WitchDoctorBigJuju.Skull
		_play_to(skull.due_tick)
		assert_gt(skull.bite_since, -INF, "a skull bites")
		_fell_all()
		_play_tick()
		assert_null(_battle, "and the fight is over")
		assert_true(_drawer().acts().has(act), "its wave already begun plays out")
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var row := Rect2i(roundi(skull.x) - 40, _floor_row() - 2, 81, 2)
		assert_gt(_lit(drawn, row), 2, "drawn after the fight")
		return
	_play_to(used.tick + 1)
	_fell_all()
	_play_tick()
	assert_null(_battle, "the fight is over")
	assert_false(_drawer().acts().has(act), "the %s ends with the fight" % look)
