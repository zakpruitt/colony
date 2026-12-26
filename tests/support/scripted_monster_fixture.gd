class_name ScriptedMonsterFixture
extends "res://tests/support/dark_stage_fixture.gd"
## A test of monsters moved by scripts of their own (docs/style-bible.md, "Monsters in Deepglow"):
## what a script records it drew, its bits, a sprite played to just before its blow, how far apart
## two poses are, and three attacks in a row at a monster's own interval. Headless Godot draws
## nothing, so these read the poses, the bits and what a script records.
##
## What every monster holds is one test over all of them (test_380_every_monster); a script on
## this fixture tests the moves its own monsters make.

const MONSTERS: String = CharacterSprite.MONSTERS_DIR


## Each sprite's phase comes from how many were made before it: every test starts from the first.
func before_each() -> void:
	super()
	CharacterSprite._created = 0


## Part [param part] of [param sheet] as it is drawn, by itself.
static func _part_image(sheet: PixelSheet, part: StringName) -> Image:
	return _drawn_part(sheet.part(part))


## The picture [param texture] shows of the atlas it is cut from.
static func _drawn_part(texture: Texture2D) -> Image:
	var atlas: AtlasTexture = texture as AtlasTexture
	var image: Image = SpriteBounds.image_of(atlas.atlas).duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	return image.get_region(Rect2i(atlas.region))


## What [param moves] draws of [param body] now, place by place, with its colour.
static func _drawn_now(moves: MonsterMoves, body: MonsterBody) -> Dictionary[Vector2, Color]:
	moves.recording = true
	moves.drawn.clear()
	moves.drawn_at.clear()
	moves.draw(body, null)
	var found: Dictionary[Vector2, Color] = {}
	for i: int in moves.drawn_at.size():
		found[moves.drawn_at[i]] = moves.drawn[i]
	return found


## What [param moves] draws of [param body] [param age] seconds later, on its own clock and its
## blow's.
static func _drawn_later(
	moves: MonsterMoves, body: MonsterBody, age: float
) -> Dictionary[Vector2, Color]:
	var now: float = body.t
	var since: float = body.struck
	body.t += age
	body.struck += age
	var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
	body.t = now
	body.struck = since
	return drawn


## [param id]'s sprite with its wind-up of [param windup] played to a frame before its blow; the
## bits it holds are cleared.
func _before_blow(id: StringName, windup: float) -> CharacterSprite:
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
	sprite.advance(STEP)
	sprite.play_attack(windup, false)
	for i: int in roundi(windup / STEP) - 1:
		sprite.advance(STEP)
	sprite.monster.bits.clear()
	return sprite


## How many of [param sprite]'s bits are of [param kind].
static func _bits_of(sprite: CharacterSprite, kind: MonsterMoves.Bit) -> int:
	var found: int = 0
	for i: int in sprite.monster.bits.count():
		found += 1 if sprite.monster.bits.kind(i) == kind else 0
	return found


## How far apart two poses are: their shifts, leans, squashes and part turns, summed.
static func _pose_apart(one: MonsterBody, other: MonsterBody) -> float:
	var apart: float = one.shift.distance_to(other.shift) + absf(one.lean - other.lean)
	apart += one.squash.distance_to(other.squash) * 10.0
	var keys: Dictionary[StringName, bool] = {}
	for key: StringName in one.turns:
		keys[key] = true
	for key: StringName in other.turns:
		keys[key] = true
	for key: StringName in keys:
		var mine: float = one.turns.get(key, 0.0)
		var theirs: float = other.turns.get(key, 0.0)
		apart += absf(mine - theirs)
	return apart


## [param id] attacking three times, a wind-up of [param windup] every [param interval] seconds:
## its feet never move more than 3 pixels in a frame beyond what its script's own pose moves, and
## before each next wind-up they stand at its rest pose.
func _check_three_attacks(id: StringName, windup: float, interval: float) -> void:
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
	var own: MonsterMoves = MonsterMoves.of(id)
	sprite.advance(STEP)
	var body: MonsterBody = sprite.monster.body
	var most: float = 0.0
	var frames: int = roundi(interval / STEP)
	var homes: Array[float] = []
	for attack: int in 3:
		if attack > 0:
			# How far its feet stand from where its script poses them at rest, then.
			var rest: MonsterBody = posed_monster(own, id, body.t, 0.0)
			homes.append((body.figure() * Vector2.ZERO).distance_to(rest.figure() * Vector2.ZERO))
		sprite.play_attack(windup, false)
		for i: int in frames:
			var was: Vector2 = body.figure() * Vector2.ZERO
			var script_was: Vector2 = posed_monster(own, id, body.t, body.u).figure() * Vector2.ZERO
			sprite.advance(STEP)
			var now: Vector2 = body.figure() * Vector2.ZERO
			var script_now: Vector2 = posed_monster(own, id, body.t, body.u).figure() * Vector2.ZERO
			most = maxf(most, was.distance_to(now) - script_was.distance_to(script_now))
	assert_lte(snappedf(most, 0.01), 3.0, "%s: no jump through three attacks (%.1f)" % [id, most])
	for home: float in homes:
		assert_lte(home, 0.5, "%s: at its rest pose before its next wind-up (%.2f)" % [id, home])


## The places of [param drawn] in [param colours].
static func _in(drawn: Dictionary[Vector2, Color], colours: Array[Color]) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for at: Vector2 in drawn:
		if colours.has(drawn[at]):
			found.append(at)
	return found


## How far toward the side it faces, in world pixels, each lit pixel [param id]'s script draws
## [param after] seconds after its blow lies from its feet, facing [param facing].
func _lit_ahead_after_blow(id: StringName, facing: int, after: float) -> PackedFloat32Array:
	var sprite: CharacterSprite = CharacterSprite.for_monster(id)
	add_child_autofree(sprite)
	sprite.set_process(false)
	sprite.position = Vector2(200, 200)
	sprite.set_facing(facing)
	sprite.advance(STEP)
	var life: MonsterLife = sprite.monster
	sprite.play_attack(0.4, false)
	for i: int in 120:
		if life.body.struck < INF:
			break
		sprite.advance(STEP)
	advance_for(sprite, after)
	var drawn: Dictionary[Vector2, Color] = _drawn_now(life.moves, life.body)
	var lit: Array[Color] = [life.body.light.colour, life.body.light.hot]
	# The script draws through the mirror, as MonsterLife._draw sets it.
	var place: Transform2D = (
		life.get_global_transform() * (sprite.get_node("Mirror") as Node2D).transform
	)
	var ahead: PackedFloat32Array = []
	for at: Vector2 in _in(drawn, lit):
		var world: Vector2 = place * (at + Vector2(0.5, 0.5))
		ahead.append((world.x - sprite.global_position.x) * facing)
	return ahead


## The mean of [param values], 0 for none.
static func _mean(values: PackedFloat32Array) -> float:
	var sum: float = 0.0
	for value: float in values:
		sum += value
	return sum / maxi(values.size(), 1)


## [param id]'s blow falls where its figure is furthest forward: a fiftieth of a second before
## and after it, posed at [param t], it stands further back.
func _check_furthest_at_blow(id: StringName, t: float = 0.0) -> void:
	var moves: MonsterMoves = MonsterMoves.of(id)
	var blow: MonsterBody = posed_monster(moves, id, t, 2.0)
	for step: float in [-0.02, 0.02]:
		var near: MonsterBody = posed_monster(moves, id, t, 2.0 + step)
		assert_lt(near.shift.x, blow.shift.x, "%s furthest forward at the blow (%.2f)" % [id, step])
