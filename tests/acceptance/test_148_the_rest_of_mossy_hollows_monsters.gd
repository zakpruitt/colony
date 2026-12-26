extends "res://tests/support/scripted_monster_fixture.gd"
## Spec 148: the spider, the goblin and the Slime King brought in as the world sheet draws them,
## each moved by a script of its own. Headless Godot draws nothing, so these read the poses, the
## textures and what a script records it drew.

const AREA: StringName = &"mossy_hollow"

# --- Helpers -------------------------------------------------------------------


## [param sheet] as drawn: every part's pixels over one another.
static func _canvas(sheet: PixelSheet) -> Image:
	var canvas: Image = null
	for part_name: String in sheet.part_names:
		var image: Image = _part_image(sheet, StringName(part_name))
		if canvas == null:
			canvas = image
		else:
			canvas.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	return canvas


# --- R3 ------------------------------------------------------------------------


func test_r3_the_spider() -> void:
	var spider: CharacterSprite = autofree(CharacterSprite.for_monster(&"spider"))
	spider.advance(STEP)
	assert_eq(spider.monster.hover(), 16.0, "it hangs 16 up")
	assert_almost_eq(rig_feet(spider).y, 1.0 - 16.0, 2.01, "its feet 16 over the floor, bobbing")
	var moves := SpiderMoves.new()
	var light: DeepglowTone = Deepglow.of_area(AREA)
	var t: float = 0.01
	var idle: MonsterBody = posed_monster(moves, &"spider", t, 0.0)
	idle.ceiling = 70.0
	var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, idle)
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
	var then: Dictionary[Vector2, Color] = _drawn_now(moves, later)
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
	var bite: Dictionary[Vector2, Color] = _drawn_now(moves, biting)
	for under: Vector2 in [fangs + Vector2(0, 1), fangs + Vector2(-2, 1)]:
		assert_true(bite.has(under) and bite[under] == light.hot, "a hot pixel under the fangs")
	var bitten: MonsterBody = posed_monster(moves, &"spider", 0.0, 2.3)
	var after: Dictionary[Vector2, Color] = _drawn_now(moves, bitten)
	assert_false(after.has(bitten.at_pixel(&"body", SpiderMoves.VENOM) + Vector2(0, 1)), "bit")
	assert_eq(bitten.frame, 1, "its legs tucked as it climbs back")
	blow.struck = 0.0
	moves.landed(blow)
	var webs: Dictionary[Vector2, Color] = _drawn_now(moves, blow)
	var feet: Vector2 = blow.shift.round() + Vector2(0, -16)
	var furthest: float = -INF
	for at: Vector2 in webs:
		furthest = maxf(furthest, at.x - feet.x)
	assert_eq(furthest, 26.0, "the web lines reach 26 forward")
	for end: Vector2 in [Vector2(26, 3), Vector2(26, -8), Vector2(25, 4)]:
		assert_true(webs.has(feet + end), "a line to %s" % end)
	spider.monster.bits.clear()
	spider.play_attack(0.8, false)
	for i: int in roundi(0.8 / STEP) - 1:
		spider.advance(STEP)
	var before: int = spider.monster.bits.count()
	assert_eq(spider.monster.body.struck, INF, "nothing thrown before the blow")
	spider.advance(STEP * 1.5)
	assert_eq(spider.monster.body.struck, 0.0, "the lines begin at the blow")
	assert_gte(spider.monster.bits.count(), before + SpiderMoves.MOTES, "and five motes")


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
	_world.cast.add_child(spider)
	spider.position = Vector2(found.x * TILE + 8.0, WorldPlaces.floor_line(chamber))
	spider.advance(STEP)
	var body: MonsterBody = spider.monster.body
	var origin: float = spider.position.y + World.FEET_LIFT.y
	assert_eq(body.ceiling, origin - found.y * TILE, "the ceiling is the shape's over its column")
	var drawn: Dictionary[Vector2, Color] = _drawn_now(spider.monster.moves, body)
	var top: float = INF
	for at: Vector2 in drawn:
		if at.x == 0.0:
			top = minf(top, at.y)
	assert_eq(origin + top, found.y * TILE, "the thread's top is that ceiling")
	var moves := SpiderMoves.new()
	var high: MonsterBody = posed_monster(moves, &"spider", 0.3, 0.0)
	high.ceiling = 300.0
	var long: Dictionary[Vector2, Color] = _drawn_now(moves, high)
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
	var dripping: Dictionary[Vector2, Color] = _drawn_now(moves, low)
	var tip: Vector2 = low.at_pixel(&"arm", GoblinMoves.BLADE_TIP)
	assert_true(dripping.has(tip), "a drip begins at the blade")
	var wound: MonsterBody = posed_monster(moves, &"goblin", 0.0, 1.87)
	assert_lt(wound.nudges[&"arm"].x, 0.0, "before the blow the arm is behind its rest")
	assert_gt(wound.turns[&"arm"], -26.0 - 0.01, "drawn back")
	assert_lt(wound.turns[&"arm"], -20.0, "and up")
	var blow: MonsterBody = posed_monster(moves, &"goblin", 0.0, 2.0)
	assert_almost_eq(blow.nudges[&"arm"].x, 7.0, 0.01, "the arm thrusts 7 forward at the blow")
	assert_almost_eq(blow.shift.x, 10.0, 0.01, "the body lunges 10")
	for step: float in [-0.02, 0.02]:
		var near: MonsterBody = posed_monster(moves, &"goblin", 0.0, 2.0 + step)
		assert_lt(near.shift.x, blow.shift.x, "furthest at the blow itself (%.2f)" % step)
	assert_gt(blow.lean, 0.0, "leaning in")
	blow.struck = 0.0
	moves.landed(blow)
	var struck: Dictionary[Vector2, Color] = _drawn_now(moves, blow)
	var from: Vector2 = blow.shift.round()
	assert_true(struck.has(from + GoblinMoves.STREAK_FROM), "a streak from the blade's place")
	assert_true(struck.has(from + GoblinMoves.STREAK_TO), "to 20 forward")
	assert_eq(GoblinMoves.STREAK_TO.x - GoblinMoves.STREAK_FROM.x, 20.0, "20 long")
	assert_true(struck.has(from + GoblinMoves.STREAK_FROM + Vector2(0, 1)), "wide")
	blow.t += 0.1
	blow.struck += 0.1
	var arc: int = 0
	for at: Vector2 in _drawn_now(moves, blow):
		arc += 1 if at.y - from.y > -7.0 and at.x - from.x > 24.0 else 0
	assert_gt(arc, 2, "an arc flies forward")
	var goblin: CharacterSprite = autofree(CharacterSprite.for_monster(&"goblin"))
	goblin.advance(STEP)
	goblin.play_attack(0.55, false)
	for i: int in roundi(0.55 / STEP) - 1:
		goblin.advance(STEP)
	var before: int = goblin.monster.bits.count()
	goblin.advance(STEP * 1.5)
	assert_gte(goblin.monster.bits.count(), before + GoblinMoves.MOTES, "six motes at the blow")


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
	var sheet: PixelSheet = MonsterMoves.sheet_of(&"slime_king")
	var canvas: Image = _canvas(sheet)
	var light: DeepglowTone = Deepglow.of_area(AREA)
	for n: int in 6:
		var t: float = n * PI / 3.4  # the breath at rest, the figure unsquashed
		var body: MonsterBody = posed_monster(moves, &"slime_king", t, 0.0)
		var drawn: Dictionary[Vector2, Color] = _drawn_now(moves, body)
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
	var without: Dictionary[Vector2, Color] = _drawn_now(moves, blow)
	blow.t -= 0.15
	blow.struck = 0.0
	moves.landed(blow)
	blow.t += 0.15
	blow.struck += 0.15
	var behind: bool = false
	var ahead: bool = false
	for at: Vector2 in _drawn_now(moves, blow):
		if at.y == 0.0 and not without.has(at):
			behind = behind or at.x < blow.shift.x - 12.0
			ahead = ahead or at.x > blow.shift.x + 12.0
	assert_true(behind and ahead, "a wave along the floor both ways")
	var king: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime_king"))
	king.advance(STEP)
	king.play_attack(0.7, false)
	for i: int in roundi(0.7 / STEP) - 1:
		king.advance(STEP)
	king.monster.bits.clear()
	king.advance(STEP * 1.5)
	assert_gte(king.monster.bits.count(), SlimeKingMoves.SPLASH, "twelve goo at the blow")
