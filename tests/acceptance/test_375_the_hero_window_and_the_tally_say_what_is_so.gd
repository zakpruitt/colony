extends HeroWindowFixture
## Acceptance tests for specs/375-the-hero-window-and-the-tally-say-what-is-so/spec.md, one per
## requirement: the words of the Hero and Talents tabs, of the Tally and of the defeat note.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const TOP_LEVEL: int = 100
const POINTS_BELOW: String = "%d paragon points to spend, below"

# --- Helpers -------------------------------------------------------------------


## The Knight of a new game with gold, raised to [param level] with every talent learned but
## [param short] of them, its Talents tab open in [param room].
func _talents_at(level: int, short: int, room: Vector2i) -> HeroWindow:
	var main: Main = _main(room)
	var knight: Hero = _hero(main, &"knight")
	main.simulation.party.gold = RICH
	set_level(knight, level)
	var nodes: Array[StringName] = AbilityTree.nodes(knight.def())
	knight.set_talents(nodes.slice(0, nodes.size() - short))
	return await _opened(main, knight, HeroWindow.Page.TALENTS)


## The Tally of [param main], open.
func _tally_of(main: Main) -> TallyWindow:
	main.hud.tally.open()
	_frame(main, 0)
	await _frames()
	return main.hud.tally


# --- R1 ------------------------------------------------------------------------


func test_r1_a_skill_grows_by_its_own_use() -> void:
	var main: Main = _main()
	var rogue: Hero = _hero(main, &"rogue")
	set_level(rogue, 2)
	var shown: HeroWindow = await _opened(main, rogue, HeroWindow.Page.HERO)
	var said: Array[String] = []
	for label: Label in _shown_labels(shown):
		said.append(label.text)
	assert_has(said, "Grows each time it is used", "the first rank")
	_check_fits(main, shown, "the Hero tab")


# --- R2 ------------------------------------------------------------------------


func test_r2_points_waiting_below_are_said_above() -> void:
	for room: Vector2i in ROOMS:
		var shown: HeroWindow = await _talents_at(34, 0, room)
		var points: TalentPoints = shown.abilities.points
		var waiting: int = _hero_of(shown).paragon.points()
		assert_gt(waiting, 1, "setup: paragon points wait")
		assert_eq(points.points_label.text, POINTS_BELOW % waiting, "%s: said above" % room)
		assert_eq(
			_colour(points.points_label), UiColours.colour(UiColours.GOLD), "as points to spend"
		)

		_hero_of(shown).set_talents(AbilityTree.nodes(_hero_of(shown).def()).slice(0, 21))
		shown.abilities.refresh(0.0)
		assert_eq(points.points_label.text, "2 points to spend", "talent points come first")


func test_r2_with_none_waiting_the_line_is_as_it_was() -> void:
	var shown: HeroWindow = await _talents_at(24, 0, ROOM_SMALL)
	var points: TalentPoints = shown.abilities.points
	assert_eq(_hero_of(shown).paragon.points(), 0, "setup: none")
	assert_eq(points.points_label.text, "All 23 learned", "all learned")
	assert_eq(_colour(points.points_label), UiColours.colour(UiColours.SOFT), "soft")

	set_level(_hero_of(shown), 25)
	shown.abilities.refresh(0.0)
	assert_eq(points.points_label.text, "1 paragon point to spend, below", "one")


# --- R3 ------------------------------------------------------------------------


func test_r3_reset_says_what_it_costs_and_what_it_keeps() -> void:
	var shown: HeroWindow = await _talents_at(25, 0, ROOM_SMALL)
	var points: TalentPoints = shown.abilities.points
	assert_eq(points.reset_button.text, "Reset: 2,500 gold", "the button")
	shown.abilities.press_reset()
	var asks: String = "Take back the Knight's talents for 2,500 gold? Paragon points stay."
	assert_eq(points.ask_label.text, asks, "the question")


func test_r3_the_longest_question_fits() -> void:
	for room: Vector2i in ROOMS:
		for id: StringName in Content.hero_class_ids():
			var party: Array[StringName] = [&"knight", &"rogue", &"mage", id]
			if CLASSES.has(id):
				party = CLASSES
			var main: Main = _party_of(party, room)
			var hero: Hero = _hero(main, id)
			main.simulation.party.gold = RICH
			set_level(hero, TOP_LEVEL)
			hero.set_talents(AbilityTree.nodes(hero.def()))
			var shown: HeroWindow = await _opened(main, hero, HeroWindow.Page.TALENTS)
			_check_top_row(shown, "%s, %s" % [id, room])
			shown.abilities.press_reset()
			await _frames()
			_check_top_row(shown, "%s asked, %s" % [id, room])


## Everything the top row shows stands in it, and nothing on anything else.
func _check_top_row(shown: HeroWindow, what: String) -> void:
	var row: Control = shown.abilities.points.top_row
	var last: float = 0.0
	var parts: Array[Control] = []
	for child: Node in row.get_children():
		var part: Control = child as Control
		if part.visible and part.get(&"text") != "":
			parts.append(part)
	parts.sort_custom(func(a: Control, b: Control) -> bool: return a.position.x < b.position.x)
	for part: Control in parts:
		assert_gte(part.position.x, last, "%s: %s is clear" % [what, part.get(&"text")])
		last = part.position.x + part.size.x
	assert_lte(last, row.size.x, "%s: inside the row" % what)


# --- R4 ------------------------------------------------------------------------


func test_r4_the_session_page_holds_the_session() -> void:
	var main: Main = _main()
	var tally: TallyWindow = await _tally_of(main)
	for id: StringName in Content.microskill_ids():
		main.simulation.party.skills.train(id, 1000)
	var chest: int = Content.quest_ids().find(&"locked_chest")
	var rogue: Hero = _hero(main, &"rogue")
	tally.tally.observe(SimEvent.new(SimEvent.Kind.QUEST_DONE, 0, rogue.id, chest, 40))
	tally.spans.choose(Tally.Span.SESSION)
	tally.advance(0.0)
	var rows: Array[String] = tally.text.rows()
	assert_has(rows, "Rogue: 1 quest", "the quests each did stay")
	for row: String in rows:
		for id: StringName in Content.microskill_ids():
			assert_false(row.begins_with(Content.microskill(id).display_name), "no rank: %s" % row)


# --- R6 ------------------------------------------------------------------------


func test_r6_the_note_says_which_level_can_win() -> void:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	set_party_level(sim, 6)
	before_guardian(sim, 5, 0.0, true, true)
	var battle: Battle = _into_fight(main)
	assert_not_null(battle, "setup: the Slime King's fight")
	for fighter: Combatant in battle.heroes:
		battle.deal(battle.monsters[0], fighter, 1_000_000, false, Battle.Via.PASSIVE)
	assert_true(_until(main, main.hud.defeat_note.is_shown), "setup: the party falls")
	assert_has(main.hud.defeat_note.lines(), "Heroes are level 6: about level 9 can win")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_empty_words_stand_in_the_middle() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var tally: TallyWindow = await _tally_of(main)
		tally.spans.choose(Tally.Span.SESSION)
		var pages: int = tally.tab_buttons.size()
		for from: int in pages:
			for to: int in pages:
				for page: int in [from, to]:
					tally.measures.choose(page)
					tally.advance(0.0)
					await _frames()
				var label: Label = tally._empty.label
				assert_eq(label.text, TallyText.EMPTY_WORDS[to], "setup: page %d" % to)
				var middle: float = _ink_middle(label)
				var page_middle: float = tally._empty.get_global_rect().get_center().x
				assert_almost_eq(middle, page_middle, 1.0, "%s: %d to %d" % [room, from, to])


## The middle of the words [param label] shows, across, where it is drawn.
func _ink_middle(label: Label) -> float:
	var at: Rect2 = label.get_global_rect()
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		return at.get_center().x
	return at.position.x + WindowText.ink(label) / 2.0


func _hero_of(shown: HeroWindow) -> Hero:
	return shown.abilities.points._hero
