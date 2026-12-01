extends "res://tests/support/dark_stage_fixture.gd"
## Spec 148: the spider, the goblin and the Slime King brought in as the world sheet draws them,
## each moved by a script of its own. Headless Godot draws nothing, so these read the poses, the
## textures and what a script records it drew.

const SPEC_SHEETS: String = "res://specs/144-monsters-that-move-by-their-own-script/sheets"
const MONSTERS: String = "res://assets/sprites/monsters"
const AREA: StringName = &"mossy_hollow"
const FRAME: float = 1.0 / 60.0
const THREE: Array[StringName] = [&"spider", &"goblin", &"slime_king"]
const SCRIPTED: Array[StringName] = [&"slime", &"cave_bat", &"spider", &"goblin", &"slime_king"]
## What the skeleton's parts and rig add up to through an idle, a walk and an attack, as on dev,
## each number to a hundredth so every platform prints the same.
const SKELETON_ON_DEV: String = "4199150972"

# --- Helpers -------------------------------------------------------------------


func before_each() -> void:
	super()
	CharacterSprite._created = 0


## What [param moves] draws of [param body] now: the places, with their colours.
static func _pieces(moves: MonsterMoves, body: MonsterBody) -> Dictionary[Vector2, Color]:
	moves.recording = true
	moves.drawn.clear()
	moves.drawn_at.clear()
	moves.draw(body, null)
	var found: Dictionary[Vector2, Color] = {}
	for i: int in moves.drawn_at.size():
		found[moves.drawn_at[i]] = moves.drawn[i]
	return found


## [param sheet_id]'s canvas, as drawn: every part's pixels over one another.
static func _canvas(sheet_id: StringName) -> Image:
	var sheet: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, sheet_id])
	var canvas: Image = null
	for part_name: String in sheet.part_names:
		var atlas: AtlasTexture = sheet.part(StringName(part_name))
		var image: Image = SpriteBounds.image_of(atlas.atlas).duplicate() as Image
		image.convert(Image.FORMAT_RGBA8)
		var region: Image = image.get_region(Rect2i(atlas.region))
		if canvas == null:
			canvas = region
		else:
			canvas.blend_rect(region, Rect2i(Vector2i.ZERO, region.get_size()), Vector2i.ZERO)
	return canvas


static func _skeleton_print() -> String:
	CharacterSprite._created = 0
	var skeleton: CharacterSprite = CharacterSprite.for_monster(&"skeleton")
	var found: PackedStringArray = []
	var steps: Array[Callable] = [
		func() -> void: pass,
		skeleton.play_walk,
		func() -> void: skeleton.play_attack(0.3, false),
		skeleton.play_idle,
	]
	for step: Callable in steps:
		step.call()
		for i: int in 40:
			skeleton.advance(FRAME)
			found.append(_rounded(rig_of(skeleton).transform))
			for part: Sprite2D in SpriteBounds.parts_of(skeleton):
				var offset := Transform2D(0.0, part.offset)
				found.append("%s %s %s" % [part.name, _rounded(part.transform), _rounded(offset)])
	skeleton.free()
	return str(hash(" ".join(found)))


## [param transform]'s six numbers to a hundredth, the same text on every platform.
static func _rounded(transform: Transform2D) -> String:
	var numbers: PackedStringArray = []
	for column: Vector2 in [transform.x, transform.y, transform.origin]:
		for value: float in [column.x, column.y]:
			var kept: float = snappedf(value, 0.01)
			numbers.append("%.2f" % (0.0 if absf(kept) < 0.005 else kept))
	return ",".join(numbers)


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
		var u: float = 0.0 if step < 100 else 1.2 + (step - 100) * 0.01
		var posed: MonsterBody = posed_monster(moves, id, step * 0.02, u)
		posed.ceiling = 60.0
		if absf(u - 2.0) < 0.005:
			moves.landed(posed)
		moves.draw(posed, null)
	assert_gt(moves.drawn.size(), 50, "%s draws pieces" % id)
	var wrong: int = 0
	for colour: Color in moves.drawn:
		if not allowed.has(colour) or colour.a != 1.0:
			wrong += 1
	assert_eq(wrong, 0, "%s: every piece in the area's light, its cave or fill, opaque" % id)


## When [param moves]' last blow landed, -INF before the first.
static func _last_blow(moves: MonsterMoves) -> float:
	if moves is SlimeKingMoves:
		return (moves as SlimeKingMoves)._wave_at
	if moves is GoblinMoves:
		return (moves as GoblinMoves)._struck_at
	return (moves as SpiderMoves)._struck_at


# --- R1 ------------------------------------------------------------------------


func test_r1_the_sheets_are_the_approved_ones() -> void:
	for id: StringName in THREE:
		var ours: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s.px" % [MONSTERS, id])
		var approved: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s.px" % [SPEC_SHEETS, id])
		assert_gt(approved.size(), 0, "%s: the approved sheet is there" % id)
		assert_eq(ours, approved, "%s: the sheet is the approved one, byte for byte" % id)
		var sheet: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [MONSTERS, id])
		assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: baked in the Deepglow palette" % id)
	var golds: Array[Color] = [Palette.color(&"amber"), Palette.color(&"yellow")]
	var king: Image = _canvas(&"slime_king")
	var gold: int = 0
	var lit: int = 0
	var light: DeepglowTone = Deepglow.of_area(AREA)
	for y: int in king.get_height():
		for x: int in king.get_width():
			var colour: Color = king.get_pixel(x, y)
			if colour.a == 0.0:
				continue
			for each: Color in golds:
				gold += 1 if colour.is_equal_approx(each) else 0
			for each: Color in [light.colour, light.hot]:
				lit += 1 if colour.is_equal_approx(each) else 0
	assert_eq(gold, 0, "no pixel of the Slime King is a gold of the master palette")
	assert_gt(lit, 20, "its crown and coins are in the area's light")


# --- R2 ------------------------------------------------------------------------


func test_r2_each_has_a_script_and_no_other_changed() -> void:
	assert_true(MonsterMoves.of(&"spider") is SpiderMoves, "the spider has its script")
	assert_true(MonsterMoves.of(&"goblin") is GoblinMoves, "the goblin has its script")
	assert_true(MonsterMoves.of(&"slime_king") is SlimeKingMoves, "the Slime King has its script")
	for id: StringName in THREE:
		var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
		assert_not_null(sprite.monster, "%s moves by it" % id)
	for id: StringName in Content.monster_ids():
		if not SCRIPTED.has(id):
			assert_null(MonsterMoves.of(id), "%s has none" % id)
	assert_eq(_skeleton_print(), SKELETON_ON_DEV, "a skeleton moves as on dev")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_spider() -> void:
	var spider: CharacterSprite = autofree(CharacterSprite.for_monster(&"spider"))
	spider.advance(FRAME)
	assert_eq(spider.monster.hover(), 16.0, "it hangs 16 up")
	assert_almost_eq(rig_feet(spider).y, 1.0 - 16.0, 2.01, "its feet 16 over the floor, bobbing")
	var moves := SpiderMoves.new()
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var t: float = 0.01
	var idle: MonsterBody = posed_monster(moves, &"spider", t, 0.0)
	idle.ceiling = 70.0
	var drawn: Dictionary[Vector2, Color] = _pieces(moves, idle)
	var back: int = roundi(idle.shift.y) - 32
	var beads: Array[int] = []
	for y: int in range(-70, back):
		assert_true(
			drawn.has(Vector2(0, y)), "the thread runs from the ceiling to its back (%d)" % y
		)
		if drawn[Vector2(0, y)] == light.colour:
			beads.append(y)
	assert_false(drawn.has(Vector2(0, -71)), "and no higher")
	assert_false(drawn.has(Vector2(0, back)), "nor over its back")
	assert_gt(beads.size(), 3, "pale beads on a dim line")
	for i: int in range(1, beads.size()):
		assert_eq(beads[i] - beads[i - 1], 7, "7 apart")
	var later: MonsterBody = posed_monster(moves, &"spider", t + 0.05, 0.0)
	later.ceiling = 70.0
	var then: Dictionary[Vector2, Color] = _pieces(moves, later)
	for y: int in beads.slice(0, beads.size() - 1):
		var lower := Vector2(0, y + 1)
		assert_true(then.has(lower) and then[lower] == light.colour, "a moment later each is lower")
	var frames: Dictionary[int, int] = {0: 0, 1: 0}
	for step: int in 1000:
		frames[posed_monster(moves, &"spider", step * 0.01, 0.0).frame] += 1
	assert_gt(frames[1], 0, "it tucks its legs now and then")
	assert_lt(frames[1], 200, "for a moment")
	var rest: MonsterBody = posed_monster(moves, &"spider", 0.0, 0.0)
	var wound: MonsterBody = posed_monster(moves, &"spider", 0.0, 1.55)
	assert_almost_eq(wound.shift.y, rest.shift.y - 4.0, 0.01, "it pulls up 4")
	assert_eq(wound.frame, 1, "and tucks")
	var blow: MonsterBody = posed_monster(moves, &"spider", 0.0, 2.0)
	assert_eq((blow.figure() * Vector2(0.5, 1.0)).y, 1.0, "at the floor at the blow")
	var biting: MonsterBody = posed_monster(moves, &"spider", 0.0, 2.1)
	var fangs: Vector2 = biting.at_pixel(&"body", SpiderMoves.VENOM)
	var bite: Dictionary[Vector2, Color] = _pieces(moves, biting)
	for under: Vector2 in [fangs + Vector2(0, 1), fangs + Vector2(-2, 1)]:
		assert_true(bite.has(under) and bite[under] == light.hot, "a hot pixel under the fangs")
	var bitten: MonsterBody = posed_monster(moves, &"spider", 0.0, 2.3)
	var after: Dictionary[Vector2, Color] = _pieces(moves, bitten)
	assert_false(after.has(bitten.at_pixel(&"body", SpiderMoves.VENOM) + Vector2(0, 1)), "bit")
	assert_eq(bitten.frame, 1, "its legs tucked as it climbs back")
	moves.landed(blow)
	var webs: Dictionary[Vector2, Color] = _pieces(moves, blow)
	var feet: Vector2 = blow.shift.round() + Vector2(0, -16)
	var furthest: float = -INF
	for at: Vector2 in webs:
		furthest = maxf(furthest, at.x - feet.x)
	assert_eq(furthest, 26.0, "the web lines reach 26 forward")
	for end: Vector2 in [Vector2(26, 3), Vector2(26, -8), Vector2(25, 4)]:
		assert_true(webs.has(feet + end), "a line to %s" % end)
	spider.monster.bits.clear()
	spider.play_attack(0.8, false)
	for i: int in roundi(0.8 / FRAME) - 1:
		spider.advance(FRAME)
	var before: int = spider.monster.bits.count()
	var own: SpiderMoves = spider.monster.moves as SpiderMoves
	assert_lt(own._struck_at, 0.0, "nothing thrown before the blow")
	spider.advance(FRAME * 1.5)
	assert_eq(own._struck_at, spider.monster.body.t, "the lines begin at the blow")
	assert_gte(spider.monster.bits.count(), before + SpiderMoves.MOTES, "and five motes")
	_check_colours(&"spider")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_thread_ends_at_the_ceiling() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	_play_frame(false)
	var level: LabyrinthLevel = _shown_level()
	var shapes: StageShapes = _world.labyrinth_view.shapes(STAGE)
	assert_not_null(shapes, "a winding stage")
	if shapes == null:
		return
	# A column whose ceiling the shape lowers or raises from the rectangle's, within reach.
	var chamber: LabyrinthChamber = null
	var found := Vector2i(-1, -1)
	for room: LabyrinthChamber in level.chambers:
		var floor_at: float = WorldPlaces.floor_line(room)
		for column: int in range(room.rect.position.x, room.rect.end.x):
			var row: int = shapes.shape_of(room).ceiling_row(column)
			var up: float = floor_at - 1.0 - row * TILE
			if row != room.rect.position.y and up > 40.0 and up < 90.0:
				chamber = room
				found = Vector2i(column, row)
	assert_not_null(chamber, "a room with a cut ceiling")
	if chamber == null:
		return
	var spider: CharacterSprite = CharacterSprite.for_monster(&"spider")
	_world._characters.add_child(spider)
	spider.position = Vector2(found.x * TILE + 8.0, WorldPlaces.floor_line(chamber))
	spider.advance(FRAME)
	var body: MonsterBody = spider.monster.body
	var origin: float = spider.position.y + World.FEET_LIFT.y
	assert_eq(body.ceiling, origin - found.y * TILE, "the ceiling is the shape's over its column")
	var drawn: Dictionary[Vector2, Color] = _pieces(spider.monster.moves, body)
	var top: float = INF
	for at: Vector2 in drawn:
		if at.x == 0.0:
			top = minf(top, at.y)
	assert_eq(origin + top, found.y * TILE, "the thread's top is that ceiling")
	var moves := SpiderMoves.new()
	var high: MonsterBody = posed_monster(moves, &"spider", 0.3, 0.0)
	high.ceiling = 300.0
	var long: Dictionary[Vector2, Color] = _pieces(moves, high)
	var back: int = roundi(high.shift.y) - 32
	var length: int = 0
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var top_end: Array[Color] = []
	for y: int in range(back - 200, back):
		if long.has(Vector2(0, y)):
			length += 1
			if top_end.size() < SpiderMoves.DARK_END:
				top_end.append(long[Vector2(0, y)])
	assert_eq(length, 96, "under a high ceiling it is 96 long")
	assert_does_not_have(top_end, light.colour, "and ends dim in the dark")
	spider.visible = false
	var asked: int = spider.monster.poses
	advance_for(spider, 0.2)
	assert_eq(spider.monster.poses, asked, "an unseen one is not posed")
	assert_false(spider.monster.is_visible_in_tree(), "and nothing of it, thread and all, shows")
	spider.visible = true
	spider.play_death()
	spider.advance(FRAME)
	assert_eq(_pieces(spider.monster.moves, body).size(), 0, "a dead one draws no thread")
	spider.queue_free()


# --- R5 ------------------------------------------------------------------------


func test_r5_the_goblin() -> void:
	var moves := GoblinMoves.new()
	var top: float = 0.0
	for step: int in 200:
		top = minf(top, posed_monster(moves, &"goblin", step * 0.01, 0.0).shift.y)
	assert_almost_eq(top, -1.5, 0.02, "it hops in place")
	var low: MonsterBody = posed_monster(moves, &"goblin", 0.0, 0.0)
	var high: MonsterBody = posed_monster(moves, &"goblin", PI / 10.0, 0.0)
	assert_eq(low.nudges[&"head"], Vector2.ZERO, "its head at rest at the foot of a hop")
	assert_eq(high.nudges[&"head"], Vector2(0, -1), "a pixel up at the top")
	assert_ne(high.turns[&"head"], low.turns[&"head"], "and turning")
	assert_ne(
		posed_monster(moves, &"goblin", 0.5, 0.0).turns[&"arm"], low.turns[&"arm"], "its arm sways"
	)
	var dripping: Dictionary[Vector2, Color] = _pieces(moves, low)
	var tip: Vector2 = low.at_pixel(&"arm", GoblinMoves.BLADE_TIP)
	assert_true(dripping.has(tip), "a drip begins at the blade")
	var wound: MonsterBody = posed_monster(moves, &"goblin", 0.0, 1.9)
	assert_lt(wound.nudges[&"arm"].x, 0.0, "before the blow the arm is behind its rest")
	assert_gt(wound.turns[&"arm"], -26.0 - 0.01, "drawn back")
	assert_lt(wound.turns[&"arm"], -20.0, "and up")
	var thrust: float = -INF
	var lunge: float = -INF
	for step: int in 11:
		var striking: MonsterBody = posed_monster(moves, &"goblin", 0.0, 2.0 + step * 0.01)
		thrust = maxf(thrust, striking.nudges[&"arm"].x)
		lunge = maxf(lunge, striking.shift.x)
	assert_almost_eq(thrust, 7.0, 0.05, "the arm thrusts 7 forward at the blow")
	assert_almost_eq(lunge, 10.0, 0.05, "the body lunges 10")
	var blow: MonsterBody = posed_monster(moves, &"goblin", 0.0, 2.0)
	assert_gt(blow.lean, 0.0, "leaning in")
	moves.landed(blow)
	var struck: Dictionary[Vector2, Color] = _pieces(moves, blow)
	var from: Vector2 = blow.shift.round()
	assert_true(struck.has(from + GoblinMoves.STREAK_FROM), "a streak from the blade's place")
	assert_true(struck.has(from + GoblinMoves.STREAK_TO), "to 20 forward")
	assert_eq(GoblinMoves.STREAK_TO.x - GoblinMoves.STREAK_FROM.x, 20.0, "20 long")
	assert_true(struck.has(from + GoblinMoves.STREAK_FROM + Vector2(0, 1)), "wide")
	blow.t += 0.1
	var arc: int = 0
	for at: Vector2 in _pieces(moves, blow):
		arc += 1 if at.y - from.y > -7.0 and at.x - from.x > 24.0 else 0
	assert_gt(arc, 2, "an arc flies forward")
	var goblin: CharacterSprite = autofree(CharacterSprite.for_monster(&"goblin"))
	goblin.advance(FRAME)
	goblin.play_attack(0.55, false)
	for i: int in roundi(0.55 / FRAME) - 1:
		goblin.advance(FRAME)
	var before: int = goblin.monster.bits.count()
	goblin.advance(FRAME * 1.5)
	assert_gte(goblin.monster.bits.count(), before + GoblinMoves.MOTES, "six motes at the blow")
	_check_colours(&"goblin")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_slime_king() -> void:
	var moves := SlimeKingMoves.new()
	var bobs: Dictionary[float, bool] = {}
	var rocks: Dictionary[float, bool] = {}
	for step: int in 300:
		var idle: MonsterBody = posed_monster(moves, &"slime_king", step * 0.01, 0.0)
		bobs[idle.nudges[&"crown"].y] = true
		rocks[signf(snappedf(idle.turns[&"crown"], 0.1))] = true
		assert_lte(absf(idle.turns[&"crown"]), 4.0, "it rocks at most 4 degrees")
	for bob: float in [-1.0, 0.0, 1.0]:
		assert_true(bobs.has(bob), "the crown bobs, 1.5 pixels either way, rounded: %d" % bob)
	assert_true(rocks.has(1.0) and rocks.has(-1.0), "and rocks both ways")
	var canvas: Image = _canvas(&"slime_king")
	var sheet: PixelSheet = PixelSheet.load_sheet("%s/slime_king.png" % MONSTERS)
	var light: DeepglowTone = Deepglow.of_area(AREA)
	for n: int in 6:
		var t: float = n * PI / 3.4  # the breath at rest, the figure unsquashed
		var body: MonsterBody = posed_monster(moves, &"slime_king", t, 0.0)
		var drawn: Dictionary[Vector2, Color] = _pieces(moves, body)
		var dim: int = 0
		for at: Vector2 in drawn:
			var pixel := Vector2i(at) + sheet.pivot
			var inside: bool = canvas.get_pixelv(pixel).a > 0.0
			assert_true(inside, "at t %.2f, %s is inside its outline" % [t, pixel])
			dim += 1 if drawn[at] == light.dim else 0
		assert_between(dim, 6, 5 + 3 + 3, "bubbles, three circling motes, the beads' tails")
		var hot: int = drawn.values().count(light.hot)
		assert_between(hot, 2, 3, "three beads (two may meet)")
	var rest: MonsterBody = posed_monster(moves, &"slime_king", 0.0, 0.0)
	var squashed: float = INF
	var squashed_at: float = 0.0
	var top: float = 0.0
	var top_at: float = 0.0
	for step: int in 71:
		var u: float = 1.3 + step * 0.01
		var posed: MonsterBody = posed_monster(moves, &"slime_king", 0.0, u)
		if posed.squash.y < squashed:
			squashed = posed.squash.y
			squashed_at = u
		if posed.shift.y < top:
			top = posed.shift.y
			top_at = u
	assert_lt(squashed, rest.squash.y - 0.15, "it crouches")
	assert_almost_eq(top, -14.0, 0.05, "then jumps 14 up")
	assert_lt(squashed_at, top_at, "the crouch first")
	var peak: MonsterBody = posed_monster(moves, &"slime_king", 0.0, top_at)
	assert_eq(peak.nudges[&"crown"].y, rest.nudges[&"crown"].y - 1.0, "the crown a pixel higher")
	var blow: MonsterBody = posed_monster(moves, &"slime_king", 0.0, 2.0)
	assert_almost_eq(blow.shift.y, 0.0, 0.01, "down at the blow")
	assert_almost_eq(blow.shift.x, 5.0, 0.01, "5 forward")
	blow.t += 0.15
	var without: Dictionary[Vector2, Color] = _pieces(moves, blow)
	blow.t -= 0.15
	moves.landed(blow)
	blow.t += 0.15
	var behind: bool = false
	var ahead: bool = false
	for at: Vector2 in _pieces(moves, blow):
		if at.y == 0.0 and not without.has(at):
			behind = behind or at.x < blow.shift.x - 12.0
			ahead = ahead or at.x > blow.shift.x + 12.0
	assert_true(behind and ahead, "a wave along the floor both ways")
	var king: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime_king"))
	king.advance(FRAME)
	king.play_attack(0.7, false)
	for i: int in roundi(0.7 / FRAME) - 1:
		king.advance(FRAME)
	king.monster.bits.clear()
	king.advance(FRAME * 1.5)
	assert_gte(king.monster.bits.count(), SlimeKingMoves.SPLASH, "twelve goo at the blow")
	_check_colours(&"slime_king")


# --- R7 ------------------------------------------------------------------------


func test_r7_as_every_scripted_monster() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	_play_frame(false)
	var hero: Vector2 = _world.character(_sim.party.heroes[0].id).position
	for id: StringName in THREE:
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
		sprite.cancel_attack()
		advance_for(sprite, 1.0)
		assert_eq(_last_blow(moves), -INF, "%s: a cancelled wind-up lands nothing" % id)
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
		assert_eq(_pieces(moves, sprite.monster.body).size(), 0, "%s: and its pieces" % id)
		advance_for(sprite, CharacterSprite.DEATH_TIME * 0.1)
		assert_signal_emitted(sprite, "died", "%s: a death plays out" % id)
		sprite.queue_free()
	var spider: CharacterSprite = autofree(CharacterSprite.for_monster(&"spider"))
	var goblin: CharacterSprite = autofree(CharacterSprite.for_monster(&"goblin"))
	for share: float in [CombatEffects.NUMBER_HEIGHT, CombatEffects.IMPACT_HEIGHT, 0.4]:
		var on_spider: float = SpriteBounds.height_on(spider, share)
		var on_goblin: float = SpriteBounds.height_on(goblin, share)
		var tall_spider: float = SpriteBounds.canvas_height(spider) * share
		var tall_goblin: float = SpriteBounds.canvas_height(goblin) * share
		assert_eq(on_goblin, tall_goblin, "on a goblin where it was")
		assert_eq(on_spider - tall_spider, on_goblin - tall_goblin + 16.0, "on a spider 16 higher")
