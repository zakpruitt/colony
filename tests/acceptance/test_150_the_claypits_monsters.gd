extends "res://tests/support/scripted_monster_fixture.gd"
## Spec 150: the mud golem, the clay hound, the ogre and the Clay Colossus brought in as the world
## sheet draws them, each moved by a script of its own. Headless Godot draws nothing, so these read
## the poses, the bits and what a script records it drew.

const AREA: StringName = &"mossy_hollow"

# --- Helpers -------------------------------------------------------------------


## True when a pixel of the floor row (y 0 or -1) is drawn further than [param reach] ahead of
## [param from], before [param age] seconds of its wave have passed.
static func _wave_ahead(
	moves: MonsterMoves, body: MonsterBody, from: float, reach: float, age: float
) -> bool:
	for at: Vector2 in _drawn_later(moves, body, age):
		if at.y >= -1.0 and at.y <= 0.0 and at.x > from + reach:
			return true
	return false


## The places the Colossus's flames are drawn at in [param body], above the kiln.
static func _flame_pixels(moves: MonsterMoves, body: MonsterBody) -> Array[Vector2]:
	var kiln: Vector2 = body.at_pixel(&"body", ClayColossusMoves.KILN)
	var found: Array[Vector2] = []
	for at: Vector2 in _drawn_now(moves, body):
		var over: float = kiln.y - at.y
		if over >= 0.0 and over <= 12.0 and at.x >= kiln.x - 12.0 and at.x <= kiln.x + 2.0:
			found.append(at)
	found.sort()
	return found


## How far over the kiln the Colossus's tallest flame reaches in [param body] (negative, up).
static func _flame_top(moves: MonsterMoves, body: MonsterBody) -> float:
	var kiln: Vector2 = body.at_pixel(&"body", ClayColossusMoves.KILN)
	var top: float = 0.0
	for at: Vector2 in _flame_pixels(moves, body):
		top = minf(top, at.y - kiln.y)
	return top


# --- R2 ------------------------------------------------------------------------


func test_r2_each_lands_on_the_blow() -> void:
	# The golem's slam and the ogre's club: furthest forward and lowest at the blow.
	for id: StringName in [&"mud_golem", &"ogre"]:
		_check_furthest_at_blow(id)
	# The Colossus's stomp too: lowest at the blow.
	for id: StringName in [&"mud_golem", &"ogre", &"clay_colossus"]:
		var moves: MonsterMoves = MonsterMoves.of(id)
		var blow: MonsterBody = posed_monster(moves, id, 0.0, 2.0)
		for step: float in [-0.02, 0.02]:
			var near: MonsterBody = posed_monster(moves, id, 0.0, 2.0 + step)
			assert_gt(near.squash.y, blow.squash.y, "%s lowest at the blow (%.2f)" % [id, step])
	# The hound's blow is its bite: the bar shows at the blow and not before.
	var hound := ClayHoundMoves.new()
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var biting: MonsterBody = posed_monster(hound, &"clay_hound", 0.0, 2.0)
	var mouth: Vector2 = hound.mouth(biting)
	var bit: Color = _drawn_now(hound, biting).get(mouth, Color.TRANSPARENT)
	assert_eq(bit, light.hot, "the bite's bar at the blow")
	var early: MonsterBody = posed_monster(hound, &"clay_hound", 0.0, 1.995)
	var none: Dictionary[Vector2, Color] = _drawn_now(hound, early)
	var not_yet: Color = none.get(hound.mouth(early), Color.TRANSPARENT)
	assert_ne(not_yet, light.hot, "and not just before")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_mud_golem() -> void:
	var moves := MudGolemMoves.new()
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var sizes: Array[int] = []
	# The chest's pulse at its lowest and its highest, the bead away from the chest then.
	for t: float in [1.5 * PI / 2.2, 0.5 * PI / 2.2]:
		var body: MonsterBody = posed_monster(moves, &"mud_golem", t, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var middle: Vector2 = body.at_pixel(&"body", MudGolemMoves.CHEST)
		var size: int = 0
		for at: Vector2 in drawn:
			size += 1 if drawn[at] == light.hot and at.distance_to(middle) < 2.5 else 0
		sizes.append(size)
	assert_gt(sizes[0], 0, "a hot disc on its chest")
	assert_gt(sizes[1], sizes[0], "that pulses")
	var beads: Array[int] = []
	for t: float in [2.1, 2.4]:
		var body: MonsterBody = posed_monster(moves, &"mud_golem", t, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var lowest: int = -1
		for i: int in MudGolemMoves.CRACK.size():
			if (
				drawn.get(body.at_pixel(&"body", MudGolemMoves.CRACK[i]), Color.TRANSPARENT)
				== light.hot
			):
				lowest = i
		beads.append(lowest)
		assert_true(
			drawn.has(body.at_pixel(&"body", MudGolemMoves.STRAND)), "a strand between its legs"
		)
	assert_gt(beads[0], -1, "a bead on the crack")
	assert_gt(beads[1], beads[0], "lower a moment later")
	var shoulder: float = (
		posed_monster(moves, &"mud_golem", 0.0, 0.0).at_pixel(&"arm", MudGolemMoves.SHOULDER).y
	)
	var raised: MonsterBody = posed_monster(moves, &"mud_golem", 0.0, 1.81)
	assert_lt(raised.at_pixel(&"arm", MudGolemMoves.FIST).y, shoulder, "the arm up before the blow")
	var blow: MonsterBody = posed_monster(moves, &"mud_golem", 0.0, 2.0)
	assert_gt(blow.at_pixel(&"arm", MudGolemMoves.FIST).y, shoulder, "and down at it")
	assert_lt(raised.lean, 0.0, "the body leaning back")
	assert_gt(blow.lean, 0.0, "then forward")
	var golem: CharacterSprite = _before_blow(&"mud_golem", 0.6)
	var own: MudGolemMoves = golem.monster.moves as MudGolemMoves
	assert_eq(golem.monster.body.struck, INF, "nothing before the blow")
	golem.advance(STEP * 1.5)
	assert_eq(golem.monster.body.struck, 0.0, "the slam lands at the blow")
	assert_gte(_bits_of(golem, MonsterMoves.Bit.SHARD), MudGolemMoves.SHARDS, "eleven shards")
	assert_eq(MudGolemMoves.SHARDS, 11, "eleven")
	var feet: float = golem.monster.body.shift.round().x
	assert_true(
		_wave_ahead(own, golem.monster.body, feet, 10.0, 0.2), "a small wave runs ahead of it"
	)
	assert_false(_wave_ahead(own, golem.monster.body, feet, 14.0 + 21.0, 0.45), "a small one")
	var bits: int = 0
	var idle_golem: CharacterSprite = autofree(CharacterSprite.for_monster(&"mud_golem"))
	for i: int in 300:
		idle_golem.advance(STEP)
		bits = maxi(bits, idle_golem.monster.bits.count())
	assert_gt(bits, 0, "bits fall off it")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_clay_hound() -> void:
	var moves := ClayHoundMoves.new()
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var wags: Dictionary[float, bool] = {}
	for step: int in 400:
		var idle: MonsterBody = posed_monster(moves, &"clay_hound", step * 0.01, 0.0)
		assert_eq(idle.frame, 0, "it sits at rest")
		var wag: float = idle.turns.get(&"tail", 0.0)
		wags[snappedf(wag, 1.0)] = true
	assert_gt(wags.size(), 10, "wagging its tail")
	var frames: Array[int] = []
	var forward: float = 0.0
	var up: float = 0.0
	var leaping_up: bool = false
	for step: int in 171:
		var u: float = 1.3 + step * 0.01
		var posed: MonsterBody = posed_monster(moves, &"clay_hound", 0.0, u)
		if frames.is_empty() or frames[-1] != posed.frame:
			frames.append(posed.frame)
		forward = maxf(forward, posed.shift.x)
		up = minf(up, posed.shift.y)
		leaping_up = leaping_up or (posed.frame == 2 and posed.shift.y < -4.0)
	assert_eq(frames.slice(0, 4), [1, 2, 1, 0], "it bows, leaps, lands and sits")
	assert_almost_eq(forward, 17.0, 0.05, "it leaps 17 forward")
	assert_almost_eq(up, -9.0, 0.3, "and 9 up")
	assert_true(leaping_up, "the leap's frame in the air")
	var biting: MonsterBody = posed_monster(moves, &"clay_hound", 0.0, 2.0)
	assert_eq(biting.frame, 2, "it bites in the leap")
	var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, biting)
	var mouth: Vector2 = moves.mouth(biting)
	var bar: int = 0
	for at: Vector2 in drawn:
		if drawn[at] == light.hot and absf(at.x - mouth.x) <= 2.0 and absf(at.y - mouth.y) <= 1.0:
			bar += 1
	assert_eq(bar, 10, "a hot bar 5 by 2 at its mouth")
	# Three hops home: the trot's tops, then still at its place.
	var tops: int = 0
	var was: float = 0.0
	var rising: bool = false
	for step: int in 60:
		var posed: MonsterBody = posed_monster(moves, &"clay_hound", 0.0, 2.5 + step * 0.01)
		if posed.shift.y > was and rising:
			tops += 1
		rising = posed.shift.y < was
		was = posed.shift.y
	assert_eq(tops, 3, "it trots back in three hops")
	var home: MonsterBody = posed_monster(moves, &"clay_hound", 0.0, 3.05)
	assert_almost_eq(home.shift.x, 0.0, 0.01, "back at its place")
	# Each frame's parts turn about that frame's own pivots.
	var hound: CharacterSprite = autofree(CharacterSprite.for_monster(&"clay_hound"))
	var sheet: PixelSheet = PixelSheet.load_sheet("%s/clay_hound.png" % MONSTERS)
	hound.advance(STEP)
	hound.play_attack(0.7, false)
	var seen: Dictionary[int, bool] = {}
	for i: int in 150:
		hound.advance(STEP)
		var frame: int = hound.monster.frame()
		for part: StringName in ClayHoundMoves.HEADS + ClayHoundMoves.TAILS:
			var shown: Sprite2D = hound.monster._parts[part]
			if not shown.visible or is_zero_approx(shown.rotation):
				continue
			seen[frame] = true
			var pivot := Vector2(sheet.part_pivot(part))
			var nudge: Vector2 = hound.monster.body.nudges.get(part, Vector2.ZERO)
			var middle: Vector2 = shown.transform * (pivot + shown.offset + Vector2(0.5, 0.5))
			var rest: Vector2 = pivot - Vector2(sheet.pivot) + nudge.round() + Vector2(0.5, 0.5)
			assert_almost_eq(middle, rest, Vector2(0.01, 0.01), "%s turns about its pivot" % part)
	assert_eq(seen.size(), 3, "a part turned in each of its three frames")
	var dusty: CharacterSprite = autofree(CharacterSprite.for_monster(&"clay_hound"))
	dusty.advance(STEP)
	dusty.play_attack(0.7, false)
	var puffs: Array[int] = []
	var held: int = 0
	for i: int in 90:
		dusty.advance(STEP)
		var now: int = _bits_of(dusty, MonsterMoves.Bit.SHARD)
		if now - held >= ClayHoundMoves.DUST:
			puffs.append(i)
		held = now
	assert_eq(puffs.size(), 2, "dust as it takes off and as it lands")
	if puffs.size() == 2:
		assert_gt(puffs[1] * STEP, 0.7, "the second after the blow, as it lands")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_ogre() -> void:
	var moves := OgreMoves.new()
	var light: DeepglowTone = Deepglow.of_area(AREA)
	for t: float in [PI / 1.4, -PI / 1.4]:
		var looking: MonsterBody = posed_monster(moves, &"ogre", t + 4.0 * PI / 0.7, 0.0)
		var left: float = looking.turns[&"head_l"]
		var right: float = looking.turns[&"head_r"]
		assert_lt(left * right, 0.0, "the two heads turn opposite ways")
	var crystal: Dictionary[int, bool] = {}
	for step: int in 40:
		var body: MonsterBody = posed_monster(moves, &"ogre", step * 0.05, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var middle: Vector2 = body.at_pixel(&"arm_r", OgreMoves.CRYSTAL)
		var hot: int = 0
		for at: Vector2 in drawn:
			hot += 1 if drawn[at] == light.hot and at.distance_to(middle) < 2.0 else 0
		crystal[hot] = true
	assert_gt(crystal.size(), 1, "the crystal's disc pulses")
	# The wind-up: the studs whiten in order and the light streams in an arc from crystal to club.
	var lit_was: int = 0
	var arced: bool = false
	for step: int in 70:
		var u: float = 1.15 + step * 0.01
		var body: MonsterBody = posed_monster(moves, &"ogre", 0.0, u)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var lit: int = 0
		for i: int in OgreMoves.STUDS.size():
			if (
				drawn.get(body.at_pixel(&"club", OgreMoves.STUDS[i]), Color.TRANSPARENT)
				== light.hot
			):
				assert_eq(lit, i, "at %.2f the studs whiten in order" % u)
				lit = i + 1
		assert_gte(lit, lit_was, "and stay white through the wind-up")
		lit_was = lit
		var from: Vector2 = body.at_pixel(&"arm_r", OgreMoves.CRYSTAL)
		var to: Vector2 = body.at_pixel(&"club", OgreMoves.CLUB_END)
		for at: Vector2 in drawn:
			var share: float = (at.x - from.x) / (to.x - from.x)
			if share > 0.3 and share < 0.7 and at.y < lerpf(from.y, to.y, share) - 5.0:
				arced = true
	assert_eq(lit_was, OgreMoves.STUDS.size(), "all nine studs white")
	assert_true(arced, "dots on an arc from the crystal to the club")
	var ogre: CharacterSprite = _before_blow(&"ogre", 0.85)
	var own: OgreMoves = ogre.monster.moves as OgreMoves
	ogre.advance(STEP * 1.5)
	assert_eq(ogre.monster.body.struck, 0.0, "the club lands at the blow")
	assert_eq(_bits_of(ogre, MonsterMoves.Bit.SHARD), 12, "twelve shards")
	assert_eq(_bits_of(ogre, MonsterMoves.Bit.MOTE), 12, "twelve motes")
	var struck: MonsterBody = ogre.monster.body
	var feet: float = struck.shift.round().x
	assert_true(_wave_ahead(own, struck, feet, 28.0 + 20.0, 0.3), "a full wave")
	var flash: Dictionary[Vector2, Color] = _drawn_now(own, struck)
	var spot: Vector2 = struck.shift.round() + OgreMoves.FLASH_AT
	var flashed: Color = flash.get(spot, Color.TRANSPARENT)
	assert_eq(flashed, struck.light.hot, "a hot flash where it lands")
	var bobs: Dictionary[float, bool] = {}
	for step: int in 70:
		var after: MonsterBody = posed_monster(moves, &"ogre", step * 0.01, 2.3 + step * 0.01)
		var bob: Vector2 = after.nudges.get(&"head_l", Vector2.ZERO)
		bobs[bob.y] = true
	assert_true(bobs.has(-2.0) and bobs.has(0.0), "the slack head laughs after")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_clay_colossus() -> void:
	var moves := ClayColossusMoves.new()
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var rest: MonsterBody = posed_monster(moves, &"clay_colossus", 0.3, 0.0)
	var now: Dictionary[Vector2, Color] = _drawn_now(moves, rest)
	for i: int in ClayColossusMoves.FLAMES:
		var base: Vector2 = rest.at_pixel(&"body", ClayColossusMoves.KILN - Vector2i(i, 0))
		assert_true(now.has(base), "flame %d stands on the kiln" % i)
	var later: MonsterBody = posed_monster(moves, &"clay_colossus", 0.3 + 0.125, 0.0)
	assert_ne(_flame_pixels(moves, later), _flame_pixels(moves, rest), "the flames change")
	var trickle: int = 0
	for y: int in range(29, 48):
		var at: Vector2 = rest.at_pixel(&"body", Vector2i(ClayColossusMoves.RUN_X, y))
		trickle += 1 if now.has(at) else 0
	assert_gt(trickle, 10, "a trickle below the kiln")
	var eyes: Array[float] = []
	for t: float in [0.0, PI / 0.9 / 2.0]:
		var body: MonsterBody = posed_monster(moves, &"clay_colossus", t, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var row: float = body.at_pixel(&"head", Vector2i(27, ClayColossusMoves.EYE_ROW)).y
		var left: float = INF
		for at: Vector2 in drawn:
			if at.y == row and drawn[at] == light.hot:
				left = minf(left, at.x)
		eyes.append(left)
	assert_lt(eyes[0], INF, "the eye's bar on the slit")
	assert_ne(eyes[0], eyes[1], "slides along it")
	var tall: float = 0.0
	for t: float in [0.3, 0.8, 1.3]:
		var idle: MonsterBody = posed_monster(moves, &"clay_colossus", t, 0.0)
		tall = minf(tall, _flame_top(moves, idle))
	var raised: MonsterBody = posed_monster(moves, &"clay_colossus", 0.3, 1.78)
	var shoulder: float = rest.at_pixel(&"arm_l", ClayColossusMoves.SHOULDER).y
	var head: float = raised.at_pixel(&"head", Vector2i(27, 1)).y
	for arm: StringName in [&"arm_l", &"arm_r"]:
		var fist: Vector2i = ClayColossusMoves.FIST
		if arm == &"arm_r":
			fist.x = 10  # the back arm's is the mirror's column
		assert_lt(raised.at_pixel(arm, fist).y, head, "%s overhead" % arm)
		assert_gt(rest.at_pixel(arm, fist).y, shoulder, "%s down at rest" % arm)
	assert_lt(_flame_top(moves, raised), tall, "the flames taller")
	var colossus: CharacterSprite = _before_blow(&"clay_colossus", 1.0)
	var own: ClayColossusMoves = colossus.monster.moves as ClayColossusMoves
	colossus.advance(STEP * 1.5)
	assert_eq(colossus.monster.body.struck, 0.0, "the stomp lands at the blow")
	assert_eq(_bits_of(colossus, MonsterMoves.Bit.SHARD), 16, "sixteen shards")
	assert_eq(_bits_of(colossus, MonsterMoves.Bit.SPARK), 16, "sixteen sparks")
	var feet: float = colossus.monster.body.shift.round().x
	assert_true(_wave_ahead(own, colossus.monster.body, feet, 25.0, 0.3), "a full wave")


# --- R7a -----------------------------------------------------------------------


func test_r7a_a_wind_up_eases_from_the_way_home() -> void:
	# The hound attacks every 0.7 s with a 0.2 s wind-up; its way home takes longer than that.
	_check_no_jump(&"clay_hound", 0.2, 0.5)
	# A slime attacked again 0.2 s after its blow, still landing.
	_check_no_jump(&"slime", 0.5, 0.2)


## [param id] struck once with a wind-up of [param windup], and [param after] seconds after its
## blow wound up again, stepped a frame at a time: as the new wind-up begins its figure moves no
## more than 3 pixels, and through it no more than 3 pixels a frame beyond what its script's own
## pose moves (the hound's leap, compressed into its 0.2 s wind-up, moves faster than that alone).
func _check_no_jump(id: StringName, windup: float, after: float) -> void:
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
	var own: MonsterMoves = MonsterMoves.of(id)
	sprite.advance(STEP)
	sprite.play_attack(windup, false)
	for i: int in roundi((windup + after) / STEP):
		sprite.advance(STEP)
	var body: MonsterBody = sprite.monster.body
	var was: PackedVector2Array = _corners(sprite, body)
	sprite.play_attack(windup, false)
	sprite.advance(STEP)
	var now: PackedVector2Array = _corners(sprite, body)
	assert_lte(snappedf(_moved(was, now), 0.01), 3.0, "%s: no jump as its next wind-up begins" % id)
	var most: float = 0.0
	for i: int in roundi((windup + 0.4) / STEP):
		var script_was: PackedVector2Array = _corners(
			sprite, posed_monster(own, id, body.t, body.u)
		)
		was = now
		sprite.advance(STEP)
		now = _corners(sprite, body)
		var script_now: PackedVector2Array = _corners(
			sprite, posed_monster(own, id, body.t, body.u)
		)
		most = maxf(most, _moved(was, now) - _moved(script_was, script_now))
	# To a hundredth: shifts are shown in whole pixels, so 3 can come out a hair over.
	assert_lte(
		snappedf(most, 0.01), 3.0, "%s: and none as it eases into its wind-up (%.1f)" % [id, most]
	)


## The corners of [param sprite]'s sheet where [param body]'s pose puts them.
static func _corners(sprite: CharacterSprite, body: MonsterBody) -> PackedVector2Array:
	var form: Transform2D = body.figure()
	var size := Vector2(sprite.monster._sheet.size)
	var pivot := Vector2(sprite.monster._sheet.pivot)
	var found: PackedVector2Array = []
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]:
		found.append(form * (corner - pivot))
	return found


## The furthest any of the corners moved from [param was] to [param now].
static func _moved(was: PackedVector2Array, now: PackedVector2Array) -> float:
	var most: float = 0.0
	for c: int in now.size():
		most = maxf(most, now[c].distance_to(was[c]))
	return most
