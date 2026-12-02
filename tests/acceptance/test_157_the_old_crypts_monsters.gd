extends "res://tests/support/scripted_monster_fixture.gd"
## Spec 157: the skeleton, the ghoul, the wraith and the Bone Lord brought in as the world sheet
## draws them, each moved by a script of its own; after them every monster has one. Headless Godot
## draws nothing, so these read the poses, the bits and what a script records it drew.

const SPEC_SHEETS: String = "res://specs/144-monsters-that-move-by-their-own-script/sheets"
const MONSTERS: String = "res://assets/sprites/monsters"
const AREA: StringName = &"old_crypt"
const FRAME: float = 1.0 / 60.0
const FOUR: Array[StringName] = [&"skeleton", &"ghoul", &"wraith", &"bone_lord"]

# --- Helpers -------------------------------------------------------------------


func before_each() -> void:
	super()
	CharacterSprite._created = 0


## When [param moves]' last blow landed, -INF before the first.
static func _blow_of(moves: MonsterMoves) -> float:
	if moves is SkeletonMoves:
		return (moves as SkeletonMoves)._struck_at
	if moves is GhoulMoves:
		return (moves as GhoulMoves)._struck_at
	if moves is WraithMoves:
		return (moves as WraithMoves)._struck_at
	return (moves as BoneLordMoves)._struck_at


## The places of [param drawn] in [param colours].
static func _in(drawn: Dictionary[Vector2, Color], colours: Array[Color]) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for at: Vector2 in drawn:
		if colours.has(drawn[at]):
			found.append(at)
	return found


## How many of [param places] are between [param inner] and [param outer] pixels from
## [param middle] (pixel middles).
static func _count_in_ring(
	places: Array[Vector2], middle: Vector2, inner: float, outer: float
) -> int:
	var found: int = 0
	for at: Vector2 in places:
		var far: float = at.distance_to(middle)
		found += 1 if far >= inner and far <= outer else 0
	return found


## The sheet pixel of [param id]'s figure posed as [param body] that the place [param at] (from
## its feet) falls on.
static func _sheet_pixel(id: StringName, body: MonsterBody, at: Vector2) -> Vector2i:
	var pivot: Vector2 = Vector2(PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, id]).pivot)
	var back: Vector2 = body.figure().affine_inverse() * (at + Vector2(0.5, 0.5)) + pivot
	return Vector2i(back.floor())


## The opaque pixels of part [param part] of [param id]'s sheet.
static func _opaque(id: StringName, part: StringName) -> Dictionary[Vector2i, bool]:
	var atlas: AtlasTexture = PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, id]).part(part)
	var image: Image = SpriteBounds.image_of(atlas.atlas).duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	var region: Image = image.get_region(Rect2i(atlas.region))
	var found: Dictionary[Vector2i, bool] = {}
	for y: int in region.get_height():
		for x: int in region.get_width():
			if region.get_pixel(x, y).a >= 0.5:
				found[Vector2i(x, y)] = true
	return found


## Every colour [param id]'s script draws through an idle and an attack in the Old Crypt's light is
## that light, one of its cave colours or `fill`, opaque.
func _draws_in_its_light(id: StringName) -> void:
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var allowed: Array[Color] = [light.colour, light.hot, light.dim, Deepglow.colour(&"fill")]
	allowed.append_array(Deepglow.ramp(AREA))
	var moves: MonsterMoves = MonsterMoves.of(id)
	moves.recording = true
	var sheet: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, id])
	for step: int in 300:
		var body := MonsterBody.new(null, sheet, moves.hover())
		body.t = step * 0.02
		body.u = 0.0 if step < 100 else 1.0 + (step - 100) * 0.01
		body.attacking = body.u > 0.0
		body.area = AREA
		body.light = light
		moves.pose(body)
		if absf(body.u - 2.0) < 0.005:
			moves.landed(body)
		moves.draw(body, null)
	assert_gt(moves.drawn.size(), 50, "%s draws pieces" % id)
	var wrong: int = 0
	for colour: Color in moves.drawn:
		if not allowed.has(colour) or colour.a != 1.0:
			wrong += 1
	assert_eq(wrong, 0, "%s: every piece in the area's light, its cave or fill, opaque" % id)


## How far toward the side it faces, in world pixels, each lit pixel [param id]'s script draws
## [param after] seconds after its blow lies from its feet, facing [param facing].
func _lit_ahead_after_blow(id: StringName, facing: int, after: float) -> PackedFloat32Array:
	var sprite: CharacterSprite = CharacterSprite.for_monster(id)
	add_child_autofree(sprite)
	sprite.set_process(false)
	sprite.position = Vector2(200, 200)
	sprite.set_facing(facing)
	sprite.advance(FRAME)
	var life: MonsterLife = sprite.monster
	sprite.play_attack(0.4, false)
	for i: int in 120:
		if _blow_of(life.moves) > -INF:
			break
		sprite.advance(FRAME)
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


# --- R1 ------------------------------------------------------------------------


func test_r1_the_sheets_are_the_approved_ones() -> void:
	var listed: Dictionary[String, bool] = {}
	for raw: String in FileAccess.get_file_as_string(Deepglow.PATH).split("\n", false):
		var fields: PackedStringArray = raw.strip_edges().split(" ", false)
		if fields.size() == 2:
			listed[Color.html(fields[0]).to_html(false)] = true
	var master_only: Dictionary[String, bool] = {}
	for colour: Color in Palette.all():
		if not listed.has(colour.to_html(false)):
			master_only[colour.to_html(false)] = true
	assert_gt(master_only.size(), 10, "the master palette holds colours the Deepglow list does not")
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var own: Array[String] = [
		Deepglow.colour(&"fill").to_html(false),
		Deepglow.colour(&"mid").to_html(false),
		light.colour.to_html(false),
		light.hot.to_html(false),
		light.dim.to_html(false),
	]
	for id: StringName in FOUR:
		var ours: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s.px" % [MONSTERS, id])
		var approved: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s.px" % [SPEC_SHEETS, id])
		assert_gt(approved.size(), 0, "%s: the approved sheet is there" % id)
		assert_eq(ours, approved, "%s: the sheet is the approved one, byte for byte" % id)
		var sheet: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, id])
		assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: baked in the Deepglow palette" % id)
		var old: int = 0
		var foreign: int = 0
		var seen: int = 0
		for part_name: String in sheet.part_names:
			var atlas: AtlasTexture = sheet.part(StringName(part_name))
			var image: Image = SpriteBounds.image_of(atlas.atlas).duplicate() as Image
			image.convert(Image.FORMAT_RGBA8)
			var region: Image = image.get_region(Rect2i(atlas.region))
			for y: int in region.get_height():
				for x: int in region.get_width():
					var colour: Color = region.get_pixel(x, y)
					if colour.a <= 0.0:
						continue
					seen += 1
					old += 1 if master_only.has(colour.to_html(false)) else 0
					foreign += 0 if own.has(colour.to_html(false)) else 1
		assert_gt(seen, 50, "%s: a figure" % id)
		assert_eq(old, 0, "%s: no pixel of the master palette the Deepglow list lacks" % id)
		assert_eq(foreign, 0, "%s: every light on it is the Old Crypt's" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_every_monster_has_a_script_and_lands_on_the_blow() -> void:
	assert_true(MonsterMoves.of(&"skeleton") is SkeletonMoves, "the skeleton has its script")
	assert_true(MonsterMoves.of(&"ghoul") is GhoulMoves, "the ghoul has its script")
	assert_true(MonsterMoves.of(&"wraith") is WraithMoves, "the wraith has its script")
	assert_true(MonsterMoves.of(&"bone_lord") is BoneLordMoves, "the Bone Lord has its script")
	for id: StringName in FOUR:
		var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
		assert_not_null(sprite.monster, "%s moves by it" % id)
	assert_gt(Content.monster_ids().size(), 16, "the monster list")
	for id: StringName in Content.monster_ids():
		assert_not_null(MonsterMoves.of(id), "%s has a script" % id)
	# The skeleton's cut and the ghoul's lunge: furthest forward at the blow.
	for id: StringName in [&"skeleton", &"ghoul"]:
		var moves: MonsterMoves = MonsterMoves.of(id)
		var blow: MonsterBody = posed_monster(moves, id, 0.0, 2.0)
		for step: float in [-0.02, 0.02]:
			var near: MonsterBody = posed_monster(moves, id, 0.0, 2.0 + step)
			assert_lt(
				near.shift.x, blow.shift.x, "%s furthest forward at the blow (%.2f)" % [id, step]
			)
	var skeleton: SkeletonMoves = SkeletonMoves.new()
	var cut: float = skeleton.blade_turn(posed_monster(skeleton, &"skeleton", 0.0, 2.0))
	for step: float in [-0.02, 0.02]:
		var near: MonsterBody = posed_monster(skeleton, &"skeleton", 0.0, 2.0 + step)
		assert_lt(skeleton.blade_turn(near), cut, "the blade furthest down at the blow")
	# The wraith's wisps leave the lamp at the blow, not 0.005 s before.
	var wraith: CharacterSprite = _before_blow(&"wraith", 0.6)
	var lamp: WraithMoves = wraith.monster.moves as WraithMoves
	wraith.advance(FRAME - 0.005)
	assert_eq(_wisps_ahead(lamp, wraith.monster.body), 0, "no wisp 0.005 s before the blow")
	wraith.advance(0.01)
	assert_eq(_wisps_ahead(lamp, wraith.monster.body), 3, "three wisps from the blow")
	# The Bone Lord's first spike breaks the floor at the blow, not 0.005 s before.
	var lord: CharacterSprite = _before_blow(&"bone_lord", 0.4)
	var spikes: BoneLordMoves = lord.monster.moves as BoneLordMoves
	lord.advance(FRAME - 0.005)
	var before: Dictionary[Vector2, Color] = _drawn_now(spikes, lord.monster.body)
	assert_eq(_count_spike(before, spikes, 0), 0, "no spike 0.005 s before the blow")
	lord.advance(0.01)
	var after: Dictionary[Vector2, Color] = _drawn_now(spikes, lord.monster.body)
	assert_gt(_count_spike(after, spikes, 0), 0, "the first spike just after it")
	assert_eq(_count_spike(after, spikes, 1), 0, "and only the first")


## How many hot pixels [param moves] would draw more than 4 ahead of its lamp a quarter of a
## second on (when its wisps have spread apart), as [param body] stands now: its wisps, once
## thrown, and nothing else.
static func _wisps_ahead(moves: WraithMoves, body: MonsterBody) -> int:
	var drawn: Dictionary[Vector2, Color] = _drawn_later(moves, body, 0.25)
	var found: int = 0
	for at: Vector2 in _in(drawn, [body.light.hot]):
		found += 1 if at.x > WraithMoves.lamp(body).x + 4.0 else 0
	return found


# --- R3 ------------------------------------------------------------------------


func test_r3_the_skeleton() -> void:
	var moves := SkeletonMoves.new()
	var one: MonsterBody = posed_monster(moves, &"skeleton", 0.5 * PI / 2.2, 0.0)
	var two: MonsterBody = posed_monster(moves, &"skeleton", 1.5 * PI / 2.2, 0.0)
	assert_ne(moves.blade_turn(one), moves.blade_turn(two), "its blade sways at rest")
	assert_ne(one.turns[&"head"], two.turns[&"head"], "and its head")
	var chattered: bool = false
	for step: int in 400:
		var body: MonsterBody = posed_monster(moves, &"skeleton", step * 0.01, 0.0)
		chattered = chattered or body.nudges[&"head"].y < 0.0
	assert_true(chattered, "its head chatters now and then")
	var ends: Array[Vector2] = []
	for t: float in [(7.2 + 0.5 * PI) / 5.0, (7.2 + 1.5 * PI) / 5.0]:
		var body: MonsterBody = posed_monster(moves, &"skeleton", t, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var far: Array[Vector2] = []
		for at: Vector2 in _in(drawn, [body.light.dim]):
			if at.x <= -12.0:
				far.append(at)
		assert_eq(far.size(), 2, "the rag's end, dim above and below")
		ends.append(far[0] if not far.is_empty() else Vector2.ZERO)
		var dark: int = _in(drawn, [Deepglow.colour(&"fill")]).size()
		assert_gte(dark, SkeletonMoves.RAG * 2, "ten dark segments")
	assert_ne(ends[0], ends[1], "the rag's far end waves")
	# The cut: the blade back before the blow, far forward at it, the body 7 forward.
	var lifted: MonsterBody = posed_monster(moves, &"skeleton", 0.0, 1.81)
	assert_lt(moves.blade_turn(lifted), -20.0, "the blade lifts back")
	var struck: MonsterBody = posed_monster(moves, &"skeleton", 0.0, 2.0)
	assert_gt(moves.blade_turn(struck), 90.0, "and sweeps down through a quarter turn and more")
	assert_almost_eq(struck.shift.x, 7.0, 0.01, "as it steps in 7")
	assert_eq(struck.nudges[&"jaw"].y, 1.0, "its jaw dropping")
	var sweeping: MonsterBody = posed_monster(moves, &"skeleton", 0.0, 2.02)
	var middle: Vector2 = sweeping.shift.round() + SkeletonMoves.TRAIL_AT + Vector2(0.5, 0.5)
	var light: DeepglowTone = sweeping.light
	var trail: Array[Vector2] = _in(_drawn_now(moves, sweeping), [light.colour, light.hot])
	var on_arc: Array[Vector2] = []
	for at: Vector2 in trail:
		var far: float = (at + Vector2(0.5, 0.5)).distance_to(middle)
		if far >= SkeletonMoves.TRAIL_RADII.x - 0.5 and far <= SkeletonMoves.TRAIL_RADII.y + 0.5:
			on_arc.append(at)
	assert_gt(on_arc.size(), 30, "a trail along the sweep")
	var angles: Array[float] = []
	for at: Vector2 in on_arc:
		angles.append(rad_to_deg((at + Vector2(0.5, 0.5) - middle).angle()))
	var widest: float = angles.max()
	var narrowest: float = angles.min()
	assert_gt(widest - narrowest, 30.0, "an arc of it")
	# At the blow: a small wave ahead of it, five rays and eight motes.
	var skeleton: CharacterSprite = _before_blow(&"skeleton", 0.4)
	var own: SkeletonMoves = skeleton.monster.moves as SkeletonMoves
	skeleton.advance(FRAME * 1.5)
	var landing: MonsterBody = skeleton.monster.body
	assert_gt(_blow_of(own), -INF, "the cut lands")
	assert_eq(_bits_of(skeleton, MonsterMoves.Bit.MOTE), SkeletonMoves.MOTES, "eight motes")
	assert_eq(SkeletonMoves.MOTES, 8, "eight")
	var ahead: float = landing.shift.round().x + SkeletonMoves.WAVE_AHEAD
	var reach: float = 0.0
	for at: Vector2 in _drawn_later(own, landing, 0.3):
		if at.y >= -1.0 and at.y <= 0.0:
			reach = maxf(reach, absf(at.x - ahead))
	assert_gt(reach, 12.0, "a wave ahead of it")
	assert_lt(reach, 21.0, "a small one")
	var from: Vector2 = landing.shift.round() + SkeletonMoves.RAY_FROM + Vector2(0.5, 0.5)
	var streaks: Array[Vector2] = _in(
		_drawn_later(own, landing, 0.1), [landing.light.colour, landing.light.hot]
	)
	var rays: int = 0
	for i: int in SkeletonMoves.RAYS:
		var way: float = rad_to_deg(
			Vector2(cos(PI * (0.3 + i * 0.1)), -sin(PI * (0.3 + i * 0.1))).angle()
		)
		way = 180.0 - way if way > 0.0 else -180.0 - way
		var along: int = 0
		for at: Vector2 in streaks:
			var off: Vector2 = at + Vector2(0.5, 0.5) - from
			if off.length() >= 2.0 and off.length() <= 12.0:
				along += 1 if absf(rad_to_deg(off.angle()) - way) <= 6.0 else 0
		rays += 1 if along >= 2 else 0
	assert_eq(rays, 5, "five rays")
	_draws_in_its_light(&"skeleton")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_ghoul() -> void:
	var moves := GhoulMoves.new()
	var heights: Dictionary[int, bool] = {}
	for step: int in 40:
		var body: MonsterBody = posed_monster(moves, &"ghoul", step * 0.09, 0.0)
		var corner: Vector2 = body.at_pixel(&"body", Vector2i(GhoulMoves.MOUTH))
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		var tall: int = 0
		for y: int in 4:
			var lit: Color = drawn.get(corner + Vector2(-2.0, y), Color.TRANSPARENT)
			tall += 1 if lit == body.light.colour or lit == body.light.hot else 0
		assert_eq(tall, GhoulMoves.gape(body), "a lit bar as tall as the jaw hangs open")
		heights[tall] = true
		var strands: int = 0
		for x: int in [0, -3]:
			strands += 1 if drawn.has(corner + Vector2(x, GhoulMoves.gape(body) + 2)) else 0
		assert_eq(strands, 2, "two strands from the mouth")
	assert_gt(heights.size(), 1, "whose height changes")
	assert_false(heights.has(0), "and is always open at rest")
	# The wind-up: the eye glares, both claws drawn back; then forward one after the other.
	var rest: MonsterBody = posed_monster(moves, &"ghoul", 0.0, 0.0)
	var calm: Dictionary[Vector2, Color] = _drawn_now(moves, rest)
	var calm_eye: Color = calm.get(rest.at_pixel(&"head", GhoulMoves.EYE), Color.TRANSPARENT)
	assert_ne(calm_eye, rest.light.hot, "its eye calm at rest")
	var crouched: MonsterBody = posed_monster(moves, &"ghoul", 0.0, 1.85)
	var glare: Dictionary[Vector2, Color] = _drawn_now(moves, crouched)
	var eye: Color = glare.get(crouched.at_pixel(&"head", GhoulMoves.EYE), Color.TRANSPARENT)
	assert_eq(eye, crouched.light.hot, "its eye glares before the blow")
	assert_gt(GhoulMoves.gape(crouched), 2, "its jaw wider")
	var tip := Vector2i(17, 23)
	var back_tip := Vector2i(13, 23)
	var claw_rest: float = rest.at_pixel(&"claw", tip).x - rest.shift.x
	var back_rest: float = rest.at_pixel(&"claw_back", back_tip).x - rest.shift.x
	assert_lt(crouched.at_pixel(&"claw", tip).x - crouched.shift.x, claw_rest - 3.0, "claw back")
	assert_lt(
		crouched.at_pixel(&"claw_back", back_tip).x - crouched.shift.x,
		back_rest - 3.0,
		"the other claw back"
	)
	var leading: MonsterBody = posed_monster(moves, &"ghoul", 0.0, 1.95)
	var claw_on: float = leading.at_pixel(&"claw", tip).x - leading.shift.x - claw_rest
	var back_on: float = leading.at_pixel(&"claw_back", back_tip).x - leading.shift.x - back_rest
	assert_gt(claw_on, 3.0, "one claw rakes forward first")
	assert_lt(back_on, claw_on - 3.0, "the other after it")
	var raked: MonsterBody = posed_monster(moves, &"ghoul", 0.0, 2.04)
	var back_raked: float = raked.at_pixel(&"claw_back", back_tip).x - raked.shift.x - back_rest
	assert_gt(back_raked, 3.0, "then forward too")
	var lunged: MonsterBody = posed_monster(moves, &"ghoul", 0.0, 2.0)
	assert_almost_eq(lunged.shift.x, 10.0, 0.01, "10 forward at the blow")
	# Three trails behind the claws.
	var smeared: MonsterBody = posed_monster(moves, &"ghoul", 0.0, 2.01)
	var light: DeepglowTone = smeared.light
	var trails: Array[Vector2] = []
	for at: Vector2 in _in(_drawn_now(moves, smeared), [light.colour, light.hot]):
		trails.append(at + Vector2(0.5, 0.5))
	var near: Vector2 = smeared.shift.round() + GhoulMoves.TRAILS_AT[0] + Vector2(0.5, 0.5)
	var behind: Vector2 = smeared.shift.round() + GhoulMoves.TRAILS_AT[2] + Vector2(0.5, 0.5)
	assert_gt(_count_in_ring(trails, near, 11.5, 14.5), 4, "a first trail")
	assert_gt(_count_in_ring(trails, near, 14.6, 16.5), 4, "a second, further out")
	var third: int = 0
	for at: Vector2 in trails:
		var mine: float = at.distance_to(behind)
		var other: float = at.distance_to(near)
		third += 1 if mine >= 11.5 and mine <= 13.5 and (other < 11.5 or other > 16.5) else 0
	assert_gt(third, 2, "and a third, behind the other claw")
	# At the blow: seven motes and four drops of goo.
	var ghoul: CharacterSprite = _before_blow(&"ghoul", 0.4)
	var own: GhoulMoves = ghoul.monster.moves as GhoulMoves
	ghoul.advance(FRAME * 1.5)
	assert_gt(_blow_of(own), -INF, "the lunge lands")
	assert_eq(_bits_of(ghoul, MonsterMoves.Bit.MOTE), 7, "seven motes")
	assert_eq(_bits_of(ghoul, MonsterMoves.Bit.GOO), 4, "four goo")
	assert_eq(ghoul.monster.body.shift.round().x, 10.0, "spat as it lunges")
	_draws_in_its_light(&"ghoul")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_wraith() -> void:
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(&"wraith"))
	assert_eq(sprite.monster.hover(), 5.0, "it rests 5 up")
	var moves := WraithMoves.new()
	var lamps: Array[Vector2] = []
	for t: float in [0.5 * PI / 2.1, 1.5 * PI / 2.1]:
		var body: MonsterBody = posed_monster(moves, &"wraith", t, 0.0)
		var hand: Vector2 = body.at_pixel(&"arm", WraithMoves.LAMP)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		assert_eq(drawn.get(hand + Vector2(0, 1), Color.TRANSPARENT) as Color, body.light.hot)
		assert_eq(drawn.get(hand + Vector2(0, -1), Color.TRANSPARENT) as Color, body.light.colour)
		lamps.append(hand - body.at_pixel(&"body", Vector2i(16, 13)))
	assert_ne(lamps[0], lamps[1], "the lamp's disc follows the arm as it turns")
	var seen: Dictionary[int, bool] = {}
	var moved: Dictionary[int, bool] = {}
	var was: Array[Vector2] = []
	was.resize(WraithMoves.TATTERS)
	for step: int in 60:
		var body: MonsterBody = posed_monster(moves, &"wraith", step * 0.07, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
		for i: int in WraithMoves.TATTERS:
			var at: Vector2 = moves.tatter(body, i)
			if at.is_finite() and drawn.get(at, Color.TRANSPARENT) == body.light.dim:
				seen[i] = true
				var from_body: Vector2 = at - body.shift.round()
				if step > 0 and was[i] != from_body:
					moved[i] = true
				was[i] = from_body
	assert_eq(seen.size(), 6, "six tatters under its hem")
	assert_eq(moved.size(), 6, "that bob")
	# The flare: the lamp higher and larger, the eyes hot.
	var calm: MonsterBody = posed_monster(moves, &"wraith", 0.0, 0.0)
	var calm_lamp: Vector2 = WraithMoves.lamp(calm)
	var calm_disc: int = _count_in_ring(
		_in(_drawn_now(moves, calm), [calm.light.hot]), calm_lamp + Vector2(0, 1), 0.0, 3.0
	)
	var flared: MonsterBody = posed_monster(moves, &"wraith", 0.0, 1.95)
	var flared_lamp: Vector2 = WraithMoves.lamp(flared)
	var drawn_flare: Dictionary[Vector2, Color] = _drawn_now(moves, flared)
	var flared_disc: int = _count_in_ring(
		_in(drawn_flare, [flared.light.hot]), flared_lamp + Vector2(0, 1), 0.0, 3.0
	)
	assert_lt(flared_lamp.y - flared.shift.y, calm_lamp.y - calm.shift.y - 1.0, "lamp lifted")
	assert_gt(flared_disc, calm_disc, "and larger")
	for eye: Vector2i in [Vector2i(13, 6), Vector2i(10, 6)]:
		var hot: Color = drawn_flare.get(flared.at_pixel(&"body", eye), Color.TRANSPARENT)
		assert_eq(hot, flared.light.hot, "an eye hot (%s)" % eye)
	assert_lt(flared.lean, calm.lean - 3.0, "it leans back")
	var drifted: MonsterBody = posed_monster(moves, &"wraith", 0.0, 2.1)
	assert_almost_eq(drifted.shift.x - calm.shift.x, -4.0, 0.01, "it drifts back 4")
	# At the blow: three wisps and a halo from the lamp, the wisps further forward a moment later.
	var wraith: CharacterSprite = _before_blow(&"wraith", 0.6)
	var own: WraithMoves = wraith.monster.moves as WraithMoves
	wraith.advance(FRAME * 1.5)
	var struck: MonsterBody = wraith.monster.body
	var lamp: Vector2 = WraithMoves.lamp(struck) + Vector2(0.5, 0.5)
	assert_gt(_blow_of(own), -INF, "the blow lands")
	var early: Dictionary[Vector2, Color] = _drawn_later(own, struck, 0.05)
	var ring: Array[Vector2] = []
	for at: Vector2 in _in(early, [struck.light.colour]):
		ring.append(at + Vector2(0.5, 0.5))
	assert_gt(_count_in_ring(ring, lamp, 6.0, 8.5), 20, "a halo opens on the lamp")
	var places: Array[float] = []
	for age: float in [0.25, 0.45]:
		var heads: Array[Vector2] = []
		for at: Vector2 in _in(_drawn_later(own, struck, age), [struck.light.hot]):
			if at.x > lamp.x + 4.0:
				heads.append(at)
		assert_eq(heads.size(), 3, "three wisps %.2f s after" % age)
		var sum := Vector2.ZERO
		for head: Vector2 in heads:
			sum += head
		places.append(sum.x / maxi(heads.size(), 1))
	assert_gt(places[1], places[0] + 5.0, "flying forward")
	_draws_in_its_light(&"wraith")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_bone_lord() -> void:
	var moves := BoneLordMoves.new()
	var t: float = 1.5 * PI / BoneLordMoves.RING_SPEED
	var body: MonsterBody = posed_monster(moves, &"bone_lord", t, 0.0)
	var heart: Vector2 = moves.heart()
	var low := Vector2(0.0, BoneLordMoves.RING_LOW)
	assert_true(moves.behind(0) and not moves.behind(1), "one behind, one in front")
	assert_lte((moves.hand(0) + moves.hand(1) - 2.0 * (heart + low)).length(), 2.0, "opposite")
	for i: int in 2:
		var off: Vector2 = moves.hand(i) - heart - low
		assert_lte(absf(off.x), BoneLordMoves.RING.x + 1.0, "hand %d on the ring" % i)
		assert_lte(absf(off.y), BoneLordMoves.RING.y + 1.0, "hand %d on a flat ring" % i)
	var was: Vector2 = moves.hand(0) - heart
	posed_monster(moves, &"bone_lord", t + 0.4, 0.0)
	assert_gt((moves.hand(0) - moves.heart()).distance_to(was), 5.0, "further round a moment later")
	# From one end of the ring: at the other in half a lap, back in 3.7 s.
	posed_monster(moves, &"bone_lord", 0.0, 0.0)
	var end: Vector2 = moves.hand(0) - moves.heart()
	posed_monster(moves, &"bone_lord", 1.85, 0.0)
	var across: float = (moves.hand(0) - moves.heart()).distance_to(end)
	assert_gt(across, 40.0, "across the ring in half a lap")
	posed_monster(moves, &"bone_lord", 3.7, 0.0)
	assert_lte((moves.hand(0) - moves.heart()).distance_to(end), 1.0, "back round in 3.7 s")
	# Behind, nothing over the body; in front, over it.
	body = posed_monster(moves, &"bone_lord", t, 0.0)
	var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
	var figure: Dictionary[Vector2i, bool] = _opaque(&"bone_lord", &"body")
	var over: Array[int] = [0, 0]
	var near: Array[int] = [0, 0]
	for at: Vector2 in drawn:
		for i: int in 2:
			var off: Vector2 = at - moves.hand(i)
			if off.x < -3.0 or off.x > 3.0 or off.y < -4.0 or off.y > 3.0:
				continue
			near[i] += 1
			over[i] += 1 if figure.has(_sheet_pixel(&"bone_lord", body, at)) else 0
	assert_gt(over[1], 10, "the hand in front drawn over the body")
	assert_eq(over[0], 0, "the hand behind draws nothing over the body")
	var lit: int = 0
	for at: Vector2 in _in(drawn, [body.light.colour]):
		lit += 1 if (at - moves.hand(1)).length() <= 4.0 else 0
	assert_gt(lit, 4, "pale knuckles and an orb")
	# The cast: both hands beside its head, then forward and down.
	posed_monster(moves, &"bone_lord", t, 1.8)
	for i: int in 2:
		var off: Vector2 = moves.hand(i) - moves.heart()
		assert_lt(off.y, -15.0, "hand %d raised beside its head" % i)
		assert_between(absf(off.x), 13.0, 27.0, "hand %d beside it" % i)
	var sides: float = (moves.hand(0).x - moves.heart().x) * (moves.hand(1).x - moves.heart().x)
	assert_lt(sides, 0.0, "one either side")
	posed_monster(moves, &"bone_lord", t, 2.05)
	for i: int in 2:
		var off: Vector2 = moves.hand(i) - moves.heart()
		assert_gt(off.x, 12.0, "hand %d thrust forward" % i)
		assert_gt(off.y, 0.0, "and down")
	# Five spikes one after another from the blow, each gone 0.9 s after it rose.
	var lord: CharacterSprite = _before_blow(&"bone_lord", 0.4)
	var own: BoneLordMoves = lord.monster.moves as BoneLordMoves
	lord.advance(FRAME * 1.5)
	var struck: MonsterBody = lord.monster.body
	var since: float = struck.t - own._struck_at
	assert_almost_eq(since, FRAME * 0.5, 0.002, "its clock of the blow is the blow's")
	for i: int in BoneLordMoves.SPIKES:
		var rising: float = i * BoneLordMoves.SPIKE_GAP + 0.035 - since
		var risen: Dictionary[Vector2, Color] = _drawn_later(own, struck, rising)
		assert_gt(_count_spike(risen, own, i), 3, "spike %d rises" % i)
		if i + 1 < BoneLordMoves.SPIKES:
			assert_eq(_count_spike(risen, own, i + 1), 0, "before spike %d" % (i + 1))
		var standing: Dictionary[Vector2, Color] = _drawn_later(own, struck, rising + 0.6)
		assert_gt(_count_spike(standing, own, i), 3, "spike %d stands" % i)
		var gone: float = i * BoneLordMoves.SPIKE_GAP + 0.91 - since
		assert_eq(_count_spike(_drawn_later(own, struck, gone), own, i), 0, "spike %d gone" % i)
		var tip: Color = risen.get(
			Vector2(own.spike_x(i), -BoneLordMoves.spike_height(i, rising + since)),
			Color.TRANSPARENT
		)
		assert_eq(tip, struck.light.hot, "spike %d's tip hot" % i)
	assert_gt(_bits_of(lord, MonsterMoves.Bit.SHARD), 0, "the first spike throws shards")
	_draws_in_its_light(&"bone_lord")


## How many of [param drawn]'s places are spike [param index]'s: in its columns, dark on the floor
## or anything over the two floor rows the ground wave lights.
static func _count_spike(
	drawn: Dictionary[Vector2, Color], moves: BoneLordMoves, index: int
) -> int:
	var x: float = moves.spike_x(index)
	var fill: Color = Deepglow.colour(&"fill")
	var found: int = 0
	for at: Vector2 in drawn:
		if absf(at.x - x) > 1.0 or at.y > 0.0 or at.y < -15.0:
			continue
		found += 1 if drawn[at] == fill or at.y <= -2.0 else 0
	return found


## How far apart the Bone Lord's hands are as [param moves] and [param other] last posed them,
## from its heart; nothing for any other monster, whose whole pose is its body's.
static func _hands_apart(moves: MonsterMoves, other: MonsterMoves) -> float:
	if not moves is BoneLordMoves:
		return 0.0
	var mine: BoneLordMoves = moves as BoneLordMoves
	var theirs: BoneLordMoves = other as BoneLordMoves
	var apart: float = 0.0
	for i: int in 2:
		apart += (mine.hand(i) - mine.heart()).distance_to(theirs.hand(i) - theirs.heart())
	return apart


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
		var still: MonsterMoves = MonsterMoves.of(id)
		var wound: MonsterBody = sprite.monster.body.copy()
		wound.t = sprite.monster.body.t
		wound.light = sprite.monster.body.light
		sprite.cancel_attack()
		advance_for(sprite, CharacterSprite.SETTLE_TIME / 2.0)
		var easing: MonsterBody = sprite.monster.body
		var rest: MonsterBody = posed_monster(still, id, easing.t, 0.0)
		# What a script draws is placed as its pose stands once the rig has eased it.
		moves.draw(wound, null)
		var wound_off: float = _pose_apart(wound, rest) + _hands_apart(moves, still)
		moves.draw(easing, null)
		var off: float = _pose_apart(easing, rest) + _hands_apart(moves, still)
		assert_gt(off, 0.0, "%s: soon after a cancel it is not yet at rest" % id)
		assert_lt(off, wound_off, "%s: and nearer rest than its wind-up" % id)
		advance_for(sprite, 1.0)
		assert_eq(_blow_of(moves), -INF, "%s: a cancelled wind-up lands nothing" % id)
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
	var ghoul: CharacterSprite = autofree(CharacterSprite.for_monster(&"ghoul"))
	var tall_ghoul: float = SpriteBounds.canvas_height(ghoul) * CombatEffects.IMPACT_HEIGHT
	var on_ghoul: float = SpriteBounds.height_on(ghoul, CombatEffects.IMPACT_HEIGHT)
	for id: StringName in [&"wraith", &"bone_lord"]:
		var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
		var up: float = sprite.monster.moves.hover()
		var tall: float = SpriteBounds.canvas_height(sprite) * CombatEffects.IMPACT_HEIGHT
		var on_it: float = SpriteBounds.height_on(sprite, CombatEffects.IMPACT_HEIGHT)
		var higher: float = on_it - tall - (on_ghoul - tall_ghoul)
		assert_almost_eq(higher, up, 0.001, "on a %s %d higher" % [id, up])
	assert_eq(WraithMoves.HOVER, 5.0, "the wraith floats 5 up")
	assert_eq(BoneLordMoves.HOVER, 3.0, "the Bone Lord 3")
	# Three attacks in a row at each one's own interval: no jump, at rest before each wind-up.
	for id: StringName in FOUR:
		var def: MonsterDef = Content.monster(id)
		_check_three_attacks(id, def.windup, def.attack_interval)
	# What each draws just after its blow lies on its target's side, whichever way it faces.
	for id: StringName in FOUR:
		for facing: int in [1, -1]:
			var ahead: PackedFloat32Array = _lit_ahead_after_blow(id, facing, 0.1)
			var sum: float = 0.0
			for x: float in ahead:
				sum += x
			assert_gt(ahead.size(), 5, "%s draws after its blow (facing %d)" % [id, facing])
			var mean: float = sum / maxi(ahead.size(), 1)
			assert_gt(mean, 5.0, "%s: on its target's side (facing %d, %.1f)" % [id, facing, mean])


func test_r7_what_a_script_draws_eases_with_its_figure() -> void:
	# A wind-up cancelled late eases back to rest: a frame on, the lamp and the mouth are drawn on
	# the parts where the rig has eased them, not where the rest pose would put them.
	var wraith: CharacterSprite = _cancelled_late(&"wraith", _flared)
	var body: MonsterBody = wraith.monster.body
	var hand: Vector2 = body.at_pixel(&"arm", WraithMoves.LAMP)
	var rest: MonsterBody = posed_monster(MonsterMoves.of(&"wraith"), &"wraith", body.t, 0.0)
	var rest_hand: Vector2 = rest.at_pixel(&"arm", WraithMoves.LAMP)
	assert_gt(hand.distance_to(rest_hand), 2.0, "the wraith's arm still raised")
	var drawn: Dictionary[Vector2, Color] = _drawn_now(wraith.monster.moves, body)
	var under: Color = drawn.get(hand + Vector2(0, 1), Color.TRANSPARENT)
	assert_eq(under, body.light.hot, "the lamp's disc under the arm's hand")
	var hot: Array[Vector2] = _in(drawn, [body.light.hot])
	assert_gt(_count_in_ring(hot, hand + Vector2(0.5, 1.5), 0.0, 3.0), 9, "and still flared")
	var ghoul: CharacterSprite = _cancelled_late(&"ghoul", _gaping)
	var crouched: MonsterBody = ghoul.monster.body
	var jaw: int = roundi(crouched.nudges[&"jaw"].y)
	assert_gt(jaw, 2, "the ghoul's jaw still wide")
	var corner: Vector2 = crouched.at_pixel(&"body", Vector2i(GhoulMoves.MOUTH))
	var mouth: Dictionary[Vector2, Color] = _drawn_now(ghoul.monster.moves, crouched)
	var tall: int = 0
	for y: int in 8:
		var lit: Color = mouth.get(corner + Vector2(-2.0, y), Color.TRANSPARENT)
		tall += 1 if lit == crouched.light.colour or lit == crouched.light.hot else 0
	assert_eq(tall, jaw, "the lit mouth fills the jaw's gap")
	# The Bone Lord's hands, between and through three attacks: no jump the script does not make.
	var lord: CharacterSprite = autofree(CharacterSprite.for_monster(&"bone_lord"))
	var moves: BoneLordMoves = lord.monster.moves as BoneLordMoves
	var own := BoneLordMoves.new()
	var def: MonsterDef = Content.monster(&"bone_lord")
	lord.advance(MONSTER_FRAME)
	var standing: MonsterBody = lord.monster.body
	var most: float = 0.0
	for attack: int in 3:
		lord.play_attack(def.windup, false)
		for i: int in roundi(def.attack_interval / MONSTER_FRAME):
			moves.draw(standing, null)
			var was: PackedVector2Array = _hands_of(moves)
			posed_monster(own, &"bone_lord", standing.t, standing.u)
			var script_was: PackedVector2Array = _hands_of(own)
			lord.advance(MONSTER_FRAME)
			moves.draw(standing, null)
			var now: PackedVector2Array = _hands_of(moves)
			posed_monster(own, &"bone_lord", standing.t, standing.u)
			var script_now: PackedVector2Array = _hands_of(own)
			for h: int in 2:
				var moved: float = was[h].distance_to(now[h])
				most = maxf(most, moved - script_was[h].distance_to(script_now[h]))
	assert_lte(most, 3.0, "the Bone Lord's hands: no jump through three attacks (%.1f)" % most)


## A [param id] whose wind-up is cancelled once [param late] says its body is far into it, a
## frame after the cancel.
func _cancelled_late(id: StringName, late: Callable) -> CharacterSprite:
	var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
	sprite.advance(MONSTER_FRAME)
	sprite.play_attack(sprite.monster.moves.lead(), false)
	var frames: int = 0
	while not late.call(sprite.monster.body) and frames < 120:
		sprite.advance(MONSTER_FRAME)
		frames += 1
	assert_lt(sprite.monster.body.u, 2.0, "%s cancelled before its blow" % id)
	sprite.cancel_attack()
	sprite.advance(MONSTER_FRAME)
	return sprite


## The Bone Lord's two hands from its heart, as [param moves] last placed them.
static func _hands_of(moves: BoneLordMoves) -> PackedVector2Array:
	return PackedVector2Array([moves.hand(0) - moves.heart(), moves.hand(1) - moves.heart()])


## True once the wraith's lamp is lifted and flared.
static func _flared(body: MonsterBody) -> bool:
	return body.u >= 1.85


## True once the ghoul's jaw hangs 3 open in its crouch.
static func _gaping(body: MonsterBody) -> bool:
	var jaw: Vector2 = body.nudges[&"jaw"] if body.nudges.has(&"jaw") else Vector2.ZERO
	return body.u > 1.0 and jaw.y >= 3.0
