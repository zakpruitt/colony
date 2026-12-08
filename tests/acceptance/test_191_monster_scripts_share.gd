extends ColonyTest
## Spec 191: the helpers the monster scripts copied from each other have one home each. Nothing
## on screen changes: every monster's script draws the same picture and poses its body the same
## way through an idle second, a walk, a wind-up, a blow and a stun as it did on `dev`.

const FRAME: float = 1.0 / 60.0
## Every this many frames the pose and the picture are written into the fingerprint.
const SAMPLE_EVERY: int = 2
## Each monster's fingerprint (the hash of [method _sequence]'s lines), as on `dev`.
const ON_DEV: Dictionary[StringName, int] = {
	&"bone_lord": 2562245276,
	&"cave_bat": 2287703434,
	&"clay_colossus": 2051398945,
	&"clay_hound": 3753868510,
	&"crystal_beetle": 3938275921,
	&"deep_horror": 2059005743,
	&"deep_maw": 3287972216,
	&"fire_imp": 3877826969,
	&"ghoul": 1889476951,
	&"goblin": 1758321850,
	&"mud_golem": 1608367437,
	&"ogre": 807023024,
	&"skeleton": 3066332710,
	&"slime": 4029791465,
	&"slime_king": 3454861573,
	&"spider": 3798835900,
	&"wraith": 1344559764,
}


func before_each() -> void:
	super()
	CharacterSprite._created = 0


# --- R1 ------------------------------------------------------------------------


func test_r1_every_monster_moves_as_before() -> void:
	var found: Dictionary[StringName, int] = {}
	for id: StringName in Content.monster_ids():
		CharacterSprite._created = 0
		var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
		var lines: PackedStringArray = []
		_sequence(sprite, lines)
		found[id] = "\n".join(lines).hash()
		var pictures: Dictionary[String, bool] = {}
		for i: int in range(1, lines.size(), 2):
			pictures[lines[i]] = true
		assert_gt(pictures.size(), 10, "%s's script draws pieces that move" % id)
	assert_eq(found.size(), 17, "a fingerprint for each of the seventeen monsters")
	var written: Array[String] = []
	for id: StringName in found:
		var expected: int = ON_DEV.get(id, 0)
		assert_eq(found[id], expected, "%s moves and draws as on dev" % id)
		written.append('\t&"%s": %d,' % [id, found[id]])
	if found != ON_DEV:
		gut.p("Fingerprints now:\n" + "\n".join(written))


# --- Helpers -------------------------------------------------------------------


## An idle second, a walk, a wind-up and its blow (one in front, one while walking), then a
## stun as the game gives one (the wind-up lost, then held) and its end, in frames of a sixtieth
## of a second; each [constant SAMPLE_EVERY]th frame's pose and picture written into [param lines].
func _sequence(sprite: CharacterSprite, lines: PackedStringArray) -> void:
	_step_and_note(sprite, 60, lines)
	sprite.play_walk()
	_step_and_note(sprite, 50, lines)
	sprite.play_idle()
	sprite.play_attack(0.6, false)
	_step_and_note(sprite, 90, lines)
	sprite.play_walk()
	sprite.play_attack(0.4, false)
	_step_and_note(sprite, 70, lines)
	sprite.play_idle()
	sprite.play_attack(0.5, false)
	_step_and_note(sprite, 20, lines)
	sprite.cancel_attack()
	sprite.held = true
	_step_and_note(sprite, 40, lines)
	sprite.held = false
	_step_and_note(sprite, 30, lines)


func _step_and_note(sprite: CharacterSprite, count: int, lines: PackedStringArray) -> void:
	for i: int in count:
		sprite.advance(FRAME)
		if i % SAMPLE_EVERY == 0:
			lines.append(_pose_line(sprite))
			lines.append(_picture_line(sprite))


## The body's feet, lean, squash, frame and part turns and nudges, and every part's
## place, turn, offset, scale and whether it shows, to a hundredth; each live bit's kind and
## floored place.
func _pose_line(sprite: CharacterSprite) -> String:
	var body: MonsterBody = sprite.monster.body
	# Not its clocks: a sum of sixtieths of a second written to a thousandth rounded one way on
	# Windows and the other on CI's Linux.
	var line: String = "%s %.2f %s f%d" % [_v(body.shift), body.lean, _v(body.squash), body.frame]
	var keys: Array[String] = []
	for key: StringName in body.turns:
		keys.append(String(key))
	for key: StringName in body.nudges:
		if not body.turns.has(key):
			keys.append(String(key))
	# By name as text: two StringNames compare by where they are stored, which differs by process.
	keys.sort()
	for key: String in keys:
		var nudge: Vector2 = body.nudges.get(StringName(key), Vector2.ZERO)
		line += " %s:%.2f,%s" % [key, body.turns.get(StringName(key), 0.0), _v(nudge)]
	var parts: Array[Sprite2D] = []
	for child: Node in rig_of(sprite).get_children():
		if child is Sprite2D:
			parts.append(child as Sprite2D)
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
	var bits: MonsterBits = sprite.monster.bits
	line += " bits:%d" % bits.count()
	for i: int in bits.count():
		var at: Vector2 = bits.place(i).floor()
		line += " %d@%d,%d" % [bits.kind(i), at.x, at.y]
	return line


## What the script draws of its body now, as a picture: each pixel's last colour, in the order
## of the pixels.
func _picture_line(sprite: CharacterSprite) -> String:
	var moves: MonsterMoves = sprite.monster.moves
	moves.recording = true
	moves.drawn.clear()
	moves.drawn_at.clear()
	moves.draw(sprite.monster.body, null)
	moves.recording = false
	var picture: Dictionary[Vector2, Color] = {}
	for i: int in moves.drawn_at.size():
		picture[moves.drawn_at[i]] = moves.drawn[i]
	var places: Array[Vector2] = []
	places.assign(picture.keys())
	places.sort_custom(
		func(a: Vector2, b: Vector2) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x)
	)
	var line: PackedStringArray = []
	for place: Vector2 in places:
		line.append("%d,%d:%s" % [place.x, place.y, picture[place].to_html()])
	return " ".join(line)


static func _v(value: Vector2) -> String:
	return "%.2f,%.2f" % [value.x, value.y]
