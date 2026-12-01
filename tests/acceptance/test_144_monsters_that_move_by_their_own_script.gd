extends "res://tests/support/dark_stage_fixture.gd"
## Spec 144: a monster moved by a script of its own, and the first two, the slime and the cave bat,
## brought in as the world sheet draws them. Headless Godot draws nothing, so these read the poses,
## the textures each part is drawn with and what a script records it drew.

const SPEC_SHEETS: String = "res://specs/144-monsters-that-move-by-their-own-script/sheets"
const MONSTERS: String = "res://assets/sprites/monsters"
const AREA: StringName = &"mossy_hollow"
const FRAME: float = 1.0 / 60.0
## What the goblin's parts and rig add up to through an idle, a walk and an attack, as on dev, each
## number to a hundredth so every platform prints the same.
const GOBLIN_ON_DEV: String = "453119634"


## A script that holds one pose and one frame, standing in for a monster's own.
class HeldPose:
	extends MonsterMoves
	var frame: int = 0
	var asked: int = 0

	func pose(body: MonsterBody) -> void:
		asked += 1
		body.frame = frame
		body.shift = Vector2(3.4, -2.6)
		body.lean = 10.0
		body.squash = Vector2(1.2, 0.9)
		body.part(&"wing", 30.0, Vector2(1.6, -0.4))


# --- Helpers -------------------------------------------------------------------


func before_each() -> void:
	super()
	CharacterSprite._created = 0


static func _rig_of(sprite: CharacterSprite) -> Node2D:
	return sprite.get_node("Mirror/Rig") as Node2D


## Where the bottom middle of the pivot pixel stands, after the rig's pose.
static func _feet_of(sprite: CharacterSprite) -> Vector2:
	return _rig_of(sprite).transform * Vector2(0.5, 1.0)


static func _drawn_part(texture: Texture2D) -> Image:
	var atlas: AtlasTexture = texture as AtlasTexture
	var image: Image = SpriteBounds.image_of(atlas.atlas).duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	return image.get_region(Rect2i(atlas.region))


static func _run_for(sprite: CharacterSprite, seconds: float) -> void:
	for i: int in roundi(seconds / FRAME):
		sprite.advance(FRAME)


## A body for [param id]'s sheet at [param t] and [param u], posed by [param moves].
static func _posed(moves: MonsterMoves, id: StringName, t: float, u: float) -> MonsterBody:
	var sheet: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, id])
	var body := MonsterBody.new(null, sheet, moves.hover())
	body.t = t
	body.u = u
	body.attacking = u > 0.0
	body.area = AREA
	body.light = Deepglow.of_area(AREA)
	body.reset()
	moves.pose(body)
	return body


static func _goblin_print() -> String:
	CharacterSprite._created = 0
	var goblin: CharacterSprite = CharacterSprite.for_monster(&"goblin")
	var found: PackedStringArray = []
	var steps: Array[Callable] = [
		func() -> void: pass,
		goblin.play_walk,
		func() -> void: goblin.play_attack(0.3, false),
		goblin.play_idle,
	]
	for step: Callable in steps:
		step.call()
		for i: int in 40:
			goblin.advance(FRAME)
			var rig: Node2D = _rig_of(goblin)
			found.append(_rounded(rig.transform))
			for part: Sprite2D in SpriteBounds.parts_of(goblin):
				var offset := Transform2D(0.0, part.offset)
				found.append("%s %s %s" % [part.name, _rounded(part.transform), _rounded(offset)])
	goblin.free()
	return str(hash(" ".join(found)))


## [param transform]'s six numbers to a hundredth, the same text on every platform.
static func _rounded(transform: Transform2D) -> String:
	var numbers: PackedStringArray = []
	for column: Vector2 in [transform.x, transform.y, transform.origin]:
		for value: float in [column.x, column.y]:
			var kept: float = snappedf(value, 0.01)
			numbers.append("%.2f" % (0.0 if absf(kept) < 0.005 else kept))
	return ",".join(numbers)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_sheets_are_the_approved_ones() -> void:
	for id: String in ["slime", "cave_bat"]:
		var ours: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s.px" % [MONSTERS, id])
		var approved: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s.px" % [SPEC_SHEETS, id])
		assert_gt(approved.size(), 0, "%s: the approved sheet is there" % id)
		assert_eq(ours, approved, "%s: the sheet is the approved one, byte for byte" % id)
		var sheet: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, id])
		assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: baked in the Deepglow palette" % id)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_script_moves_its_monster_and_no_other() -> void:
	var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	assert_not_null(slime.monster, "the slime has a script")
	assert_true(slime.monster.moves is SlimeMoves, "its own")
	var posed_alone: bool = true
	for i: int in 50:
		slime.advance(FRAME)
		var body: MonsterBody = slime.monster.body
		posed_alone = posed_alone and _rig_of(slime).transform == body.figure()
		posed_alone = posed_alone and sprite_part(slime, &"body").transform == Transform2D.IDENTITY
	assert_true(posed_alone, "only its script poses the rig; its one part stays at rest")
	var goblin: CharacterSprite = autofree(CharacterSprite.for_monster(&"goblin"))
	assert_null(goblin.monster, "the goblin has none")
	assert_eq(_goblin_print(), GOBLIN_ON_DEV, "the goblin moves as on dev")


# --- R3 ------------------------------------------------------------------------


func test_r3_drawn_frames() -> void:
	var bat: CharacterSprite = autofree(CharacterSprite.for_monster(&"cave_bat"))
	var rest: Rect2i = SpriteBounds.box_of(bat)
	var held := HeldPose.new()
	held.frame = 2
	bat.monster.moves = held
	bat.advance(FRAME)
	assert_eq(bat.monster.frame(), 2, "frame 2 is asked for")
	for shown: StringName in [&"wing_f2", &"wing_back_f2", &"body"]:
		assert_true(sprite_part(bat, shown).visible, "%s shows" % shown)
	for hidden: StringName in [&"wing", &"wing_f1", &"wing_back", &"wing_back_f1"]:
		assert_false(sprite_part(bat, hidden).visible, "%s is hidden" % hidden)
	var sheet: PixelSheet = PixelSheet.load_sheet("%s/cave_bat.png" % MONSTERS)
	assert_eq(
		MonsterFrames.shown(sheet.part_names, 0),
		PackedStringArray(["wing_back", "wing", "body"]),
		"the thumbnail, the milestone and the gallery draw frame 0"
	)
	var box := Rect2i()
	for part_name: String in MonsterFrames.shown(sheet.part_names, 0):
		var part: Rect2i = SpriteBounds.opaque(sheet.part(StringName(part_name)))
		part.position -= sheet.pivot
		box = part if box.size == Vector2i.ZERO else box.merge(part)
	assert_eq(rest, box, "its bounds are frame 0's")
	assert_eq(SpriteBounds.box_of(bat), box, "however its wings stand")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_mock_ups_clock() -> void:
	for windup: float in [0.15, 1.2]:
		for pace: float in [1.0, 3.0]:
			var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
			var life: MonsterLife = slime.monster
			life.pace = pace
			var what: String = "a wind-up of %s s at speed %s" % [windup, pace]
			assert_eq(life.body.u, 0.0, "%s: 0 with no attack" % what)
			slime.play_attack(windup, false)
			assert_almost_eq(life.body.u, 2.0 - 0.65, 0.001, "%s: 2 - lead as it begins" % what)
			slime.advance(windup / 2.0)
			assert_almost_eq(life.body.u, 2.0 - 0.65 / 2.0, 0.001, "%s: half way" % what)
			slime.advance(windup / 2.0)
			assert_almost_eq(life.body.u, 2.0, 0.001, "%s: 2 at the blow" % what)
			slime.advance(0.5 / pace)
			assert_almost_eq(life.body.u, 2.5, 0.001, "%s: half a second on in the game" % what)
			slime.advance(0.31 / pace)
			assert_eq(life.body.u, 0.0, "%s: 0 once the tail has passed" % what)
	var one: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	var two: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	assert_ne(one.monster.body.t, two.monster.body.t, "two slimes made together differ in t")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_pose_and_a_hover() -> void:
	var bat: CharacterSprite = autofree(CharacterSprite.for_monster(&"cave_bat"))
	bat.position = Vector2(100, 50)
	var held := HeldPose.new()
	bat.monster.moves = held
	bat.advance(FRAME)
	var rig: Node2D = _rig_of(bat)
	var feet: Vector2 = Vector2(0.5, 1.0) + Vector2(3, -3) + Vector2(0, -22)
	assert_eq(_feet_of(bat), feet, "shifted by whole pixels, floating 22 up")
	assert_almost_eq(rig.rotation, deg_to_rad(10.0), 0.0001, "leaned")
	assert_almost_eq(rig.scale, Vector2(1.2, 0.9), Vector2(0.0001, 0.0001), "squashed")
	var wing: Sprite2D = sprite_part(bat, &"wing")
	assert_almost_eq(wing.rotation, deg_to_rad(30.0), 0.0001, "its wing turned")
	# The wing has no pivot of its own: the sheet's, which the rig's origin stands at.
	var middle := Vector2(0.5, 0.5)
	assert_eq(wing.transform * middle, Vector2(2, 0) + middle, "nudged by whole pixels")
	assert_eq(bat.position, Vector2(100, 50), "its feet stay where the world put them")
	var box: Rect2i = SpriteBounds.box_of(bat)
	var body: Rect2 = SpriteBounds.body_rect(bat)
	var top: float = 50.0 + World.FEET_LIFT.y + box.position.y - 22.0
	assert_eq(body.position.y, top, "its bounds, and the marks and bubble over them, float with it")
	var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	for share: float in [CombatEffects.NUMBER_HEIGHT, CombatEffects.IMPACT_HEIGHT, 0.4]:
		var unlifted: float = 22.0 * share
		var on_it: float = SpriteBounds.height_on(bat, share)
		assert_eq(
			on_it, unlifted + 22.0, "a number or an effect on it %.2f up is 22 higher" % share
		)
		var on_slime: float = SpriteBounds.height_on(slime, share)
		assert_eq(on_slime, 24.0 * share, "and on a slime where it was")


# --- R6 ------------------------------------------------------------------------


func test_r6_bits_and_pieces() -> void:
	var slime: CharacterSprite = CharacterSprite.for_monster(&"slime")
	add_child_autofree(slime)
	slime.position = Vector2(40, 80)
	slime.area = AREA
	slime.monster.moves = HeldPose.new()  # sheds nothing of its own
	var body: MonsterBody = slime.monster.body
	var bits: MonsterBits = slime.monster.bits
	for i: int in MonsterMoves.MOST_BITS + 1:
		body.shed(MonsterMoves.Bit.MOTE, Vector2(i, -5), Vector2.ZERO, 10.0)
	assert_eq(body.bits(), MonsterMoves.MOST_BITS, "at most 32")
	assert_eq(bits.place(0), Vector2(41, 75), "the 33rd ended the first")
	bits.clear()
	body.shed(MonsterMoves.Bit.GOO, Vector2(0, -10), Vector2.ZERO, 2.0)
	_run_for(slime, 1.0)
	assert_eq(bits.count(), 1, "the goo is there")
	if bits.count() > 0:
		assert_true(bits.stuck(0), "stuck")
		assert_eq(bits.place(0).y, 80.0, "at the room's floor, the row its feet stand on")
	_run_for(slime, 1.1)
	assert_eq(bits.count(), 0, "and gone when its life is")
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var allowed: Array[Color] = [light.colour, light.hot, light.dim, Deepglow.colour(&"fill")]
	for colour: Color in Deepglow.ramp(AREA):
		allowed.append(colour)
	for id: StringName in [&"slime", &"cave_bat"]:
		var moves: MonsterMoves = MonsterMoves.of(id)
		moves.recording = true
		for step: int in 300:
			var u: float = 0.0 if step < 100 else 1.2 + (step - 100) * 0.01
			var posed: MonsterBody = _posed(moves, id, step * 0.02, u)
			if absf(u - 2.0) < 0.005:
				moves.landed(posed)
			moves.draw(posed, null)
		assert_gt(moves.drawn.size(), 50, "%s draws pieces" % id)
		for colour: Color in moves.drawn:
			assert_has(allowed, colour, "%s: drew %s" % [id, colour.to_html()])
			assert_eq(colour.a, 1.0, "opaque")
	_check_bit_colours(allowed)
	assert_ne(slime.monster.visibility_layer & WorldGlow.LAYER, 0, "the canvas glows")
	assert_eq(slime.monster.get_parent(), slime, "one canvas, on the sprite")


## Every colour a bit of each kind shows through its life is in [param allowed].
func _check_bit_colours(allowed: Array[Color]) -> void:
	var bits := MonsterBits.new()
	for kind: MonsterMoves.Bit in [
		MonsterMoves.Bit.GOO, MonsterMoves.Bit.MOTE, MonsterMoves.Bit.SPARK, MonsterMoves.Bit.SHARD
	]:
		bits.add(kind, Vector2.ZERO, Vector2.ZERO, 1.0, 10.0)
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var cave: PackedColorArray = Deepglow.ramp(AREA)
	for step: int in 20:
		for index: int in bits.count():
			var colour: Color = bits.colour(index, light, cave, Deepglow.colour(&"fill"))
			if colour.a > 0.0:
				assert_has(allowed, colour, "a bit in %s" % colour.to_html())
		bits.step(0.049)


# --- R7 ------------------------------------------------------------------------


func test_r7_the_slime() -> void:
	var moves := SlimeMoves.new()
	moves.recording = true
	for t: float in [0.3, 1.1, 2.0]:
		var idle: MonsterBody = _posed(moves, &"slime", t, 0.0)
		assert_almost_eq(idle.squash.x, 1.0 - 0.07 * sin(5.0 * t), 0.0001, "breathes with 5t")
		assert_almost_eq(idle.squash.y, 1.0 + 0.08 * sin(5.0 * t), 0.0001, "both ways")
	var light: DeepglowTone = Deepglow.of_area(AREA)
	moves.drawn.clear()
	moves.draw(_posed(moves, &"slime", 0.1, 0.0), null)
	assert_eq(moves.drawn.count(light.hot), 2, "two beads")
	assert_eq(moves.drawn.count(light.dim), 3 + 2, "three bubbles, and a pixel behind each bead")
	var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	_run_for(slime, 3.0)
	assert_gt(slime.monster.bits.count(), 0, "goo falls within 3 s")
	var top: float = 0.0
	for step: int in 131:
		top = minf(top, _posed(moves, &"slime", 0.0, 1.35 + step * 0.005).shift.y)
	assert_almost_eq(top, -11.0, 0.05, "11 up at the top of the hop")
	var blow: MonsterBody = _posed(moves, &"slime", 0.0, 2.0)
	assert_eq(blow.shift.round(), Vector2(8, 0), "8 forward and on the floor at the blow")
	var after: MonsterBody = _posed(moves, &"slime", 0.0, 2.06)
	assert_lt(after.squash.y, 1.0, "flatter than at rest just after")
	assert_gt(after.squash.x, 1.0, "and wider")
	slime.monster.bits.clear()
	slime.play_attack(0.65, false)
	for i: int in roundi(0.65 / FRAME) - 1:
		slime.advance(FRAME)
	var before: int = slime.monster.bits.count()
	var own: SlimeMoves = slime.monster.moves as SlimeMoves
	assert_lt(own._wave_at, 0.0, "no wave before the blow")
	slime.advance(FRAME * 1.5)
	assert_almost_eq(slime.monster.body.u, 2.0, 0.03, "the blow")
	assert_gte(slime.monster.bits.count(), before + SlimeMoves.SPLASH, "7 drops thrown at the blow")
	assert_eq(own._wave_at, slime.monster.body.t, "and a wave begins")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_cave_bat() -> void:
	var moves := CaveBatMoves.new()
	moves.recording = true
	var frames: PackedStringArray = []
	for step: int in 60:
		var frame: String = str(_posed(moves, &"cave_bat", step * 0.01, 0.0).frame)
		if frames.is_empty() or frames[-1] != frame:
			frames.append(frame)
	assert_string_contains(",".join(frames), "0,1,2,1,0", "wings up, level, down, level")
	var t: float = 0.4
	var idle: MonsterBody = _posed(moves, &"cave_bat", t, 0.0)
	moves.drawn_at.clear()
	moves.draw(idle, null)
	var fang: Vector2 = idle.at_pixel(&"body", CaveBatMoves.FANG)
	assert_has(Array(moves.drawn_at), fang, "a strand hangs at its fang")
	var wound: MonsterBody = _posed(moves, &"cave_bat", t, 1.55)
	var rest := Vector2(-4.0 * sin(1.3 * t), 3.0 * sin(3.1 * t))
	assert_lt(wound.shift.y, rest.y - 4.0, "higher at the end of the wind-up")
	assert_lt(wound.shift.x, rest.x - 4.0, "and further back")
	var blow: MonsterBody = _posed(moves, &"cave_bat", t, 2.0)
	var swooped: Vector2 = blow.shift - rest
	assert_almost_eq(swooped, Vector2(16, 15), Vector2(0.01, 0.01), "16 forward, 15 down")
	assert_eq(blow.frame, 0, "its wings held up at the top of the swoop")
	moves.landed(blow)
	moves.drawn_at.clear()
	moves.draw(blow, null)
	var hung: Vector2 = blow.at_pixel(&"body", CaveBatMoves.FANG)
	assert_does_not_have(Array(moves.drawn_at), hung, "no strand meanwhile")
	assert_eq(moves._struck_at, t, "the arcs begin at the blow")
	assert_gt(moves.drawn_at.size(), 6, "and are drawn")


# --- R9 ------------------------------------------------------------------------


func test_r9_hit_dead_stunned_travelling() -> void:
	var held: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	held.advance(FRAME)
	var own: SlimeMoves = held.monster.moves as SlimeMoves
	own._drip_in = 99.0  # no idle drop, so any bit would be the attack's
	var strikes: Array[int] = [0]
	held.struck.connect(func() -> void: strikes[0] += 1)
	held.play_attack(0.65, false)
	_run_for(held, 0.5)
	assert_lt(_feet_of(held).y, -3.0, "up in its hop when the wind-up is cancelled")
	held.cancel_attack()
	var last: Vector2 = _feet_of(held)
	var largest: float = 0.0
	for i: int in roundi(0.25 / FRAME):
		held.advance(FRAME)
		largest = maxf(largest, _feet_of(held).distance_to(last))
		last = _feet_of(held)
	assert_lte(largest, 3.0, "it eases back, no jump of more than 3 pixels a frame")
	var idle: MonsterBody = _posed(SlimeMoves.new(), &"slime", held.monster.body.t, 0.0)
	assert_almost_eq(held.monster.body.shift, idle.shift, Vector2(0.01, 0.01), "at idle in 0.25 s")
	assert_almost_eq(held.monster.body.squash, idle.squash, Vector2(0.01, 0.01), "squash and all")
	_run_for(held, 1.0)
	assert_eq(strikes[0], 0, "a cancelled wind-up strikes nothing")
	assert_lt(own._wave_at, 0.0, "lands nothing")
	assert_eq(held.monster.bits.count(), 0, "and sheds nothing")

	var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	var material: ShaderMaterial = _rig_of(slime).material as ShaderMaterial
	slime.advance(FRAME)
	var still: Vector2 = _feet_of(slime)
	slime.play_hit()
	slime.advance(0.02)
	var flash: float = material.get_shader_parameter("flash")
	assert_eq(flash, 1.0, "a hit flashes it white")
	assert_lt(_feet_of(slime).x, still.x, "and knocks it back")
	_run_for(slime, 0.4)
	slime.held = true
	var asked: int = slime.monster.poses
	_run_for(slime, 0.5)
	assert_eq(slime.monster.poses, asked, "stunned, its script is not asked")
	slime.held = false
	watch_signals(slime)
	slime.play_death()
	_run_for(slime, CharacterSprite.DEATH_TIME + 0.1)
	assert_signal_emitted(slime, "died", "a death plays out")
	assert_false(slime.visible, "and it is gone")
	assert_eq(slime.monster.poses, asked, "dead, its script is not asked")
	var walker: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	walker.play_walk()
	var lifted: bool = false
	for i: int in 60:
		walker.advance(FRAME)
		var posed: Vector2 = walker.monster.body.figure() * Vector2(0.5, 1.0)
		lifted = lifted or _feet_of(walker).y < posed.y - 0.5
	assert_true(lifted, "a travelling slime's feet leave the floor by the rig's hop")
	var bat: CharacterSprite = autofree(CharacterSprite.for_monster(&"cave_bat"))
	bat.play_walk()
	for i: int in 60:
		bat.advance(FRAME)
		assert_eq(
			_rig_of(bat).transform, bat.monster.body.figure(), "a bat travels by its idle only"
		)


# --- R10 -----------------------------------------------------------------------


func test_r10_the_rim() -> void:
	var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	slime.area = AREA
	var texture: Texture2D = sprite_part(slime, &"body").texture
	var drawn: Image = _drawn_part(texture)
	var sheet: PixelSheet = PixelSheet.load_sheet("%s/slime.png" % MONSTERS)
	var own: Image = _drawn_part(sheet.part(&"body"))
	var top: Color = Deepglow.colour(&"mossy_hollow_4") * 0.8
	var side: Color = Deepglow.of_area(AREA).colour * 0.15
	var near: float = 1.0 / 255.0
	# Row 10 is its top, with nothing above x 10; x 4 of row 16 has nothing to its left.
	for at: Vector2i in [Vector2i(10, 10), Vector2i(4, 16)]:
		var edge: Color = drawn.get_pixelv(at)
		var least: Color = top if at.y == 10 else side
		var lifted: Vector3 = Vector3(edge.r, edge.g, edge.b)
		var floor_of: Vector3 = Vector3(least.r, least.g, least.b) - Vector3.ONE * near
		for channel: int in 3:
			var got: float = lifted[channel]
			var least_channel: float = floor_of[channel]
			assert_gte(got, least_channel, "%s lifted" % at)
	var inside := Vector2i(10, 14)
	assert_eq(drawn.get_pixelv(inside), own.get_pixelv(inside), "inside, as drawn")
	var lit := Vector2i(8, 19)
	assert_eq(drawn.get_pixelv(lit), own.get_pixelv(lit), "a lit one as drawn")
	var again: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	again.area = AREA
	assert_same(sprite_part(again, &"body").texture, texture, "made once, the same texture")


# --- R11 -----------------------------------------------------------------------


func test_r11_it_blinks() -> void:
	var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	slime.area = AREA
	var eye := Vector2i(12, 16)
	var fill: Color = Deepglow.colour(&"fill")
	var lit: Color = Deepglow.of_area(AREA).colour
	var shut: float = 0.0
	var step: float = 0.01
	var last: Texture2D = null
	var colour: Color = Color.BLACK
	for i: int in roundi(MonsterLife.BLINK_EVERY / step):
		slime.advance(step)
		var texture: Texture2D = sprite_part(slime, &"body").texture
		if texture != last:
			last = texture
			colour = _drawn_part(texture).get_pixelv(eye)
		if colour.is_equal_approx(fill):
			shut += step
		else:
			assert_true(colour.is_equal_approx(lit), "open, its eye is lit")
	assert_almost_eq(shut, MonsterLife.BLINK, 0.015, "shut 0.11 s in each 3.1 s")


# --- R12 -----------------------------------------------------------------------


## A scripted monster waiting on the stage shown, shown or hidden as [param showing] says; null
## for none.
func _scripted(showing: bool) -> CharacterSprite:
	for id: int in _world._waiting:
		var sprite: CharacterSprite = _world.character(id)
		if sprite != null and sprite.monster != null and sprite.visible == showing:
			return sprite
	return null


func test_r12_seen_it_glows_unseen_it_is_nothing() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	_play_frame(false)
	_play_frame(false)
	var unseen: CharacterSprite = _scripted(false)
	assert_not_null(unseen, "a slime or bat waits in the black")
	if unseen == null:
		return
	var id: int = -1
	for waiting: int in _world._waiting:
		if _world.character(waiting) == unseen:
			id = waiting
	var asked: int = unseen.monster.poses
	unseen.monster.body.shed(MonsterMoves.Bit.GOO, Vector2.ZERO, Vector2.ZERO, 1.0)
	for i: int in 30:
		_play_frame()
	assert_eq(unseen.monster.poses, asked, "its script is not run")
	assert_eq(unseen.monster.bits.count(), 0, "it sheds nothing")
	assert_false(unseen.visible, "nothing of it shows")
	assert_ne(_world.eyes.part(id), &"", "the eyes in the black are UnseenEyes'")
	_walk_until(func() -> bool: return _scripted(true) != null, "a slime or bat comes into sight")
	var seen: CharacterSprite = _scripted(true)
	if seen == null:
		return
	assert_eq(seen.z_index, World.DEEPGLOW_Z, "drawn over the darkness")
	assert_false(seen.z_as_relative, "at that height wherever it is")
	assert_ne(seen.visibility_layer & WorldGlow.LAYER, 0, "in the glow")
	var asked_seen: int = seen.monster.poses
	_play_frame()
	assert_gt(seen.monster.poses, asked_seen, "and its script runs")


# --- R13 -----------------------------------------------------------------------


func test_r13_still_in_a_stall() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	_play_frame(false)
	var slime: CharacterSprite = CharacterSprite.for_monster(&"slime")
	_world.add_child(slime)
	slime.position = _world.character(_sim.party.heroes[0].id).position
	slime.advance(FRAME)
	slime.monster.body.shed(MonsterMoves.Bit.GOO, Vector2.ZERO, Vector2.ZERO, 5.0)
	assert_eq(slime.monster.bits.count(), 1, "a bit sheds while all is well")
	_world._catching_up = true
	slime.advance(FRAME)
	assert_eq(slime.monster.bits.count(), 0, "those there go in a stall")
	slime.monster.body.shed(MonsterMoves.Bit.GOO, Vector2.ZERO, Vector2.ZERO, 5.0)
	_run_for(slime, 2.0)
	assert_eq(slime.monster.bits.count(), 0, "and none begins")
	_world._catching_up = false
	var nodes: Array[Node] = slime.find_children("*", "", true, false)
	var sheet: PixelSheet = PixelSheet.load_sheet("%s/slime.png" % MONSTERS)
	var expected: int = 2 + sheet.part_names.size() + 1
	assert_eq(nodes.size(), expected, "the Mirror, the Rig, its parts and one canvas")
	slime.free()
