extends PlayFixture
## Spec 202: the cast, the bolts, a sprite's looks, its seat and its sheet's hulls are classes of
## their own, and nothing the game shows changes.

## The stage the full party fights on: deep enough that a fight lasts and a status is seen.
const DEEP: int = 32
const RICH: int = 1_000_000
const KNIGHT: int = 1
## The id a first recruit takes.
const RECRUIT: int = 5
## Frames played on after a moment is reached, so what it started is seen through.
const AFTER: int = 90

## What the stretch has shown so far.
var _seen: Dictionary[String, int] = {}
## The most sprites and bolts in the world in one frame of the stretch.
var _most_sprites: int = 0
var _most_bolts: int = 0


func before_each() -> void:
	super()
	CharacterSprite._created = 0
	_seen = {}
	_most_sprites = 0
	_most_bolts = 0


# --- R1 ------------------------------------------------------------------------


func test_r1_the_world_shows_what_it_did() -> void:
	var class_id: StringName = add_recruit_class()
	var sim: Simulation = _full_party()
	sim.set_auto_push(false)
	for field: String in ["depth", "last_stable_depth", "deepest_depth", "target_depth"]:
		sim.expedition.set(field, DEEP)
	_show(sim, true)
	# As the tree orders a frame: the world, the dark around the party, then the effects.
	_frame_parts.push_front(_world.ambience.advance)

	# A fight: monsters wait in the room ahead, a ranged hero's bolts fly, a monster dies.
	assert_true(_note_until(SimEvent.Kind.ENCOUNTER_ENDED), "a fight is won")
	assert_gt(_times("waiting"), 0, "monsters waited in a room ahead")
	assert_gt(_times("waiting unseen"), 0, "and others where the stage is still black")
	assert_gt(_times("bolt"), 0, "bolts flew")
	assert_gt(_times("monster died"), 0, "a monster died")

	# A hero falls in the next fight, and the others win it.
	assert_true(_note_until(SimEvent.Kind.ENCOUNTER_STARTED, 0), "the next fight starts")
	var fallen: bool = false
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		var battle: Battle = sim.expedition.battle
		if not fallen and battle != null and battle.combatant(KNIGHT) != null:
			battle.combatant(KNIGHT).health = 1
		var events: Array[SimEvent] = _note_frame()
		fallen = fallen or _times("hero died") > 0
		if _has(events, SimEvent.Kind.ENCOUNTER_ENDED):
			break
	_note_frames(AFTER)
	assert_gt(_times("hero died"), 0, "a hero fell in it")
	assert_not_null(_world.character(KNIGHT), "the fallen hero is still in the world")

	# The party rests, and a hero on the bench comes down for one of the four.
	sim.party.gold = RICH
	sim.party.set_resource(&"glowcaps", 50)
	ArtifactFinds._find(sim.expedition, class_id, KNIGHT)
	sim.roster.recruit(class_id)
	_play_frame()
	for hero: Hero in sim.party.heroes:
		hero.health = maxi(mini(hero.health, 1), 0)
	sim.expedition._start_rest()
	_note_frames(AFTER)
	assert_gt(_times("sat"), 0, "the heroes sat at the camp")
	sim.roster.swap(RECRUIT, sim.party.heroes[1].id)
	assert_true(_note_until(SimEvent.Kind.HERO_FIELDED), "the recruit comes down")
	assert_not_null(_world.character(RECRUIT), "the recruit has a sprite")

	# The party falls, lies there and stands again.
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		if sim.expedition.state == Expedition.State.TRAVELLING:
			break
		_note_frame()
	_note_frames(AFTER)
	_wipe(sim)
	assert_true(_note_until(SimEvent.Kind.PARTY_REVIVED), "the party is revived")
	assert_gt(_times("wiped"), 0, "it was wiped")
	for hero: Hero in sim.party.heroes:
		assert_false(_world.character(hero.id).is_dead(), "hero %d stands again" % hero.id)

	# It goes on to the next stage.
	var stage: int = _world.shown_stage()
	before_guardian(sim, sim.expedition.depth, 2.0, true, true)
	var crossed: bool = false
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		_note_frame()
		if _world.shown_stage() != stage and _world.crossing.darkness() <= 0.0:
			crossed = true
			break
	_note_frames(AFTER)
	assert_true(crossed, "the world shows the next stage")

	# And to another area.
	sim.expedition.travel.open[&"claypits"] = true
	sim.set_destination(&"claypits", 1)
	assert_true(_note_until(SimEvent.Kind.AREA_CHANGED), "the party arrives in another area")
	assert_eq(_world.labyrinth_view.area, &"claypits", "the world shows it")

	assert_gt(_times("tinted"), 0, "a status washed a sprite")
	assert_gt(_times("lit"), 0, "a wind-up lit a sprite")
	assert_gt(_most_sprites, sim.party.heroes.size(), "monsters stood beside the heroes")
	assert_gt(_most_bolts, 0, "bolts were in flight")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_cast_holds_who_stands() -> void:
	var sim: Simulation = _full_party()
	sim.set_auto_push(false)
	for field: String in ["depth", "last_stable_depth", "deepest_depth", "target_depth"]:
		sim.expedition.set(field, DEEP)
	_show(sim, true)
	var made: Array[WeakRef] = []
	var checks: Array[int] = [0]

	assert_true(_cast_until(SimEvent.Kind.ENCOUNTER_ENDED, made, checks), "a fight is won")
	assert_gt(_times("monsters"), 0, "monsters stood in the world as it was fought")
	_wipe(sim)
	assert_true(_cast_until(SimEvent.Kind.PARTY_REVIVED, made, checks), "the party is revived")
	var stage: int = _world.shown_stage()
	before_guardian(sim, sim.expedition.depth, 2.0, true, true)
	# The world is freed just after the change of stage, while the sprites of the stage left are
	# still the cast's, out of the tree, being freed a few a sync.
	var outside: int = 0
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		_cast_frame(made, checks)
		outside = _outside_tree().size()
		if _world.shown_stage() != stage and outside > 0:
			break
	assert_ne(_world.shown_stage(), stage, "the world shows the next stage")
	assert_gt(outside, 0, "the cast holds sprites outside the tree as the world is freed")
	assert_gt(checks[0], 100, "the world was looked over through the stretch")
	assert_gt(made.size(), 4, "the cast made monsters as well as the heroes")
	for sprite: CharacterSprite in _outside_tree():
		_note_made(made, sprite)

	remove_child(_world)
	_world.free()
	var left: int = 0
	for sprite: WeakRef in made:
		if sprite.get_ref() != null:
			left += 1
	assert_eq(left, 0, "no sprite the cast made is left when the world is freed")


## Plays frames, looking over the cast in each, until an event of [param kind] is told.
func _cast_until(kind: SimEvent.Kind, made: Array[WeakRef], checks: Array[int]) -> bool:
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		if _has(_cast_frame(made, checks), kind):
			return true
	return false


## Plays a frame; every sprite under the world is then one the cast answers for (no hero leaves
## the four in this stretch, so none fades out), and each, with those the cast holds outside the
## tree, is noted in [param made]; [param checks] counts the frames looked over.
func _cast_frame(made: Array[WeakRef], checks: Array[int]) -> Array[SimEvent]:
	var events: Array[SimEvent] = _play_frame()
	if _frames_played % 4 != 0 and events.is_empty():
		return events
	checks[0] += 1
	var answered: Dictionary[CharacterSprite, bool] = {}
	for id: int in _world.cast.sprites:
		answered[_world.cast.sprites[id]] = true
		if id >= Expedition.FIRST_MONSTER_ID:
			_see("monsters")
	var under: Array[Node] = _world.find_children("*", "CharacterSprite", true, false)
	var strays: int = 0
	for node: Node in under:
		var sprite: CharacterSprite = node as CharacterSprite
		if not answered.has(sprite):
			strays += 1
		_note_made(made, sprite)
	for sprite: CharacterSprite in _outside_tree():
		_note_made(made, sprite)
	assert_eq(strays, 0, "every sprite under the world is the cast's (tick %d)" % _sim.tick)
	assert_eq(under.size(), answered.size(), "and the cast answers for none other")
	return events


## The sprites the cast holds outside the tree: made for the stage ahead, and of the stage left.
func _outside_tree() -> Array[CharacterSprite]:
	var outside: Array[CharacterSprite] = []
	outside.assign(_world.cast.ahead._made.values())
	outside.append_array(_world.cast.ahead._leaving)
	return outside


static func _note_made(made: Array[WeakRef], sprite: CharacterSprite) -> void:
	if not made.any(func(seen: WeakRef) -> bool: return seen.get_ref() == sprite):
		made.append(weakref(sprite))


# --- R3 ------------------------------------------------------------------------


func test_r3_a_bolt_flies_and_lands() -> void:
	var sim: Simulation = _full_party()
	sim.set_auto_push(false)
	for field: String in ["depth", "last_stable_depth", "deepest_depth", "target_depth"]:
		sim.expedition.set(field, DEEP)
	_show(sim)
	var bolt: Bolt = null
	var shooter: int = -1
	var target: int = -1
	var lands: int = -1
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		for event: SimEvent in _play_frame():
			var ranged: bool = _world.cast.ranges.get(event.source_id, 0.0) > Battle.MELEE_REACH
			if event.kind == SimEvent.Kind.PROJECTILE_LAUNCHED and ranged and bolt == null:
				shooter = event.source_id
				target = event.target_id
				lands = event.tick + event.amount
				bolt = _world.bolts.flying.back()
		if bolt != null:
			break
	assert_not_null(bolt, "a ranged hero shot")
	var aim := Vector2(0, -World.AIM_HEIGHT)
	var from: Vector2 = _world.character(shooter).position + aim
	assert_almost_eq(bolt.from, from, Vector2.ONE, "it leaves its shooter, as it stood")
	assert_eq(bolt.target_id, target, "at its target")
	assert_true(bolt.get_parent() == _world.effects_layer, "on the effects layer")
	var arrived_tick: int = -1
	var hit_tick: int = -1
	for i: int in 10 * Simulation.TICKS_PER_SECOND * FRAMES_PER_TICK:
		for event: SimEvent in _play_frame():
			if event.kind == SimEvent.Kind.HIT and event.source_id == shooter and hit_tick < 0:
				hit_tick = event.tick
		if arrived_tick < 0 and is_instance_valid(bolt) and bolt.arrived():
			arrived_tick = _sim.tick
			assert_eq(bolt.position, bolt.to, "it is at its target as it arrives")
		if hit_tick >= 0 and not is_instance_valid(bolt):
			break
	assert_eq(hit_tick, lands, "its hit is told on the tick it was due")
	assert_eq(arrived_tick, lands, "the bolt arrives on the tick of the hit")
	assert_false(is_instance_valid(bolt), "and is gone after")
	assert_eq(_world.bolts.flying.size(), _world.effects_layer.get_child_count(), "none astray")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_look_is_worked_out_once() -> void:
	var sprite: CharacterSprite = CharacterSprite.for_hero(&"knight")
	add_child_autofree(sprite)
	sprite.set_process(false)
	var burn := Color(1.0, 0.4, 0.1)
	sprite.look.set_status(burn, 0.5, 1.0)
	sprite.look.set_glow(Color.WHITE, 0.1)
	var before: int = sprite.look.writes
	for i: int in 30:
		# As a frame gives them: the statuses' look again, and a wind-up's that pulses.
		sprite.look.set_status(burn, 0.5, 1.0)
		sprite.look.set_glow(Color.WHITE, 0.2 + 0.01 * i)
		sprite.advance(STEP)
	assert_eq(sprite.look.writes - before, 30, "once a frame with a status and a glow both on")

	sprite.visible = false
	before = sprite.look.writes
	var posed: int = sprite.posed
	for i: int in 30:
		sprite.look.set_status(burn, 0.5 if i < 15 else 0.0, 1.0)
		sprite.look.set_glow(Color.WHITE, 0.5 + 0.01 * i)
		sprite.advance(STEP)
	assert_eq(sprite.look.writes, before, "none for a sprite out of sight")
	assert_eq(sprite.posed, posed, "nor is it posed")
	sprite.visible = true
	assert_eq(sprite.look.writes, before + 1, "the look kept is handed once as it shows")
	var figure: ShaderMaterial = sprite.look.figure
	var glow: float = figure.get_shader_parameter("glow")
	assert_almost_eq(glow, 0.79, 0.0001, "its last glow")
	var tint: float = figure.get_shader_parameter("tint_share")
	assert_eq(tint, 0.0, "and its last tint")


# --- Helpers -------------------------------------------------------------------


## How many times the stretch has shown [param what].
func _times(what: String) -> int:
	return _seen.get(what, 0)


func _see(what: String) -> void:
	_seen[what] = _times(what) + 1


## Plays and notes frames until an event of [param kind] is told, then [param after] more;
## false when none was told in five minutes.
func _note_until(kind: SimEvent.Kind, after: int = AFTER) -> bool:
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		if _has(_note_frame(), kind):
			_note_frames(after)
			return true
	return false


func _note_frames(count: int) -> void:
	for i: int in count:
		_note_frame()


## Plays a frame and notes what the world shows after it.
func _note_frame() -> Array[SimEvent]:
	var events: Array[SimEvent] = _play_frame()
	for event: SimEvent in events:
		match event.kind:
			SimEvent.Kind.DIED:
				var who: String = (
					"monster" if event.source_id >= Expedition.FIRST_MONSTER_ID else "hero"
				)
				_see(who + " died")
			SimEvent.Kind.PARTY_WIPED:
				_see("wiped")
	var sprites: Dictionary[int, CharacterSprite] = _world.cast.sprites
	for id: int in sprites:
		_note_sprite(id, sprites[id])
	var bolts: Array[Bolt] = _world.bolts.flying
	if not bolts.is_empty():
		_see("bolt")
	_most_sprites = maxi(_most_sprites, sprites.size())
	_most_bolts = maxi(_most_bolts, bolts.size())
	return events


## Notes whether sprite [param id] is washed, lit or sat, and, for a monster out of a fight,
## whether it waits seen.
func _note_sprite(id: int, sprite: CharacterSprite) -> void:
	var tint: float = sprite.look.shown_tint()
	var glow: float = sprite.look.shown_glow()
	var sit: float = sprite.seat.shown()
	if tint > 0.0:
		_see("tinted")
	if glow > 0.0:
		_see("lit")
	if sit >= 1.0:
		_see("sat")
	if id >= Expedition.FIRST_MONSTER_ID and _sim.expedition.battle == null:
		_see("waiting" if sprite.visible else "waiting unseen")
