extends "res://tests/support/scripted_monster_fixture.gd"
## Spec 154: the fire imp, the crystal beetle, the deep horror and the Deep Maw brought in as the
## world sheet draws them, each moved by a script of its own. Headless Godot draws nothing, so these
## read the poses, the bits and what a script records it drew.

# --- Helpers -------------------------------------------------------------------


## How many of [param drawn]'s places are between [param inner] and [param outer] pixels from
## [param middle].
static func _ring_count(
	drawn: Dictionary[Vector2, Color], middle: Vector2, inner: float, outer: float
) -> int:
	var found: int = 0
	for at: Vector2 in drawn:
		var far: float = (at + Vector2(0.5, 0.5)).distance_to(middle + Vector2(0.5, 0.5))
		found += 1 if far >= inner and far <= outer else 0
	return found


## How many of [param drawn]'s places lie within a pixel of the segment [param from] to [param to].
static func _on_segment(drawn: Dictionary[Vector2, Color], from: Vector2, to: Vector2) -> int:
	var found: int = 0
	for at: Vector2 in drawn:
		var point: Vector2 = Geometry2D.get_closest_point_to_segment(at, from, to)
		found += 1 if point.distance_to(at) <= 1.0 else 0
	return found


# --- R2 ------------------------------------------------------------------------


func test_r2_each_lands_on_the_blow() -> void:
	# The imp's ball leaves it at the blow, not a frame before.
	var imp: CharacterSprite = _before_blow(&"fire_imp", 0.4)
	var own: FireImpMoves = imp.monster.moves as FireImpMoves
	assert_eq(imp.monster.body.struck, INF, "no ball before the blow")
	imp.advance(STEP - 0.005)
	assert_eq(_ball_ahead(own, imp.monster.body), 0, "and none drawn 0.005 s before it")
	imp.advance(0.01)
	assert_eq(imp.monster.body.struck, 0.0, "the ball leaves at the blow")
	assert_gt(_ball_ahead(own, imp.monster.body), 4, "and is drawn flying from it")
	# The beetle's lunge and the Maw's snap: furthest forward at the blow.
	for id: StringName in [&"crystal_beetle", &"deep_maw"]:
		_check_furthest_at_blow(id, 1.5 * PI / 5.0)
	# The horror's eyes are all open as its halo begins at the blow.
	var horror: CharacterSprite = _before_blow(&"deep_horror", 0.7)
	var eyes: DeepHorrorMoves = horror.monster.moves as DeepHorrorMoves
	var middle: Vector2 = horror.monster.body.shift.round() + DeepHorrorMoves.HALO_AT
	middle.y -= DeepHorrorMoves.HOVER
	var before: Dictionary[Vector2, Color] = _drawn_now(eyes, horror.monster.body)
	var unringed: int = _ring_count(before, middle, 7.0, 8.5)
	horror.advance(STEP * 1.5)
	assert_eq(horror.monster.body.struck, 0.0, "the horror's blow lands")
	var at_blow: Dictionary[Vector2, Color] = _drawn_now(eyes, horror.monster.body)
	var ringed: int = _ring_count(at_blow, middle, 7.0, 8.5)
	assert_gt(ringed, unringed + 20, "its halo begins at the blow, not a frame before")
	assert_eq(eyes.open_eyes(horror.monster.body), 6, "every small eye open at the blow")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_fire_imp() -> void:
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(&"fire_imp"))
	assert_eq(sprite.monster.hover(), 10.0, "it rests 10 up")
	var moves := FireImpMoves.new()
	var frames: Dictionary[int, bool] = {}
	for step: int in 20:
		frames[posed_monster(moves, &"fire_imp", step * 0.03, 0.0).frame] = true
	assert_eq(frames.size(), 2, "its wings beat between two frames")
	var feet: Array[Vector2] = []
	for t: float in [0.5 * PI / 2.3, 1.5 * PI / 2.3]:
		var body: MonsterBody = posed_monster(moves, &"fire_imp", t, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var foot: Vector2 = body.at_pixel(&"head", FireImpMoves.FLAME)
		assert_true(drawn.has(foot), "the flame stands on its head")
		assert_true(drawn.has(foot + Vector2(0.0, -2.0)), "a tongue of fire above it")
		feet.append(foot - body.at_pixel(&"body", FireImpMoves.HAND))
	assert_ne(feet[0], feet[1], "and follows the head as it turns")
	# The ball gathers at its hand.
	var sizes: Array[int] = []
	for u: float in [1.6, 1.85]:
		var body: MonsterBody = posed_monster(moves, &"fire_imp", 0.0, u)
		var hand: Vector2 = body.at_pixel(&"body", FireImpMoves.HAND)
		var size: int = 0
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		for at: Vector2 in drawn:
			size += 1 if at.distance_to(hand) <= 3.0 else 0
		sizes.append(size)
		assert_eq(
			drawn.get(hand, Color.TRANSPARENT) as Color, body.light.hot, "a hot core at %.2f" % u
		)
	assert_gt(sizes[0], 0, "a disc at its hand")
	assert_gt(sizes[1], sizes[0], "that swells")
	# At the blow it flies forward and down.
	var imp: CharacterSprite = _before_blow(&"fire_imp", 0.4)
	var own: FireImpMoves = imp.monster.moves as FireImpMoves
	imp.advance(STEP * 1.5)
	var struck: MonsterBody = imp.monster.body
	var places: Array[Vector2] = []
	for age: float in [0.0, 0.2]:
		var drawn: Dictionary[Vector2, Color] = _drawn_later(own, struck, age)
		var sum := Vector2.ZERO
		var count: int = 0
		for at: Vector2 in drawn:
			if drawn[at] == struck.light.hot and at.x >= struck.shift.x + 6.0 and at.y > -18.0:
				sum += at
				count += 1
		assert_gt(count, 4, "a ball %.1f s after the blow" % age)
		places.append(sum / maxi(count, 1))
	assert_gt(places[1].x, places[0].x + 10.0, "further forward a moment later")
	assert_gt(places[1].y, places[0].y, "and lower")
	assert_true(own.flying(struck), "flying")
	struck.t += FireImpMoves.BALL_LIFE + 0.01
	struck.struck += FireImpMoves.BALL_LIFE + 0.01
	assert_false(own.flying(struck), "for about half a second")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_crystal_beetle() -> void:
	var moves := CrystalBeetleMoves.new()
	var light: DeepglowTone = Deepglow.of_area(&"mossy_hollow")
	var tip_lit: int = 0
	var lit_alone: Dictionary[int, bool] = {}
	var steps: int = 300
	for step: int in steps:
		var body: MonsterBody = posed_monster(moves, &"crystal_beetle", step * 0.01, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var tip: Vector2 = body.at_pixel(&"body", CrystalBeetleMoves.HORN_TIP)
		if drawn.get(tip, Color.TRANSPARENT) == light.hot and drawn.has(tip + Vector2(0, -1)):
			tip_lit += 1
		var lit: Array[int] = []
		for i: int in CrystalBeetleMoves.SHARDS.size():
			var shard: Vector2 = body.at_pixel(&"body", CrystalBeetleMoves.SHARDS[i])
			if drawn.get(shard, Color.TRANSPARENT) == light.hot:
				lit.append(i)
		assert_lte(lit.size(), 1, "one shard twinkles at a time (%.2f)" % (step * 0.01))
		if lit.size() == 1:
			lit_alone[lit[0]] = true
	assert_gt(tip_lit, 0, "the horn's tip twinkles at times")
	assert_lt(tip_lit, steps / 2, "and not always")
	assert_eq(lit_alone.size(), 4, "each of the four shards in turn")
	# The charge: every twinkle on and the horn's edge hot before the blow.
	var wound: MonsterBody = posed_monster(moves, &"crystal_beetle", 0.0, 1.85)
	var charged: Dictionary[Vector2, Color] = _drawn_now(moves, wound)
	for shard: Vector2i in CrystalBeetleMoves.SHARDS + [CrystalBeetleMoves.HORN_TIP]:
		var lit_now: Color = charged.get(wound.at_pixel(&"body", shard), Color.TRANSPARENT)
		assert_eq(lit_now, light.hot, "%s lit in the charge" % shard)
	for i: int in CrystalBeetleMoves.EDGE:
		var edge: Vector2i = CrystalBeetleMoves.HORN_EDGE + Vector2i(-i, i)
		var hot: Color = charged.get(wound.at_pixel(&"body", edge), Color.TRANSPARENT)
		assert_eq(hot, light.hot, "the horn's edge hot (%d)" % i)
	var still: float = 1.5 * PI / 5.0
	var lunge: MonsterBody = posed_monster(moves, &"crystal_beetle", still, 2.0)
	assert_almost_eq(lunge.shift.x, 15.0, 0.01, "15 forward at the blow")
	# Dust as it lunges, then rays and a halo at the horn.
	var beetle: CharacterSprite = autofree(CharacterSprite.for_monster(&"crystal_beetle"))
	beetle.advance(STEP)
	beetle.play_attack(0.5, false)
	var dust: int = 0
	var own: CrystalBeetleMoves = beetle.monster.moves as CrystalBeetleMoves
	while beetle.monster.body.struck == INF:
		beetle.advance(STEP)
		dust = maxi(dust, _bits_of(beetle, MonsterMoves.Bit.SHARD))
	assert_eq(dust, CrystalBeetleMoves.DUST, "dust behind it")
	var struck: MonsterBody = beetle.monster.body
	var horn: Vector2 = struck.shift.round() + CrystalBeetleMoves.HALO_AT
	var at_blow: Dictionary[Vector2, Color] = _drawn_now(own, struck)
	assert_gt(_ring_count(at_blow, horn, 4.0, 5.5), 12, "a halo at the horn")
	var later: Dictionary[Vector2, Color] = _drawn_later(own, struck, 0.1)
	var from: Vector2 = struck.shift.round() + CrystalBeetleMoves.RAY_FROM
	for i: int in CrystalBeetleMoves.RAYS:
		var length: float = 10.0 + 2.0 * i
		var spread: float = 1.0 - (1.0 - 0.25) * (1.0 - 0.25)
		var origin: Vector2 = from + CrystalBeetleMoves.ray_speed(i) * 0.1
		var way: Vector2 = CrystalBeetleMoves.ray_way(i)
		var near: Vector2 = origin + way * length * spread * 0.8
		var far: Vector2 = origin + way * length * (0.3 + spread)
		assert_gte(_on_segment(later, near, far), 3, "ray %d" % i)


# --- R5 ------------------------------------------------------------------------


func test_r5_the_deep_horror() -> void:
	var moves := DeepHorrorMoves.new()
	var light: DeepglowTone = Deepglow.of_area(&"mossy_hollow")
	var rest: MonsterBody = posed_monster(moves, &"deep_horror", 0.4, 0.0)
	var later: MonsterBody = posed_monster(moves, &"deep_horror", 0.9, 0.0)
	var angles: Dictionary[float, bool] = {}
	for part: StringName in DeepHorrorMoves.TENTACLES:
		angles[snappedf(rest.turns[part], 0.1)] = true
		assert_ne(rest.turns[part], later.turns[part], "%s sways" % part)
	assert_eq(angles.size(), 4, "four tentacles at different angles")
	var pupils: Array[Vector2] = []
	for t: float in [0.5 * PI / 0.8, 1.5 * PI / 0.8]:
		var body: MonsterBody = posed_monster(moves, &"deep_horror", t, 0.0)
		var eye: Vector2 = body.at_pixel(&"body", DeepHorrorMoves.EYE)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var sum := Vector2.ZERO
		var count: int = 0
		for at: Vector2 in drawn:
			if drawn[at] == Deepglow.colour(&"fill") and at.distance_to(eye) <= 3.0:
				sum += at
				count += 1
		assert_gt(count, 0, "a pupil in the big eye")
		pupils.append(sum / maxi(count, 1))
		assert_eq(
			drawn.get(eye + Vector2(0, 3), Color.TRANSPARENT) as Color, light.colour, "a pale disc"
		)
	assert_ne(pupils[0], pupils[1], "the pupil looks about")
	var fewest: int = 6
	for step: int in 100:
		var body: MonsterBody = posed_monster(moves, &"deep_horror", step * 0.05, 0.0)
		fewest = mini(fewest, moves.open_eyes(body))
	assert_lt(fewest, 6, "the small eyes are not all open at rest")
	# The attack: every eye open, the tentacles drawing together, a halo and six rays at the blow.
	var spread_rest: float = 0.0
	var spread_attack: float = 0.0
	for step: int in 60:
		var t: float = step * 0.07
		var idle: MonsterBody = posed_monster(moves, &"deep_horror", t, 0.0)
		var open: MonsterBody = posed_monster(moves, &"deep_horror", t, 1.9)
		assert_eq(moves.open_eyes(open), 6, "every small eye open")
		spread_rest += _spread(idle)
		spread_attack += _spread(open)
	assert_lt(spread_attack, spread_rest - 60.0 * 2.0, "the tentacles' tips nearer each other")
	var dull_at: MonsterBody = posed_monster(moves, &"deep_horror", 0.4, 0.0)
	var dull: int = _hot_near(
		_drawn_now(moves, dull_at), dull_at.at_pixel(&"body", DeepHorrorMoves.EYE)
	)
	var bright: MonsterBody = posed_monster(moves, &"deep_horror", 0.4, 1.9)
	var lit: int = _hot_near(
		_drawn_now(moves, bright), bright.at_pixel(&"body", DeepHorrorMoves.EYE)
	)
	assert_gt(lit, dull, "the big eye brightens")
	var horror: CharacterSprite = _before_blow(&"deep_horror", 0.7)
	var own: DeepHorrorMoves = horror.monster.moves as DeepHorrorMoves
	horror.advance(STEP * 1.5)
	var struck: MonsterBody = horror.monster.body
	var from: Vector2 = struck.shift.round() + DeepHorrorMoves.RAY_FROM
	from.y -= DeepHorrorMoves.HOVER
	var shown: Dictionary[Vector2, Color] = _drawn_later(own, struck, 0.1)
	var rays: int = 0
	for i: int in DeepHorrorMoves.RAYS:
		var way: Vector2 = DeepHorrorMoves.ray_way(i)
		var origin: Vector2 = from + way * 60.0 * 0.1
		if _on_segment(shown, origin + way * 2.0, origin + way * 14.0) >= 3:
			rays += 1
		assert_gt(way.x, 0.0, "ray %d fans forward" % i)
	assert_eq(rays, 6, "six rays")


## How far apart the deep horror's tentacles' tips are in [param body], rightmost less leftmost.
static func _spread(body: MonsterBody) -> float:
	var tips: Array[Vector2i] = [
		Vector2i(27, 33), Vector2i(21, 35), Vector2i(15, 35), Vector2i(9, 33)
	]
	var least: float = INF
	var most: float = -INF
	for i: int in tips.size():
		var tip: Vector2 = body.at_pixel(DeepHorrorMoves.TENTACLES[i], tips[i])
		least = minf(least, tip.x)
		most = maxf(most, tip.x)
	return most - least


## How many of [param drawn]'s places within 3 pixels of [param middle] are hot.
static func _hot_near(drawn: Dictionary[Vector2, Color], middle: Vector2) -> int:
	var hot: Color = Deepglow.of_area(&"mossy_hollow").hot
	var found: int = 0
	for at: Vector2 in drawn:
		found += 1 if drawn[at] == hot and at.distance_to(middle) <= 3.0 else 0
	return found


# --- R6 ------------------------------------------------------------------------


func test_r6_the_deep_maw() -> void:
	var moves := DeepMawMoves.new()
	var unposed := MonsterBody.new(null, MonsterMoves.sheet_of(&"deep_maw"), moves.hover())
	unposed.light = Deepglow.of_area(&"ember_deep")
	assert_true(_drawn_now(moves, unposed).is_empty(), "drawn before its first pose: no stalk")
	var light: DeepglowTone = Deepglow.of_area(&"mossy_hollow")
	var sunk: MonsterBody = posed_monster(moves, &"deep_maw", 0.0, 0.0)
	assert_eq(sunk.shift.round().y, 3.0, "its feet 3 below the floor")
	var frames: Dictionary[int, bool] = {}
	var lure: Dictionary[int, bool] = {}
	var strands: Dictionary[int, bool] = {}
	for step: int in 400:
		var body: MonsterBody = posed_monster(moves, &"deep_maw", step * 0.01, 0.0)
		frames[body.frame] = true
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var hot: int = 0
		for at: Vector2 in drawn:
			hot += 1 if drawn[at] == light.hot and at.x > 17.0 else 0
		lure[hot] = true
		var strand: bool = false
		for y: int in range(20, 34):
			if drawn.get(body.at_pixel(&"body", Vector2i(35, y)), Color.TRANSPARENT) == light.dim:
				strand = true
		strands[body.frame] = strands.get(body.frame, false) or strand
	assert_true(frames.has(0) and frames.has(1), "its jaws move between its frames at rest")
	assert_false(frames.has(2), "not wide at rest")
	assert_gt(lure.size(), 1, "the lure's disc in front of it pulses")
	assert_false(lure.has(0), "and is always there")
	assert_true(strands[1], "strands between its teeth when the mouth is open")
	assert_false(strands[0], "none when it is shut")
	var wide: bool = false
	for step: int in 70:
		wide = wide or posed_monster(moves, &"deep_maw", 0.0, 1.3 + step * 0.01).frame == 2
	assert_true(wide, "the jaws open wide in the wind-up")
	var snap: MonsterBody = posed_monster(moves, &"deep_maw", 0.0, 2.0)
	assert_eq(snap.frame, 0, "and shut at the blow")
	assert_almost_eq(snap.shift.x, 9.0, 0.01, "9 forward")
	var maw: CharacterSprite = _before_blow(&"deep_maw", 0.8)
	var own: DeepMawMoves = maw.monster.moves as DeepMawMoves
	maw.advance(STEP * 1.5)
	assert_eq(maw.monster.body.struck, 0.0, "the snap lands at the blow")
	assert_eq(_bits_of(maw, MonsterMoves.Bit.SPARK), DeepMawMoves.SPARKS, "fourteen sparks")
	assert_eq(DeepMawMoves.SPARKS, 14, "fourteen")
	var struck: MonsterBody = maw.monster.body
	var ahead: float = struck.shift.round().x + DeepMawMoves.WAVE_AHEAD
	var wave: Dictionary[Vector2, Color] = _drawn_later(own, struck, 0.3)
	var reach: float = 0.0
	for at: Vector2 in wave:
		if at.y >= -1.0 and at.y <= 0.0:
			reach = maxf(reach, absf(at.x - ahead))
	assert_gt(reach, 30.0, "a full wave ahead of it")


# --- R7 ------------------------------------------------------------------------


## How many hot pixels [param moves] would draw 14 or more ahead of [param body]'s feet a tenth
## of a second on, as [param body] stands now: its ball, once one is flying, and nothing else.
static func _ball_ahead(moves: MonsterMoves, body: MonsterBody) -> int:
	var drawn: Dictionary[Vector2, Color] = _drawn_later(moves, body, 0.1)
	var found: int = 0
	for at: Vector2 in drawn:
		found += 1 if drawn[at] == body.light.hot and at.x >= body.shift.x + 14.0 else 0
	return found
