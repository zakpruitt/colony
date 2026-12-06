extends ColonyTest
## Spec 172: a stunned monster eases to its script's pose at rest and stays there, its pieces
## with it, until the stun ends; a hero keeps the pose it had. Headless Godot draws nothing, so
## these read the rig, the parts, the body a script posed and what a script records it drew.

const FRAME: float = 1.0 / 60.0
## Frames that see a settle through, with one to spare for the sum of the frames' seconds.
const SETTLE_FRAMES: int = ceili(MonsterLife.STUN_SETTLE / FRAME) + 1
const CLOSE: float = 0.01
## Where [method rig_feet] is for a figure standing on the floor: the pivot pixel's bottom.
const FLOOR: float = 1.0


func before_each() -> void:
	super()
	CharacterSprite._created = 0


# --- Helpers -------------------------------------------------------------------


func _lone_monster(id: StringName) -> CharacterSprite:
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
	sprite.advance(FRAME)
	return sprite


## A clay hound in the air of its leap, its blow just landed.
func _leaping_hound() -> CharacterSprite:
	var hound: CharacterSprite = _lone_monster(&"clay_hound")
	hound.play_attack(0.6, false)
	advance_for(hound, 0.7)
	assert_lt(rig_feet(hound).y, -4.0, "(the hound is in the air)")
	assert_eq(hound.monster.frame(), 2, "(in its leaping frame)")
	return hound


## A slime near the top of its hop, still winding up.
func _hopping_slime() -> CharacterSprite:
	var slime: CharacterSprite = _lone_monster(&"slime")
	slime.play_attack(0.65, false)
	advance_for(slime, 0.5)
	assert_lt(rig_feet(slime).y, -6.0, "(the slime is up in its hop)")
	return slime


## Stuns [param sprite] as the game does: its wind-up is lost, then it is held.
func _stun(sprite: CharacterSprite) -> void:
	sprite.cancel_attack()
	sprite.held = true


func _pass_frames(sprite: CharacterSprite, count: int) -> void:
	for i: int in count:
		sprite.advance(FRAME)


## The rig's place and every part's, by name.
func _places(sprite: CharacterSprite) -> Dictionary[String, Transform2D]:
	var found: Dictionary[String, Transform2D] = {"rig": rig_of(sprite).transform}
	for child: Node in rig_of(sprite).get_children():
		var part: Sprite2D = child as Sprite2D
		if part != null:
			found[String(part.name)] = part.transform
	return found


## How far the furthest of the rig and the parts moved between [param before] and [param after].
func _furthest(
	before: Dictionary[String, Transform2D], after: Dictionary[String, Transform2D]
) -> float:
	var most: float = 0.0
	for key: String in before:
		most = maxf(most, before[key].origin.distance_to(after[key].origin))
	return most


## The pose a script of [param sprite]'s kind gives at rest, on the sprite's own clock.
func _rest_of(sprite: CharacterSprite, id: StringName) -> MonsterBody:
	var rest: MonsterBody = posed_monster(MonsterMoves.of(id), id, sprite.monster.body.t, 0.0)
	rest.area = sprite.monster.body.area
	rest.light = sprite.monster.body.light
	return rest


## [param sprite]'s body stands as [param rest] does, and its rig where that pose puts it.
func _assert_at_rest(sprite: CharacterSprite, rest: MonsterBody, what: String) -> void:
	var body: MonsterBody = sprite.monster.body
	var near := Vector2(CLOSE, CLOSE)
	assert_almost_eq(body.shift, rest.shift, near, "%s: its shift is the rest pose's" % what)
	assert_almost_eq(body.lean, rest.lean, CLOSE, "%s: its lean" % what)
	assert_almost_eq(body.squash, rest.squash, near, "%s: its squash" % what)
	assert_eq(body.frame, rest.frame, "%s: its drawn frame" % what)
	assert_eq(sprite.monster.frame(), rest.frame, "%s: the frame showing" % what)
	var keys: Dictionary[StringName, bool] = {}
	for key: StringName in body.turns.keys() + rest.turns.keys() + body.nudges.keys():
		keys[key] = true
	for key: StringName in keys:
		var turn: float = body.turns.get(key, 0.0)
		var rest_turn: float = rest.turns.get(key, 0.0)
		assert_almost_eq(turn, rest_turn, CLOSE, "%s: %s's turn" % [what, key])
		var nudge: Vector2 = body.nudges.get(key, Vector2.ZERO)
		var rest_nudge: Vector2 = rest.nudges.get(key, Vector2.ZERO)
		assert_almost_eq(nudge, rest_nudge, near, "%s: %s's nudge" % [what, key])
	var rig: Transform2D = rig_of(sprite).transform
	var wanted: Transform2D = rest.figure()
	assert_almost_eq(rig.origin, wanted.origin, near, "%s: the rig stands there" % what)
	assert_almost_eq(rig.x, wanted.x, near, "%s: leaned and squashed so" % what)
	assert_almost_eq(rig.y, wanted.y, near, "%s: leaned and squashed so" % what)


## What [param moves] draws for [param body], as "x,y colour" lines in the order drawn.
func _recorded_pieces(moves: MonsterMoves, body: MonsterBody) -> PackedStringArray:
	moves.recording = true
	moves.drawn.clear()
	moves.drawn_at.clear()
	moves.draw(body, null)
	moves.recording = false
	var found: PackedStringArray = []
	for index: int in moves.drawn.size():
		found.append("%s %s" % [moves.drawn_at[index], moves.drawn[index].to_html()])
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_a_stunned_monster_eases_to_rest() -> void:
	var caught: Dictionary[StringName, CharacterSprite] = {
		&"clay_hound": _leaping_hound(), &"slime": _hopping_slime()
	}
	for id: StringName in caught:
		var sprite: CharacterSprite = caught[id]
		var from: Vector2 = rig_feet(sprite)
		var clock: float = sprite.monster.body.t
		_stun(sprite)
		var half: int = roundi(MonsterLife.STUN_SETTLE / FRAME / 2.0)
		_pass_frames(sprite, half)
		var rest: MonsterBody = _rest_of(sprite, id)
		var to: Vector2 = rest.figure() * Vector2(0.5, 1.0)
		var part_way: Vector2 = rig_feet(sprite)
		assert_gt(part_way.distance_to(from), 1.0, "%s: half-way it has left its pose" % id)
		assert_gt(part_way.distance_to(to), 1.0, "%s: and has not reached its rest" % id)
		assert_lt(part_way.distance_to(to), from.distance_to(to), "%s: but is nearer it" % id)
		_pass_frames(sprite, SETTLE_FRAMES - half)
		_assert_at_rest(sprite, rest, "%s after STUN_SETTLE" % id)
		assert_almost_eq(rig_feet(sprite).y, FLOOR, CLOSE, "%s: on the floor" % id)
		assert_false(sprite.monster.body.attacking, "%s: not attacking" % id)
		var settled: Dictionary[String, Transform2D] = _places(sprite)
		var moved: bool = false
		for i: int in 60:
			sprite.advance(FRAME)
			moved = moved or _places(sprite) != settled
		assert_false(moved, "%s: nothing moves in the next second" % id)
		assert_eq(sprite.monster.body.t, clock, "%s: its own clock stopped where it was" % id)

	var bat: CharacterSprite = _lone_monster(&"cave_bat")
	bat.play_attack(0.5, false)
	advance_for(bat, 0.48)
	var height: float = bat.monster.hover()
	assert_gt(height, 10.0, "(a bat floats)")
	assert_gt(rig_feet(bat).y, -height + 8.0, "(the bat has swooped down)")
	_stun(bat)
	_pass_frames(bat, SETTLE_FRAMES)
	var hung: MonsterBody = _rest_of(bat, &"cave_bat")
	_assert_at_rest(bat, hung, "the bat")
	assert_almost_eq(
		rig_of(bat).transform.origin.y, roundf(hung.shift.y) - height, CLOSE, "at its hover height"
	)
	assert_lt(rig_feet(bat).y, -height + 5.0, "not on the floor, nor down where it swooped")

	var walker: CharacterSprite = _lone_monster(&"slime")
	walker.play_walk()
	var lifted: bool = false
	for i: int in 120:
		walker.advance(FRAME)
		lifted = rig_feet(walker).y < FLOOR - 2.0
		if lifted:
			break
	assert_true(lifted, "(a walking slime is up in its step)")
	_stun(walker)
	_pass_frames(walker, SETTLE_FRAMES)
	assert_almost_eq(rig_feet(walker).y, FLOOR, CLOSE, "stunned mid-step, it comes down")


# --- R2 ------------------------------------------------------------------------


func test_r2_its_pieces_come_with_it() -> void:
	var wraith: CharacterSprite = _lone_monster(&"wraith")
	var own: MonsterMoves = wraith.monster.moves
	var body: MonsterBody = wraith.monster.body
	wraith.play_attack(0.7, false)
	advance_for(wraith, 0.6)
	assert_gt(WraithMoves.flare(body), 0.5, "(its lamp has flared)")
	_stun(wraith)
	wraith.advance(FRAME)
	var resting: PackedStringArray = _recorded_pieces(
		MonsterMoves.of(&"wraith"), _rest_of(wraith, &"wraith")
	)
	assert_gt(resting.size(), 10, "(a wraith at rest draws its lamp and tatters)")
	assert_ne(_recorded_pieces(own, body), resting, "a frame in, its pieces are still on their way")
	_pass_frames(wraith, SETTLE_FRAMES)
	assert_eq(
		_recorded_pieces(own, body), resting, "settled, its pieces are those of the rest pose"
	)
	assert_almost_eq(WraithMoves.flare(body), 0.0, CLOSE, "its lamp no longer flares")
	advance_for(wraith, 0.5)
	assert_eq(_recorded_pieces(own, body), resting, "and they stay so")

	var bits: MonsterBits = wraith.monster.bits
	bits.clear()
	wraith.held = false
	wraith.advance(FRAME)
	body.shed(MonsterMoves.Bit.GOO, Vector2(0.0, -30.0), Vector2.ZERO, 0.6)
	assert_eq(bits.count(), 1, "(free, it sheds)")
	wraith.held = true
	wraith.advance(FRAME)
	var fell_from: Vector2 = bits.place(0)
	body.shed(MonsterMoves.Bit.GOO, Vector2(0.0, -30.0), Vector2.ZERO, 5.0)
	assert_eq(bits.count(), 1, "no bit begins while it is stunned")
	advance_for(wraith, 0.2)
	assert_eq(bits.count(), 1, "nor from its script as it rests")
	assert_gt(bits.place(0).y, fell_from.y, "the bit in the air falls on")
	advance_for(wraith, 0.6)
	assert_eq(bits.count(), 0, "and is gone when its life is")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_hit_does_not_wake_it() -> void:
	var hound: CharacterSprite = _leaping_hound()
	var material: ShaderMaterial = rig_of(hound).material as ShaderMaterial
	_stun(hound)
	_pass_frames(hound, SETTLE_FRAMES)
	var rest: MonsterBody = _rest_of(hound, &"clay_hound")
	var asked: int = hound.monster.poses
	var stood: Vector2 = rig_feet(hound)
	hound.play_hit()
	hound.advance(0.02)
	var flash: float = material.get_shader_parameter("flash")
	assert_eq(flash, 1.0, "a hit flashes it white")
	assert_lt(rig_feet(hound).x, stood.x, "and knocks it back")
	advance_for(hound, CharacterSprite.HIT_TIME + 0.1)
	assert_eq(hound.monster.poses, asked, "its script is not asked")
	_assert_at_rest(hound, rest, "after the hit")
	watch_signals(hound)
	hound.play_death()
	hound.advance(0.02)
	flash = material.get_shader_parameter("flash")
	assert_eq(flash, 1.0, "a death during the stun pops white")
	advance_for(hound, CharacterSprite.DEATH_TIME + 0.1)
	assert_signal_emitted(hound, "died", "and plays out")
	assert_false(hound.visible, "and it is gone")
	assert_eq(hound.monster.poses, asked, "dead, its script is not asked")


# --- R4 ------------------------------------------------------------------------


func test_r4_it_picks_up_cleanly() -> void:
	var caught: Dictionary[StringName, CharacterSprite] = {
		&"clay_hound": _leaping_hound(), &"slime": _hopping_slime()
	}
	for id: StringName in caught:
		var sprite: CharacterSprite = caught[id]
		var clock: float = sprite.monster.body.t
		_stun(sprite)
		advance_for(sprite, 0.5)
		var stunned: Dictionary[String, Transform2D] = _places(sprite)
		sprite.held = false
		sprite.advance(FRAME)
		var jump: float = _furthest(stunned, _places(sprite))
		assert_lte(jump, 1.0, "%s: no part jumps more than a pixel as the stun ends" % id)
		var body: MonsterBody = sprite.monster.body
		assert_almost_eq(body.t, clock + FRAME, 0.0001, "%s: its clock runs on from there" % id)
		assert_eq(body.u, 0.0, "%s: asked again from rest" % id)
		var highest: float = FLOOR
		var largest: float = 0.0
		var last: Dictionary[String, Transform2D] = _places(sprite)
		for i: int in 120:
			sprite.advance(FRAME)
			highest = minf(highest, rig_feet(sprite).y)
			largest = maxf(largest, _furthest(last, _places(sprite)))
			last = _places(sprite)
		assert_gt(highest, FLOOR - 3.0, "%s: the attack the stun broke does not come back" % id)
		assert_lte(largest, 1.5, "%s: and it idles on with no jump" % id)
		assert_almost_eq(body.t, clock + 121.0 * FRAME, 0.001, "%s: on its own clock" % id)

	var brief: CharacterSprite = _leaping_hound()
	_stun(brief)
	_pass_frames(brief, 3)
	var before: Dictionary[String, Transform2D] = _places(brief)
	brief.held = false
	var worst: float = 0.0
	for i: int in 30:
		brief.advance(FRAME)
		worst = maxf(worst, _furthest(before, _places(brief)))
		before = _places(brief)
	assert_lte(worst, 4.0, "a stun that ends before it has settled eases on, no snap")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_stunned_hero_is_as_before() -> void:
	var knight: CharacterSprite = autofree(CharacterSprite.for_hero(&"knight"))
	knight.advance(FRAME)
	var rest: Dictionary[String, Transform2D] = _places(knight)
	knight.play_attack(0.4, false)
	advance_for(knight, 0.3)
	var caught: Dictionary[String, Transform2D] = _places(knight)
	assert_ne(caught, rest, "(the knight has drawn back)")
	knight.cancel_attack()
	knight.held = true
	knight.advance(FRAME)
	var held: Dictionary[String, Transform2D] = _places(knight)
	assert_eq(held, caught, "a stunned hero keeps the pose it had")
	var moved: bool = false
	for i: int in 60:
		knight.advance(FRAME)
		moved = moved or _places(knight) != held
	assert_false(moved, "and stands in it for the whole stun")
	assert_null(knight.monster, "(a hero has no monster's life)")


# --- R6 ------------------------------------------------------------------------


func test_r6_a_resting_stun_asks_nothing() -> void:
	var hound: CharacterSprite = _leaping_hound()
	var asked: int = hound.monster.poses
	_stun(hound)
	_pass_frames(hound, SETTLE_FRAMES)
	var settling: int = hound.monster.poses - asked
	assert_gt(settling, 0, "its script is asked while it settles")
	assert_lte(settling, SETTLE_FRAMES, "once a frame, and no longer than STUN_SETTLE")
	asked = hound.monster.poses
	advance_for(hound, 2.0)
	assert_eq(hound.monster.poses, asked, "at rest, poses does not rise")
	hound.held = false
	hound.advance(FRAME)
	assert_eq(hound.monster.poses, asked + 1, "until the stun ends")

	var idle: CharacterSprite = _lone_monster(&"slime")
	advance_for(idle, 0.5)
	asked = idle.monster.poses
	var stood: Dictionary[String, Transform2D] = _places(idle)
	idle.held = true
	advance_for(idle, 1.0)
	assert_eq(idle.monster.poses, asked, "one stunned at rest is not asked at all")
	assert_eq(_places(idle), stood, "it is where its rest pose had it")
