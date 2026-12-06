extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/163-the-witch-doctors-abilities-drawn/spec.md, one per requirement
## (R11 is the lane's measurement, R12 the moved tests, R13 Zak's reading of the pages).
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation whose third
## hero is a Witch Doctor holding the nodes the test names, steps it into a real fight of five
## monsters that cannot fall and barely hurt, quiets the other heroes' abilities, and lets the
## Witch Doctor use one of its four abilities in that fight. It plays on six frames a tick, so each
## landing comes at the tick the data gives it and the drawer's acts age by the simulation's
## seconds, and reads the drawer's acts, sparks and recorded pixels. Only landings that reach no
## one are told by hand: a real fight never lands one beside such a blow.

const SEED: int = 163
const FIGHT_LIMIT: int = 20_000
const DOCTOR: StringName = &"witch_doctor"
const HEX: StringName = &"hex_swarm"
const PIN: StringName = &"pinprick"
const SOUL: StringName = &"soul_siphon"
const JUJU: StringName = &"big_juju"
const FOUR: Array[StringName] = [HEX, PIN, SOUL, JUJU]
## Ticks a use is watched for in R1: its later landings are all in by then.
const WATCH_TICKS: int = 50
## Frames a tick, at 60 frames a second.
const FRAMES_A_TICK: int = 6

var _doctor: int = -1
## Every event the world told since the fight was built.
var _heard: Array[SimEvent] = []

# --- Helpers -------------------------------------------------------------------


## A real fight of five monsters that cannot fall, the Witch Doctor holding its four abilities
## and [param augments] (augment ids of any of the four); every other hero's abilities quieted,
## every hero whole, or with [param hurt] at half its health.
func _doctor_fight(augments: Array[StringName], hurt: bool = false) -> void:
	var data: Dictionary = Simulation.new(SEED).to_save()
	var saved: Dictionary = data["heroes"][MAGE_PLACE]
	saved["class"] = String(DOCTOR)
	data["artifacts"] = [String(DOCTOR)]
	_sim = Simulation.from_save(_through_json(data))
	var hero: Hero = _sim.party.heroes[MAGE_PLACE]
	_doctor = hero.id
	var nodes: Array[StringName] = FOUR.duplicate()
	for augment: StringName in augments:
		for ability: StringName in FOUR:
			for each: AugmentDef in Content.ability(ability).augments:
				if each.id == augment:
					nodes.append(AbilityTree.node_of(ability, augment))
	hero.set_talents(nodes)
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	var five: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 5
	step_until(_sim, five, FIGHT_LIMIT)
	var battle: Battle = _sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
		monster.damage = 1
	for fighter: Combatant in battle.heroes:
		fighter.max_health = 1_000_000
		fighter.health = fighter.max_health / (2 if hurt else 1)
		if fighter.id != _doctor:
			fighter.abilities = []
	_frame(0)
	_frame(1)
	_doctor_rests()
	for i: int in 90:  # a use already begun comes and goes, its later landings too
		_frame(1)
		_doctor_rests()
	_wd().clear()
	_heard.clear()
	if not _world.sim_event.is_connected(_listen):
		_world.sim_event.connect(_listen)


func _listen(event: SimEvent) -> void:
	_heard.append(event)


func _wd() -> WitchDoctorDrawer:
	return _world.class_drawers.drawer(DOCTOR) as WitchDoctorDrawer


func _violet() -> DeepglowTone:
	return Deepglow.of_class(DOCTOR)


## The Witch Doctor uses none of its four abilities from now on.
func _doctor_rests() -> void:
	if _sim.expedition.battle == null:
		return
	var fighter: Combatant = _sim.expedition.battle.combatant(_doctor)
	for id: StringName in FOUR:
		fighter.action_ready_tick[id] = _sim.expedition.battle.tick + 100_000


func _a_tick() -> void:
	_frame(1)
	for i: int in FRAMES_A_TICK - 1:
		_frame(0)


func _on_to(tick: int) -> void:
	while _sim.tick < tick:
		_a_tick()


func _play_frames(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


## The Witch Doctor begins [param ability] in the fight: played on until the [param kind] of it
## is heard (the frame of that tick). Returns that event, or null.
func _wd_does(ability: StringName, kind: SimEvent.Kind = SimEvent.Kind.ABILITY_USED) -> SimEvent:
	var fighter: Combatant = _sim.expedition.battle.combatant(_doctor)
	if kind == SimEvent.Kind.ABILITY_STARTED or fighter.pending_action == null:
		_doctor_rests()
		fighter.action_ready_tick[ability] = _sim.expedition.battle.tick
	var from: int = _heard.size()
	for i: int in 200:
		_frame(1)
		for k: int in range(from, _heard.size()):
			var event: SimEvent = _heard[k]
			if event.kind == kind and event.ability_id == ability and event.source_id == _doctor:
				_doctor_rests()
				return event
		for f: int in FRAMES_A_TICK - 1:
			_frame(0)
	assert_true(false, "the Witch Doctor did %s" % ability)
	return null


## The fighters the Witch Doctor's [param kind] events named at tick [param tick].
func _named_by_doctor(tick: int, kind: SimEvent.Kind = SimEvent.Kind.HIT) -> Array[int]:
	var found: Array[int] = []
	for event: SimEvent in _heard:
		var by: bool = event.kind == kind and event.source_id == _doctor
		if by and event.tick == tick and not found.has(event.target_id):
			found.append(event.target_id)
	return found


func _allies_standing() -> Array[int]:
	var found: Array[int] = []
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.is_alive():
			found.append(hero.id)
	return found


## The tick a landing of [param effect] (k counting from 0) is due on, used at [param used].
static func _due_tick(effect: AbilityEffect, used: int, k: int = 0) -> int:
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return used + Combatant.seconds_to_ticks(effect.delay) + k * every


## The first effect [param augment] adds to [param ability] (&"": its own [param own]th).
static func _held_effect(
	ability: StringName, augment: StringName = &"", own: int = 0
) -> AbilityEffect:
	var def: AbilityDef = Content.ability(ability)
	if augment == &"":
		return def.effects[own]
	for each: AugmentDef in def.augments:
		if each.id == augment:
			return each.adds[0]
	return null


## The drawer draws once more and is read: every pixel it put, by place.
func _wd_pixels() -> Dictionary[Vector2i, Color]:
	var drawer: WitchDoctorDrawer = _wd()
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


## How many pixels of [param drawn] lie in [param box] (of one of [param colours], if given).
static func _pixels_in(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color] = []
) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		if box.has_point(place) and (colours.is_empty() or colours.has(drawn[place])):
			found += 1
	return found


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


func _wd_acts(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _wd().acts():
		if act.look == look:
			found.append(act)
	return found


func _the_one(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _wd_acts(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


func _fight_floor() -> int:
	return roundi(WorldPlaces.fight_line(_sim.expedition))


func _stands(id: int) -> Vector2:
	return _world.character(id).position


## Every monster falls now: the fight ends on the next tick.
func _all_fall() -> void:
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 0


## The landing due next tick of [param ability] kills its target, every other monster dead: the
## fight ends with it.
func _last_one_left(target: int) -> void:
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 1 if monster.id == target else 0
		if monster.id != target:
			monster.state = Combatant.State.DEAD
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.id != _doctor:
			hero.ready_tick = _sim.expedition.battle.tick + 100_000


func _sparks_in(box: Rect2) -> int:
	var drawer: WitchDoctorDrawer = _wd()
	var found: int = 0
	for i: int in drawer.sparks():
		found += 1 if box.has_point(drawer._spark_at[i]) else 0
	return found


## A mote over each living ally's head.
func _mote_over_allies(what: String) -> void:
	for id: int in _allies_standing():
		var head: Vector2 = _wd().head_of(id)
		var box := Rect2(head.x - 4.0, head.y - 12.0, 8.0, 12.0)
		assert_gt(_sparks_in(box), 0, "%s: a mote over %d" % [what, id])


## The violet colours of the drawer, its hot, its dim and white.
func _any() -> Array[Color]:
	return [_violet().colour, _violet().hot, _violet().dim, Color.WHITE]


# --- R1 ------------------------------------------------------------------------


func test_r1_the_drawer_takes_all_four() -> void:
	var augments: Array[StringName] = []
	for ability: StringName in FOUR:
		for each: AugmentDef in Content.ability(ability).augments:
			augments.append(each.id)
	_doctor_fight(augments, true)
	assert_eq(_wd().abilities(), FOUR, "the Witch Doctor's drawer takes its four")
	var spells: SpellEffects = _fx.spell_effects
	var rings: AbilityEffects = _fx.ability_effects
	for id: StringName in FOUR:
		assert_true(_world.class_drawers.takes(id), "%s is taken" % id)
		var drawn: int = _wd().drawn(id)
		var particles: int = 0
		var ringed: int = 0
		var heavy: int = 0
		var marked: int = 0
		var bursts: int = 0
		var used: SimEvent = _wd_does(id)
		if used == null:
			continue
		for i: int in WATCH_TICKS:
			_a_tick()
			particles += spells.live()
			ringed += rings.rings().size()
			for particle: FxParticle in rings.all_particles():
				heavy += 1 if particle.kind == &"heavy" else 0
			for node: Node2D in _world.fx.nodes(LaterEffects.BUDGET):
				var flash: bool = node is FxParticle and (node as FxParticle).kind == &"later_flash"
				bursts += 1 if node is FxRing or flash else 0
			for mark: LaterEffects.Mark in _world.later_effects.shown():
				marked += 1 if mark.ability_id == id else 0
		assert_gt(_wd().drawn(id), drawn, "%s: the drawer drew it" % id)
		assert_lte(_wd().drawn(id) - drawn, 4, "%s: a full-tree use begins at most 4 acts" % id)
		assert_eq(particles, 0, "%s: no spell particle (nor WitchDoctorEffects' look)" % id)
		assert_eq(ringed, 0, "%s: no use ring" % id)
		assert_eq(heavy, 0, "%s: no heavy particle" % id)
		assert_eq(marked, 0, "%s: no plain mark" % id)
		assert_eq(bursts, 0, "%s: no plain burst" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_hex_swarm() -> void:
	_doctor_fight([])
	var started: SimEvent = _wd_does(HEX, SimEvent.Kind.ABILITY_STARTED)
	if started == null:
		return
	var act: ClassDrawer.Act = _the_one(&"swarm")
	if act == null:
		return
	var swarm: WitchDoctorHexSwarm.Swarm = _wd().shape_of(act) as WitchDoctorHexSwarm.Swarm
	var aim_x: float = _stands(started.target_id).x
	var floor_y: int = _fight_floor()
	var hot: Array[Color] = [_violet().hot]
	var lo: int = roundi(minf(swarm.staff.x, aim_x)) - 16
	var way := Rect2i(lo, floor_y - 50, roundi(absf(aim_x - swarm.staff.x)) + 32, 50)
	# Its frames keep to the ticks, so the wind-up's act ages as the simulation does.
	_play_frames(STEP * (FRAMES_A_TICK - 1))
	var early: Dictionary[Vector2i, Color] = await _wd_pixels()
	var first: float = _mean_from(early, way, hot, aim_x)
	assert_lt(first, INF, "spirits leave the staff")
	_a_tick()
	var later: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_lt(_mean_from(later, way, hot, aim_x), first, "nearer the target a moment later")
	# Reading the pixels lets a few frames pass too: the act runs a little ahead of the ticks.
	while act.age + STEP * FRAMES_A_TICK < swarm.windup - 0.04:
		_a_tick()
	_play_frames(maxf(0.0, swarm.windup - 0.04 - act.age))
	var round_it: Dictionary[Vector2i, Color] = await _wd_pixels()
	var orbit := Rect2i(roundi(aim_x) - 16, floor_y - 18, 33, 15)
	var heads: int = 0
	for i: int in WitchDoctorHexSwarm.SPIRITS:
		var at: Vector2 = WitchDoctorHexSwarm.spirit_at(swarm, i, act.age)
		heads += 1 if at != Vector2.INF and orbit.has_point(Vector2i(at.round())) else 0
	assert_eq(heads, 6, "six spirits round the target")
	assert_gte(_pixels_in(round_it, orbit, hot), 12, "drawn there")
	var feet_band := Rect2i(roundi(aim_x) - 22, floor_y - 24, 45, 24)
	var ringed: Array[Color] = [_violet().colour]
	assert_gt(_pixels_in(round_it, feet_band, ringed), 8, "a curse ring closing on its feet")
	var used: SimEvent = _wd_does(HEX)
	assert_gt(swarm.hit_since, -INF, "the blow reached the target")
	assert_eq(_wd_acts(&"swarm").size(), 1, "the wind-up's act is the use's")
	var marked: Dictionary[Vector2i, Color] = await _wd_pixels()
	var feet: Vector2i = Vector2i(swarm.hit_at.round())
	var mark := Rect2i(feet.x - 3, feet.y - 11, 6, 6)
	var white: Array[Color] = [Color.WHITE]
	assert_gte(_pixels_in(marked, mark, white), 10, "the curse mark white at first, thin")
	_play_frames(0.1)
	_wd()._fly_sparks(INF)
	var opened: Dictionary[Vector2i, Color] = await _wd_pixels()
	var floor_row := Rect2i(feet.x - 30, floor_y - 2, 61, 2)
	assert_gt(_pixels_in(opened, floor_row), 2, "a small wave along the floor")
	var halo := Rect2i(feet.x - 8, feet.y - 14, 17, 10)
	assert_gt(_pixels_in(opened, halo), 6, "a halo on it")
	var widest := Rect2i(feet.x - 20, feet.y - 9, 41, 3)
	var near: int = _farthest(opened, widest, feet.x)
	_play_frames(0.4)
	_wd()._fly_sparks(INF)
	var wide: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_gt(_farthest(wide, widest, feet.x), near, "the ring round its feet wider")
	var violet: Array[Color] = [_violet().colour]
	assert_gte(_pixels_in(wide, mark, violet), 16, "the mark violet after its first moment")
	_play_frames(0.45)
	var gone: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_eq(_pixels_in(gone, Rect2i(feet.x - 20, floor_y - 30, 41, 30)), 0, "gone by 0.9 s")
	assert_eq(used.target_id, act.target, "on the target it aimed at")


# --- R3 ------------------------------------------------------------------------


func test_r3_hex_swarms_augments() -> void:
	_doctor_fight([&"spreading_swarm", &"lingering_hex", &"second_swarm"])
	var used: SimEvent = _wd_does(HEX)
	if used == null:
		return
	var act: ClassDrawer.Act = _the_one(&"swarm")
	if act == null:
		return
	var swarm: WitchDoctorHexSwarm.Swarm = _wd().shape_of(act) as WitchDoctorHexSwarm.Swarm
	_wd()._fly_sparks(INF)
	var drawn: Dictionary[Vector2i, Color] = await _wd_pixels()
	var bled: Array[int] = _named_by_doctor(used.tick, SimEvent.Kind.STATUS_BEGAN)
	bled.erase(used.target_id)
	var beside: int = 0
	var away: int = 0
	for monster: Combatant in _sim.expedition.battle.monsters:
		var feet: Vector2 = _stands(monster.id)
		var mark := Rect2i(roundi(feet.x) - 3, roundi(feet.y) - 11, 6, 6)
		if bled.has(monster.id):
			beside += 1
			assert_gte(_pixels_in(drawn, mark), 10, "Spreading Swarm: the mark on %d" % monster.id)
		elif monster.id != used.target_id:
			var clear: bool = absf(feet.x - _stands(used.target_id).x) > 24.0
			for other: int in bled:
				clear = clear and absf(_stands(other).x - feet.x) > 24.0
			if clear:
				away += 1
				assert_eq(_pixels_in(drawn, mark), 0, "none on %d, out of reach" % monster.id)
	assert_gt(beside, 0, "a second enemy reached")
	assert_gt(away, 0, "and one out of reach")
	var second: AbilityEffect = _held_effect(HEX, &"second_swarm")
	_on_to(_due_tick(second, used.tick) - 1)
	assert_eq(swarm.second_since, -INF, "no Second Swarm before its landing")
	_a_tick()
	assert_gt(swarm.second_since, -INF, "Second Swarm at its landing")
	_play_frames(0.05)
	var flying: Dictionary[Vector2i, Color] = await _wd_pixels()
	var to: Vector2 = swarm.second_at
	var lo: int = roundi(minf(swarm.staff.x, to.x))
	var span := Rect2i(lo, _fight_floor() - 50, roundi(absf(to.x - swarm.staff.x)) + 1, 50)
	var hot: Array[Color] = [_violet().hot]
	assert_gte(_pixels_in(flying, span, hot), 4, "spirits toward the enemy it reached")
	_play_frames(WitchDoctorHexSwarm.SECOND_FLY)
	var stood: Dictionary[Vector2i, Color] = await _wd_pixels()
	var on := Rect2i(roundi(to.x) - 3, roundi(to.y) - 11, 6, 6)
	assert_gte(_pixels_in(stood, on), 10, "and the mark stands on it")
	var lingering: AbilityEffect = _held_effect(HEX, &"lingering_hex")
	_on_to(_due_tick(lingering, used.tick) - 1)
	assert_true(_wd().acts().has(act), "the swarm waits for Lingering Hex")
	assert_eq(swarm.again_since, -INF, "no flare before Lingering Hex lands")
	_a_tick()
	assert_gt(swarm.again_since, -INF, "Lingering Hex: the mark again at its landing")
	var again: Dictionary[Vector2i, Color] = await _wd_pixels()
	var at: Vector2i = Vector2i(swarm.again_at.round())
	var flare := Rect2i(at.x - 3, at.y - 11, 6, 6)
	assert_gte(_pixels_in(again, flare, [Color.WHITE] as Array[Color]), 10, "flaring white")


# --- R4 ------------------------------------------------------------------------


func test_r4_pinprick() -> void:
	_doctor_fight([])
	var used: SimEvent = _wd_does(PIN)
	if used == null:
		return
	var act: ClassDrawer.Act = _the_one(&"doll")
	if act == null:
		return
	var look: WitchDoctorPinprick = _wd()._looks[PIN] as WitchDoctorPinprick
	var doll: WitchDoctorPinprick.Doll = _wd().shape_of(act) as WitchDoctorPinprick.Doll
	_play_frames(0.35)
	_wd()._fly_sparks(INF)
	var up: Dictionary[Vector2i, Color] = await _wd_pixels()
	var middle: Vector2 = look.doll_middle(doll, act.age)
	var doll_box := Rect2i(roundi(middle.x) - 5, roundi(middle.y) - 8, 10, 16)
	var doctor: Vector2 = _stands(_doctor)
	assert_gt((middle.x - doctor.x) * doll.facing, 8.0, "a doll before the Witch Doctor")
	assert_gte(_pixels_in(up, doll_box), 40, "drawn there")
	var target: Vector2 = _stands(used.target_id)
	var lo: int = roundi(minf(middle.x, target.x)) + 10
	var between := Rect2i(lo, roundi(middle.y) - 10, roundi(absf(target.x - middle.x)) - 20, 30)
	var dots: Array[Color] = [_violet().dim]
	assert_gt(_pixels_in(up, between, dots), 3, "a dotted line to the target")
	var hard_wide: int = 0
	var small_wide: int = 0
	var landings: Array[int] = []
	for k: int in 2:
		landings.append(_due_tick(_held_effect(PIN), used.tick, k))
	landings.append(_due_tick(_held_effect(PIN, &"", 1), used.tick))
	for n: int in landings.size():
		_on_to(landings[n] - 1)
		assert_eq(doll.pins, n, "%d pins before landing %d" % [n, n])
		_a_tick()
		assert_eq(doll.pins, n + 1, "a pin at landing %d" % n)
		assert_eq(doll.in_doll[n], 1, "in the doll")
		_wd()._fly_sparks(INF)
		var drawn: Dictionary[Vector2i, Color] = await _wd_pixels()
		var way := Vector2(cos(doll.angle[n]) * doll.facing, sin(doll.angle[n]))
		var mid: Vector2 = look.doll_middle(doll, act.age)
		var head: Vector2 = (mid + way * (WitchDoctorPinprick.PIN_TO + 7.0)).round()
		var at_head: Color = drawn.get(Vector2i(head), Color.BLACK)
		assert_eq(at_head, Color.WHITE, "its white point in the doll")
		var point: Vector2 = WitchDoctorPinprick.point_on(doll.on[n], way)
		var at_point: Color = drawn.get(Vector2i(point), Color.BLACK)
		assert_eq(at_point, Color.WHITE, "on the target the same")
		var shaft := Rect2i(roundi(point.x) - 8, roundi(point.y) - 8, 17, 17)
		var wide: int = _pixels_in(drawn, shaft, [_violet().colour] as Array[Color])
		if n == 2:
			hard_wide = wide
		else:
			small_wide = maxi(small_wide, wide)
	assert_eq(doll.hard[2], 1, "the third is hard")
	assert_gt(hard_wide, small_wide, "and drawn wider")
	assert_true(_wd().acts().has(act), "the doll stands for its pin")
	_play_frames(WitchDoctorPinprick.PIN_FLY + WitchDoctorPinprick.FADE + 0.02)
	var after: Dictionary[Vector2i, Color] = await _wd_pixels()
	var middle_now: Vector2 = look.doll_middle(doll, act.age)
	var box := Rect2i(roundi(middle_now.x) - 6, roundi(middle_now.y) - 10, 12, 20)
	assert_eq(_pixels_in(after, box), 0, "the doll gone after")
	_play_frames(WitchDoctorPinprick.PIN_LIFE)
	assert_false(_wd().acts().has(act), "and its pins")


# --- R5 ------------------------------------------------------------------------


func test_r5_pinpricks_augments() -> void:
	_doctor_fight([&"fourth_pin", &"needle_storm", &"voodoo_mark", &"shared_pain"])
	var used: SimEvent = _wd_does(PIN)
	if used == null:
		return
	var act: ClassDrawer.Act = _the_one(&"doll")
	if act == null:
		return
	var doll: WitchDoctorPinprick.Doll = _wd().shape_of(act) as WitchDoctorPinprick.Doll
	var shared: AbilityEffect = _held_effect(PIN, &"shared_pain")
	var hard: int = _due_tick(shared, used.tick)
	_on_to(hard - 1)
	var stood: Dictionary[int, Vector2] = {}
	for monster: Combatant in _sim.expedition.battle.monsters:
		stood[monster.id] = _stands(monster.id)
	_a_tick()
	var struck: Array[int] = _named_by_doctor(hard)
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
	var fourth: AbilityEffect = _held_effect(PIN, &"fourth_pin")
	_on_to(_due_tick(fourth, used.tick))
	var in_doll: int = 0
	for i: int in doll.pins:
		in_doll += doll.in_doll[i]
	assert_eq(in_doll, 4, "Fourth Pin: four pins in the doll")
	var storm: AbilityEffect = _held_effect(PIN, &"needle_storm")
	var last: int = _due_tick(storm, used.tick, storm.repeats - 1)
	_on_to(last - 1)
	assert_true(_wd().acts().has(act), "Needle Storm: the doll stands")
	assert_eq(doll.fade_since, INF, "not fading before its last pin")
	assert_eq(
		in_doll + storm.repeats - 1, _in_doll(doll), "a pin at each storm landing but the last"
	)
	_a_tick()
	assert_lt(doll.fade_since, INF, "it goes after the last")
	assert_eq(_in_doll(doll), in_doll + storm.repeats, "the last pin in it")


static func _in_doll(doll: WitchDoctorPinprick.Doll) -> int:
	var found: int = 0
	for i: int in doll.pins:
		found += doll.in_doll[i]
	return found


# --- R6 ------------------------------------------------------------------------


func test_r6_soul_siphon() -> void:
	_doctor_fight([], true)
	var used: SimEvent = _wd_does(SOUL)
	if used == null:
		return
	var act: ClassDrawer.Act = _the_one(&"coil")
	if act == null:
		return
	var look: WitchDoctorSoulSiphon = _wd()._looks[SOUL] as WitchDoctorSoulSiphon
	var coil: WitchDoctorSoulSiphon.Coil = _wd().shape_of(act) as WitchDoctorSoulSiphon.Coil
	var target: CharacterSprite = _world.character(used.target_id)
	var scale: Vector2 = target.scale
	var lo: int = roundi(minf(coil.from.x, coil.staff.x))
	var long: int = roundi(absf(coil.staff.x - coil.from.x))
	var between := Rect2i(
		lo, roundi(coil.staff.y) - 6, long + 1, roundi(coil.from.y - coil.staff.y) + 12
	)
	_play_frames(0.03)
	var short: Dictionary[Vector2i, Color] = await _wd_pixels()
	_play_frames(0.12)
	var longer: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_gt(
		_columns(longer, between), _columns(short, between) + 4, "the coil longer a moment later"
	)
	assert_gt(_columns(longer, between), long * 3 / 4, "between the target and the staff")
	var hot: Array[Color] = [_violet().hot]
	var bead: Vector2 = look.bead_at(coil, 0, act.age)
	var at_bead: Color = longer.get(Vector2i(bead.round()), Color.BLACK)
	assert_eq(at_bead, _violet().hot, "a bead on it")
	var bead_then: float = absf(bead.x - coil.staff.x)
	_play_frames(0.05)
	var moved: Vector2 = look.bead_at(coil, 0, act.age)
	assert_lt(absf(moved.x - coil.staff.x), bead_then, "nearer the staff a moment later")
	var own: AbilityEffect = _held_effect(SOUL)
	for k: int in own.repeats:
		_on_to(_due_tick(own, used.tick, k) - 1)
		var dots: int = coil.dots
		_a_tick()
		assert_eq(coil.dots, dots + 1, "a dot on the target at landing %d" % k)
		var drawn: Dictionary[Vector2i, Color] = await _wd_pixels()
		var dot: Vector2i = Vector2i(coil.dot_at[dots].round())
		assert_gt(_pixels_in(drawn, Rect2i(dot.x - 1, dot.y - 1, 2, 2), hot), 0, "drawn there")
		_mote_over_allies("landing %d" % k)
		if k < own.repeats - 1:
			assert_eq(coil.pulled, INF, "the coil stands")
	assert_lt(coil.pulled, INF, "pulled in at the last")
	_play_frames(WitchDoctorSoulSiphon.PULL + 0.05)
	_wd()._fly_sparks(INF)
	var halo: Dictionary[Vector2i, Color] = await _wd_pixels()
	var mid := Rect2i(lo + long / 4, between.position.y, long / 2, between.size.y)
	assert_eq(_pixels_in(halo, mid), 0, "the coil gone")
	var staff := Rect2i(roundi(coil.staff.x) - 11, roundi(coil.staff.y) - 6, 23, 13)
	assert_gt(_pixels_in(halo, staff), 4, "a halo at the staff")
	assert_eq(target.scale, scale, "the target's sprite not scaled")


## How many columns of [param drawn] in [param box] have a pixel.
static func _columns(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> int:
	var columns: Dictionary[int, bool] = {}
	for place: Vector2i in drawn:
		if box.has_point(place):
			columns[place.x] = true
	return columns.size()


# --- R7 ------------------------------------------------------------------------


func test_r7_soul_siphons_augments() -> void:
	_doctor_fight([&"deep_draw", &"shared_soul"], true)
	var used: SimEvent = _wd_does(SOUL)
	if used == null:
		return
	var act: ClassDrawer.Act = _the_one(&"coil")
	if act == null:
		return
	var coil: WitchDoctorSoulSiphon.Coil = _wd().shape_of(act) as WitchDoctorSoulSiphon.Coil
	var deep: AbilityEffect = _held_effect(SOUL, &"deep_draw")
	var sixth: int = _due_tick(deep, used.tick, deep.repeats - 1)
	assert_eq(coil.last_tick, sixth, "Deep Draw: until the sixth landing")
	var soul: AbilityEffect = _held_effect(SOUL, &"shared_soul")
	_on_to(_due_tick(soul, used.tick))
	_mote_over_allies("Shared Soul")
	_on_to(sixth - 1)
	assert_true(_wd().acts().has(act), "the coil stands at the fifth")
	assert_eq(coil.pulled, INF, "not pulled in")
	assert_eq(coil.dots, 5, "a dot at each of five")
	_a_tick()
	assert_lt(coil.pulled, INF, "pulled in at the sixth")
	# Shared Soul alone: its mending, after the last draw, is the last landing the coil waits for.
	_doctor_fight([&"shared_soul"], true)
	used = _wd_does(SOUL)
	coil = _wd().shape_of(_the_one(&"coil")) as WitchDoctorSoulSiphon.Coil
	if used == null or coil == null:
		return
	var mended: int = _due_tick(soul, used.tick)
	assert_gt(mended, _due_tick(_held_effect(SOUL), used.tick, 2), "after the last draw")
	assert_eq(coil.last_tick, mended, "Shared Soul: until its mending")
	_on_to(mended - 1)
	assert_eq(coil.pulled, INF, "the coil stands for Shared Soul's mending")
	_a_tick()
	assert_lt(coil.pulled, INF, "pulled in at its mending")


# --- R8 ------------------------------------------------------------------------


func test_r8_big_juju() -> void:
	_doctor_fight([])
	var used: SimEvent = _wd_does(JUJU)
	if used == null:
		return
	var act: ClassDrawer.Act = _the_one(&"skull")
	if act == null:
		return
	var look: WitchDoctorBigJuju = _wd()._looks[JUJU] as WitchDoctorBigJuju
	var skull: WitchDoctorBigJuju.Skull = _wd().shape_of(act) as WitchDoctorBigJuju.Skull
	var x: int = roundi(_stands(used.target_id).x)
	var floor_y: int = _fight_floor()
	var over := Rect2i(x - 12, floor_y - 70, 25, 66)
	var dim: Array[Color] = [_violet().dim]
	_play_frames(0.3)
	var formed: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_gt(_pixels_in(formed, over, dim), 150, "a great skull over the target")
	assert_lt(_lowest(formed, over), floor_y - 26, "hanging over it")
	var shut: int = _lowest(formed, over)
	_on_to(skull.due_tick - 1)
	var opened: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_gt(_lowest(opened, over), shut + 4, "its jaw open a moment later")
	var top: float = look.skull_top(skull, act.age)
	_a_tick()
	assert_gt(skull.bite_since, -INF, "it bites at the landing")
	_play_frames(WitchDoctorBigJuju.DROP)
	_wd()._fly_sparks(INF)
	var bit: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_gte(look.skull_top(skull, act.age), top + WitchDoctorBigJuju.DROP_BY - 3.5, "lower")
	var half: float = _held_effect(JUJU).radius * World.TILE
	_play_frames(0.25)
	_wd()._fly_sparks(INF)
	var waved: Dictionary[Vector2i, Color] = await _wd_pixels()
	var floor_row := Rect2i(x - 60, floor_y - 2, 121, 2)
	assert_gt(_farthest(waved, floor_row, roundi(skull.x)), roundi(half * 0.8), "a wave across")
	assert_gt(_pixels_in(bit, over, dim), 100, "the skull still there as it bites")
	_play_frames(WitchDoctorBigJuju.GONE - WitchDoctorBigJuju.DROP - 0.25 + 0.02)
	var gone: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_eq(_pixels_in(gone, over, dim), 0, "gone by 0.35 s")
	# A Big Juju told by hand whose landing reaches no one: the skull fades with no wave.
	_play_frames(0.5)
	var foe: int = used.target_id
	var told := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, _doctor, foe)
	told.ability_id = JUJU
	_world.sim_event.emit(told)
	_frame(0)
	var alone: ClassDrawer.Act = _wd().find(&"skull", _doctor)
	var empty: WitchDoctorBigJuju.Skull = _wd().shape_of(alone) as WitchDoctorBigJuju.Skull
	_on_to(empty.due_tick)
	var landing: SimEvent = _effect_landed(
		_sim, _doctor, JUJU, 0, _sim.expedition.battle.combatant(foe).x
	)
	landing.radius = 1.5
	_world.sim_event.emit(landing)
	_frame(0)
	_a_tick()
	_a_tick()
	assert_eq(empty.bite_since, -INF, "no bite when the landing reached no one")
	assert_gt(empty.fade_since, -INF, "the skull fades where it hangs")
	_wd()._fly_sparks(INF)
	var quiet: Dictionary[Vector2i, Color] = await _wd_pixels()
	assert_eq(_pixels_in(quiet, floor_row), 0, "with no wave")
	_play_frames(WitchDoctorBigJuju.GONE)
	assert_false(_wd().acts().has(alone), "and is gone")


## The lowest row of [param drawn] in [param box], or -1.
static func _lowest(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> int:
	var low: int = -1
	for place: Vector2i in drawn:
		if box.has_point(place):
			low = maxi(low, place.y)
	return low


# --- R9 ------------------------------------------------------------------------


func test_r9_big_jujus_augments() -> void:
	_doctor_fight([&"bigger_juju", &"aftershock", &"dread", &"skulls_favour"])
	var used: SimEvent = _wd_does(JUJU)
	if used == null:
		return
	var act: ClassDrawer.Act = _the_one(&"skull")
	if act == null:
		return
	var skull: WitchDoctorBigJuju.Skull = _wd().shape_of(act) as WitchDoctorBigJuju.Skull
	_on_to(skull.due_tick)
	var plain: float = _held_effect(JUJU).radius * World.TILE
	assert_almost_eq(skull.wave_half, plain + World.TILE, 0.5, "Bigger Juju: a wider wave")
	_mote_over_allies("Skull's Favour")
	var shock: AbilityEffect = _held_effect(JUJU, &"aftershock")
	_on_to(_due_tick(shock, used.tick) - 1)
	assert_eq(skull.shock_since, -INF, "no Aftershock before its landing")
	_a_tick()
	assert_gt(skull.shock_since, -INF, "Aftershock at its landing")
	_play_frames(0.2)
	_wd()._fly_sparks(INF)
	var drawn: Dictionary[Vector2i, Color] = await _wd_pixels()
	var floor_y: int = _fight_floor()
	var x: int = roundi(skull.shock_x)
	assert_gt(_pixels_in(drawn, Rect2i(x - 40, floor_y - 2, 81, 2)), 2, "a wave where it fell")
	var above := Rect2i(x - 14, floor_y - 70, 29, 60)
	assert_eq(_pixels_in(drawn, above, [_violet().dim] as Array[Color]), 0, "with no skull")


# --- R10 -----------------------------------------------------------------------


func test_r10_nothing_for_no_one_and_ended_with_the_fight() -> void:
	_doctor_fight([])
	var used: SimEvent = _wd_does(PIN)
	if used == null:
		return
	var doll: WitchDoctorPinprick.Doll = (
		_wd().shape_of(_the_one(&"doll")) as WitchDoctorPinprick.Doll
	)
	var foe: int = used.target_id
	var x: float = _sim.expedition.battle.combatant(foe).x
	var shot := SimEvent.new(SimEvent.Kind.PROJECTILE_LAUNCHED, _sim.tick, _doctor, foe, 0)
	var own_shot := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, _doctor, foe, 5)
	_sim._events.append_array([shot, _effect_landed(_sim, _doctor, PIN, 0, x), own_shot])
	_frame(0)
	_frame(0)
	assert_eq(doll.pins, 0, "a landing with only the Witch Doctor's own shot after it: none")
	_sim._events.append(_effect_landed(_sim, _doctor, PIN, 0, x))
	_frame(0)
	_frame(0)
	assert_eq(doll.pins, 0, "nor one with nothing after it")
	var marked := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, _sim.tick, _doctor, foe)
	marked.ability_id = PIN
	_sim._events.append_array([_effect_landed(_sim, _doctor, PIN, 0, x), marked])
	_frame(0)
	assert_eq(doll.pins, 1, "while one a status of its own follows is drawn")
	await _killing(HEX)
	await _killing(PIN)
	await _killing(SOUL)
	await _killing(JUJU)
	await _ends_with_fight(HEX)
	await _ends_with_fight(PIN)
	await _ends_with_fight(SOUL)
	await _ends_with_fight(JUJU)


## [param ability]'s blow or landing kills the last monster and ends the fight: it is drawn, and
## what it starts plays out.
func _killing(ability: StringName) -> void:
	_doctor_fight([], true)
	if ability == HEX:
		var started: SimEvent = _wd_does(HEX, SimEvent.Kind.ABILITY_STARTED)
		var swarm := _wd().shape_of(_the_one(&"swarm")) as WitchDoctorHexSwarm.Swarm
		_on_to(started.tick + Combatant.seconds_to_ticks(swarm.windup) - 1)
		_last_one_left(started.target_id)
		_wd_does(HEX)
		_a_tick()
		assert_null(_sim.expedition.battle, "Hex Swarm's blow ended the fight")
		assert_gt(swarm.hit_since, -INF, "and its blow is drawn")
		var marked: Dictionary[Vector2i, Color] = await _wd_pixels()
		var feet: Vector2i = Vector2i(swarm.hit_at.round())
		assert_gt(
			_pixels_in(marked, Rect2i(feet.x - 3, feet.y - 11, 6, 6)), 8, "its mark plays out"
		)
		return
	var used: SimEvent = _wd_does(ability)
	if used == null:
		return
	var look: StringName = {PIN: &"doll", SOUL: &"coil", JUJU: &"skull"}[ability]
	var act: ClassDrawer.Act = _the_one(look)
	_on_to(_due_tick(_held_effect(ability), used.tick) - 1)
	_last_one_left(used.target_id)
	_a_tick()
	assert_null(_sim.expedition.battle, "%s's landing ended the fight" % ability)
	assert_true(_wd().acts().has(act), "%s: its look is kept" % ability)
	_play_frames(0.05)
	_wd()._fly_sparks(INF)
	var drawn: Dictionary[Vector2i, Color] = await _wd_pixels()
	match ability:
		PIN:
			var doll := _wd().shape_of(act) as WitchDoctorPinprick.Doll
			assert_eq(doll.pins, 1, "the killing pin is drawn")
			var look_of: WitchDoctorPinprick = _wd()._looks[PIN] as WitchDoctorPinprick
			var mid: Vector2 = look_of.doll_middle(doll, act.age)
			var box := Rect2i(roundi(mid.x) - 5, roundi(mid.y) - 8, 10, 16)
			assert_gt(_pixels_in(drawn, box), 20, "in the doll, which stands for it")
		SOUL:
			var coil := _wd().shape_of(act) as WitchDoctorSoulSiphon.Coil
			assert_eq(coil.dots, 1, "the killing draw is drawn")
			assert_lt(coil.pulled, INF, "and the coil pulls in")
			_play_frames(WitchDoctorSoulSiphon.PULL)
			var halo: Dictionary[Vector2i, Color] = await _wd_pixels()
			var at := Rect2i(roundi(coil.staff.x) - 11, roundi(coil.staff.y) - 6, 23, 13)
			assert_gt(_pixels_in(halo, at), 4, "its halo at the staff")
		JUJU:
			var skull := _wd().shape_of(act) as WitchDoctorBigJuju.Skull
			assert_gt(skull.bite_since, -INF, "the killing bite is drawn")
			var x: int = roundi(skull.x)
			var row := Rect2i(x - 40, _fight_floor() - 2, 81, 2)
			assert_gt(_pixels_in(drawn, row), 2, "its wave plays out")


## The fight ends while [param ability]'s use waits on it.
func _ends_with_fight(ability: StringName) -> void:
	_doctor_fight([])
	if ability == HEX:
		_wd_does(HEX, SimEvent.Kind.ABILITY_STARTED)
		_all_fall()
		_a_tick()
		assert_eq(_wd_acts(&"swarm").size(), 0, "the spirits end with the fight")
		return
	var used: SimEvent = _wd_does(ability)
	if used == null:
		return
	var look: StringName = {PIN: &"doll", SOUL: &"coil", JUJU: &"skull"}[ability]
	var act: ClassDrawer.Act = _the_one(look)
	if ability == JUJU:
		var skull := _wd().shape_of(act) as WitchDoctorBigJuju.Skull
		_on_to(used.tick + 2)
		_all_fall()
		_a_tick()
		assert_null(_sim.expedition.battle, "the fight is over")
		assert_false(_wd().acts().has(act), "the hovering skull ends with the fight")
		_doctor_fight([])
		used = _wd_does(JUJU)
		act = _the_one(look)
		skull = _wd().shape_of(act) as WitchDoctorBigJuju.Skull
		_on_to(skull.due_tick)
		assert_gt(skull.bite_since, -INF, "a skull bites")
		_all_fall()
		_a_tick()
		assert_null(_sim.expedition.battle, "and the fight is over")
		assert_true(_wd().acts().has(act), "its wave already begun plays out")
		_wd()._fly_sparks(INF)
		var drawn: Dictionary[Vector2i, Color] = await _wd_pixels()
		var row := Rect2i(roundi(skull.x) - 40, _fight_floor() - 2, 81, 2)
		assert_gt(_pixels_in(drawn, row), 2, "drawn after the fight")
		return
	_on_to(used.tick + 1)
	_all_fall()
	_a_tick()
	assert_null(_sim.expedition.battle, "the fight is over")
	assert_false(_wd().acts().has(act), "the %s ends with the fight" % look)
