extends DrawnAbilitiesFixture
## Acceptance tests for specs/156-the-tinkers-abilities-drawn/spec.md, one per requirement (R1 is
## every drawer's, in test_380_every_drawer; R11 was the lane's measurement, R12 Zak's reading of
## the pages).

const SEED: int = 156
const LOB: StringName = &"gadget_lob"
const SENTRY: StringName = &"sentry"
const SCAN: StringName = &"scan_beam"
const WELDER: StringName = &"arc_welder"
## Pixels a figure's end may stand from where it is looked for.
const NEAR: float = 2.0


func before_all() -> void:
	_of_class(&"tinker", SEED)


func _drawer() -> TinkerDrawer:
	return super() as TinkerDrawer


## The box between x [param a] and [param b], [param spare] pixels in at each end, from row
## [param top] to [param bottom].
static func _between(a: float, b: float, top: float, bottom: float, spare: int = 0) -> Rect2i:
	var left: int = roundi(minf(a, b)) + spare
	return Rect2i(left, roundi(top), roundi(absf(b - a)) - spare * 2, roundi(bottom - top) + 1)


## The top left corner of the brackets round fighter [param id]'s picture.
func _corner(id: int) -> Rect2i:
	return Rect2i(_drawer().box_of(id, TinkerScan.BRACKET_WIDE).position, Vector2i(3, 3))


## Plays until square [param i] of [param act]'s burst has opened to its size, and reads it.
func _opened(act: ClassDrawer.Act, i: int = 0) -> Dictionary[Vector2i, Color]:
	var burst: TinkerBurst = _shape_of(act) as TinkerBurst
	while burst != null and act.age < burst.since[i] + 0.16:
		_play_frames()
	return await _snap()


## True if the four sides of the square of [param half] pixels about [param centre] are drawn
## whole, but for [param gap] pixels at each corner.
static func _sides_of(
	drawn: Dictionary[Vector2i, Color], centre: Vector2, half: int, gap: int = 2
) -> bool:
	var x: int = roundi(centre.x)
	var y: int = roundi(centre.y)
	for i: int in range(-half + gap, half - gap + 1):
		for place: Vector2i in [
			Vector2i(x + i, y - half),
			Vector2i(x + i, y + half),
			Vector2i(x - half, y + i),
			Vector2i(x + half, y + i)
		]:
			if not drawn.has(place):
				return false
	return true


## Plays a use of [param ability] to its landing [param k] of [param effect], which kills the
## target: two frames on, hot or white pixels stand all along the line from where [param from]
## says [param look]'s act starts to near where the target stood.
func _check_killing(
	ability: StringName, effect: AbilityEffect, k: int, look: StringName, from: Callable
) -> void:
	var used: SimEvent = _cast(ability)
	_play_to(_tick_of(effect, used.tick, k) - 1)
	var target: Combatant = _battle.combatant(used.target_id)
	target.health = 1
	var start: Vector2 = from.call(_sole(look))
	var end: Vector2 = _drawer().middle_of(target.id).move_toward(start, 12.0)
	_play_frames(2)
	assert_false(target.is_alive(), "%s: its landing %d kills" % [ability, k])
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var lit: int = _lit_along(drawn, start, end, [_tone().hot, Color.WHITE])
	assert_gt(lit, start.distance_to(end) * 0.7, "%s: the killing landing's streak" % ability)


## With [param with] and [param augment] held, [param augment]'s landing of [param ability] bursts
## round the target though a fighter beside it is told of first.
func _check_round_the_target(ability: StringName, with: StringName, augment: StringName) -> void:
	_fight([with, augment])
	var used: SimEvent = _cast(ability)
	var other: int = _foe_ids()[1] if _foe_ids()[0] == used.target_id else _foe_ids()[0]
	var at: float = _feet_of(used.target_id).x
	_hear(
		[
			_landing(ability, augment, at / World.TILE),
			_by_hero(SimEvent.Kind.HIT, ability, other),
			_by_hero(SimEvent.Kind.HIT, ability, used.target_id),
		]
	)
	var burst: TinkerBurst = _shape_of(_acts_of(&"burst")[-1]) as TinkerBurst
	var x: float = burst.at[burst.at.size() - 1].x if burst != null else -1.0
	assert_almost_eq(x, at, NEAR, "%s: round the target" % augment)


## Kills fighter [param id] in the fight, by the Tinker's hand.
func _kill(id: int) -> void:
	var battle: Battle = _battle
	var monster: Combatant = battle.combatant(id)
	battle.deal(_fighter(), monster, monster.health, false, Battle.Via.ACTION)


# --- R2 ------------------------------------------------------------------------


func test_r2_gadget_lob() -> void:
	_fight()
	var started: SimEvent = _cast(LOB, SimEvent.Kind.ABILITY_STARTED)
	if started == null:
		return
	var lob: ClassDrawer.Act = _sole(&"lob")
	var flights: TinkerLob.Flights = _shape_of(lob) as TinkerLob.Flights
	var target: int = started.target_id
	var hand: Vector2 = flights.place(0, flights.off[0])
	var top: Vector2 = flights.place(0, (flights.off[0] + flights.lands[0]) / 2.0)
	var down: Vector2 = flights.place(0, flights.lands[0])
	var feet: Vector2 = _world.character(target).position
	assert_almost_eq(hand.x, _feet_of(_user).x, 8.0, "it leaves the Tinker's hand")
	assert_lt(top.y, minf(hand.y, down.y) - 8.0, "higher mid-way")
	assert_almost_eq(down.x, feet.x, NEAR, "it comes down at the target")
	assert_almost_eq(down.y, feet.y, 6.0, "at its feet")
	var use_tick: int = started.tick + started.amount
	assert_almost_eq(flights.lands[0], started.amount / 10.0, 0.001, "landing at the use's tick")
	while lob.age < (flights.off[0] + flights.lands[0]) / 2.0:
		_play_frames()
	var flying: Dictionary[Vector2i, Color] = await _snap()
	var at: Vector2 = flights.place(0, lob.age)
	var box := Rect2i(roundi(at.x) - 1, roundi(at.y) - 1, 3, 3)
	assert_gte(_lit(flying, box, [_tone().dim]), 8, "a dark square in the air")
	var drone: Vector2 = flights.drone
	var dashes: Rect2i = _between(drone.x, at.x, minf(drone.y, at.y) - 4, _floor_y(), 2)
	assert_gt(_lit(flying, dashes, [_tone().colour]), 2, "a dashed line from the drone with it")
	var used: SimEvent = _cast(LOB)
	assert_eq(used.tick if used != null else -1, use_tick, "the ability lands as the wind-up ends")
	assert_false(_drawer().acts().has(lob), "the gadget is down")
	var burst_act: ClassDrawer.Act = _sole(&"burst")
	var burst: TinkerBurst = _shape_of(burst_act) as TinkerBurst
	var centre: Vector2 = burst.at[0]
	assert_almost_eq(centre.x, _feet_of(target).x, NEAR, "the burst is at the target")
	var radius: int = roundi(Content.ability(LOB).effects[0].radius * World.TILE)
	var square: Dictionary[Vector2i, Color] = await _opened(burst_act)
	assert_true(
		_sides_of(square, centre, radius), "a square across the radius, four straight sides"
	)
	var diagonal: int = roundi(radius * 0.7)
	for side: int in [-1, 1]:
		var corner := Vector2i(roundi(centre.x) + side * diagonal, roundi(centre.y) + diagonal)
		assert_false(square.has(corner), "no ring through %s" % corner)
	var high := Rect2i(roundi(centre.x) - 30, roundi(centre.y) - 50, 60, 24)
	var early: int = _lit(square, high)
	assert_gt(burst.bit_at.size(), 10, "ones and zeros begin")
	while burst_act.age < 0.6:
		_play_frames()
	var risen: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(risen, high), early + 4, "and rise")


# --- R3 ------------------------------------------------------------------------


func test_r3_lobs_augments() -> void:
	_fight([&"cluster"])
	var used: SimEvent = _cast(LOB)
	var burst: TinkerBurst = _shape_of(_sole(&"burst")) as TinkerBurst
	var cluster: AbilityEffect = _added_effect(LOB, &"cluster")
	var spots: Dictionary[float, bool] = {}
	for k: int in cluster.repeats:
		_play_into(_tick_of(cluster, used.tick, k))
		var pops: int = burst.kind.count(TinkerBurst.Kind.POP)
		assert_eq(pops, k + 1, "Cluster: a square pops at landing %d" % k)
		var spot: Vector2 = burst.at[burst.at.size() - 1]
		spots[spot.x] = true
		var bottom: float = spot.y + TinkerLob.POP_HALF
		assert_eq(bottom, _floor_y() - 1.0, "on the room's floor")
	assert_eq(spots.size(), 3, "three squares, one a landing, apart")
	_fight([&"big_bang"])
	_cast(LOB)
	var wide: ClassDrawer.Act = _sole(&"burst")
	burst = _shape_of(wide) as TinkerBurst
	var radius: int = roundi((1.5 + 1.5) * World.TILE)
	var wider: Dictionary[Vector2i, Color] = await _opened(wide)
	assert_true(
		_sides_of(wider, burst.at[0], radius), "Big Bang: the square spans the wider radius"
	)
	_fight([&"cluster", &"second_lob"])
	used = _cast(LOB)
	var second: AbilityEffect = _added_effect(LOB, &"second_lob")
	_play_into(_tick_of(second, used.tick) - 1)
	var lob: ClassDrawer.Act = _sole(&"lob")
	var flights: TinkerLob.Flights = _shape_of(lob) as TinkerLob.Flights
	assert_eq(flights.off.size(), 2, "Second Lob: a second gadget, in the air before its landing")
	var flying: Dictionary[Vector2i, Color] = await _snap()
	var at: Vector2 = flights.place(1, lob.age)
	var box := Rect2i(roundi(at.x) - 1, roundi(at.y) - 1, 3, 3)
	assert_gt(_lit(flying, box, [_tone().dim]), 6, "drawn")
	burst = _shape_of(_sole(&"burst")) as TinkerBurst
	_play_into(_tick_of(second, used.tick))
	assert_eq(burst.kind.count(TinkerBurst.Kind.OPENING), 2, "it bursts the same at its landing")
	_check_round_the_target(LOB, &"cluster", &"second_lob")
	_fight([&"shock_coil", &"live_wire"])
	used = _cast(LOB)
	var wire: AbilityEffect = _added_effect(LOB, &"live_wire")
	var patch: ClassDrawer.Act = _sole(&"wire")
	var last: int = _tick_of(wire, used.tick, wire.repeats - 1)
	assert_eq(patch.end_tick, last + TinkerLook.PAST_LAST, "Live Wire: for the patch's ticks")
	var floor_box := Rect2i(
		roundi(patch.at.x - patch.reach) - 2,
		roundi(_floor_y()) - 12,
		roundi(patch.reach) * 2 + 4,
		12
	)
	var sparks: TinkerLob.Wire = _shape_of(patch) as TinkerLob.Wire
	var seen_bright: int = 0
	for k: int in wire.repeats:
		_play_into(_tick_of(wire, used.tick, k) - 1)
		_play_frames(3)
		var quiet: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_lit(quiet, floor_box), 4, "sparks stand on the floor before landing %d" % k)
		_play_into(_tick_of(wire, used.tick, k))
		assert_almost_eq(sparks.flared, patch.age, 0.02, "they flare at landing %d" % k)
		if not _acts_of(&"burst").is_empty():
			continue  # the gadget's own square is as bright
		var hot: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(
			_bright(hot, floor_box), _bright(quiet, floor_box) + 8, "bright at landing %d" % k
		)
		seen_bright += 1
	assert_gt(seen_bright, 1, "(more than one landing read with the square gone)")
	_play_into(_sim.tick + TinkerLook.PAST_LAST)
	assert_false(_drawer().acts().has(patch), "and gone with the patch")


# --- R4 ------------------------------------------------------------------------


func test_r4_sentry() -> void:
	_fight()
	var used: SimEvent = _cast(SENTRY)
	var turret_act: ClassDrawer.Act = _sole(&"turret")
	var turret: TinkerSentry.Turret = _shape_of(turret_act) as TinkerSentry.Turret
	var target: int = used.target_id
	var toward: float = signf(_feet_of(target).x - _feet_of(_user).x)
	assert_eq(turret.spot.y, _floor_y() - 1.0, "the turret on the floor")
	assert_between(
		(turret.spot.x - _feet_of(_user).x) * toward, 4.0, 20.0, "just in front of the Tinker"
	)
	_play_frames(GAME_STEPS_PER_TICK * 5)
	var standing: Dictionary[Vector2i, Color] = await _snap()
	var under := Rect2i(roundi(turret.spot.x) - 4, roundi(turret.spot.y) - 5, 9, 6)
	assert_gt(_lit(standing, under, [_tone().dim]), 10, "a dark box on two feet")
	assert_gt(_lit(standing, under, [_tone().colour]), 16, "edged in the class colour")
	assert_eq(_bright(standing, under), 1, "with a hot eye")
	var corner: Rect2i = _corner(target)
	assert_eq(_lit(standing, corner, [_tone().colour]), 5, "brackets round the target")
	_world.character(target).position.x += 8.0
	var moved: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(moved, _corner(target), [_tone().colour]), 5, "that follow it")
	assert_eq(_lit(moved, corner, [_tone().colour]), 0, "from where it stood")
	var middle: Vector2 = _drawer().middle_of(target)
	var own: AbilityEffect = Content.ability(SENTRY).effects[0]
	var line: Rect2i = _between(turret.spot.x, middle.x, middle.y - 6, turret.spot.y, 3)
	for k: int in own.repeats:
		_play_to(_tick_of(own, used.tick, k) - 1)
		var sparks: int = _drawer().sparks()
		_play_frames()
		assert_eq(turret.shots, k + 1, "shot %d" % k)
		assert_gt(_drawer().sparks(), sparks, "a casing at shot %d" % k)
		_play_frames(2)
		var streak: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_lit(streak, line, [_tone().hot]), 4, "a hot streak at shot %d" % k)
		assert_true(_drawer().acts().has(turret_act), "the turret is there at shot %d" % k)
	_play_frames(GAME_STEPS_PER_TICK)
	assert_false(_drawer().acts().has(turret_act), "gone once the last has been seen")
	var muzzle: Callable = func(act: ClassDrawer.Act) -> Vector2:
		return (_shape_of(act) as TinkerSentry.Turret).spot - Vector2(0, 4)
	await _check_killing(SENTRY, own, 1, &"turret", muzzle)
	used = _cast(SENTRY)
	assert_eq(_acts_of(&"turret").size(), 1, "a turret again")
	_kill(used.target_id)
	_play_frames(GAME_STEPS_PER_TICK * 2)
	assert_eq(_acts_of(&"turret").size(), 0, "turret and brackets go with a target that dies")


# --- R5 ------------------------------------------------------------------------


func test_r5_sentrys_augments() -> void:
	_fight([&"long_belt"])
	var used: SimEvent = _cast(SENTRY)
	var turret_act: ClassDrawer.Act = _sole(&"turret")
	var turret: TinkerSentry.Turret = _shape_of(turret_act) as TinkerSentry.Turret
	var belt: AbilityEffect = _added_effect(SENTRY, &"long_belt")
	var own: AbilityEffect = Content.ability(SENTRY).effects[0]
	for k: int in belt.repeats:
		_play_into(_tick_of(belt, used.tick, k))
		assert_true(_drawer().acts().has(turret_act), "Long Belt: the turret there for shot %d" % k)
		assert_eq(turret.shots, own.repeats + k + 1, "its shot %d drawn" % k)
	assert_eq(turret.shots, 10, "ten landings drawn")
	_fight([&"twin_barrels"])
	used = _cast(SENTRY)
	turret = _shape_of(_sole(&"turret")) as TinkerSentry.Turret
	var twin: AbilityEffect = _added_effect(SENTRY, &"twin_barrels")
	assert_true(turret.twin, "Twin Barrels: a second barrel")
	for k: int in 2:
		_play_into(_tick_of(twin, used.tick, k))
		assert_gt(turret.twin_shot, -INF, "a second streak at its landing %d" % k)
		var nearest: Combatant = _battle.aim.nearest_enemy(_fighter())
		assert_eq(turret.twin_to, nearest.id, "to the fighter it struck")
		var streaks: Dictionary[Vector2i, Color] = await _snap()
		var low := Rect2i(roundi(turret.spot.x) - 12, roundi(turret.spot.y) - 3, 24, 2)
		assert_gt(_lit(streaks, low, [_tone().hot]), 0, "from the second barrel")
		_play_into(_tick_of(own, used.tick, k + 1))
		assert_eq(turret.shots, k + 2, "and the first's streak at its own")
	_fight([&"tracer"])
	used = _cast(SENTRY)
	turret = _shape_of(_sole(&"turret")) as TinkerSentry.Turret
	_play_into(_tick_of(_added_effect(SENTRY, &"tracer"), used.tick))
	var traced: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = _drawer().middle_of(used.target_id)
	var away: float = signf(middle.x - turret.spot.x)
	var past: Rect2i = _between(
		middle.x + away * 3.0, middle.x + away * 12.0, middle.y - 6, middle.y + 6
	)
	assert_gt(_lit(traced, past, [Color.WHITE]), 3, "Tracer: a longer white streak")
	_play_frames(GAME_STEPS_PER_TICK * 2)
	var lined: Dictionary[Vector2i, Color] = await _snap()
	var along: Rect2i = _between(turret.spot.x, middle.x, middle.y - 8, turret.spot.y, 4)
	assert_gt(_lit(lined, along, [_tone().dim]), 6, "that leaves a line a moment")
	_fight([&"long_belt", &"last_round"])
	used = _cast(SENTRY)
	var last: AbilityEffect = _added_effect(SENTRY, &"last_round")
	_play_into(_tick_of(last, used.tick))
	var burst_act: ClassDrawer.Act = _sole(&"burst")
	var burst: TinkerBurst = _shape_of(burst_act) as TinkerBurst
	assert_almost_eq(
		burst.at[0].x, _feet_of(used.target_id).x, NEAR, "Last Round: round the target"
	)
	var square: Dictionary[Vector2i, Color] = await _opened(burst_act)
	var radius: int = roundi(last.radius * World.TILE)
	assert_true(_sides_of(square, burst.at[0], radius), "a square across its radius")
	_check_round_the_target(SENTRY, &"long_belt", &"last_round")


# --- R6 ------------------------------------------------------------------------


func test_r6_scan_beam() -> void:
	_fight()
	var tinker: CharacterSprite = _world.character(_user)
	var drone: Sprite2D = sprite_part(tinker, &"drone")
	var rest: Vector2 = drone.global_position - tinker.global_position
	var used: SimEvent = _cast(SCAN)
	var scan_act: ClassDrawer.Act = _sole(&"scan")
	assert_true(_shape_of(scan_act) is TinkerScan.Scan, "its shape kept")
	var target: int = used.target_id
	var look: TinkerScan = TinkerScan.new(_drawer())
	var shown: Dictionary[Vector2i, Color] = await _snap()
	var eye: Vector2 = look.eye_of(scan_act)
	var middle: Vector2 = _drawer().middle_of(target)
	assert_almost_eq(eye.x, _feet_of(target).x, NEAR, "a drone shape over the target")
	assert_lt(eye.y, middle.y - 10.0, "above it")
	var body := Rect2i(roundi(eye.x) - 3, roundi(eye.y) - 2, 7, 4)
	assert_gt(_lit(shown, body, [_tone().dim]), 12, "a dark box")
	assert_eq(_lit(shown, body, [_tone().hot]), 1, "with a hot eye")
	assert_eq(_lit(shown, _corner(target), [_tone().colour]), 5, "brackets at its corners")
	var ends: Dictionary[int, bool] = {}
	var filled: Array[int] = [_lit(shown, _bar(target), [_tone().hot])]
	var heavy: AbilityEffect = Content.ability(SCAN).effects[1]
	while _sim.tick < _tick_of(heavy, used.tick) - 1:
		_play_frames(GAME_STEPS_PER_TICK)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		filled.append(_lit(drawn, _bar(target), [_tone().hot]))
		var x: int = roundi(_feet_of(target).x)
		var foot := Rect2i(x - 14, roundi(_floor_y()) - 1, 28, 1)
		for place: Vector2i in drawn:
			if foot.has_point(place) and drawn[place] == _tone().hot:
				ends[place.x - x] = true
	for i: int in range(1, filled.size()):
		assert_gt(filled[i], filled[i - 1], "the bar longer at tick %d" % i)
	assert_gt(ends.size(), 12, "the beam's end moves across the target")
	_play_into(_tick_of(heavy, used.tick))
	var full: Dictionary[Vector2i, Color] = await _snap()
	var whole: int = TinkerScan.BAR_HALF * 2 + 1
	assert_eq(_lit(full, _bar(target), [Color.WHITE]), whole, "full and white then")
	eye = look.eye_of(scan_act)
	middle = _drawer().middle_of(target)
	var shot: Rect2i = _between(eye.x - 2, eye.x + 2, eye.y + 3, middle.y - 2)
	assert_gt(_lit(full, shot, [Color.WHITE]), (middle.y - eye.y - 6) * 2, "a thick streak")
	var scatter: TinkerBurst = _shape_of(_sole(&"burst")) as TinkerBurst
	assert_gt(scatter.bit_at.size() if scatter != null else 0, 4, "ones and zeros scatter")
	assert_true(drone.is_visible_in_tree(), "the Tinker's drone shows")
	var now: Vector2 = drone.global_position - tinker.global_position
	assert_almost_eq(now.x, rest.x, 1.0, "where it was")
	assert_almost_eq(now.y, rest.y, 3.0, "bobbing as it does")
	_fight()
	var drone_at: Callable = func(act: ClassDrawer.Act) -> Vector2:
		return TinkerScan.new(_drawer()).eye_of(act)
	await _check_killing(SCAN, heavy, 0, &"scan", drone_at)


## The row of the scan's bar that fills, under fighter [param id] as it stands now.
func _bar(id: int) -> Rect2i:
	var row: int = roundi(_floor_y()) + TinkerScan.BAR_BELOW + 1
	return Rect2i(roundi(_feet_of(id).x) - 12, row, 24, 1)


# --- R7 ------------------------------------------------------------------------


func test_r7_scans_augments() -> void:
	_fight([&"lock_on"])
	var used: SimEvent = _cast(SCAN)
	var scan: TinkerScan.Scan = _shape_of(_sole(&"scan")) as TinkerScan.Scan
	_play_into(_tick_of(_added_effect(SCAN, &"lock_on"), used.tick))
	assert_gt(scan.locked, -INF, "Lock On: a second thick streak")
	var locked: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(locked, _about(used.target_id, 30), [Color.WHITE]), 10, "drawn")
	for far: float in [1.0, 5.0]:
		_fight([&"wide_scan"])
		var started: SimEvent = _cast(SCAN, SimEvent.Kind.ABILITY_STARTED)
		if started == null:
			return
		var battle: Battle = _battle
		var aimed: Combatant = battle.combatant(started.target_id)
		var way: float = signf(aimed.x - _fighter().x)
		var other: Combatant = null
		for monster: Combatant in battle.monsters:
			if monster != aimed:
				monster.x = aimed.x + way * 6.0  # out of reach
				other = monster if other == null else other
		other.x = aimed.x - way * far
		used = _cast(SCAN)
		scan = _shape_of(_sole(&"scan")) as TinkerScan.Scan
		if far < 2.0:
			assert_eq(scan.marked, PackedInt32Array([other.id]), "Wide Scan: brackets round it")
			var drawn: Dictionary[Vector2i, Color] = await _snap()
			assert_eq(_lit(drawn, _corner(other.id), [_tone().dim]), 5, "drawn round it")
		else:
			assert_eq(scan.marked.size(), 0, "none round one out of reach")
	_fight([&"lock_on", &"overload"])
	used = _cast(SCAN)
	var overload: AbilityEffect = _added_effect(SCAN, &"overload")
	_play_into(_tick_of(overload, used.tick))
	var burst_act: ClassDrawer.Act = _sole(&"burst")
	var burst: TinkerBurst = _shape_of(burst_act) as TinkerBurst
	var square: Dictionary[Vector2i, Color] = await _opened(burst_act)
	var radius: int = roundi(overload.radius * World.TILE)
	assert_true(_sides_of(square, burst.at[0], radius), "Overload: a square across its radius")
	_check_round_the_target(SCAN, &"lock_on", &"overload")
	_fight([&"weak_point", &"readout"])
	var living: Array[int] = []
	for hero: Combatant in _battle.heroes:
		if hero.is_alive():
			living.append(hero.id)
	used = _cast(SCAN)
	_play_into(_tick_of(_added_effect(SCAN, &"readout"), used.tick))
	var readout: TinkerScan.Readout = _shape_of(_sole(&"readout")) as TinkerScan.Readout
	var over: Array[int] = []
	over.assign(Array(readout.over))
	over.sort()
	living.sort()
	assert_eq(over, living, "Readout: over each living ally it reached")
	var bars: Dictionary[Vector2i, Color] = await _snap()
	for id: int in living:
		var sprite: CharacterSprite = _world.character(id)
		var top: float = sprite.position.y - _drawer().height_of(id)
		var above: Rect2i = _between(sprite.position.x - 8, sprite.position.x + 8, top - 18, top)
		assert_gt(_lit(bars, above), 6, "a bar of ones and zeros over %d" % id)


# --- R8 ------------------------------------------------------------------------


func test_r8_arc_welder() -> void:
	_fight()
	var used: SimEvent = _cast(WELDER)
	var arc: ClassDrawer.Act = _sole(&"arc")
	var target: int = used.target_id
	var tinker: CharacterSprite = _world.character(_user)
	var torch: Vector2 = TinkerDrawer.on_figure(tinker.position, TinkerDrawer.TORCH, arc.facing)
	assert_almost_eq(arc.from.distance_to(torch), 0.0, NEAR, "from the Tinker's torch")
	assert_almost_eq(arc.at.distance_to(_drawer().middle_of(target)), 0.0, 3.0, "to the target")
	var one: Dictionary[Vector2i, Color] = await _snap()
	_play_frames(GAME_STEPS_PER_TICK)
	var two: Dictionary[Vector2i, Color] = await _snap()
	var between: Rect2i = _between(arc.from.x, arc.at.x, arc.from.y - 12, arc.at.y + 12, 3)
	assert_gt(_lit(one, between), 10, "an arc between them")
	var moved: int = 0
	for place: Vector2i in two:
		moved += 1 if between.has_point(place) and not one.has(place) else 0
	assert_gt(moved, 4, "its points change")
	var ends := Vector2(arc.from.x, arc.at.x)
	_world.character(target).position.x += 6.0
	tinker.position.x -= 3.0
	_play_frames(1)
	assert_almost_eq(arc.at.x - ends.y, 6.0, 1.5, "its end follows the target")
	assert_almost_eq(arc.from.x - ends.x, -3.0, 1.5, "and the Tinker")
	var streams: AbilityEffect = Content.ability(WELDER).effects[0]
	for k: int in streams.repeats:
		_play_to(_tick_of(streams, used.tick, k) - 1)
		var sparks: int = _drawer().sparks()
		_play_frames()
		assert_gt(_drawer().sparks(), sparks + 3, "sparks at landing %d" % k)
		assert_true(_drawer().acts().has(arc), "the arc holds at landing %d" % k)
	var weld: AbilityEffect = Content.ability(WELDER).effects[1]
	_play_into(_tick_of(weld, used.tick))
	var white: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(white, between, [Color.WHITE]), 20, "white and thick at the weld")
	var burst: TinkerBurst = _shape_of(_sole(&"burst")) as TinkerBurst
	if burst != null:
		assert_eq(burst.kind.count(TinkerBurst.Kind.OPENING), 1, "a square opens on the target")
		assert_almost_eq(burst.at[0].x, _feet_of(target).x, NEAR, "on it")
	_play_frames(GAME_STEPS_PER_TICK * 2)
	assert_false(_drawer().acts().has(arc), "the arc ends after its last landing")
	var torch_at: Callable = func(act: ClassDrawer.Act) -> Vector2: return act.from
	await _check_killing(WELDER, weld, 0, &"arc", torch_at)
	used = _cast(WELDER)
	assert_eq(_acts_of(&"arc").size(), 1, "an arc again")
	_kill(used.target_id)
	_play_frames(2)
	assert_eq(_acts_of(&"arc").size(), 0, "gone when the target dies")


# --- R9 ------------------------------------------------------------------------


func test_r9_welders_augments() -> void:
	_fight([&"long_arc"])
	var used: SimEvent = _cast(WELDER)
	var arc: ClassDrawer.Act = _sole(&"arc")
	var long: AbilityEffect = _added_effect(WELDER, &"long_arc")
	for k: int in long.repeats:
		_play_to(_tick_of(long, used.tick, k) - 1)
		var sparks: int = _drawer().sparks()
		_play_frames()
		assert_true(_drawer().acts().has(arc), "Long Arc: the arc holds at its landing %d" % k)
		assert_gt(_drawer().sparks(), sparks + 3, "sparks at it")
	_fight([&"long_arc", &"chain_arc"])
	var battle: Battle = _battle
	var near: Combatant = battle.aim.nearest_enemy(_fighter())
	for monster: Combatant in battle.monsters:
		monster.health = 900_000 if monster == near else 500_000
	used = _cast(WELDER)
	arc = _sole(&"arc")
	var held: TinkerWelder.Held = _shape_of(arc) as TinkerWelder.Held
	var chain: AbilityEffect = _added_effect(WELDER, &"chain_arc")
	assert_ne(used.target_id, near.id, "the weld on the weakest, the chain to the nearest")
	for k: int in chain.repeats:
		_play_into(_tick_of(chain, used.tick, k))
		assert_almost_eq(held.chained, arc.age, 0.02, "Chain Arc: a second arc at landing %d" % k)
		assert_eq(held.chain_to, near.id, "to the fighter it struck")
		var chained: Dictionary[Vector2i, Color] = await _snap()
		var a: Vector2 = _drawer().middle_of(used.target_id)
		var b: Vector2 = _drawer().middle_of(near.id)
		var gap: Rect2i = _between(a.x, b.x, minf(a.y, b.y) - 8, maxf(a.y, b.y) + 8, 4)
		assert_gt(_lit(chained, gap, [_tone().hot]), 3, "drawn between them at %d" % k)
	_fight([&"slag", &"flash"])
	used = _cast(WELDER)
	var flash: AbilityEffect = _added_effect(WELDER, &"flash")
	_play_into(_tick_of(flash, used.tick))
	var burst: TinkerBurst = _shape_of(_sole(&"burst")) as TinkerBurst
	var at: int = burst.kind.find(TinkerBurst.Kind.FLASH)
	assert_gt(at, -1, "Flash: a white square")
	if at < 0:
		return
	var radius: int = roundi(flash.radius * World.TILE)
	var shown: Dictionary[Vector2i, Color] = await _snap()
	assert_true(_sides_of(shown, burst.at[at], radius, 0), "across its radius")
	var side := Vector2i(roundi(burst.at[at].x) + radius, roundi(burst.at[at].y))
	var colour: Color = shown.get(side, Color())
	assert_eq(colour, Color.WHITE, "white")
	_play_frames(GAME_STEPS_PER_TICK)
	var gone: Dictionary[Vector2i, Color] = await _snap()
	assert_false(_sides_of(gone, burst.at[at], radius, 0), "gone in a tenth of a second")
	_fight([&"slag", &"patch_up"])
	var living: Array[int] = []
	for hero: Combatant in _battle.heroes:
		if hero.is_alive():
			living.append(hero.id)
	used = _cast(WELDER)
	_play_into(_tick_of(_added_effect(WELDER, &"patch_up"), used.tick))
	var mended: TinkerWelder.Mended = _shape_of(_sole(&"patch")) as TinkerWelder.Mended
	var over: Array[int] = []
	over.assign(Array(mended.over))
	over.sort()
	living.sort()
	assert_eq(over, living, "Patch Up: a square over each living ally mended")
	var squares: Dictionary[Vector2i, Color] = await _snap()
	for id: int in living:
		assert_gt(_lit(squares, _about(id, 6), [_tone().colour]), 6, "over %d" % id)


# --- R10 -----------------------------------------------------------------------


## Turret, bar, arc and wire end with the fight; a gadget in the air and a burst play out.
func test_r10_what_waits_ends_with_the_fight() -> void:
	for first: StringName in [SENTRY, SCAN, WELDER]:
		_fight(_every_node(_class))
		_cast(first)
		_cast(LOB)
		var lob: ClassDrawer.Act = _sole(&"lob")
		var flights: TinkerLob.Flights = _shape_of(lob) as TinkerLob.Flights
		var burst: ClassDrawer.Act = _sole(&"burst")
		assert_eq(flights.off.size() if flights != null else 0, 2, "two gadgets thrown")
		while lob.age < flights.off[1] + 0.05:
			_play_frames()
		var waits: int = 0
		for look: StringName in [&"turret", &"scan", &"arc", &"wire"]:
			waits += _acts_of(look).size()
		assert_eq(waits, 2, "%s's look and the wire show as the fight ends" % first)
		_fell_all()
		_play_into(_sim.tick + 1)
		assert_null(_battle, "the fight is over")
		for look: StringName in [&"turret", &"scan", &"arc", &"wire"]:
			assert_eq(_acts_of(look).size(), 0, "%s ends with the fight" % look)
		assert_true(_drawer().acts().has(lob), "a gadget in the air plays out")
		assert_true(_drawer().acts().has(burst), "and a burst")
		_play_frames(GAME_STEPS_PER_TICK * 3)
		assert_false(_drawer().acts().has(lob), "and lands")


## A sentry's shot kills the last monster: it is drawn though the fight is over, and the turret is
## there while its streak plays out.
func test_r10_the_landing_that_ends_the_fight_is_drawn() -> void:
	_fight()
	var used: SimEvent = _cast(SENTRY)
	var turret_act: ClassDrawer.Act = _sole(&"turret")
	var turret: TinkerSentry.Turret = _shape_of(turret_act) as TinkerSentry.Turret
	if turret == null:
		return
	_play_into(_tick_of(_added_effect(SENTRY), used.tick, 1) - 1)
	var shots: int = turret.shots
	_last_left(used.target_id)
	_play_into(_sim.tick + 1)
	assert_null(_battle, "the shot ended the fight")
	assert_eq(turret.shots, shots + 1, "and was drawn")
	assert_true(_drawer().acts().has(turret_act), "its streak playing out")
