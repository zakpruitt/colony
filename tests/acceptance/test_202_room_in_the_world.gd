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
	var tint: float = sprite.shown_tint()
	var glow: float = sprite.shown_glow()
	var sit: float = sprite.shown_sit()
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
	return _world._sprites


## The bolts in flight.
func _flying() -> Array[Bolt]:
	return _world._bolts
