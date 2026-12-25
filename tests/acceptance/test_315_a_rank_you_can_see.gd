extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 315, a rank you can see: pips under each slot of the Skills row, the practice on the held
## skill's card, what is next in a slot's tip, and words over the hero who reached a rank.

const LOCKPICKER: StringName = &"lockpicker"
const MENDER: StringName = &"mender"
## Practice inside ranks 2 and 3, and at the start of 3 and 5.
const IN_SECOND: int = 17
const AT_THIRD: int = 40
const HALF_THIRD: int = 75
const AT_FIFTH: int = 250
const NEW_PARTY: Array[StringName] = [&"ranger", &"tinker", &"witch_doctor", &"bard"]

# --- Helpers -------------------------------------------------------------------


## Brings the party's practice at [param skill] up to [param amount].
func _bring_to(main: Main, skill: StringName, amount: int) -> void:
	var skills: SkillRanks = main.simulation.party.skills
	skills.train(skill, amount - skills.practice(skill))
	assert_eq(skills.practice(skill), amount, "setup: practice at %s" % skill)


## The knight's window open on Hero in a large room, the knight a Lockpicker past its level.
func _picker_window(main: Main) -> HeroWindow:
	var knight: Hero = _hero(main, &"knight")
	raise(knight, 6)
	main.simulation.set_skill(knight.id, LOCKPICKER)
	return _open(main, knight, HeroWindow.Page.HERO)


## How many of the five pips drawn for slot [param i] of [param row] are gold, each of the others
## faint; -1 with a message when the slot has not five under it.
func _gold_pips(row: HeroSkillRow, i: int, what: String) -> int:
	var slot: UiIcon = row.slots[i]
	var gold: int = 0
	var last: float = -INF
	var count: int = 0
	for stroke: Array in row.pips:
		var rect: Rect2 = stroke[0]
		var colour: Color = stroke[1]
		if rect.position.x < slot.position.x or rect.end.x > slot.position.x + slot.size.x:
			continue
		count += 1
		assert_gte(rect.position.y, slot.position.y + slot.size.y, "%s: under it" % what)
		assert_lte(rect.end.y, row.size.y, "%s: inside the row" % what)
		assert_gt(rect.position.x, last, "%s: apart" % what)
		last = rect.end.x
		var lit: bool = colour == UiColours.colour(&"gold")
		if not lit:
			assert_eq(colour, UiColours.colour(&"faint"), "%s: faint" % what)
		assert_eq(lit, gold == count - 1 and lit, "%s: lit from the left" % what)
		gold += int(lit)
	assert_eq(count, 5, "%s: five pips" % what)
	return gold if count == 5 else -1


## The words of the tip that shows with the mouse on [param control], a line a part.
func _tip_lines(main: Main, control: Control) -> String:
	mouse_move(main.ui.ui_to_world(control.get_global_rect().get_center()))
	main.ui.tip.advance(UiTip.DELAY)
	main.ui.tip.advance(UiTip.FADE_SECONDS)
	assert_eq(main.ui.tip.hovered(), control, "the mouse is over it")
	var parts: PackedStringArray = []
	for label: Label in _shown_labels(main.ui.tip):
		parts.append(label.text.replace("\n", " "))
	return "\n".join(parts)


## The quests' small words over hero [param id] reading [param words].
func _over(main: Main, id: int, words: String) -> Array[FxText]:
	var found: Array[FxText] = []
	for node: Node2D in main.world.fx.nodes(&"quest_text"):
		var text := node as FxText
		if text.text == words and text.follow_id == id:
			found.append(text)
	return found


## Tells the world a rank reached, [param ago] ticks back.
func _tell_rank(main: Main, lead: int, skill: StringName, rank: int, ago: int = 0) -> void:
	var place: int = Content.microskill_ids().find(skill)
	main.world.sim_event.emit(
		SimEvent.new(SimEvent.Kind.SKILL_RANKED, main.simulation.tick - ago, lead, place, rank)
	)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_rank_on_every_slot() -> void:
	var main: Main = _main(ROOM_LARGE)
	_bring_to(main, LOCKPICKER, AT_THIRD)
	_bring_to(main, MENDER, AT_FIFTH)
	var shown: HeroWindow = _picker_window(main)
	var row: HeroSkillRow = shown.skills.row
	await _frames()
	_check_ranks(row, {LOCKPICKER: 3, MENDER: 5}, "as opened")
	assert_eq(row.painted.size(), HeroSkillRow.MARK.size(), "the natural mark still drawn")
	for mark: Array in row.painted:
		for pip: Array in row.pips:
			assert_false((mark[0] as Rect2).intersects(pip[0] as Rect2), "clear of the pips")

	_bring_to(main, &"strongarm", AT_THIRD)
	main.hud.advance(STEP)
	await _frames()
	_check_ranks(row, {LOCKPICKER: 3, MENDER: 5, &"strongarm": 3}, "after a refresh")


## [param ranks] says each slot's rank; one it leaves out is at 1.
func _check_ranks(row: HeroSkillRow, ranks: Dictionary, what: String) -> void:
	var ids: Array[StringName] = Content.microskill_ids()
	for i: int in ids.size():
		var named: String = "%s: %s" % [what, ids[i]]
		var wanted: int = ranks.get(ids[i], 1)
		assert_eq(_gold_pips(row, i, named), wanted, named)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_card_shows_the_practice() -> void:
	assert_eq(SkillRanks.RANK_AT, [10, 40, 110, 250] as Array[int], "setup: the ranks")
	assert_eq([SkillRanks.RANK_PACE, SkillRanks.RANK_PAY], [0.15, 0.15], "setup: what they give")
	var main: Main = _main(ROOM_LARGE)
	var shown: HeroWindow = _picker_window(main)
	var card: HeroSkillsTab.Card = shown.skills.cards[0]
	_check_card(card, ["Novice", "0 / 10", "Grows with every quest and gate"], 0.0)
	_bring_to(main, LOCKPICKER, 7)
	main.hud.advance(STEP)
	_check_card(card, ["Novice", "7 / 10", "Grows with every quest and gate"], 0.7)
	_bring_to(main, LOCKPICKER, HALF_THIRD)
	main.hud.advance(STEP)
	_check_card(card, ["Adept", "35 / 70", "Rank 3: 30% quicker, pays 30% more"], 0.5)
	assert_eq(card.name_label.text, "Lockpicker", "after the skill's name")
	assert_gt(card.rank_label.position.x, WindowText.ink(card.name_label), "right of it")
	assert_eq(card.rank_label.position.y, card.name_label.position.y, "on its line")
	assert_gt(card.dot().position.x, WindowText.ink(card.name_label), "a dot between")
	assert_lt(card.dot().end.x, card.rank_label.position.x, "the two")

	# Another skill has its own practice; the one left keeps what it had.
	main.simulation.set_skill(shown.hero_id, MENDER)
	main.hud.advance(STEP)
	_check_card(card, ["Novice", "0 / 10", "Grows with every quest and gate"], 0.0)
	main.simulation.set_skill(shown.hero_id, LOCKPICKER)
	_bring_to(main, LOCKPICKER, AT_FIFTH + 30)
	main.hud.advance(STEP)
	_check_card(card, ["Master", "Master", "Rank 5: 60% quicker, pays 60% more"], 1.0)

	# Nothing is worded or drawn again while nothing changes.
	await _frames()
	var worded: int = WindowText.changes
	var draws: int = card.bar.draws
	assert_gt(draws, 0, "the bar was drawn")
	for i: int in 5:
		shown.skills.refresh(STEP)
	await _frames()
	assert_eq([WindowText.changes, card.bar.draws], [worded, draws], "still")


## [param said]: the rank's name, the count and what the rank gives.
func _check_card(card: HeroSkillsTab.Card, said: Array[String], filled: float) -> void:
	var labels: Array[Label] = [card.rank_label, card.count_label, card.gives_label]
	for i: int in labels.size():
		assert_eq(labels[i].text, said[i], "the card")
		assert_true(labels[i].is_visible_in_tree(), "%s shows" % said[i])
	assert_almost_eq(card.bar.fraction, filled, 0.001, "the bar at %s" % said[1])
	assert_true(card.bar.is_visible_in_tree(), "the bar shows")
	assert_gt(card.bar.size.x, 40.0, "long enough to read")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_tip_says_what_is_next() -> void:
	var main: Main = _main(ROOM_LARGE)
	_bring_to(main, LOCKPICKER, IN_SECOND)
	var shown: HeroWindow = _picker_window(main)
	await _frames()
	var slot: UiIcon = shown.skills.slot_of(LOCKPICKER)
	var said: String = _tip_lines(main, slot)
	for line: String in ["Apprentice", "23 more practice", "Adept", "30% quicker, pays 30% more"]:
		assert_true(said.contains(line), "rank 2: %s in %s" % [line, said])
	assert_true(said.contains("Opens locks."), "and what it said before: %s" % said)

	# The tip is open as the party practises.
	_bring_to(main, LOCKPICKER, IN_SECOND + 4)
	main.hud.advance(STEP)
	said = _tip_lines(main, slot)
	assert_true(said.contains("19 more practice"), "worded again: %s" % said)
	assert_same(main.ui.tip.card_for(slot), main.ui.tip.card_for(slot), "and once")

	_bring_to(main, LOCKPICKER, AT_FIFTH)
	main.hud.advance(STEP)
	said = _tip_lines(main, slot)
	assert_true(said.contains("Master"), "rank 5: %s" % said)
	for line: String in ["more practice", "quicker"]:
		assert_false(said.contains(line), "nothing is next: %s in %s" % [line, said])


# --- R4 ------------------------------------------------------------------------


func test_r4_a_rank_reached_is_a_moment() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _main(ROOM_LARGE)
	var rogue: Hero = _hero(main, &"rogue")
	var knight: Hero = _hero(main, &"knight")
	for i: int in 3:
		_frame(main)
	assert_false(main.world.catching_up(), "setup: the world keeps up")
	var frame: HeroFrameView = _frame_of(main, rogue)
	assert_eq(frame.marker.count, 0, "setup: nothing to see")

	# Too old to show: no words, but the tag counts it as it does a skill learned.
	_tell_rank(main, rogue.id, LOCKPICKER, 2, World.ANIMATE_TICKS + 1)
	_frame(main, 0)
	assert_eq(_over(main, rogue.id, "Lockpicker: Apprentice").size(), 0, "a stale rank: no words")
	assert_eq(frame.marker.count, 1, "the tag counts it")
	_tell_rank(main, rogue.id, LOCKPICKER, 3)
	_frame(main, 0)
	var words: Array[FxText] = _over(main, rogue.id, "Lockpicker: Adept")
	assert_eq(words.size(), 1, "the words, once")
	if words.is_empty():
		return
	assert_eq(words[0].color, UiColours.colour(&"gold"), "in gold")
	var sprite: CharacterSprite = main.world.character(rogue.id)
	assert_almost_eq(words[0].position.x, sprite.position.x, 2.0, "over the lead")
	assert_lt(words[0].rect().end.y, SpriteBounds.body_rect(sprite).position.y, "over its head")
	assert_eq(frame.marker.count, 2, "two ranks")
	assert_true(frame.marker.visible, "shown")
	assert_eq(_frame_of(main, knight).marker.count, 0, "nobody else's tag")

	# Another tab does not count as seen; Hero does, for good.
	main.hud.hero_windows.open(rogue.id, HeroWindow.Page.TALENTS)
	_frame(main, 0)
	assert_eq(frame.marker.count, 2, "Talents says nothing of it")
	_open(main, rogue, HeroWindow.Page.HERO)
	_frame(main, 0)
	assert_eq(frame.marker.count, 0, "seen")
	_tell_rank(main, rogue.id, LOCKPICKER, 4)
	_frame(main, 0)
	assert_eq(frame.marker.count, 0, "reached in view: seen at once")
	_window(main, rogue).close()
	_frame(main, 0)
	assert_eq(frame.marker.count, 0, "and it does not come back")


func test_r4_the_words_stand_clear_of_the_others() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	raise_party(sim, 6)
	var told: Array[SimEvent] = []
	main.world.sim_event.connect(
		func(event: SimEvent) -> void:
			if event.kind == SimEvent.Kind.SKILL_RANKED:
				told.append(event)
	)
	var working: Callable = func() -> bool: return sim.expedition.work.quest() != &""
	step_until(sim, working, LIMIT_TICKS_10_MIN)
	var asked: StringName = Content.quest(sim.expedition.work.quest()).microskill
	_bring_to(main, asked, AT_THIRD - 1)
	for i: int in 2:
		_frame(main, 0)
	told.clear()
	for i: int in LIMIT_TICKS_90_S:
		_frame(main, 1, STEP * 4.0)
		if not told.is_empty():
			break
	assert_eq(told.size(), 1, "setup: a quest done raises a rank")
	if told.is_empty():
		return
	var skill: MicroskillDef = Content.microskill(Content.microskill_ids()[told[0].target_id])
	var words: String = "%s: Adept" % skill.display_name
	# A fine or a grand find's own words are read first; these come as they go.
	for i: int in 300:
		if not main.effects.quest_effects.is_find_up():
			break
		assert_eq(_over(main, told[0].source_id, words).size(), 0, "held back for a find")
		_frame(main, 0)
	var ours: Array[FxText] = _over(main, told[0].source_id, words)
	assert_eq(ours.size(), 1, "the words over the hero who led it")
	if ours.is_empty():
		return
	_tell_level_up(main, told[0].source_id)
	var met: int = 0
	var crossed: String = ""
	for i: int in 90:
		if not main.world.fx.has(ours[0]):
			break
		for budget: StringName in [&"quest_text", &"combat_text"]:
			for node: Node2D in main.world.fx.nodes(budget):
				var other := node as FxText
				if other == ours[0] or not (budget == &"quest_text" or other.stacks):
					continue
				met += 1
				if other.rect().intersects(ours[0].rect()):
					crossed = "%s, frame %d" % [other.text, i]
		_frame(main, 0)
	assert_gt(met, 30, "the done quest's words and LEVEL UP showed with it")
	assert_eq(crossed, "", "never on one another")


func test_r4_the_words_stand_clear_of_a_done_quests_where_they_start() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _main(ROOM_LARGE)
	var rogue: Hero = _hero(main, &"rogue")
	for i: int in 3:
		_frame(main)
	# As a done quest's words rise, from the very place the rank's would start.
	var done := FxText.new()
	done.kind = &"quest"
	done.text = "Chest opened"
	done.scale_factor = QuestEffects.DONE_SCALE
	done.life = QuestEffects.DONE_LIFE
	done.velocity = Vector2(0, -QuestEffects.RISE)
	done.start(main.world.feet_position(rogue.id) - Vector2(0, QuestEffects.LEARNED_RAISE - 4.0))
	main.world.fx.add(done, &"quest_text")
	_tell_rank(main, rogue.id, LOCKPICKER, 3)
	var ours: Array[FxText] = _over(main, rogue.id, "Lockpicker: Adept")
	assert_eq(ours.size(), 1, "the words")
	if ours.is_empty():
		return
	var frames: int = 0
	var crossed: int = 0
	while main.world.fx.has(done) and frames < 200:
		crossed += int(done.rect().intersects(ours[0].rect()))
		_frame(main, 0)
		frames += 1
	assert_gt(frames, 60, "both showed")
	assert_eq(crossed, 0, "never on one another")


func test_r4_the_words_wait_for_a_grand_finds() -> void:
	_frame_parts = [&"effects", &"hud"]
	var main: Main = _main(ROOM_LARGE)
	var rogue: Hero = _hero(main, &"rogue")
	for i: int in 3:
		_frame(main)
	var done := SimEvent.new(
		SimEvent.Kind.QUEST_DONE,
		main.simulation.tick,
		rogue.id,
		Content.quest_ids().find(&"locked_chest"),
		100
	)
	done.grade = QuestDef.Size.GRAND
	main.world.sim_event.emit(done)
	_tell_rank(main, rogue.id, LOCKPICKER, 3)
	var effects: QuestEffects = main.effects.quest_effects
	assert_true(effects.is_find_up(), "setup: the find's words show")
	var early: int = 0
	var frames: int = 0
	while effects.is_find_up() and frames < 400:
		early += _over(main, rogue.id, "Lockpicker: Adept").size()
		_frame(main, 0)
		frames += 1
	assert_eq(early, 0, "not over the find's")
	_frame(main, 0)
	assert_eq(_over(main, rogue.id, "Lockpicker: Adept").size(), 1, "then the rank's")


## Tells the world hero [param id] reached a level just now.
func _tell_level_up(main: Main, id: int) -> void:
	main.world.sim_event.emit(SimEvent.new(SimEvent.Kind.LEVEL_UP, main.simulation.tick, -1, id, 7))


# --- R5 ------------------------------------------------------------------------


func test_r5_it_fits() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE] as Array[Vector2i]:
		for party: Array[StringName] in [CLASSES, NEW_PARTY] as Array[Array]:
			var main: Main = _party_of(party, room)
			for practice: int in [0, AT_FIFTH - 1, AT_FIFTH]:
				for skill: StringName in Content.microskill_ids():
					_bring_to(main, skill, practice)
				for hero: Hero in main.simulation.party.heroes:
					set_level_keeping_health(hero, 1)
					var shown: HeroWindow = _open(main, hero, HeroWindow.Page.HERO)
					for level: int in [1, 60]:
						raise(hero, level)
						for skill: StringName in Content.microskill_ids():
							main.simulation.set_skill(hero.id, skill)
							main.hud.advance(STEP)
							_check_whole(
								main,
								shown,
								(
									"%s, %s at %d, %s at %d"
									% [room, hero.class_id, level, skill, practice]
								)
							)
					shown.close()
			main.free()


## Every part of [param shown]'s skills and abilities is in view and clear of every other.
func _check_whole(main: Main, shown: HeroWindow, what: String) -> void:
	assert_false(shown.scrolls(), "%s: nothing to scroll to" % what)
	_check_fits(main, shown, what)
	var view: Rect2 = shown.scroll.get_global_rect()
	var skills: HeroSkillsTab = shown.skills
	var card: HeroSkillsTab.Card = skills.cards[0]
	var parts: Array[Rect2] = [card.bar.get_global_rect(), _on_layer(card, card.dot())]
	# The slots with the pips and the mark under them.
	parts.append(Rect2(skills.row.get_global_rect()))
	for label: Label in _shown_labels(skills):
		parts.append(_text_rect(label))
	for button: UiButton in shown.hero_page.actions.buttons:
		parts.append(button.get_global_rect())
	for label: Label in [card.rank_label, card.count_label, card.gives_label] as Array[Label]:
		assert_true(label.is_visible_in_tree() and not label.text.is_empty(), "%s: told" % what)
	for a: int in parts.size():
		assert_true(view.encloses(parts[a]), "%s: part %d %s inside" % [what, a, parts[a]])
		for b: int in range(a + 1, parts.size()):
			assert_false(parts[a].intersects(parts[b]), "%s: parts %d and %d" % [what, a, b])
