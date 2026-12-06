extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/146-the-knights-abilities-drawn/spec.md, one per requirement.
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation, steps it into a
## real fight whose monsters cannot fall and whose heroes use no ability of their own, and tells
## the world the events of a Knight's use by hand, stamped with the simulation's tick, then shows
## frames with no tick stepped unless a test says so. Where a test reads what an act draws, it
## first ends the sparks flying, so only the acts are read.

const SEED: int = 143
const FIGHT_LIMIT: int = 20_000
const SKYFALL: StringName = &"skyfall"
const GUARD: StringName = &"ember_guard"
const WHIRL: StringName = &"whirl_of_coals"
const CLEAVE: StringName = &"cinder_cleave"
## Another class's action (the Witch Doctor's drawer draws it), used by the knight for a test.
const UNDRAWN: StringName = &"big_juju"
## The index of each later effect of Skyfall and Whirl of Coals as a hero holding every node has
## them: the ability's own, then each augment's adds in order.
const FLAME_COLUMNS: int = 2
const SPIN: int = 0
const HEAVY: int = 1
const SECOND_WIND: int = 2
const WAVE: int = 3
const RING_OF_FIRE: int = 5
const LAST_EMBER: int = 6
## Far enough off that no hero's ability comes ready in a test.
const NEVER: int = 1_000_000

var _knight: int = -1


func before_each() -> void:
	_sim = Simulation.new(SEED)
	for hero: Hero in _sim.party.heroes:
		if hero.class_id == &"knight":
			_knight = hero.id
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	step_until(_sim, _fighting, FIGHT_LIMIT)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
		monster.damage = 0
		monster.abilities.clear()
		monster.pending_action = null
	for hero: Combatant in _sim.expedition.battle.heroes:
		hero.pending_action = null
		for ability: AbilityDef in hero.abilities:
			hero.action_ready_tick[ability.id] = NEVER
	_frame(0)
	_frame(1)


# --- Helpers -------------------------------------------------------------------


func _kd() -> KnightDrawer:
	return _world.class_drawers.drawer(&"knight") as KnightDrawer


## An event of [param kind] from the knight at [param target] (-2: the first monster), of
## [param ability], now.
func _ev(kind: SimEvent.Kind, ability: StringName, target: int = -2) -> SimEvent:
	var event := SimEvent.new(kind, _sim.tick, _knight, _foe(0) if target == -2 else target)
	event.ability_id = ability
	return event


## A blow of the knight's on monster [param index], now.
func _knight_hits(index: int) -> SimEvent:
	return _ev(SimEvent.Kind.HIT, &"", _foe(index))


## A later landing of the knight's [param ability], its effect [param index], [param radius]
## tiles wide, centred on the first monster or, with [param round_knight], on the knight.
func _lands(ability: StringName, index: int, radius: float, round_knight: bool = false) -> SimEvent:
	var x: float = _sim.expedition.battle.combatant(_knight).x if round_knight else _foe_x()
	var event: SimEvent = _effect_landed(_sim, _knight, ability, index, x)
	event.radius = radius
	return event


## Tells the world [param events] and shows a frame.
func _hear_now(events: Array[SimEvent]) -> void:
	_sim._events.append_array(events)
	_frame(0)


## The knight uses [param ability] on the first monster (itself for Ember Guard), striking the
## first [param struck] monsters.
func _uses(ability: StringName, struck: int = 1) -> void:
	var target: int = _knight if ability == GUARD else -2
	var events: Array[SimEvent] = [_ev(SimEvent.Kind.ABILITY_USED, ability, target)]
	for i: int in struck:
		events.append(_knight_hits(i))
	_hear_now(events)


## The knight holds [param ability] and its augments [param augments], as a fight begins.
func _with(ability: StringName, augments: Array[StringName]) -> void:
	var nodes: Array[StringName] = []
	for augment: StringName in augments:
		nodes.append(AbilityTree.node_of(ability, augment))
	_sim.party.hero(_knight).set_talents(nodes)
	_hear_now([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])


## Every augment of [param ability].
func _every(ability: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	for augment: AugmentDef in Content.ability(ability).augments:
		ids.append(augment.id)
	return ids


func _foe(index: int) -> int:
	var monsters: Array[Combatant] = _sim.expedition.battle.monsters
	return monsters[mini(index, monsters.size() - 1)].id


func _foe_x() -> float:
	return _sim.expedition.battle.monsters[0].x


## Shows frames for [param seconds], no tick stepped.
func _idle(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


## The acts of [param look] the knight's drawer shows.
func _looks(look: StringName) -> Array[ClassDrawer.Act]:
	var found: Array[ClassDrawer.Act] = []
	for act: ClassDrawer.Act in _kd().acts():
		if act.look == look:
			found.append(act)
	return found


## The one act of [param look], or null (failing) if there is not exactly one.
func _only(look: StringName) -> ClassDrawer.Act:
	var found: Array[ClassDrawer.Act] = _looks(look)
	assert_eq(found.size(), 1, "one %s" % look)
	return found[0] if found.size() == 1 else null


## Ends every spark flying, the acts left as they are.
func _no_sparks() -> void:
	_kd()._fly_sparks(INF)


## The knight's drawer draws once more and is read: every pixel it put, by place.
func _pixels() -> Dictionary[Vector2i, Color]:
	var drawer: ClassDrawer = _kd()
	drawer.recording = true
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return drawer.recorded.duplicate()


func _floor_y() -> float:
	return WorldPlaces.fight_line(_sim.expedition)


func _tone() -> DeepglowTone:
	return Deepglow.of_class(&"knight")


## Steps the simulation to [param tick], a tick a frame, so the world sees no stall.
func _tick_to(tick: int) -> void:
	while _sim.tick < tick:
		_frame(1)


## The last tick of [param effect]'s landings after its ability lands.
static func _last_of(effect: AbilityEffect) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay) if effect.delay > 0.0 else 0
	return wait + (effect.repeats - 1) * Combatant.seconds_to_ticks(effect.every)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_drawer_takes_all_four() -> void:
	var four: Array[StringName] = [CLEAVE, SKYFALL, GUARD, WHIRL]
	assert_eq(_kd().abilities(), four, "the Knight's four")
	assert_eq(
		Content.hero_class(&"knight").abilities, four as Array, "as the Knight's class has them"
	)
	var spells: SpellEffects = _fx.spell_effects
	var bursts: int = _later_bursts()
	for ability: StringName in [SKYFALL, GUARD, WHIRL]:
		assert_true(_world.class_drawers.takes(ability), "%s is taken" % ability)
		_with(ability, _every(ability))
		var target: int = _knight if ability == GUARD else -2
		_hear_now([_ev(SimEvent.Kind.ABILITY_STARTED, ability, target)])
		_idle(0.2)
		_uses(ability, 2)
		_hear_now(
			[_lands(ability, FLAME_COLUMNS, 2.5), _lands(ability, HEAVY, 2.0), _knight_hits(0)]
		)
		_idle(0.1)
		assert_eq(spells.live(), 0, "%s: no spell particle" % ability)
		assert_eq(_fx.ability_effects.rings().size(), 0, "%s: no use ring" % ability)
		assert_eq(_world.later_effects.marks(), 0, "%s: no plain mark" % ability)
		assert_eq(_later_bursts(), bursts, "%s: no burst" % ability)
		assert_gt(_kd().drawn(ability), 0, "%s: the Knight's drawer draws it" % ability)
		_kd().clear()


## How many rings and flashes [LaterEffects] shows (its budget is shared with the heavy blow's
## spark and a push's dust, which stay).
func _later_bursts() -> int:
	var count: int = 0
	for node: Node2D in _world.fx.nodes(LaterEffects.BUDGET):
		var flash: FxParticle = node as FxParticle
		if node is FxRing or (flash != null and flash.kind == &"later_flash"):
			count += 1
	return count


# --- R2 ------------------------------------------------------------------------


func test_r2_skyfall() -> void:
	var knight: CharacterSprite = _world.character(_knight)
	_hear_now([_ev(SimEvent.Kind.ABILITY_STARTED, SKYFALL)])
	_idle(0.3)
	assert_gt(_kd().sparks(), 0, "embers rise in the wind-up")
	_no_sparks()
	var rising: Dictionary[Vector2i, Color] = await _pixels()
	assert_eq(rising.size(), 0, "(the embers are its only look then)")
	var use_tick: int = _sim.tick
	_uses(SKYFALL, 1)
	var columns: ClassDrawer.Act = _only(&"landing")
	var wave: ClassDrawer.Act = columns  # the landing's one act draws its wave, columns and shards
	var crack: ClassDrawer.Act = _only(&"crack")
	assert_eq(_looks(&"rise").size(), 0, "the wind-up's embers end at the use")
	assert_eq(_kd().acts().size(), 2, "(one act for the landing, one for the crack)")
	if columns == null or crack == null:
		return
	var landing: float = _world.character(_foe(0)).position.x
	assert_almost_eq(columns.at.x, landing, 1.0, "the columns stand where it lands")
	assert_almost_eq(wave.reach, 1.5 * World.TILE, 0.01, "the wave runs to the held radius")
	assert_eq(crack.at.y, _floor_y(), "the crack lies on the room's floor")
	assert_almost_eq(crack.reach, 1.5 * World.TILE, 0.01, "across the radius")
	assert_eq(crack.end_tick, use_tick + Combatant.seconds_to_ticks(3.0), "for 3 s")
	assert_ne(knight, null, "(the knight is shown)")
	# The columns, read every 0.05 s: when each is first seen, and how tall it stands.
	var first_seen: Array[int] = []
	var tallest: Array[float] = []
	for index: int in KnightSkyfall.COLUMNS:
		first_seen.append(-1)
		tallest.append(0.0)
	var base: float = _floor_y() - 1.0
	var tips: int = 0
	var shards: int = 0
	for sample: int in 16:
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _pixels()
		for place: Vector2i in drawn:
			if drawn[place] == Deepglow.colour(&"fill"):
				shards += 1
			if place.y >= roundi(_floor_y()) - 2 or drawn[place] == Deepglow.colour(&"fill"):
				continue
			var index: int = _nearest_column(columns, place.x)
			if first_seen[index] < 0:
				first_seen[index] = sample
			tallest[index] = maxf(tallest[index], base - place.y + 1.0)
		if sample == 7:
			tips = _wave_tips(drawn, wave)
		_idle(0.05)
	assert_gt(tips, 1, "the wave's tips are at its radius as it ends, both ways")
	assert_gt(shards, 0, "black shards are thrown up")
	var centre: int = -KnightSkyfall.COLUMN_FIRST
	for index: int in KnightSkyfall.COLUMNS:
		assert_gte(first_seen[index], 0, "column %d stood up" % index)
		var inner: int = index + (1 if index < centre else -1)
		if index == centre:
			continue
		assert_gte(first_seen[index], first_seen[inner], "column %d after the one inside" % index)
		assert_lte(tallest[index], tallest[inner] + 1.0, "and no taller")
	var outer: int = KnightSkyfall.COLUMNS - 1
	assert_gt(first_seen[outer], first_seen[centre], "the outermost later than the nearest")
	assert_gt(tallest[centre], tallest[outer] + 4.0, "and shorter")
	assert_between(tallest[centre], 16.0, 27.0, "the nearest stands up to 26 tall")
	_idle(0.3)
	assert_eq(_looks(&"landing").size(), 0, "the columns are gone by 1 s")
	assert_true(_kd().acts().has(crack), "the crack is still there")
	_tick_to(crack.end_tick)
	assert_false(_kd().acts().has(crack), "and gone after 3 s")
	_kd().clear()
	_with(SKYFALL, [&"crater"])
	_uses(SKYFALL, 1)
	var wider: ClassDrawer.Act = _only(&"landing")
	if wider != null:
		assert_almost_eq(wider.reach, 2.0 * World.TILE, 0.01, "further with Crater")


## Which column of [param columns] stands nearest pixel column [param x].
func _nearest_column(columns: ClassDrawer.Act, x: int) -> int:
	var best: int = 0
	for index: int in KnightSkyfall.COLUMNS:
		var gap: float = absf(KnightSkyfall.column_x(columns, index) - x)
		if gap < absf(KnightSkyfall.column_x(columns, best) - x):
			best = index
	return best


## How many sides of [param wave] show its tip (the class colour, on the floor's row) within
## three pixels of its reach, and none beyond.
func _wave_tips(drawn: Dictionary[Vector2i, Color], wave: ClassDrawer.Act) -> int:
	var row: int = roundi(wave.at.y) - 1
	var sides: Dictionary[int, bool] = {}
	for place: Vector2i in drawn:
		if place.y != row or drawn[place] != _tone().colour:
			continue
		var gap: float = absf(place.x - wave.at.x)
		assert_lte(gap, wave.reach + 1.0, "no wave beyond its radius")
		if gap >= wave.reach - 3.0:
			sides[signi(place.x - roundi(wave.at.x))] = true
	return sides.size()


# --- R3 ------------------------------------------------------------------------


func test_r3_skyfalls_columns_again_and_shockwave() -> void:
	_uses(SKYFALL, 1)
	_idle(1.5)
	_no_sparks()
	var plain: ClassDrawer.Act = _only(&"crack")
	var cooled: Dictionary[Vector2i, Color] = await _pixels()
	assert_eq(_of_colour(cooled, _tone().hot), 0, "a plain crack's specks have cooled by 1.5 s")
	_kd().clear()
	_with(SKYFALL, [&"flame_columns"])
	var use_tick: int = _sim.tick
	_uses(SKYFALL, 1)
	var crack: ClassDrawer.Act = _only(&"crack")
	var patch: AbilityEffect = Content.ability(SKYFALL).augments[1].adds[0]
	if crack == null or plain == null:
		return
	assert_gte(crack.end_tick, use_tick + _last_of(patch), "the crack lasts the patch's ticks")
	var landings: int = 0
	for i: int in patch.repeats:
		_idle(0.4)
		var before: int = _looks(&"columns").size()
		_hear_now([_lands(SKYFALL, FLAME_COLUMNS, patch.radius), _knight_hits(0)])
		var now: Array[ClassDrawer.Act] = _looks(&"columns")
		if now.size() > before:
			landings += 1
			var newest: ClassDrawer.Act = now[now.size() - 1]
			assert_almost_eq(newest.reach, patch.radius * World.TILE, 0.01, "across its radius")
	assert_eq(landings, patch.repeats, "columns begin again at each of the patch's landings")
	_hear_now([_lands(SKYFALL, FLAME_COLUMNS, patch.radius)])
	assert_eq(_looks(&"columns").size(), landings, "(not for a landing that struck no one)")
	_idle(0.8)
	_no_sparks()
	var hot: Dictionary[Vector2i, Color] = await _pixels()
	assert_gt(_of_colour(hot, _tone().hot), 0, "its specks are hot while the patch lasts")
	_tick_to(use_tick + _last_of(patch) - 1)
	assert_true(_kd().acts().has(crack), "the crack lasts the patch")
	_kd().clear()
	_with(SKYFALL, [&"heavy_landing", &"shockwave"])
	_uses(SKYFALL, 1)
	var tall: KnightDrawer.Look = _only(&"landing") as KnightDrawer.Look
	if tall != null:
		var shock: AbilityEffect = Content.ability(SKYFALL).augments[4].adds[0]
		assert_almost_eq(tall.shock, shock.radius * World.TILE, 0.01, "a second wave to its radius")
		_idle(0.2)
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _pixels()
		var row: int = roundi(_floor_y()) - 2
		var high: int = 0
		for place: Vector2i in drawn:
			if place.y == row and absf(place.x - tall.at.x) > 1.5 * World.TILE + 2.0:
				high += 1
		assert_gt(high, 0, "two pixels tall, beyond the first wave")


## How many pixels of [param drawn] are [param colour].
static func _of_colour(drawn: Dictionary[Vector2i, Color], colour: Color) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		if drawn[place] == colour:
			found += 1
	return found


# --- R4 ------------------------------------------------------------------------


func test_r4_ember_guard() -> void:
	var knight: CharacterSprite = _world.character(_knight)
	var use_tick: int = _sim.tick
	_uses(GUARD, 0)
	var wall: ClassDrawer.Act = _only(&"wall")
	if wall == null:
		return
	var toward: float = signf(_world.character(_foe(0)).position.x - knight.position.x)
	assert_eq(wall.facing, toward, "facing the enemy")
	assert_gt((wall.at.x - knight.position.x) * toward, 0.0, "in front of the Knight")
	assert_almost_eq(wall.life, 1.5, 0.001, "standing 1.5 s")
	assert_eq(wall.end_tick, use_tick + Combatant.seconds_to_ticks(1.5), "ticks apart too")
	_idle(1.0)
	assert_gt(_kd().sparks(), 0, "embers rise off it")
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _pixels()
	assert_gt(drawn.size(), 40, "it is drawn")
	var top: int = roundi(_floor_y())
	var ahead: int = 0
	for place: Vector2i in drawn:
		assert_lte(Vector2(place).distance_to(wall.at), 19.0, "within 19 of its centre")
		assert_lt(place.y, roundi(_floor_y()), "none below the floor")
		top = mini(top, place.y)
		if (place.x - wall.at.x) * toward > 15.0:
			ahead += 1
	assert_lt(top, wall.at.y - 15.0, "up over the Knight")
	assert_gt(ahead, 5, "round to the floor ahead")
	assert_gt(_of_colour(drawn, _tone().hot), 0, "glints run along it")
	var cool: int = _of_colour(drawn, _tone().hot)
	var sparks: int = _kd().sparks()
	_hear_now([_ev(SimEvent.Kind.ABILITY_USED, GUARD, _knight), _knight_hits(0), _knight_hits(1)])
	var walls: Array[ClassDrawer.Act] = _looks(&"wall")
	assert_eq(walls.size(), 2, "(both uses' walls; one act each, flare and ring and all)")
	if walls.size() != 2:
		return
	var older: KnightDrawer.Look = walls[0] as KnightDrawer.Look
	var newest: KnightDrawer.Look = walls[1] as KnightDrawer.Look
	wall = newest  # the second use's, which the blows are credited to
	assert_lt(older.flared, 0.0, "(the first use's wall does not flare)")
	assert_gte(newest.flared, 0.0, "the blow flares the wall")
	_hear_now([_knight_hits(2)])
	assert_eq(_kd().acts().size(), 2, "once for all it struck")
	var face := Vector2(wall.at.x + toward * 19.0, wall.at.y)
	assert_gte(_kd().sparks() - sparks, KnightGuard.FACE_SPARKS, "sparks fly from its face")
	_no_sparks()
	_frame(0)
	var flared: Dictionary[Vector2i, Color] = await _pixels()
	assert_gt(_of_colour(flared, _tone().hot), cool + 20, "the wall is hot")
	var widest: float = 0.0
	var nearest: float = INF
	var ring: int = 0
	for place: Vector2i in flared:
		var distance: float = Vector2(place).distance_to(wall.at)
		if flared[place] == _tone().hot:
			widest = maxf(widest, distance)
			var first: float = Vector2(place).distance_to(older.at)
			if first < 16.5 or first > 19.5:  # not the first wall's glints
				nearest = minf(nearest, distance)
		elif distance > 21.5:
			ring += 1
			assert_lt(Vector2(place).distance_to(face), 19.0, "(the ring is about its face)")
	assert_between(widest, 20.0, 21.5, "its outer edge 2 further out")
	assert_gte(nearest, 16.0, "its inner edge where it was")
	assert_gt(ring, 4, "a ring opens at its face")
	_idle(0.3)
	_no_sparks()
	var after: Dictionary[Vector2i, Color] = await _pixels()
	assert_lt(_of_colour(after, _tone().hot), _of_colour(flared, _tone().hot) - 20, "for 0.25 s")
	_tick_to(wall.end_tick)
	assert_false(_kd().acts().has(wall), "the wall is gone after 1.5 s")


# --- R5 ------------------------------------------------------------------------


func test_r5_ember_guards_bash_shared_wall_and_coals() -> void:
	_with(GUARD, [&"bash_back"])
	_uses(GUARD, 0)
	var sheet: KnightDrawer.Look = _only(&"wall") as KnightDrawer.Look
	var push: AbilityEffect = Content.ability(GUARD).augments[1].adds[0]
	if sheet != null:
		assert_almost_eq(sheet.sheet, push.radius * World.TILE, 0.01, "to its radius")
		assert_almost_eq(KnightGuard.SHEET_LIFE, 0.3, 0.001, "in 0.3 s")
		_idle(0.27)
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _pixels()
		var furthest: float = 0.0
		for place: Vector2i in drawn:
			furthest = maxf(furthest, Vector2(place).distance_to(sheet.at))
		assert_between(furthest, sheet.sheet - 2.0, sheet.sheet + 0.5, "the sheet sweeps out")
		_idle(0.1)
		_no_sparks()
		var gone: Dictionary[Vector2i, Color] = await _pixels()
		for place: Vector2i in gone:
			assert_lte(Vector2(place).distance_to(sheet.at), 19.5, "and is gone after 0.3 s")
	_kd().clear()
	var dead: Combatant = null
	var standing: Array[int] = []
	for hero: Combatant in _sim.expedition.battle.heroes:
		if hero.id == _knight:
			continue
		if dead == null:
			dead = hero
			hero.health = 0
		else:
			standing.append(hero.id)
	_with(GUARD, [&"banked_coals", &"shared_wall"])
	var use_tick: int = _sim.tick
	_uses(GUARD, 0)
	var shielded: Array[int] = []
	var shared: KnightDrawer.Look = _only(&"wall") as KnightDrawer.Look
	if shared == null:
		return
	assert_eq(shared.end_tick, use_tick + Combatant.seconds_to_ticks(1.5), "the same 1.5 s")
	assert_almost_eq(KnightGuard.SHARED_SIZE, 0.6, 0.001, "three fifths the size")
	for i: int in shared.allies.size():
		shielded.append(shared.allies[i])
		var ally: CharacterSprite = _world.character(shared.allies[i])
		var toward: float = signf(_world.character(_foe(0)).position.x - ally.position.x)
		assert_gt((shared.ally_at[i].x - ally.position.x) * toward, 0.0, "before the ally")
		assert_eq(shared.ally_facing[i], toward, "facing its nearest enemy")
	shielded.sort()
	standing.sort()
	assert_eq(shielded, standing, "one before each living ally")
	assert_false(shielded.has(dead.id), "none before a dead one")
	dead.health = dead.max_health
	var coals: ClassDrawer.Act = _only(&"coals")
	var mending: AbilityEffect = Content.ability(GUARD).augments[0].adds[0]
	if coals == null:
		return
	assert_eq(coals.end_tick, use_tick + Combatant.seconds_to_ticks(mending.seconds), "its time")
	_tick_to(use_tick + Combatant.seconds_to_ticks(2.0))
	assert_eq(_looks(&"wall").size(), 0, "(the walls are gone)")
	_no_sparks()
	_idle(2.0)
	assert_gt(_kd().sparks(), 0, "embers drift up from the Knight while the mending lasts")
	var knight: Vector2 = _world.character(_knight).position
	_no_sparks()
	_idle(0.5)
	var near: Dictionary[Vector2i, Color] = await _pixels()
	for place: Vector2i in near:
		assert_lt(absf(place.x - knight.x), 12.0, "from the Knight itself")
	_tick_to(coals.end_tick)
	assert_false(_kd().acts().has(coals), "they stop when it ends")
	_no_sparks()
	_idle(1.0)
	assert_eq(_kd().sparks(), 0, "none after")


# --- R6 ------------------------------------------------------------------------


func test_r6_whirl_of_coals() -> void:
	var knight: CharacterSprite = _world.character(_knight)
	var spin: AbilityEffect = Content.ability(WHIRL).effects[SPIN]
	var use_tick: int = _sim.tick
	_hear_now([_ev(SimEvent.Kind.ABILITY_USED, WHIRL)])
	var ring: ClassDrawer.Act = _only(&"ring")
	if ring == null:
		return
	assert_eq(ring.end_tick, use_tick + _last_of(spin), "turning until the last spin's tick")
	_idle(0.1)
	_no_sparks()
	var drawn: Dictionary[Vector2i, Color] = await _pixels()
	var centre := Vector2(roundf(knight.position.x), _floor_y() - KnightWhirl.RING_ABOVE)
	var outer: int = 0
	var ellipse: int = 0
	for place: Vector2i in drawn:
		var distance: float = Vector2(place).distance_to(centre)
		if place.y >= roundi(_floor_y()) - 4:
			ellipse += 1
		elif distance > 13.0:
			outer += 1
			assert_between(distance, 16.5, 20.5, "its outer pixels 17 to 20 from the Knight")
	assert_gt(outer, 30, "an outer crescent")
	assert_gt(ellipse, 10, "an ellipse on the floor under it")
	var later: Dictionary[Vector2i, Color] = {}
	_idle(0.06)
	_no_sparks()
	later = await _pixels()
	assert_ne(later.keys(), drawn.keys(), "it turns")
	for i: int in spin.repeats:
		_no_sparks()
		_hear_now([_lands(WHIRL, SPIN, spin.radius, true), _knight_hits(0), _knight_hits(1)])
		assert_gte(_kd().sparks(), 2 * KnightWhirl.SPIN_SPARKS, "a few sparks from each struck")
		_frame(1)  # one burst a fighter a tick: the next landing's tick
	_no_sparks()
	_hear_now([_lands(WHIRL, HEAVY, 2.0, true), _knight_hits(0), _knight_hits(1)])
	var heavy: int = _kd().sparks()
	assert_gte(heavy, 2 * KnightWhirl.HEAVY_SPARKS, "fourteen from each at the heavy blow")
	assert_lt(heavy, 3 * KnightWhirl.HEAVY_SPARKS, "(and no more)")
	var wave: ClassDrawer.Act = _only(&"wave")
	if wave != null:
		assert_almost_eq(wave.reach, 2.0 * World.TILE, 0.01, "a wave out to the radius")
		_idle(0.35)
		_no_sparks()
		assert_gt(_wave_tips(await _pixels(), wave), 1, "reaching it both ways")
	_tick_to(ring.end_tick - 1)
	assert_true(_kd().acts().has(ring), "the ring turns until the last spin")
	_tick_to(ring.end_tick)
	assert_false(_kd().acts().has(ring), "and is gone once it has landed")


# --- R7 ------------------------------------------------------------------------


func test_r7_whirls_augments() -> void:
	_with(WHIRL, _every(WHIRL))
	var use_tick: int = _sim.tick
	_hear_now([_ev(SimEvent.Kind.ABILITY_USED, WHIRL)])
	var ring: ClassDrawer.Act = _only(&"ring")
	var more: AbilityEffect = Content.ability(WHIRL).augments[0].adds[0]
	var heavy: AbilityEffect = Content.ability(WHIRL).effects[HEAVY]
	assert_eq(_looks(&"coals").size(), 1, "Bloodheat shows as Banked Coals does")
	if ring == null:
		return
	assert_eq(ring.end_tick, use_tick + _last_of(more), "the ring ends at Second Wind's last spin")
	_no_sparks()
	_hear_now(
		[
			_lands(WHIRL, HEAVY, heavy.radius, true),
			_knight_hits(0),
			_lands(WHIRL, WAVE, 3.5, true),
			_knight_hits(0),
			_knight_hits(1),
		]
	)
	var both: int = _kd().sparks()
	assert_gte(both, 2 * KnightWhirl.HEAVY_SPARKS, "fourteen from each struck")
	assert_lt(both, 3 * KnightWhirl.HEAVY_SPARKS, "one burst from one struck by both")
	assert_eq(_looks(&"wave").size(), 0, "Wave's heavy blow throws no narrow wave")
	var wide: ClassDrawer.Act = _only(&"wave_tall")
	if wide != null:
		assert_almost_eq(wide.reach, 3.5 * World.TILE, 0.01, "Wave's wave is wider")
	var burning := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, _sim.tick, _knight, _foe(0))
	burning.ability_id = WHIRL
	_hear_now([_lands(WHIRL, RING_OF_FIRE, 3.5), burning])
	var burn: ClassDrawer.Act = _only(&"burn")
	if burn != null:
		assert_almost_eq(burn.life, 2.0, 0.001, "Ring of Fire leaves the ellipse 2 s")
		assert_almost_eq(burn.reach, 3.5 * World.TILE, 0.01, "out to its radius")
		_idle(0.5)
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _pixels()
		var far: int = 0
		for place: Vector2i in drawn:
			if absf(place.x - burn.at.x) > 2.5 * World.TILE and place.y >= roundi(burn.at.y) - 2:
				far += 1
		assert_gt(far, 10, "burning beyond the ring")
	_tick_to(use_tick + Combatant.seconds_to_ticks(heavy.delay) + 1)
	assert_true(_kd().acts().has(ring), "still turning after the heavy blow")
	_hear_now([_lands(WHIRL, SECOND_WIND, 2.0), _knight_hits(0)])
	_hear_now([_lands(WHIRL, LAST_EMBER, 2.0), _knight_hits(0)])
	assert_eq(_looks(&"wave_hot").size(), 1, "Last Ember adds a hot wave")
	_frame(1)
	_no_sparks()
	var strike := SimEvent.new(SimEvent.Kind.ATTACK_STARTED, _sim.tick - 1, _knight, _foe(1), 1)
	_hear_now([strike])
	_hear_now([_lands(WHIRL, SPIN, 2.0, true), _knight_hits(0), _knight_hits(1)])
	var spun: int = _kd().sparks()
	assert_gte(spun, KnightWhirl.SPIN_SPARKS, "sparks from the one the spin struck")
	assert_lt(spun, 2 * KnightWhirl.SPIN_SPARKS, "none from a strike's blow")
	_frame(1)
	_no_sparks()
	var other: SimEvent = _ev(SimEvent.Kind.ABILITY_USED, UNDRAWN)
	_hear_now([_lands(WHIRL, SPIN, 2.0, true), _knight_hits(0), other, _knight_hits(1)])
	spun = _kd().sparks()
	assert_gte(spun, KnightWhirl.SPIN_SPARKS, "(again from the one the spin struck)")
	assert_lt(spun, 2 * KnightWhirl.SPIN_SPARKS, "and none from another action's")
	_tick_to(ring.end_tick)
	assert_false(_kd().acts().has(ring), "and ends at its own last spin")


# --- R8 ------------------------------------------------------------------------


func test_r8_nothing_for_no_one_and_ended_with_the_fight() -> void:
	_with(SKYFALL, [&"flame_columns"])
	_uses(SKYFALL, 1)
	_uses(GUARD, 0)
	_hear_now([_ev(SimEvent.Kind.ABILITY_USED, WHIRL)])
	var wall: ClassDrawer.Act = _only(&"wall")
	var ring: ClassDrawer.Act = _only(&"ring")
	var crack: ClassDrawer.Act = _only(&"crack")
	var wave: ClassDrawer.Act = _only(&"landing")
	_hear_now([_lands(SKYFALL, FLAME_COLUMNS, 2.5), _knight_hits(0)])
	var columns: ClassDrawer.Act = _only(&"columns")
	_hear_now([SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick, -1, -1, 0, true)])
	for waiting: ClassDrawer.Act in [wall, ring, crack]:
		assert_false(_kd().acts().has(waiting), "%s ends with the fight" % waiting.look)
	for begun: ClassDrawer.Act in [wave, columns]:
		assert_true(_kd().acts().has(begun), "%s already begun plays out" % begun.look)
	_kd().clear()
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 0
	var drawn: Dictionary[StringName, int] = {}
	for ability: StringName in [SKYFALL, WHIRL]:
		drawn[ability] = _kd().drawn(ability)
	_hear_now([_lands(SKYFALL, FLAME_COLUMNS, 2.5), _lands(WHIRL, HEAVY, 2.0)])
	assert_eq(_kd().acts().size(), 0, "a landing on a dead room draws nothing")
	for ability: StringName in drawn:
		assert_eq(_kd().drawn(ability), drawn[ability], "%s begins nothing" % ability)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = monster.max_health
	_the_last_blow_drawn()


## A real fight, stepped by the simulation: the heavy blow of Whirl of Coals, a later landing,
## kills the last monster, and its wave is drawn and plays out past the fight's end.
func _the_last_blow_drawn() -> void:
	var battle: Battle = _sim.expedition.battle
	var knight: Combatant = battle.combatant(_knight)
	var last: Combatant = null
	for monster: Combatant in battle.monsters:
		if last == null or absf(monster.x - knight.x) < absf(last.x - knight.x):
			last = monster
	for monster: Combatant in battle.monsters:
		if monster != last:
			monster.health = 0
	var whirl: AbilityDef = Content.ability(WHIRL)
	if not knight.abilities.has(whirl):
		knight.abilities.append(whirl)
	knight.action_ready_tick[WHIRL] = _sim.tick
	var used: int = -1
	for i: int in 200:
		_frame(1)
		if not _looks(&"ring").is_empty():
			used = _sim.tick
			break
	assert_gt(used, -1, "(the knight uses Whirl of Coals)")
	if used < 0:
		return
	for hero: Combatant in battle.heroes:
		hero.ready_tick = NEVER
		hero.action_ready_tick[WHIRL] = NEVER
		if hero.state == Combatant.State.WINDUP:
			hero.state = Combatant.State.IDLE
	var heavy: AbilityEffect = whirl.effects[HEAVY]
	_tick_to(used + Combatant.seconds_to_ticks(heavy.delay) - 1)
	assert_lte(absf(last.x - knight.x), heavy.radius, "(the last monster is within its reach)")
	last.health = 1
	var waves: int = _looks(&"wave").size()
	_frame(1)
	assert_ne(battle.result(), Battle.Result.ONGOING, "the heavy blow ends the fight")
	assert_eq(_looks(&"wave").size(), waves + 1, "and its wave is drawn")
	var blow: Array[ClassDrawer.Act] = _looks(&"wave")
	if blow.is_empty():
		return
	_idle(0.2)
	assert_true(_kd().acts().has(blow[blow.size() - 1]), "playing out past the fight's end")
