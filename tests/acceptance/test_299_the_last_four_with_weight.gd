extends "res://tests/support/hud_fixture.gd"
## Spec 299: the moment of impact of Red Thread, Shadowstep, Orbit Darts and Bassline.
##
## One hero uses one ability against monsters that stand still and cannot die, the drawers
## following a hundredth of a second at a time, and what the class's drawer paints is read pixel
## by pixel. The hero stands to the left, so "behind the target" is to its right.

const Sparks = preload("res://game/effects/cast_sparks.gd")
const TICK: float = 0.1
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const FRAME: float = 0.01
const THREAD: StringName = &"red_thread"
const STEP_ID: StringName = &"shadowstep"
const DARTS: StringName = &"orbit_darts"
const BASS: StringName = &"bassline"

var _hero: Hero
var _drawer: ClassDrawer
var _sparks: Sparks
var _battle: Battle
var _user: Combatant
var _aim: Combatant
## Game seconds played into the tick under way.
var _into: float = 0.0


func before_each() -> void:
	super()
	_sim = Simulation.new(175)
	_build_world()
	_frame(0)
	var five: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 5
	assert_true(step_until(_sim, five, 20000))
	_frame(0)
	_frame(1)
	_sparks = _world.class_drawers._sparks
	_into = 0.0


# --- Staging -------------------------------------------------------------------


## [param class_id]'s hero uses [param skill], holding [param augments] of it, on the nearest
## monster that stands on the floor, [param apart] tiles off.
func _use_on_nearest(
	class_id: StringName, skill: StringName, augments: Array[StringName] = [], apart: float = 1.6
) -> void:
	_hero = stand_in(_sim.party, class_id, MAGE_PLACE)
	var nodes: Array[StringName] = [skill]
	for augment: StringName in augments:
		nodes.append(AbilityTree.node_of(skill, augment))
	_hero.set_talents(nodes)
	_drawer = _world.class_drawers.drawer(class_id)
	_drawer.clear()
	_drawer.recording = true
	_drawer.rng().seed = 41
	_sparks.clear()
	_fight_still(apart)
	_tell_drawers(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick))
	for choice: AbilityDef in _hero.combatant().abilities:
		if choice.id == skill:
			assert_true(BattleAbilities.use(_battle, _user, choice, _aim))
	for event: SimEvent in _battle.drain_events():
		event.tick = _sim.tick
		_tell_drawers(event)


## A battle where nobody strikes, moves or falls: the hero [param apart] tiles left of the one it
## aims at, the other monsters to the right, the other heroes far to the left.
func _fight_still(apart: float) -> void:
	var heroes: Array[Combatant] = []
	for hero: Hero in _sim.party.heroes:
		heroes.append(hero.combatant())
	var monsters: Array[Combatant] = []
	for enemy: Combatant in _sim.expedition.battle.monsters:
		monsters.append(Combatant.from_monster(Content.monster(enemy.def_id), 1, enemy.id))
	var centre: float = _sim.expedition.chamber().rect.get_center().x
	_battle = Battle.new(heroes, monsters, centre - 5, centre + 5, true, SimRng.new(12))
	_sim.expedition.battle = _battle
	_user = _battle.combatant(_hero.id)
	_aim = null
	var row: int = 1
	for fighter: Combatant in _battle.fighters():
		fighter.abilities = []
		fighter.move_speed = 0.0
		fighter.max_health = 100000
		fighter.health = 40000
		fighter.ready_tick = 10000
		if fighter.team == Combatant.Team.HEROES:
			fighter.x = centre - apart if fighter == _user else centre - 4.9
		elif _aim == null and SpriteBounds.hover(_world.character(fighter.id)) <= 0.0:
			_aim = fighter
			fighter.x = centre
		else:
			fighter.x = centre + 1.2 + row * 0.9
			row += 1
		_world.character(fighter.id).position = Vector2(fighter.x * World.TILE, _drawer.floor_row())
	assert_not_null(_aim, "a monster to aim at")


func _tell_drawers(event: SimEvent) -> void:
	_drawer._on_sim_event(event)
	_fx.ability_effects.credit.observe(event)
	_world.class_drawers._on_sim_event(event)


## Plays [param seconds] of the game.
func _play_for(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_into += FRAME
		if _into >= TICK - 0.001:
			_into = 0.0
			_sim.step()
			for event: SimEvent in _sim.drain_events():
				_tell_drawers(event)
		_world.class_drawers.advance(FRAME / GamePace.RATE, false)


## Plays on until [param done] holds, 4 s at most.
func _play_up_to(done: Callable) -> void:
	for frame: int in 400:
		if done.call():
			return
		_play_for(FRAME)
	fail_test("it never came")


## The shape kept for the act named [param look], or null.
func _shape_of_act(look: StringName) -> RefCounted:
	var act: ClassDrawer.Act = _drawer.find(look, _hero.id)
	return _drawer.shape_of(act) if act != null else null


## What the class's drawer paints now, its loose sparks let go first.
func _drawer_pixels() -> Dictionary[Vector2i, Color]:
	_drawer._fly_sparks(INF)
	_drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return _drawer.recorded.duplicate()


## The places of [param drawn] painted [param colour].
func _places_in(drawn: Dictionary[Vector2i, Color], colour: Color) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for place: Vector2i in drawn:
		if drawn[place] == colour:
			found.append(place)
	return found


## How many pixels long [param places] are along [param axis].
func _long(places: Array[Vector2i], axis: Vector2) -> float:
	if places.is_empty():
		return 0.0
	var low: float = INF
	var high: float = -INF
	for place: Vector2i in places:
		low = minf(low, Vector2(place).dot(axis))
		high = maxf(high, Vector2(place).dot(axis))
	return high - low + 1.0


## True if one of [param places] has a pixel of [param drawn] in [param colour] just beside it.
func _edged(drawn: Dictionary[Vector2i, Color], places: Array[Vector2i], colour: Color) -> bool:
	for place: Vector2i in places:
		for way: Vector2i in SIDES:
			if drawn.get(place + way, Color.BLACK) == colour:
				return true
	return false


func _ink_of(skill: StringName) -> DeepglowTone:
	return (_drawer._looks[skill] as AbilityLook).tone()


func _heart() -> Vector2i:
	return Vector2i(_drawer.middle_of(_aim.id).round())


func _torn() -> bool:
	return (_shape_of_act(&"thread") as RogueThread.Hooked).torn >= 0.0


func _stabbed() -> bool:
	return _drawer.find(&"stab", _hero.id) != null


## Three contacts show, one on each of three monsters.
func _crowd() -> void:
	for monster: Combatant in _battle.monsters.slice(0, 3):
		var hit := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, _user.id, monster.id, 5)
		_sparks.contact(_drawer, hit, _drawer.abilities()[0])
	assert_gt(_sparks.flashes.size(), Sparks.CROWDED, "a crowd")


# --- The four ------------------------------------------------------------------


func test_r1_red_thread_is_torn_out() -> void:
	_use_on_nearest(&"rogue", THREAD, [], 2.6)
	_play_up_to(_torn)
	var ink: DeepglowTone = _ink_of(THREAD)
	var thread := _shape_of_act(&"thread") as RogueThread.Hooked
	var way: Vector2 = (thread.out_at - thread.hand_at).normalized()
	var back: int = 0
	for i: int in _drawer.sparks():
		if _drawer._spark_age[i] > FRAME * 1.5:
			continue  # a drop the hooked thread let fall
		back += 1
		assert_lt(_drawer._spark_velocity[i].dot(way), -20.0, "thrown back to the Rogue")
		assert_lte(_drawer._spark_life[i], 0.4, "and soon gone")
	assert_gte(back, 8, "a spray")
	var apart: float = thread.out_at.distance_to(thread.hand_at)
	var longest: float = 0.0
	var edged: bool = false
	for frame: int in 8:
		var drawn: Dictionary[Vector2i, Color] = await _drawer_pixels()
		var white: float = _long(_places_in(drawn, Color.WHITE), way)
		assert_gt(white, apart * 0.7, "taut and white %d hundredths in" % (frame + 1))
		var black: Array[Vector2i] = _places_in(drawn, _drawer.dark)
		longest = maxf(longest, _long(black, way))
		edged = edged or _edged(drawn, black, ink.hot)
		for place: Vector2i in black:
			assert_lt(Vector2(place).distance_to(thread.out_at), 16.0, "the cut is on the target")
		_play_for(FRAME)
	assert_gte(longest, 14.0, "a black cut across it")
	assert_true(edged, "with hot edges")
	_play_for(0.31)
	assert_eq((await _drawer_pixels()).size(), 0, "nothing 0.4 s after")


func test_r2_shadowstep_strikes_from_the_dark() -> void:
	_use_on_nearest(&"rogue", STEP_ID)
	var rogue: CharacterSprite = _world.character(_hero.id)
	var stood: Vector2 = rogue.position
	_play_up_to(_stabbed)
	var ink: DeepglowTone = _ink_of(STEP_ID)
	# The smoke of the step is still rising where the shape stands: only the stab is read.
	_drawer._acts.erase(_drawer.find(&"step", _hero.id))
	var x: int = _heart().x
	var feet: int = roundi(_drawer.floor_row())
	var longest: float = 0.0
	var crossed: bool = false
	var shape_seen: float = 0.0
	for frame: int in 34:
		var drawn: Dictionary[Vector2i, Color] = await _drawer_pixels()
		var black: Array[Vector2i] = _places_in(drawn, _drawer.dark)
		if frame == 0:
			for place: Vector2i in black:
				assert_gt(place.x, x, "it comes from behind")
		var left: int = 0
		for place: Vector2i in black:
			left += 1 if place.x < x - 4 else 0
		crossed = crossed or left > 0
		longest = maxf(longest, _long(black, Vector2.RIGHT.rotated(-0.35)))
		longest = maxf(longest, _long(black, Vector2.RIGHT))
		var shape: Array[Vector2i] = []
		for place: Vector2i in _places_in(drawn, ink.dim):
			if place.x > x + 3 and place.x < x + 26:
				shape.append(place)
		if frame == 11:
			_check_slash_edge(drawn, black, ink.hot)
		if _long(shape, Vector2.DOWN) > 16.0 and shape.size() > 60:
			shape_seen += FRAME
			assert_gt(_long(shape, Vector2.DOWN), _long(shape, Vector2.RIGHT), "it stands")
			assert_lt(shape[0].y, feet, "on the floor")
		assert_eq(rogue.position, stood, "the Rogue's own figure is not moved")
		assert_true(rogue.visible and rogue.modulate.a == 1.0, "nor hidden")
		_play_for(FRAME)
	assert_gte(longest, 22.0, "a black slash")
	assert_true(crossed, "across the target")
	assert_gte(shape_seen, 0.1, "a dim shape behind the target")
	_play_for(FRAME)
	assert_eq((await _drawer_pixels()).size(), 0, "nothing 0.35 s after")


## The slash comes down across the target, so the side it leads with is its lower one: in each
## column clear of the stab's line (which ends 2 pixels past the middle), hot right under the black
## and not over it.
func _check_slash_edge(
	drawn: Dictionary[Vector2i, Color], black: Array[Vector2i], hot: Color
) -> void:
	var low: Dictionary[int, int] = {}
	var high: Dictionary[int, int] = {}
	for place: Vector2i in black:
		if place.x < _heart().x - 4:
			var lowest: int = low.get(place.x, place.y)
			var highest: int = high.get(place.x, place.y)
			low[place.x] = maxi(lowest, place.y)
			high[place.x] = mini(highest, place.y)
	assert_gte(low.size(), 6, "columns of the slash past the stab's line")
	for x: int in low:
		var under: Color = drawn.get(Vector2i(x, low[x] + 1), Color.BLACK)
		var over: Color = drawn.get(Vector2i(x, high[x] - 1), Color.BLACK)
		assert_eq(under, hot, "a hot edge on its leading side, column %d" % x)
		assert_ne(over, hot, "not on the other, column %d" % x)


func test_r3_orbit_darts_land_as_stars() -> void:
	_use_on_nearest(&"mage", DARTS)
	var orbit := _shape_of_act(&"orbit") as MageDarts.Orbit
	var act: ClassDrawer.Act = _drawer.find(&"orbit", _hero.id)
	var look := _drawer._looks[DARTS] as MageDarts
	var wide: Array[int] = []
	for dart: int in orbit.left.size():
		_play_up_to(func() -> bool: return orbit.left[dart] >= 0.0)
		var share: float = 0.0
		while share < 0.72:
			_play_for(FRAME)
			share = (act.age - orbit.left[dart]) / MageDarts.FLIGHT
		var head: Vector2 = look.dart_at(orbit.from[dart], act.at, act.facing, share)
		var before: Vector2 = look.dart_at(orbit.from[dart], act.at, act.facing, share - 0.05)
		var flying: Dictionary[Vector2i, Color] = await _drawer_pixels()
		for step: int in 13:
			var place := Vector2i((head - (head - before).normalized() * step).round())
			var lit: bool = flying.has(place)
			for way: Vector2i in SIDES:  # a pixel's rounding either side
				lit = lit or flying.has(place + way)
			assert_true(lit, "dart %d's streak, %d behind" % [dart, step])
		_play_up_to(func() -> bool: return orbit.arrived[dart] == 1)
		var landed: Dictionary[Vector2i, Color] = await _drawer_pixels()
		var arm: int = 0
		while _reaches(landed, arm + 1):
			arm += 1
		wide.append(arm * 2 + 1)
		assert_false(landed.has(_heart() + Vector2i(-arm, -arm)), "four points, not a square")
	for dart: int in wide.size() - 1:
		assert_gte(wide[dart], 9, "dart %d's star" % dart)
	assert_gte(wide[-1], 15, "the last one's")
	assert_gt(wide[-1], wide[0], "the largest")
	_play_for(0.25)
	assert_eq((await _drawer_pixels()).size(), 0, "gone 0.25 s after")


## True if a star's four points on the aimed fighter's middle all reach [param arm] pixels out.
func _reaches(drawn: Dictionary[Vector2i, Color], arm: int) -> bool:
	for way: Vector2i in SIDES:
		if not drawn.has(_heart() + way * arm):
			return false
	return true


func test_r4_bassline_booms() -> void:
	var plain: Vector2i = await _boom([])
	var deep: Vector2i = await _boom([&"sub_bass"])
	assert_gte(deep.x, plain.x + 24, "Sub Bass: a wider column")
	assert_gte(deep.y, plain.y + 28, "and a wider ring")


## A Bassline landing with [param augments] held. Returns how many pixels across the column and the
## ring came to be.
func _boom(augments: Array[StringName]) -> Vector2i:
	_use_on_nearest(&"bard", BASS, augments, 4.0)
	_play_up_to(
		func() -> bool: return (_shape_of_act(&"bars") as BardBassline.Bars).boom_since >= 0.0
	)
	var bars := _shape_of_act(&"bars") as BardBassline.Bars
	var ink: DeepglowTone = _ink_of(BASS)
	var x: int = roundi(bars.boom_x)
	var half: int = roundi(bars.boom_half)
	var floor_y: int = roundi(_drawer.floor_row())
	var column: int = 0
	var ring: int = 0
	(_drawer as BardDrawer).notes().clear()
	var first: Dictionary[Vector2i, Color] = await _drawer_pixels()
	var top: int = _top(first, x, floor_y)
	assert_gte(top, 26, "the middle bar as it lands")
	var cap: Color = first.get(Vector2i(x, floor_y - top), Color.BLACK)
	assert_eq(cap, ink.hot, "its top hot")
	for frame: int in 39:
		var drawn: Dictionary[Vector2i, Color] = await _drawer_pixels()
		if frame == 6:
			for side: int in [-1, 1]:
				var last: int = 100
				for out: int in [0, 8, 16]:
					var high: int = _top(drawn, x + out * side, floor_y)
					assert_lt(high, last, "stepping down %d out" % (out * side))
					assert_gt(high, 5, "a bar %d out" % (out * side))
					last = high
		var row: Array[Vector2i] = []
		for place: Vector2i in drawn:
			if place.y == floor_y - 7 and absi(place.x - x) <= half + 3:
				row.append(place)
		column = maxi(column, roundi(_long(row, Vector2.RIGHT)))
		if frame == 38:
			# The column is down and the wave's peaks lie lower: this row holds the ring's two ends,
			# and between them only what is left of the bars that raced in.
			var low: Array[Vector2i] = []
			for place: Vector2i in drawn:
				if place.y == floor_y - 4 and absi(place.x - x) <= half + 3:
					low.append(place)
			ring = roundi(_long(low, Vector2.RIGHT))
		_play_for(FRAME)
	assert_almost_eq(ring, half * 2 + 1, 4, "a ring to the radius")
	_play_for(FRAME)
	var after: Dictionary[Vector2i, Color] = await _drawer_pixels()
	for out: int in range(-half, half + 1):
		assert_lt(_top(after, x + out, floor_y), 8, "the column is down, %d out" % out)
	return Vector2i(column, ring)


## How high over [param floor_y] the highest pixel of column [param x] is.
func _top(drawn: Dictionary[Vector2i, Color], x: int, floor_y: int) -> int:
	var high: int = 0
	for place: Vector2i in drawn:
		if place.x == x:
			high = maxi(high, floor_y - place.y)
	return high


func test_r5_nothing_else_moves() -> void:
	for skill: StringName in [THREAD, STEP_ID] as Array[StringName]:
		_use_on_nearest(&"rogue", skill)
		var came: Callable = _torn if skill == THREAD else _stabbed
		var black: int = 0
		for frame: int in 5:
			var landed: bool = came.call()
			assert_false(landed, "%s: not landed yet" % skill)
			black += _places_in(await _drawer_pixels(), _drawer.dark).size()
			_play_for(0.08)
		assert_eq(black, 0, "%s: no black before its landing" % skill)
		for crowded: bool in [false, true] as Array[bool]:
			if crowded:
				_use_on_nearest(&"rogue", skill)
			_play_up_to(came)
			if crowded:
				_crowd()
			await _drawer_pixels()  # the landing's own frame
			_play_for(0.05)
			var after: Dictionary[Vector2i, Color] = await _drawer_pixels()
			var cut: int = _places_in(after, _drawer.dark).size()
			assert_eq(cut > 10, not crowded, "%s: black, a crowd %s" % [skill, crowded])
			assert_gt(after.size(), 10, "%s: the rest shows" % skill)
			# The crowd forming or thinning partway through changes nothing.
			if crowded:
				_sparks.clear()
			else:
				_crowd()
			var kept: int = _places_in(await _drawer_pixels(), _drawer.dark).size()
			assert_eq(kept, cut, "%s: settled as it lands, a crowd %s" % [skill, crowded])
	# Beside them, an ability of the same class cuts nothing out.
	_use_on_nearest(&"rogue", &"fan_of_knives")
	for frame: int in 6:
		var drawn: Dictionary[Vector2i, Color] = await _drawer_pixels()
		assert_gt(drawn.size(), 0, "a fan")
		assert_eq(_places_in(drawn, _drawer.dark).size(), 0, "as it was")
		_play_for(0.05)
