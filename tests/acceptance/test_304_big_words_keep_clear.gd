extends "res://tests/support/play_fixture.gd"
## Acceptance tests for specs/304-big-words-keep-clear/spec.md, one per requirement.
##
## Each builds a World and the CombatEffects on it, tells the world events through
## World.sim_event and steps the effects alone with advance, so the fighters and the camera stay
## where a test puts them.

const SEED: int = 1
const KNIGHT: int = 1
const ROGUE: int = 2
const MAGE: int = 3
const GUARDIAN_DEPTH: int = 5
## The big words, by what makes each; the guardian's name and line come from a fight of its own.
const LEVEL_UP: StringName = &"level up"
const STABLE: StringName = &"stable"
const WIPE: StringName = &"wipe"
const SLAIN: StringName = &"slain"
const DONE: StringName = &"quest done"
const SPRUNG: StringName = &"sprung"
const CALLOUT: StringName = &"callout"
const CASES: Array[StringName] = [LEVEL_UP, STABLE, WIPE, SLAIN, DONE, SPRUNG, CALLOUT]
## Frames played under a big word: past the life of a number and of a name.
const WATCHED: int = 80


func before_each() -> void:
	_show(Simulation.new(SEED), true)


# --- Helpers -------------------------------------------------------------------


## A blow on hero [param id], a heal of it, and the name of an ability it uses.
func _fight_over(id: int) -> void:
	_tell_now(SimEvent.Kind.HIT, -1, id, 38)
	_tell_now(SimEvent.Kind.HEALED, -1, id, 12)
	_name_over(id)


func _name_over(id: int) -> void:
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, id, id, 0)
	used.ability_id = Content.hero_class(_sim.party.hero(id).class_id).abilities[0]
	_world.sim_event.emit(used)


func _names_showing() -> Array[FxText]:
	var found: Array[FxText] = []
	found.assign(_world.fx.nodes(&"ability_name"))
	return found


## The numbers and names showing.
func _small() -> Array[FxText]:
	var found: Array[FxText] = _texts(&"damage")
	found.append_array(_texts(&"heal"))
	found.append_array(_names_showing())
	return found


## Tells the event that makes the big words of [param case]; returns them.
func _raise(case: StringName) -> Array[FxText]:
	match case:
		LEVEL_UP:
			_tell_now(SimEvent.Kind.LEVEL_UP, -1, KNIGHT, 2)
		STABLE:
			_tell_now(SimEvent.Kind.STABLE_DEPTH_REACHED, -1, -1, 3)
		WIPE:
			_tell_now(SimEvent.Kind.PARTY_WIPED, -1, -1)
		SLAIN:
			_tell_now(SimEvent.Kind.GUARDIAN_SLAIN, 100, -1, 5)
		CALLOUT:
			_tell_now(SimEvent.Kind.GATE_STARTED, KNIGHT, 0)
			return _pooled(&"quest_callout")
		DONE:
			_tell_now(SimEvent.Kind.QUEST_DONE, KNIGHT, 0)
			return _pooled(&"quest_text")
		SPRUNG:
			_tell_now(SimEvent.Kind.QUEST_MISSED, KNIGHT, 0, 0, true)
			return _pooled(&"quest_text")
	return _texts(&"slain" if case == SLAIN else &"banner")


func _pooled(budget: StringName) -> Array[FxText]:
	var found: Array[FxText] = []
	found.assign(_world.fx.nodes(budget))
	return found


## Moves the camera (or a quest's word, which stands in the world) so that [param word]'s right
## end lies over hero [param id]'s head, where its numbers and names start.
func _lay_over(word: FxText, id: int) -> void:
	if word.follow_id >= 0:
		return
	var box: Rect2 = word.rect()
	var head: float = _usual_number(id).y
	var from := Vector2(box.end.x - 12.0, box.get_center().y)
	var by: Vector2 = (Vector2(_world.feet_position(id).x, head - 6.0) - from).round()
	if word.on_screen:
		_world.camera.position += by
	else:
		word.start(word.position + by)


## Where a number over hero [param id] starts when nothing is in its way.
func _usual_number(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	var height: float = SpriteBounds.height_on(sprite, CombatEffects.NUMBER_HEIGHT)
	return (sprite.position + Vector2(0, -roundf(height) - FightNumbers.HEADROOM)).round()


## Where a name over hero [param id] starts when nothing is in its way.
func _usual_name(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	var head: float = SpriteBounds.body_rect(sprite).position.y - ChampionMark.room_over(sprite)
	return Vector2(sprite.position.x, head - AbilityEffects.NAME_RAISE).round()


## The first of [param small] that shares a pixel with one of [param big], said, or "".
func _on_a_big_word(big: Array[FxText], small: Array[FxText]) -> String:
	for word: FxText in big:
		for text: FxText in small:
			if text.rect().intersects(word.rect()):
				return (
					"%s %s on %s %s, %.2f s old"
					% [text.text, text.rect(), word.text, word.rect(), text.age]
				)
	return ""


## Blows, heals and names over hero [param id] now and as the frames go by, none of which may
## touch one of [param big] at any step while those last.
func _check_kept_off(big: Array[FxText], id: int, what: String) -> void:
	var crossed: String = ""
	var numbered: int = 0
	var named: int = 0
	for i: int in WATCHED:
		if i % 25 == 0 and big[0].life - big[0].age > 0.3:
			_fight_over(id)
			numbered = maxi(numbered, _texts(&"damage").size() + _texts(&"heal").size())
			named = maxi(named, _names_showing().size())
		if crossed.is_empty():
			crossed = _on_a_big_word(big, _small())
		_fx.advance(STEP)
		big = big.filter(func(word: FxText) -> bool: return _world.fx.has(word))
		if big.is_empty():
			break
	assert_gte(numbered, 2, "%s: a blow and a heal are numbered" % what)
	assert_gte(named, 1, "%s: and an ability named" % what)
	assert_eq(crossed, "", "%s: none lies on it" % what)


## A number or name that stands still on [param at] for three seconds.
func _stand_still(kind: StringName, words: String, at: Vector2, factor: int) -> FxText:
	var text := FxText.new()
	text.kind = kind
	text.text = words
	text.scale_factor = factor
	text.pops = false
	text.life = 3.0
	text.start(at)
	_world.fx.add(text, &"ability_name" if kind == &"name" else &"combat_text")
	return text


# --- R1 ------------------------------------------------------------------------


func test_r1_numbers_and_names_keep_clear() -> void:
	for case: StringName in CASES:
		_world.fx.clear()
		var big: Array[FxText] = _raise(case)
		assert_eq(big.size(), 1, "%s: a big word" % case)
		_check_under(big, big[0], case)

	# A guardian's name and the line under it, as its fight begins.
	var sim := Simulation.new(SEED)
	before_guardian(sim, GUARDIAN_DEPTH)
	_show(sim, true)
	assert_true(_play_until(SimEvent.Kind.ENCOUNTER_STARTED), "the guardian is met")
	for index: int in 2:
		for text: FxText in _small():
			_world.fx.remove(text)
		var told: Array[FxText] = _texts(&"announce")
		assert_eq(told.size(), 2, "its name and its line")
		_lay_over(told[index], KNIGHT)
		_fx.advance(0.0)
		_check_kept_off(told, KNIGHT, told[index].text)
		_fx._beats._announce(CombatEffects.battle_guardian(sim))
		for text: FxText in told:
			_world.fx.remove(text)


## [param word], the one of [param big], laid over the Knight; then, if it is fixed to the
## screen, over the Mage by a camera that has moved since the word was last put in its place.
func _check_under(big: Array[FxText], word: FxText, what: StringName) -> void:
	_lay_over(word, KNIGHT)
	_fx.advance(0.0)
	var usual := Rect2(_usual_number(KNIGHT) - Vector2(6, 14), Vector2(12, 14))
	assert_true(word.rect().intersects(usual), "%s: it lies where a number starts" % what)
	_check_kept_off(big, KNIGHT, what)
	if not word.on_screen:
		return
	_world.fx.clear()
	_world.camera.position.y += 150.0
	big = _raise(what)
	_fx.advance(STEP)
	_lay_over(big[0], MAGE)
	_check_kept_off(big, MAGE, "%s, the camera moved" % what)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_big_word_finds_a_row() -> void:
	var usual: Vector2 = _raise(LEVEL_UP)[0].position
	var box: Rect2 = _texts(&"banner")[0].rect()
	_world.fx.clear()

	# A number and a name on its usual place: the first row clear of both.
	var number: FxText = _stand_still(&"damage", "438", usual + Vector2(-20, 0), 2)
	var named: FxText = _stand_still(&"name", "Cinder Cleave", usual + Vector2(10, -14), 1)
	var row: int = 1
	while row <= LoopBeats.LEVEL_UP_ROWS:
		var there := Rect2(box.position - Vector2(0, row * LoopBeats.LEVEL_UP_ROW), box.size)
		if not there.intersects(number.rect()) and not there.intersects(named.rect()):
			break
		row += 1
	assert_lte(row, LoopBeats.LEVEL_UP_ROWS, "(a row is clear)")
	var word: FxText = _raise(LEVEL_UP)[0]
	assert_eq(word.position, usual - Vector2(0, row * LoopBeats.LEVEL_UP_ROW), "that row")
	var crossed: String = ""
	while _world.fx.has(word) and crossed.is_empty():
		crossed = _on_a_big_word([word] as Array[FxText], [number, named] as Array[FxText])
		_fx.advance(STEP)
	assert_eq(crossed, "", "and it is clear of both while it shows")
	_world.fx.clear()

	# All five taken: its usual place.
	_stand_still(&"damage", "8888", usual + Vector2(0, 40), 20)
	assert_eq(_raise(LEVEL_UP)[0].position, usual, "none clear: its usual place")
	_world.fx.clear()

	# Rows out of view are not taken: the hero near the top of the screen.
	number = _stand_still(&"damage", "438", usual, 2)
	var camera_at: Vector2 = _world.camera.position
	_world.camera.position.y = box.position.y + 180.0 - HudFrame.TOP_BAND - 4.0
	assert_eq(_raise(LEVEL_UP)[0].position, usual, "no row in view: its usual place")
	_world.camera.position = camera_at
	_world.fx.clear()

	# The blow that brought the level, told just before it: its number leaps clear of the words.
	_fight_over(KNIGHT)
	word = _raise(LEVEL_UP)[0]
	crossed = ""
	while _world.fx.has(word) and crossed.is_empty():
		crossed = _on_a_big_word([word] as Array[FxText], _small())
		_fx.advance(STEP)
	assert_eq(crossed, "", "clear of the number that leaps as it is made")


# --- R3 ------------------------------------------------------------------------


func test_r3_alone_nothing_moves() -> void:
	var middle: Vector2 = _world.camera.position + _world.camera.offset
	var places: Dictionary[StringName, Vector2] = {
		LEVEL_UP: _world.feet_position(KNIGHT) + Vector2(0, -44),
		STABLE: middle + Vector2(0, -40),
		WIPE: middle,
		SLAIN: middle + Vector2(0, -64),
	}
	for case: StringName in places:
		var word: FxText = _raise(case)[0]
		assert_eq(word.position, places[case].round(), "%s: where it was" % case)
		_fx.advance(STEP)
		assert_eq(word.position, places[case].round(), "%s: and a frame on" % case)
		_world.fx.clear()

	_tell_now(SimEvent.Kind.HIT, -1, ROGUE, 38)
	assert_eq(_texts(&"damage")[0].position, _usual_number(ROGUE), "a number's place")
	_world.fx.clear()
	_name_over(ROGUE)
	assert_eq(_names_showing()[0].position, _usual_name(ROGUE), "a name's place")
	_world.fx.clear()

	# A big word elsewhere changes neither.
	var far: FxText = _raise(WIPE)[0]
	far.on_screen = false
	far.follow = Callable()
	far.start(_world.feet_position(ROGUE) + Vector2(0, 150))
	_tell_now(SimEvent.Kind.HIT, -1, ROGUE, 38)
	assert_eq(_texts(&"damage")[0].position, _usual_number(ROGUE), "a number, one far off")
	_world.fx.remove(_texts(&"damage")[0])
	_name_over(ROGUE)
	assert_eq(_names_showing()[0].position, _usual_name(ROGUE), "a name, one far off")


# --- R4 ------------------------------------------------------------------------


func test_r4_it_costs_nothing_a_frame() -> void:
	var big: Array[FxText] = _raise(WIPE)
	_lay_over(big[0], KNIGHT)
	_fx.advance(0.0)
	var arcs: int = NumberPlace.arcs_made
	_tell_now(SimEvent.Kind.HIT, -1, KNIGHT, 38)
	assert_lte(NumberPlace.arcs_made - arcs, 2, "a number's path once a side, as with none")
	_name_over(KNIGHT)
	arcs = NumberPlace.arcs_made
	_tell_now(SimEvent.Kind.HEALED, -1, KNIGHT, 12)
	assert_lte(NumberPlace.arcs_made - arcs, 4, "and with a name showing, once more at most")
	_raise(LEVEL_UP)
	for i: int in 8:
		_fx.advance(STEP)  # past every pop, so each size has been measured

	arcs = NumberPlace.arcs_made
	var paths: int = FxText.paths_made
	var bounds: int = FxText.bounds_made
	var measured: int = FxText.texts_measured
	var objects: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for i: int in 25:
		_fx.advance(STEP)
	assert_true(_world.fx.has(big[0]), "the big word shows")
	assert_gt(_small().size(), 2, "with numbers and a name")
	assert_eq(NumberPlace.arcs_made, arcs, "no arc a frame")
	assert_eq(FxText.paths_made, paths, "no path a frame")
	assert_eq(FxText.bounds_made, bounds, "no box round a path a frame")
	assert_eq(FxText.texts_measured, measured, "no words measured a frame")
	assert_lte(Performance.get_monitor(Performance.OBJECT_COUNT), objects, "nothing made")
