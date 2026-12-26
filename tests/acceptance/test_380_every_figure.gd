extends ScriptedMonsterFixture
## Spec 380, R5: every hero and every monster stands, moves and is drawn as on record ([Recorded]),
## whatever was made before it. A change meant to move them takes the record again.

## Seconds a frame. No count of them is a round time, as a count of sixtieths is: there a piece's
## place sits on the edge between two pixels, and the last bit of a sum of frames, which another
## machine rounds otherwise, would pick the pixel.
const FRAME: float = 0.0163
## Every this many frames the figure is written down.
const EVERY: int = 3
## Frames by which every mark a blow leaves is over.
const PLAYED_OUT: int = 95
## Seconds from a move's start to its blow, and the frames it is watched for.
const LEAD: float = 0.3
const MOVE_FRAMES: int = 45

# --- R5 ------------------------------------------------------------------------


func test_r5_every_figure_moves_as_recorded() -> void:
	for id: StringName in Content.hero_class_ids() + Content.monster_ids():
		assert_as_recorded(id, _whole_play(id))


func test_r5_every_move_is_posed_as_recorded() -> void:
	for id: StringName in Content.hero_class_ids():
		var sprite: CharacterSprite = _made_first(id)
		var notes: PackedStringArray = []
		for skill: StringName in Content.hero_class(id).abilities:
			sprite.play_move(Content.ability(skill).move, LEAD, 10.0, 1.0, skill)
			_write_down(sprite, MOVE_FRAMES, notes)
		for move: StringName in CharacterMoves.RECOVER.keys() + CharacterMoves.LOOPS.keys():
			sprite.play_move(move, LEAD)
			_write_down(sprite, MOVE_FRAMES, notes)
			sprite.play_move(&"", 0.0)
		assert_as_recorded("%s's moves" % id, "\n".join(notes))


## What is worked out from a figure's drawing: the box it fills at rest, how high it ever reaches,
## and a hero's head as the windows show it.
func test_r5_every_figure_is_the_size_recorded() -> void:
	for id: StringName in Content.hero_class_ids() + Content.monster_ids():
		var sprite: CharacterSprite = _made_first(id)
		sprite.advance(FRAME)
		SpriteBounds._reaches.erase(sprite.look.sheet_path)
		var reach: float = as_first_sprite(SpriteBounds.reach.bind(sprite), 0)
		var found: Array = [SpriteBounds.box_of(sprite), snappedf(reach, 0.01)]
		if Content.hero_class_ids().has(id):
			found.append(HeroPortrait.of(id).get_image().get_data().hex_encode().md5_text())
		assert_as_recorded("%s's size" % id, found)


# --- Helpers -------------------------------------------------------------------


## The hero or monster [param id], made as the first sprite of the process, so that its phase is the
## same whatever ran before.
func _made_first(id: StringName) -> CharacterSprite:
	CharacterSprite._created = 0
	var is_hero: bool = Content.hero_class_ids().has(id)
	return autofree(CharacterSprite.for_hero(id) if is_hero else CharacterSprite.for_monster(id))


## [param id] through all a figure does, written down: rest, a walk, a wind-up lost, a blow and one
## on the move with their marks played out, a hit, a stun as the game gives one (the wind-up lost,
## then held), sitting, a guardian's gathering and death.
func _whole_play(id: StringName) -> String:
	var sprite: CharacterSprite = _made_first(id)
	var notes: PackedStringArray = []
	_write_down(sprite, 60, notes)
	sprite.play_walk()
	_write_down(sprite, 50, notes)
	sprite.play_idle()
	sprite.play_attack(0.4, false)
	_write_down(sprite, 12, notes)
	sprite.cancel_attack()
	_write_down(sprite, 20, notes)
	sprite.set_facing(-1)
	sprite.play_attack(0.5, true)
	_write_down(sprite, 31 + PLAYED_OUT, notes)
	sprite.play_walk()
	sprite.play_attack(0.3, false)
	_write_down(sprite, 19 + PLAYED_OUT, notes)
	sprite.play_idle()
	sprite.play_hit()
	_write_down(sprite, 20, notes)
	sprite.play_attack(0.5, false)
	_write_down(sprite, 20, notes)
	sprite.cancel_attack()
	sprite.held = true
	_write_down(sprite, 20, notes)
	sprite.play_hit()
	_write_down(sprite, 20, notes)
	sprite.held = false
	sprite.set_facing(1)
	_write_down(sprite, 10, notes)
	sprite.sitting = true
	_write_down(sprite, 25, notes)
	sprite.sitting = false
	_write_down(sprite, 20, notes)
	sprite.play_move(CharacterMoves.GATHER, 0.6)
	_write_down(sprite, 60, notes)
	sprite.play_death()
	_write_down(sprite, 60, notes)
	return "\n".join(notes)


## Plays [param sprite] for [param frames], writing each [constant EVERY]th into [param notes].
static func _write_down(sprite: CharacterSprite, frames: int, notes: PackedStringArray) -> void:
	for i: int in frames:
		sprite.advance(FRAME)
		if i % EVERY == 0:
			notes.append(_pose_of(sprite))
			if sprite.monster != null:
				notes.append(_body_of(sprite.monster.body))
				notes.append(_picture_of(sprite.monster))


## The rig's shift, turn and scale, the facing, and every part's place, turn, offset, scale and
## whether it shows, to a hundredth.
static func _pose_of(sprite: CharacterSprite) -> String:
	var rig: Node2D = rig_of(sprite)
	var mirror: Node2D = sprite.get_node("Mirror") as Node2D
	var line: PackedStringArray = [
		"%s %s %s" % [sprite.visible, _n(mirror.scale.x), _where(rig)],
	]
	var parts: Array[Sprite2D] = []
	parts.assign(rig.get_children().filter(func(child: Node) -> bool: return child is Sprite2D))
	# By name as text: two StringNames compare by where they are stored, which differs by process.
	parts.sort_custom(
		func(a: Sprite2D, b: Sprite2D) -> bool: return String(a.name) < String(b.name)
	)
	for part: Sprite2D in parts:
		line.append("%s:%s %s %s" % [part.name, _where(part), _v(part.offset), part.visible])
	return " ".join(line)


## A monster's own pose, that its script draws by: its feet, lean, squash, frame, and the turn and
## nudge of each part of it.
static func _body_of(body: MonsterBody) -> String:
	# Not its clocks: a sum of frames is rounded one way on Windows and another on CI's Linux.
	var stance: Array = [_v(body.shift), _n(body.lean), _v(body.squash), body.frame]
	var line: String = "%s %s %s f%d" % stance
	var parts: Dictionary[String, bool] = {}
	for part: StringName in body.turns.keys() + body.nudges.keys():
		parts[String(part)] = true
	var names: Array[String] = parts.keys()
	names.sort()
	for part: String in names:
		var nudge: Vector2 = body.nudges.get(StringName(part), Vector2.ZERO)
		var turn: float = body.turns.get(StringName(part), 0.0)
		line += " %s:%s,%s" % [part, _n(turn), _v(nudge)]
	return line


## What [param monster]'s script draws of it now, each pixel's last colour, and its live bits.
static func _picture_of(monster: MonsterLife) -> String:
	var line: PackedStringArray = []
	var picture: Dictionary[Vector2, Color] = _drawn_now(monster.moves, monster.body)
	monster.moves.recording = false
	var places: Array[Vector2] = picture.keys()
	places.sort_custom(
		func(a: Vector2, b: Vector2) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x)
	)
	for place: Vector2 in places:
		line.append("%d,%d:%s" % [place.x, place.y, picture[place].to_html()])
	for i: int in monster.bits.count():
		var at: Vector2 = monster.bits.place(i).floor()
		line.append("%d@%d,%d" % [monster.bits.kind(i), at.x, at.y])
	return " ".join(line)


static func _where(node: Node2D) -> String:
	return "%s %s %s" % [_v(node.position), _n(node.rotation), _v(node.scale)]


static func _v(value: Vector2) -> String:
	return "%s,%s" % [_n(value.x), _n(value.y)]


static func _n(value: float) -> String:
	return Recorded.decimal(value, 2)
