extends "res://tests/support/dark_stage_fixture.gd"
## Spec 150: the mud golem, the clay hound, the ogre and the Clay Colossus brought in as the world
## sheet draws them, each moved by a script of its own. Headless Godot draws nothing, so these read
## the poses, the bits and what a script records it drew.

const SPEC_SHEETS: String = "res://specs/144-monsters-that-move-by-their-own-script/sheets"
const MONSTERS: String = "res://assets/sprites/monsters"
const AREA: StringName = &"mossy_hollow"
const FRAME: float = 1.0 / 60.0
const FOUR: Array[StringName] = [&"mud_golem", &"clay_hound", &"ogre", &"clay_colossus"]
## What the skeleton's parts and rig add up to through an idle, a walk and an attack, as on dev,
## each number to a hundredth so every platform prints the same.
const SKELETON_ON_DEV: String = "4199150972"

# --- Helpers -------------------------------------------------------------------


func before_each() -> void:
	super()
	CharacterSprite._created = 0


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


## When [param moves]' last blow landed, -INF before the first.
static func _struck(moves: MonsterMoves) -> float:
	if moves is MudGolemMoves:
		return (moves as MudGolemMoves)._struck_at
	if moves is ClayHoundMoves:
		return (moves as ClayHoundMoves)._struck_at
	if moves is OgreMoves:
		return (moves as OgreMoves)._struck_at
	return (moves as ClayColossusMoves)._struck_at


## [param id]'s sprite with its wind-up of [param windup] played to a frame before its blow; the
## bits it holds are cleared.
func _before_blow(id: StringName, windup: float) -> CharacterSprite:
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
	sprite.advance(FRAME)
	sprite.play_attack(windup, false)
	for i: int in roundi(windup / FRAME) - 1:
		sprite.advance(FRAME)
	sprite.monster.bits.clear()
	return sprite


## How many of [param sprite]'s bits are of [param kind].
static func _bits_of(sprite: CharacterSprite, kind: MonsterMoves.Bit) -> int:
	var found: int = 0
	for i: int in sprite.monster.bits.count():
		found += 1 if sprite.monster.bits.kind(i) == kind else 0
	return found


## True when a pixel of the floor row (y 0 or -1) is drawn further than [param reach] ahead of
## [param from], before [param age] seconds of its wave have passed.
static func _wave_ahead(
	moves: MonsterMoves, body: MonsterBody, from: float, reach: float, age: float
) -> bool:
	var now: float = body.t
	body.t += age
	var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
	body.t = now
	for at: Vector2 in drawn:
		if at.y >= -1.0 and at.y <= 0.0 and at.x > from + reach:
			return true
	return false


## Every colour [param id]'s script draws through an idle and an attack is its area's light,
## one of its cave colours or `fill`, opaque.
func _check_colours(id: StringName) -> void:
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var allowed: Array[Color] = [light.colour, light.hot, light.dim, Deepglow.colour(&"fill")]
	for colour: Color in Deepglow.ramp(AREA):
		allowed.append(colour)
	var moves: MonsterMoves = MonsterMoves.of(id)
	moves.recording = true
	for step: int in 300:
		var u: float = 0.0 if step < 100 else 1.0 + (step - 100) * 0.01
		var posed: MonsterBody = posed_monster(moves, id, step * 0.02, u)
		if absf(u - 2.0) < 0.005:
			moves.landed(posed)
		moves.draw(posed, null)
	assert_gt(moves.drawn.size(), 50, "%s draws pieces" % id)
	var wrong: int = 0
	for colour: Color in moves.drawn:
		if not allowed.has(colour) or colour.a != 1.0:
			wrong += 1
	assert_eq(wrong, 0, "%s: every piece in the area's light, its cave or fill, opaque" % id)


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


# --- R1 ------------------------------------------------------------------------


func test_r1_the_sheets_are_the_approved_ones() -> void:
	var warm: Array[Color] = [
		Palette.color(&"amber"),
		Palette.color(&"yellow"),
		Palette.color(&"orange"),
		Palette.color(&"copper"),
		Palette.color(&"brick"),
	]
	for id: StringName in FOUR:
		var ours: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s.px" % [MONSTERS, id])
		var approved: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s.px" % [SPEC_SHEETS, id])
		assert_gt(approved.size(), 0, "%s: the approved sheet is there" % id)
		assert_eq(ours, approved, "%s: the sheet is the approved one, byte for byte" % id)
		var sheet: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, id])
		assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: baked in the Deepglow palette" % id)
		var gold: int = 0
		for part_name: String in sheet.part_names:
			var atlas: AtlasTexture = sheet.part(StringName(part_name))
			var image: Image = SpriteBounds.image_of(atlas.atlas).duplicate() as Image
			image.convert(Image.FORMAT_RGBA8)
			var region: Image = image.get_region(Rect2i(atlas.region))
			for y: int in region.get_height():
				for x: int in region.get_width():
					var colour: Color = region.get_pixel(x, y)
					for each: Color in warm:
						gold += 1 if colour.a > 0.0 and colour.is_equal_approx(each) else 0
		assert_eq(gold, 0, "%s: no pixel is a gold or ember of the master palette" % id)
	var colossus: String = FileAccess.get_file_as_string("%s/clay_colossus.px" % MONSTERS)
	assert_string_contains(
		colossus, "colour d = claypits_light_dim", "the kiln is the area's light"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_has_a_script_and_lands_on_the_blow() -> void:
	assert_true(MonsterMoves.of(&"mud_golem") is MudGolemMoves, "the mud golem has its script")
	assert_true(MonsterMoves.of(&"clay_hound") is ClayHoundMoves, "the clay hound has its script")
	assert_true(MonsterMoves.of(&"ogre") is OgreMoves, "the ogre has its script")
	assert_true(
		MonsterMoves.of(&"clay_colossus") is ClayColossusMoves, "the Clay Colossus has its script"
	)
	for id: StringName in FOUR:
		var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
		assert_not_null(sprite.monster, "%s moves by it" % id)
	# The golem's slam and the ogre's club: furthest forward and lowest at the blow.
	for id: StringName in [&"mud_golem", &"ogre"]:
		var moves: MonsterMoves = MonsterMoves.of(id)
		var blow: MonsterBody = posed_monster(moves, id, 0.0, 2.0)
		for step: float in [-0.02, 0.02]:
			var near: MonsterBody = posed_monster(moves, id, 0.0, 2.0 + step)
			assert_lt(
				near.shift.x, blow.shift.x, "%s furthest forward at the blow (%.2f)" % [id, step]
			)
			assert_gt(near.squash.y, blow.squash.y, "%s lowest at the blow (%.2f)" % [id, step])
	# The Colossus's stomp: lowest at the blow.
	var colossus := ClayColossusMoves.new()
	var stomp: MonsterBody = posed_monster(colossus, &"clay_colossus", 0.0, 2.0)
	for step: float in [-0.02, 0.02]:
		var near: MonsterBody = posed_monster(colossus, &"clay_colossus", 0.0, 2.0 + step)
		assert_gt(near.squash.y, stomp.squash.y, "the Colossus lowest at the blow (%.2f)" % step)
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
	assert_eq(skeleton_print(), SKELETON_ON_DEV, "a skeleton moves as on dev")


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
	assert_eq(own._struck_at, -INF, "nothing before the blow")
	golem.advance(FRAME * 1.5)
	assert_eq(own._struck_at, golem.monster.body.t, "the slam lands at the blow")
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
		idle_golem.advance(FRAME)
		bits = maxi(bits, idle_golem.monster.bits.count())
	assert_gt(bits, 0, "bits fall off it")
	_check_colours(&"mud_golem")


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
	hound.advance(FRAME)
	hound.play_attack(0.7, false)
	var seen: Dictionary[int, bool] = {}
	for i: int in 150:
		hound.advance(FRAME)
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
	dusty.advance(FRAME)
	dusty.play_attack(0.7, false)
	var puffs: Array[int] = []
	var held: int = 0
	for i: int in 90:
		dusty.advance(FRAME)
		var now: int = _bits_of(dusty, MonsterMoves.Bit.SHARD)
		if now - held >= ClayHoundMoves.DUST:
			puffs.append(i)
		held = now
	assert_eq(puffs.size(), 2, "dust as it takes off and as it lands")
	if puffs.size() == 2:
		assert_gt(puffs[1] * FRAME, 0.7, "the second after the blow, as it lands")
	_check_colours(&"clay_hound")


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
	ogre.advance(FRAME * 1.5)
	assert_eq(own._struck_at, ogre.monster.body.t, "the club lands at the blow")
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
	_check_colours(&"ogre")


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
			fist.x = ClayColossusMoves.FIST_BACK_X
		assert_lt(raised.at_pixel(arm, fist).y, head, "%s overhead" % arm)
		assert_gt(rest.at_pixel(arm, fist).y, shoulder, "%s down at rest" % arm)
	assert_lt(_flame_top(moves, raised), tall, "the flames taller")
	var colossus: CharacterSprite = _before_blow(&"clay_colossus", 1.0)
	var own: ClayColossusMoves = colossus.monster.moves as ClayColossusMoves
	colossus.advance(FRAME * 1.5)
	assert_eq(own._struck_at, colossus.monster.body.t, "the stomp lands at the blow")
	assert_eq(_bits_of(colossus, MonsterMoves.Bit.SHARD), 16, "sixteen shards")
	assert_eq(_bits_of(colossus, MonsterMoves.Bit.SPARK), 16, "sixteen sparks")
	var feet: float = colossus.monster.body.shift.round().x
	assert_true(_wave_ahead(own, colossus.monster.body, feet, 25.0, 0.3), "a full wave")
	_check_colours(&"clay_colossus")


# --- R7 ------------------------------------------------------------------------


func test_r7_as_every_scripted_monster() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	_play_frame(false)
	var hero: Vector2 = _world.character(_sim.party.heroes[0].id).position
	for id: StringName in FOUR:
		var sprite: CharacterSprite = CharacterSprite.for_monster(id)
		_world._characters.add_child(sprite)
		sprite.position = hero
		sprite.advance(FRAME)
		var material: ShaderMaterial = rig_of(sprite).material as ShaderMaterial
		sprite.play_hit()
		sprite.advance(0.02)
		var flash: float = material.get_shader_parameter("flash")
		assert_eq(flash, 1.0, "%s: a hit flashes it" % id)
		advance_for(sprite, 0.4)
		sprite.monster.body.shed(MonsterMoves.Bit.MOTE, Vector2.ZERO, Vector2.ZERO, 5.0)
		assert_gt(sprite.monster.bits.count(), 0, "%s sheds while all is well" % id)
		_world._catching_up = true
		sprite.advance(FRAME)
		assert_eq(sprite.monster.bits.count(), 0, "%s: a stall clears its bits" % id)
		_world._catching_up = false
		var moves: MonsterMoves = sprite.monster.moves
		sprite.play_attack(moves.lead(), false)
		advance_for(sprite, moves.lead() / 2.0)
		var wound: MonsterBody = sprite.monster.body.copy()
		sprite.cancel_attack()
		sprite.advance(FRAME)
		var easing: MonsterBody = sprite.monster.body
		var rest: MonsterBody = posed_monster(MonsterMoves.of(id), id, easing.t, 0.0)
		var off: float = _pose_apart(easing, rest)
		assert_gt(off, 0.0, "%s: a frame after a cancel it is not yet at rest" % id)
		assert_lt(off, _pose_apart(wound, rest), "%s: and nearer rest than its wind-up" % id)
		advance_for(sprite, 1.0)
		assert_eq(_struck(moves), -INF, "%s: a cancelled wind-up lands nothing" % id)
		sprite.visible = false
		var asked: int = sprite.monster.poses
		advance_for(sprite, 0.2)
		assert_eq(sprite.monster.poses, asked, "%s: unseen, its script is not run" % id)
		assert_false(sprite.monster.is_visible_in_tree(), "%s: and nothing of it shows" % id)
		sprite.visible = true
		watch_signals(sprite)
		var standing: float = rig_of(sprite).rotation
		sprite.play_death()
		advance_for(sprite, CharacterSprite.DEATH_TIME * 0.95)
		assert_lt(rig_of(sprite).rotation, standing - 0.1, "%s: death topples it" % id)
		assert_eq(sprite.monster.poses, asked, "%s: and stops its script" % id)
		advance_for(sprite, CharacterSprite.DEATH_TIME * 0.1)
		assert_signal_emitted(sprite, "died", "%s: a death plays out" % id)
		sprite.queue_free()
	for id: StringName in FOUR:
		var sprite: CharacterSprite = CharacterSprite.for_monster(id)
		_world._characters.add_child(sprite)
		sprite.position = hero
		var moves: MonsterMoves = sprite.monster.moves
		moves.recording = true
		moves.drawn.clear()
		await wait_process_frames(3)
		assert_gt(moves.drawn.size(), 0, "%s: its script draws while it lives" % id)
		sprite.play_death()
		await wait_process_frames(1)
		moves.drawn.clear()
		await wait_process_frames(3)
		assert_eq(moves.drawn.size(), 0, "%s: dead, its script draws nothing as it topples" % id)
		var had: int = sprite.monster.bits.count()
		sprite.monster.body.shed(MonsterMoves.Bit.MOTE, Vector2.ZERO, Vector2.ZERO, 5.0)
		assert_eq(sprite.monster.bits.count(), had, "%s: nor sheds" % id)
		moves.recording = false
		sprite.queue_free()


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
	sprite.advance(FRAME)
	sprite.play_attack(windup, false)
	for i: int in roundi((windup + after) / FRAME):
		sprite.advance(FRAME)
	var body: MonsterBody = sprite.monster.body
	var was: PackedVector2Array = _corners(sprite, body)
	sprite.play_attack(windup, false)
	sprite.advance(FRAME)
	var now: PackedVector2Array = _corners(sprite, body)
	assert_lte(snappedf(_moved(was, now), 0.01), 3.0, "%s: no jump as its next wind-up begins" % id)
	var most: float = 0.0
	for i: int in roundi((windup + 0.4) / FRAME):
		var script_was: PackedVector2Array = _corners(
			sprite, posed_monster(own, id, body.t, body.u)
		)
		was = now
		sprite.advance(FRAME)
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
