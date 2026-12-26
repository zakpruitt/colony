extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/055-the-tree-on-the-sheet/spec.md, one per requirement, on the
## starters' four abilities ([HeroAbilitiesTab]) since spec 139: what spec 055 asked of the tree
## (drawn, each node's state, taking a node, the unspent points, the fresh start, paragon, the
## goal, the journal and the defeat note, a crowded frame, tooltips) holds for the columns. R9
## (a path named in the hero's title) went with the paths: test_139's R7 shows the frame's tip
## names none.
##
## Each test builds a World on a seeded simulation with the CombatEffects and the Hud on it, every
## _process turned off, and drives the hero window's Talents tab with mouse moves and clicks pushed
## into the viewport, as the window sends them; the simulation is stepped after each command and
## checked. The window is on the UI layer, laid out for a 1280x720 room; a click on one of its
## controls is pushed at the world point under it ([method UiRoot.ui_to_world]).

const SEED: int = 55
const RICH: int = 1_000_000
## Where the mouse is when it is over nothing of the HUD's.
const AWAY: Vector2 = Vector2(420, 200)
const NOWHERE: Vector2 = Vector2(-1000, -1000)
const CLASSES: Array[StringName] = [&"knight", &"rogue", &"mage", &"cleric"]
## The UI layer's room (spec 058): two hero windows side by side, clear of the frames' line.
const ROOM: Vector2i = Vector2i(1280, 720)
const GUARDIAN_DEPTH: int = 5


func before_each() -> void:
	_sim = Simulation.new(SEED)
	_mouse_rest = AWAY
	_build_hud(true, true)
	_ui.set_room_for_test(ROOM)
	_hud.advance(0.0)


func after_each() -> void:
	super()
	mouse_move(NOWHERE)


# --- Helpers -------------------------------------------------------------------


## The front hero window, or null when none is open.
func _sheet() -> HeroWindow:
	return _hud.hero_windows.front()


func _tab() -> HeroAbilitiesTab:
	return _sheet().abilities


func _points() -> TalentPoints:
	return _sheet().points


## The tooltip [param control] has on the UI layer, or "".
func _tip_text(control: Control) -> String:
	for found: Node in _ui.find_children("*", "", true, false):
		var tip: UiTip = found as UiTip
		if tip != null and not tip.text_for(control).is_empty():
			return tip.text_for(control)
	return ""


## Where to push a mouse event for [param control]: its centre, turned into the world's screen
## pixels when it is on the UI layer.
func _at(control: Control) -> Vector2:
	var centre: Vector2 = control.get_global_rect().get_center()
	return _ui.ui_to_world(centre) if _ui.is_ancestor_of(control) else centre


## The first [param steps] nodes of [param class_id], in [method AbilityTree.nodes] order: its
## later abilities first.
func _walked(class_id: StringName, steps: int) -> Array[StringName]:
	return AbilityTree.nodes(Content.hero_class(class_id)).slice(0, steps)


## Opens [param hero]'s window on its Talents tab as the player would: a click on its frame, then
## on the tab.
func _open_talents(hero: Hero) -> void:
	for frame: HeroFrameView in _hud.frames:
		if frame.hero_id == hero.id:
			_click_at(UiFormat.on_screen(frame).get_center())
	_hud.advance(STEP)
	_click_at(_at(_sheet().tab_buttons[HeroWindow.Page.TALENTS]))
	_hud.advance(STEP)


func _click_and_show(control: Control) -> void:
	_click_at(_at(control))
	_hud.advance(STEP)


func _click_node(node_id: StringName) -> void:
	var node: AbilityNode = _tab().node(node_id)
	assert_not_null(node, "%s is on the tab" % node_id)
	if node != null:
		_click_and_show(node)


## Learns [param node_id] as the player does: a click on its node, then on Learn.
func _learn(node_id: StringName) -> void:
	_click_node(node_id)
	_click_and_show(_points().choose_button)
	_frame()
	_hud.advance(AbilityNode.BOUGHT_SECONDS)  # the points line rolls to its new number


func _state(node_id: StringName) -> AbilityNode.State:
	return _tab().node(node_id).state()


func _state_name(state: AbilityNode.State) -> String:
	return AbilityNode.State.keys()[state]


func _journal_has(sentence: String) -> bool:
	for line: String in _hud.journal.lines():
		if line.ends_with(sentence):
			return true
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_the_tree_is_drawn() -> void:
	for class_id: StringName in CLASSES:
		var hero: Hero = hero_of(_sim.party, class_id)
		var def: HeroClassDef = hero.def()
		_open_talents(hero)
		var tab: HeroAbilitiesTab = _tab()
		var heads: Array[AbilityNode] = tab.heads()
		assert_eq(heads.size(), 4, "%s: four columns" % class_id)
		for i: int in range(1, heads.size()):
			assert_eq(heads[i - 1].position.y, heads[i].position.y, "%s: side by side" % class_id)
			assert_lt(heads[i - 1].position.x, heads[i].position.x, "%s: in order" % class_id)
		# Joined by lines: each augment to the augment it needs.
		var joined: Dictionary[String, bool] = {}
		for join: Array in tab.joins():
			var parts: Array = join[2]
			for part: Rect2 in parts:
				assert_true(part.has_area(), "%s: a line has length" % class_id)
			var a: AbilityNode = join[0]
			var b: AbilityNode = join[1]
			joined["%s>%s" % [a.node_id, b.node_id]] = true
		var needing: int = 0
		for ability_id: StringName in def.abilities:
			for augment: AugmentDef in Content.ability(ability_id).augments:
				var node: StringName = AbilityTree.node_of(ability_id, augment.id)
				assert_not_null(tab.node(node), "%s: %s drawn" % [class_id, node])
				if augment.needs != &"":
					needing += 1
					var key: String = (
						"%s>%s" % [AbilityTree.node_of(ability_id, augment.needs), node]
					)
					assert_true(joined.has(key), "%s: %s joined" % [class_id, key])
		assert_gt(needing, 0, "%s: some augment needs another" % class_id)
		_sheet().close()
		_hud.advance(STEP)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_node_shows_its_state() -> void:
	for class_id: StringName in [&"knight", &"mage"]:
		var hero: Hero = hero_of(_sim.party, class_id)
		var later: Array[StringName] = hero.def().abilities.slice(1)
		_open_talents(hero)
		for ability_id: StringName in later:
			set_level_keeping_health(hero, 10)  # nine points: one spent
			hero.set_talents([ability_id] as Array[StringName])
			_hud.advance(STEP)
			var on: String = "%s with %s" % [class_id, ability_id]
			var taken: AbilityNode = _tab().node(ability_id)
			assert_eq(taken.state(), AbilityNode.State.TAKEN, "%s: taken" % on)
			assert_eq(taken.frame_colour(), taken.fill_colour(), "%s: framed in its colour" % on)
			for other: StringName in later:
				if other != ability_id:
					var open: AbilityNode = _tab().node(other)
					assert_eq(open.state(), AbilityNode.State.OPEN, "%s: never closed" % on)
		_sheet().close()
		_hud.advance(STEP)


# --- R4 ------------------------------------------------------------------------


func test_r4_taking_a_node() -> void:
	var knight: Hero = hero_of(_sim.party, &"knight")
	set_level_keeping_health(knight, 4)  # three points
	_open_talents(knight)
	# A click on a node that can be taken asks, and Learn takes it.
	_click_node(&"whirl_of_coals")
	assert_eq(_tab().asking(), TalentPoints.Ask.LEARN, "asked")
	_frame()
	assert_eq(knight.talents(), [] as Array[StringName], "asking takes nothing")
	_click_and_show(_points().choose_button)
	_frame()
	assert_eq(knight.talents(), [&"whirl_of_coals"] as Array[StringName], "taken by a click")
	_learn(&"cinder_cleave.wide_arc")
	_learn(&"whirl_of_coals.second_wind")
	var taken: Array[StringName] = [
		&"whirl_of_coals", &"cinder_cleave.wide_arc", &"whirl_of_coals.second_wind"
	]
	assert_eq(knight.talents(), taken, "click by click, of two columns")
	# A click on a node that cannot be taken takes nothing.
	set_level_keeping_health(knight, 5)
	_hud.advance(STEP)
	_click_node(&"skyfall.crater")
	assert_eq(_tab().asking(), TalentPoints.Ask.NOTHING, "closed: no question")
	_frame()
	assert_eq(knight.talents(), taken, "not reachable: nothing")
	# While the page is hidden its handlers do nothing, whatever reaches them.
	_sim.party.gold = RICH
	_click_and_show(_sheet().tab_buttons[HeroWindow.Page.HERO])
	_tab().press_node(&"skyfall")
	_tab().press_reset()
	_tab().confirm()
	_frame()
	assert_eq(knight.talents(), taken, "a hidden page takes nothing")
	assert_eq(_tab().asking(), TalentPoints.Ask.NOTHING, "and asks nothing")
	assert_eq(_sim.party.gold, RICH, "and resets nothing")


# --- R5 ------------------------------------------------------------------------


func test_r5_unspent_points_are_shown() -> void:
	var knight: Hero = hero_of(_sim.party, &"knight")
	set_level_keeping_health(knight, 3)
	_open_talents(knight)
	var sheet: HeroWindow = _sheet()
	var tab: Rect2 = sheet.tab_buttons[HeroWindow.Page.TALENTS].get_global_rect()
	assert_true(sheet.talents_tag.is_visible_in_tree(), "on the tab's name")
	assert_eq(sheet.talents_tag.count, 2, "two")
	assert_true(sheet.talents_tag.get_global_rect().intersects(tab), "pinned to the tab")
	_learn(&"skyfall")
	assert_eq(sheet.talents_tag.count, 1, "the tab says one")
	_learn(&"skyfall.crater")
	assert_false(sheet.talents_tag.is_visible_in_tree(), "no mark")
	assert_eq(_points().points_label.text, "Next point at level 4", "level 3")
	set_level_keeping_health(knight, 4)
	_hud.advance(STEP)
	assert_eq(_points().points_label.text, "1 point to spend", "level 4 brings one")


# --- R6 ------------------------------------------------------------------------


func test_r6_a_fresh_start() -> void:
	var knight: Hero = hero_of(_sim.party, &"knight")
	set_level_keeping_health(knight, 8)
	_sim.party.gold = 0
	_open_talents(knight)
	var points: TalentPoints = _points()
	var reset: UiButton = points.reset_button
	assert_eq(reset.text, "Reset 800", "the price: 100 gold a level")
	assert_true(reset.disabled, "nothing to reset: greyed")
	assert_eq(points.reset_reason_label.text, "Nothing to reset", "with the reason")
	knight.set_talents(_walked(&"knight", 3))
	_hud.advance(STEP)
	assert_true(reset.disabled, "too poor: greyed")
	assert_eq(points.reset_reason_label.text, "Not enough gold", "with the reason")
	_sim.party.gold = RICH
	_hud.advance(STEP)
	assert_false(reset.disabled, "usable")
	assert_eq(points.reset_reason_label.text, "", "no reason")
	assert_true(
		points.reset_reason_label.get_global_rect().end.x <= reset.get_global_rect().position.x
	)
	# It asks first.
	_click_and_show(reset)
	assert_eq(_tab().asking(), TalentPoints.Ask.RESET, "it asks")
	assert_eq(points.ask_label.text, "Reset the Knight's tree for 800 gold?", "the question")
	_frame()
	assert_eq(knight.talents(), _walked(&"knight", 3), "asking resets nothing")
	_click_and_show(points.not_yet_button)
	_frame()
	assert_eq(knight.talents(), _walked(&"knight", 3), "Not yet resets nothing")
	_click_and_show(reset)
	assert_eq(points.choose_button.text, "Reset", "the answer says what it does")
	_click_and_show(points.choose_button)
	_frame()
	assert_eq(knight.talents(), [] as Array[StringName], "reset")
	assert_eq(_sim.party.gold, RICH - 800, "for its price")
	assert_eq(points.reset_reason_label.text, "Nothing to reset", "nothing left")
	# A question never outlives what it asked: another tab, the window closed, a new price.
	var gold: int = _sim.party.gold
	knight.set_talents(_walked(&"knight", 3))
	_hud.advance(STEP)
	_click_and_show(reset)
	assert_eq(_tab().asking(), TalentPoints.Ask.RESET, "asked again")
	_click_and_show(_sheet().tab_buttons[HeroWindow.Page.HERO])
	assert_eq(_tab().asking(), TalentPoints.Ask.NOTHING, "another tab: the question goes")
	_click_and_show(_sheet().tab_buttons[HeroWindow.Page.TALENTS])
	assert_eq(_tab().asking(), TalentPoints.Ask.NOTHING, "and does not come back")
	_click_and_show(reset)
	_hud.hero_windows.window_of(knight.id).close()
	_hud.advance(STEP)
	_open_talents(knight)
	points = _points()
	reset = points.reset_button
	assert_eq(_tab().asking(), TalentPoints.Ask.NOTHING, "the window closed: gone")
	_click_and_show(reset)
	assert_eq(points.ask_label.text, "Reset the Knight's tree for 800 gold?", "asked at 800")
	set_level_keeping_health(knight, 17)
	_hud.advance(STEP)
	assert_eq(_tab().asking(), TalentPoints.Ask.NOTHING, "a new price: the old question goes")
	_tab().confirm()
	_frame()
	assert_eq(knight.talents(), _walked(&"knight", 3), "nothing reset at a price never read")
	assert_eq(_sim.party.gold, gold, "nothing charged")
	assert_eq(reset.text, "Reset 1,700", "the new price shows")
	# In a fight: an open question goes when the fight starts.
	_click_and_show(reset)
	assert_eq(_tab().asking(), TalentPoints.Ask.RESET, "asked before the fight")
	var fighting: Callable = func() -> bool: return _sim.expedition.battle != null
	assert_true(_step_until(fighting), "a fight")
	assert_eq(_tab().asking(), TalentPoints.Ask.NOTHING, "the fight starts: the question goes")
	assert_true(reset.disabled, "in a fight: greyed")
	assert_eq(points.reset_reason_label.text, "In a fight", "with the reason")


# --- R7 ------------------------------------------------------------------------


func test_r7_paragon() -> void:
	var knight: Hero = hero_of(_sim.party, &"knight")
	set_level_keeping_health(knight, 33)
	_open_talents(knight)
	assert_eq(_points().paragon_cells.size(), 3, "a medallion a stat")
	for cell: ParagonCell in _points().paragon_cells:
		# Spec 064 R9: a medallion each, ready with a point, where spec 055 had a +1 button.
		assert_eq(cell.medallion.state(), UiIcon.State.READY, "lit with a point")


# --- R8 ------------------------------------------------------------------------


func test_r8_the_game_points_at_it() -> void:
	var knight: Hero = hero_of(_sim.party, &"knight")
	var frame: HeroFrameView = _hud.frames[0]
	_hud.advance(STEP)
	assert_false(frame.marker.visible, "no point: no mark")
	# A level-up in play: the mark, the goal and the journal.
	knight.xp = Hero.xp_for_level(2) - 1
	var levelled: Callable = func() -> bool: return knight.level >= 2
	assert_true(_step_until(levelled), "the knight reaches level 2")
	assert_true(frame.marker.visible, "a mark on its frame")
	assert_eq(frame.marker.count, 1, "counting the point")
	assert_true(_journal_has("The Knight has a talent point to spend"), "the journal notes it")
	var sentence: String = "Spend the Knight's talent point"
	var row: int = _hud.goals.lines().find(sentence)
	assert_gte(row, 0, "a goal: %s" % [_hud.goals.lines()])
	if row >= 0:
		_click_and_show(_hud.goals_view.rows[row])
		assert_true(_hud.hero_windows.is_open(knight.id), "the goal opens the knight's window")
		assert_eq(_sheet().hero_id, knight.id, "in front")
		assert_eq(_sheet().pages.chosen(), HeroWindow.Page.TALENTS, "on its Talents tab")
	# An ability learned.
	set_level_keeping_health(knight, 8)
	knight.set_talents([] as Array[StringName])
	_hud.advance(STEP)
	_learn(&"whirl_of_coals")
	assert_true(_journal_has("The Knight learns Whirl of Coals"), "the journal notes it")
	var augment: AugmentDef = Content.ability(&"whirl_of_coals").augments[0]
	_learn(AbilityTree.node_of(&"whirl_of_coals", augment.id))
	var line: String = "The Knight learns %s, for Whirl of Coals" % augment.display_name
	assert_true(_journal_has(line), "and an augment, with the ability it is for")
	set_level_keeping_health(knight, 10)  # points to spend again
	_sheet().close()
	_hud.advance(STEP)
	# The defeat note offers to spend talent points ahead of its other advice.
	_sim.party.gold = RICH
	var fighting: Callable = func() -> bool: return _sim.expedition.battle != null
	assert_true(_step_until(fighting), "a fight")
	for fighter: Combatant in _sim.expedition.battle.heroes:
		fighter.health = 0
	var down: Callable = func() -> bool: return _sim.expedition.state == Expedition.State.REVIVING
	assert_true(_step_until(down), "the party is wiped")
	var offered: Array[String] = _hud.defeat_note.suggestions()
	assert_gt(offered.size(), 1, "advice: %s" % [offered])
	if offered.is_empty():
		return
	assert_eq(offered[0], "Spend talent points", "first: %s" % [offered])
	assert_has(offered, "Buy an upgrade", "then the rest")
	_hud.defeat_note.press(0)
	_hud.advance(STEP)
	assert_true(_hud.hero_windows.is_open(), "it opens a hero window")
	assert_eq(_sheet().hero_id, knight.id, "of a hero with a point")
	assert_eq(_sheet().pages.chosen(), HeroWindow.Page.TALENTS, "on its Talents tab")
	_sheet().close()
	_hud.advance(STEP)
	# At a guardian, with talent points, a paragon point and gold: three things would help, and
	# all three show.
	var standing: Callable = func() -> bool:
		return _sim.expedition.state != Expedition.State.REVIVING
	assert_true(_step_until(standing), "the party stands")
	set_level_keeping_health(knight, 31)
	_sim.party.gold = RICH
	before_guardian(_sim, GUARDIAN_DEPTH, 0.0, true, true)
	assert_true(_step_until(fighting), "the guardian fight")
	assert_ne(_sim.expedition.chambers.guardian_of(GUARDIAN_DEPTH), &"", "a guardian")
	for fighter: Combatant in _sim.expedition.battle.heroes:
		fighter.health = 0
	assert_true(_step_until(down), "the party loses to the guardian")
	assert_eq(
		_hud.defeat_note.suggestions(),
		["Spend talent points", "Train Knight", "Buy an upgrade"] as Array[String],
		"all three, in order"
	)


# --- R10 -----------------------------------------------------------------------


func test_r10_true_in_a_crowded_frame() -> void:
	var knight: Hero = hero_of(_sim.party, &"knight")
	_open_talents(knight)
	var told: Array[SimEvent] = []
	_world.sim_event.connect(func(event: SimEvent) -> void: told.append(event))
	# Three level-ups and a command, all in one frame: the simulation steps without the world.
	knight.xp = Hero.xp_for_level(4) - 1
	var ticks: int = 0
	while knight.level < 4 and ticks < LIMIT_TICKS:
		_sim.step()
		ticks += 1
	assert_eq(knight.level, 4, "three levels in one award")
	_sim.training.take_talent(knight.id, &"skyfall")
	_sim.step()
	_world.sync(STEP)
	_hud.advance(STEP)
	var levels: Array[int] = []
	var points: Array[int] = []
	for event: SimEvent in told:
		if event.source_id == knight.id and event.kind == SimEvent.Kind.TALENT_POINT_GAINED:
			points.append(event.amount)
		if event.target_id == knight.id and event.kind == SimEvent.Kind.LEVEL_UP:
			levels.append(event.amount)
	assert_eq(levels, [2, 3, 4] as Array[int], "the frame held three level-ups")
	assert_eq(points.size(), 3, "and three talent points: %s" % [points])
	assert_eq(knight.talents(), [&"skyfall"] as Array[StringName], "and the command")
	# The end state, with no stale mark.
	assert_eq(_points().points_label.text, "2 points to spend", "two left")
	assert_eq(_sheet().talents_tag.count, 2, "the tab's mark says two")
	assert_eq(_state_name(_state(&"skyfall")), "TAKEN", "the node taken")
	assert_eq(_state_name(_state(&"skyfall.crater")), "OPEN", "the next can be taken")
	_sheet().close()
	_hud.advance(STEP)
	assert_has(_hud.goals.lines(), "Spend the Knight's talent points", "the goal: two points")
	assert_eq(_hud.frames[0].marker.count, 2, "the frame: the points")
	# The journal, in the order of the events.
	var lines: Array[String] = _hud.journal.lines()
	var order: Array[String] = []
	for line: String in lines:
		var sentence: String = line.substr(line.find("  ") + 2)
		if sentence.contains("Knight"):
			order.push_front(sentence)
	var expected: Array[String] = [
		"Knight reached level 2",
		"The Knight has a talent point to spend",
		"Knight reached level 3",
		"The Knight has a talent point to spend",
		"Knight reached level 4",
		"The Knight has a talent point to spend",
	]
	var found: Array[String] = []
	for sentence: String in order:
		if sentence in expected:
			found.append(sentence)
	assert_eq(found, expected, "in order")


# --- R11 -----------------------------------------------------------------------


func test_r11_it_fits_and_is_explained() -> void:
	# Every control has a tooltip, one sentence (the UI layer's, spec 058).
	var knight: Hero = hero_of(_sim.party, &"knight")
	set_level_keeping_health(knight, 17)
	_open_talents(knight)
	var points: TalentPoints = _points()
	var tips: Array[Control] = [points.reset_button, points.points_label, points.paragon_label]
	# A node carries a card rather than a sentence (test_127's R5).
	for cell: ParagonCell in points.paragon_cells:
		tips.append(cell.medallion)  # spec 064 R9: the medallion, where spec 055 had a button
	for control: Control in tips:
		var text: String = _tip_text(control)
		assert_ne(text, "", "%s has a tooltip" % control.name)
		assert_true(text.ends_with("."), "%s: one sentence: %s" % [control.name, text])
	knight.set_talents(_walked(&"knight", 3))
	_sim.party.gold = RICH
	_hud.advance(STEP)
	_click_and_show(points.reset_button)
	for control: Control in [points.choose_button, points.not_yet_button]:
		assert_true(control.is_visible_in_tree(), "%s shows" % control.name)
		assert_ne(_tip_text(control), "", "%s has a tooltip" % control.name)
