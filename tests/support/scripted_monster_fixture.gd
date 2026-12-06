class_name ScriptedMonsterFixture
extends "res://tests/support/dark_stage_fixture.gd"
## A test of monsters moved by scripts of their own (docs/style-bible.md, "Monsters in Deepglow"):
## what a script records it drew, its bits, a sprite played to just before its blow, how far apart
## two poses are, and three attacks in a row at a monster's own interval. Headless Godot draws
## nothing, so these read the poses, the bits and what a script records.

## The frames the helpers here play, a sixtieth of a second.
const MONSTER_FRAME: float = 1.0 / 60.0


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
	sprite.advance(MONSTER_FRAME)
	sprite.play_attack(windup, false)
	for i: int in roundi(windup / MONSTER_FRAME) - 1:
		sprite.advance(MONSTER_FRAME)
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
	sprite.advance(MONSTER_FRAME)
	var body: MonsterBody = sprite.monster.body
	var most: float = 0.0
	var frames: int = roundi(interval / MONSTER_FRAME)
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
			sprite.advance(MONSTER_FRAME)
			var now: Vector2 = body.figure() * Vector2.ZERO
			var script_now: Vector2 = posed_monster(own, id, body.t, body.u).figure() * Vector2.ZERO
			most = maxf(most, was.distance_to(now) - script_was.distance_to(script_now))
	assert_lte(snappedf(most, 0.01), 3.0, "%s: no jump through three attacks (%.1f)" % [id, most])
	for home: float in homes:
		assert_lte(home, 0.5, "%s: at its rest pose before its next wind-up (%.2f)" % [id, home])
