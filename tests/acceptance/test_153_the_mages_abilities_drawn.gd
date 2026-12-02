extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/153-the-mages-abilities-drawn/spec.md, one per requirement (R11
## is the lane's measurement, R12 Zak's reading of the pages).
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation whose Mage
## holds the nodes the test names, steps it into a real fight of five monsters that cannot fall
## (two of them within 1.5 tiles of the first, two beyond), quiets the other heroes' abilities,
## and lets the Mage use one of its four abilities in that fight. It plays on six frames a tick,
## so each landing comes at the tick the data gives it and the drawer's acts age by the
## simulation's seconds, and reads the drawer's acts, sparks and recorded pixels. Only R10's
## landing that reaches no one is told by hand: a real fight never lands one beside such a blow.

const SEED: int = 153
const FIGHT_LIMIT: int = 20_000
const MAGE: StringName = &"mage"
const LANCE: StringName = &"star_lance"
const COMET: StringName = &"comet_fall"
const DARTS: StringName = &"orbit_darts"
const RIFT: StringName = &"eventide_rift"
const FOUR: Array[StringName] = [LANCE, COMET, DARTS, RIFT]
## Ticks a use is watched for in R1: its later landings are all in by then.
const WATCH_TICKS: int = 60
## Frames a tick, at 60 frames a second.
const FRAMES_A_TICK: int = 6

var _mage: int = -1
## Every event the world told since the fight was built.
var _heard: Array[SimEvent] = []

# --- Helpers -------------------------------------------------------------------


## A real fight of five monsters that cannot fall, the Mage holding its four abilities and
## [param augments] (augment ids of any of the four); every other hero's abilities quieted.
func _battle_with(augments: Array[StringName]) -> void:
	_sim = Simulation.new(SEED)
	var hero: Hero = _sim.party.heroes[MAGE_PLACE]
	_mage = hero.id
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
		if fighter.id != _mage:
			fighter.abilities = []
	_frame(0)
	_frame(1)
	_hush()
	for i: int in 40:  # a use already winding up comes and goes
		_frame(1)
	_md().clear()
	_heard.clear()
	if not _world.sim_event.is_connected(_overhear):
		_world.sim_event.connect(_overhear)


func _overhear(event: SimEvent) -> void:
	_heard.append(event)


func _md() -> MageDrawer:
	return _world.class_drawers.drawer(MAGE) as MageDrawer


func _starlight() -> DeepglowTone:
	return Deepglow.of_class(MAGE)


## The Mage uses none of its four abilities from now on.
func _hush() -> void:
	var fighter: Combatant = _sim.expedition.battle.combatant(_mage)
	for id: StringName in FOUR:
		fighter.action_ready_tick[id] = _sim.expedition.battle.tick + 100_000


## One tick, as the game shows it: six frames.
func _step_tick() -> void:
	_frame(1)
	for i: int in FRAMES_A_TICK - 1:
		_frame(0)


## Plays on to tick [param tick].
func _play_to(tick: int) -> void:
	while _sim.tick < tick:
		_step_tick()


## Shows frames for [param seconds], no tick stepped.
func _hold_for(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


## The Mage uses [param ability] in the fight: played on until its ABILITY_USED is heard (the
## frame of that tick). Returns that event, or null.
func _cast(ability: StringName) -> SimEvent:
	var fighter: Combatant = _sim.expedition.battle.combatant(_mage)
	_hush()
	fighter.action_ready_tick[ability] = _sim.expedition.battle.tick
	var from: int = _heard.size()
	for i: int in 200:
		_frame(1)
		for k: int in range(from, _heard.size()):
			var event: SimEvent = _heard[k]
			if event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == ability:
				_hush()
				return event
		for f: int in FRAMES_A_TICK - 1:
			_frame(0)
	assert_true(false, "the Mage used %s" % ability)
	return null


## The tick of [param ability]'s wind-up beginning, as heard.
func _started_tick(ability: StringName) -> int:
	for event: SimEvent in _heard:
		if event.kind == SimEvent.Kind.ABILITY_STARTED and event.ability_id == ability:
			return event.tick
	return -1


## The fighters the Mage struck at tick [param tick], in the order told.
func _mage_hits(tick: int) -> Array[int]:
	var found: Array[int] = []
	for event: SimEvent in _heard:
		var blow: bool = event.kind == SimEvent.Kind.HIT and event.source_id == _mage
		if blow and event.tick == tick and not found.has(event.target_id):
			found.append(event.target_id)
	return found


func _foe_ids() -> Array[int]:
	var found: Array[int] = []
	for monster: Combatant in _sim.expedition.battle.monsters:
		found.append(monster.id)
	return found


## The tick a landing of [param effect] (k counting from 0) is due on, used at [param used].
static func _tick_of(effect: AbilityEffect, used: int, k: int = 0) -> int:
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return used + Combatant.seconds_to_ticks(effect.delay) + k * every


## The first effect [param augment] adds to [param ability] (&"": its own first that comes
## later).
static func _added_effect(ability: StringName, augment: StringName) -> AbilityEffect:
	var def: AbilityDef = Content.ability(ability)
	if augment == &"":
		for each: AbilityEffect in def.effects:
			if each.comes_later():
				return each
		return null
	for each: AugmentDef in def.augments:
		if each.id == augment:
			return each.adds[0]
	return null


## The drawer draws once more and is read: every pixel it put, by place.
func _snap() -> Dictionary[Vector2i, Color]:
	var drawer: MageDrawer = _md()
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


## How many pixels of [param drawn] lie in [param box], of one of [param colours] (any, when
## none is given).
static func _lit(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color] = []
) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		if box.has_point(place) and (colours.is_empty() or colours.has(drawn[place])):
			found += 1
	return found


## How far from [param x] the farthest pixel of [param drawn] on row [param y] (or within
## [param rows] of it) lies, of one of [param colours], each way: Vector2i(left, right).
static func _row_extent(
	drawn: Dictionary[Vector2i, Color], x: int, y: int, colours: Array[Color], rows: int = 0
) -> Vector2i:
	var reach := Vector2i.ZERO
	for place: Vector2i in drawn:
		if absi(place.y - y) <= rows and colours.has(drawn[place]):
			if place.x < x:
				reach.x = maxi(reach.x, x - place.x)
			else:
				reach.y = maxi(reach.y, place.x - x)
	return reach


## The acts of [param look] the Mage's drawer shows.
func _acts_of(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _md().acts():
		if act.look == look:
			found.append(act)
	return found


## The one act of [param look] showing, or null (and a failed assert) for none or more.
func _sole(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _acts_of(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


func _mid(id: int) -> Vector2i:
	var middle: Vector2 = _md().middle_of(id)
	return Vector2i(roundi(middle.x), roundi(middle.y))


func _floor_row() -> int:
	return roundi(WorldPlaces.fight_line(_sim.expedition))


## Every monster falls now: the fight ends on the next tick, as the battle finds them gone.
func _fell_all() -> void:
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 0


# --- R1 ------------------------------------------------------------------------


func test_r1_the_drawer_takes_all_four() -> void:
	var augments: Array[StringName] = []
	for ability: StringName in FOUR:
		for each: AugmentDef in Content.ability(ability).augments:
			augments.append(each.id)
	_battle_with(augments)
	assert_eq(_md().abilities(), FOUR, "the Mage's drawer takes its four")
	for id: StringName in FOUR:
		assert_true(_world.class_drawers.takes(id), "%s is taken" % id)
	var spells: SpellEffects = _fx.spell_effects
	var rings: AbilityEffects = _fx.ability_effects
	for id: StringName in FOUR:
		var drawn: int = _md().drawn(id)
		var particles: int = 0
		var ringed: int = 0
		var heavy: int = 0
		var marked: int = 0
		var bursts: int = 0
		var used: SimEvent = _cast(id)
		if used == null:
			continue
		for i: int in WATCH_TICKS:
			_step_tick()
			particles += spells.live()
			ringed += rings.rings().size()
			for particle: FxParticle in rings.all_particles():
				heavy += 1 if particle.kind == &"heavy" else 0
			for node: Node2D in _world.fx.nodes(LaterEffects.BUDGET):
				var flash: bool = node is FxParticle and (node as FxParticle).kind == &"later_flash"
				bursts += 1 if node is FxRing or flash else 0
			for mark: LaterEffects.Mark in _world.later_effects.shown():
				marked += 1 if mark.ability_id == id else 0
		assert_gt(_md().drawn(id), drawn, "%s: the drawer drew it" % id)
		assert_lte(_md().drawn(id) - drawn, 4, "%s: a full-tree use begins at most 4 acts" % id)
		assert_eq(particles, 0, "%s: no spell particle" % id)
		assert_eq(ringed, 0, "%s: no use ring" % id)
		assert_eq(heavy, 0, "%s: no heavy particle" % id)
		assert_eq(marked, 0, "%s: no plain mark" % id)
		assert_eq(bursts, 0, "%s: no plain burst" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_star_lance() -> void:
	_battle_with([])
	var fighter: Combatant = _sim.expedition.battle.combatant(_mage)
	fighter.action_ready_tick[LANCE] = _sim.expedition.battle.tick
	while _started_tick(LANCE) < 0 and _sim.tick < 5000:
		_step_tick()
	var started: int = _started_tick(LANCE)
	var windup: int = Combatant.seconds_to_ticks(Content.ability(LANCE).windup)
	_play_to(started + windup - 1)
	var aim: ClassDrawer.Act = _sole(&"aim")
	if aim == null:
		return
	var target: int = aim.target
	var orb: Vector2 = MageDrawer.orb(_world.character(_mage).position, 1.0)
	var to: Vector2 = _md().middle_of(target)
	var winding: Dictionary[Vector2i, Color] = await _snap()
	var near_orb := Rect2i(roundi(orb.x) - 24, roundi(orb.y) - 24, 49, 49)
	var bright: Array[Color] = [Color.WHITE, _starlight().colour]
	assert_gt(_lit(winding, near_orb, bright), 4, "rays falling in to the orb")
	var dim: Array[Color] = [_starlight().dim]
	var path := Rect2i(roundi(orb.x) + 8, mini(roundi(orb.y), roundi(to.y)) - 1, 0, 0)
	path = path.expand(Vector2i(roundi(to.x) - 8, maxi(roundi(orb.y), roundi(to.y)) + 1))
	var dashes: int = _lit(winding, path, dim)
	assert_gt(dashes, 3, "a dim line marks the aim")
	assert_lt(dashes, path.size.x * 0.5, "dashed")
	_step_tick()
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
	var kept: MageLance.Lance = _md().shape_of(lance) as MageLance.Lance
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
	assert_gt(_beam_left(shot, path, kept), long * 0.8, "the beam, twinkles apart")
	assert_eq(_beam_left(gone, path, kept), 0, "the beam gone by 0.4 s")
	_hold_for(0.4)
	var late: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(showing, 0, "twinkles shine")
	assert_lt(_twinkling(kept, late), showing, "fewer a moment later")
	_hold_for(0.2)
	assert_false(_md().acts().has(lance), "all out within a second")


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


## How many of [param kept]'s twinkles [param drawn] shows.
static func _twinkling(kept: MageLance.Lance, drawn: Dictionary[Vector2i, Color]) -> int:
	var found: int = 0
	for spot: Vector2 in kept.twinkle_at:
		found += 1 if drawn.has(Vector2i(roundi(spot.x), roundi(spot.y))) else 0
	return found


# --- R3 ------------------------------------------------------------------------


func test_r3_lances_augments() -> void:
	_battle_with([&"piercing_light", &"twin_lance", &"third_star"])
	var used: SimEvent = _cast(LANCE)
	if used == null:
		return
	var lance: ClassDrawer.Act = _sole(&"lance")
	if lance == null:
		return
	var kept: MageLance.Lance = _md().shape_of(lance) as MageLance.Lance
	var struck: Array[int] = _mage_hits(used.tick)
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
		assert_gt(_lit(drawn, box, [Color.WHITE] as Array[Color]), 2, "flash drawn on %d" % id)
	for augment: StringName in [&"twin_lance", &"third_star"]:
		var due: int = _tick_of(_added_effect(LANCE, augment), used.tick)
		_play_to(due - 1)
		assert_eq(_acts_of(&"bolt").size(), 0, "%s: nothing before its landing" % augment)
		_step_tick()
		var bolt: ClassDrawer.Act = _sole(&"bolt")
		if bolt == null:
			continue
		assert_eq(bolt.target, used.target_id, "%s: a beam to the target" % augment)
		var beam: Dictionary[Vector2i, Color] = await _snap()
		var at: Vector2i = _mid(used.target_id)
		var row: Vector2i = _row_extent(beam, at.x, at.y, [Color.WHITE] as Array[Color])
		assert_gt(row.y, 4, "%s: a flash at its landing" % augment)
		var middle: Vector2 = bolt.from.lerp(bolt.at, 0.5)
		var mid := Rect2i(roundi(middle.x) - 3, roundi(middle.y) - 2, 7, 5)
		assert_gt(_lit(beam, mid), 2, "%s: a beam drawn" % augment)
	_battle_with([])
	used = _cast(LANCE)
	if used == null:
		return
	var bolts: int = 0
	for i: int in 15:
		_step_tick()
		bolts += _acts_of(&"bolt").size()
	assert_eq(bolts, 0, "with neither held, no later beam")


# --- R4 ------------------------------------------------------------------------


func test_r4_comet_fall() -> void:
	_battle_with([])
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
	var ring_colours: Array[Color] = [_starlight().dim, _starlight().colour]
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
	assert_gt(_lit(falling, sky, [Color.WHITE] as Array[Color]), 4, "a white head above")
	var kept: MageComet.Comets = _md().shape_of(comets) as MageComet.Comets
	_play_to(due - 1)
	assert_eq(kept.landed[0], -1.0, "not landed a tick early")
	_step_tick()
	assert_gte(kept.landed[0], 0.0, "landed at the landing's tick")
	assert_almost_eq(kept.landed[0], kept.due[0], 0.1, "as the fall ends on it")
	assert_almost_eq(kept.x[0], float(x), 2.0, "on the ring")
	_hold_for(0.1)
	var waved: Dictionary[Vector2i, Color] = await _snap()
	var wave: Vector2i = _row_extent(waved, x, floor_y - 1, [_starlight().hot] as Array[Color])
	assert_gt(mini(wave.x, wave.y), 12, "a wave runs along the floor")
	assert_gt(_md().sparks(), 6, "sparks fly")
	var crater: ClassDrawer.Act = _sole(&"crater")
	if crater == null:
		return
	assert_almost_eq(crater.life, 1.5, 0.05, "a crater for 1.5 s")
	_hold_for(1.3)
	var dimming: Dictionary[Vector2i, Color] = await _snap()
	var line := Rect2i(x - 20, floor_y - 1, 41, 1)
	assert_gt(_lit(dimming, line, [_starlight().dim] as Array[Color]), 2, "dim by the end")
	_hold_for(0.2)
	assert_false(_md().acts().has(crater), "and gone")


# --- R5 ------------------------------------------------------------------------


func test_r5_comets_augments() -> void:
	var all: Array[StringName] = [
		&"bigger_comets", &"craters", &"impact", &"fourth_comet", &"smoulder"
	]
	_battle_with(all)
	var used: SimEvent = _cast(COMET)
	if used == null:
		return
	var floor_y: int = _floor_row()
	var x: int = roundi(_world.character(used.target_id).position.x)
	_hold_for(0.05)
	var marked: Dictionary[Vector2i, Color] = await _snap()
	var across: int = 0
	for y: int in range(floor_y - 4, floor_y):
		var colours: Array[Color] = [_starlight().dim, _starlight().colour]
		across = maxi(across, _row_extent(marked, x, y, colours).y)
	var wider: float = (Content.ability(COMET).effects[0].radius + 1.0) * World.TILE
	assert_almost_eq(float(across), wider, 2.0, "Bigger Comets: the ring is wider")
	var comets: ClassDrawer.Act = _sole(&"comets")
	if comets == null:
		return
	var kept: MageComet.Comets = _md().shape_of(comets) as MageComet.Comets
	assert_eq(kept.due.size(), 2, "Fourth Comet: a second comet")
	var fourth: int = _tick_of(_added_effect(COMET, &"fourth_comet"), used.tick)
	_play_to(fourth - 1)
	assert_eq(kept.landed[1], -1.0, "falling, not landed")
	_step_tick()
	assert_gte(kept.landed[1], 0.0, "landed at its landing")
	var crater: ClassDrawer.Act = _sole(&"crater")
	if crater == null:
		return
	var holes: MageComet.Crater = _md().shape_of(crater) as MageComet.Crater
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
	assert_true(_md().acts().has(crater), "still there at Smoulder's landing")
	_hold_for(0.15)
	var flames: Dictionary[Vector2i, Color] = await _snap()
	var above := Rect2i(x - 60, floor_y - 14, 121, 12)
	assert_gt(_lit(flames, above, [_starlight().hot] as Array[Color]), 6, "Smoulder: flames")
	_hold_for(0.6)
	assert_false(_md().acts().has(crater), "and the crater goes after them")


# --- R6 ------------------------------------------------------------------------


func test_r6_orbit_darts() -> void:
	_battle_with([])
	var used: SimEvent = _cast(DARTS)
	if used == null:
		return
	var orbit: ClassDrawer.Act = _sole(&"orbit")
	if orbit == null:
		return
	var look: MageDarts = _md()._looks[DARTS] as MageDarts
	var kept: MageDarts.Orbit = _md().shape_of(orbit) as MageDarts.Orbit
	assert_eq(look.circling(orbit), 5, "five stars circle the Mage")
	var circling: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = MageDarts.ring_middle(_world.character(_mage).position, 1.0)
	var round_ring := Rect2i(roundi(middle.x) - 17, roundi(middle.y) - 10, 35, 21)
	assert_gte(_lit(circling, round_ring, [Color.WHITE] as Array[Color]), 5, "five stars drawn")
	assert_gt(_lit(circling, round_ring, [_starlight().dim] as Array[Color]), 8, "a faint ring")
	var darts: AbilityEffect = _added_effect(DARTS, &"")
	var target: Vector2i = _mid(used.target_id)
	var arms: Array[int] = []
	for k: int in darts.repeats:
		_play_to(_tick_of(darts, used.tick, k))
		assert_eq(look.circling(orbit), darts.repeats - k - 1, "one fewer after landing %d" % k)
		_hold_for(MageDarts.FLIGHT + 0.02)
		var head: Vector2 = look.dart_at(kept.from[k], orbit.at, orbit.facing, 1.0)
		assert_almost_eq(head.distance_to(Vector2(target)), 0.0, 1.0, "dart %d ends there" % k)
		assert_gte(_md().sparks(), MageDarts.SPARKS, "dart %d ends in a spark" % k)
		var flashing: Dictionary[Vector2i, Color] = await _snap()
		arms.append(_row_extent(flashing, target.x, target.y, [Color.WHITE] as Array[Color]).y)
	var last: int = arms[arms.size() - 1]
	for k: int in arms.size() - 1:
		assert_gt(last, arms[k], "the last landing's flash is the largest (%s)" % [arms])
	_hold_for(0.4)
	assert_false(_md().acts().has(orbit), "and then it is done")


# --- R7 ------------------------------------------------------------------------


func test_r7_darts_augments() -> void:
	var all: Array[StringName] = [
		&"seven_stars", &"scatter", &"guiding_star", &"supernova", &"star_ward"
	]
	_battle_with(all)
	var used: SimEvent = _cast(DARTS)
	if used == null:
		return
	var orbit: ClassDrawer.Act = _sole(&"orbit")
	var ward: ClassDrawer.Act = _sole(&"ward")
	if orbit == null or ward == null:
		return
	var look: MageDarts = _md()._looks[DARTS] as MageDarts
	var kept: MageDarts.Orbit = _md().shape_of(orbit) as MageDarts.Orbit
	assert_eq(look.circling(orbit), 7, "Seven Stars: seven circle")
	var shield: float = _added_effect(DARTS, &"star_ward").seconds
	assert_eq(ward.end_tick, used.tick + Combatant.seconds_to_ticks(shield), "for the shield")
	var warded: Dictionary[Vector2i, Color] = await _snap()
	var middle: Vector2 = _md().middle_of(_mage)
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
	var struck: Array[int] = _mage_hits(first)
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
		var colours: Array[Color] = [_starlight().dim, _starlight().colour]
		var out: int = _row_extent(opened, at.x, at.y, colours, 4).y
		assert_almost_eq(float(out), reach, 3.0, "a ring opened to it")
	_play_to(ward.end_tick - 1)
	assert_true(_md().acts().has(ward), "the ward stands as long as the shield")
	_play_to(ward.end_tick + 1)
	assert_false(_md().acts().has(ward), "and goes as it ends")


# --- R8 ------------------------------------------------------------------------


func test_r8_eventide_rift() -> void:
	_battle_with([])
	var used: SimEvent = _cast(RIFT)
	if used == null:
		return
	var target: CharacterSprite = _world.character(used.target_id)
	var stands: Vector2 = target.position
	var scale: Vector2 = target.scale
	var rift: ClassDrawer.Act = _sole(&"rift")
	if rift == null:
		return
	var look: MageRift = _md()._looks[RIFT] as MageRift
	var reach: float = Content.ability(RIFT).effects[1].radius * World.TILE
	var burst: int = _tick_of(_added_effect(RIFT, &""), used.tick)
	_play_to(used.tick + 5)
	var held: Dictionary[Vector2i, Color] = await _snap()
	_hold_for(0.05)
	var turned: Dictionary[Vector2i, Color] = await _snap()
	var at: Vector2i = _mid(used.target_id)
	var box := Rect2i(at.x - 30, at.y - 30, 61, 61)
	var outer: Array[Color] = [_starlight().colour]
	var inner: Array[Color] = [_starlight().hot]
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
	_play_to(burst - 1)
	assert_gt(look.ring_radius(rift, rift.age), 0.0, "they hold to just before the burst")
	assert_lt(look.ring_radius(rift, rift.age + 0.06), look.ring_radius(rift, rift.age), "closing")
	_step_tick()
	assert_eq(look.ring_radius(rift, rift.age), 0.0, "gone at the burst")
	var falling: PackedVector2Array = _md()._spark_at.duplicate()
	_hold_for(0.15)
	var crossed: Dictionary[Vector2i, Color] = await _snap()
	var wide: Vector2i = _row_extent(crossed, at.x, at.y, [Color.WHITE] as Array[Color])
	assert_almost_eq(float(wide.x), reach, 3.0, "a cross as wide as the radius, left")
	assert_almost_eq(float(wide.y), reach, 3.0, "and right")
	assert_gt(
		_lit(crossed, Rect2i(at.x - 1, at.y - 20, 3, 10), [Color.WHITE] as Array[Color]),
		2,
		"upright"
	)
	_hold_for(0.1)
	var after: Dictionary[Vector2i, Color] = await _snap()
	var thin: Vector2i = _row_extent(after, at.x, at.y, [Color.WHITE] as Array[Color])
	assert_eq(thin, Vector2i.ZERO, "gone 0.3 s after")
	assert_gte(falling.size(), MageRift.MOTES, "a dozen motes of dust, and sparks")
	assert_gt(_mean_y(_md()._spark_at), _mean_y(falling), "drifting down")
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
	_battle_with(all)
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
	var dim: Array[Color] = [_starlight().dim]
	var look: MageRift = _md()._looks[RIFT] as MageRift
	var outer: float = look.ring_radius(rift, rift.age)
	assert_almost_eq(outer, wider * MageRift.RING_SHARE, 1.0, "wider rings")
	var third: float = float(_row_extent(held, at.x, at.y, dim, 3).y)
	assert_almost_eq(third, outer * MageRift.OUTSIDE, 2.0, "a third, dim ring outside them")
	var kept: MageRift.Rift = _md().shape_of(rift) as MageRift.Rift
	var collapse: int = _tick_of(_added_effect(RIFT, &"collapse"), used.tick)
	_play_to(collapse)
	assert_eq(kept.cross_since.size(), 2, "Collapse: a second cross at its landing")
	if kept.cross_size.size() == 2:
		assert_lt(kept.cross_size[1], kept.cross_size[0], "smaller")
	var glow: ClassDrawer.Act = _sole(&"glow")
	var allies: Array[int] = []
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.is_alive():
			allies.append(hero.id)
	if glow != null:
		var risen: MageRift.Glow = _md().shape_of(glow) as MageRift.Glow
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
	assert_true(_md().acts().has(dust), "still drifting near its end")
	assert_gt(_md().sparks(), 3, "dust in the air")
	_play_to(last + 1)
	_hold_for(MageRift.DUST_AFTER + 0.1)
	assert_false(_md().acts().has(dust), "and done after its last")


# --- R10 -----------------------------------------------------------------------


func test_r10_nothing_for_no_one_and_ended_with_the_fight() -> void:
	_battle_with([&"craters"])
	var used: SimEvent = _cast(COMET)
	if used == null:
		return
	_hold_for(0.05)
	var foe: int = used.target_id
	var acts: int = _md().drawn(COMET)
	var x: float = _sim.expedition.battle.combatant(foe).x
	var shot := SimEvent.new(SimEvent.Kind.PROJECTILE_LAUNCHED, _sim.tick, _mage, foe, 0)
	var empty: SimEvent = _effect_landed(_sim, _mage, COMET, 0, x)
	empty.radius = 2.5
	var own_shot := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, _mage, foe, 5)
	_sim._events.append_array([shot, empty, own_shot])
	_frame(0)
	_frame(0)
	assert_eq(_md().drawn(COMET), acts, "a landing with only the Mage's own shot after it: none")
	_sim._events.append(_effect_landed(_sim, _mage, COMET, 0, x))
	_frame(0)
	_frame(0)
	assert_eq(_md().drawn(COMET), acts, "nor one with nothing after it")
	var beside: int = _foe_ids()[1] if _foe_ids()[0] == foe else _foe_ids()[0]
	var reached: SimEvent = _effect_landed(_sim, _mage, COMET, 0, x)
	var blow := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, _mage, beside, 5)
	_sim._events.append_array([reached, blow])
	_frame(0)
	assert_eq(_md().drawn(COMET), acts + 1, "while one a blow follows is drawn")
	_md().clear()
	_ended_on_a_landing()
	_waiting_ends(COMET, [&"bigger_comets", &"fourth_comet", &"craters"])
	_waiting_ends(RIFT, [])
	_waiting_ends(DARTS, [&"guiding_star", &"star_ward"])


## A real fight that ends on Comet Fall's landing, every monster falling to it: the landing is
## heard after the fight is over, and still drawn.
func _ended_on_a_landing() -> void:
	_battle_with([])
	var used: SimEvent = _cast(COMET)
	if used == null:
		return
	var due: int = _tick_of(_added_effect(COMET, &""), used.tick)
	_play_to(due - 1)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 1
	_step_tick()
	var ended: bool = false
	for event: SimEvent in _heard:
		ended = ended or event.kind == SimEvent.Kind.ENCOUNTER_ENDED
	assert_true(ended, "the landing ends the fight")
	assert_null(_sim.expedition.battle, "the fight is over as its landing is heard")
	assert_eq(_acts_of(&"crater").size(), 1, "the landing that ended it is drawn")


## The fight ends while [param ability]'s use (with [param augments]) waits on it: the rings,
## the crater's patch, the circling stars and the ward end; a comet in the air and a dart in the
## air play out.
func _waiting_ends(ability: StringName, augments: Array[StringName]) -> void:
	_battle_with(augments)
	var used: SimEvent = _cast(ability)
	if used == null:
		return
	match ability:
		COMET:
			var fourth: int = _tick_of(_added_effect(COMET, &"fourth_comet"), used.tick)
			_play_to(fourth - 2)  # the crater's patch laid, the fourth comet in the air
			var comets: ClassDrawer.Act = _sole(&"comets")
			_fell_all()
			_step_tick()
			assert_eq(_acts_of(&"crater").size(), 0, "the crater's patch ends with the fight")
			assert_true(_md().acts().has(comets), "a comet in the air plays out")
			_hold_for(0.4)
			assert_false(_md().acts().has(comets), "then lands no more")
		RIFT:
			_play_to(used.tick + 4)
			_fell_all()
			_step_tick()
			assert_eq(_acts_of(&"rift").size(), 0, "the rift's rings end with the fight")
		DARTS:
			var darts: AbilityEffect = _added_effect(DARTS, &"")
			_play_to(_tick_of(darts, used.tick, 1))
			var orbit: ClassDrawer.Act = _sole(&"orbit")
			_fell_all()
			_frame(1)
			var look: MageDarts = _md()._looks[DARTS] as MageDarts
			assert_eq(look.circling(orbit), 0, "the stars still circling end with the fight")
			assert_eq(_acts_of(&"ward").size(), 0, "as does Star Ward")
			assert_true(_md().acts().has(orbit), "a dart in the air plays out")
			_hold_for(0.6)
			assert_false(_md().acts().has(orbit), "and is gone")


## R6 and R10: a dart landing on the tick the Mage's wind-up ends (its shot leaving, no blow)
## or its shot lands on the same target (the shot's blow coming after it in the tick) is drawn;
## so is one that kills that target, ending the fight, so that the shot lands on no one.
func test_r10_a_landing_as_the_mages_shot_lands() -> void:
	_battle_with([])
	var fighter: Combatant = _sim.expedition.battle.combatant(_mage)
	fighter.windup_ticks = 3  # shots often under way, so that some meet a dart
	fighter.attack_interval_ticks = 2
	var darts: AbilityEffect = _added_effect(DARTS, &"")
	var met: Dictionary[StringName, int] = {&"leaves": 0, &"lands": 0}
	for attempt: int in 16:
		for i: int in attempt % 3:  # uses at different ticks of the Mage's swing
			_step_tick()
		var used: SimEvent = _cast(DARTS)
		if used == null:
			return
		var orbit: ClassDrawer.Act = _sole(&"orbit")
		if orbit == null:
			return
		var kept: MageDarts.Orbit = _md().shape_of(orbit) as MageDarts.Orbit
		for k: int in darts.repeats:
			var tick: int = _tick_of(darts, used.tick, k)
			_play_to(tick - 1)
			var meets: StringName = _shot_on(used.target_id, tick)
			var last: bool = meets == &"lands" and met[&"leaves"] > 0 and met[&"lands"] > 0
			if last:
				for monster: Combatant in _sim.expedition.battle.monsters:
					monster.health = 1 if monster.id == used.target_id else 0
					if monster.id != used.target_id:
						monster.state = Combatant.State.DEAD
			_step_tick()
			if meets != &"":
				met[meets] += 1
				assert_gte(kept.left[k], 0.0, "dart %d, as the shot %s, peels" % [k, meets])
			if last:
				assert_null(_sim.expedition.battle, "the dart ended the fight")
				assert_gte(kept.left[k], 0.0, "the landing that ended the fight is drawn")
				return
		_play_to(_tick_of(darts, used.tick, darts.repeats - 1) + 6)
	assert_true(false, "a dart met the Mage's shot leaving and landing (%s)" % [met])


## How the Mage's shot meets [param target] at [param tick], as heard so far: &"leaves" when its
## wind-up on it ends then, &"lands" when its shot lands on it then, &"" otherwise.
func _shot_on(target: int, tick: int) -> StringName:
	for i: int in range(_heard.size() - 1, -1, -1):
		var event: SimEvent = _heard[i]
		if event.source_id != _mage or event.target_id != target:
			continue
		if event.kind == SimEvent.Kind.PROJECTILE_LAUNCHED and event.tick + event.amount == tick:
			return &"lands"
		if event.kind == SimEvent.Kind.ATTACK_STARTED and event.tick + event.amount == tick:
			return &"leaves"
	return &""
