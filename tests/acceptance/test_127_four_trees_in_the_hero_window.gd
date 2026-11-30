extends "res://tests/acceptance/hero_windows_test_base.gd"
## Acceptance tests for specs/127-four-trees-in-the-hero-window/spec.md, one per requirement.
##
## Each test plays the main scene laid out for a room, with spec 126's made-up class
## ([FourAbilityClass]) standing in the Mage's place, and drives its hero window with clicks and
## mouse motion pushed into the viewport; the simulation is stepped and checked after each.

const CLASS: StringName = FourAbilityClass.CLASS
const FIRST: StringName = FourAbilityClass.FIRST
const SECOND: StringName = FourAbilityClass.SECOND
const THIRD: StringName = FourAbilityClass.THIRD
const FOURTH: StringName = FourAbilityClass.FOURTH
const FOUR: Array[StringName] = FourAbilityClass.FOUR
const PLACE: int = MAGE_PLACE
## Frames played after the game loads, so the next is an ordinary one.
const SEED_FRAMES: int = 5
## Every node of the class: three heads and twenty rows.
const NODES: int = 23


func after_each() -> void:
	FourAbilityClass.take_out()
	super()


func after_all() -> void:
	FourAbilityClass.take_out()
	super()


# --- Helpers -------------------------------------------------------------------


## The main scene for [param room] with a four-ability hero of level [param level] in
## [constant PLACE]; with [param long_names] every ability and augment has a 16-character name.
## [param ability] replaces the made-up ability of its id, when given.
func _four_main(
	level: int,
	room: Vector2i = ROOM_LARGE,
	long_names: bool = false,
	ability: AbilityDef = null,
	one_word: bool = false
) -> Main:
	FourAbilityClass.put(long_names, one_word)
	if ability != null:
		_put_content(Content.Kind.ABILITIES, ability.id, ability)
	var sim := Simulation.new(1)
	var hero: Hero = stand_in(sim.party, CLASS, PLACE)
	raise(hero, level)
	sim.party.artifacts.assign([CLASS])
	var main: Main = _main_of(sim, room)
	for i: int in SEED_FRAMES:
		_frame(main)
	return main


func _four(main: Main) -> Hero:
	return main.simulation.party.heroes[PLACE]


## The four-ability hero's window, open on its Talents tab with a click on its frame and its tab.
func _open_four(main: Main) -> HeroWindow:
	var shown: HeroWindow = _open(main, _four(main), HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	return shown


func _tab(main: Main) -> HeroAbilitiesTab:
	return _open_four(main).abilities


static func _node(ability_id: StringName, augment_id: StringName) -> StringName:
	return FourAbilityClass.node(ability_id, augment_id)


## Every node of the class: the abilities after the first, then each ability's augments.
func _all_nodes(main: Main) -> Array[StringName]:
	return AbilityTree.nodes(_four(main).def())


## Raises the hero to [param level] and plays a frame.
func _raise_to(main: Main, level: int) -> void:
	raise(_four(main), level)
	_frame(main)


## Takes [param node] through the simulation's command, and plays a frame.
func _take_node(main: Main, node: StringName) -> void:
	main.simulation.take_talent(_four(main).id, node)
	_frame(main)


## Every event the world reports while [param play] runs.
func _heard(main: Main, play: Callable) -> Array[SimEvent]:
	var heard: Array[SimEvent] = []
	var listen: Callable = func(event: SimEvent) -> void: heard.append(event)
	main.world.sim_event.connect(listen)
	play.call()
	main.world.sim_event.disconnect(listen)
	return heard


## [param rect], a rectangle in [param tab]'s own pixels, on the UI layer.
func _global(tab: Control, rect: Rect2) -> Rect2:
	return Rect2(tab.get_global_transform() * rect.position, rect.size)


# --- R1 ------------------------------------------------------------------------


func test_r1_four_columns_with_their_heads() -> void:
	var main: Main = _four_main(1)
	var shown: HeroWindow = _open_four(main)
	var tab: HeroAbilitiesTab = shown.abilities
	assert_not_null(tab, "the four-ability hero's Talents tab is the abilities tab")
	if tab == null:
		return
	assert_null(shown.talents, "with no paths tab")
	assert_true(tab.is_visible_in_tree(), "it shows")
	var heads: Array[AbilityNode] = tab.heads()
	assert_eq(heads.size(), 4, "four heads")
	var columns: Array[Rect2] = tab.columns()
	assert_eq(columns.size(), 4, "four columns")
	var colour: StringName = TallyWindow.CLASS_BARS[&"mage"][0]
	for i: int in heads.size():
		var head: AbilityNode = heads[i]
		var ability: AbilityDef = Content.ability(FOUR[i])
		assert_eq(head.node_id, FOUR[i], "head %d: the class's order" % i)
		assert_true(head.head, "head %d: a head" % i)
		assert_true(
			_global(tab, columns[i]).encloses(head.get_global_rect()),
			"head %d at the head of its column" % i
		)
		if i > 0:
			var before: Rect2 = heads[i - 1].get_global_rect()
			assert_gt(
				head.get_global_rect().position.x, before.end.x, "%d: right of %d" % [i, i - 1]
			)
			assert_eq(head.get_global_rect().position.y, before.position.y, "%d: side by side" % i)
			assert_gt(columns[i].position.x, columns[i - 1].end.x, "column %d beside" % i)
		assert_eq(head.name_label.text.replace("\n", " "), ability.display_name, "its name")
		# No picture for a made-up ability: a plain frame with the class's colour.
		assert_eq(head.picture.texture, UiIcon.picture(FOUR[i]), "%d: UiIcon's picture" % i)
		assert_null(head.picture.texture, "%d: the made-up ability has none" % i)
		assert_eq(head.fill_colour(), colour, "%d: the frame holds the class's colour" % i)
		var line: String = "Known" if i == 0 else "Learn: 1 point"
		assert_eq(head.status_label.text, line, "%d: '%s'" % [i, line])
		assert_gt(
			head.status_label.get_global_rect().position.y,
			head.name_label.get_global_rect().position.y,
			"%d: the line under the name" % i
		)
	# A taken ability is known.
	_raise_to(main, 2)
	_take_node(main, THIRD)
	main.hud.advance(STEP)
	assert_eq(_four(main).talents(), [THIRD] as Array[StringName], "the third ability taken")
	assert_eq(tab.node(THIRD).status_label.text, "Known", "taken: Known")
	assert_eq(tab.node(SECOND).status_label.text, "Learn: 1 point", "the second still to learn")


# --- R2 ------------------------------------------------------------------------


func test_r2_augments_stand_under_what_they_need() -> void:
	# The second ability's augments listed out of order: e (needs d), a, c, b (needs a), d (needs c).
	var shuffled: AbilityDef = FourAbilityClass.made_ability(SECOND)
	var by_id: Dictionary[StringName, AugmentDef] = {}
	for each: AugmentDef in shuffled.augments:
		by_id[each.id] = each
	var order: Array[AugmentDef] = [by_id[&"e"], by_id[&"a"], by_id[&"c"], by_id[&"b"], by_id[&"d"]]
	shuffled.augments = order
	assert_eq(shuffled.validate(), PackedStringArray(), "the shuffled ability is sound")
	var main: Main = _four_main(1, ROOM_LARGE, false, shuffled)
	var tab: HeroAbilitiesTab = _tab(main)
	var expected: Array[StringName] = [&"a", &"b", &"c", &"d", &"e"]
	var joined: Dictionary[String, Array] = {}
	for join: Array in tab.joins():
		joined["%s>%s" % [(join[0] as AbilityNode).node_id, (join[1] as AbilityNode).node_id]] = join
	for ability_id: StringName in FOUR:
		var rows: Array[AbilityNode] = tab.rows(ability_id)
		var ids: Array[StringName] = []
		for row: AbilityNode in rows:
			ids.append(row.node_id)
			assert_false(row.head, "%s: a row" % row.node_id)
			assert_eq(
				row.name_label.text.replace("\n", " "),
				String(row.node_id).get_slice(".", 1).capitalize(),
				"%s: its name" % row.node_id
			)
		var wanted: Array[StringName] = []
		for augment_id: StringName in expected:
			wanted.append(_node(ability_id, augment_id))
		assert_eq(ids, wanted, "%s: each dependant under what it needs, else in order" % ability_id)
		var head: Rect2 = tab.node(ability_id).get_global_rect()
		assert_gt(rows[0].get_global_rect().position.y, head.end.y - 0.5, "under the head")
		for i: int in range(1, rows.size()):
			var above: Rect2 = rows[i - 1].get_global_rect()
			assert_gte(rows[i].get_global_rect().position.y, above.end.y, "top to bottom")
		for dependant_id: StringName in FourAbilityClass.NEEDS:
			var needed: AbilityNode = tab.node(
				_node(ability_id, FourAbilityClass.NEEDS[dependant_id])
			)
			var dependant: AbilityNode = tab.node(_node(ability_id, dependant_id))
			var named: String = "%s>%s" % [needed.node_id, dependant.node_id]
			assert_eq(rows.find(dependant), rows.find(needed) + 1, "%s: directly under" % named)
			var from: Rect2 = needed.get_global_rect()
			var to: Rect2 = dependant.get_global_rect()
			assert_gt(to.position.x, from.position.x, "%s: further right" % named)
			assert_true(joined.has(named), "%s: joined" % named)
			if not joined.has(named):
				continue
			# The line runs from under the needed row's mark into the dependant's mark.
			var parts: Array = joined[named][2]
			var first: Rect2 = parts[0]
			var last: Rect2 = parts[parts.size() - 1]
			var down: Rect2 = _global(tab, first)
			var across: Rect2 = _global(tab, last)
			var from_mark: Rect2 = _global(needed, needed.mark_rect())
			var to_mark: Rect2 = _global(dependant, dependant.mark_rect())
			assert_eq(down.position.y, from_mark.end.y, "%s: from the needed mark's foot" % named)
			assert_true(
				down.position.x >= from_mark.position.x and down.position.x < from_mark.end.x,
				"%s: under the needed mark" % named
			)
			assert_eq(across.end.x, to_mark.position.x, "%s: into the dependant's mark" % named)
			assert_true(
				across.position.y >= to_mark.position.y and across.position.y < to_mark.end.y,
				"%s: at the dependant mark's height" % named
			)
		# The roots stand at the column's edge, one step left of what needs them.
		assert_eq(
			tab.node(_node(ability_id, &"a")).get_global_rect().position.x,
			tab.node(_node(ability_id, &"c")).get_global_rect().position.x,
			"%s: a and c at the same step" % ability_id
		)
	assert_eq(tab.joins().size(), 3 * FOUR.size(), "three joins a column, no more")


# --- R3 ------------------------------------------------------------------------


func test_r3_each_node_shows_its_state() -> void:
	var main: Main = _four_main(1)
	var tab: HeroAbilitiesTab = _tab(main)
	var all: Array[StringName] = _all_nodes(main)
	assert_eq(all.size(), NODES, "three heads and twenty rows")
	var opened: Array[StringName] = [SECOND, THIRD, FOURTH, _node(FIRST, &"a"), _node(FIRST, &"c")]
	# Level 1: no point, so nothing pulses; the open nodes have a bright frame.
	for id: StringName in all:
		var shown: AbilityNode = tab.node(id)
		assert_not_null(shown, "%s shown" % id)
		if shown == null:
			continue
		shown.advance(AbilityNode.PULSE_SECONDS * 0.75)
		assert_false(shown.is_pulsing(), "level 1: %s does not pulse" % id)
		if opened.has(id):
			assert_eq(shown.state(), AbilityNode.State.OPEN_NO_POINT, "%s: open, no point" % id)
			assert_eq(shown.frame_colour(), &"yellow", "%s: a bright frame, still" % id)
			assert_false(shown.has_lock() or shown.has_tick(), "%s: no tick, no lock" % id)
		else:
			assert_eq(shown.state(), AbilityNode.State.CLOSED, "%s: closed" % id)
			assert_true(shown.has_lock(), "%s: a lock" % id)
	# Level 2: a point; the open nodes pulse.
	_raise_to(main, 2)
	main.hud.advance(STEP)
	for id: StringName in all:
		var shown: AbilityNode = tab.node(id)
		if opened.has(id):
			assert_eq(shown.state(), AbilityNode.State.OPEN, "level 2: %s open" % id)
			assert_true(shown.is_pulsing(), "level 2: %s pulses" % id)
			var first: StringName = shown.frame_colour()
			shown.advance(AbilityNode.PULSE_SECONDS / 2.0)
			assert_ne(shown.frame_colour(), first, "%s: its frame steps" % id)
		else:
			assert_eq(shown.state(), AbilityNode.State.CLOSED, "level 2: %s closed" % id)
			assert_false(shown.is_pulsing(), "%s does not pulse" % id)
	for ability_id: StringName in [SECOND, THIRD, FOURTH]:
		for augment_id: StringName in FourAbilityClass.AUGMENTS:
			var id: StringName = _node(ability_id, augment_id)
			assert_eq(tab.node(id).state(), AbilityNode.State.CLOSED, "%s: ability unknown" % id)
	for augment_id: StringName in [&"b", &"d", &"e"]:
		var id: StringName = _node(FIRST, augment_id)
		assert_eq(tab.node(id).state(), AbilityNode.State.CLOSED, "%s: its need untaken" % id)
	# The first ability's head is known from the start, and is no node.
	assert_false(all.has(FIRST), "the first ability is no node")
	assert_eq(tab.node(FIRST).state(), AbilityNode.State.TAKEN, "the first head shows known")
	# After taking: taken, with a tick, and its dependant open.
	_take_node(main, _node(FIRST, &"a"))
	main.hud.advance(STEP)
	var taken: AbilityNode = tab.node(_node(FIRST, &"a"))
	assert_eq(taken.state(), AbilityNode.State.TAKEN, "taken")
	assert_true(taken.has_tick(), "with a tick")
	assert_false(taken.is_pulsing(), "not pulsing")
	var dependant: AbilityNode = tab.node(_node(FIRST, &"b"))
	assert_eq(dependant.state(), AbilityNode.State.OPEN_NO_POINT, "its dependant open, no point")
	_raise_to(main, 3)
	main.hud.advance(STEP)
	assert_eq(dependant.state(), AbilityNode.State.OPEN, "and with a point, open")
	assert_true(dependant.is_pulsing(), "pulsing")
	# Taking an ability opens its first augments.
	_take_node(main, SECOND)
	main.hud.advance(STEP)
	assert_eq(tab.node(SECOND).state(), AbilityNode.State.TAKEN, "the ability taken")
	assert_eq(
		tab.node(_node(SECOND, &"a")).state(),
		AbilityNode.State.OPEN_NO_POINT,
		"its first augment open"
	)
	assert_eq(
		tab.node(_node(SECOND, &"b")).state(), AbilityNode.State.CLOSED, "one with a need, closed"
	)


# --- R4 ------------------------------------------------------------------------


func test_r4_two_clicks_take_a_node() -> void:
	var main: Main = _four_main(2)
	var shown: HeroWindow = _open_four(main)
	var tab: HeroAbilitiesTab = shown.abilities
	var hero: Hero = _four(main)
	var points: TalentPoints = tab.points
	var open_id: StringName = _node(FIRST, &"a")
	# A click on a closed node asks nothing.
	_click(main, tab.node(_node(SECOND, &"a")))
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "closed: no question")
	assert_false(points.ask_label.is_visible_in_tree(), "no question shows")
	# A click on an open node asks.
	_click(main, tab.node(open_id))
	assert_eq(tab.asking(), TalentPoints.Ask.LEARN, "open: asked")
	assert_true(points.ask_label.is_visible_in_tree(), "the question shows")
	assert_eq(points.ask_label.text, "Learn A?", "naming the node")
	assert_eq(points.choose_button.text, "Learn", "answered Learn")
	assert_eq(points.not_yet_button.text, "Not yet", "or Not yet")
	assert_true(points.choose_button.is_visible_in_tree(), "Learn shows")
	assert_true(points.not_yet_button.is_visible_in_tree(), "Not yet shows")
	assert_false(points.points_label.is_visible_in_tree(), "in the points' place")
	assert_eq(hero.talents(), [] as Array[StringName], "nothing taken yet")
	# Learn sends the command: the node is taken at the next step.
	_click(main, points.choose_button)
	var heard: Array[SimEvent] = _heard(main, func() -> void: _frame(main))
	var taken: Array[SimEvent] = heard.filter(
		func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.TALENT_TAKEN
	)
	assert_eq(taken.size(), 1, "TALENT_TAKEN")
	if taken.size() == 1:
		assert_eq(taken[0].source_id, hero.id, "by the hero")
		assert_eq(taken[0].ability_id, open_id, "with that node")
	main.hud.advance(STEP)
	assert_eq(hero.talents(), [open_id] as Array[StringName], "taken")
	assert_eq(tab.node(open_id).state(), AbilityNode.State.TAKEN, "shown taken")
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "the question gone")
	# No point left: a click on an open node asks nothing; nor does one on a taken node.
	_click(main, tab.node(_node(FIRST, &"b")))
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "no point: no question")
	_raise_to(main, 3)
	main.hud.advance(STEP)
	_click(main, tab.node(open_id))
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "taken: no question")
	_click(main, tab.node(FIRST))
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "the first ability: no question")
	# Not yet takes nothing.
	_click(main, tab.node(THIRD))
	assert_eq(tab.asking(), TalentPoints.Ask.LEARN, "asked again")
	assert_eq(points.ask_label.text, "Learn Test Ward?", "naming the ability")
	_click(main, points.not_yet_button)
	heard = _heard(main, func() -> void: _frame(main, 3))
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "Not yet: the question gone")
	assert_eq(_of_kind(heard, SimEvent.Kind.TALENT_TAKEN).size(), 0, "Not yet: nothing sent")
	assert_eq(hero.talents(), [open_id] as Array[StringName], "nothing more taken")
	assert_eq(hero.talent_points(), 1, "the point kept")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_card_says_what_a_node_is_and_needs() -> void:
	var main: Main = _four_main(2)
	var tab: HeroAbilitiesTab = _tab(main)
	var tip: UiTip = main.ui.tip
	# Pointing at an open node shows its card.
	var open_node: AbilityNode = tab.node(_node(FIRST, &"a"))
	mouse_move(main.ui.ui_to_world(open_node.get_global_rect().get_center()))
	tip.advance(UiTip.DELAY + 0.1)
	assert_true(tip.card_shown(), "a card shows")
	assert_eq(tip.card_title.text, "A", "its name")
	assert_eq(tip.card_body.text, "Hits once more.", "its description")
	assert_eq(tip.card_stand.text, "Click to learn", "it can be learned")
	mouse_move(Vector2(-1000, -1000))
	tip.advance(0.1)
	# An ability not yet known, open.
	var head: UiTip.Card = tip.card_for(tab.node(SECOND))
	assert_eq(head.title, "Test Bolt", "the ability's name")
	assert_eq(head.body, "Hits the nearest enemy.", "its description")
	assert_false(head.stand.contains("Needs"), "it needs nothing")
	# Closed by its ability.
	var by_ability: UiTip.Card = tip.card_for(tab.node(_node(SECOND, &"a")))
	assert_eq(by_ability.title, "A", "its name")
	assert_eq(by_ability.body, "Hits once more.", "its description")
	assert_eq(by_ability.stand, "Needs Test Bolt", "what it needs: its ability")
	# Closed by an augment.
	var by_augment: UiTip.Card = tip.card_for(tab.node(_node(FIRST, &"b")))
	assert_eq(by_augment.title, "B", "its name")
	assert_eq(by_augment.body, "Hits once more.", "its description")
	assert_eq(by_augment.stand, "Needs A", "what it needs: an augment")
	# Closed by both: each named.
	var both: UiTip.Card = tip.card_for(tab.node(_node(THIRD, &"d")))
	assert_true(both.stand.contains("Needs Test Ward"), "its ability: %s" % both.stand)
	assert_true(both.stand.contains("Needs C"), "and its augment: %s" % both.stand)


# --- R6 ------------------------------------------------------------------------


func test_r6_points_reset_and_paragon() -> void:
	var main: Main = _four_main(3)
	var shown: HeroWindow = _open_four(main)
	var tab: HeroAbilitiesTab = shown.abilities
	var points: TalentPoints = tab.points
	var hero: Hero = _four(main)
	# A class part way over: a talent tree under its id lists its abilities in its first path,
	# so a path would name the hero once it holds one of them.
	var tree: TalentTreeDef = _tree(&"knight").duplicate() as TalentTreeDef
	tree.class_id = CLASS
	var path: SkillPathDef = tree.paths[0].duplicate() as SkillPathDef
	path.nodes = [SECOND, THIRD, FOURTH, _node(FIRST, &"a"), _node(FIRST, &"c")]
	tree.paths = [path, tree.paths[1], tree.paths[2]] as Array[SkillPathDef]
	_put_content(Content.Kind.TALENTS, CLASS, tree)
	assert_eq(shown.line(&"class"), "Test Four", "the title names the class alone")
	assert_eq(points.points_label.text, "2 points to spend", "level 3: two")
	assert_eq(points.reset_reason_label.text, "Nothing to reset", "nothing to reset")
	assert_true(points.reset_button.disabled, "the reset cannot be used")
	_take_node(main, SECOND)
	main.hud.advance(STEP)
	assert_eq(points.points_label.text, "1 point to spend", "counts down")
	_take_node(main, _node(FIRST, &"a"))
	main.hud.advance(STEP)
	assert_eq(points.points_label.text, "Next point at level 4", "then the next")
	assert_eq(shown.line(&"class"), "Test Four", "still no path name")
	# The reset: its price on the button, asked, then paid.
	var price: int = Simulation.reset_price(hero)
	main.simulation.party.gold = RICH
	main.hud.advance(STEP)
	assert_true(points.reset_button.text.ends_with(UiFormat.group_thousands(price)), "the price")
	assert_false(points.reset_button.disabled, "it can be used")
	assert_eq(points.reset_reason_label.text, "", "no reason")
	_click(main, points.reset_button)
	assert_eq(tab.asking(), TalentPoints.Ask.RESET, "asked")
	assert_eq(
		points.ask_label.text,
		"Reset the Test Four's tree for %s gold?" % UiFormat.group_thousands(price),
		"at its price"
	)
	assert_eq(points.choose_button.text, "Reset", "answered Reset")
	_click(main, points.choose_button)
	_frame(main)
	main.hud.advance(STEP)
	assert_eq(hero.talents(), [] as Array[StringName], "every node back")
	assert_eq(main.simulation.party.gold, RICH - price, "for its price")
	assert_eq(points.points_label.text, "2 points to spend", "the points back")
	assert_eq(tab.node(SECOND).state(), AbilityNode.State.OPEN, "shown open again")
	# With every node taken at level 25, a paragon cell takes a point.
	assert_false(points.paragon_label.is_visible_in_tree(), "no paragon yet")
	_raise_to(main, 25)
	hero.set_talents(_all_nodes(main))
	main.hud.advance(STEP)
	assert_eq(points.points_label.text, "All 23 learned", "all learned")
	assert_true(points.paragon_label.is_visible_in_tree(), "the paragon line shows")
	assert_eq(points.paragon_label.text, "1 paragon point", "one paragon point")
	var columns_end: float = _global(tab, tab.columns()[0]).end.y
	for cell: ParagonCell in points.paragon_cells:
		assert_true(cell.is_visible_in_tree(), "%s: a cell" % cell.id)
		assert_gt(cell.get_global_rect().position.y, columns_end, "%s: under the trees" % cell.id)
	assert_eq(points.paragon_cells.size(), 3, "three cells")
	shown.scroll.scroll_vertical = int(shown.scroll.get_v_scroll_bar().max_value)
	main.hud.advance(STEP)
	_click(main, points.paragon_cells[0].medallion)
	_frame(main)
	main.hud.advance(STEP)
	var stat: TrainingDef.Stat = Content.training(points.paragon_cells[0].id).stat
	assert_eq(hero.paragon_rank(stat), 1, "the cell took the point")
	assert_eq(hero.paragon_points(), 0, "none left")
	assert_eq(points.paragon_label.text, "0 paragon points", "counted down")


# --- R7 ------------------------------------------------------------------------


func test_r7_it_fits_both_rooms() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		for one_word: bool in [false, true]:
			var what: String = "%dx%d%s" % [room.x, room.y, ", one word" if one_word else ""]
			var main: Main = _four_main(2, room, true, null, one_word)
			_check_names_fit(main, what, one_word)
			main.queue_free()
			await _frames()
			FourAbilityClass.take_out()


## Checks that every name of the four-ability hero's tab in [param main] is whole and inside its
## node and column, no node over another, and the window no taller than a path hero's.
func _check_names_fit(main: Main, what: String, one_word: bool) -> void:
	var hero: Hero = _four(main)
	var windows: HeroWindows = main.hud.hero_windows
	windows.open(main.simulation.party.heroes[0].id, HeroWindow.Page.TALENTS)
	var knight: HeroWindow = windows.window_of(main.simulation.party.heroes[0].id)
	windows.open(hero.id, HeroWindow.Page.TALENTS)
	var shown: HeroWindow = windows.window_of(hero.id)
	main.hud.advance(STEP)
	var tab: HeroAbilitiesTab = shown.abilities
	assert_lte(
		tab.base_height(), knight.talents.base_height(), "%s: no taller than a path tab" % what
	)
	assert_lte(shown.body_height(), knight.body_height(), "%s: the window no taller" % what)
	assert_lte(shown.size.y, knight.size.y, "%s: the window no taller" % what)
	knight.close()
	windows.open(hero.id)
	main.hud.advance(STEP)
	var columns: Array[Rect2] = tab.columns()
	for i: int in FOUR.size():
		var column: Rect2 = _global(tab, columns[i])
		var placed: Array[AbilityNode] = [tab.node(FOUR[i])]
		placed.append_array(tab.rows(FOUR[i]))
		for each: AbilityNode in placed:
			var named: String = HeroAbilitiesTab.node_name(each.node_id)
			assert_eq(named.length(), 16, "%s: '%s' of 16 characters" % [what, named])
			var shown_text: String = each.name_label.text.replace("\n", "").replace(" ", "")
			assert_eq(shown_text, named.replace(" ", ""), "%s: '%s' whole" % [what, named])
			var room: Rect2 = each.get_global_rect()
			for label: Label in [each.name_label, each.status_label]:
				if label == null:
					continue
				var inked: Rect2 = _text_rect(label)
				var says: String = "%s: '%s'" % [what, label.text.replace("\n", " / ")]
				assert_lte(inked.end.x, room.end.x, "%s within its node" % says)
				assert_true(column.encloses(inked), "%s in its column" % says)
			assert_true(column.encloses(room), "%s: %s in its column" % [what, each.node_id])
		for a: int in placed.size():
			for b: int in range(a + 1, placed.size()):
				assert_false(
					placed[a].get_global_rect().intersects(placed[b].get_global_rect()),
					"%s: %s clear of %s" % [what, placed[a].node_id, placed[b].node_id]
				)
	if one_word:
		# The words of 16 letters are at a head and at the deepest row, each broken to fit.
		var head: AbilityNode = tab.node(FIRST)
		var deepest: AbilityNode = tab.node(_node(FIRST, &"e"))
		assert_false(HeroAbilitiesTab.node_name(FIRST).contains(" "), "a head's name: one word")
		assert_false(HeroAbilitiesTab.node_name(deepest.node_id).contains(" "), "and the deepest")
		assert_gt(
			deepest.get_global_rect().position.x,
			tab.node(_node(FIRST, &"d")).get_global_rect().position.x,
			"e stands deepest"
		)
		assert_gt(head.name_label.text.count("\n"), 0, "%s: the head's word broken" % what)
		assert_gt(deepest.name_label.text.count("\n"), 0, "%s: the deepest word broken" % what)
	_check_fits(main, shown, what)
