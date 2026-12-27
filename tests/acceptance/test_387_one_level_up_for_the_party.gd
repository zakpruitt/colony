extends PlayFixture
## Acceptance tests for specs/387-one-level-up-for-the-party/spec.md, one per requirement.
##
## Each builds a World and the CombatEffects on it, tells the world events through
## World.sim_event and steps the effects alone with advance, so the fighters stand where they are.

const SEED: int = 1
const KNIGHT: int = 1
const ROGUE: int = 2
const MAGE: int = 3
const CLERIC: int = 4
const EVERYONE: Array[int] = [KNIGHT, ROGUE, MAGE, CLERIC]
## How near its hero's feet, across, a spark of its level starts.
const SPARK_NEAR: float = 11.0


func before_each() -> void:
	_show(Simulation.new(SEED), true)


# --- Helpers -------------------------------------------------------------------


## Heroes [param ids] level on this tick, each with its talent point, as the game tells it.
func _level(ids: Array[int], learner: int = 0) -> void:
	for id: int in ids:
		_tell_now(SimEvent.Kind.LEVEL_UP, -1, id, 2)
		if id == learner:
			_tell_now(SimEvent.Kind.MICROSKILL_LEARNED, id, 0, 2)
		_tell_now(SimEvent.Kind.TALENT_POINT_GAINED, id, -1, 1)


## A blow on each hero, a heal of it and the name of the ability it uses.
func _fight_over_everyone() -> void:
	for id: int in EVERYONE:
		_tell_now(SimEvent.Kind.HIT, -1, id, 38)
		_tell_now(SimEvent.Kind.HEALED, -1, id, 12)
		var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, id, id, 0)
		used.ability_id = Content.hero_class(_sim.party.hero(id).class_id).abilities[0]
		_world.sim_event.emit(used)


func _pool(budget: StringName) -> Array[FxText]:
	var found: Array[FxText] = []
	found.assign(_world.fx.nodes(budget))
	return found


## The frames, until [param words] go, on which one of them shares a pixel with another or with
## one of [param others] still showing.
func _frames_touching(words: Array[FxText], others: Array[FxText]) -> int:
	var touching: int = 0
	while _world.fx.has(words[0]):
		var boxes: Array[Rect2] = []
		for text: FxText in words + others:
			if is_instance_valid(text) and _world.fx.has(text):
				boxes.append(text.rect())
		var touched: bool = false
		for i: int in words.size():
			for j: int in range(i + 1, boxes.size()):
				touched = touched or boxes[i].intersects(boxes[j])
		touching += int(touched)
		_fx.advance(STEP)
	return touching


# --- R1 ------------------------------------------------------------------------


func test_r1_one_word_for_all_who_level_together() -> void:
	var groups: Array[Array] = [EVERYONE, [CLERIC, KNIGHT], [ROGUE, MAGE], [MAGE]]
	for group: Array in groups:
		var ids: Array[int] = []
		ids.assign(group)
		_world.fx.clear()
		_level(ids)
		var words: Array[FxText] = _texts(&"banner")
		assert_eq(words.size(), 1, "%s: one word" % [ids])
		var across := Vector2(INF, -INF)
		var top: float = INF
		for id: int in ids:
			var feet: Vector2 = _world.feet_position(id)
			across = Vector2(minf(across.x, feet.x), maxf(across.y, feet.x))
			top = minf(top, feet.y)
			var near: int = 0
			for bit: FxParticle in _particles(&"rise"):
				near += int(absf(bit.position.x - feet.x) <= SPARK_NEAR)
			assert_gt(near, 0, "%s: hero %d has its sparks" % [ids, id])
		var middle := Vector2((across.x + across.y) / 2.0, top - LoopBeats.LEVEL_UP_RAISE)
		assert_almost_eq(words[0].position, middle, Vector2.ONE, "%s: over their middle" % [ids])


func test_r1_a_level_on_another_tick_has_its_own() -> void:
	_level([KNIGHT, MAGE] as Array[int])
	_sim.step()
	_level([ROGUE, CLERIC] as Array[int])
	var words: Array[FxText] = _texts(&"banner")
	assert_eq(words.size(), 2, "a word for each tick")
	assert_eq(_frames_touching(words, []), 0, "frames on which they touch")


# --- R2 ------------------------------------------------------------------------


func test_r2_it_is_clear_of_the_fight_it_comes_in() -> void:
	_fight_over_everyone()
	var small: Array[FxText] = _texts(&"damage")
	small.append_array(_texts(&"heal"))
	small.append_array(_pool(&"ability_name"))
	assert_gt(small.size(), EVERYONE.size(), "setup: numbers and names over them")
	_level(EVERYONE)
	assert_eq(_frames_touching(_texts(&"banner"), small), 0, "frames on which it touches one")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_lesson_and_the_names_keep_apart() -> void:
	_fight_over_everyone()
	_level(EVERYONE, ROGUE)
	var lesson: FxText = _pool(&"quest_text")[0]
	assert_string_starts_with(lesson.text, "Learned ", "setup: the Rogue's lesson")
	var touching: Dictionary[String, int] = {}
	for frame: int in 110:
		if frame == 60:
			_fight_over_everyone()  # names that come while it shows
		_fx.advance(STEP)
		for named: FxText in _pool(&"ability_name"):
			if named.rect().intersects(lesson.rect()):
				touching[named.text] = touching.get(named.text, 0) + 1
	assert_eq(touching, {} as Dictionary[String, int], "frames on which a name touches it")
