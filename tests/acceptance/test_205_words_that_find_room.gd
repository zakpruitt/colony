extends "res://tests/support/play_fixture.gd"
## Acceptance tests for specs/205-words-that-find-room/spec.md, one per requirement.
##
## Each builds a World on a seeded simulation and the CombatEffects on it, both with their
## _process off, tells the world events through World.sim_event and steps the effects with
## advance, as test_010 does; R4 plays a fight frame by frame.

const SEED: int = 1
const FRAME: float = 1.0 / 60.0
const KNIGHT: int = 1
const ROGUE: int = 2
const MAGE: int = 3
const CLERIC: int = 4
const HEROES: Array[int] = [KNIGHT, ROGUE, MAGE, CLERIC]


func before_each() -> void:
	_sim = Simulation.new(SEED)
	_build_world()
	_frame_parts = [_fx.advance]


# --- Helpers -------------------------------------------------------------------


## Tells the world of an event of [param kind] this tick.
func _tell_now(
	kind: SimEvent.Kind, source: int, target: int, amount: int, crit: bool = false
) -> void:
	_world.sim_event.emit(SimEvent.new(kind, _sim.tick, source, target, amount, crit))


## Plays [param seconds] of frames with no tick: the world, and the effects after it.
func _play_still(seconds: float) -> void:
	for i: int in roundi(seconds / FRAME):
		_frame(0, FRAME)


## The numbers of [param kind] showing over the world, oldest first.
func _numbers(kind: StringName) -> Array[FxText]:
	return _texts(kind)


## Number-kind texts that cover the whole screen and more for [param seconds], over no target:
## no step from any place is clear of them.
func _blanket(seconds: float) -> void:
	for rise: float in [-40.0, 200.0]:
		var blanket := FxText.new()
		blanket.kind = &"damage"
		blanket.text = "WWWWWW"
		blanket.scale_factor = 30
		blanket.pops = false
		blanket.life = seconds
		blanket.start(_world.feet_position(KNIGHT) - Vector2(0, rise))
		_world.fx.add(blanket, &"combat_text")


## The LEVEL UP words showing, oldest first.
func _level_ups() -> Array[FxText]:
	var found: Array[FxText] = []
	for text: FxText in _fx.texts():
		if text.text == "LEVEL UP":
			found.append(text)
	return found


## The "Learned ..." words showing, oldest first.
func _lessons() -> Array[FxText]:
	var found: Array[FxText] = []
	found.assign(_world.fx.nodes(&"quest_text"))
	return found.filter(func(text: FxText) -> bool: return text.text.begins_with("Learned "))


## The first two of [param words] that share a pixel, said, or "" when none do.
func _overlap(words: Array[FxText]) -> String:
	for i: int in words.size():
		for j: int in range(i + 1, words.size()):
			if words[i].rect().intersects(words[j].rect()):
				return (
					"%s at %s and %s at %s"
					% [words[i].text, words[i].rect(), words[j].text, words[j].rect()]
				)
	return ""


# --- R1 ------------------------------------------------------------------------


func test_r1_blows_that_land_together_join() -> void:
	var monster: int = _monster()
	assert_ne(monster, -1, "the world shows a monster")
	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 7)
	var first: FxText = _numbers(&"damage")[0]
	_play_still(0.1)
	var where: Vector2 = first.position
	var anchor_path: Vector2 = first.position_at(first.age + 0.2)
	_tell_now(SimEvent.Kind.HIT, ROGUE, monster, 8)
	assert_eq(_numbers(&"damage").size(), 1, "two hits 0.1 s apart show one number")
	assert_eq(first.text, "15", "the number shows the sum")
	assert_eq(first.position, where, "in the first's place")
	assert_eq(first.position_at(first.age + 0.2), anchor_path, "on the first's path")
	assert_almost_eq(first.age, 0.1, 0.02, "with the life it had left")
	_play_still(1.0)

	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 7)
	_play_still(0.2)
	_tell_now(SimEvent.Kind.HIT, ROGUE, monster, 8)
	assert_eq(_numbers(&"damage").size(), 2, "0.2 s apart: two numbers")
	_play_still(1.0)

	_tell_now(SimEvent.Kind.HIT, ROGUE, monster, 12, true)
	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 5)
	assert_eq(_numbers(&"damage").size(), 2, "a crit and a hit: two numbers")
	_tell_now(SimEvent.Kind.HIT, MAGE, monster, 30, true)
	var crits: Array[FxText] = _numbers(&"damage").filter(
		func(text: FxText) -> bool: return text.text.ends_with("!")
	)
	assert_eq(crits.size(), 1, "a crit joins a crit")
	assert_eq(crits[0].text if not crits.is_empty() else "", "42!", "and keeps its !")
	_play_still(1.0)

	_tell_now(SimEvent.Kind.HEALED, CLERIC, KNIGHT, 9)
	_play_still(0.05)
	_tell_now(SimEvent.Kind.HEALED, CLERIC, KNIGHT, 4)
	var heals: Array[FxText] = _numbers(&"heal")
	assert_eq(heals.size(), 1, "two heals join")
	assert_eq(heals[0].text if not heals.is_empty() else "", "+13", "with their +")
	_play_still(1.0)

	# A join whose grown number would clash with a neighbour: the blow gets its own number.
	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 7)
	var lone: FxText = _numbers(&"damage")[0]
	var away: float = signf(lone.velocity.x) if lone.velocity.x != 0.0 else 1.0
	var neighbour := FxText.new()
	neighbour.kind = &"damage"
	neighbour.text = "I"
	neighbour.scale_factor = 12
	neighbour.pops = false
	neighbour.life = 5.0
	var box: Rect2 = lone.rect()
	var edge: float = box.position.x - 1.0 if away > 0.0 else box.end.x + 1.0
	neighbour.start(Vector2(edge, box.end.y + 40.0))
	var side: Rect2 = neighbour.rect()
	neighbour.start(
		neighbour.position + Vector2(edge - (side.end.x if away > 0.0 else side.position.x), 0)
	)
	_world.fx.add(neighbour, &"combat_text")
	assert_false(NumberPlace.clashes(lone, lone.text, _fx.texts()), "(clear of it as it is)")
	var measured: int = FxText.texts_measured
	var paths: int = FxText.paths_made
	_tell_now(SimEvent.Kind.HIT, ROGUE, monster, 77777770)
	# The new number's words, at its size and its first pop; nothing for the join tried.
	assert_lte(FxText.texts_measured - measured, 2, "a join that does not happen measures nothing")
	assert_lte(FxText.paths_made - paths, 2, "and works out no path but those the placing needs")
	assert_eq(lone.text, "7", "the number that would clash keeps its amount")
	assert_eq(_numbers(&"damage").size(), 3, "the blow has a number of its own")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_number_with_no_room_joins() -> void:
	var monster: int = _monster()
	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 7)
	_play_still(0.2)
	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 6)
	var over: Array[FxText] = _numbers(&"damage")
	assert_eq(over.size(), 2, "two numbers over the monster")
	_play_still(0.2)
	_blanket(5.0)
	_tell_now(SimEvent.Kind.HIT, ROGUE, monster, 5)
	assert_eq(_numbers(&"damage").size(), 4, "no new number: the two and the blankets")
	assert_eq(over[0].text, "7", "the older keeps its amount")
	assert_eq(over[1].text, "11", "the newest over the target takes the blow")
	assert_true(over[1].crowded, "marked as grown for want of room")
	assert_false(over[0].crowded)
	assert_eq(_fx.numbers.lost, 0, "no blow went unshown")
	assert_eq(_fx.numbers.asked, 3, "three blows asked for")

	_tell_now(SimEvent.Kind.HIT, monster, KNIGHT, 4)
	assert_eq(_fx.numbers.lost, 1, "a target with no number and no room: the blow is lost")
	assert_eq(_fx.numbers.asked, 4)
	_tell_now(SimEvent.Kind.HIT, KNIGHT, 99999, 4)
	assert_eq(_fx.numbers.asked, 4, "a blow on a target the world does not show is not counted")
	assert_eq(_fx.numbers.lost, 1, "nor lost")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_number_that_grew_pops() -> void:
	var monster: int = _monster()
	_tell_now(SimEvent.Kind.HIT, KNIGHT, monster, 7)
	var number: FxText = _numbers(&"damage")[0]
	_play_still(0.1)
	var size: int = CombatEffects.NUMBER_SCALE
	assert_eq(number.font_size(), PixelText.SIZE * size, "settled after its first pop")
	var settled: Rect2 = number.box_at(number.age + 0.5)
	var offsets: PackedFloat64Array = [0.0, NumberPlace.PATH_STEP]
	var foreseen: Array[Rect2] = number.rects_grown("15", offsets, 2)
	_tell_now(SimEvent.Kind.HIT, ROGUE, monster, 8)
	assert_eq(number.text, "15")
	assert_eq(number.rects_ahead(offsets, 2), foreseen, "the path a join was tried on is its own")
	assert_eq(number.font_size(), PixelText.SIZE * (size + 1), "a join pops it a multiple larger")
	var popped: Rect2 = number.box_at(number.age)
	assert_almost_eq(
		popped.get_center().y,
		number.box_at(number.age + 0.5).get_center().y,
		1.0,
		"about its middle"
	)
	assert_gt(number.box_at(number.age + 0.5).size.x, settled.size.x, "the longer text's box")

	# Its kept path is the new box's.
	number.rects_ahead(offsets, 2)
	assert_eq(number.bounds_ahead(1), number.rect_at(number.age), "the path holds the new box")
	assert_eq(number.bounds_ahead(1).size, popped.size, "popped, and of the longer text")

	_play_still(0.04)
	assert_eq(number.font_size(), PixelText.SIZE * (size + 1), "still popped at 0.04 s")
	_play_still(0.06)
	assert_eq(number.font_size(), PixelText.SIZE * size, "as before at 0.1 s")


# --- R4 ------------------------------------------------------------------------


func test_r4_blows_are_counted() -> void:
	_show(Simulation.new(SEED), true)
	var told: int = 0
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		for event: SimEvent in _play_frame():
			var numbered: bool = (
				event.kind == SimEvent.Kind.HIT
				or (event.kind == SimEvent.Kind.HEALED and event.amount >= 1)
			)
			if numbered and _world.character(event.target_id) != null:
				told += 1
		if told >= 200:
			break
	assert_gte(told, 200, "fights were played")
	assert_eq(_fx.numbers.asked, told, "every blow and heal told was asked for")
	assert_lte(_fx.numbers.lost * 50, _fx.numbers.asked, "at most 2% shown in no number")


# --- R5 ------------------------------------------------------------------------


func test_r5_words_over_heroes_stack() -> void:
	# One alone: where it always was.
	_tell_now(SimEvent.Kind.LEVEL_UP, -1, ROGUE, 2)
	var alone: FxText = _level_ups()[0]
	assert_eq(alone.screen_offset, Vector2(0, -LoopBeats.LEVEL_UP_RAISE), "at its raise")
	assert_eq(alone.position, (_world.feet_position(ROGUE) + alone.screen_offset).round())
	_play_still(1.5)
	assert_eq(_level_ups().size(), 0)

	# Four in one tick: four lines, apart, each over its hero, upward in party order.
	for id: int in HEROES:
		_tell_now(SimEvent.Kind.LEVEL_UP, -1, id, 5)
	var words: Array[FxText] = _level_ups()
	assert_eq(words.size(), 4, "four lines")
	for i: int in words.size():
		var feet: Vector2 = _world.feet_position(HEROES[i])
		assert_almost_eq(words[i].position.x, feet.x, 1.0, "over its own hero")
		if i > 0:
			assert_lt(words[i].position.y, words[i - 1].position.y, "upward in party order")
	var frames: int = 0
	var crossed: String = ""
	while _level_ups().size() == 4 and crossed.is_empty():
		crossed = _overlap(words)
		_play_still(FRAME)
		frames += 1
	assert_eq(crossed, "", "no two touch, frame %d" % frames)
	assert_gt(frames, 60, "for their life")

	# A lesson with LEVEL UP, either first.
	assert_not_null(_world.quest_props, "the world shows quests")
	_tell_now(SimEvent.Kind.LEVEL_UP, -1, MAGE, 6)
	_tell_now(SimEvent.Kind.MICROSKILL_LEARNED, MAGE, 0, 6)
	_tell_now(SimEvent.Kind.MICROSKILL_LEARNED, KNIGHT, 1, 6)
	_tell_now(SimEvent.Kind.LEVEL_UP, -1, KNIGHT, 6)
	var together: Array[FxText] = _level_ups()
	together.append_array(_lessons())
	assert_eq(together.size(), 4, "two lines and two lessons")
	frames = 0
	crossed = ""
	while _level_ups().size() == 2 and crossed.is_empty():
		crossed = _overlap(together)
		_play_still(FRAME)
		frames += 1
	assert_eq(crossed, "", "lessons and lines apart, frame %d" % frames)
	assert_gt(frames, 60, "for the lines' life")
	_play_still(2.5)

	# A lesson that a "QUEST!" under it pushes up into a neighbour's LEVEL UP: clear of both.
	_tell_now(SimEvent.Kind.GATE_STARTED, ROGUE, 0, 0)
	var callouts: Array[Node2D] = _world.fx.nodes(&"quest_callout")
	assert_eq(callouts.size(), 1, "a QUEST! over the rogue")
	var quest: FxText = callouts[0]
	_tell_now(SimEvent.Kind.LEVEL_UP, -1, KNIGHT, 7)
	var line: FxText = _level_ups()[0]
	# Where the lesson would start alone: the QUEST! over its lowest rows, the line just above it.
	var probe := FxText.new()
	probe.text = "Learned %s" % Content.microskill(Content.microskill_ids()[2]).display_name
	probe.scale_factor = QuestEffects.LEARNED_SCALE
	probe.start(_world.feet_position(ROGUE) - Vector2(0, QuestEffects.LEARNED_RAISE))
	var start: Rect2 = probe.rect()
	probe.free()
	quest.screen_offset.y += start.end.y - 3.0 - quest.rect().position.y
	quest.set_anchor(_world.feet_position(ROGUE) + quest.screen_offset)
	line.screen_offset.y += start.position.y - 1.0 - line.rect().end.y
	line.set_anchor(_world.feet_position(KNIGHT) + line.screen_offset)
	_tell_now(SimEvent.Kind.MICROSKILL_LEARNED, ROGUE, 2, 7)
	var lesson: FxText = _lessons()[0]
	assert_eq(_overlap([quest, line, lesson] as Array[FxText]), "", "the lesson clear of both")
