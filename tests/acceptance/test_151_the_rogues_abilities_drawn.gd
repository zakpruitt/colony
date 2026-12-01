extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/151-the-rogues-abilities-drawn/spec.md, one per requirement (R11
## is the lane's measurement, R12 Zak's reading of the pages).
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation with a Rogue in
## the Mage's place, steps it into a real fight of two or more monsters that cannot fall, and
## tells the world the Rogue's uses and landings by hand, stamped with the simulation's tick, then
## shows frames with no tick stepped unless a test says so. A later landing is told with the blow
## or status that follows it in its tick, as the simulation tells it: one with none reached no
## one. R1 and R10 let the Rogue use its abilities in the fight itself.

const SEED: int = 151
const FIGHT_LIMIT: int = 20_000
const ROGUE: StringName = &"rogue"
const FANGS: StringName = &"crossed_fangs"
const FAN: StringName = &"fan_of_knives"
const STEP_ID: StringName = &"shadowstep"
const THREAD: StringName = &"red_thread"
const FOUR: Array[StringName] = [FANGS, FAN, STEP_ID, THREAD]
## Ticks a use is watched for in R1: its later landings are all in by then.
const WATCH_TICKS: int = 40

var _rogue: int = -1


func before_each() -> void:
	_sim = Simulation.new(SEED)
	var hero: Hero = stand_in(_sim.party, ROGUE, MAGE_PLACE)
	_sim.party.artifacts.assign([ROGUE])
	hero.set_talents(_every_node(ROGUE))
	_rogue = hero.id
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	var two: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 2
	step_until(_sim, two, FIGHT_LIMIT)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
	_frame(0)
	_frame(1)
	_hush_rogue()
	_ticks(WATCH_TICKS)  # a use already winding up comes and goes
	_rd().clear()


# --- Helpers -------------------------------------------------------------------


func _rd() -> RogueDrawer:
	return _world.class_drawers.drawer(ROGUE) as RogueDrawer


## An event of [param kind] from the Rogue at [param target] (-2: the first monster), of
## [param ability], now.
func _from_rogue(
	kind: SimEvent.Kind, ability: StringName, target: int = -2, amount: int = 0
) -> SimEvent:
	var at: int = _foe_id(0) if target == -2 else target
	var event := SimEvent.new(kind, _sim.tick, _rogue, at, amount)
	event.ability_id = ability
	return event


## Tells the world [param events] and shows a frame.
func _tell_now(events: Array[SimEvent]) -> void:
	_sim._events.append_array(events)
	_frame(0)


## The Rogue uses [param ability] on [param target] (-2: the first monster), striking it; a
## Crossed Fangs use has its first cut land with it, as the simulation tells it.
func _use_on(ability: StringName, target: int = -2) -> void:
	var events: Array[SimEvent] = [_from_rogue(SimEvent.Kind.ABILITY_USED, ability, target)]
	if ability == FANGS:
		events.append_array(_landing_and_blow(FANGS, &"", NAN, target))
	else:
		events.append(_from_rogue(SimEvent.Kind.HIT, &"", target, 5))
	_tell_now(events)


## The Rogue holds its four abilities and [param augments] (augment ids, of any of the four), as
## a fight begins.
func _hold_these(augments: Array[StringName]) -> void:
	var nodes: Array[StringName] = FOUR.duplicate()
	for augment: StringName in augments:
		for ability: StringName in FOUR:
			for each: AugmentDef in Content.ability(ability).augments:
				if each.id == augment:
					nodes.append(AbilityTree.node_of(ability, augment))
	_sim.party.hero(_rogue).set_talents(nodes)
	_hush_rogue()
	_tell_now([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])


## [param ability] as the Rogue holds it now.
func _as_held(ability: StringName) -> AbilityDef:
	var def: AbilityDef = Content.ability(ability)
	var taken: Array[StringName] = _sim.party.hero(_rogue).talents()
	var augments: Array[StringName] = []
	for each: AugmentDef in def.augments:
		if taken.has(AbilityTree.node_of(ability, each.id)):
			augments.append(each.id)
	return def.augmented(augments)


## The index, among [param ability]'s effects as the Rogue holds it, of [param augment]'s first
## added effect; for &"" its own first effect that comes later.
func _effect_index(ability: StringName, augment: StringName) -> int:
	var def: AbilityDef = Content.ability(ability)
	if augment == &"":
		for i: int in def.effects.size():
			if def.effects[i].comes_later():
				return i
		return -1
	var index: int = def.effects.size()
	var taken: Array[StringName] = _sim.party.hero(_rogue).talents()
	for each: AugmentDef in def.augments:
		if each.id == augment:
			return index
		if taken.has(AbilityTree.node_of(ability, each.id)):
			index += each.adds.size()
	return -1


## A later landing of the Rogue's [param ability], the effect [param augment] adds (&"": its
## own), at [param x] tiles (NAN: the first monster's place), its radius as the Rogue holds it.
func _rogue_landing(ability: StringName, augment: StringName, x: float = NAN) -> SimEvent:
	var index: int = _effect_index(ability, augment)
	var at: float = _foe_x(0) if is_nan(x) else x
	var event: SimEvent = _effect_landed(_sim, _rogue, ability, index, at)
	var effects: Array[AbilityEffect] = _as_held(ability).effects
	event.radius = effects[index].radius if index >= 0 and index < effects.size() else 0.0
	return event


## A later landing as [method _rogue_landing] has it, then what it does to fighter [param on]
## (-2: the first monster): a blow, or for an effect that puts on a status, the status beginning.
func _landing_and_blow(
	ability: StringName, augment: StringName, x: float = NAN, on: int = -2
) -> Array[SimEvent]:
	var landing: SimEvent = _rogue_landing(ability, augment, x)
	var effect: AbilityEffect = _as_held(ability).effects[landing.target_id]
	var kind: SimEvent.Kind = SimEvent.Kind.HIT
	if effect.does == AbilityEffect.Does.STATUS:
		kind = SimEvent.Kind.STATUS_BEGAN
	var named: StringName = ability if kind == SimEvent.Kind.STATUS_BEGAN else &""
	var reached: SimEvent = _from_rogue(kind, named, on, 5)
	reached.status = effect.status if kind == SimEvent.Kind.STATUS_BEGAN else -1
	return [landing, reached]


## The Rogue's later landing reaches the first monster (or [param on], where it stands), heard
## now.
func _land_now(ability: StringName, augment: StringName, on: int = -2) -> void:
	var x: float = NAN if on == -2 else _sim.expedition.battle.combatant(on).x
	_tell_now(_landing_and_blow(ability, augment, x, on))


## The Rogue uses none of its four abilities for the rest of the fight.
func _hush_rogue() -> void:
	var fighter: Combatant = _sim.expedition.battle.combatant(_rogue)
	for id: StringName in FOUR:
		fighter.action_ready_tick[id] = _sim.tick + 100_000


## Steps [param count] ticks, one a frame, so no frame is a stall.
func _ticks(count: int) -> void:
	for i: int in count:
		_frame(1)


## Plays on to tick [param tick] as the game does, six frames a tick, so the drawer's acts age by
## the same game seconds as the simulation.
func _play_to_tick(tick: int) -> void:
	while _sim.tick < tick:
		_frame(1)
		for i: int in 5:
			_frame(0)


## Shows frames for [param seconds], no tick stepped.
func _wait_for(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


func _shape_kept(act: ClassDrawer.Act) -> RefCounted:
	return _rd().shape_of(act)


## The acts of [param look] the Rogue's drawer shows.
func _showing(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _rd().acts():
		if act.look == look:
			found.append(act)
	return found


## The one act of [param look] showing, or null (and a failed assert) for none or more.
func _the(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _showing(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


func _foe_id(index: int) -> int:
	var monsters: Array[Combatant] = _sim.expedition.battle.monsters
	return monsters[mini(index, monsters.size() - 1)].id


func _foe_x(index: int) -> float:
	var monsters: Array[Combatant] = _sim.expedition.battle.monsters
	return monsters[mini(index, monsters.size() - 1)].x


## 1 if the monsters stand to the Rogue's right.
func _toward_foes() -> float:
	var rogue: CharacterSprite = _world.character(_rogue)
	return signf(_world.character(_foe_id(0)).position.x - rogue.position.x)


func _ground() -> float:
	return WorldPlaces.fight_line(_sim.expedition)


## The drawer draws once more and is read: every pixel it put, by place.
func _recorded() -> Dictionary[Vector2i, Color]:
	var drawer: RogueDrawer = _rd()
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
func _bright(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> int:
	return _tally(drawn, box, _red().hot) + _tally(drawn, box, Color.WHITE)


## The box [param half] pixels round fighter [param id]'s middle.
func _about(id: int, half: int = 14) -> Rect2i:
	var middle: Vector2 = _rd().middle_of(id)
	return Rect2i(roundi(middle.x) - half, roundi(middle.y) - half, half * 2, half * 2)


## The box from x [param a] to [param b] (ends left out by [param spare]), [param tall] pixels
## up from [param bottom].
static func _span(a: float, b: float, bottom: float, tall: int, spare: int = 0) -> Rect2i:
	var left: int = roundi(minf(a, b)) + spare
	var wide: int = roundi(absf(b - a)) - spare * 2
	return Rect2i(left, roundi(bottom) - tall, wide, tall)


func _ticks_of(seconds: float) -> int:
	return Combatant.seconds_to_ticks(seconds)


func _red() -> DeepglowTone:
	return Deepglow.of_class(ROGUE)


## A monster dies now, heard.
func _fell(id: int) -> void:
	_sim.expedition.battle.combatant(id).health = 0
	_tell_now([SimEvent.new(SimEvent.Kind.DIED, _sim.tick, id, -1)])


# --- R1 ------------------------------------------------------------------------


func test_r1_the_drawer_takes_all_four() -> void:
	assert_eq(_rd().abilities(), FOUR, "the Rogue's drawer takes its four")
	for id: StringName in FOUR:
		assert_true(_world.class_drawers.takes(id), "%s is taken" % id)
	var battle: Battle = _sim.expedition.battle
	var fighter: Combatant = battle.combatant(_rogue)
	for hero: Combatant in battle.heroes:
		if hero.id != _rogue:
			hero.abilities = []
	for monster: Combatant in battle.monsters:
		monster.damage = 1
	var spells: SpellEffects = _fx.spell_effects
	var rings: AbilityEffects = _fx.ability_effects
	_ticks(WATCH_TICKS)
	_wait_for(1.0)
	assert_eq(spells.live(), 0, "no other hero's spell still to come")
	for id: StringName in FOUR:
		for other: StringName in FOUR:
			fighter.action_ready_tick[other] = battle.tick + (0 if other == id else 100_000)
		var drawn: int = _rd().drawn(id)
		var bursts: int = 0
		var particles: int = 0
		var ringed: int = 0
		var marked: int = 0
		var most: int = 0
		for i: int in WATCH_TICKS:
			_frame(1)
			particles += spells.live()
			ringed += rings.rings().size()
			for node: Node2D in _world.fx.nodes(LaterEffects.BUDGET):
				var flash: bool = node is FxParticle and (node as FxParticle).kind == &"later_flash"
				bursts += 1 if node is FxRing or flash else 0
			for mark: LaterEffects.Mark in _world.later_effects.shown():
				marked += 1 if mark.ability_id == id else 0
			var live: int = 0
			for act: ClassDrawer.Act in _rd().acts():
				live += 1 if act.ability_id == id else 0
			most = maxi(most, live)
		assert_gt(_rd().drawn(id), drawn, "%s: the drawer drew it" % id)
		assert_eq(particles, 0, "%s: no spell particle" % id)
		assert_eq(ringed, 0, "%s: no use ring" % id)
		assert_eq(marked, 0, "%s: no plain mark" % id)
		assert_eq(bursts, 0, "%s: no plain burst" % id)
		assert_between(most, 1, 4, "%s: a few acts at once with every node" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_crossed_fangs() -> void:
	var rogue: CharacterSprite = _world.character(_rogue)
	var target: CharacterSprite = _world.character(_foe_id(0))
	_hold_these([])
	_use_on(FANGS)
	var dash: ClassDrawer.Act = _the(&"dash")
	var cross: ClassDrawer.Act = _the(&"cross")
	if dash == null or cross == null:
		return
	var between: Rect2i = _span(rogue.position.x, target.position.x, _ground(), 40, 6)
	var early: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(early, between, _red().dim), 10, "afterimages between the Rogue and target")
	var cuts: RogueFangs.Cuts = _shape_kept(cross) as RogueFangs.Cuts
	assert_eq(cuts.cuts.size(), 1, "one cut at the use")
	assert_eq(cross.target, _foe_id(0), "on the target")
	_ticks(_ticks_of(0.2))
	_land_now(FANGS, &"")
	assert_eq(cuts.cuts.size(), 2, "the second at the second cut")
	if cuts.cuts.size() == 2:
		assert_lt(cuts.cuts[0].x * cuts.cuts[0].y * cuts.cuts[1].x * cuts.cuts[1].y, 0.0, "crossed")
	var crossed: Dictionary[Vector2i, Color] = await _recorded()
	var middle: Vector2 = _rd().middle_of(_foe_id(0))
	var mx: int = roundi(middle.x)
	var my: int = roundi(middle.y)
	assert_gt(_tally(crossed, Rect2i(mx - 10, my - 8, 7, 5)), 1, "a cut through the top left")
	assert_gt(_tally(crossed, Rect2i(mx + 4, my - 8, 7, 5)), 1, "and one through the top right")
	assert_gt(_bright(crossed, _about(_foe_id(0), 10)), 6, "hot")
	var sparks: int = _rd().sparks()
	_wait_for(0.25)
	assert_gt(_rd().sparks(), 0, "drops fall from it")
	var middling: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(middling, _about(_foe_id(0), 10), _red().colour), 6, "then the class colour")
	_wait_for(0.17)
	var later: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(later, _about(_foe_id(0), 10), _red().dim), 6, "then dim")
	var lying := Rect2i(roundi(target.position.x) - 30, roundi(_ground()) - 1, 60, 1)
	assert_gt(_tally(later, lying), 0, "drops lie on the floor")
	assert_gt(sparks, 0, "a spray at the second cut")
	assert_true(_rd().acts().has(cross), "the cross is there at 0.4 s")
	_wait_for(0.2)
	assert_false(_rd().acts().has(cross), "and gone after 0.6 s")
	_use_on(FANGS, _foe_id(1))
	assert_eq(_showing(&"cross").size(), 1, "a cross on the second")
	_fell(_foe_id(1))
	_wait_for(0.05)
	assert_eq(_showing(&"cross").size(), 0, "it goes with the target when it dies")


# --- R3 ------------------------------------------------------------------------


func test_r3_fangs_augments() -> void:
	_hold_these([&"third_fang"])
	_use_on(FANGS)
	_ticks(_ticks_of(0.2))
	_land_now(FANGS, &"")
	_ticks(_ticks_of(0.4))
	var cross: ClassDrawer.Act = _the(&"cross")
	if cross == null:
		return
	var cuts: RogueFangs.Cuts = _shape_kept(cross) as RogueFangs.Cuts
	_land_now(FANGS, &"third_fang")
	assert_eq(cuts.cuts.size(), 3, "Third Fang: a third cut at its landing")
	if cuts.cuts.size() == 3:
		assert_eq(cuts.cuts[2].y, 0.0, "level")
	var level: Dictionary[Vector2i, Color] = await _recorded()
	var middle: Vector2 = _rd().middle_of(_foe_id(0))
	var row := Rect2i(roundi(middle.x) - 11, roundi(middle.y), 23, 1)
	assert_gt(_bright(level, row), 15, "through the cross")
	_rd().clear()
	_hold_these([&"third_fang", &"flurry"])
	var used: int = _sim.tick
	_use_on(FANGS)
	cross = _the(&"cross")
	if cross == null:
		return
	cuts = _shape_kept(cross) as RogueFangs.Cuts
	var fangs: AbilityDef = Content.ability(FANGS)
	var flurry: AbilityEffect = fangs.augments[3].adds[0]
	_play_to_tick(used + _ticks_of(fangs.effects[0].every))
	_land_now(FANGS, &"")
	_play_to_tick(used + _ticks_of(fangs.augments[0].adds[0].delay))
	_land_now(FANGS, &"third_fang")
	var angles: Dictionary[float, bool] = {}
	for i: int in flurry.repeats:
		_play_to_tick(used + _ticks_of(flurry.delay) + i * _ticks_of(flurry.every))
		assert_true(_rd().acts().has(cross), "the cross is there for flurry cut %d" % i)
		var sparks: int = _rd().sparks()
		var count: int = cuts.cuts.size()
		_land_now(FANGS, &"flurry")
		assert_gt(_rd().sparks(), sparks, "a spark with flurry cut %d" % i)
		assert_eq(cuts.cuts.size(), count + 1, "Flurry: a cut at landing %d" % i)
		var cut: Vector4 = cuts.cuts[cuts.cuts.size() - 1]
		angles[snappedf(atan2(cut.y, cut.x), 0.01)] = true
		var drawn: Dictionary[Vector2i, Color] = await _recorded()
		assert_gt(_bright(drawn, _about(_foe_id(0), 8)), 2, "drawn at landing %d" % i)
	assert_eq(cuts.cuts.size(), 7, "Flurry: four cuts at four landings, after three")
	assert_eq(angles.size(), 4, "each at another angle")
	var short: Vector4 = cuts.cuts[cuts.cuts.size() - 1]
	assert_lt(Vector2(short.x, short.y).length(), 7.0, "short")
	_rd().clear()
	_hold_these([&"deep_cuts"])
	_use_on(FANGS)
	cross = _the(&"cross")
	if cross == null:
		return
	var bleed: float = Content.ability(FANGS).augments[1].adds[0].seconds
	var ends: int = _sim.tick + _ticks_of(bleed)
	assert_eq(cross.end_tick, ends, "Deep Cuts: the cross lasts the bleed's ticks")
	_ticks(ends - _sim.tick - 1)
	assert_true(_rd().acts().has(cross), "still there as the bleed ends")
	assert_gt(_rd().sparks(), 0, "still dripping")
	_ticks(1)
	assert_false(_rd().acts().has(cross), "and gone with it")


# --- R4 ------------------------------------------------------------------------


func test_r4_fan_of_knives() -> void:
	var rogue: CharacterSprite = _world.character(_rogue)
	var target: CharacterSprite = _world.character(_foe_id(0))
	var toward: float = _toward_foes()
	_hold_these([])
	_tell_now(
		[
			_from_rogue(SimEvent.Kind.ABILITY_USED, FAN),
			_from_rogue(SimEvent.Kind.HIT, &"", -2, 5),
			_from_rogue(SimEvent.Kind.HIT, &"", _foe_id(1), 5),
		]
	)
	var fan: ClassDrawer.Act = _the(&"fan")
	var floor_act: ClassDrawer.Act = _the(&"floor")
	if fan == null or floor_act == null:
		return
	var knives: RogueKnives.Fan = _shape_kept(fan) as RogueKnives.Fan
	assert_eq(knives.from.size(), 6, "five knives, and one for the second struck")
	var in_target: int = 0
	var in_floor: int = 0
	var in_second: int = 0
	for i: int in knives.from.size():
		assert_almost_eq(knives.from[i].x, rogue.position.x, 10.0, "knife %d leaves the Rogue" % i)
		in_floor += 1 if knives.into[i] == -1 else 0
		in_target += 1 if knives.into[i] == _foe_id(0) else 0
		in_second += 1 if knives.into[i] == _foe_id(1) else 0
	assert_eq(in_target, 3, "three end in the target")
	assert_eq(in_floor, 2, "two in the floor")
	assert_eq(in_second, 1, "a second enemy struck within the radius takes one")
	_wait_for(0.05)
	var flying: Dictionary[Vector2i, Color] = await _recorded()
	var path: Rect2i = _span(rogue.position.x, target.position.x, _ground(), 40, 4)
	assert_gt(_tally(flying, path, Color.WHITE), 1, "short hot streaks in the air")
	_wait_for(0.35)
	var stuck: Dictionary[Vector2i, Color] = await _recorded()
	assert_gte(_tally(stuck, _about(_foe_id(0)), _red().hot), 3, "three hot edges in the target")
	assert_gt(_tally(stuck, _about(_foe_id(0)), _red().dim), 3, "with dim hilts")
	var floored: RogueKnives.Floor = _shape_kept(floor_act) as RogueKnives.Floor
	assert_eq(floor_act.at.y, _ground(), "on the room's floor")
	for x: float in floored.x:
		assert_gt((target.position.x - x) * toward, 0.0, "short of the target")
		assert_gt((x - rogue.position.x) * toward, 0.0, "past the Rogue")
		assert_gt(_tally(stuck, Rect2i(roundi(x) - 4, roundi(_ground()) - 8, 8, 8)), 2, "stuck")
	_wait_for(1.1)
	var late: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(late, _about(_foe_id(0)), _red().dim), 3, "still in it at 1.5 s")
	_wait_for(0.4)
	var after: Dictionary[Vector2i, Color] = await _recorded()
	assert_eq(_tally(after, _about(_foe_id(0)), _red().dim), 0, "gone after 1.5 s")
	assert_true(_rd().acts().has(floor_act), "the floor's knives stay")
	_wait_for(0.4)
	assert_false(_rd().acts().has(floor_act), "for 2 s")
	_use_on(FAN, _foe_id(1))
	_wait_for(0.4)
	_fell(_foe_id(1))
	_wait_for(0.05)
	var dead: Dictionary[Vector2i, Color] = await _recorded()
	assert_eq(_tally(dead, _about(_foe_id(1), 8), _red().dim), 0, "they go with a target that dies")


# --- R5 ------------------------------------------------------------------------


func test_r5_knives_augments() -> void:
	_hold_these([&"more_knives"])
	_use_on(FAN)
	_ticks(_ticks_of(0.4))
	var fan: ClassDrawer.Act = _the(&"fan")
	var floor_act: ClassDrawer.Act = _the(&"floor")
	if fan == null or floor_act == null:
		return
	_land_now(FAN, &"more_knives")
	var fans: Array[ClassDrawer.Act] = _showing(&"fan")
	assert_eq(fans.size(), 2, "More Knives: a second fan at its landing")
	if fans.size() == 2:
		var second: RogueKnives.Fan = _shape_kept(fans[1]) as RogueKnives.Fan
		assert_eq(second.from.size(), 5, "five more knives")
	var floored: RogueKnives.Floor = _shape_kept(floor_act) as RogueKnives.Floor
	assert_eq(floored.x.size(), 4, "two more of them in the floor")
	_rd().clear()
	_hold_these([&"more_knives", &"knives_in_the_floor"])
	_use_on(FAN)
	floor_act = _the(&"floor")
	if floor_act == null:
		return
	var patch: AbilityEffect = Content.ability(FAN).augments[3].adds[0]
	var every: int = _ticks_of(patch.every)
	var last: int = _sim.tick + _ticks_of(patch.delay) + (patch.repeats - 1) * every
	assert_eq(floor_act.end_tick, last + RogueLook.PAST_LAST, "Knives in the Floor: the patch's")
	floored = _shape_kept(floor_act) as RogueKnives.Floor
	_wait_for(0.5)
	var low := Rect2i(roundi(floor_act.at.x) - 40, roundi(_ground()) - 16, 80, 16)
	var quiet: Dictionary[Vector2i, Color] = await _recorded()
	_tell_now(_landing_and_blow(FAN, &"knives_in_the_floor", _foe_x(0)))
	var flash: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_bright(flash, low), _bright(quiet, low) + 6, "hot at a landing, a cut rising")
	_ticks(last - _sim.tick)
	_wait_for(1.0)
	assert_true(_rd().acts().has(floor_act), "the knives stay past their 2 s")
	var still: Dictionary[Vector2i, Color] = await _recorded()
	_tell_now(_landing_and_blow(FAN, &"knives_in_the_floor", _foe_x(0)))
	var last_flash: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_bright(last_flash, low), _bright(still, low) + 6, "hot at its last landing too")
	_ticks(RogueLook.PAST_LAST + 1)
	assert_false(_rd().acts().has(floor_act), "and gone with the patch")


# --- R6 ------------------------------------------------------------------------


func test_r6_shadowstep() -> void:
	var rogue: CharacterSprite = _world.character(_rogue)
	var target: CharacterSprite = _world.character(_foe_id(0))
	var toward: float = _toward_foes()
	var place: Vector2 = rogue.position
	_hold_these([])
	_use_on(STEP_ID)
	var step: ClassDrawer.Act = _the(&"step")
	if step == null:
		return
	var smoke: RogueStep.Smoke = _shape_kept(step) as RogueStep.Smoke
	_wait_for(0.05)
	var puffing: Dictionary[Vector2i, Color] = await _recorded()
	var round_rogue := Rect2i(roundi(place.x) - 10, roundi(_ground()) - 40, 20, 38)
	assert_gt(_tally(puffing, round_rogue), 12, "smoke at the Rogue")
	assert_gt((smoke.streak_to - target.position.x) * toward, 0.0, "the streak ends behind it")
	assert_lt(absf(smoke.streak_to - target.position.x), 20.0, "just behind")
	_wait_for(0.07)
	var running: Dictionary[Vector2i, Color] = await _recorded()
	var line: Rect2i = _span(place.x, smoke.streak_to, _ground(), 1, 4)
	assert_gt(_tally(running, line), line.size.x * 0.6, "a red streak along the floor")
	var there := Rect2i(roundi(smoke.streak_to) - 10, roundi(_ground()) - 40, 20, 38)
	assert_gt(
		_tally(running, there, _red().colour) + _tally(running, there, _red().dim), 4, "smoke"
	)
	_wait_for(0.4)
	var sparks: int = _rd().sparks()
	_land_now(STEP_ID, &"")
	var stab: ClassDrawer.Act = _the(&"stab")
	if stab == null:
		return
	assert_gt(_rd().sparks(), sparks + 4, "drops spray at the stab")
	var stabbed: Dictionary[Vector2i, Color] = await _recorded()
	var middle: Vector2 = _rd().middle_of(_foe_id(0))
	var behind := Rect2i(
		roundi(middle.x + toward * 3.0) - (0 if toward > 0 else 9), roundi(middle.y) - 6, 9, 8
	)
	var before := Rect2i(
		roundi(middle.x - toward * 12.0) - (0 if toward > 0 else 9), roundi(middle.y) - 6, 9, 8
	)
	assert_gt(_bright(stabbed, behind), 3, "a hot line into the target from behind")
	assert_eq(_bright(stabbed, before), 0, "not from the Rogue's side")
	assert_almost_eq(rogue.position.x, place.x, 2.0, "the Rogue's sprite where it was")
	assert_true(rogue.visible, "and visible")


# --- R7 ------------------------------------------------------------------------


func test_r7_shadowsteps_augments() -> void:
	_hold_these([&"cull"])
	_use_on(STEP_ID)
	_land_now(STEP_ID, &"")
	_land_now(STEP_ID, &"cull")
	var stab: ClassDrawer.Act = _the(&"stab")
	if stab == null:
		return
	var lines: RogueStep.Stab = _shape_kept(stab) as RogueStep.Stab
	assert_gte(lines.culled, 0.0, "Cull: a second line")
	_wait_for(0.1)
	var hot: Dictionary[Vector2i, Color] = await _recorded()
	assert_eq(_tally(hot, _about(_foe_id(0), 20), Color.WHITE), 0, "hot, its target standing")
	_rd().clear()
	_hold_these([&"cull"])
	_use_on(STEP_ID, _foe_id(1))
	_land_now(STEP_ID, &"", _foe_id(1))
	_sim.expedition.battle.combatant(_foe_id(1)).health = 0
	var culled: Array[SimEvent] = _landing_and_blow(STEP_ID, &"cull", _foe_x(1), _foe_id(1))
	culled.append(SimEvent.new(SimEvent.Kind.DIED, _sim.tick, _foe_id(1), -1))
	_tell_now(culled)
	_wait_for(0.1)
	var white: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(white, _about(_foe_id(1), 20), Color.WHITE), 8, "white when its target died")
	_rd().clear()
	_hold_these([&"throat_cut", &"twist_the_knife"])
	_use_on(STEP_ID)
	_land_now(STEP_ID, &"")
	var level: Vector2 = await _stab_span()
	_wait_for(0.5)
	_land_now(STEP_ID, &"twist_the_knife")
	_wait_for(0.1)
	var turned: Vector2 = await _stab_span()
	assert_gt(level.x, level.y, "the stab's line lies along the target")
	assert_gt(turned.y, turned.x, "Twist the Knife: turned a quarter at its landing")
	_rd().clear()
	_hold_these([&"slip_away", &"smoke_bomb"])
	_use_on(STEP_ID)
	var trail: ClassDrawer.Act = _the(&"trail")
	var dodge: float = Content.ability(STEP_ID).augments[0].adds[0].seconds
	if trail != null:
		assert_eq(trail.end_tick, _sim.tick + _ticks_of(dodge), "Slip Away: for the dodge's ticks")
	_land_now(STEP_ID, &"smoke_bomb")
	var haze: ClassDrawer.Act = _the(&"haze")
	if haze == null:
		return
	assert_almost_eq(haze.reach, 2.0 * World.TILE, 0.01, "Smoke Bomb: across its radius")
	_wait_for(0.3)
	var hanging: Dictionary[Vector2i, Color] = await _recorded()
	var x: int = roundi(haze.at.x)
	var left := Rect2i(
		x - roundi(haze.reach) - 4, roundi(_ground()) - 12, roundi(haze.reach) - 8, 12
	)
	var right := Rect2i(x + 12, roundi(_ground()) - 12, roundi(haze.reach) - 8, 12)
	assert_gt(_tally(hanging, left), 4, "smoke low on one side")
	assert_gt(_tally(hanging, right), 4, "and the other")
	var rogue: CharacterSprite = _world.character(_rogue)
	var off := Rect2i(roundi(rogue.position.x) - 14, roundi(rogue.position.y) - 30, 28, 28)
	assert_gt(_tally(hanging, off), 3, "smoke trails off the Rogue")
	_wait_for(1.0)
	assert_true(_rd().acts().has(haze), "the smoke hangs")
	_wait_for(0.25)
	assert_false(_rd().acts().has(haze), "for 1.5 s")
	if trail == null:
		return
	_ticks(trail.end_tick - _sim.tick - 1)
	assert_true(_rd().acts().has(trail), "the trail lasts the dodge")
	_ticks(1)
	assert_false(_rd().acts().has(trail), "and goes with it")


## How far across and down the stab's bright pixels spread.
func _stab_span() -> Vector2:
	var drawn: Dictionary[Vector2i, Color] = await _recorded()
	var box: Rect2i = _about(_foe_id(0), 20)
	var low := Vector2i(1 << 20, 1 << 20)
	var high := Vector2i(-(1 << 20), -(1 << 20))
	for place: Vector2i in drawn:
		var colour: Color = drawn[place]
		if box.has_point(place) and (colour == _red().hot or colour == Color.WHITE):
			low = Vector2i(mini(low.x, place.x), mini(low.y, place.y))
			high = Vector2i(maxi(high.x, place.x), maxi(high.y, place.y))
	return Vector2(high - low)


# --- R8 ------------------------------------------------------------------------


func test_r8_red_thread() -> void:
	var rogue: CharacterSprite = _world.character(_rogue)
	var target: CharacterSprite = _world.character(_foe_id(0))
	_hold_these([])
	_use_on(THREAD)
	var thread: ClassDrawer.Act = _the(&"thread")
	if thread == null:
		return
	assert_almost_eq(thread.from.x, rogue.position.x, 10.0, "from the Rogue's hand")
	assert_eq(thread.at, _rd().middle_of(_foe_id(0)), "to the target")
	_wait_for(0.3)
	var hooked: Dictionary[Vector2i, Color] = await _recorded()
	var between: Rect2i = _span(rogue.position.x, target.position.x, _ground(), 40, 8)
	assert_gt(_tally(hooked, between, _red().colour), 8, "a line between them")
	assert_gt(_rd().sparks(), 0, "drops fall from along it")
	var ends: Vector2 = Vector2(thread.from.x, thread.at.x)
	target.position.x += 6.0
	rogue.position.x -= 3.0
	_wait_for(0.02)
	assert_almost_eq(thread.at.x - ends.y, 6.0, 1.5, "its end follows the target")
	assert_almost_eq(thread.from.x - ends.x, -3.0, 1.5, "and the Rogue")
	_wait_for(0.5)
	assert_true(_rd().acts().has(thread), "it stays to the tearing out")
	_ticks(_ticks_of(1.5))
	_land_now(THREAD, &"")
	var torn: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_tally(torn, between, Color.WHITE), 8, "taut and white at the landing")
	_wait_for(0.1)
	assert_true(_rd().acts().has(thread), "whipping back")
	_wait_for(0.17)
	assert_false(_rd().acts().has(thread), "and gone within 0.2 s")
	_use_on(THREAD, _foe_id(1))
	assert_eq(_showing(&"thread").size(), 1, "a thread to the second")
	_fell(_foe_id(1))
	_wait_for(0.05)
	assert_eq(_showing(&"thread").size(), 0, "it ends when the target dies")


# --- R9 ------------------------------------------------------------------------


func test_r9_threads_augments() -> void:
	var rogue: CharacterSprite = _world.character(_rogue)
	var target: CharacterSprite = _world.character(_foe_id(0))
	var between: Rect2i = _span(rogue.position.x, target.position.x, _ground(), 40, 8)
	_hold_these([&"barbed"])
	_use_on(THREAD)
	for i: int in 3:
		_wait_for(0.3)
		var quiet: Dictionary[Vector2i, Color] = await _recorded()
		_land_now(THREAD, &"barbed")
		var barbs: Dictionary[Vector2i, Color] = await _recorded()
		assert_gt(_bright(barbs, between), _bright(quiet, between) + 5, "Barbed: hot at %d" % i)
	_rd().clear()
	_hold_these([&"barbed", &"rip"])
	_use_on(THREAD)
	var thread: ClassDrawer.Act = _the(&"thread")
	if thread == null:
		return
	_ticks(_ticks_of(1.5))
	_land_now(THREAD, &"")
	_wait_for(0.3)
	assert_true(_rd().acts().has(thread), "kept for its Rip")
	_ticks(_ticks_of(0.3))
	_wait_for(1.0)  # the drops of the tearing out are gone
	var sparks: int = _rd().sparks()
	_land_now(THREAD, &"rip")
	assert_gt(_rd().sparks(), sparks + 3, "Rip: a second spray at its landing")
	var tug: Dictionary[Vector2i, Color] = await _recorded()
	assert_gt(_bright(tug, _about(_foe_id(0), 14)), 4, "and a tug")
	_rd().clear()
	await _check_tangle()
	_rd().clear()
	_hold_these([&"longer_thread"])
	_use_on(THREAD)
	_ticks(_ticks_of(1.5))
	_land_now(THREAD, &"")
	_land_now(THREAD, &"longer_thread")
	var bleed: ClassDrawer.Act = _the(&"bleed")
	if bleed == null:
		return
	var seconds: float = Content.ability(THREAD).augments[0].adds[0].seconds
	assert_eq(bleed.end_tick, _sim.tick + _ticks_of(seconds), "Longer Thread: the bleed's ticks")
	_ticks(bleed.end_tick - _sim.tick - 1)
	var drops: Dictionary[Vector2i, Color] = await _recorded()
	var under := Rect2i(roundi(target.position.x) - 8, roundi(_ground()) - 30, 16, 30)
	assert_gt(_tally(drops, under), 0, "drops at the target to the end")
	_ticks(1)
	assert_false(_rd().acts().has(bleed), "then no more")


## Tangle: a thin thread from the target to another enemy it reached, none to one out of reach.
func _check_tangle() -> void:
	var battle: Battle = _sim.expedition.battle
	var near: Combatant = battle.combatant(_foe_id(1))
	var aimed: Combatant = battle.combatant(_foe_id(0))
	for far: float in [1.0, 5.0]:
		near.x = aimed.x + far
		_hold_these([&"snare", &"tangle"])
		var slowed: SimEvent = _from_rogue(SimEvent.Kind.STATUS_BEGAN, THREAD, _foe_id(1))
		slowed.status = AbilityEffect.Status.SLOWED
		var own: SimEvent = _from_rogue(SimEvent.Kind.STATUS_BEGAN, THREAD)
		own.status = AbilityEffect.Status.SLOWED
		_tell_now([_from_rogue(SimEvent.Kind.ABILITY_USED, THREAD), own, slowed])
		var thread: ClassDrawer.Act = _the(&"thread")
		if thread == null:
			return
		var tangle: RogueThread.Hooked = _shape_kept(thread) as RogueThread.Hooked
		if far < 1.5:
			assert_eq(tangle.tangled, PackedInt32Array([_foe_id(1)]), "Tangle: a thread to it")
			var drawn: Dictionary[Vector2i, Color] = await _recorded()
			var a: Vector2 = _rd().middle_of(_foe_id(0))
			var b: Vector2 = _rd().middle_of(_foe_id(1))
			var spot: Vector2 = a.lerp(b, 0.5)
			var at := Rect2i(roundi(spot.x) - 2, roundi(spot.y) - 2, 5, 5)
			assert_gt(_tally(drawn, at, _red().dim), 0, "drawn between them")
		else:
			assert_eq(tangle.tangled.size(), 0, "none to one out of reach")
		_rd().clear()


# --- R10 -----------------------------------------------------------------------


func test_r10_nothing_for_no_one_and_ended_with_the_fight() -> void:
	var augments: Array[StringName] = []
	for ability: StringName in FOUR:
		for each: AugmentDef in Content.ability(ability).augments:
			augments.append(each.id)
	_hold_these(augments)
	_use_on(FANGS)
	_use_on(FAN)
	_use_on(STEP_ID)
	_use_on(THREAD)
	var cuts: RogueFangs.Cuts = _shape_kept(_the(&"cross")) as RogueFangs.Cuts
	var knives: RogueKnives.Fan = _shape_kept(_the(&"fan")) as RogueKnives.Fan
	var hooked: RogueThread.Hooked = _shape_kept(_the(&"thread")) as RogueThread.Hooked
	var floored: RogueKnives.Floor = _shape_kept(_the(&"floor")) as RogueKnives.Floor
	var acts: int = _rd().acts().size()
	var cut_count: int = cuts.cuts.size()
	_tell_now(
		[
			_rogue_landing(FANGS, &"third_fang"),
			_rogue_landing(FANGS, &"flurry"),
			_rogue_landing(FAN, &"more_knives"),
			_rogue_landing(FAN, &"knives_in_the_floor"),
			_rogue_landing(STEP_ID, &""),
			_rogue_landing(STEP_ID, &"smoke_bomb"),
			_rogue_landing(THREAD, &""),
			_rogue_landing(THREAD, &"barbed"),
		]
	)
	assert_eq(_rd().acts().size(), acts, "landings that reach no one begin nothing")
	assert_eq(cuts.cuts.size(), cut_count, "cut nothing")
	assert_eq(knives.from.size(), 5, "throw nothing")
	assert_eq(floored.flared, -INF, "flash no knife")
	assert_eq(hooked.torn, -1.0, "tear nothing out")
	assert_eq(hooked.barbed, -INF, "nor flash a barb")
	var other: SimEvent = _from_rogue(SimEvent.Kind.STATUS_BEGAN, FANGS, -2, 5)
	_tell_now(
		[
			_rogue_landing(THREAD, &""),
			_from_rogue(SimEvent.Kind.ABILITY_USED, FANGS),
			_from_rogue(SimEvent.Kind.HIT, &"", -2, 5),
			_rogue_landing(THREAD, &"barbed"),
			other,
		]
	)
	assert_eq(hooked.torn, -1.0, "a blow after another use is not the landing's")
	assert_eq(hooked.barbed, -INF, "nor another ability's status")
	_rd().clear()
	_hold_these(augments)
	_use_on(FANGS)
	_use_on(FAN)
	_use_on(STEP_ID)
	_use_on(THREAD)
	_land_now(STEP_ID, &"smoke_bomb")
	_wait_for(0.05)
	var cross: ClassDrawer.Act = _the(&"cross")
	var fan: ClassDrawer.Act = _the(&"fan")
	var step: ClassDrawer.Act = _the(&"step")
	_tell_now([SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick, -1, -1, 0, true)])
	for look: StringName in [&"thread", &"floor", &"haze", &"trail"]:
		assert_eq(_showing(look).size(), 0, "%s ends with the fight" % look)
	assert_true(_rd().acts().has(fan), "a knife in the air plays out")
	assert_true(_rd().acts().has(cross), "a cut begun plays out")
	assert_true(_rd().acts().has(step), "a streak begun plays out")
	_wait_for(3.0)
	assert_eq(_rd().acts().size(), 0, "then all is gone")
	_rd().clear()
	_the_tearing_out_drawn()


## A real fight that ends on a later landing (Red Thread's tearing out killing the last monster):
## the landing is heard after the fight is over, and still drawn.
func _the_tearing_out_drawn() -> void:
	var battle: Battle = _sim.expedition.battle
	var fighter: Combatant = battle.combatant(_rogue)
	for hero: Combatant in battle.heroes:
		if hero.id != _rogue:
			hero.abilities = []
	for other: StringName in FOUR:
		fighter.action_ready_tick[other] = battle.tick + (0 if other == THREAD else 100_000)
	var used: Array[int] = []
	var watch: Callable = func(event: SimEvent) -> void:
		if event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == THREAD:
			used.append(event.tick)
	_world.sim_event.connect(watch)
	for i: int in WATCH_TICKS:
		if not used.is_empty():
			break
		_frame(1)
	assert_false(used.is_empty(), "the Rogue throws its thread in the fight")
	if used.is_empty():
		_world.sim_event.disconnect(watch)
		return
	var tear: int = used[0] + _ticks_of(Content.ability(THREAD).effects[1].delay)
	var thread: ClassDrawer.Act = _the(&"thread")
	while _sim.tick < tear - 1:
		_frame(1)
	for monster: Combatant in battle.monsters:
		monster.health = 1 if thread != null and monster.id == thread.target else 0
	var ended: Array[bool] = [false]
	var end_watch: Callable = func(event: SimEvent) -> void:
		ended[0] = ended[0] or event.kind == SimEvent.Kind.ENCOUNTER_ENDED
	_world.sim_event.connect(end_watch)
	_frame(1)
	_world.sim_event.disconnect(watch)
	_world.sim_event.disconnect(end_watch)
	assert_true(ended[0], "the tearing out ends the fight")
	assert_null(_sim.expedition.battle, "the fight is over as its last landing is heard")
	if thread == null:
		return
	assert_true(_rd().acts().has(thread), "the thread is still drawn")
	var hooked: RogueThread.Hooked = _shape_kept(thread) as RogueThread.Hooked
	if hooked != null:
		assert_gte(hooked.torn, 0.0, "torn out, the landing that ended the fight")
