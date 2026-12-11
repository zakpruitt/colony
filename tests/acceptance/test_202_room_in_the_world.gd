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
## The stretch's fingerprint, a moment each (the hash of every frame's line in it), as on `dev`
## before the cast, the bolts and the looks moved.
const ON_DEV: Dictionary[String, int] = {
	"a fight": 276899190,
	"a hero falls": 160886656,
	"a swap at camp": 2246660794,
	"a wipe": 758252707,
	"another stage": 3646188799,
	"another area": 3784009045,
}

## A line a frame of the moment being played, and what the stretch has shown so far.
var _lines: PackedStringArray = []
var _seen: Dictionary[String, int] = {}
## The most sprites and bolts in the world in one frame of the stretch.
var _most_sprites: int = 0
var _most_bolts: int = 0
## The reaches measured before this test, given back after it.
var _reaches_kept: Dictionary[String, float] = {}
var _uncounted_kept: Dictionary[String, bool] = {}


func before_each() -> void:
	super()
	# A reach first asked for counts as a sprite made, which moves the phases of those made after:
	# each test starts with none measured, as in a fresh process, whatever ran before it.
	_reaches_kept = SpriteBounds._reaches.duplicate()
	_uncounted_kept = SpriteBounds._uncounted.duplicate()
	SpriteBounds.drop_unfinished()
	SpriteBounds._reaches.clear()
	SpriteBounds._uncounted.clear()
	CharacterSprite._created = 0
	_lines = []
	_seen = {}
	_most_sprites = 0
	_most_bolts = 0


func after_each() -> void:
	SpriteBounds.drop_unfinished()
	SpriteBounds._reaches.assign(_reaches_kept)
	SpriteBounds._uncounted.assign(_uncounted_kept)
	super()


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
	var found: Dictionary[String, int] = {}

	# A fight: monsters wait in the room ahead, a ranged hero's bolts fly, a monster dies.
	assert_true(_note_until(SimEvent.Kind.ENCOUNTER_ENDED), "a fight is won")
	found["a fight"] = _moment_hash()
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
	found["a hero falls"] = _moment_hash()
	assert_gt(_times("hero died"), 0, "a hero fell in it")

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
	found["a swap at camp"] = _moment_hash()
	assert_not_null(_world.character(RECRUIT), "the recruit has a sprite")

	# The party falls, lies there and stands again.
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		if sim.expedition.state == Expedition.State.TRAVELLING:
			break
		_note_frame()
	_note_frames(AFTER)
	_wipe(sim)
	assert_true(_note_until(SimEvent.Kind.PARTY_REVIVED), "the party is revived")
	found["a wipe"] = _moment_hash()
	assert_gt(_times("wiped"), 0, "it was wiped")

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
	found["another stage"] = _moment_hash()

	# And to another area.
	sim.expedition.travel.open[&"claypits"] = true
	sim.set_destination(&"claypits", 1)
	assert_true(_note_until(SimEvent.Kind.AREA_CHANGED), "the party arrives in another area")
	found["another area"] = _moment_hash()
	assert_eq(_world.labyrinth_view.area, &"claypits", "the world shows it")

	assert_gt(_times("tinted"), 0, "a status washed a sprite")
	assert_gt(_times("lit"), 0, "a wind-up lit a sprite")
	var written: Array[String] = []
	for moment: String in found:
		written.append('\t"%s": %d,' % [moment, found[moment]])
		var expected: int = ON_DEV.get(moment, 0)
		assert_eq(found[moment], expected, "%s is shown as on dev" % moment)
	if found != ON_DEV:
		gut.p("Fingerprints now:\n" + "\n".join(written))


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
	var crossed: bool = false
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		_cast_frame(made, checks)
		if _world.shown_stage() != stage and _world.crossing.darkness() <= 0.0:
			crossed = true
			break
	assert_true(crossed, "the world shows the next stage")
	assert_gt(checks[0], 100, "the world was looked over through the stretch")
	assert_gt(made.size(), 4, "the cast made monsters as well as the heroes")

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


## Plays a frame; every sprite under the world is then one the cast answers for, and each is
## noted in [param made]; [param checks] counts the frames looked over.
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
		if not made.any(func(seen: WeakRef) -> bool: return seen.get_ref() == sprite):
			made.append(weakref(sprite))
	assert_eq(strays, 0, "every sprite under the world is the cast's (tick %d)" % _sim.tick)
	assert_eq(under.size(), answered.size(), "and the cast answers for none other")
	return events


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


## Plays a frame and writes what the world shows after it into the moment's lines.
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
	var sprites: Dictionary[int, CharacterSprite] = _sprites()
	var ids: Array[int] = sprites.keys()
	ids.sort()
	var line: PackedStringArray = []
	for id: int in ids:
		line.append("%d %s" % [id, _sprite_line(id, sprites[id])])
	var bolts: Array[Bolt] = _flying()
	for bolt: Bolt in bolts:
		line.append("bolt %s" % _spot(bolt.position))
	if not bolts.is_empty():
		_see("bolt")
	_most_sprites = maxi(_most_sprites, ids.size())
	_most_bolts = maxi(_most_bolts, bolts.size())
	line.append("camera %s" % _spot(_world.camera.position))
	_lines.append(" | ".join(line))
	return events


## The hash of the lines noted since the last one asked for.
func _moment_hash() -> int:
	var found: int = "\n".join(_lines).hash()
	_lines = []
	return found


## Sprite [param id]'s place, whether and how far it shows, its tint, glow and seat, and its pose:
## the rig's shift, turn and scale, the facing, and each part's place, turn, offset and whether
## it shows, to a hundredth; a monster's drawn frame too.
func _sprite_line(id: int, sprite: CharacterSprite) -> String:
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
	var rig: Node2D = rig_of(sprite)
	var mirror: Node2D = sprite.get_node("Mirror") as Node2D
	var line: String = (
		"%s %s %.2f t%.2f g%.2f s%.2f %s %.2f %s %.2f"
		% [
			_spot(sprite.position),
			sprite.visible,
			sprite.modulate.a,
			tint,
			glow,
			sit,
			_spot(rig.position),
			rig.rotation,
			_spot(rig.scale),
			mirror.scale.x,
		]
	)
	if sprite.monster != null:
		line += " f%d" % sprite.monster.frame()
	for child: Node in rig.get_children():
		var part: Sprite2D = child as Sprite2D
		if part != null:
			line += (
				" %s:%s,%.2f,%s,%s"
				% [part.name, _spot(part.position), part.rotation, _spot(part.offset), part.visible]
			)
	return line


static func _spot(value: Vector2) -> String:
	return "%.2f,%.2f" % [value.x, value.y]


## Every sprite the world moves, by id.
func _sprites() -> Dictionary[int, CharacterSprite]:
	return _world.cast.sprites


## The bolts in flight.
func _flying() -> Array[Bolt]:
	return _world.bolts.flying
