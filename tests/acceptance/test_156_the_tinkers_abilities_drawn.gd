extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/156-the-tinkers-abilities-drawn/spec.md, one per requirement (R11
## is the lane's measurement, R12 Zak's reading of the pages). Each builds a World on a real fight
## of monsters that cannot fall, a Tinker in the Mage's place using one ability at a time on the
## simulation's timing, six frames a tick; only landings checked against a shot are told by hand.

const SEED: int = 156
const FIGHT_LIMIT: int = 20_000
const TINKER: StringName = &"tinker"
const LOB: StringName = &"gadget_lob"
const SENTRY: StringName = &"sentry"
const SCAN: StringName = &"scan_beam"
const WELDER: StringName = &"arc_welder"
const FOUR: Array[StringName] = [LOB, SENTRY, SCAN, WELDER]
## The spell kinds the four were drawn as before their drawer took them.
const OLD_KINDS: Array[StringName] = [&"gadget", &"sentry", &"scan", &"welder"]
## Ticks a use is watched for: its later landings, Last Round's too, are all in by then.
const WATCH_TICKS: int = 55
const FRAMES_A_TICK: int = 6
## Pixels a figure's end may stand from where it is looked for.
const NEAR: float = 2.0

var _tinker: int = -1
var _heard: Array[SimEvent] = []
var _beats: int = 0


func before_each() -> void:
	_fight_with([])


## A new game with a Tinker holding its four abilities and [param augments] (augment ids of any of
## the four), stepped into a fight of two or more monsters that cannot fall, in which no other
## fighter uses an ability and the Tinker uses none until told.
func _fight_with(augments: Array[StringName]) -> void:
	_sim = Simulation.new(SEED)
	var hero: Hero = stand_in(_sim.party, TINKER, MAGE_PLACE)
	_sim.party.artifacts.assign([TINKER])
	var nodes: Array[StringName] = FOUR.duplicate()
	for augment: StringName in augments:
		for ability: StringName in FOUR:
			for each: AugmentDef in Content.ability(ability).augments:
				if each.id == augment:
					nodes.append(AbilityTree.node_of(ability, augment))
	hero.set_talents(nodes)
	_tinker = hero.id
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	var two: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 2
	step_until(_sim, two, FIGHT_LIMIT)
	var battle: Battle = _sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
		monster.damage = 1
		monster.abilities.clear()
		monster.pending_action = null
	for each: Combatant in battle.heroes:
		if each.id != _tinker:
			each.abilities.clear()
			each.pending_action = null
	_hush()
	_heard.clear()
	_world.sim_event.connect(func(event: SimEvent) -> void: _heard.append(event))
	_frame(0)
	_to(_sim.tick + 10)  # a use already winding up comes and goes
	_td().clear()


func _td() -> TinkerDrawer:
	return _world.class_drawers.drawer(TINKER) as TinkerDrawer


func _fighter() -> Combatant:
	return _sim.expedition.battle.combatant(_tinker)


## The Tinker uses none of its four abilities until told.
func _hush() -> void:
	for id: StringName in FOUR:
		_fighter().action_ready_tick[id] = _sim.expedition.battle.tick + 100_000


## One frame as the game plays: every sixth steps a tick.
func _beat() -> void:
	_frame(1 if _beats == 0 else 0)
	_beats = (_beats + 1) % FRAMES_A_TICK


## Plays to the frame that steps tick [param tick].
func _to(tick: int) -> void:
	while _sim.tick < tick:
		_beat()


## Plays to the last frame before the one that steps tick [param tick].
func _just_before(tick: int) -> void:
	assert_lt(_sim.tick, tick, "tick %d is still to come" % tick)
	while _sim.tick < tick - 1 or _beats != 0:
		_beat()


func _frames(count: int) -> void:
	for i: int in count:
		_beat()


## Plays until the Tinker's [param kind] of [param ability] is heard: that event, or null.
func _step_to_event(kind: SimEvent.Kind, ability: StringName, limit: int = 80) -> SimEvent:
	var from: int = _heard.size()
	for i: int in limit * FRAMES_A_TICK:
		_beat()
		for k: int in range(from, _heard.size()):
			var event: SimEvent = _heard[k]
			if event.kind == kind and event.ability_id == ability and event.source_id == _tinker:
				return event
		from = _heard.size()
	return null


## The Tinker uses [param ability] as soon as it can, once: its ABILITY_USED.
func _make_use(ability: StringName) -> SimEvent:
	_free_to_act()
	_fighter().action_ready_tick[ability] = _sim.expedition.battle.tick
	var used: SimEvent = _step_to_event(SimEvent.Kind.ABILITY_USED, ability)
	_hush()
	assert_not_null(used, "%s is used" % ability)
	return used


## The Tinker may use an ability now, its swing since the last one or not.
func _free_to_act() -> void:
	_fighter().ready_tick = _sim.expedition.battle.tick
	_fighter().swung_since_action = true


## The tick landing [param k] of [param effect] is due, used at [param used].
func _due(used: SimEvent, effect: AbilityEffect, k: int = 0) -> int:
	return used.tick + _of(effect.delay) + k * _of(effect.every)


func _of(seconds: float) -> int:
	return Combatant.seconds_to_ticks(seconds) if seconds > 0.0 else 0


## The first effect augment [param id] of [param ability] adds.
func _adds(ability: StringName, id: StringName) -> AbilityEffect:
	for each: AugmentDef in Content.ability(ability).augments:
		if each.id == id:
			return each.adds[0] if not each.adds.is_empty() else null
	return null


func _showing(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _td().acts():
		if act.look == look:
			found.append(act)
	return found


## The one act of [param look] showing, or null (and a failed assert) for none or more.
func _the(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _showing(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


func _kept_of(act: ClassDrawer.Act) -> RefCounted:
	return _td().shape_of(act) if act != null else null


## The drawer draws once more and is read: every pixel it put, by place.
func _recorded() -> Dictionary[Vector2i, Color]:
	var drawer: TinkerDrawer = _td()
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


## How many pixels of [param drawn] lie in [param box], of [param colour] (any, when transparent).
static func _tally(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colour: Color = Color(0, 0, 0, 0)
) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		if box.has_point(place) and (colour.a == 0.0 or drawn[place] == colour):
			found += 1
	return found


## How many hot or white pixels of [param drawn] lie in [param box].
func _glowing(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> int:
	return _tally(drawn, box, _teal().hot) + _tally(drawn, box, Color.WHITE)


## The box [param half] pixels round fighter [param id]'s middle.
func _about(id: int, half: int = 14) -> Rect2i:
	var middle: Vector2 = _td().middle_of(id)
	return Rect2i(roundi(middle.x) - half, roundi(middle.y) - half, half * 2 + 1, half * 2 + 1)


## The box between x [param a] and [param b], [param spare] pixels in at each end, from row
## [param top] to [param bottom].
static func _between(a: float, b: float, top: float, bottom: float, spare: int = 0) -> Rect2i:
	var left: int = roundi(minf(a, b)) + spare
	return Rect2i(left, roundi(top), roundi(absf(b - a)) - spare * 2, roundi(bottom - top) + 1)


func _tinker_floor() -> float:
	return WorldPlaces.fight_line(_sim.expedition)


func _teal() -> DeepglowTone:
	return Deepglow.of_class(TINKER)


func _x(id: int) -> float:
	return _world.character(id).position.x


## The top left corner of the brackets round fighter [param id]'s picture.
func _corner(id: int) -> Rect2i:
	return Rect2i(_td().box_of(id, TinkerScan.BRACKET_WIDE).position, Vector2i(3, 3))


## Plays until square [param i] of [param act]'s burst has opened to its size, and reads it.
func _opened(act: ClassDrawer.Act, i: int = 0) -> Dictionary[Vector2i, Color]:
	var burst: TinkerBurst = _kept_of(act) as TinkerBurst
	while burst != null and act.age < burst.since[i] + 0.16:
		_beat()
	return await _recorded()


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
## target, and counts the hot or white pixels two frames on within 2 of the line from where
## [param from] says [param look]'s act starts to where the target stood (but its last 16).
func _killing(
	ability: StringName, effect: AbilityEffect, k: int, look: StringName, from: Callable
) -> int:
	var used: SimEvent = _make_use(ability)
	_just_before(_due(used, effect, k))
	var target: Combatant = _sim.expedition.battle.combatant(used.target_id)
	target.health = 1
	var start: Vector2 = from.call(_the(look))
	var end: Vector2 = _td().middle_of(target.id)
	_frames(2)
	assert_false(target.is_alive(), "%s: its landing %d kills" % [ability, k])
	var drawn: Dictionary[Vector2i, Color] = await _recorded()
	var found: int = 0
	for place: Vector2i in drawn:
		var at := Vector2(place)
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, start, end)
		var lit: bool = drawn[place] == Color.WHITE or drawn[place] == _teal().hot
		found += 1 if lit and at.distance_to(near) <= 2.0 and at.distance_to(end) > 16.0 else 0
	return found


## The Tinker's event of [param kind] on fighter [param on] this tick, of [param ability].
func _tinker_event(kind: SimEvent.Kind, on: int, ability: StringName = &"") -> SimEvent:
	var event := SimEvent.new(kind, _sim.tick, _tinker, on)
	event.ability_id = ability
	return event


## Tells, this tick, landing [param augment] of [param ability] where fighter [param at] stands,
## after a shot of the Tinker's falling due now on [param shot]; then a blow on each of
## [param struck] (a heal on a hero), then [param after].
func _tell_landing(
	ability: StringName, augment: StringName, at: int, shot: int, struck: Array[int], after := []
) -> void:
	var told: Array[SimEvent] = [_tinker_event(SimEvent.Kind.PROJECTILE_LAUNCHED, shot)]
	var def: AbilityDef = Content.ability(ability)
	var held: Array[StringName] = _sim.party.hero(_tinker).talents()
	var index: int = def.effects.size()
	for each: AugmentDef in def.augments:
		if each.id == augment:
			break
		index += each.adds.size() if held.has(AbilityTree.node_of(ability, each.id)) else 0
	told.append(_effect_landed(_sim, _tinker, ability, index, _x(at) / World.TILE))
	told[1].radius = 1.5
	for id: int in struck:
		var hero: bool = id < Expedition.FIRST_MONSTER_ID
		told.append(_tinker_event(SimEvent.Kind.HEALED if hero else SimEvent.Kind.HIT, id, ability))
	told.append_array(after)
	_sim._events.append_array(told)
	_frame(0)


## Kills fighter [param id] in the fight, by the Tinker's hand.
func _kill(id: int) -> void:
	var battle: Battle = _sim.expedition.battle
	var monster: Combatant = battle.combatant(id)
	battle.deal(_fighter(), monster, monster.health, false, Battle.Via.ACTION)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_drawer_takes_all_four() -> void:
	assert_eq(_td().abilities(), FOUR, "the Tinker's drawer takes its four")
	for id: StringName in FOUR:
		assert_true(_world.class_drawers.takes(id), "%s is taken" % id)
	var every: Array[StringName] = []
	for ability: StringName in FOUR:
		for each: AugmentDef in Content.ability(ability).augments:
			every.append(each.id)
	_fight_with(every)
	var spells: SpellEffects = _fx.spell_effects
	var rings: AbilityEffects = _fx.ability_effects
	for id: StringName in FOUR:
		var drawn: int = _td().drawn(id)
		var particles: int = 0
		var ringed: int = 0
		var heavy: int = 0
		var bursts: int = 0
		var marked: int = 0
		var most: int = 0
		var used: SimEvent = _make_use(id)
		for i: int in WATCH_TICKS * FRAMES_A_TICK:
			if i > 0:
				_beat()
			for kind: StringName in OLD_KINDS:
				particles += spells.particles(kind).size()
			ringed += rings.rings().size()
			for node: Node2D in _world.fx.nodes(&"ability"):
				heavy += 1 if node is FxParticle and (node as FxParticle).kind == &"heavy" else 0
			for node: Node2D in _world.fx.nodes(LaterEffects.BUDGET):
				var flash: bool = node is FxParticle and (node as FxParticle).kind == &"later_flash"
				bursts += 1 if node is FxRing or flash else 0
			for mark: LaterEffects.Mark in _world.later_effects.shown():
				marked += 1 if mark.ability_id == id else 0
			var live: int = 0
			for act: ClassDrawer.Act in _td().acts():
				live += 1 if act.ability_id == id else 0
			most = maxi(most, live)
		assert_not_null(used, "%s: used in the fight" % id)
		assert_gt(_td().drawn(id), drawn, "%s: the drawer drew it" % id)
		assert_between(
			_td().drawn(id) - drawn, 1, 4, "%s: a full-tree use begins 4 acts at most" % id
		)
		assert_eq(particles, 0, "%s: no spell particle" % id)
		assert_eq(ringed, 0, "%s: no use ring" % id)
		assert_eq(heavy, 0, "%s: no heavy particle" % id)
		assert_eq(marked, 0, "%s: no plain mark" % id)
		assert_eq(bursts, 0, "%s: no plain burst" % id)
		assert_between(most, 1, 4, "%s: a few acts at once with every node" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_gadget_lob() -> void:
	_free_to_act()
	_fighter().action_ready_tick[LOB] = _sim.expedition.battle.tick
	var started: SimEvent = _step_to_event(SimEvent.Kind.ABILITY_STARTED, LOB)
	_hush()
	if started == null:
		assert_not_null(started, "the wind-up begins")
		return
	var lob: ClassDrawer.Act = _the(&"lob")
	var flights: TinkerLob.Flights = _kept_of(lob) as TinkerLob.Flights
	var target: int = started.target_id
	var hand: Vector2 = flights.place(0, flights.off[0])
	var top: Vector2 = flights.place(0, (flights.off[0] + flights.lands[0]) / 2.0)
	var down: Vector2 = flights.place(0, flights.lands[0])
	var feet: Vector2 = _world.character(target).position
	assert_almost_eq(hand.x, _x(_tinker), 8.0, "it leaves the Tinker's hand")
	assert_lt(top.y, minf(hand.y, down.y) - 8.0, "higher mid-way")
	assert_almost_eq(down.x, feet.x, NEAR, "it comes down at the target")
	assert_almost_eq(down.y, feet.y, 6.0, "at its feet")
	var use_tick: int = started.tick + started.amount
	assert_almost_eq(flights.lands[0], started.amount / 10.0, 0.001, "landing at the use's tick")
	while lob.age < (flights.off[0] + flights.lands[0]) / 2.0:
		_beat()
	var flying: Dictionary[Vector2i, Color] = await _recorded()
	var at: Vector2 = flights.place(0, lob.age)
	var box := Rect2i(roundi(at.x) - 1, roundi(at.y) - 1, 3, 3)
	assert_gte(_tally(flying, box, _teal().dim), 8, "a dark square in the air")
	var drone: Vector2 = flights.drone
	var dashes: Rect2i = _between(drone.x, at.x, minf(drone.y, at.y) - 4, _tinker_floor(), 2)
	assert_gt(_tally(flying, dashes, _teal().colour), 2, "a dashed line from the drone with it")
	var used: SimEvent = _step_to_event(SimEvent.Kind.ABILITY_USED, LOB)
	assert_eq(used.tick if used != null else -1, use_tick, "the ability lands as the wind-up ends")
	assert_false(_td().acts().has(lob), "the gadget is down")
	var burst_act: ClassDrawer.Act = _the(&"burst")
	var burst: TinkerBurst = _kept_of(burst_act) as TinkerBurst
	var centre: Vector2 = burst.at[0]
	assert_almost_eq(centre.x, _x(target), NEAR, "the burst is at the target")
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
	var early: int = _tally(square, high)
	assert_gt(burst.bit_at.size(), 10, "ones and zeros begin")
	while burst_act.age < 0.6:
		_beat()
	var risen: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(risen, high), early + 4, "and rise")


# --- R3 ------------------------------------------------------------------------


func test_r3_lobs_augments() -> void:
	_fight_with([&"cluster"])
	var used: SimEvent = _make_use(LOB)
	var burst: TinkerBurst = _kept_of(_the(&"burst")) as TinkerBurst
	var cluster: AbilityEffect = _adds(LOB, &"cluster")
	var spots: Dictionary[float, bool] = {}
	for k: int in cluster.repeats:
		_to(_due(used, cluster, k))
		var pops: int = burst.kind.count(TinkerBurst.Kind.POP)
		assert_eq(pops, k + 1, "Cluster: a square pops at landing %d" % k)
		var spot: Vector2 = burst.at[burst.at.size() - 1]
		spots[spot.x] = true
		var bottom: float = spot.y + TinkerLob.POP_HALF
		assert_eq(bottom, _tinker_floor() - 1.0, "on the room's floor")
	assert_eq(spots.size(), 3, "three squares, one a landing, apart")
	_fight_with([&"big_bang"])
	_make_use(LOB)
	var wide: ClassDrawer.Act = _the(&"burst")
	burst = _kept_of(wide) as TinkerBurst
	var radius: int = roundi((1.5 + 1.5) * World.TILE)
	var wider: Dictionary[Vector2i, Color] = await _opened(wide)
	assert_true(
		_sides_of(wider, burst.at[0], radius), "Big Bang: the square spans the wider radius"
	)
	_fight_with([&"cluster", &"second_lob"])
	used = _make_use(LOB)
	var second: AbilityEffect = _adds(LOB, &"second_lob")
	_to(_due(used, second) - 1)
	var lob: ClassDrawer.Act = _the(&"lob")
	var flights: TinkerLob.Flights = _kept_of(lob) as TinkerLob.Flights
	assert_eq(flights.off.size(), 2, "Second Lob: a second gadget, in the air before its landing")
	var flying: Dictionary[Vector2i, Color] = await _recorded()
	var at: Vector2 = flights.place(1, lob.age)
	var box := Rect2i(roundi(at.x) - 1, roundi(at.y) - 1, 3, 3)
	assert_gt(_tally(flying, box, _teal().dim), 6, "drawn")
	burst = _kept_of(_the(&"burst")) as TinkerBurst
	_to(_due(used, second))
	assert_eq(burst.kind.count(TinkerBurst.Kind.OPENING), 2, "it bursts the same at its landing")
	_fight_with([&"shock_coil", &"live_wire"])
	used = _make_use(LOB)
	var wire: AbilityEffect = _adds(LOB, &"live_wire")
	var patch: ClassDrawer.Act = _the(&"wire")
	var last: int = _due(used, wire, wire.repeats - 1)
	assert_eq(patch.end_tick, last + TinkerLook.PAST_LAST, "Live Wire: for the patch's ticks")
	var floor_box := Rect2i(
		roundi(patch.at.x - patch.reach) - 2,
		roundi(_tinker_floor()) - 12,
		roundi(patch.reach) * 2 + 4,
		12
	)
	for k: int in wire.repeats:
		_to(_due(used, wire, k) - 1)
		_frames(3)
		var quiet: Dictionary[Vector2i, Color] = await _recorded()
		assert_gt(_tally(quiet, floor_box), 4, "sparks stand on the floor before landing %d" % k)
		_to(_due(used, wire, k))
		var hot: Dictionary[Vector2i, Color] = await _recorded()
		assert_gt(
			_glowing(hot, floor_box), _glowing(quiet, floor_box) + 8, "bright at landing %d" % k
		)
	_to(_sim.tick + TinkerLook.PAST_LAST)
	assert_false(_td().acts().has(patch), "and gone with the patch")


# --- R4 ------------------------------------------------------------------------


func test_r4_sentry() -> void:
	var used: SimEvent = _make_use(SENTRY)
	var turret_act: ClassDrawer.Act = _the(&"turret")
	var turret: TinkerSentry.Turret = _kept_of(turret_act) as TinkerSentry.Turret
	var target: int = used.target_id
	var toward: float = signf(_x(target) - _x(_tinker))
	assert_eq(turret.spot.y, _tinker_floor() - 1.0, "the turret on the floor")
	assert_between((turret.spot.x - _x(_tinker)) * toward, 4.0, 20.0, "just in front of the Tinker")
	_frames(FRAMES_A_TICK * 5)
	var standing: Dictionary[Vector2i, Color] = await _recorded()
	var under := Rect2i(roundi(turret.spot.x) - 4, roundi(turret.spot.y) - 5, 9, 6)
	assert_gt(_tally(standing, under, _teal().dim), 10, "a dark box on two feet")
	assert_gt(_tally(standing, under, _teal().colour), 16, "edged in the class colour")
	assert_eq(_glowing(standing, under), 1, "with a hot eye")
	var corner: Rect2i = _corner(target)
	assert_eq(_tally(standing, corner, _teal().colour), 5, "brackets round the target")
	_world.character(target).position.x += 8.0
	var moved: Dictionary[Vector2i, Color] = await _recorded()
	assert_eq(_tally(moved, _corner(target), _teal().colour), 5, "that follow it")
	assert_eq(_tally(moved, corner, _teal().colour), 0, "from where it stood")
	var middle: Vector2 = _td().middle_of(target)
	var own: AbilityEffect = Content.ability(SENTRY).effects[0]
	var line: Rect2i = _between(turret.spot.x, middle.x, middle.y - 6, turret.spot.y, 3)
	for k: int in own.repeats:
		_just_before(_due(used, own, k))
		var sparks: int = _td().sparks()
		_beat()
		assert_eq(turret.shots, k + 1, "shot %d" % k)
		assert_gt(_td().sparks(), sparks, "a casing at shot %d" % k)
		_frames(2)
		var streak: Dictionary[Vector2i, Color] = await _recorded()
		assert_gt(_tally(streak, line, _teal().hot), 4, "a hot streak at shot %d" % k)
		assert_true(_td().acts().has(turret_act), "the turret is there at shot %d" % k)
	_frames(FRAMES_A_TICK)
	assert_false(_td().acts().has(turret_act), "gone once the last has been seen")
	var muzzle: Callable = func(act: ClassDrawer.Act) -> Vector2:
		return (_kept_of(act) as TinkerSentry.Turret).spot - Vector2(0, 4)
	assert_gt(await _killing(SENTRY, own, 1, &"turret", muzzle), 4, "a killing shot's streak")
	used = _make_use(SENTRY)
	assert_eq(_showing(&"turret").size(), 1, "a turret again")
	_kill(used.target_id)
	_frames(FRAMES_A_TICK * 2)
	assert_eq(_showing(&"turret").size(), 0, "turret and brackets go with a target that dies")


# --- R5 ------------------------------------------------------------------------


func test_r5_sentrys_augments() -> void:
	_fight_with([&"long_belt"])
	var used: SimEvent = _make_use(SENTRY)
	var turret_act: ClassDrawer.Act = _the(&"turret")
	var turret: TinkerSentry.Turret = _kept_of(turret_act) as TinkerSentry.Turret
	var belt: AbilityEffect = _adds(SENTRY, &"long_belt")
	var own: AbilityEffect = Content.ability(SENTRY).effects[0]
	for k: int in belt.repeats:
		_to(_due(used, belt, k))
		assert_true(_td().acts().has(turret_act), "Long Belt: the turret there for shot %d" % k)
		assert_eq(turret.shots, own.repeats + k + 1, "its shot %d drawn" % k)
	assert_eq(turret.shots, 10, "ten landings drawn")
	_fight_with([&"twin_barrels"])
	used = _make_use(SENTRY)
	turret = _kept_of(_the(&"turret")) as TinkerSentry.Turret
	var twin: AbilityEffect = _adds(SENTRY, &"twin_barrels")
	assert_true(turret.twin, "Twin Barrels: a second barrel")
	for k: int in 2:
		_to(_due(used, twin, k))
		assert_gt(turret.twin_shot, -INF, "a second streak at its landing %d" % k)
		var nearest: Combatant = _sim.expedition.battle.nearest_enemy(_fighter())
		assert_eq(turret.twin_to, nearest.id, "to the fighter it struck")
		var streaks: Dictionary[Vector2i, Color] = await _recorded()
		var low := Rect2i(roundi(turret.spot.x) - 12, roundi(turret.spot.y) - 3, 24, 2)
		assert_gt(_tally(streaks, low, _teal().hot), 0, "from the second barrel")
		_to(_due(used, own, k + 1))
		assert_eq(turret.shots, k + 2, "and the first's streak at its own")
	_fight_with([&"tracer"])
	used = _make_use(SENTRY)
	turret = _kept_of(_the(&"turret")) as TinkerSentry.Turret
	_to(_due(used, _adds(SENTRY, &"tracer")))
	var traced: Dictionary[Vector2i, Color] = await _recorded()
	var middle: Vector2 = _td().middle_of(used.target_id)
	var away: float = signf(middle.x - turret.spot.x)
	var past: Rect2i = _between(
		middle.x + away * 3.0, middle.x + away * 12.0, middle.y - 6, middle.y + 6
	)
	assert_gt(_tally(traced, past, Color.WHITE), 3, "Tracer: a longer white streak")
	_frames(FRAMES_A_TICK * 2)
	var lined: Dictionary[Vector2i, Color] = await _recorded()
	var along: Rect2i = _between(turret.spot.x, middle.x, middle.y - 8, turret.spot.y, 4)
	assert_gt(_tally(lined, along, _teal().dim), 6, "that leaves a line a moment")
	_fight_with([&"long_belt", &"last_round"])
	used = _make_use(SENTRY)
	var last: AbilityEffect = _adds(SENTRY, &"last_round")
	_to(_due(used, last))
	var burst_act: ClassDrawer.Act = _the(&"burst")
	var burst: TinkerBurst = _kept_of(burst_act) as TinkerBurst
	assert_almost_eq(burst.at[0].x, _x(used.target_id), NEAR, "Last Round: round the target")
	var square: Dictionary[Vector2i, Color] = await _opened(burst_act)
	var radius: int = roundi(last.radius * World.TILE)
	assert_true(_sides_of(square, burst.at[0], radius), "a square across its radius")
	_round_the_target()


# --- R6 ------------------------------------------------------------------------


func test_r6_scan_beam() -> void:
	var tinker: CharacterSprite = _world.character(_tinker)
	var drone: Sprite2D = sprite_part(tinker, &"drone")
	var rest: Vector2 = drone.global_position - tinker.global_position
	var used: SimEvent = _make_use(SCAN)
	var scan_act: ClassDrawer.Act = _the(&"scan")
	assert_true(_kept_of(scan_act) is TinkerScan.Scan, "its shape kept")
	var target: int = used.target_id
	var look: TinkerScan = TinkerScan.new(_td())
	var shown: Dictionary[Vector2i, Color] = await _recorded()
	var eye: Vector2 = look.eye_of(scan_act)
	var middle: Vector2 = _td().middle_of(target)
	assert_almost_eq(eye.x, _x(target), NEAR, "a drone shape over the target")
	assert_lt(eye.y, middle.y - 10.0, "above it")
	var body := Rect2i(roundi(eye.x) - 3, roundi(eye.y) - 2, 7, 4)
	assert_gt(_tally(shown, body, _teal().dim), 12, "a dark box")
	assert_eq(_tally(shown, body, _teal().hot), 1, "with a hot eye")
	assert_eq(_tally(shown, _corner(target), _teal().colour), 5, "brackets at its corners")
	var ends: Dictionary[int, bool] = {}
	var filled: Array[int] = [_tally(shown, _bar(target), _teal().hot)]
	var heavy: AbilityEffect = Content.ability(SCAN).effects[1]
	while _sim.tick < _due(used, heavy) - 1:
		_frames(FRAMES_A_TICK)
		var drawn: Dictionary[Vector2i, Color] = await _recorded()
		filled.append(_tally(drawn, _bar(target), _teal().hot))
		var x: int = roundi(_x(target))
		var foot := Rect2i(x - 14, roundi(_tinker_floor()) - 1, 28, 1)
		for place: Vector2i in drawn:
			if foot.has_point(place) and drawn[place] == _teal().hot:
				ends[place.x - x] = true
	for i: int in range(1, filled.size()):
		assert_gt(filled[i], filled[i - 1], "the bar longer at tick %d" % i)
	assert_gt(ends.size(), 12, "the beam's end moves across the target")
	_to(_due(used, heavy))
	var full: Dictionary[Vector2i, Color] = await _recorded()
	var whole: int = TinkerScan.BAR_HALF * 2 + 1
	assert_eq(_tally(full, _bar(target), Color.WHITE), whole, "full and white then")
	eye = look.eye_of(scan_act)
	middle = _td().middle_of(target)
	var shot: Rect2i = _between(eye.x - 2, eye.x + 2, eye.y + 3, middle.y - 2)
	assert_gt(_tally(full, shot, Color.WHITE), (middle.y - eye.y - 6) * 2, "a thick streak")
	var scatter: TinkerBurst = _kept_of(_the(&"burst")) as TinkerBurst
	assert_gt(scatter.bit_at.size() if scatter != null else 0, 4, "ones and zeros scatter")
	assert_true(drone.is_visible_in_tree(), "the Tinker's drone shows")
	var now: Vector2 = drone.global_position - tinker.global_position
	assert_almost_eq(now.x, rest.x, 1.0, "where it was")
	assert_almost_eq(now.y, rest.y, 3.0, "bobbing as it does")
	_fight_with([])
	var drone_at: Callable = func(act: ClassDrawer.Act) -> Vector2:
		return TinkerScan.new(_td()).eye_of(act)
	assert_gt(await _killing(SCAN, heavy, 0, &"scan", drone_at), 6, "a killing shot's streak")


## The row of the scan's bar that fills, under fighter [param id] as it stands now.
func _bar(id: int) -> Rect2i:
	var row: int = roundi(_tinker_floor()) + TinkerScan.BAR_BELOW + 1
	return Rect2i(roundi(_x(id)) - 12, row, 24, 1)


# --- R7 ------------------------------------------------------------------------


func test_r7_scans_augments() -> void:
	_fight_with([&"lock_on"])
	var used: SimEvent = _make_use(SCAN)
	var scan: TinkerScan.Scan = _kept_of(_the(&"scan")) as TinkerScan.Scan
	_to(_due(used, _adds(SCAN, &"lock_on")))
	assert_gt(scan.locked, -INF, "Lock On: a second thick streak")
	var locked: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(locked, _about(used.target_id, 30), Color.WHITE), 10, "drawn")
	for far: float in [1.0, 5.0]:
		_fight_with([&"wide_scan"])
		_free_to_act()
		_fighter().action_ready_tick[SCAN] = _sim.expedition.battle.tick
		var started: SimEvent = _step_to_event(SimEvent.Kind.ABILITY_STARTED, SCAN)
		_hush()
		if started == null:
			assert_not_null(started, "a scan winds up")
			return
		var battle: Battle = _sim.expedition.battle
		var aimed: Combatant = battle.combatant(started.target_id)
		var way: float = signf(aimed.x - _fighter().x)
		var other: Combatant = null
		for monster: Combatant in battle.monsters:
			if monster != aimed:
				monster.x = aimed.x + way * 6.0  # out of reach
				other = monster if other == null else other
		other.x = aimed.x - way * far
		used = _step_to_event(SimEvent.Kind.ABILITY_USED, SCAN)
		scan = _kept_of(_the(&"scan")) as TinkerScan.Scan
		if far < 2.0:
			assert_eq(scan.marked, PackedInt32Array([other.id]), "Wide Scan: brackets round it")
			var drawn: Dictionary[Vector2i, Color] = await _recorded()
			assert_eq(_tally(drawn, _corner(other.id), _teal().dim), 5, "drawn round it")
		else:
			assert_eq(scan.marked.size(), 0, "none round one out of reach")
	_fight_with([&"lock_on", &"overload"])
	used = _make_use(SCAN)
	var overload: AbilityEffect = _adds(SCAN, &"overload")
	_to(_due(used, overload))
	var burst_act: ClassDrawer.Act = _the(&"burst")
	var burst: TinkerBurst = _kept_of(burst_act) as TinkerBurst
	var square: Dictionary[Vector2i, Color] = await _opened(burst_act)
	var radius: int = roundi(overload.radius * World.TILE)
	assert_true(_sides_of(square, burst.at[0], radius), "Overload: a square across its radius")
	_fight_with([&"weak_point", &"readout"])
	var living: Array[int] = []
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.is_alive():
			living.append(hero.id)
	used = _make_use(SCAN)
	_to(_due(used, _adds(SCAN, &"readout")))
	var readout: TinkerScan.Readout = _kept_of(_the(&"readout")) as TinkerScan.Readout
	var over: Array[int] = []
	over.assign(Array(readout.over))
	over.sort()
	living.sort()
	assert_eq(over, living, "Readout: over each living ally it reached")
	var bars: Dictionary[Vector2i, Color] = await _recorded()
	for id: int in living:
		var sprite: CharacterSprite = _world.character(id)
		var top: float = sprite.position.y - _td().height_of(id)
		var above: Rect2i = _between(sprite.position.x - 8, sprite.position.x + 8, top - 18, top)
		assert_gt(_tally(bars, above), 6, "a bar of ones and zeros over %d" % id)


# --- R8 ------------------------------------------------------------------------


func test_r8_arc_welder() -> void:
	var used: SimEvent = _make_use(WELDER)
	var arc: ClassDrawer.Act = _the(&"arc")
	var target: int = used.target_id
	var tinker: CharacterSprite = _world.character(_tinker)
	var torch: Vector2 = TinkerDrawer.on_figure(tinker.position, TinkerDrawer.TORCH, arc.facing)
	assert_almost_eq(arc.from.distance_to(torch), 0.0, NEAR, "from the Tinker's torch")
	assert_almost_eq(arc.at.distance_to(_td().middle_of(target)), 0.0, 3.0, "to the target")
	var one: Dictionary[Vector2i, Color] = await _recorded()
	_frames(FRAMES_A_TICK)
	var two: Dictionary[Vector2i, Color] = await _recorded()
	var between: Rect2i = _between(arc.from.x, arc.at.x, arc.from.y - 12, arc.at.y + 12, 3)
	assert_gt(_tally(one, between), 10, "an arc between them")
	var moved: int = 0
	for place: Vector2i in two:
		moved += 1 if between.has_point(place) and not one.has(place) else 0
	assert_gt(moved, 4, "its points change")
	var ends := Vector2(arc.from.x, arc.at.x)
	_world.character(target).position.x += 6.0
	tinker.position.x -= 3.0
	_frames(1)
	assert_almost_eq(arc.at.x - ends.y, 6.0, 1.5, "its end follows the target")
	assert_almost_eq(arc.from.x - ends.x, -3.0, 1.5, "and the Tinker")
	var streams: AbilityEffect = Content.ability(WELDER).effects[0]
	for k: int in streams.repeats:
		_just_before(_due(used, streams, k))
		var sparks: int = _td().sparks()
		_beat()
		assert_gt(_td().sparks(), sparks + 3, "sparks at landing %d" % k)
		assert_true(_td().acts().has(arc), "the arc holds at landing %d" % k)
	var weld: AbilityEffect = Content.ability(WELDER).effects[1]
	_to(_due(used, weld))
	var white: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(white, between, Color.WHITE), 20, "white and thick at the weld")
	var burst: TinkerBurst = _kept_of(_the(&"burst")) as TinkerBurst
	if burst != null:
		assert_eq(burst.kind.count(TinkerBurst.Kind.OPENING), 1, "a square opens on the target")
		assert_almost_eq(burst.at[0].x, _x(target), NEAR, "on it")
	_frames(FRAMES_A_TICK * 2)
	assert_false(_td().acts().has(arc), "the arc ends after its last landing")
	var torch_at: Callable = func(act: ClassDrawer.Act) -> Vector2: return act.from
	assert_gt(await _killing(WELDER, weld, 0, &"arc", torch_at), 6, "a killing weld, white")
	used = _make_use(WELDER)
	assert_eq(_showing(&"arc").size(), 1, "an arc again")
	_kill(used.target_id)
	_frames(2)
	assert_eq(_showing(&"arc").size(), 0, "gone when the target dies")


# --- R9 ------------------------------------------------------------------------


func test_r9_welders_augments() -> void:
	_fight_with([&"long_arc"])
	var used: SimEvent = _make_use(WELDER)
	var arc: ClassDrawer.Act = _the(&"arc")
	var long: AbilityEffect = _adds(WELDER, &"long_arc")
	for k: int in long.repeats:
		_just_before(_due(used, long, k))
		var sparks: int = _td().sparks()
		_beat()
		assert_true(_td().acts().has(arc), "Long Arc: the arc holds at its landing %d" % k)
		assert_gt(_td().sparks(), sparks + 3, "sparks at it")
	_fight_with([&"long_arc", &"chain_arc"])
	var battle: Battle = _sim.expedition.battle
	var near: Combatant = battle.nearest_enemy(_fighter())
	for monster: Combatant in battle.monsters:
		monster.health = 900_000 if monster == near else 500_000
	used = _make_use(WELDER)
	arc = _the(&"arc")
	var held: TinkerWelder.Held = _kept_of(arc) as TinkerWelder.Held
	var chain: AbilityEffect = _adds(WELDER, &"chain_arc")
	assert_ne(used.target_id, near.id, "the weld on the weakest, the chain to the nearest")
	for k: int in chain.repeats:
		_to(_due(used, chain, k))
		assert_almost_eq(held.chained, arc.age, 0.02, "Chain Arc: a second arc at landing %d" % k)
		assert_eq(held.chain_to, near.id, "to the fighter it struck")
		var chained: Dictionary[Vector2i, Color] = await _recorded()
		var a: Vector2 = _td().middle_of(used.target_id)
		var b: Vector2 = _td().middle_of(near.id)
		var gap: Rect2i = _between(a.x, b.x, minf(a.y, b.y) - 8, maxf(a.y, b.y) + 8, 4)
		assert_gt(_tally(chained, gap, _teal().hot), 3, "drawn between them at %d" % k)
	_fight_with([&"slag", &"flash"])
	used = _make_use(WELDER)
	var flash: AbilityEffect = _adds(WELDER, &"flash")
	_to(_due(used, flash))
	var burst: TinkerBurst = _kept_of(_the(&"burst")) as TinkerBurst
	var at: int = burst.kind.find(TinkerBurst.Kind.FLASH)
	assert_gt(at, -1, "Flash: a white square")
	if at < 0:
		return
	var radius: int = roundi(flash.radius * World.TILE)
	var shown: Dictionary[Vector2i, Color] = await _recorded()
	assert_true(_sides_of(shown, burst.at[at], radius, 0), "across its radius")
	var side := Vector2i(roundi(burst.at[at].x) + radius, roundi(burst.at[at].y))
	var colour: Color = shown.get(side, Color())
	assert_eq(colour, Color.WHITE, "white")
	_frames(FRAMES_A_TICK)
	var gone: Dictionary[Vector2i, Color] = await _recorded()
	assert_false(_sides_of(gone, burst.at[at], radius, 0), "gone in a tenth of a second")
	_fight_with([&"slag", &"patch_up"])
	var living: Array[int] = []
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.is_alive():
			living.append(hero.id)
	used = _make_use(WELDER)
	_to(_due(used, _adds(WELDER, &"patch_up")))
	var mended: TinkerWelder.Mended = _kept_of(_the(&"patch")) as TinkerWelder.Mended
	var over: Array[int] = []
	over.assign(Array(mended.over))
	over.sort()
	living.sort()
	assert_eq(over, living, "Patch Up: a square over each living ally mended")
	var squares: Dictionary[Vector2i, Color] = await _recorded()
	for id: int in living:
		assert_gt(_tally(squares, _about(id, 6), _teal().colour), 6, "over %d" % id)


# --- R10 -----------------------------------------------------------------------


func test_r10_nothing_for_no_one_and_ended_with_the_fight() -> void:
	var every: Array[StringName] = []
	for ability: StringName in FOUR:
		for each: AugmentDef in Content.ability(ability).augments:
			every.append(each.id)
	_fight_with(every)
	var sentry: SimEvent = _make_use(SENTRY)
	var scan_used: SimEvent = _make_use(SCAN)
	var welder_used: SimEvent = _make_use(WELDER)
	var turret: TinkerSentry.Turret = _kept_of(_the(&"turret")) as TinkerSentry.Turret
	var scan: TinkerScan.Scan = _kept_of(_the(&"scan")) as TinkerScan.Scan
	var arc: TinkerWelder.Held = _kept_of(_the(&"arc")) as TinkerWelder.Held

	var shots: int = turret.shots
	var sparks: int = _td().sparks()
	var acts: int = _td().acts().size()
	var shot: float = scan.shot
	var welded: float = arc.overload
	var x: float = _sim.expedition.battle.combatant(sentry.target_id).x
	var landings: Array[SimEvent] = []
	for each: Array in [[SENTRY, 0], [SCAN, 1], [WELDER, 0], [WELDER, 1], [LOB, 1], [LOB, 4]]:
		var ability: StringName = each[0]
		var index: int = each[1]
		var landing: SimEvent = _effect_landed(_sim, _tinker, ability, index, x)
		landing.radius = 1.5
		landings.append(landing)
	_sim._events.append_array(landings)
	_frame(0)
	assert_eq(turret.shots, shots, "a shot that reaches no one is not drawn")
	assert_eq(scan.shot, shot, "nor a scan's")
	assert_eq(arc.overload, welded, "nor a weld")
	assert_eq(_td().acts().size(), acts, "and nothing begins")
	assert_lte(_td().sparks(), sparks, "not a spark")
	assert_true(scan_used != null and welder_used != null, "all used in the fight")
	_ended_with_the_fight(every)
	_the_last_shot_drawn()
	_the_shot_is_no_landing()


## The Tinker's own shot, due on a landing's tick, is not taken for that landing's blow.
func _the_shot_is_no_landing() -> void:
	_fight_with([&"weak_point", &"readout"])
	var foe: int = _sim.expedition.battle.monsters[0].id
	_tell_landing(SCAN, &"readout", _tinker, foe, [_tinker, foe] as Array[int])
	var readout: TinkerScan.Readout = _kept_of(_the(&"readout")) as TinkerScan.Readout
	assert_false(readout != null and readout.over.has(foe), "no readout over the shot's target")
	_fight_with([&"cluster"])
	foe = _sim.expedition.battle.monsters[0].id
	_tell_landing(LOB, &"cluster", foe, foe, [foe] as Array[int])
	assert_eq(_showing(&"burst").size(), 0, "a landing that reached no one, its shot after it")
	var died: Array[SimEvent] = [_tinker_event(SimEvent.Kind.DIED, -1)]
	died[0].source_id = foe
	_tell_landing(LOB, &"cluster", foe, foe, [foe] as Array[int], died)
	assert_eq(_showing(&"burst").size(), 1, "a landing that killed the shot's target is drawn")


## Last Round, Overload and Second Lob burst round the target, listed after a fighter beside it.
func _round_the_target() -> void:
	var rows: Array[StringName] = [SENTRY, &"long_belt", &"last_round", SCAN, &"lock_on"]
	rows.append_array([&"overload", LOB, &"cluster", &"second_lob"])
	for r: int in range(0, rows.size(), 3):
		_fight_with([rows[r + 1], rows[r + 2]])
		var used: SimEvent = _make_use(rows[r])
		var other: int = _sim.expedition.battle.monsters[0].id
		if other == used.target_id:
			other = _sim.expedition.battle.monsters[1].id
		var struck: Array[int] = [other, used.target_id]
		_tell_landing(rows[r], rows[r + 2], used.target_id, -1, struck)
		var newest: ClassDrawer.Act = _showing(&"burst").back()
		var burst: TinkerBurst = _kept_of(newest) as TinkerBurst
		var x: float = burst.at[burst.at.size() - 1].x if burst != null else -1.0
		assert_almost_eq(x, _x(used.target_id), NEAR, "%s: round the target" % rows[r + 2])


## Turret, bar, arc and wire end with the fight; a gadget in the air and a burst play out.
func _ended_with_the_fight(every: Array[StringName]) -> void:
	for first: StringName in [SENTRY, SCAN, WELDER]:
		_fight_with(every)
		_make_use(first)
		_make_use(LOB)
		var lob: ClassDrawer.Act = _the(&"lob")
		var flights: TinkerLob.Flights = _kept_of(lob) as TinkerLob.Flights
		var burst: ClassDrawer.Act = _the(&"burst")
		assert_eq(flights.off.size() if flights != null else 0, 2, "two gadgets thrown")
		while lob.age < flights.off[1] + 0.05:
			_beat()
		var waits: int = 0
		for look: StringName in [&"turret", &"scan", &"arc", &"wire"]:
			waits += _showing(look).size()
		assert_eq(waits, 2, "%s's look and the wire show as the fight ends" % first)
		for monster: Combatant in _sim.expedition.battle.monsters:
			_kill(monster.id)
		_to(_sim.tick + 1)
		assert_null(_sim.expedition.battle, "the fight is over")
		for look: StringName in [&"turret", &"scan", &"arc", &"wire"]:
			assert_eq(_showing(look).size(), 0, "%s ends with the fight" % look)
		assert_true(_td().acts().has(lob), "a gadget in the air plays out")
		assert_true(_td().acts().has(burst), "and a burst")
		_frames(FRAMES_A_TICK * 3)
		assert_false(_td().acts().has(lob), "and lands")


## A real fight that ends on a later landing (a sentry's shot killing the last monster): the
## landing is heard after the fight is over, and still drawn.
func _the_last_shot_drawn() -> void:
	_fight_with([])
	var battle: Battle = _sim.expedition.battle
	var last: Combatant = battle.monsters[0]
	for monster: Combatant in battle.monsters:
		if monster != last:
			_kill(monster.id)
	_to(_sim.tick + 2)
	var used: SimEvent = _make_use(SENTRY)
	var turret_act: ClassDrawer.Act = _the(&"turret")
	var turret: TinkerSentry.Turret = _kept_of(turret_act) as TinkerSentry.Turret
	if turret == null or used.target_id != last.id:
		return
	_to(_due(used, Content.ability(SENTRY).effects[0], 1) - 1)
	var shots: int = turret.shots
	last.health = 1  # the shot due next tick ends the fight
	_to(_sim.tick + 1)
	assert_null(_sim.expedition.battle, "the shot ended the fight")
	assert_eq(turret.shots, shots + 1, "and was drawn")
	assert_true(_td().acts().has(turret_act), "its streak playing out")
