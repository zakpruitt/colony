extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/314-a-quest-found/spec.md, one per requirement.
##
## Most put a flat party a step outside a room holding the quest wanted and play the world, its
## effects and its bubbles frame by frame: the first tick or two finds the quest, and the walk in
## is what the reveal plays in.

const QUESTS: Array[StringName] = [
	&"locked_chest", &"stuck_door", &"rune_stone", &"tripwire", &"hurt_wanderer"
]
const CHEST: StringName = &"locked_chest"
const WIRE: StringName = &"tripwire"
const WANDERER: StringName = &"hurt_wanderer"
const SHOWCASE_SCENE: String = "res://game/dev/showcase.tscn"
const REVEAL: StringName = &"quest_reveal"
## Ticks a found quest may take to begin or be passed by.
const WALK_TICKS: int = 200

## The room of the quest played, as Vector2i(stage, chamber index).
var _room: Vector2i = Vector2i(0, -1)
var _bubbles: SpeechBubbles
## Whether the moment last played put up "A GRAND QUEST".
var _grand_seen: bool = false


func after_each() -> void:
	FxMove.recording = false
	super()


# --- Helpers -------------------------------------------------------------------


## The world (with effects and bubbles) over a flat party a step outside a room of [param quest],
## walking in, one of them holding its microskill or, not [param able], none. False with no room.
func _walk_up_to(quest: StringName, able: bool = true) -> bool:
	var sim: Simulation = _party_short_of(quest)
	if sim == null:
		return false
	if not able:
		_take_skill(sim, Content.quest(quest).microskill)
	for room: LabyrinthChamber in sim.labyrinth.level(sim.expedition.depth).chambers:
		if absf(room.rect.position.x - 0.1 - sim.expedition.x) < 0.01:
			_room = Vector2i(sim.expedition.depth, room.index)
	_show(sim, true)
	_bubbles = SpeechBubbles.new()
	add_child_autofree(_bubbles)
	_world.bubbles = _bubbles
	return true


## [method _walk_up_to], the room on its next visit whose [param quest] is of [param size]; before
## the party has found it, so the find tells of that size.
func _walk_up_to_sized(quest: StringName, size: QuestDef.Size, able: bool = true) -> bool:
	if not _walk_up_to(quest, able):
		return false
	var held: Chambers = _sim.expedition.chambers
	var room: ChamberState = held.kept(_room.x, _room.y)
	held._records[_room] = room
	for visit: int in 40000:
		room.visit = visit
		if held.quest_size(_room.x, _room.y) == size and held.quest_in(_room.x, _room.y) == quest:
			_world.quest_props.scan([_room.x])  # that visit's own prop
			return true
	fail_test("no visit holds a %s of size %d" % [quest, size])
	return false


## Every hero of [param sim] holding [param skill] holds another.
func _take_skill(sim: Simulation, skill: StringName) -> void:
	for hero: Hero in sim.party.heroes:
		if hero.skill == skill:
			hero.skill = &"mender" if skill != &"mender" else &"strongarm"


func _reveal() -> QuestReveal:
	return _world.quest_props.reveal


func _prop() -> QuestProp:
	return _world.quest_props.at(_room.x, _room.y)


func _light() -> FxQuest.Light:
	return _reveal().light_at(_room)


func _dressing() -> FxQuest.Dressing:
	return _reveal().dressing_at(_room)


## The "A GRAND QUEST" showing, or null.
func _grand_words() -> FxText:
	for node: Node2D in _world.fx.nodes(&"quest_text"):
		var text := node as FxText
		if text != null and text.text == QuestEffects.GRAND_WORDS:
			return text
	return null


func _mark() -> FxQuest.Mark:
	return _reveal().mark_at(_room)


## The pools of light on the effects layer, those fading too.
func _pools() -> Array[FxQuest.Light]:
	var found: Array[FxQuest.Light] = []
	for node: Node2D in _world.fx.nodes(REVEAL):
		if node is FxQuest.Light:
			found.append(node as FxQuest.Light)
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_light_gathers_on_the_prop() -> void:
	FxMove.recording = true
	for quest: StringName in QUESTS:
		if not _walk_up_to(quest):
			return
		_play_frame(false)
		assert_eq(_world.fx.count(REVEAL), 0, "%s: nothing before the find" % quest)
		assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "%s is found" % quest)
		var light: FxQuest.Light = _light()
		assert_not_null(light, "%s: a pool of light" % quest)
		if light == null:
			continue
		assert_eq(light.position, _prop().spot(), "%s: on the prop" % quest)
		assert_lt(light.z_index, World.DEEPGLOW_Z, "%s: under the heroes" % quest)
		var colours: PackedColorArray = _fx.quest_effects._prop_colours(quest)
		assert_has(Array(colours), light.colour, "%s: in its burst's colours" % quest)
		var before: float = light.across()
		_pass_seconds(0.15)
		var middle: float = light.across()
		_pass_seconds(0.3)
		var grown: float = light.across()
		assert_true(before < middle and middle < grown, "%s: it grows" % quest)
		assert_eq(grown, light.full, "%s: whole after 0.4 s" % quest)
		await _frames()
		assert_gt(light.strokes.size(), 10, "%s: it is painted" % quest)
		for i: int in light.strokes.size():
			assert_eq(Color(light.stroke_colours[i], 1.0), light.colour, "%s: its colour" % quest)
		assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, WALK_TICKS), "%s begins" % quest)
		assert_eq(_light(), light, "%s: it stays while worked" % quest)
		assert_true(_play_until(SimEvent.Kind.QUEST_DONE, 600), "%s is done" % quest)
		assert_eq(_pools().size(), 1, "%s: still there as it is done" % quest)
		_pass_seconds(0.3)
		assert_between(light.across(), 1.0, light.full - 1.0, "%s: fading" % quest)
		_pass_seconds(0.4)
		assert_eq(_pools().size(), 0, "%s: gone 0.6 s after" % quest)
		_world.free()
		_fx.free()
	# Passed by: it fades once the party has left the room, and is back when it is.
	if not _walk_up_to(CHEST, false):
		return
	assert_true(_play_until(SimEvent.Kind.QUEST_MISSED, WALK_TICKS), "the chest is passed")
	assert_not_null(_light(), "lit while the party is in the room")
	for i: int in 3000:
		_play_frame()
		if _world.quest_props.party_chamber() != _room:
			break
	assert_null(_light(), "let go as the party leaves")
	assert_eq(_pools().size(), 1, "fading")
	_pass_seconds(0.7)
	assert_eq(_pools().size(), 0, "gone")


# --- R2 ------------------------------------------------------------------------


func test_r2_each_kind_stirs() -> void:
	for quest: StringName in QUESTS:
		if not _walk_up_to(quest):
			return
		_play_frame(false)
		var rest_offset: Vector2 = _prop().sprite.offset
		var rest_part: StringName = _prop().part
		assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "%s is found" % quest)
		var said: int = _bubbles._said
		var offsets: Dictionary[Vector2, bool] = {}
		var parts: Array[StringName] = []
		var overlays: Array[StringName] = []
		var runs: Array[float] = []
		var dust: int = 0
		var last_change: float = 0.0
		var jolts: int = 0
		var was: Vector2 = rest_offset
		var plea: int = 0
		var seconds: float = 0.0
		for i: int in WALK_TICKS * FRAMES_PER_TICK:
			var prop: QuestProp = _prop()
			offsets[prop.sprite.offset] = true
			if prop.sprite.offset != was and was == rest_offset:
				jolts += 1
			was = prop.sprite.offset
			if parts.is_empty() or parts[-1] != prop.part:
				parts.append(prop.part)
			if overlays.is_empty() or overlays[-1] != prop.overlay():
				overlays.append(prop.overlay())
			for node: Node2D in _world.fx.nodes(REVEAL):
				if node is FxQuest.Run:
					runs.append((node as FxQuest.Run).head().x)
			dust = maxi(dust, _dust_shown())
			if _reveal().is_stirring(_room):
				last_change = seconds
			plea = maxi(plea, _pleas())
			seconds += STEP
			if _has(_play_frame(), SimEvent.Kind.QUEST_STARTED):
				break
		assert_true(_sim.expedition.state == Expedition.State.WORKING, "%s begins" % quest)
		assert_lte(last_change, 1.2, "%s: over in 1.2 s" % quest)
		assert_eq(_prop().sprite.offset, rest_offset, "%s: still again" % quest)
		assert_eq(_prop().part, rest_part, "%s: as it waits" % quest)
		assert_eq(_prop().overlay(), &"", "%s: no rune lit" % quest)
		match quest:
			CHEST:
				assert_eq(jolts, 2, "the chest rattles twice")
				assert_gt(offsets.size(), 3, "on its feet, this way and that")
				assert_gt(runs.size(), 5, "a glint on its lid")
				assert_gt(runs[-1] - runs[0], 8.0, "running along it")
			&"stuck_door":
				assert_eq(jolts, 2, "the door is thumped twice")
				assert_gt(dust, 4, "dust falls from its top")
			&"rune_stone":
				var firsts: Array[int] = []
				for rune: StringName in QuestProps.RUNES:
					firsts.append(overlays.find(rune))
				assert_false(firsts.has(-1), "every rune lights: %s" % [overlays])
				var sorted: Array[int] = firsts.duplicate()
				sorted.sort()
				assert_eq(firsts, sorted, "one after another")
			WIRE:
				assert_gt(runs.size(), 10, "a glint on the wire")
				assert_gt(runs[-1] - runs[0], 9.0, "running its length")
			WANDERER:
				assert_has(parts, &"look", "it lifts its head")
				assert_gte(parts.count(&"wave_1"), 2, "and waves")
				assert_eq(plea, 1, "saying its plea as it is found")
				_pass_seconds(0.2)
				assert_eq(_bubbles._said, said, "nothing said again as the work starts")
		_world.free()
		_fx.free()


## 1 while the wanderer says a line of its plea.
func _pleas() -> int:
	var text: String = _bubbles.line_of(_world.quest_props.story.subject())
	for line: QuestLine in Content.quest(WANDERER).lines:
		if line.beat == &"plea" and line.text == text:
			return 1
	return 0


func _dust_shown() -> int:
	var found: int = 0
	for node: Node2D in _world.fx.nodes(&"quest"):
		var bit := node as FxParticle
		found += 1 if bit != null and bit.kind == &"reveal_dust" else 0
	return found


# --- R3 ------------------------------------------------------------------------


func test_r3_the_mark_says_what_it_wants() -> void:
	for quest: StringName in QUESTS:
		if not _walk_up_to(quest):
			return
		assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "%s is found" % quest)
		var mark: FxQuest.Mark = _mark()
		assert_not_null(mark, "%s: a mark" % quest)
		if mark == null:
			continue
		var skill: StringName = Content.quest(quest).microskill
		assert_same(mark.picture, UiIcon.picture(skill), "%s: %s's picture" % [quest, skill])
		assert_eq(mark.plate(), FxQuest.Mark.LIT, "%s: gold, as someone has it" % quest)
		assert_eq(mark.position.x, _prop().spot().x, "%s: over the prop" % quest)
		var highs: Dictionary[float, bool] = {}
		while _sim.expedition.state != Expedition.State.WORKING:
			highs[mark.position.y] = true
			if _has(_play_frame(), SimEvent.Kind.QUEST_STARTED):
				break
		assert_between(highs.size(), 2, 3, "%s: bobbing a pixel or two" % quest)
		var lowest: float = highs.keys().max()
		assert_lt(lowest, _prop().spot().y - 10.0, "%s: clear of its foot" % quest)
		assert_null(_mark(), "%s: gone as the work starts" % quest)
		_world.free()
		_fx.free()

	# Nobody can: grey, over the passed chest for as long as it waits, out of the room too.
	if not _walk_up_to(CHEST, false):
		return
	assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "the chest is found")
	var grey: FxQuest.Mark = _mark()
	assert_eq(grey.plate(), FxQuest.Mark.GREY, "grey, with its bar")
	assert_true(_play_until(SimEvent.Kind.QUEST_MISSED, WALK_TICKS), "and passed")
	var needs: FxText = null
	for node: Node2D in _world.fx.nodes(&"quest_text"):
		needs = node as FxText
	assert_not_null(needs, "Needs Lockpicker")
	if needs != null:
		assert_lt(needs.rect().end.y, grey.position.y - grey.height() + 2.0, "over the mark")
	for i: int in 3000:
		_play_frame()
		if _world.quest_props.party_chamber() != _room:
			break
	_pass_seconds(2.5)
	assert_same(_mark(), grey, "still there with the party gone on")
	assert_eq(grey.plate(), FxQuest.Mark.GREY, "still grey")
	# A hero given the skill turns it gold, and grey again without.
	_sim.set_skill(ROGUE_ID, &"lockpicker")
	_pass_seconds(0.5)
	assert_eq(grey.plate(), FxQuest.Mark.LIT, "gold once a hero has the skill")
	_sim.set_skill(ROGUE_ID, &"mender")
	_pass_seconds(0.5)
	assert_eq(grey.plate(), FxQuest.Mark.GREY, "grey again")
	# The stage left: nothing of it stays.
	_world._change_stage()
	_world._shown = _room.x + 1
	_reveal().scan({})
	_play_frame(false)
	assert_false(_world.fx.has(grey), "gone with its stage")


# --- R4 ------------------------------------------------------------------------


func test_r4_fine_and_grand_are_dressed() -> void:
	FxMove.recording = true
	var plain: float = 0.0
	for size: QuestDef.Size in [QuestDef.Size.PLAIN, QuestDef.Size.FINE, QuestDef.Size.GRAND]:
		if not _walk_up_to_sized(&"stuck_door", size):
			return
		_play_frame(false)
		assert_null(_dressing(), "size %d: nothing before the find" % size)
		assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "size %d is found" % size)
		var dressing: FxQuest.Dressing = _dressing()
		var light: FxQuest.Light = _light()
		var gold: Color = Deepglow.colour(&"gold")
		if size == QuestDef.Size.PLAIN:
			plain = light.full
			assert_null(dressing, "a plain one wears nothing")
			assert_ne(light.colour, gold, "and is lit in its own colour")
		elif size == QuestDef.Size.FINE:
			assert_not_null(dressing, "a fine one is dressed")
			assert_almost_eq(light.full, plain * 4.0 / 3.0, 0.5, "its pool a third wider")
			assert_ne(light.colour, gold, "in its own colour")
			assert_eq(dressing.colour, Deepglow.colour(&"bone"), "its glints pale")
			assert_false(dressing.ringed, "with no ring")
			assert_gt(dressing.spots.size(), 1, "on its edge")
		else:
			assert_not_null(dressing, "a grand one is dressed")
			assert_almost_eq(light.full, plain * 5.0 / 3.0, 0.5, "its pool two thirds wider")
			assert_eq(light.colour, gold, "in gold")
			assert_eq(dressing.colour, gold, "its glints gold")
			assert_true(dressing.ringed, "with its ring")
			_pass_seconds(0.5)
			await _frames()
			var first: Array = dressing.strokes.duplicate()
			assert_gt(first.size(), FxQuest.Dressing.MOTES / 2, "motes are painted")
			_pass_seconds(0.5)
			await _frames()
			assert_ne(first, dressing.strokes, "and go round")
		assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, WALK_TICKS), "size %d begins" % size)
		assert_same(_dressing(), dressing, "size %d: worn while worked" % size)
		assert_true(_play_until(SimEvent.Kind.QUEST_DONE, 900), "size %d is done" % size)
		assert_null(_dressing(), "size %d: put off once done" % size)
		_world.free()
		_fx.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_a_grand_quest_is_announced() -> void:
	var callouts: Dictionary[QuestDef.Size, String] = {
		QuestDef.Size.PLAIN: "QUEST!",
		QuestDef.Size.FINE: "FINE QUEST!",
		QuestDef.Size.GRAND: "GRAND QUEST!",
	}
	for size: QuestDef.Size in callouts:
		if not _walk_up_to_sized(CHEST, size):
			return
		assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "size %d is found" % size)
		var words: FxText = _grand_words()
		assert_eq(words != null, size == QuestDef.Size.GRAND, "size %d: announced if grand" % size)
		if words != null:
			assert_eq(words.text, "A GRAND QUEST", "in those words")
			assert_true(_fx.quest_effects.big_words.showing.has(words), "a big word")
			var others: Array[Rect2] = []
			for word: FxText in _fx.quest_effects.big_words.showing:
				if word != words:
					others.append(word.rect())
			for box: Rect2 in others:
				assert_false(box.intersects(words.rect()), "clear of the others")
		assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, WALK_TICKS), "size %d begins" % size)
		var said: Array[String] = []
		for node: Node2D in _world.fx.nodes(QuestEffects.CALLOUT_BUDGET):
			said.append((node as FxText).text)
		assert_gt(said.size(), 0, "size %d: called out" % size)
		for word: String in said:
			assert_eq(word, callouts[size], "size %d: by its size" % size)
		_world.free()
		_fx.free()
	# One nobody can do is not announced, though it is dressed.
	if not _walk_up_to_sized(CHEST, QuestDef.Size.GRAND, false):
		return
	assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "a grand one nobody can do")
	assert_null(_grand_words(), "is not announced")
	assert_not_null(_dressing(), "though it is dressed")
	_world.free()
	_fx.free()
	# With a stable stage's words up, both are read.
	if not _walk_up_to_sized(CHEST, QuestDef.Size.GRAND):
		return
	_play_frame(false)
	var banner: FxText = _fx.new_text(&"banner")
	banner.text = "MOSSY HOLLOW 2 STABLE"
	banner.scale_factor = 2
	banner.life = 5.0
	banner.on_screen = true
	banner.screen_offset = Vector2(0, -QuestEffects.GRAND_RAISE)
	banner.start(_fx.screen_middle(banner.screen_offset))
	_fx.show_text(banner)
	_fx.quest_effects.big_words.add(banner)
	assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "found under a banner")
	for i: int in 30:
		_play_frame()
		assert_false(_grand_words().rect().intersects(banner.rect()), "clear of the banner")


# --- R6 ------------------------------------------------------------------------


func test_r6_it_keeps_the_frames_rules() -> void:
	# Found in a stall: the light, the mark and no stir.
	if not _walk_up_to(CHEST):
		return
	_play_frame(false)
	while _sim.expedition.work.found() != _room:
		_sim.step()
	for i: int in World.STALL_TICKS + 1:
		_sim.step()
	assert_eq(_sim.expedition.work.found(), _room, "(still walking in)")
	_play_frame(false)
	assert_true(_world.catching_up(), "(the world caught up)")
	assert_not_null(_light(), "lit")
	assert_eq(_light().across(), _light().full, "whole at once")
	assert_not_null(_mark(), "marked")
	assert_false(_reveal().is_stirring(_room), "no stir")
	var rest: Vector2 = _prop().sprite.offset
	for i: int in 60:
		_play_frame(false)
		assert_eq(_prop().sprite.offset, rest, "nor later")
	_world.free()
	_fx.free()
	# A find too old to animate shows the same, and does not stir.
	if not _walk_up_to(CHEST):
		return
	_play_frame(false)
	_sim.step()
	var stale := SimEvent.new(
		SimEvent.Kind.QUEST_FOUND, _sim.tick - World.ANIMATE_TICKS - 1, -1, 0, 0, true
	)
	_reveal().found(stale)
	assert_false(_reveal().is_stirring(_room), "a stale find does not stir")
	_world.free()
	_fx.free()
	# A stall in the middle of a stir ends it, and a light fading is gone.
	if not _walk_up_to(CHEST):
		return
	assert_true(_play_until(SimEvent.Kind.QUEST_FOUND, 10), "the chest is found")
	_pass_seconds(0.12)
	assert_true(_reveal().is_stirring(_room), "(stirring)")
	for i: int in World.STALL_TICKS + 1:
		_sim.step()
	_play_frame(false)
	assert_false(_reveal().is_stirring(_room), "the stall stills it")
	assert_eq(_prop().sprite.offset, rest, "at rest")
	# Settled, a frame makes nothing.
	_pass_seconds(0.3)
	var held: int = _world.fx.count(REVEAL)
	assert_gt(held, 1, "(a light and a mark)")
	var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for i: int in 200:
		_reveal().advance(STEP)
		_world.fx.advance(STEP)
	assert_eq(Performance.get_monitor(Performance.OBJECT_COUNT), before, "nothing made")
	assert_eq(_world.fx.count(REVEAL), held, "nor added")
	assert_lte(FxPool.QUEST_REVEAL, 40, "under a budget of its own")
	assert_true(FxPool.CAPS.has(REVEAL), "which the pool holds it to")


func test_r6_a_light_left_behind_in_a_stall_is_gone() -> void:
	# Passed by, and the party gone from the room, all but the miss in one stall.
	if not _walk_up_to(CHEST, false):
		return
	assert_true(_play_until(SimEvent.Kind.QUEST_MISSED, WALK_TICKS), "the chest is passed")
	assert_eq(_pools().size(), 1, "(lit)")
	var stepped: int = 0
	while _world.quest_props.party_chamber() == _room or stepped <= World.STALL_TICKS:
		_sim.step()
		stepped += 1
	assert_eq(_sim.expedition.depth, _room.x, "(still on its stage)")
	assert_ne(_world.quest_props.party_chamber(), _room, "(out of the room)")
	_play_frame(false)
	assert_eq(_pools().size(), 0, "its light is gone, not fading")
	assert_not_null(_mark(), "its mark is not")
	_world.free()
	_fx.free()
	# Done within a stall.
	if not _walk_up_to(CHEST):
		return
	assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, WALK_TICKS), "the chest is begun")
	assert_eq(_pools().size(), 1, "(lit)")
	stepped = 0
	while _sim.expedition.work.quest() != &"" or stepped <= World.STALL_TICKS:
		_sim.step()
		stepped += 1
	_play_frame(false)
	assert_eq(_pools().size(), 0, "a done one's light is gone too")


func test_r6_a_second_prop_of_a_kind_is_not_made_again() -> void:
	if not _walk_up_to(CHEST):
		return
	_play_frame(false)
	# A stage two of whose rooms hold quests of one kind, as the labyrinth makes them.
	var twins: Array[Vector2i] = []
	for depth: int in range(1, 40):
		var seen: Dictionary[StringName, Vector2i] = {}
		for room: LabyrinthChamber in _sim.labyrinth.level(depth).chambers:
			var quest: StringName = _sim.expedition.chambers.quest_in(depth, room.index)
			if quest != &"" and seen.has(quest):
				twins = [seen[quest], Vector2i(depth, room.index)]
			seen[quest] = Vector2i(depth, room.index)
		if not twins.is_empty():
			break
	assert_eq(twins.size(), 2, "(a stage with two alike)")
	if twins.size() < 2:
		return
	var props: QuestProps = _world.quest_props
	props.scan([twins[0].x])
	var first: QuestProp = props.at(twins[0].x, twins[0].y)
	var second: QuestProp = props.at(twins[1].x, twins[1].y)
	props.scan([twins[0].x])
	assert_same(props.at(twins[0].x, twins[0].y), first, "the first stands")
	assert_same(props.at(twins[1].x, twins[1].y), second, "and so does its like")


# --- R7 ------------------------------------------------------------------------


## The showcase cut to moment [param wanted], played until it is seen; its events from there.
func _play_moment(showcase: Showcase, wanted: StringName) -> Array[SimEvent.Kind]:
	var told: Array[SimEvent.Kind] = []
	var hear: Callable = func(event: SimEvent) -> void: told.append(event.kind)
	showcase.main.world.sim_event.connect(hear)
	showcase.skip_to(wanted)
	_grand_seen = false
	for i: int in 1200:
		showcase.advance(STEP)
		for word: FxText in showcase.main.effects.numbers.big_words.showing:
			_grand_seen = _grand_seen or word.text == QuestEffects.GRAND_WORDS
		var seen: bool = showcase.evidence.get(wanted, false)
		if seen or showcase.moment() != wanted:
			break
	showcase.main.world.sim_event.disconnect(hear)
	return told


func test_r7_the_showcase_shows_it() -> void:
	var showcase := (load(SHOWCASE_SCENE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var told: Array[SimEvent.Kind] = []
	# In the order the pass plays them, each from its find.
	for other: StringName in [&"quest_chest", &"quest_door", &"quest_stone", &"quest_wire"]:
		told = _play_moment(showcase, other)
		assert_has(told, SimEvent.Kind.QUEST_FOUND, "%s from the find" % other)
		assert_has(told, SimEvent.Kind.QUEST_DONE, "%s to its end" % other)
	assert_has(Showcase.names(), &"quest_grand", "a grand chest")
	told = _play_moment(showcase, &"quest_grand")
	assert_has(told, SimEvent.Kind.QUEST_FOUND, "the grand chest from its find")
	assert_has(told, SimEvent.Kind.QUEST_DONE, "and to its end")
	assert_true(_grand_seen, "A GRAND QUEST was up")
	assert_has(Showcase.names(), &"quest_missed", "a quest nobody can do")
	told = _play_moment(showcase, &"quest_missed")
	assert_has(told, SimEvent.Kind.QUEST_FOUND, "begun at the find")
	assert_has(told, SimEvent.Kind.QUEST_MISSED, "and passed by")
	var seen: bool = showcase.evidence.get(&"quest_missed", false)
	assert_true(seen, "seen")
	var props: QuestProps = showcase.main.world.quest_props
	var mark: FxQuest.Mark = props.reveal.mark_at(props.party_chamber())
	assert_not_null(mark, "its mark")
	if mark != null:
		assert_eq(mark.plate(), FxQuest.Mark.GREY, "grey")
