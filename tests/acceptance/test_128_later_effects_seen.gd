extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/128-later-effects-seen/spec.md, one per requirement.
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation, steps it into a
## real fight whose monsters cannot fall, and tells the world EFFECT_LAID and EFFECT_LANDED events
## of abilities made here (no such ability is in the game's data), stamped with the simulation's
## tick, then shows frames with no tick stepped unless a test says so.

const SEED: int = 128
const KNIGHT: int = 1
const FIGHT_LIMIT: int = 20_000
const SHOWCASE_SCENE: String = "res://game/dev/showcase.tscn"
const PATCH: StringName = &"test_patch"


func before_each() -> void:
	_begin_in(Simulation.new(SEED))


# --- Helpers -------------------------------------------------------------------


## The world over [param simulation], in a fight that lasts, a frame shown since the cut to it.
func _begin_in(simulation: Simulation) -> void:
	_sim = simulation
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	_into_fight()


## Steps into the next fight, makes its monsters unable to fall, and shows two frames.
func _into_fight() -> void:
	step_until(_sim, _fighting, FIGHT_LIMIT)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
	_frame(0)
	_frame(1)


func _later() -> LaterEffects:
	return _world.later_effects


## An event of [param kind] from [param source] for effect [param index] of [param ability], at
## [param x] tiles with [param radius], stamped now; [param life] in ticks for EFFECT_LAID.
func _effect(
	kind: SimEvent.Kind,
	x: float,
	radius: float,
	life: int = 0,
	source: int = KNIGHT,
	ability: StringName = PATCH,
	index: int = 0
) -> SimEvent:
	var event := SimEvent.new(kind, _sim.tick, source, index, life)
	event.ability_id = ability
	event.x = x
	event.radius = radius
	return event


## Tells the world [param events] and shows a frame.
func _hear(events: Array[SimEvent]) -> void:
	_sim._events.append_array(events)
	_frame(0)


func _lay(x: float, radius: float, life: int, source: int = KNIGHT) -> void:
	_hear([_effect(SimEvent.Kind.EFFECT_LAID, x, radius, life, source)])


func _land(x: float, radius: float) -> void:
	_hear([_effect(SimEvent.Kind.EFFECT_LANDED, x, radius)])


## Shows frames for [param seconds], no tick stepped.
func _show_for(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_frame(0)


## Where a monster of the fight stands, in tiles.
func _monster_x() -> float:
	return _sim.expedition.battle.monsters[0].x


## The middle of the room the party is in, in tiles (0 with none).
func _room_x() -> float:
	var room: LabyrinthChamber = _sim.expedition.chamber()
	return 0.0 if room == null else float(room.rect.get_center().x)


## Steps [param ticks] ticks, [param per_frame] a frame (fewer than a stall), the world following.
func _tick_on(ticks: int, per_frame: int = 1) -> void:
	for i: int in ticks / per_frame:
		_frame(per_frame)


## The burst nodes in the world's pool (budget ability).
func _bursts() -> Array[Node2D]:
	return _world.fx.nodes(LaterEffects.BUDGET)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_patch_marks_the_floor() -> void:
	assert_eq(_sim.party.hero(KNIGHT).class_id, &"knight", "hero 1 is the knight")
	var x: float = _monster_x()
	var room: LabyrinthChamber = _sim.expedition.chamber()
	_lay(x, 1.0, 20)
	assert_eq(_later().marks(), 1, "a mark is laid")
	var mark: LaterEffects.Mark = _later().shown()[0]
	assert_almost_eq(mark.reach, World.TILE, 0.01, "it reaches the radius, in pixels")
	var left: float = room.rect.position.x * World.TILE
	var right: float = room.rect.end.x * World.TILE
	assert_almost_eq(mark.span.x, maxf(x * World.TILE - World.TILE, left), 0.5, "from its place")
	assert_almost_eq(mark.span.y, minf(x * World.TILE + World.TILE, right), 0.5, "either way")
	assert_eq(mark.floor_y, WorldPlaces.fight_line(_sim.expedition), "on the fight's floor")
	var knight: DeepglowTone = Deepglow.of_class(&"knight")
	assert_eq(_later().colour_of(mark), knight.dim, "dim, in the knight's colour")

	_land(x, 1.0)
	var lit: Color = _later().colour_of(mark)
	assert_ne(lit, knight.dim, "a landing brightens it")
	assert_gt(lit.get_luminance(), knight.dim.get_luminance(), "brighter")
	_show_for(0.5)
	assert_eq(_later().colour_of(mark), knight.dim, "for a moment")

	_show_for(3.0)
	assert_eq(_later().marks(), 1, "real seconds with the simulation held do not end it")
	_tick_on(19)
	assert_eq(_later().marks(), 1, "it lasts the ticks the event says")
	assert_eq(mark.faded, 0.0, "and is not fading a tick before its life ends")
	_tick_on(1)
	assert_gt(mark.faded, 0.0, "then it fades")
	_show_for(LaterEffects.FADE_SECONDS + 2.0 * STEP)
	assert_lt(LaterEffects.FADE_SECONDS, 0.3, "the fade is under 0.3 s")
	assert_eq(_later().marks(), 0, "and is gone")

	# Its life is the simulation's ticks at any speed, the speed changed part way.
	_lay(x, 1.0, 30)
	var fast: LaterEffects.Mark = _later().shown()[0]
	_tick_on(3)
	_world.speed = 3
	_tick_on(24, 3)
	assert_eq(fast.faded, 0.0, "at three times the speed, not fading a frame early")
	_tick_on(3, 3)
	assert_gt(fast.faded, 0.0, "and fading once its ticks are up")
	_show_for(LaterEffects.FADE_SECONDS + 2.0 * STEP)
	_world.speed = 1
	assert_eq(_later().marks(), 0, "(gone)")

	# The same hero's same patch, laid twice: a landing lights the nearer, and neither moves.
	var a: float = room.rect.position.x + 2.0
	var b: float = room.rect.end.x - 2.0
	_lay(a, 0.5, 600)
	_lay(b, 0.5, 600)
	var first: LaterEffects.Mark = _later().shown()[0]
	var second: LaterEffects.Mark = _later().shown()[1]
	var spans: Array[Vector2] = [first.span, second.span]
	_land(a, 0.5)
	assert_ne(_later().colour_of(first), knight.dim, "the landing lights the patch it is at")
	assert_eq(_later().colour_of(second), knight.dim, "not the other")
	assert_eq([first.span, second.span] as Array[Vector2], spans, "and neither moves")
	_land(b + 0.2, 0.5)
	assert_ne(_later().colour_of(second), knight.dim, "a landing at the second lights it")
	assert_eq([first.span, second.span] as Array[Vector2], spans, "still where they were laid")
	_later().advance(0.0, true)

	_lay(x, 1.0, 20, Battle.FIRST_SUMMON_ID)
	var area: DeepglowTone = Deepglow.of_area(_sim.expedition.place)
	assert_eq(
		_later().colour_of(_later().shown()[0]), area.dim, "a summon's is in the area's light"
	)
	var monster: int = _sim.expedition.battle.monsters[0].id
	_lay(x, 1.0, 20, monster)
	assert_eq(_later().colour_of(_later().shown()[1]), area.dim, "and a class-less user's")


# --- R2 ------------------------------------------------------------------------


func test_r2_each_landing_bursts() -> void:
	var x: float = _monster_x()
	assert_eq(_bursts().size(), 0, "nothing in the pool yet")
	_lay(x, 1.5, 40)
	assert_eq(_bursts().size(), 0, "laying is no landing")
	_land(x, 1.5)
	assert_eq(_bursts().size(), 1, "one burst for the landing")
	var ring: FxRing = _bursts()[0] as FxRing
	assert_not_null(ring, "a ring, for an effect on the floor")
	assert_almost_eq(ring.position.x, x * World.TILE, 0.5, "at its place")
	var room: LabyrinthChamber = _sim.expedition.chamber()
	var at: float = x * World.TILE
	var walls: float = minf(
		at - room.rect.position.x * World.TILE, room.rect.end.x * World.TILE - at
	)
	var reach: float = maxf(minf(1.5 * World.TILE, walls), LaterEffects.RING_LEAST)
	assert_almost_eq(ring.reach, reach, 0.01, "out to its radius, or the nearer wall")
	_land(x, 1.5)
	assert_eq(_bursts().size(), 2, "one more for the next")

	_hear([_effect(SimEvent.Kind.EFFECT_LANDED, x, 0.0, 0, KNIGHT, &"test_aimed")])
	assert_eq(_bursts().size(), 3, "a flash for one aimed at a fighter")
	var flash: FxParticle = _bursts()[2] as FxParticle
	assert_not_null(flash, "a small flash")
	assert_almost_eq(flash.position.x, x * World.TILE, 0.5, "on the target")
	assert_lt(flash.position.y, WorldPlaces.fight_line(_sim.expedition), "on its body")

	_show_for(2.0)
	assert_eq(_bursts().size(), 0, "none left after the quiet seconds")
	assert_eq(_later().get_parent(), _world, "the marks stand in the world")
	assert_false(_world.effects_layer.is_ancestor_of(_later()), "not on the effects layer")
	assert_eq(_later().z_index, World.EFFECTS_Z, "at its height")
	assert_false(_later().z_as_relative, "absolute")
	assert_true(_later().visibility_layer & WorldGlow.LAYER != 0, "and glowing with it")


# --- R3 ------------------------------------------------------------------------


func test_r3_it_lies_on_the_rooms_floor() -> void:
	_begin_in(Simulation.new(SEED, Labyrinth.Shape.WINDING))
	var room: LabyrinthChamber = _sim.expedition.chamber()
	assert_not_null(room, "the fight is in a room")
	var x: float = _monster_x()
	_lay(x, 60.0, 40)  # wider than any room
	var mark: LaterEffects.Mark = _later().shown()[0]
	assert_eq(mark.floor_y, WorldPlaces.floor_line(room), "it lies on the room's floor")
	assert_almost_eq(mark.span.x, room.rect.position.x * World.TILE, 0.5, "cut at the left wall")
	assert_almost_eq(mark.span.y, room.rect.end.x * World.TILE, 0.5, "and the right")
	var depth: int = _sim.expedition.depth
	var shape: RoomShape = _world.labyrinth_view.shapes(depth).shape_of(room)
	var first: int = floori(mark.span.x / World.TILE)
	var last: int = ceili(mark.span.y / World.TILE) - 1
	assert_lt(first, last, "it spans tiles")
	for column: int in range(first, last + 1):
		var tile := Vector2i(column, room.floor_row())
		assert_true(shape.is_open(tile), "%s, under the mark, is open" % tile)
	var outside: float = room.rect.end.x + 5.0
	_lay(outside, 1.0, 40)
	assert_eq(_later().marks(), 1, "a patch wholly outside the room lays nothing")
	_land(x, 60.0)
	var ring: FxRing = _bursts()[0] as FxRing
	assert_lte(ring.reach, (room.rect.size.x * World.TILE) / 2.0, "the ring keeps to the room")


# --- R4 ------------------------------------------------------------------------


func test_r4_stale_events_and_endings() -> void:
	var x: float = _monster_x()
	var old: SimEvent = _effect(SimEvent.Kind.EFFECT_LAID, x, 1.0, 600)
	old.tick = _sim.tick - World.ANIMATE_TICKS - 1
	var old_landing: SimEvent = _effect(SimEvent.Kind.EFFECT_LANDED, x, 1.0)
	old_landing.tick = old.tick
	_hear([old, old_landing])
	assert_eq(_later().marks(), 0, "no mark for a stale event")
	assert_eq(_bursts().size(), 0, "nor a burst")

	_lay(x, 1.0, 6000)
	assert_eq(_later().marks(), 1, "(a fresh one marks)")
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.health = 0
	var ended: bool = false
	for i: int in 100:
		_frame(1)
		if not _fighting():
			ended = true
			break
	assert_true(ended, "(the fight ended)")
	assert_eq(_later().marks(), 0, "none after the fight ends")

	_into_fight()
	_lay(_monster_x(), 1.0, 6000)
	assert_eq(_later().marks(), 1, "(a mark in the next fight)")
	for fighter: Combatant in _sim.expedition.battle.heroes:
		fighter.health = 0
	var wiped: bool = false
	for i: int in 100:
		_frame(1)
		if _sim.expedition.state == Expedition.State.REVIVING:
			wiped = true
			break
	assert_true(wiped, "(the party was wiped)")
	assert_eq(_later().marks(), 0, "none after a wipe")

	_lay(_room_x(), 1.0, 60000)
	assert_eq(_later().marks(), 1, "(a mark)")
	_frame(World.STALL_TICKS + 2)
	assert_true(_world.catching_up(), "(that frame caught up on a stall)")
	assert_eq(_later().marks(), 0, "none while catching up")


# --- R5 ------------------------------------------------------------------------


func test_r5_no_more_than_twelve() -> void:
	var x: float = _monster_x()
	for i: int in LaterEffects.MAX_MARKS + 1:
		var laid: SimEvent = _effect(SimEvent.Kind.EFFECT_LAID, x, 1.0, 6000, KNIGHT, PATCH, i)
		_hear([laid])
	assert_eq(LaterEffects.MAX_MARKS, 12)
	assert_eq(_later().marks(), 12, "no more than twelve")
	assert_eq(_later().shown()[0].index, 1, "the first went for the thirteenth")
	assert_eq(_later().shown()[11].index, 12, "which is the newest")

	_show_for(0.5)
	var before: int = _later().redraws
	assert_gt(before, 0, "(drawn when laid)")
	for i: int in 10:
		_frame(0)
	assert_eq(_later().redraws, before, "a still mark is not redrawn")
	_hear([_effect(SimEvent.Kind.EFFECT_LANDED, x, 1.0, 0, KNIGHT, PATCH, 12)])
	assert_gt(_later().redraws, before, "a landing redraws it")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_table_of_own_looks_is_empty() -> void:
	assert_true(LaterEffects.OWN.is_empty(), "no ability has a look of its own yet")
	var heard: Array[SimEvent] = []
	var look: Callable = func(world: World, event: SimEvent) -> void:
		assert_eq(world, _world, "it is handed the world")
		heard.append(event)
	_later().own[PATCH] = {1: look}
	var x: float = _monster_x()
	var landing: SimEvent = _effect(SimEvent.Kind.EFFECT_LANDED, x, 1.0, 0, KNIGHT, PATCH, 1)
	_hear([landing])
	assert_eq(heard, [landing] as Array[SimEvent], "the ability's own look is called")
	assert_eq(_bursts().size(), 0, "instead of the plain burst")
	_land(x, 1.0)
	assert_eq(_bursts().size(), 1, "another effect of it keeps the plain one")


# --- R7 ------------------------------------------------------------------------


func test_r7_the_showcase_shows_them() -> void:
	assert_has(Showcase.names(), &"later_effects", "the showcase has the moment")
	var showcase: Showcase = (load(SHOWCASE_SCENE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var world: World = showcase.main.world
	var heard: Array[SimEvent] = []
	world.sim_event.connect(func(event: SimEvent) -> void: heard.append(event))
	showcase.skip_to(&"later_effects")
	var most: int = 0
	while showcase.moment() == &"later_effects" and showcase.elapsed < 60.0:
		showcase.advance(STEP)
		most = maxi(most, world.later_effects.marks())
	var seen: bool = showcase.evidence.get(&"later_effects", false)
	assert_true(seen, "the moment was seen")
	assert_gt(most, 0, "it laid a mark")
	var landed: Dictionary[int, int] = {}
	var ticks: Dictionary[int, bool] = {}
	var user: int = -1
	for event: SimEvent in heard:
		if event.kind == SimEvent.Kind.EFFECT_LANDED and event.ability_id == ShowcaseMoments.LATER:
			landed[event.target_id] = landed.get(event.target_id, 0) + 1
			ticks[event.tick] = true
			user = event.source_id
	var burns: int = landed.get(0, 0)
	var seconds: int = landed.get(1, 0)
	assert_eq(burns, 4, "the patch burns four times")
	assert_eq(seconds, 1, "and a second hit lands")
	assert_lt(user, Expedition.FIRST_MONSTER_ID, "used by a hero")
	var hit: Dictionary[int, bool] = {}
	for event: SimEvent in heard:
		if event.kind == SimEvent.Kind.HIT and event.source_id == user and ticks.has(event.tick):
			hit[event.target_id] = true
	assert_gte(hit.size(), 2, "on two monsters")
