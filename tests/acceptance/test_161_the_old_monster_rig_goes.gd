extends ColonyTest
## Spec 161: the four body plans every monster moved by before it had a script of its own are
## gone. Nothing on screen changes: every hero class and every monster poses as it did on `dev`
## through the same seeded sequence, and a monster with no script is an error, not a blob.

const FRAME: float = 1.0 / 60.0
## Every this many frames the pose is written into the fingerprint.
const SAMPLE_EVERY: int = 3
## Each figure's fingerprint (the hash of its poses through [method _sequence]), as on `dev`.
const ON_DEV: Dictionary[StringName, int] = {
	&"bard": 400055738,
	&"cleric": 3243791704,
	&"knight": 1313341973,
	&"mage": 3857458709,
	&"ranger": 3525478373,
	&"rogue": 3152388518,
	&"tinker": 2010954404,
	&"witch_doctor": 1321278424,
	&"bone_lord": 536335676,
	&"cave_bat": 1143135729,
	&"clay_colossus": 2953630629,
	&"clay_hound": 4147447797,
	&"crystal_beetle": 2057224968,
	&"deep_horror": 3782843303,
	&"deep_maw": 309742639,
	&"fire_imp": 4106016715,
	&"ghoul": 191082355,
	&"goblin": 1885575199,
	&"mud_golem": 1839005825,
	&"ogre": 2634279489,
	&"skeleton": 1234738261,
	&"slime": 2319939492,
	&"slime_king": 3073553153,
	&"spider": 2691258600,
	&"wraith": 1789844204,
}
const MADE_UP: StringName = &"no_such_monster"


func before_each() -> void:
	super()
	CharacterSprite._created = 0


# --- R1 ------------------------------------------------------------------------


func test_r1_every_figure_poses_as_before() -> void:
	var found: Dictionary[StringName, int] = {}
	for class_id: StringName in Content.hero_class_ids():
		CharacterSprite._created = 0
		found[class_id] = _fingerprint(CharacterSprite.for_hero(class_id))
	for id: StringName in Content.monster_ids():
		CharacterSprite._created = 0
		found[id] = _fingerprint(CharacterSprite.for_monster(id))
	assert_eq(found.size(), ON_DEV.size(), "a fingerprint for every hero class and monster")
	var written: Array[String] = []
	for key: StringName in found:
		var expected: int = ON_DEV.get(key, 0)
		assert_eq(found[key], expected, "%s poses as on dev" % key)
		written.append('\t&"%s": %d,' % [key, found[key]])
	if found != ON_DEV:
		gut.p("Fingerprints now:\n" + "\n".join(written))


# --- R3 ------------------------------------------------------------------------


func test_r3_a_monster_must_have_a_script() -> void:
	for id: StringName in Content.monster_ids():
		assert_not_null(MonsterMoves.of(id), "%s has its script" % id)
	var sprite: CharacterSprite = CharacterSprite.for_monster(MADE_UP)
	assert_null(sprite, "no sprite for a monster with no script")
	assert_push_error("%s has no script" % MADE_UP)
	assert_push_error_count(1)


# --- Helpers -------------------------------------------------------------------


## The hash of [param sprite]'s poses through [method _sequence]. Each is made as the first
## sprite of the process, so its phase is the same whatever ran before.
func _fingerprint(sprite: CharacterSprite) -> int:
	autofree(sprite)
	var poses: PackedStringArray = []
	_sequence(sprite, poses)
	return "\n".join(poses).hash()


## Rest, walk, wind-up, cancel, attack, a strike while walking, hit, stun, sitting and death, in
## frames of a sixtieth of a second, each [constant SAMPLE_EVERY]th pose written into [param poses].
func _sequence(sprite: CharacterSprite, poses: PackedStringArray) -> void:
	_step_and_note(sprite, 30, poses)
	sprite.play_walk()
	_step_and_note(sprite, 40, poses)
	sprite.play_idle()
	_step_and_note(sprite, 20, poses)
	sprite.play_attack(0.4, false)
	_step_and_note(sprite, 12, poses)
	sprite.cancel_attack()
	_step_and_note(sprite, 20, poses)
	sprite.set_facing(-1)
	sprite.play_attack(0.3, true)
	_step_and_note(sprite, 45, poses)
	sprite.play_walk()
	sprite.play_attack(0.2, false)
	_step_and_note(sprite, 40, poses)
	sprite.play_idle()
	sprite.play_hit()
	_step_and_note(sprite, 20, poses)
	sprite.held = true
	_step_and_note(sprite, 10, poses)
	sprite.play_hit()
	_step_and_note(sprite, 15, poses)
	sprite.held = false
	sprite.set_facing(1)
	_step_and_note(sprite, 10, poses)
	sprite.sitting = true
	_step_and_note(sprite, 25, poses)
	sprite.sitting = false
	_step_and_note(sprite, 20, poses)
	sprite.play_death()
	_step_and_note(sprite, 30, poses)


func _step_and_note(sprite: CharacterSprite, count: int, poses: PackedStringArray) -> void:
	for i: int in count:
		sprite.advance(FRAME)
		if i % SAMPLE_EVERY == 0:
			poses.append(_pose_line(sprite))


## The rig's shift, turn and scale, the facing, and every part's place, turn, offset and whether
## it shows, to a hundredth; a monster's drawn frame too.
func _pose_line(sprite: CharacterSprite) -> String:
	var rig: Node2D = rig_of(sprite)
	var mirror: Node2D = sprite.get_node("Mirror") as Node2D
	var line: String = (
		"%s %s %.2f %s %.2f"
		% [sprite.visible, _v(rig.position), rig.rotation, _v(rig.scale), mirror.scale.x]
	)
	if sprite.monster != null:
		line += " f%d" % sprite.monster.frame()
	var parts: Array[Sprite2D] = []
	for child: Node in rig.get_children():
		if child is Sprite2D:
			parts.append(child as Sprite2D)
	# By name as text: two StringNames compare by where they are stored, which differs by process.
	parts.sort_custom(
		func(a: Sprite2D, b: Sprite2D) -> bool: return String(a.name) < String(b.name)
	)
	for part: Sprite2D in parts:
		line += (
			" %s:%s,%.2f,%s,%s,%s"
			% [
				part.name,
				_v(part.position),
				part.rotation,
				_v(part.offset),
				_v(part.scale),
				part.visible
			]
		)
	return line


static func _v(value: Vector2) -> String:
	return "%.2f,%.2f" % [value.x, value.y]
