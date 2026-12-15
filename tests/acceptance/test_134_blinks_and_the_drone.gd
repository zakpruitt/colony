extends MainFixture
## Spec 134: heroes with eyes blink, the Tinker's drone hovers on its own beside it with its blades
## spinning, and the lamp on its pack blinks. Headless Godot draws nothing, so these read the
## textures the parts are drawn with, the nodes' transforms and what the hero's life draws. A lone
## sprite here processes nothing by itself: each frame poses it by hand, as the world does.

const HEROES_DIR: String = "res://assets/sprites/heroes"
const CLASSES: Array[StringName] = [
	&"knight", &"mage", &"rogue", &"cleric", &"ranger", &"bard", &"tinker", &"witch_doctor"
]
const KNIGHT: int = 1
## Where a lone sprite stands, its feet on this row.
const SPOT: Vector2 = Vector2(200, 160)
## Room for floating-point error, in pixels.
const NEAR: float = 0.001
## What each class's sprite measured, and its picture, on `dev` before this spec: its box at rest,
## its reach through a fight measured by the first sprite made (a phase of 0), the MD5 of its
## picture's pixels, and the sum of its body's height over 90 frames of a heavy swing from a phase
## of 0 (the lift of spec 130 in it).
## The pictures' sums are those of spec 233's cut, which holds a hat's height over the crown.
const BEFORE: Dictionary[StringName, Array] = {
	&"knight": [Rect2i(-8, -31, 16, 32), 28.2900, "f8f718404f00c2af9a582016c47dca36", -53.3341],
	&"mage": [Rect2i(-10, -31, 21, 32), 29.3462, "77786bdfa7e0d5e960604738371d698d", -64.7254],
	&"rogue": [Rect2i(-11, -29, 19, 30), 18.4157, "2671d5c0f9e1eaa3b44b658f2e9c6d09", -53.3341],
	&"cleric": [Rect2i(-8, -31, 18, 32), 30.3091, "1b9f3953691d345cae4a162e9b2410b5", -74.2414],
	&"ranger": [Rect2i(-15, -27, 25, 28), 22.5962, "227fb6348196b77951187b1adf408745", -66.3845],
	&"bard": [Rect2i(-10, -29, 19, 30), 19.5943, "d2d2bdef82359ec87c9e4ca41e613b10", -53.3341],
	&"tinker": [Rect2i(-14, -28, 23, 29), 23.4715, "bfbd70b5e3cc0ecbd17025d6e1e180a8", -53.3341],
	&"witch_doctor":
	[Rect2i(-8, -30, 19, 31), 30.3304, "b6ad2dab234ce50be0997f0cf65ffb49", -55.7062],
}

# --- Helpers -------------------------------------------------------------------


## A hero of [param class_id] standing alone at SPOT, facing right, processing nothing by itself
## (its life neither: [method _live_frame] moves both).
func _lone(class_id: StringName) -> CharacterSprite:
	var holder := Node2D.new()
	add_child_autofree(holder)
	var sprite: CharacterSprite = CharacterSprite.for_hero(class_id)
	sprite.set_process(false)
	holder.add_child(sprite)
	sprite.position = SPOT
	for child: Node in sprite.get_children():
		if child is HeroCloth:
			child.set_process(false)
	_life(sprite).set_process(false)
	return sprite


## One frame of [param sprite], [param seconds] long: posed, and its life moved on, as the world and
## the life's own _process do in the game.
static func _live_frame(sprite: CharacterSprite, seconds: float = STEP) -> void:
	sprite.advance(seconds)
	_life(sprite).advance(seconds)


## One frame of a fallen [param sprite] rising, [param into] seconds into its rise, as FallenParty
## plays it: posed anew partway into its collapse, and its life moved on by the frame.
static func _rising_step(sprite: CharacterSprite, into: float) -> void:
	var over: float = 1.0 - smoothstep(0.0, 1.0, into / FallenParty.STAND_SECONDS)
	FallenParty._pose(
		sprite, lerpf(CharacterSprite.DEATH_POP_TIME + 0.001, FallenParty.FALL_AT, over)
	)
	_life(sprite).advance(STEP)


static func _life(sprite: CharacterSprite) -> HeroLife:
	return sprite.get_node("Mirror/Life") as HeroLife


static func _body_rig(sprite: CharacterSprite) -> Node2D:
	return sprite.get_node("Mirror/Rig") as Node2D


static func _baked_sheet(class_id: StringName) -> PixelSheet:
	return PixelSheet.load_sheet("%s/%s.png" % [HEROES_DIR, class_id])


## The colour [param part]'s texture has now at canvas pixel [param at].
static func _drawn_colour(part: Sprite2D, at: Vector2i) -> Color:
	var atlas: AtlasTexture = part.texture as AtlasTexture
	var image: Image = SpriteBounds.image_of(atlas.atlas)
	return image.get_pixelv(Vector2i(atlas.region.position) + at)


## The canvas pixels at which two textures of one part differ.
static func _differing(a: Texture2D, b: Texture2D) -> Array[Vector2i]:
	var first: AtlasTexture = a as AtlasTexture
	var second: AtlasTexture = b as AtlasTexture
	var one: Image = SpriteBounds.image_of(first.atlas)
	var two: Image = SpriteBounds.image_of(second.atlas)
	var found: Array[Vector2i] = []
	for y: int in int(first.region.size.y):
		for x: int in int(first.region.size.x):
			var at := Vector2i(x, y)
			var left: Color = one.get_pixelv(Vector2i(first.region.position) + at)
			var right: Color = two.get_pixelv(Vector2i(second.region.position) + at)
			if not left.is_equal_approx(right):
				found.append(at)
	return found


## The `e` and `E` pixels of [param part_name] in [param class_id]'s .px source.
static func _eyes_in_source(class_id: StringName, part_name: String) -> Array[Vector2i]:
	var text: String = FileAccess.get_file_as_string("%s/%s.px" % [HEROES_DIR, class_id])
	var found: Array[Vector2i] = []
	var row: int = -1
	for line: String in text.split("\n"):
		var trimmed: String = line.strip_edges()
		if trimmed.begins_with("["):
			row = 0 if trimmed.begins_with("[%s]" % part_name) else -1
			continue
		if row < 0 or trimmed.is_empty():
			continue
		for x: int in trimmed.length():
			if trimmed[x] == "e" or trimmed[x] == "E":
				found.append(Vector2i(x, row))
		row += 1
	return found


## Seconds of frames of [param sprite]; returns, per frame, whether its eyes were shut.
static func _blinks_over(sprite: CharacterSprite, seconds: float) -> Array[bool]:
	var shut: Array[bool] = []
	for i: int in roundi(seconds / STEP):
		_live_frame(sprite)
		shut.append(_life(sprite).blinking())
	return shut


## The runs of true in [param shut], as [start frame, length in frames].
static func _runs(shut: Array[bool]) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for i: int in shut.size():
		if shut[i] and (i == 0 or not shut[i - 1]):
			found.append(Vector2i(i, 0))
		if shut[i]:
			found[-1].y += 1
	return found


## The lowest pixel edge of [param part] as drawn now, in its sprite's parent's pixels.
static func _lowest_drawn(sprite: CharacterSprite, part: Sprite2D) -> float:
	var box: Rect2i = SpriteBounds.opaque(part.texture as AtlasTexture)
	var to_parent: Transform2D = (
		(sprite.get_parent() as Node2D).global_transform.affine_inverse() * part.global_transform
	)
	var low: float = -INF
	var at: Vector2 = part.offset + Vector2(box.position)
	var size := Vector2(box.size)
	for corner: Vector2 in [at, at + Vector2(size.x, 0), at + Vector2(0, size.y), at + size]:
		low = maxf(low, (to_parent * corner).y)
	return low


# --- R1 ------------------------------------------------------------------------


func test_r1_the_game_reads_them() -> void:
	var knight: PixelSheet = _baked_sheet(&"knight")
	var eyes: Array[Vector2i] = knight.eyes(&"head")
	assert_false(eyes.is_empty(), "the knight has eyes")
	assert_eq(eyes, _eyes_in_source(&"knight", "head"), "the e and E of its head")
	assert_eq(knight.eyes(&"arm"), [] as Array[Vector2i], "its arm has none")
	assert_eq(_baked_sheet(&"tinker").eyes(&"head"), [] as Array[Vector2i], "the Tinker's has none")
	for id: StringName in CLASSES:
		var sheet: PixelSheet = _baked_sheet(id)
		for part_name: String in sheet.part_names:
			assert_eq(
				sheet.eyes(StringName(part_name)),
				_eyes_in_source(id, part_name),
				"%s %s: its eyes as drawn" % [id, part_name]
			)
	assert_push_error_count(0)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_hero_blinks() -> void:
	# A blink's length to a frame stands on the Knight's phase, which the count of sprites gives.
	CharacterSprite._created = 0
	var knight: CharacterSprite = _lone(&"knight")
	var head: Sprite2D = sprite_part(knight, &"head")
	var open: Texture2D = head.texture
	var eyes: Array[Vector2i] = _baked_sheet(&"knight").eyes(&"head")
	var fill: Color = Deepglow.colour(&"fill")
	var shut_frames: Array[bool] = []
	var shut_seen: Texture2D = null
	for i: int in roundi(20.0 / STEP):
		_live_frame(knight)
		var shut: bool = _life(knight).blinking()
		shut_frames.append(shut)
		if shut and shut_seen == null:
			shut_seen = head.texture
		if not shut:
			assert_same(head.texture, open, "open eyes draw the head as it is")
		elif head.texture != shut_seen:
			fail_test("every blink draws the same shut head")
	var runs: Array[Vector2i] = _runs(shut_frames)
	assert_between(runs.size(), 4, 7, "blinks in 20 s")
	for run: Vector2i in runs:
		assert_almost_eq(run.y * STEP, HeroLife.BLINK, STEP, "each blink lasts 0.11 s")
	assert_not_null(shut_seen, "a blink was seen")
	if shut_seen != null:
		assert_eq(_differing(open, shut_seen), eyes, "a blink changes the eye pixels alone")
		var shut_head := Sprite2D.new()
		shut_head.texture = shut_seen
		for eye: Vector2i in eyes:
			assert_eq(_drawn_colour(shut_head, eye), fill, "shut: the fill at %s" % eye)
			assert_ne(_drawn_colour(head, eye), fill, "open: its eye at %s" % eye)
		shut_head.free()
	var gaps: Array[int] = []
	for index: int in range(1, runs.size()):
		gaps.append(runs[index].x - runs[index - 1].x)
	for gap: int in gaps:
		assert_eq(gap, gaps[0], "one rhythm for a hero")
	if not gaps.is_empty():
		var every: float = gaps[0] * STEP
		var known: bool = false
		for period: float in HeroLife.BLINK_EVERY:
			known = known or absf(every - period) <= STEP
		assert_true(known, "once every 3.1, 3.7 or 4.3 s (%.2f)" % every)

	var first: CharacterSprite = _lone(&"knight")
	var second: CharacterSprite = _lone(&"knight")
	var first_runs: Array[Vector2i] = _runs(_blinks_over(first, 10.0))
	var second_runs: Array[Vector2i] = _runs(_blinks_over(second, 10.0))
	for one: Vector2i in first_runs:
		for other: Vector2i in second_runs:
			assert_ne(one.x, other.x, "two knights do not blink together")

	var turned: CharacterSprite = _lone(&"knight")
	turned.set_facing(-1)
	var turned_head: Sprite2D = sprite_part(turned, &"head")
	var turned_open: Texture2D = turned_head.texture
	var caught: bool = false
	for i: int in roundi(10.0 / STEP):
		if not turned.is_attacking():
			turned.play_attack(0.4, false)
		_live_frame(turned)
		if _life(turned).blinking() and absf(turned_head.rotation) > 0.05:
			caught = true
			break
	assert_true(caught, "a blink while the head is turned")
	assert_lt((_body_rig(turned).get_parent() as Node2D).scale.x, 0.0, "and mirrored")
	assert_eq(_differing(turned_open, turned_head.texture), eyes, "the turned head's eyes shut")
	for eye: Vector2i in eyes:
		assert_eq(_drawn_colour(turned_head, eye), fill, "at its eye pixel %s" % eye)

	var tinker: CharacterSprite = _lone(&"tinker")
	var tinker_head: Sprite2D = sprite_part(tinker, &"head")
	var tinker_open: Texture2D = tinker_head.texture
	var blinked: bool = false
	for i: int in roundi(20.0 / STEP):
		_live_frame(tinker)
		blinked = blinked or _life(tinker).blinking() or tinker_head.texture != tinker_open
	assert_false(blinked, "a Tinker never blinks")

	var stunned: CharacterSprite = _lone(&"knight")
	var frames: int = 0
	while not _life(stunned).blinking() and frames < 600:
		_live_frame(stunned)
		frames += 1
	assert_true(_life(stunned).blinking(), "(a blink began)")
	_live_frame(stunned, 0.05)
	stunned.held = true
	var shut_for: float = 0.05
	while _life(stunned).blinking() and shut_for < 1.0:
		_live_frame(stunned)
		shut_for += STEP
	assert_almost_eq(
		shut_for, HeroLife.BLINK, STEP, "a hero stunned mid-blink opens its eyes on time"
	)
	assert_push_error_count(0)


# --- R3 ------------------------------------------------------------------------


func test_r3_not_while_hit_or_fallen() -> void:
	var knight: CharacterSprite = _lone(&"knight")
	var head: Sprite2D = sprite_part(knight, &"head")
	var open: Texture2D = head.texture
	var life: HeroLife = _life(knight)
	var frames: int = 0
	while not life.blinking() and frames < 600:
		_live_frame(knight)
		frames += 1
	assert_true(life.blinking(), "a first blink")
	var every: int = 0
	while life.blinking():
		_live_frame(knight)
		every += 1
	while not life.blinking() and every < 600:
		_live_frame(knight)
		every += 1
	# The second blink came [every] frames after the first: the next comes as long after this one.
	for i: int in every - 2:
		_live_frame(knight)
	assert_false(life.blinking(), "two frames before the next blink")
	knight.play_hit()
	var during_flash: bool = false
	for i: int in roundi(0.4 / STEP):
		_live_frame(knight)
		during_flash = during_flash or life.blinking()
	assert_false(during_flash, "a blink due during a flash does not happen")
	assert_same(head.texture, open, "the eyes are open after the flash")

	# On to two frames before the blink after that, then fall.
	for i: int in every - 2 - roundi(0.4 / STEP):
		_live_frame(knight)
	assert_false(life.blinking(), "two frames before the next blink again")
	knight.play_death()
	var while_fallen: bool = false
	for i: int in roundi(1.0 / STEP):
		_live_frame(knight)
		while_fallen = while_fallen or life.blinking()
	assert_true(knight.is_dead(), "it lies fallen")
	assert_false(while_fallen, "a blink due while fallen does not happen")
	assert_same(head.texture, open, "the eyes are open while fallen")
	knight.revive()
	assert_false(life.blinking(), "and as it rises")
	assert_same(head.texture, open, "the eyes are open as it rises")
	assert_push_error_count(0)


# --- R4 ------------------------------------------------------------------------


func test_r4_the_drone_hovers_alone() -> void:
	var tinker: CharacterSprite = _lone(&"tinker")
	var drone: Sprite2D = sprite_part(tinker, &"drone")
	var rig: Node2D = _body_rig(tinker)
	assert_ne(drone.get_parent(), rig, "the drone is not on the body")
	var rest: Vector2 = drone.global_position
	tinker.play_move(&"heavy_swing", 0.5)
	var leaned: bool = false
	var lifted: bool = false
	var heights: Dictionary[float, bool] = {}
	# The worst of each, over the frames: across, beyond the bob, off a whole pixel, turned, scaled.
	var worst: PackedFloat64Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	for i: int in roundi(1.5 / STEP):
		_live_frame(tinker)
		leaned = leaned or absf(rig.rotation) > 0.05
		lifted = lifted or rig.position.y < -0.5
		var at: Vector2 = drone.global_position
		var bob: float = at.y - rest.y
		var scaled: Vector2 = (drone.global_scale - Vector2.ONE).abs()
		var now: Array[float] = [
			absf(at.x - rest.x),
			absf(bob) - HeroLife.DRONE_BOB,
			absf(bob - roundf(bob)),
			absf(drone.global_rotation),
			maxf(scaled.x, scaled.y),
		]
		for index: int in now.size():
			worst[index] = maxf(worst[index], now[index])
		heights[roundf(bob)] = true
	assert_lt(worst[0], NEAR, "the drone keeps its place across")
	assert_lt(worst[1], NEAR, "and up and down within its bob")
	assert_lt(worst[2], NEAR, "by whole pixels")
	assert_lt(worst[3], NEAR, "it does not lean")
	assert_lt(worst[4], NEAR, "nor squash")
	assert_true(leaned, "the body leans in the swing")
	assert_true(lifted, "and lifts")
	assert_gte(heights.size(), 3, "the drone rises and sinks (%s)" % [heights.keys()])

	var t: float = _life(tinker)._clock
	var expected: float = -roundf(HeroLife.DRONE_BOB * sin(3.2 * t))
	assert_almost_eq(drone.global_position.y - rest.y, expected, NEAR, "round(2 sin(3.2 t))")

	var left: CharacterSprite = _lone(&"tinker")
	var left_drone: Sprite2D = sprite_part(left, &"drone")
	var right_at: Vector2 = left_drone.global_position
	left.set_facing(-1)
	left.advance(0.0)
	assert_almost_eq(
		left_drone.global_position.x - SPOT.x,
		1.0 - (right_at.x - SPOT.x),
		NEAR,
		"mirrored with the facing"
	)
	assert_lt(left_drone.global_transform.x.x, 0.0, "drawn mirrored")

	var look: ShaderMaterial = rig.material as ShaderMaterial
	assert_true(drone.use_parent_material, "the drone draws with its holder's material")
	assert_same((drone.get_parent() as CanvasItem).material, look, "which is the body's")
	tinker.play_hit()
	_live_frame(tinker)
	var flashed: float = look.get_shader_parameter("flash")
	assert_eq(flashed, 1.0, "so it flashes white with a hit")
	tinker.look.set_status(Color.RED, 0.5, 1.0)
	var tinted: float = look.get_shader_parameter("tint_share")
	assert_eq(tinted, 0.5, "and takes a status's tint")
	tinker.visible = false
	assert_false(drone.is_visible_in_tree(), "it hides when the hero is hidden")
	tinker.visible = true
	assert_true(drone.visibility_layer & WorldGlow.LAYER != 0, "it glows")
	assert_true(_life(tinker).visibility_layer & WorldGlow.LAYER != 0, "and so does its holder")

	# Fallen as FallenParty lays a hero down: part way into its collapse, a quarter turn about its
	# feet, lifted so its back lies on the floor.
	var fallen: CharacterSprite = _lone(&"tinker")
	var fallen_drone: Sprite2D = sprite_part(fallen, &"drone")
	FallenParty._pose(fallen, FallenParty.FALL_AT)
	assert_eq(_life(fallen).transform, _body_rig(fallen).transform, "it falls with the body")
	var box: Rect2i = SpriteBounds.box_of(fallen)
	fallen.rotation = -PI / 2.0
	fallen.position = SPOT - Vector2(0.0, -box.position.x)
	var floor_edge: float = SPOT.y + 1.0
	var low: float = _lowest_drawn(fallen, fallen_drone)
	assert_lte(
		absf(low - floor_edge), 3.0, "a fallen Tinker's drone lies on the floor (%.1f)" % low
	)
	assert_push_error_count(0)


# --- R5 ------------------------------------------------------------------------


func test_r4_a_stunned_drone_still_hovers() -> void:
	var tinker: CharacterSprite = _lone(&"tinker")
	var drone: Sprite2D = sprite_part(tinker, &"drone")
	tinker.held = true
	var heights: Dictionary[float, bool] = {}
	for i: int in roundi(1.0 / STEP):
		_live_frame(tinker)
		heights[drone.global_position.y] = true
	assert_gte(heights.size(), 3, "a held Tinker's drone still bobs")
	assert_push_error_count(0)


func test_r5_the_blades_spin() -> void:
	var tinker: CharacterSprite = _lone(&"tinker")
	var life: HeroLife = _life(tinker)
	var drone: Sprite2D = sprite_part(tinker, &"drone")
	var top: int = SpriteBounds.opaque(drone.texture as AtlasTexture).position.y
	var pivot: Vector2 = Vector2(_baked_sheet(&"tinker").pivot)
	var colour: Color = Deepglow.of_class(&"tinker").colour
	var full: Array[int] = [1, 2, 3, 4, 5, 6, 7]
	var gapped: Array[int] = [2, 3, 5, 6]
	var changes: int = 0
	var before: Array[int] = []
	var heights: Dictionary[float, bool] = {}
	for i: int in roundi(1.0 / STEP):
		_live_frame(tinker)
		var columns: Array[int] = []
		for rect: Rect2 in life.blades():
			assert_eq(int(rect.position.y), top - 1, "one row above the drone's top")
			assert_eq(rect.size.y, 1.0, "one row")
			for x: int in int(rect.size.x):
				columns.append(int(rect.position.x) + x)
		assert_true(columns == full or columns == gapped, "seven or four pixels: %s" % [columns])
		if not before.is_empty() and columns != before:
			changes += 1
		before = columns
		# The row as drawn, in the world, against the drone's own pixels drawn there.
		var row: Vector2 = life.global_transform * (Vector2(1, top - 1) - pivot)
		var drone_row: Vector2 = drone.global_transform * (drone.offset + Vector2(1, top - 1))
		assert_almost_eq(row, drone_row, Vector2.ONE * NEAR, "the blades ride the drone")
		heights[row.y] = true
	assert_almost_eq(changes, int(HeroLife.BLADES_PER_SECOND), 1, "22 changes a second")
	assert_gte(heights.size(), 2, "they bob with the drone")
	assert_eq(life._colour, colour, "in the Tinker's colour")
	assert_true(_life(_lone(&"knight")).blades().is_empty(), "a knight has no blades")

	var rising: CharacterSprite = _lone(&"tinker")
	var rising_life: HeroLife = _life(rising)
	var turns: int = 0
	var shown: Array[Rect2] = rising_life.blades()
	for i: int in roundi(1.0 / STEP):
		_rising_step(rising, fposmod(i * STEP, FallenParty.STAND_SECONDS))
		turns += 0 if is_same(rising_life.blades(), shown) else 1
		shown = rising_life.blades()
	assert_almost_eq(turns, int(HeroLife.BLADES_PER_SECOND), 1, "22 a second as it rises")
	assert_push_error_count(0)


# --- R6 ------------------------------------------------------------------------


func test_r6_the_lamp_blinks() -> void:
	var tinker: CharacterSprite = _lone(&"tinker")
	var body: Sprite2D = sprite_part(tinker, &"body")
	var lit_texture: Texture2D = body.texture
	var own: Color = _drawn_colour(body, HeroLife.LAMP)
	var dim: Color = Deepglow.colour(&"tinker_dim")
	assert_ne(own, dim, "the lamp starts in its own colour")
	var lit: float = 0.0
	var dim_texture: Texture2D = null
	for i: int in roundi(13.0 / STEP):
		_live_frame(tinker)
		if body.texture == lit_texture:
			lit += STEP
		elif dim_texture == null:
			dim_texture = body.texture
		elif body.texture != dim_texture:
			fail_test("one dim texture")
	assert_almost_eq(lit, 3.0, STEP, "lit 0.3 s of every 1.3 s")
	assert_not_null(dim_texture, "the lamp dims")
	if dim_texture == null:
		return
	assert_eq(_differing(lit_texture, dim_texture), [HeroLife.LAMP], "at the body's 7,14 alone")
	var dim_body := Sprite2D.new()
	dim_body.texture = dim_texture
	assert_eq(_drawn_colour(dim_body, HeroLife.LAMP), dim, "in tinker_dim")
	dim_body.free()

	var walker: CharacterSprite = _lone(&"tinker")
	var walker_body: Sprite2D = sprite_part(walker, &"body")
	walker.play_walk()
	var seen: Dictionary[bool, bool] = {}
	for i: int in roundi(3.0 / STEP):
		_live_frame(walker)
		if absf(_body_rig(walker).rotation) > 0.01:
			seen[walker_body.texture == lit_texture] = true
		assert_eq(walker_body.get_parent(), _body_rig(walker), "the lamp is on the body")
	assert_eq(seen.size(), 2, "lit and dim through a walk")

	var rising: CharacterSprite = _lone(&"tinker")
	var rising_body: Sprite2D = sprite_part(rising, &"body")
	var rising_lit: Texture2D = rising_body.texture
	var lit_rising: float = 0.0
	for i: int in roundi(2.6 / STEP):
		_rising_step(rising, fposmod(i * STEP, FallenParty.STAND_SECONDS))
		lit_rising += STEP if rising_body.texture == rising_lit else 0.0
	assert_almost_eq(lit_rising, 0.6, STEP, "lit 0.3 s of every 1.3 s as it rises")
	assert_push_error_count(0)


# --- R7 ------------------------------------------------------------------------


func test_r7_cheap_and_out_of_the_way() -> void:
	for id: StringName in CLASSES:
		var sprite: CharacterSprite = _lone(id)
		sprite._phase = 0.0
		var before: Array = BEFORE[id]
		var box: Rect2i = before[0]
		var reach: float = before[1]
		var picture_sum: String = before[2]
		var lift_before: float = before[3]
		assert_eq(SpriteBounds.box_of(sprite), box, "%s: its box as on dev" % id)
		# The reach is measured on a sprite of its own, at the phase of the sprites made so far.
		SpriteBounds._reaches.erase(SpriteBounds._sheet_path(sprite))
		var measure: Callable = func() -> float: return SpriteBounds.reach(sprite)
		var reach_now: float = as_first_sprite(measure, 0)
		assert_almost_eq(reach_now, reach, 0.001, "%s: its reach" % id)
		var picture: PackedByteArray = HeroPortrait.of(id).get_image().get_data()
		assert_eq(picture.hex_encode().md5_text(), picture_sum, "%s: its picture" % id)
		sprite.play_move(&"heavy_swing", 0.5)
		var lift: float = 0.0
		for i: int in 90:
			_live_frame(sprite)
			lift += _body_rig(sprite).position.y
		assert_almost_eq(lift, lift_before, 0.001, "%s: lifted as on dev" % id)

	# A redraw only when something drawn changed, and nothing made as it plays: the life is drawn
	# again only as its blades turn, the body only as its lamp switches, the drone never.
	var tinker: CharacterSprite = _lone(&"tinker")
	var life: HeroLife = _life(tinker)
	var body: Sprite2D = sprite_part(tinker, &"body")
	var drone: Sprite2D = sprite_part(tinker, &"drone")
	var made: int = HeroLife.made
	await get_tree().process_frame
	await get_tree().process_frame
	# Drawn, and textures given, since the counting began: the life, the drone, the body's texture.
	var counted: Array[int] = [0, 0, 0]
	life.draw.connect(func() -> void: counted[0] += 1)
	drone.draw.connect(func() -> void: counted[1] += 1)
	body.texture_changed.connect(func() -> void: counted[2] += 1)
	var turns: int = 0
	var switches: int = 0
	var still: int = 0
	var blades: Array[Rect2] = life.blades()
	var texture: Texture2D = body.texture
	for i: int in roundi(2.0 / STEP):
		_live_frame(tinker)
		var turned: bool = not is_same(life.blades(), blades)
		var switched: bool = body.texture != texture
		turns += 1 if turned else 0
		switches += 1 if switched else 0
		still += 1 if not turned and not switched else 0
		blades = life.blades()
		texture = body.texture
		await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(turns, 0, "(the blades turned)")
	assert_eq(counted[0], turns, "the life is drawn once for each turn of the blades")
	assert_eq(counted[1], 0, "the drone is never drawn again")
	assert_eq(counted[2], switches, "the body's texture is given only as the lamp switches")
	assert_gt(still, 0, "some frames change nothing")
	var knight: CharacterSprite = _lone(&"knight")
	var head: Sprite2D = sprite_part(knight, &"head")
	var given: Array[int] = [0]
	head.texture_changed.connect(func() -> void: given[0] += 1)
	var shuts: int = 0
	var was: bool = false
	for shut: bool in _blinks_over(knight, 5.0):
		shuts += 1 if shut != was else 0
		was = shut
	assert_gt(shuts, 0, "the knight blinked")
	assert_eq(given[0], shuts, "a knight's head is given a texture as its eyes shut and open")
	assert_eq(HeroLife.made, made, "no texture made as they play")

	# Nothing moves on while the world catches up after a stall, and a blink then ends.
	var main: Main = _main()
	for i: int in 30:
		_frame(main)
	var hero: CharacterSprite = main.world.character(KNIGHT)
	var hero_life: HeroLife = _life(hero)
	for i: int in 600:
		if hero_life.blinking():
			break
		hero_life.advance(STEP)
	assert_true(hero_life.blinking(), "(the knight's eyes are shut)")
	var clock: float = hero_life._clock
	_frame(main, World.STALL_TICKS + 5)
	assert_true(main.world.catching_up(), "a stalled frame")
	assert_false(hero_life.blinking(), "its eyes open as the world catches up")
	hero_life.advance(STEP)
	assert_eq(hero_life._clock, clock, "its life stands still")
	_frame(main)
	assert_false(main.world.catching_up(), "caught up")
	hero_life.advance(STEP)
	assert_gt(hero_life._clock, clock, "and moves on after")
	assert_push_error_count(0)
