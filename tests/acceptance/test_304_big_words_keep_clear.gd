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


## The name of the [param index]th ability of hero [param id], as it uses it.
func _name_over(id: int, index: int = 0) -> void:
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, id, id, 0)
	used.ability_id = Content.hero_class(_sim.party.hero(id).class_id).abilities[index]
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


func test_r1_near_the_edge_of_the_screen() -> void:
	# Close up, four levels in one tick: the band pushes the words down from where they rise to.
	_world.camera.zoom = Vector2(2, 2)
	_world.camera.position = _world.feet_position(ROGUE).round()
	_check_a_party_levelling("close up")
	# Seven of the forty found no room when numbers did not keep off the words.
	assert_lte(_fx.numbers.lost, 7, "and as many blows are numbered as with no word to keep off")

	# Heroes high on the screen: the words, and the numbers over them, come against the band.
	_world.camera.zoom = Vector2.ONE
	for above: float in [80.0, 100.0]:
		_world.camera.position = _world.feet_position(ROGUE).round() + Vector2(0, above)
		_check_a_party_levelling("%d over the middle" % above)
		_check_a_party_levelling("%d over the middle, one hero" % above, [KNIGHT] as Array[int])


## A level each for [param ids] in one tick, then blows, heals and names over them for as long as
## the words show: none made then is drawn on one of those, but a number grown for want of room.
func _check_a_party_levelling(what: String, ids: Array[int] = [1, 2, 3, 4]) -> void:
	_world.fx.clear()
	for id: int in ids:
		_tell_now(SimEvent.Kind.LEVEL_UP, -1, id, 2)
	var big: Array[FxText] = _texts(&"banner")
	assert_eq(big.size(), ids.size(), "%s: a word each" % what)
	var frames: int = 0
	var made: int = 0
	var crossed: int = 0
	var first: String = ""
	while _world.fx.has(big[0]):
		if frames % 15 == 0:
			for id: int in ids:
				_fight_over(id)
			made = maxi(made, _small().size())
		_fx.advance(STEP)
		frames += 1
		var small: Array[FxText] = _small().filter(
			func(text: FxText) -> bool: return not text.crowded
		)
		var on: String = _on_a_big_word(_texts(&"banner"), small)
		if not on.is_empty():
			crossed += 1
			first = on if first.is_empty() else first
	assert_gt(frames, 60, "%s: the words show" % what)
	assert_gte(made, 2 * ids.size(), "%s: over numbers and names" % what)
	assert_eq(crossed, 0, "%s: frames with one on a word: %s" % [what, first])


func test_r1_a_name_keeps_off_a_word_told_again() -> void:
	# "QUEST!" told again starts its time again, and a name made under it still steps aside.
	var word: FxText = _raise(CALLOUT)[0]
	_name_over(KNIGHT)
	_fx.advance(STEP)
	_raise(CALLOUT)
	assert_eq(word.age, 0.0, "it starts again")
	word.follow = Callable()
	_check_pushed(word, _names_showing()[0], "a callout")

	# A guardian's name told again is a new word in the same place.
	var sim := Simulation.new(SEED)
	before_guardian(sim, GUARDIAN_DEPTH)
	_show(sim, true)
	assert_true(_play_until(SimEvent.Kind.ENCOUNTER_STARTED), "the guardian is met")
	for text: FxText in _small():
		_world.fx.remove(text)
	_name_over(KNIGHT)
	_fx.advance(STEP)
	_fx._beats._announce(CombatEffects.battle_guardian(sim))
	var told: Array[FxText] = _texts(&"announce")
	assert_eq(told.size(), 4, "both show")
	_world.fx.remove(told[0])
	_world.fx.remove(told[1])
	told[2].on_screen = false
	told[2].follow = Callable()
	_check_pushed(told[2], _names_showing()[0], "a guardian's name")


func test_r1_two_names_under_one_word() -> void:
	# Two abilities of one hero, and a word fixed to the screen from 8 to 40 pixels over its head:
	# the names keep off the word, and off one another.
	for above: int in range(8, 41, 4):
		_world.fx.clear()
		var word: FxText = _raise(SLAIN)[0]
		var from := Vector2(word.rect().get_center().x, word.rect().end.y)
		var body: Rect2 = SpriteBounds.body_rect(_world.character(KNIGHT))
		var onto := Vector2(body.get_center().x, body.position.y - above)
		_world.camera.position += (onto - from).round()
		_fx.advance(0.0)
		_name_over(KNIGHT)
		_name_over(KNIGHT, 1)
		assert_eq(_names_showing().size(), 2, "two names")
		var on_word: int = 0
		var on_name: int = 0
		for i: int in 70:
			_fx.advance(STEP)
			var names: Array[FxText] = _names_showing()
			on_name += int(names[0].rect().intersects(names[1].rect()))
			on_word += int(not _on_a_big_word([word] as Array[FxText], names).is_empty())
		assert_eq(on_name, 0, "%d over the head: frames with a name on the other" % above)
		assert_eq(on_word, 0, "%d over the head: frames with a name on the word" % above)


func test_r1_a_name_takes_a_clear_spot() -> void:
	var word: FxText = _raise(LEVEL_UP)[0]
	_fx.advance(STEP)
	_name_over(KNIGHT)
	var named: FxText = _names_showing()[0]
	assert_false(named.rect().intersects(word.rect()), "clear of the word")
	var places: Array[Vector2] = []
	for spot: Vector2 in AbilityEffects.NAME_SPOTS:
		places.append(_usual_name(KNIGHT) + spot)
	assert_has(places, named.position, "on one of the places a name may start")


func test_r1_a_shake_leaves_a_name_where_it_was() -> void:
	var word: FxText = _raise(SLAIN)[0]
	_name_over(KNIGHT)
	var named: FxText = _names_showing()[0]
	var gap: float = named.rect().position.y - BigWords.SCREEN_GAP - 2.0
	var by := Vector2(named.rect().get_center().x - word.rect().get_center().x, 0)
	by.y = gap - word.rect().end.y
	_world.camera.position += by.round()
	_fx.advance(0.0)
	var kept: Vector2 = named.screen_offset
	var at: Vector2 = word.position
	for jolt: Vector2 in [Vector2(3, 6), Vector2(-4, -6), Vector2(0, 9)]:
		_world.camera.offset = jolt
		_fx.advance(0.0)
		assert_eq(word.position, at + jolt, "the word is drawn with the shake")
	_world.camera.offset = Vector2.ZERO
	_fx.advance(0.0)
	assert_eq(named.screen_offset, kept, "the name is where it was once the shake is over")


## [param word] comes two pixels onto [param named] from above, which steps clear of it.
func _check_pushed(word: FxText, named: FxText, what: String) -> void:
	var from: Rect2 = word.rect()
	var onto: Rect2 = named.rect()
	var by := Vector2(onto.get_center().x - from.get_center().x, onto.position.y + 2 - from.end.y)
	word.start(word.position + by.round())
	assert_true(word.rect().intersects(named.rect()), "%s: come onto the name" % what)
	_fx.advance(0.0)
	assert_false(word.rect().intersects(named.rect()), "%s: the name steps aside" % what)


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

	# The quests' words: over the prop, and over the hero's head.
	var spot: Vector2 = _fx.quest_effects._prop_spot()
	var tall: float = _fx.quest_effects._prop_height(Content.quest_ids()[0])
	for case: StringName in [DONE, SPRUNG]:
		var word: FxText = _raise(case)[0]
		assert_eq(word.position, (spot + Vector2(0, -tall - 6)).round(), "%s: its place" % case)
		_world.fx.clear()
	var head: float = SpriteBounds.body_rect(_world.character(KNIGHT), Vector2.ZERO).position.y
	var over: Vector2 = _world.feet_position(KNIGHT) + Vector2(0, head - 10)
	assert_eq(_raise(CALLOUT)[0].position, over.round(), "a callout's place")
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

	# A guardian's name and its line.
	var sim := Simulation.new(SEED)
	before_guardian(sim, GUARDIAN_DEPTH)
	_show(sim, true)
	assert_true(_play_until(SimEvent.Kind.ENCOUNTER_STARTED), "the guardian is met")
	_fx.advance(0.0)
	middle = _world.camera.position + _world.camera.offset
	var told: Array[FxText] = _texts(&"announce")
	assert_eq(told[0].position, (middle + Vector2(0, -92)).round(), "a guardian's name")
	assert_eq(told[1].position, (middle + Vector2(0, -64)).round(), "and its line")


# --- R4 ------------------------------------------------------------------------


func test_r4_it_costs_nothing_a_frame() -> void:
	var big: Array[FxText] = _raise(WIPE)
	_lay_over(big[0], KNIGHT)
	_fx.advance(0.0)
	var arcs: int = NumberPlace.arcs_made
	var steps: int = NumberPlace.steps_tried
	_tell_now(SimEvent.Kind.HIT, -1, KNIGHT, 38)
	assert_lte(NumberPlace.arcs_made - arcs, 2, "a number's path once a side, as with none")
	assert_gt(NumberPlace.steps_tried - steps, 1, "steps were tried")
	assert_eq(NumberPlace.BESIDE_SPOTS.size(), NumberPlace.SPOTS.size(), "no more steps beside one")
	assert_lte(NumberPlace.steps_tried - steps, NumberPlace.SPOTS.size(), "each once at most")
	_name_over(KNIGHT)
	steps = NumberPlace.steps_tried
	_tell_now(SimEvent.Kind.HEALED, -1, KNIGHT, 12)
	assert_lte(
		NumberPlace.steps_tried - steps, 2 * NumberPlace.SPOTS.size(), "with a name, once more"
	)

	# A word that stands still keeps one box, whatever is placed and however many frames pass.
	for i: int in 8:
		_fx.advance(STEP)
	_tell_now(SimEvent.Kind.HIT, -1, KNIGHT, 40)
	var stills: int = FxText.stills_made
	var covers: int = FxText.covers_made
	assert_gt(_names_showing().size(), 0, "a name keeps off it each frame")
	for i: int in 5:
		_fx.advance(STEP)
		_tell_now(SimEvent.Kind.HIT, -1, KNIGHT, 40)
		assert_true(big[0]._ahead.is_empty(), "no path of it is made")
	assert_eq(FxText.stills_made, stills, "its box is kept from frame to frame")
	assert_eq(FxText.covers_made, covers, "and no other is worked out, for a number or a name")
	_world.camera.position.x += 5.0
	_fx.advance(STEP)
	_tell_now(SimEvent.Kind.HIT, -1, KNIGHT, 40)
	assert_eq(FxText.stills_made, stills + 1, "and worked out again when the camera moves it")
	_fight_over(MAGE)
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
	var after: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	assert_true(_world.fx.has(big[0]), "the big word shows")
	assert_gt(_small().size(), 2, "with numbers and a name")
	assert_eq(NumberPlace.arcs_made, arcs, "no arc a frame")
	assert_eq(FxText.paths_made, paths, "no path a frame")
	assert_eq(FxText.bounds_made, bounds, "no box round a path a frame")
	assert_eq(FxText.texts_measured, measured, "no words measured a frame")
	assert_lte(after, objects, "nothing made")
