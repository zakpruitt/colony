extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/158-the-clerics-abilities-drawn/spec.md, one per requirement (R11
## is the lane's measurement, R12 Zak's reading of the pages).
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation whose Cleric
## holds the nodes the test names, steps it into a real fight of five monsters that cannot fall
## and barely hurt, quiets the other heroes' abilities, and lets the Cleric use one of its four
## abilities in that fight (an ally hurt first where a heal is wanted). It plays on six frames a
## tick, so each landing comes at the tick the data gives it and the drawer's acts age by the
## simulation's seconds, and reads the drawer's acts, sparks and recorded pixels. Only R10's
## landings that reach no one are told by hand: a real fight never lands one beside such a blow.

const SEED: int = 158
const FIGHT_LIMIT: int = 20_000
const CLERIC: StringName = &"cleric"
const JUDGMENT: StringName = &"judgment"
const MEND: StringName = &"mend"
const CONSECRATE: StringName = &"consecrate"
const SUNBURST: StringName = &"sunburst"
const FOUR: Array[StringName] = [JUDGMENT, MEND, CONSECRATE, SUNBURST]
## Ticks a use is watched for in R1: its later landings are all in by then.
const WATCH_TICKS: int = 85
## Frames a tick, at 60 frames a second.
const FRAMES_A_TICK: int = 6
## The share of its health the ally a Mend is wanted for is left with.
const HURT: float = 0.3

var _cleric: int = -1
## Every event the world told since the fight was built.
var _heard: Array[SimEvent] = []

# --- Helpers -------------------------------------------------------------------


## A real fight of five monsters that cannot fall, the Cleric holding its four abilities and
## [param augments] (augment ids of any of the four); every other hero's abilities quieted and
## every hero whole, so that the Cleric's own shots go at the monsters until a test hurts one.
func _battle_with(augments: Array[StringName]) -> void:
	_sim = Simulation.new(SEED)
	var hero: Hero = _sim.party.heroes[CLERIC_PLACE]
	_cleric = hero.id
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
		fighter.max_health = 1_000_000  # no monster's blow brings one under the healer's eye
		fighter.health = fighter.max_health
		if fighter.id != _cleric:
			fighter.abilities = []
	_frame(0)
	_frame(1)
	_quiet_cleric()
	for i: int in 90:  # a use already begun comes and goes, its later landings too
		_frame(1)
		_quiet_cleric()  # a use resets its cooldown
	_cd().clear()
	_heard.clear()
	if not _world.sim_event.is_connected(_overhear):
		_world.sim_event.connect(_overhear)


func _overhear(event: SimEvent) -> void:
	_heard.append(event)


func _cd() -> ClericDrawer:
	return _world.class_drawers.drawer(CLERIC) as ClericDrawer


func _gilt() -> DeepglowTone:
	return Deepglow.of_class(CLERIC)


## The Cleric uses none of its four abilities from now on.
func _quiet_cleric() -> void:
	var fighter: Combatant = _sim.expedition.battle.combatant(_cleric)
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


## The hero standing first in the line (not the Cleric), left with [constant HURT] of its health
## so that Mend is wanted. Returns its id.
func _hurt_one() -> int:
	for fighter: Combatant in _sim.expedition.battle.heroes:
		if fighter.id != _cleric and fighter.is_alive():
			fighter.health = roundi(fighter.max_health * HURT)
			return fighter.id
	return -1


## Lets the Cleric's [param ability] be used now. Returns the tick it was let.
func _let(ability: StringName) -> int:
	var fighter: Combatant = _sim.expedition.battle.combatant(_cleric)
	_quiet_cleric()
	fighter.action_ready_tick[ability] = _sim.expedition.battle.tick
	return _sim.tick


## The Cleric uses [param ability] in the fight: played on until its ABILITY_USED is heard (the
## frame of that tick). Returns that event, or null.
func _cast(ability: StringName) -> SimEvent:
	_let(ability)
	var from: int = _heard.size()
	for i: int in 200:
		_frame(1)
		for k: int in range(from, _heard.size()):
			var event: SimEvent = _heard[k]
			if event.kind == SimEvent.Kind.ABILITY_USED and event.ability_id == ability:
				_quiet_cleric()
				return event
		for f: int in FRAMES_A_TICK - 1:
			_frame(0)
	assert_true(false, "the Cleric used %s" % ability)
	return null


## The first event of [param kind] for [param ability] heard, or null.
func _heard_first(kind: SimEvent.Kind, ability: StringName) -> SimEvent:
	for event: SimEvent in _heard:
		if event.kind == kind and event.ability_id == ability:
			return event
	return null


## The fighters the Cleric struck (or healed, with [param healed]) at tick [param tick].
func _cleric_reached(tick: int, healed: bool = false) -> Array[int]:
	var kind: SimEvent.Kind = SimEvent.Kind.HEALED if healed else SimEvent.Kind.HIT
	var found: Array[int] = []
	for event: SimEvent in _heard:
		var by: bool = event.kind == kind and event.source_id == _cleric
		if by and event.tick == tick and not found.has(event.target_id):
			found.append(event.target_id)
	return found


func _foe_ids() -> Array[int]:
	var found: Array[int] = []
	for monster: Combatant in _sim.expedition.battle.monsters:
		found.append(monster.id)
	return found


func _living_heroes() -> Array[int]:
	var found: Array[int] = []
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.is_alive():
			found.append(hero.id)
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
	var drawer: ClericDrawer = _cd()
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


## The highest row of [param drawn] in [param box] of one of [param colours], or a big number.
static func _top_row(drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color]) -> int:
	var top: int = 1_000_000
	for place: Vector2i in drawn:
		if box.has_point(place) and colours.has(drawn[place]):
			top = mini(top, place.y)
	return top


## The pixels of [param drawn] in [param box].
static func _within(drawn: Dictionary[Vector2i, Color], box: Rect2i) -> Dictionary[Vector2i, Color]:
	var found: Dictionary[Vector2i, Color] = {}
	for place: Vector2i in drawn:
		if box.has_point(place):
			found[place] = drawn[place]
	return found


## The acts of [param look] the Cleric's drawer shows.
func _acts_of(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _cd().acts():
		if act.look == look:
			found.append(act)
	return found


## The one act of [param look] showing, or null (and a failed assert) for none or more.
func _sole(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _acts_of(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


func _floor_row() -> int:
	return roundi(WorldPlaces.fight_line(_sim.expedition))


func _feet_x(id: int) -> int:
	return roundi(_world.character(id).position.x)


## True if [param strip]'s last flare stands a flame at x [param x] (a fighter's feet).
func _flamed(strip: ClericConsecrate.Strip, x: int) -> bool:
	for i: int in strip.struck_count:
		if roundi(strip.struck_x[i]) == x:
			return true
	return false


## Every monster falls now: the fight ends on the next tick, as the battle finds them gone.
func _fell_all() -> void:
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 0


func _look_of(id: StringName) -> ClericLook:
	return _cd()._looks[id]


# --- R1 ------------------------------------------------------------------------


func test_r1_the_drawer_takes_all_four() -> void:
	var augments: Array[StringName] = []
	for ability: StringName in FOUR:
		for each: AugmentDef in Content.ability(ability).augments:
			augments.append(each.id)
	_battle_with(augments)
	assert_eq(_cd().abilities(), FOUR, "the Cleric's drawer takes its four")
	for id: StringName in FOUR:
		assert_true(_world.class_drawers.takes(id), "%s is taken" % id)
	var spells: SpellEffects = _fx.spell_effects
	var rings: AbilityEffects = _fx.ability_effects
	for id: StringName in FOUR:
		var drawn: int = _cd().drawn(id)
		var particles: int = 0
		var ringed: int = 0
		var heavy: int = 0
		var marked: int = 0
		var bursts: int = 0
		if id == MEND:
			_hurt_one()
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
		assert_gt(_cd().drawn(id), drawn, "%s: the drawer drew it" % id)
		assert_lte(_cd().drawn(id) - drawn, 4, "%s: a full-tree use begins at most 4 acts" % id)
		assert_eq(particles, 0, "%s: no spell particle" % id)
		assert_eq(ringed, 0, "%s: no use ring" % id)
		assert_eq(heavy, 0, "%s: no heavy particle" % id)
		assert_eq(marked, 0, "%s: no plain mark" % id)
		assert_eq(bursts, 0, "%s: no plain burst" % id)
		for fighter: Combatant in _sim.expedition.battle.heroes:
			fighter.health = fighter.max_health


# --- R2 ------------------------------------------------------------------------


func test_r2_judgment() -> void:
	_battle_with([])
	_let(JUDGMENT)
	while _heard_first(SimEvent.Kind.ABILITY_STARTED, JUDGMENT) == null and _sim.tick < 5000:
		_step_tick()
	var started: SimEvent = _heard_first(SimEvent.Kind.ABILITY_STARTED, JUDGMENT)
	var windup: int = Combatant.seconds_to_ticks(Content.ability(JUDGMENT).windup)
	_play_to(started.tick + windup - 2)
	var judge: ClassDrawer.Act = _sole(&"judge")
	if judge == null:
		return
	var target: int = judge.target
	var look: ClericJudgment = _look_of(JUDGMENT) as ClericJudgment
	var floor_y: int = _floor_row()
	var x: int = _feet_x(target)
	var winding: Dictionary[Vector2i, Color] = await _snap()
	var outer: Array[Color] = [_gilt().colour, _gilt().hot]
	var hot: Array[Color] = [_gilt().hot]
	var mid: int = floor_y - roundi(ClericJudgment.RING_DOWN)
	assert_gt(_lit(winding, Rect2i(x - 30, floor_y - 9, 61, 10), outer), 12, "rings on the floor")
	var front: int = _lit(winding, Rect2i(x - 30, mid + 1, 61, 4), hot)
	assert_gt(front, _lit(winding, Rect2i(x - 30, mid - 5, 61, 5), hot), "their front edge hot")
	var out_reach: Vector2i = _row_extent(winding, x, mid, outer, 1)
	var inner: int = roundi(out_reach.y * ClericJudgment.INNER)
	var in_ring: int = _lit(winding, Rect2i(x + inner - 2, mid - 1, 4, 3), outer)
	assert_gt(in_ring, 0, "one inside the other")
	var high: float = look.halo_height(judge)
	assert_gt(high, 0.0, "a halo above the target")
	var halo_row: int = floor_y - roundi(high)
	var halo_box := Rect2i(x - 8, halo_row - 2, 17, 5)
	assert_gt(_lit(winding, halo_box, outer), 8, "the halo drawn there, an outline")
	_hold_for(0.05)
	assert_lt(look.halo_height(judge), high, "lower a moment later")
	_step_tick()
	_step_tick()
	var column: ClassDrawer.Act = _sole(&"column")
	if column == null:
		return
	assert_eq(column.target, target, "on the target")
	var stood: Dictionary[Vector2i, Color] = await _snap()
	var head: int = roundi(_cd().head_of(target).y)
	var core := Rect2i(x, head - 6, 1, floor_y - head + 4)
	var white: Array[Color] = [Color.WHITE]
	assert_gt(_lit(stood, core, white), core.size.y * 0.8, "a column from the floor")
	assert_lte(_top_row(stood, core, white), head - 6, "to above the target")
	var middle: int = roundi(_cd().middle_of(target).y)
	var any_gilt: Array[Color] = [_gilt().colour, _gilt().hot, _gilt().dim]
	var faded: Array[Color] = [_gilt().colour, _gilt().dim]
	var wide: Vector2i = _row_extent(stood, x, middle, any_gilt)
	_hold_for(0.25)
	var thinning: Dictionary[Vector2i, Color] = await _snap()
	var thin: Vector2i = _row_extent(thinning, x, middle, any_gilt)
	assert_gte(wide.y, 2, "a column wider than its core")
	assert_lt(thin.y, wide.y, "narrower by 0.4 s")
	var beside := Rect2i(x + 6, floor_y - 40, 20, 38)
	var rise_a: int = _top_row(thinning, beside, faded)
	_hold_for(0.17)
	var gone: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(gone, core, [Color.WHITE] as Array[Color]), 0, "and then gone")
	var rise_b: int = _top_row(gone, beside, faded)
	assert_lt(rise_a, floor_y, "rings rise off it")
	assert_lt(rise_b, rise_a, "higher a moment later")


# --- R3 ------------------------------------------------------------------------


func test_r3_judgments_augments() -> void:
	_battle_with([&"wider_light", &"second_column", &"halo", &"verdict", &"sentence"])
	var used: SimEvent = _cast(JUDGMENT)
	if used == null:
		return
	var column: ClassDrawer.Act = _sole(&"column")
	if column == null:
		return
	var light: ClericJudgment.Light = _cd().shape_of(column) as ClericJudgment.Light
	var wider: float = _added_effect(JUDGMENT, &"wider_light").radius * World.TILE
	assert_almost_eq(light.reach, wider, 0.5, "Wider Light: rings across the wider radius")
	assert_gt(light.half, roundi(ClericJudgment.COLUMN_HALF), "and a wider column")
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var floor_y: int = _floor_row()
	var x: int = _feet_x(used.target_id)
	var rings: Vector2i = _row_extent(drawn, x, floor_y - 2, [_gilt().colour] as Array[Color], 3)
	assert_almost_eq(float(rings.y), wider, 2.0, "drawn wider")
	var struck: Array[int] = _cleric_reached(used.tick)
	var beside: int = 0
	var untouched: int = 0
	for id: int in _foe_ids():
		if id == used.target_id:
			continue
		if struck.has(id):
			beside += 1
			assert_has(light.lit, id, "light on %d, struck" % id)
			var at: int = _feet_x(id)
			var box := Rect2i(at, floor_y - 20, 1, 18)
			assert_gt(_lit(drawn, box, [Color.WHITE] as Array[Color]), 10, "drawn on %d" % id)
		else:
			untouched += 1
			assert_does_not_have(light.lit, id, "none on %d, out of reach" % id)
	assert_gt(beside, 0, "a second enemy struck")
	assert_gt(untouched, 0, "and one out of reach")
	var halos: ClassDrawer.Act = _sole(&"halos")
	if halos != null:
		var kept: ClericJudgment.Halos = _cd().shape_of(halos) as ClericJudgment.Halos
		for id: int in _living_heroes():
			assert_has(kept.allies, id, "Halo: a halo over %d" % id)
			var over: Vector2 = _cd().head_of(id)
			var box := Rect2i(roundi(over.x) - 5, roundi(over.y) - 6, 11, 6)
			assert_gt(_lit(drawn, box), 3, "drawn over %d" % id)
	var due: int = _tick_of(_added_effect(JUDGMENT, &"second_column"), used.tick)
	_play_to(due - 1)
	assert_eq(_acts_of(&"second").size(), 0, "Second Column: nothing before its landing")
	_step_tick()
	var second: ClassDrawer.Act = _sole(&"second")
	if second == null:
		return
	var thin: ClericJudgment.Light = _cd().shape_of(second) as ClericJudgment.Light
	assert_lt(thin.half, light.half, "a thinner column")
	var later: Dictionary[Vector2i, Color] = await _snap()
	var stand := Rect2i(roundi(second.at.x), floor_y - 30, 1, 28)
	assert_gt(_lit(later, stand, [Color.WHITE] as Array[Color]), 20, "standing at its landing")


# --- R4 ------------------------------------------------------------------------


func test_r4_mend() -> void:
	_battle_with([])
	var ally: int = _hurt_one()
	var used: SimEvent = _cast(MEND)
	if used == null:
		return
	assert_eq(used.target_id, ally, "Mend on the hurt ally")
	var mend: ClassDrawer.Act = _sole(&"mend")
	if mend == null:
		return
	var look: ClericMend = _look_of(MEND) as ClericMend
	var feet: Vector2 = _world.character(ally).position
	var first: Vector2 = look.ring_down_at(ally, mend.age)
	var top: float = _cd().head_of(ally).y
	assert_lt(first.y, top, "the first ring starts over its head")
	assert_eq(first.x, feet.x, "over the ally")
	var start: Dictionary[Vector2i, Color] = await _snap()
	var ring_box := Rect2i(roundi(feet.x) - 12, roundi(first.y) - 3, 25, 7)
	assert_gt(_lit(start, ring_box, [_gilt().colour] as Array[Color]), 8, "a gold ring drawn")
	var chest: Vector2 = _cd().middle_of(ally)
	var line := Rect2i(roundi(chest.x) - 6, roundi(chest.y), 13, 1)
	var white: Array[Color] = [Color.WHITE]
	var whole: int = _lit(start, line, white)
	assert_gt(whole, 6, "a bright line across its chest")
	_hold_for(0.15)
	var lower: Vector2 = look.ring_down_at(ally, mend.age)
	assert_gt(lower.y, first.y, "the first ring lower a moment later")
	var second: Vector2 = look.ring_down_at(ally, mend.age - ClericMend.APART)
	assert_false(is_nan(second.x), "a second ring after it")
	var passing: Dictionary[Vector2i, Color] = await _snap()
	var hot_box := Rect2i(roundi(feet.x) - 12, roundi(second.y) - 3, 25, 7)
	assert_gt(_lit(passing, hot_box, [_gilt().hot] as Array[Color]), 6, "drawn")
	_world.character(ally).position.x += 3.0
	assert_eq(look.ring_down_at(ally, mend.age).x, feet.x + 3.0, "the rings follow the ally")
	_world.character(ally).position.x -= 3.0
	var mending: ClericMend.Mending = _cd().shape_of(mend) as ClericMend.Mending
	var at_pass: float = mending.passes
	assert_between(at_pass, 0.0, ClericLook.DOWN_LIFE, "the first ring passes its chest")
	_hold_for(maxf(at_pass + 0.05 - mend.age, 0.0))
	var closing: Dictionary[Vector2i, Color] = await _snap()
	var short: int = _lit(closing, line, white)
	assert_lt(short, whole, "the line shortens as the first ring passes")
	_hold_for(0.1)
	var closed: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(closed, line, white), 0, "to nothing")
	_hold_for(0.5 - mend.age + 0.02)
	assert_false(_cd().acts().has(mend), "gone by 0.5 s")


# --- R5 ------------------------------------------------------------------------


func test_r5_mends_augments() -> void:
	var all: Array[StringName] = [
		&"second_ring", &"lasting_mend", &"ward", &"overflow", &"stand_firm"
	]
	_battle_with(all)
	var ally: int = _hurt_one()
	var used: SimEvent = _cast(MEND)
	if used == null:
		return
	var ward: ClassDrawer.Act = _sole(&"ward")
	if ward == null:
		return
	assert_eq(ward.target, ally, "Ward: a ring round the ally")
	var shield: int = Combatant.seconds_to_ticks(_added_effect(MEND, &"ward").seconds)
	assert_eq(ward.end_tick, used.tick + shield, "for the shield's ticks")
	var warded: Dictionary[Vector2i, Color] = await _snap()
	var chest: Vector2 = _cd().middle_of(ally)
	var round_box := Rect2i(roundi(chest.x) - 10, roundi(chest.y) - 4, 21, 9)
	assert_gt(_lit(warded, round_box, [_gilt().colour] as Array[Color]), 6, "at its chest")
	var due: int = _tick_of(_added_effect(MEND, &"second_ring"), used.tick)
	_play_to(due - 1)
	assert_eq(_acts_of(&"second_pass").size(), 0, "Second Ring: nothing before its landing")
	_step_tick()
	var third: ClassDrawer.Act = _sole(&"second_pass")
	if third != null:
		assert_eq(third.target, ally, "a third ring down over the ally")
	var rings: ClassDrawer.Act = _sole(&"rings")
	if rings != null:
		var allies: ClericMend.Allies = _cd().shape_of(rings) as ClericMend.Allies
		var mended: Array[int] = _cleric_reached(due, true)
		assert_gt(mended.size(), 1, "Overflow mends more than one")
		for id: int in mended:
			assert_has(allies.ids, id, "Overflow: a ring over %d" % id)
		_hold_for(0.1)
		var passing: Dictionary[Vector2i, Color] = await _snap()
		var look: ClericLook = _look_of(MEND)
		for id: int in mended:
			var at: Vector2 = look.ring_down_at(id, rings.age)
			var box := Rect2i(roundi(at.x) - 12, roundi(at.y) - 3, 25, 7)
			assert_gt(_lit(passing, box), 6, "drawn over %d" % id)
	var shown: int = 0
	var broke: bool = false
	while _sim.tick < ward.end_tick and not broke:
		shown += 1 if _cd().acts().has(ward) else 0
		_step_tick()
		broke = _shield_ended(ally)
	assert_gt(shown, 5, "the ring stands while the shield lasts")
	assert_false(_cd().acts().has(ward), "and goes as it ends (broken: %s)" % broke)


## True when the shield Mend gave fighter [param id] has been heard to end.
func _shield_ended(id: int) -> bool:
	for event: SimEvent in _heard:
		var ended: bool = event.kind == SimEvent.Kind.STATUS_ENDED and event.ability_id == MEND
		if ended and event.status == AbilityEffect.Status.SHIELDED and event.target_id == id:
			return true
	return false


# --- R6 ------------------------------------------------------------------------


func test_r6_consecrate() -> void:
	_battle_with([])
	var used: SimEvent = _cast(CONSECRATE)
	if used == null:
		return
	var strip: ClassDrawer.Act = _sole(&"strip")
	if strip == null:
		return
	var kept: ClericConsecrate.Strip = _cd().shape_of(strip) as ClericConsecrate.Strip
	var reach: float = _added_effect(CONSECRATE, &"").radius * World.TILE
	var floor_y: int = _floor_row()
	_hold_for(0.2)
	var laid: Dictionary[Vector2i, Color] = await _snap()
	var x: int = roundi(strip.at.x)
	var gold: Array[Color] = [_gilt().colour, _gilt().hot]
	var white_only: Array[Color] = [Color.WHITE]
	var flame: Array[Color] = [_gilt().colour, _gilt().hot, Color.WHITE]
	var near: Dictionary[Vector2i, Color] = _within(laid, Rect2i(x - 60, floor_y - 2, 121, 2))
	var across: Vector2i = _row_extent(near, x, floor_y - 1, gold)
	assert_almost_eq(float(across.x), minf(reach, kept.left), 1.5, "a strip across the radius")
	assert_almost_eq(float(across.y), minf(reach, kept.right), 1.5, "both ways")
	assert_gt(kept.left + kept.right, reach * 1.5, "most of the radius in the room")
	var own: AbilityEffect = _added_effect(CONSECRATE, &"")
	var out_of_reach: int = 0
	var stood: Dictionary[int, int] = {}
	for k: int in own.repeats:
		var due: int = _tick_of(own, used.tick, k)
		_play_to(due - 1)
		assert_true(_cd().acts().has(strip), "it stays until landing %d" % k)
		for monster: Combatant in _sim.expedition.battle.monsters:
			stood[monster.id] = _feet_x(monster.id)
			monster.health = 1 if k == own.repeats - 1 else monster.health  # the last flare kills
		_step_tick()
		assert_almost_eq(kept.flared, strip.age, 0.11, "it flares at landing %d" % k)
		var flaring: Dictionary[Vector2i, Color] = await _snap()
		var white: int = _lit(flaring, Rect2i(x - 40, floor_y - 1, 81, 1), white_only)
		assert_gt(white, int(reach), "white at landing %d" % k)
		var struck: Array[int] = _cleric_reached(due)
		for id: int in stood:
			if struck.has(id):
				assert_true(_flamed(kept, stood[id]), "a flame over %d at landing %d" % [id, k])
			else:
				out_of_reach += 1
				assert_false(_flamed(kept, stood[id]), "none over %d, out of reach" % id)
		_hold_for(0.08)
		var flames: Dictionary[Vector2i, Color] = await _snap()
		for i: int in kept.struck_count:
			var box := Rect2i(roundi(kept.struck_x[i]), floor_y - 12, 1, 10)
			assert_gt(_lit(flames, box, flame), 1, "flame drawn at %d" % box.position.x)
		if k == own.repeats - 1:
			var killed: int = 0
			for id: int in struck:
				var sprite: CharacterSprite = _world.character(id)
				killed += 1 if sprite == null or sprite.is_dead() else 0
			assert_gt(killed, 0, "the last flare killed (and its flames stand where they stood)")
	assert_gt(out_of_reach, 0, "one out of reach")
	_hold_for(ClericConsecrate.FLAME_LIFE)
	assert_false(_cd().acts().has(strip), "gone after its last landing")


# --- R7 ------------------------------------------------------------------------


func test_r7_consecrates_augments() -> void:
	var all: Array[StringName] = [
		&"wider_ground", &"longer_rite", &"blessed_floor", &"pyre", &"sanctified"
	]
	_battle_with(all)
	var used: SimEvent = _cast(CONSECRATE)
	if used == null:
		return
	var strip: ClassDrawer.Act = _sole(&"strip")
	if strip == null:
		return
	var kept: ClericConsecrate.Strip = _cd().shape_of(strip) as ClericConsecrate.Strip
	var wider: float = (_added_effect(CONSECRATE, &"").radius + 1.0) * World.TILE
	assert_almost_eq(strip.reach, wider, 0.5, "Wider Ground: the wider radius")
	assert_gt(
		kept.left + kept.right, _added_effect(CONSECRATE, &"").radius * World.TILE * 2.0, "wider"
	)
	var blessing: ClassDrawer.Act = _sole(&"hallows")
	if blessing != null:
		var allies: ClericConsecrate.Blessing = (
			_cd().shape_of(blessing) as ClericConsecrate.Blessing
		)
		var lit: Dictionary[Vector2i, Color] = await _snap()
		for id: int in _living_heroes():
			assert_has(allies.allies, id, "Blessed Floor: a ring over %d" % id)
			var over: Vector2 = _cd().head_of(id)
			assert_gt(_lit(lit, Rect2i(roundi(over.x) - 6, roundi(over.y) - 6, 13, 6)), 3, "drawn")
	var own: AbilityEffect = _added_effect(CONSECRATE, &"")
	var rite: AbilityEffect = _added_effect(CONSECRATE, &"longer_rite")
	var flared: int = 0
	for effect: AbilityEffect in [own, rite]:
		for k: int in effect.repeats:
			_play_to(_tick_of(effect, used.tick, k))
			if absf(kept.flared - strip.age) < 0.11 and _cd().acts().has(strip):
				flared += 1
	assert_eq(flared, own.repeats + rite.repeats, "Longer Rite: seven landings flare")
	var pyre: int = _tick_of(_added_effect(CONSECRATE, &"pyre"), used.tick)
	_play_to(pyre - 1)
	assert_true(_cd().acts().has(strip), "the strip stays for Pyre")
	_step_tick()
	_hold_for(0.12)
	var flames: Dictionary[Vector2i, Color] = await _snap()
	var floor_y: int = _floor_row()
	var x: int = roundi(strip.at.x)
	var tall := Rect2i(x - roundi(kept.left), floor_y - 16, roundi(kept.left + kept.right) + 1, 8)
	var columns: Dictionary[int, bool] = {}
	for place: Vector2i in flames:
		if tall.has_point(place):
			columns[place.x] = true
	assert_gt(
		columns.size(),
		roundi((kept.left + kept.right) / ClericConsecrate.PYRE_APART) - 3,
		"Pyre: tall flames along the strip"
	)
	_hold_for(ClericConsecrate.PYRE_LIFE)
	assert_false(_cd().acts().has(strip), "and the strip goes out after")


# --- R8 ------------------------------------------------------------------------


func test_r8_sunburst() -> void:
	_battle_with([])
	var cleric: CharacterSprite = _world.character(_cleric)
	var stands: float = cleric.position.y
	_let(SUNBURST)
	while _heard_first(SimEvent.Kind.ABILITY_STARTED, SUNBURST) == null and _sim.tick < 5000:
		_step_tick()
	_step_tick()
	_step_tick()
	var sun: ClassDrawer.Act = _sole(&"sun")
	if sun == null:
		return
	var look: ClericSunburst = _look_of(SUNBURST) as ClericSunburst
	var disc: Vector2 = look.disc_at(_cleric)
	assert_lt(disc.y, _cd().head_of(_cleric).y, "a disc over the Cleric's head")
	var held: Dictionary[Vector2i, Color] = await _snap()
	var disc_box := Rect2i(roundi(disc.x) - 3, roundi(disc.y) - 3, 7, 7)
	assert_gt(_lit(held, disc_box, [_gilt().hot] as Array[Color]), 15, "a hot disc")
	var dim_box := Rect2i(roundi(disc.x) - 7, roundi(disc.y) - 7, 15, 15)
	assert_gt(_lit(held, dim_box, [_gilt().dim] as Array[Color]), 12, "a dim ring round it")
	var closing: float = look.closing_radius(sun)
	var at: Vector2i = Vector2i(roundi(disc.x), roundi(disc.y))
	var ring: Vector2i = _row_extent(held, at.x, at.y, [_gilt().colour] as Array[Color], 1)
	assert_almost_eq(float(ring.y), closing, 2.0, "a ring round it from the room")
	_hold_for(0.1)
	assert_lt(look.closing_radius(sun), closing, "closing in on it")
	var used: SimEvent = null
	while used == null and _sim.tick < 5000:
		_step_tick()
		used = _heard_first(SimEvent.Kind.ABILITY_USED, SUNBURST)
	var due: int = _tick_of(_added_effect(SUNBURST, &""), used.tick)
	_play_to(due - 1)
	var kept: ClericSunburst.Sun = _cd().shape_of(sun) as ClericSunburst.Sun
	assert_eq(kept.throws, 0, "no rays before the landing")
	_step_tick()
	assert_eq(kept.throws, 1, "rays at the landing")
	assert_eq(ClericSunburst.RAYS, 12, "twelve of them")
	var room: Array = ClericDrawer.room_of(_world)
	for i: int in ClericSunburst.RAYS:
		var way: Vector2 = kept.ways[i]
		var end: Vector2 = kept.to[i]
		var inside := Vector2i(((end - way * 2.0) / World.TILE).floor())
		var past := Vector2i(((end + way * 2.0) / World.TILE).floor())
		assert_true(ClericDrawer.open_in(room, inside), "ray %d runs in the room" % i)
		assert_false(ClericDrawer.open_in(room, past), "and ends at its edge")
		var from: Vector2 = kept.from[i]
		assert_almost_eq(
			from.distance_to(disc), float(ClericSunburst.DISC) + 2.0, 1.5, "from the disc"
		)
	var struck: Array[int] = _cleric_reached(due)
	var mended: Array[int] = _cleric_reached(due, true)
	assert_gt(struck.size(), 1, "every enemy struck")
	assert_gte(_cd().sparks(), struck.size() * ClericSunburst.SPARKS, "a spark on each")
	for id: int in mended:
		assert_has(Array(kept.allies.slice(0, kept.allies_count)), id, "a ring over %d" % id)
	_hold_for(0.12)
	var rays: Dictionary[Vector2i, Color] = await _snap()
	var reaching: int = 0
	for i: int in ClericSunburst.RAYS:
		var end: Vector2 = kept.to[i]
		var near := Rect2i(roundi(end.x) - 2, roundi(end.y) - 2, 5, 5)
		reaching += 1 if _lit(rays, near) > 0 else 0
	assert_eq(reaching, 12, "each reaches its edge")
	_hold_for(0.32)
	var thinned: Dictionary[Vector2i, Color] = await _snap()
	var near_disc := Rect2i(roundi(disc.x) - 40, roundi(disc.y) - 40, 81, 81)
	assert_lt(_lit(thinned, near_disc), _lit(rays, near_disc), "thinning over 0.4 s")
	assert_eq(cleric.position.y, stands, "the Cleric's figure not lifted")


# --- R9 ------------------------------------------------------------------------


func test_r9_sunbursts_augments() -> void:
	var all: Array[StringName] = [
		&"blinding_rays", &"warm_light", &"second_dawn", &"high_noon", &"rise"
	]
	_battle_with(all)
	var used: SimEvent = _cast(SUNBURST)
	if used == null:
		return
	var sun: ClassDrawer.Act = _sole(&"sun")
	if sun == null:
		return
	var kept: ClericSunburst.Sun = _cd().shape_of(sun) as ClericSunburst.Sun
	var look: ClericSunburst = _look_of(SUNBURST) as ClericSunburst
	var dawn: int = _tick_of(_added_effect(SUNBURST, &"second_dawn"), used.tick)
	_play_to(dawn - 1)
	assert_eq(kept.throws, 1, "the first rays thrown")
	assert_lt(kept.gone, 0.0, "Second Dawn: the disc still held")
	var held: Dictionary[Vector2i, Color] = await _snap()
	var disc: Vector2 = look.disc_at(_cleric)
	var box := Rect2i(roundi(disc.x) - 3, roundi(disc.y) - 3, 7, 7)
	assert_gt(_lit(held, box, [_gilt().hot] as Array[Color]), 15, "drawn until its landing")
	_step_tick()
	assert_eq(kept.throws, 2, "rays again at it")
	assert_eq(kept.wide[1], 1, "High Noon's")
	assert_eq(kept.wide[0], 0, "the first not")
	_hold_for(0.15)
	var noon: Dictionary[Vector2i, Color] = await _snap()
	var white: int = 0
	var thick: int = 0
	for i: int in ClericSunburst.RAYS:
		var k: int = ClericSunburst.RAYS + i
		var middle: Vector2 = kept.from[k].lerp(kept.to[k], 0.75)
		var spot := Vector2i(roundi(middle.x), roundi(middle.y))
		if noon.get(spot) == Color.WHITE:
			white += 1
			var level: bool = (
				absf(kept.to[k].x - kept.from[k].x) >= absf(kept.to[k].y - kept.from[k].y)
			)
			var side: Vector2i = spot + (Vector2i.DOWN if level else Vector2i.RIGHT)
			var other: Vector2i = spot + (Vector2i.UP if level else Vector2i.LEFT)
			thick += 1 if noon.get(side) == Color.WHITE or noon.get(other) == Color.WHITE else 0
	assert_gt(white, 8, "those rays white (%d)" % white)
	assert_gt(thick, 8, "and twice as thick (%d)" % thick)


# --- R10 -----------------------------------------------------------------------


func test_r10_nothing_for_no_one_and_ended_with_the_fight() -> void:
	_battle_with([])
	var used: SimEvent = _cast(CONSECRATE)
	if used == null:
		return
	_hold_for(0.05)
	var strip: ClassDrawer.Act = _sole(&"strip")
	if strip == null:
		return
	var kept: ClericConsecrate.Strip = _cd().shape_of(strip) as ClericConsecrate.Strip
	var foe: int = used.target_id
	var x: float = _sim.expedition.battle.combatant(foe).x
	var shot := SimEvent.new(SimEvent.Kind.PROJECTILE_LAUNCHED, _sim.tick, _cleric, foe, 0)
	var own_shot := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, _cleric, foe, 5)
	_sim._events.append_array([shot, _effect_landed(_sim, _cleric, CONSECRATE, 0, x), own_shot])
	_frame(0)
	_frame(0)
	assert_eq(kept.flared, -INF, "a landing with only the Cleric's own shot after it: none")
	_sim._events.append(_effect_landed(_sim, _cleric, CONSECRATE, 0, x))
	_frame(0)
	_frame(0)
	assert_eq(kept.flared, -INF, "nor one with nothing after it")
	var ally: int = _living_heroes()[0]
	for hero: int in _living_heroes():
		var off: float = absf(_feet_x(hero) - strip.at.x)
		ally = hero if off > absf(_feet_x(ally) - strip.at.x) else ally
	var heal := SimEvent.new(SimEvent.Kind.HEALED, _sim.tick, _cleric, ally, 0)
	_sim._events.append_array([_effect_landed(_sim, _cleric, CONSECRATE, 0, x), heal])
	_frame(0)
	assert_gt(kept.flared, -INF, "while one a heal follows is drawn")
	var far: int = _feet_x(ally)
	assert_true(far < strip.at.x - kept.left - 8 or far > strip.at.x + kept.right + 8, "")
	assert_false(_flamed(kept, far), "with no flame over the ally healed, outside the strip")
	var flares: int = kept.flares
	var bolt := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, _cleric, ally, 3)  # a blow on no foe
	_sim._events.append_array([_effect_landed(_sim, _cleric, CONSECRATE, 0, x), bolt])
	_frame(0)
	assert_eq(kept.flares, flares + 1, "a blow outside the strip after a landing flares it")
	assert_false(_flamed(kept, far), "but stands no flame there")
	_cd().clear()
	_waiting_ends(CONSECRATE, [])
	_waiting_ends(SUNBURST, [&"second_dawn"])
	_waiting_ends(MEND, [&"ward"])
	_waiting_ends(JUDGMENT, [])


## The fight ends while [param ability]'s use (with [param augments]) waits on it: the strip, the
## disc held for Second Dawn and Ward's ring end; a column plays out.
func _waiting_ends(ability: StringName, augments: Array[StringName]) -> void:
	_battle_with(augments)
	if ability == MEND:
		_hurt_one()
	var used: SimEvent = _cast(ability)
	if used == null:
		return
	match ability:
		CONSECRATE:
			_play_to(used.tick + 2)
			_fell_all()
			_step_tick()
			assert_eq(_acts_of(&"strip").size(), 0, "the strip ends with the fight")
		SUNBURST:
			_play_to(_tick_of(_added_effect(SUNBURST, &""), used.tick) + 5)
			var sun: ClassDrawer.Act = _sole(&"sun")
			_fell_all()
			_step_tick()
			assert_false(_cd().acts().has(sun), "the disc held for Second Dawn ends with it")
		MEND:
			_play_to(used.tick + 2)
			_fell_all()
			_step_tick()
			assert_eq(_acts_of(&"ward").size(), 0, "Ward's ring ends with the fight")
		JUDGMENT:
			var column: ClassDrawer.Act = _sole(&"column")
			_fell_all()
			_step_tick()
			assert_null(_sim.expedition.battle, "the fight is over")
			assert_true(_cd().acts().has(column), "a column plays out")
			_hold_for(0.8)
			assert_false(_cd().acts().has(column), "and is gone")


## A landing of Consecrate on the tick the Cleric's own shot lands on a fighter it strikes is
## drawn, and so is one that kills that fighter, ending the fight.
func test_r10_a_landing_as_the_clerics_shot_lands() -> void:
	_battle_with([&"longer_rite"])
	var fighter: Combatant = _sim.expedition.battle.combatant(_cleric)
	fighter.windup_ticks = 3  # shots often under way, so that some meet a landing
	var own: AbilityEffect = _added_effect(CONSECRATE, &"")
	var rite: AbilityEffect = _added_effect(CONSECRATE, &"longer_rite")
	var met: int = 0
	for attempt: int in 8:  # a fight lasts 90 s at most
		fighter.attack_interval_ticks = 2 + attempt % 3  # its shots at different paces
		for i: int in attempt % 3:  # uses at different ticks of the Cleric's swing
			_step_tick()
		var used: SimEvent = _cast(CONSECRATE)
		if used == null:
			return
		var strip: ClassDrawer.Act = _sole(&"strip")
		if strip == null:
			return
		var kept: ClericConsecrate.Strip = _cd().shape_of(strip) as ClericConsecrate.Strip
		var ticks: Array[int] = []
		for k: int in own.repeats:
			ticks.append(_tick_of(own, used.tick, k))
		for k: int in rite.repeats:
			ticks.append(_tick_of(rite, used.tick, k))
		for tick: int in ticks:
			_play_to(tick - 1)
			var shot: int = _shot_lands(tick)
			var shot_x: int = _feet_x(shot) if shot >= 0 else -1
			var meets: bool = shot >= 0 and _flamed(kept, shot_x)  # in the strip last time
			var last: bool = meets and met > 0
			if last:
				for monster: Combatant in _sim.expedition.battle.monsters:
					monster.health = 1 if monster.id == shot else 0
					if monster.id != shot:
						monster.state = Combatant.State.DEAD
			_step_tick()
			if not meets or not _cleric_reached(tick).has(shot):
				continue
			met += 1
			assert_true(_cd().acts().has(strip), "the strip shows as the shot lands")
			assert_almost_eq(kept.flared, strip.age, 0.11, "and the landing is drawn")
			assert_true(_flamed(kept, shot_x), "on the shot's target too")
			if last:
				assert_null(_sim.expedition.battle, "the landing ended the fight")
				return
		_play_to(ticks[ticks.size() - 1] + 2)
	assert_true(false, "a landing met the Cleric's shot twice (%d)" % met)


## The fighter the Cleric's shot lands on at [param tick], as heard so far, or -1.
func _shot_lands(tick: int) -> int:
	for i: int in range(_heard.size() - 1, -1, -1):
		var event: SimEvent = _heard[i]
		var shot: bool = event.kind == SimEvent.Kind.PROJECTILE_LAUNCHED and not event.flag
		if shot and event.source_id == _cleric and event.tick + event.amount == tick:
			return event.target_id
	return -1
