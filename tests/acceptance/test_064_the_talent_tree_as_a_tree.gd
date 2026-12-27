extends TalentTreeFixture
## Acceptance tests for specs/064-the-talent-tree-as-a-tree/spec.md, the checks of it that are not
## about a path's tree, now on the Knight's tab of four abilities (spec 139): the points, taking a
## node, paragon, skills, nothing lost, a crowded frame and fitting both rooms. How a tab of four
## draws its nodes is spec 127's.
##
## Each test runs the main scene with its own processing off, laid out for a chosen room, and drives
## the hero windows with clicks, keys and mouse motion pushed into the viewport as the window sends
## them (on the UI layer, turned into the world's 640x360 points); the simulation is stepped and
## checked after each command. A "tick" is one step of the simulation, one sync of the world and
## one frame of the HUD, so the events it holds are recent.

## Three of the Knight's nodes, each open once the one before is held.
const THREE: Array[StringName] = [&"skyfall", &"skyfall.crater", &"cinder_cleave.wide_arc"]
const ASKS: String = "Take back the Knight's talents for %s gold? Paragon points stay."

# --- Helpers -------------------------------------------------------------------


## How [param hero]'s node [param id] should show on its tab, as [AbilityTree] has it.
static func _state_of(hero: Hero, id: StringName) -> AbilityNode.State:
	var taken: Array[StringName] = hero.talents()
	if id == hero.def().abilities[0] or taken.has(id):
		return AbilityNode.State.TAKEN
	if AbilityTree.open(hero.def(), taken).has(id):
		var spare: bool = hero.talent_points() > 0
		return AbilityNode.State.OPEN if spare else AbilityNode.State.OPEN_NO_POINT
	return AbilityNode.State.CLOSED


## Every node [param tab] shows: each ability's head, then its augments.
static func _shown_nodes(tab: HeroAbilitiesTab) -> Array[AbilityNode]:
	var all: Array[AbilityNode] = []
	for head: AbilityNode in tab.heads():
		all.append(head)
		all.append_array(tab.rows(head.node_id))
	return all


# --- R7 ------------------------------------------------------------------------


func test_r7_points() -> void:
	var main: Main = _game()
	var knight: Hero = _hero(main, &"knight")
	set_level_keeping_health(knight, 3)
	knight.set_talents([] as Array[StringName])
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = shown.abilities
	main.hud.advance(STEP)
	assert_not_null(tab, "the Knight's tab of four")
	if tab == null:
		return
	var points: TalentPoints = tab.points
	assert_eq(points.points_label.text, "2 points to spend", "how many wait")
	assert_eq(
		points.points_label.get_theme_font_size(&"font_size"),
		UiText.SIZE,
		"at the font's one size, in bold gold"
	)
	assert_true(points.points_label.is_visible_in_tree(), "at the top")
	var columns: Rect2 = tab.columns()[0]
	assert_lt(
		points.points_label.get_global_rect().position.y,
		(tab.get_global_transform() * columns.position).y,
		"over the four columns"
	)
	_learn(main, tab, &"skyfall")
	main.hud.advance(STEP)
	assert_eq(points.points_label.text, "1 point to spend", "one")
	_learn(main, tab, &"cinder_cleave.wide_arc")
	main.hud.advance(STEP)
	assert_eq(knight.talents().size(), 2, "both learned")
	assert_eq(points.points_label.text, "Next point at level 4", "when the next comes")
	# The reset, with its price and reasons, asks first.
	main.simulation.party.gold = 0
	main.hud.advance(STEP)
	assert_eq(points.reset_button.text, "Reset: 300 gold", "its price")
	assert_eq(points.reset_reason_label.text, "Not enough gold", "and why not")
	main.simulation.party.gold = RICH
	main.hud.advance(STEP)
	_click(main, points.reset_button)
	assert_eq(tab.asking(), TalentPoints.Ask.RESET, "it asks")
	assert_eq(points.ask_label.text, ASKS % "300", "at its price")
	_click(main, points.not_yet_button)
	_frame(main)
	assert_eq(knight.talents().size(), 2, "nothing reset")


# --- R8 ------------------------------------------------------------------------


func test_r8_taking_a_node_is_a_moment() -> void:
	var main: Main = _game()
	var moment: UiMoment = main.ui.moment
	var knight: Hero = _hero(main, &"knight")
	set_level_keeping_health(knight, 10)
	knight.set_talents([] as Array[StringName])
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = shown.abilities
	main.hud.advance(STEP)
	_clear_banners(main)
	# Learned now: the node bursts and a banner names it.
	_learn(main, tab, &"skyfall")
	assert_eq(knight.talents(), [&"skyfall"] as Array[StringName], "taken")
	assert_true(moment.is_bursting(tab.node(&"skyfall")), "the node bursts")
	assert_eq(_banner(main), "Knight learned Skyfall", "a banner")
	var skyfall: AbilityDef = Content.ability(&"skyfall")
	var line: String = HeroWindows.first_sentence(skyfall.description)
	assert_eq(moment.banner_line.text.replace("\n", " "), line, "with its first sentence")
	assert_eq(moment.banner_picture.texture, UiIcon.picture(&"skyfall"), "with its picture")
	_clear_banners(main)
	# A stale event, heard as the world catches up: the tab shows it, with no burst and no banner.
	var bursts: int = moment.bursts_seen()
	main.simulation.training.take_talent(knight.id, &"skyfall.crater")
	_frame(main, STALE_TICKS)
	main.hud.advance(STEP)
	assert_true(knight.talents().has(&"skyfall.crater"), "taken")
	assert_eq(tab.node(&"skyfall.crater").state(), AbilityNode.State.TAKEN, "the tab shows it")
	assert_eq(moment.bursts_seen(), bursts, "no burst")
	assert_false(moment.is_bursting(tab.node(&"skyfall.crater")), "nothing playing on it")
	assert_eq(_banner(main), "", "no banner")
	# A window closed while its node bursts plays nothing more when it opens again later.
	var rogue: Hero = _hero(main, &"rogue")
	set_level_keeping_health(rogue, 10)
	rogue.set_talents([] as Array[StringName])
	var closed: HeroWindow = _open(main, rogue, HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	var first: StringName = AbilityTree.open(rogue.def(), [] as Array[StringName])[0]
	_learn(main, closed.abilities, first)
	assert_true(moment.is_bursting(closed.abilities.node(first)), "Learn: a burst")
	closed.close()
	main.hud.advance(STEP)
	for i: int in STALE_TICKS:
		main.simulation.step()
	main.hud.hero_windows.open(rogue.id)
	_frame(main, 0, STEP, [&"hud", &"moment"])
	assert_false(moment.is_bursting(closed.abilities.node(first)), "nothing playing later")
	# As the world catches up, what was playing stops.
	_frame(main)  # the world level with the simulation again
	_clear_banners(main)
	var cleric: Hero = _hero(main, &"cleric")
	set_level_keeping_health(cleric, 10)
	cleric.set_talents([] as Array[StringName])
	var caught: HeroWindow = _open(main, cleric, HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	var taken: StringName = AbilityTree.open(cleric.def(), [] as Array[StringName])[0]
	_learn(main, caught.abilities, taken)
	assert_true(moment.is_bursting(caught.abilities.node(taken)), "a burst")
	_frame(main, STALE_TICKS, STEP, [&"hud", &"moment"])
	assert_false(moment.is_bursting(caught.abilities.node(taken)), "the burst stops")


# --- R9 ------------------------------------------------------------------------


func test_r9_paragon() -> void:
	var main: Main = _game()
	var moment: UiMoment = main.ui.moment
	var knight: Hero = _hero(main, &"knight")
	set_level_keeping_health(knight, 23)
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = shown.abilities
	var points: TalentPoints = tab.points
	main.hud.advance(STEP)
	assert_eq(points.paragon_label.text, "Paragon points come after level 24", "before then")
	for cell: ParagonCell in points.paragon_cells:
		assert_false(cell.is_visible_in_tree(), "no medallion before paragon points")
	set_level_keeping_health(knight, 24)
	main.hud.advance(STEP)
	assert_eq(points.paragon_label.text, "0 paragon points", "every talent point earned")
	set_level_keeping_health(knight, PARAGON_LEVEL)
	main.hud.advance(STEP)
	assert_eq(points.paragon_label.text, "3 paragon points", "the points waiting")
	assert_true(points.paragon_label.is_visible_in_tree(), "shown")
	_check_medallions(tab)
	assert_eq(points.paragon_cells[0].total_label.text, "+0% damage and healing", "the total")
	# A click on a medallion spends a point: it bursts and its count goes up.
	var power: ParagonCell = points.paragon_cells[0]
	assert_eq(power.text(), "Power 0 +0%", "no bonus yet")
	await _into_view(main, shown, power)
	_click(main, power.medallion)
	_frame(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.POWER), 1, "a point in Power")
	assert_eq(power.medallion.count_label.text, "1", "its count")
	assert_eq(power.total_label.text, "+3% damage and healing", "its total")
	assert_eq(power.text(), "Power 1 +3%", "its bonus so far")
	assert_true(moment.is_bursting(power.medallion), "it bursts")
	assert_eq(points.paragon_label.text, "2 paragon points", "one fewer")
	# The key, on the front window's Talents tab.
	_press(main, KEY_2)
	_frame(main)
	var toughness: ParagonCell = points.paragon_cells[1]
	assert_eq(knight.paragon.rank(TrainingDef.Stat.TOUGHNESS), 1, "key 2")
	assert_eq(toughness.medallion.count_label.text, "1", "its count")
	assert_true(moment.is_bursting(toughness.medallion), "it bursts")
	assert_eq(toughness.total_label.text, "+3% maximum health")
	# Every tenth rank gets a banner.
	_clear_banners(main)
	set_level_keeping_health(knight, 60)
	for i: int in 8:
		main.simulation.training.spend_paragon(knight.id, TrainingDef.Stat.POWER)
	_frame(main)
	_clear_banners(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.POWER), 9, "nine")
	_click(main, power.medallion)
	_frame(main)
	assert_eq(power.medallion.count_label.text, "10", "ten")
	assert_eq(_banner(main), "Knight: Power 10, +30% damage and healing", "a banner")
	assert_eq(moment.banner_picture.texture, UiIcon.picture(&"power"))
	_clear_banners(main)
	_click(main, power.medallion)
	_frame(main)
	assert_eq(_banner(main), "", "the eleventh: none")
	# A point spent long ago, or heard as the world catches up, flashes nothing.
	main.hud.advance(ParagonCell.FLASH_SECONDS)
	assert_eq(power.flash(), 0.0, "at rest")
	main.simulation.training.spend_paragon(knight.id, TrainingDef.Stat.POWER)
	_frame(main, STALE_TICKS)
	assert_eq(power.flash(), 0.0, "no flash for a point spent long ago")
	for i: int in STALE_TICKS:
		main.simulation.step()
	main.simulation.training.spend_paragon(knight.id, TrainingDef.Stat.POWER)
	_frame(main, 1)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.POWER), 13, "both spent")
	assert_eq(power.flash(), 0.0, "nor for one heard as the world catches up")


# --- R10 -----------------------------------------------------------------------


func test_r10_skills() -> void:
	var main: Main = _game()
	var moment: UiMoment = main.ui.moment
	var rogue: Hero = _hero(main, &"rogue")
	var def: HeroClassDef = rogue.def()
	set_level_keeping_health(rogue, 1)
	var shown: HeroWindow = _open(main, rogue, HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	for card: HeroSkillsTab.Card in shown.skills.cards:
		var slot: UiIcon = shown.skills.slot_of(card.skill.id)
		assert_eq(slot.size, Vector2(28, 28), "%s: a slot as a head's" % card.skill.id)
		assert_eq(slot.picture_rect.texture, UiIcon.picture(card.skill.id), "its picture")
		var owned: bool = rogue.level >= card.level
		assert_eq(slot.state(), UiIcon.State.OWNED, "%s: held, learned or not" % card.skill.id)
		assert_eq(card.learned, owned, "%s: its card says which" % card.skill.id)
		assert_eq(card.level_label.is_visible_in_tree(), not owned, "the level shows to come")
		if not owned:
			var from: String = "From level %d" % card.level
			assert_eq(card.level_label.text, from, "%s's level" % card.skill.id)
	# A microskill learned: a banner, and a burst with the window open on Hero.
	var first: HeroSkillsTab.Card = null
	for card: HeroSkillsTab.Card in shown.skills.cards:
		if card.level > rogue.level and first == null:
			first = card
	assert_not_null(first, "a microskill to come")
	assert_eq(_colour(first.name_label), UiColours.colour(HeroSkillsTab.DIM), "its name faint")
	_clear_banners(main)
	rogue.xp = Hero.xp_for_level(first.level) - 1
	var ticks: int = 0
	while rogue.level < first.level and ticks < LIMIT_TICKS:
		_frame(main)
		ticks += 1
	assert_eq(rogue.level, first.level, "it levels")
	assert_true(moment.is_bursting(shown.skills.slot_of(first.skill.id)), "its slot bursts")
	assert_true(first.learned, "learned now")
	assert_false(first.level_label.is_visible_in_tree(), "and says no level")
	assert_eq(_colour(first.name_label), UiColours.colour(&"gold_hot"), "its name flashes")
	var banners: Array[String] = []
	for i: int in 4:
		banners.append(_banner(main))
		main.ui.moment.advance(UiMoment.BANNER_SECONDS)
	assert_has(banners, "Rogue learned %s" % first.skill.display_name, "a banner: %s" % [banners])
	main.hud.advance(HeroPage.FLASH_SECONDS)
	assert_eq(_colour(first.name_label), UiColours.colour(&"bone"), "then its name is lit")
	# Learned again (a hero learns one) with the window on another tab: a banner, no burst.
	_click(main, shown.tab_buttons[HeroWindow.Page.TALENTS])
	_clear_banners(main)
	set_level_keeping_health(rogue, first.level - 1)
	rogue.xp = Hero.xp_for_level(first.level) - 1
	while rogue.level < first.level and ticks < LIMIT_TICKS * 2:
		_frame(main)
		ticks += 1
	assert_eq(rogue.level, first.level, "it levels again")
	assert_false(moment.is_bursting(shown.skills.slot_of(first.skill.id)), "not on Hero: no burst")
	banners.clear()
	for i: int in 4:
		banners.append(_banner(main))
		main.ui.moment.advance(UiMoment.BANNER_SECONDS)
	assert_has(banners, "Rogue learned %s" % first.skill.display_name, "still a banner")
	# One heard long after: nothing.
	_click(main, shown.tab_buttons[HeroWindow.Page.HERO])
	_clear_banners(main)
	var bursts: int = moment.bursts_seen()
	var cleric: Hero = _hero(main, &"cleric")
	var later: int = cleric.def().microskill_levels[cleric.def().microskill_levels.size() - 1]
	set_level_keeping_health(cleric, later - 1)
	cleric.xp = Hero.xp_for_level(later) - 1
	ticks = 0
	while cleric.level < later and ticks < LIMIT_TICKS:
		main.simulation.step()
		ticks += 1
	_frame(main, STALE_TICKS)
	assert_eq(moment.bursts_seen(), bursts, "a stale one: no burst")
	assert_eq(_banner(main), "", "and no banner")


# --- R11 -----------------------------------------------------------------------


func test_r11_nothing_lost() -> void:
	var main: Main = _game()
	var sim: Simulation = main.simulation
	var knight: Hero = _hero(main, &"knight")
	set_level_keeping_health(knight, PARAGON_LEVEL)
	sim.party.gold = RICH
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = shown.abilities
	var points: TalentPoints = tab.points
	main.hud.advance(STEP)
	assert_eq(shown.talents_tag.count, HeroWindow.unspent(knight), "the tag counts what waits")
	for id: StringName in THREE:
		_learn(main, tab, id)
		main.hud.advance(STEP)
	assert_eq(knight.talents(), THREE, "take_talent, learned by clicks")
	await _into_view(main, shown, points.paragon_cells[1])
	_click(main, points.paragon_cells[1].medallion)
	_frame(main)
	assert_eq(knight.paragon.rank(TrainingDef.Stat.TOUGHNESS), 1, "spend_paragon")
	main.hud.advance(STEP)
	assert_eq(shown.talents_tag.count, HeroWindow.unspent(knight), "the tag still counts")
	# A reset is never charged at a price the player did not read.
	_click(main, points.reset_button)
	assert_eq(tab.asking(), TalentPoints.Ask.RESET, "asked")
	set_level_keeping_health(knight, PARAGON_LEVEL + 1)
	main.hud.advance(STEP)
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "a new price: the question goes")
	tab.confirm()
	_frame(main)
	assert_eq(sim.party.gold, RICH, "nothing charged")
	# Nor when the answer comes before the tab has looked again: the click lands on the question
	# still up, in the frame the price changed.
	_click(main, points.reset_button)
	assert_eq(tab.asking(), TalentPoints.Ask.RESET, "asked at the price shown")
	set_level_keeping_health(knight, PARAGON_LEVEL + 2)
	_click_ui(main.ui, points.choose_button.get_global_rect().get_center())
	_frame(main)
	assert_eq(sim.party.gold, RICH, "answered at a price not read: nothing charged")
	assert_eq(knight.talents(), THREE, "and nothing reset")
	set_level_keeping_health(knight, PARAGON_LEVEL + 1)
	main.hud.advance(STEP)
	_click(main, points.reset_button)
	assert_eq(points.ask_label.text, ASKS % "2,800", "with its price")
	_click(main, points.choose_button)
	_frame(main)
	assert_eq(knight.talents(), [] as Array[StringName], "reset_talents, read and answered")
	assert_eq(sim.party.gold, RICH - 2800, "at the price read")
	# Nor in a fight: one starting drops the question, and an answer then does nothing.
	knight.set_talents(THREE)
	main.hud.advance(STEP)
	_click(main, points.reset_button)
	assert_eq(tab.asking(), TalentPoints.Ask.RESET, "asked before the fight")
	assert_not_null(_into_fight(main), "a fight")
	assert_eq(tab.asking(), TalentPoints.Ask.NOTHING, "a fight starts: the question goes")
	tab.confirm()
	_frame(main)
	assert_eq(knight.talents(), THREE, "nothing reset in a fight")
	assert_eq(sim.party.gold, RICH - 2800, "nothing charged in a fight")
	_fight_over(main)
	# A goal opens the hero's window on its Talents tab.
	_click_frame(main, knight)
	main.hud.advance(STEP)
	var row: int = main.hud.goals.lines().find("Spend the Knight's talent points")
	assert_gte(row, 0, "a goal: %s" % [main.hud.goals.lines()])
	if row >= 0:
		click(UiFormat.on_screen(main.hud.goals_view.rows[row]).get_center())
		main.hud.advance(STEP)
		assert_true(main.hud.hero_windows.is_open(knight.id), "the goal opens the window")
		assert_eq(_window(main, knight).pages.chosen(), HeroWindow.Page.TALENTS, "on Talents")
	# The defeat note's button opens a hero with points to spend on Talents, whatever tab it had.
	_click(main, shown.tab_buttons[HeroWindow.Page.HERO])
	main.hud.hero_windows.close_all()
	assert_true(_answer_defeat(main, "Spend talent points"), "the note offers it after a wipe")
	var opened: HeroWindow = main.hud.hero_windows.front()
	assert_not_null(opened, "the note opens a hero window")
	if opened != null:
		assert_eq(opened.hero_id, knight.id, "the hero with points to spend")
		assert_eq(opened.pages.chosen(), HeroWindow.Page.TALENTS, "on Talents")


# --- R12 -----------------------------------------------------------------------


func test_r12_true_in_a_crowded_frame() -> void:
	var main: Main = _game()
	var sim: Simulation = main.simulation
	var knight: Hero = _hero(main, &"knight")
	var cleric: Hero = _hero(main, &"cleric")
	set_level_keeping_health(knight, 25)  # the tree's points all earned, one paragon point
	var four: Array[StringName] = [
		&"skyfall", &"ember_guard", &"whirl_of_coals", &"cinder_cleave.wide_arc"
	]
	knight.set_talents(four)
	knight.xp = Hero.xp_for_level(PARAGON_LEVEL) - 1
	set_level_keeping_health(cleric, 2)
	cleric.xp = Hero.xp_for_level(4) - 1
	# The cleric's window at the back changes only by its level-ups: no event of its own refreshes it.
	var second: HeroWindow = _open(main, cleric, HeroWindow.Page.TALENTS)
	var first: HeroWindow = _open(main, knight, HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	assert_eq(main.hud.hero_windows.front(), first, "the knight's in front")
	# Level-ups, a node taken and paragon spent, all in one frame of 300 ticks.
	sim.training.take_talent(knight.id, &"skyfall.crater")
	sim.training.spend_paragon(knight.id, TrainingDef.Stat.QUICKNESS)
	for i: int in 300:
		sim.step()
	main.world.sync(STEP)
	main.hud.advance(STEP)
	assert_gte(knight.level, PARAGON_LEVEL, "the knight levelled")
	assert_gte(cleric.level, 4, "and the cleric")
	assert_eq(knight.paragon.rank(TrainingDef.Stat.QUICKNESS), 1, "the point spent")
	var crater: AbilityNode = first.abilities.node(&"skyfall.crater")
	assert_false(main.ui.moment.is_bursting(crater), "nothing playing for the past")
	await _frames()
	assert_eq(crater.ring_painted.a, 0.0, "no flash for a node taken in the past")
	assert_eq(crater.frame_colour(), crater.fill_colour(), "its frame at rest at once")
	assert_eq(first.points.shown_points(), float(knight.talent_points()), "no roll of the points")
	for pair: Array in [[first, knight], [second, cleric]]:
		var shown: HeroWindow = pair[0]
		var hero: Hero = pair[1]
		var named: String = hero.def().display_name
		var tab: HeroAbilitiesTab = shown.abilities
		var nodes: Array[AbilityNode] = _shown_nodes(tab)
		assert_eq(nodes.size(), 24, "%s: four heads and twenty augments" % named)
		for node: AbilityNode in nodes:
			var state: AbilityNode.State = _state_of(hero, node.node_id)
			assert_eq(node.state(), state, "%s: %s" % [named, node.node_id])
		var points: int = hero.talent_points()
		var said: String = "%d point%s to spend" % [points, "" if points == 1 else "s"]
		if points > 0:
			assert_eq(tab.points.points_label.text, said, "%s: the points" % named)
		for cell: ParagonCell in tab.points.paragon_cells:
			var stat: TrainingDef.Stat = Content.training(cell.id).stat
			if cell.is_visible_in_tree():
				assert_eq(cell.medallion.count_label.text, str(hero.paragon.rank(stat)), cell.id)
		var waiting: int = hero.paragon.points()
		if AbilityTree.points_at(hero.level) >= AbilityTree.nodes(hero.def()).size():
			assert_eq(
				tab.points.paragon_label.text,
				"%d paragon point%s" % [waiting, "" if waiting == 1 else "s"],
				"%s: paragon points" % named
			)
	assert_eq(crater.state(), AbilityNode.State.TAKEN, "taken")
	# A still tab words nothing.
	var worded: int = first.abilities.worded
	for i: int in 3:
		main.hud.advance(STEP)
	assert_eq(first.abilities.worded, worded, "a still tab words nothing")


# --- R13 -----------------------------------------------------------------------


func test_r13_fits_and_still_compares() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		var main: Main = _game(room)
		main.simulation.party.gold = RICH
		for class_id: StringName in CLASSES:
			var hero: Hero = _hero(main, class_id)
			for held: int in [0, 23]:
				var what: String = "%dx%d %s, %d nodes" % [room.x, room.y, class_id, held]
				set_level_keeping_health(hero, 24)
				hero.set_talents(AbilityTree.nodes(hero.def()).slice(0, held))
				var shown: HeroWindow = _open(main, hero, HeroWindow.Page.TALENTS)
				shown.place_at(shown.default_place, Vector2(room))
				await _frames()
				_check_fits(main, shown, what)
				_click_frame(main, hero)
		if room == ROOM_LARGE:
			# With two hero windows on Talents cascaded (spec 210), each shows all four columns.
			var heroes: Array[Hero] = main.simulation.party.heroes
			var back: HeroWindow = _open(main, heroes[0], HeroWindow.Page.TALENTS)
			var over: HeroWindow = _open(main, heroes[1], HeroWindow.Page.TALENTS)
			await _frames()
			var a: Rect2 = back.get_global_rect()
			var b: Rect2 = over.get_global_rect()
			assert_ne(a.position, b.position, "cascaded at 1280x720: %s and %s" % [a, b])
			for shown: HeroWindow in [back, over]:
				var seen: Rect2 = shown.scroll.get_global_rect()
				var tab: HeroAbilitiesTab = shown.abilities
				for column: Rect2 in tab.columns():
					var placed := Rect2(tab.get_global_transform() * column.position, column.size)
					assert_true(seen.encloses(placed), "a whole column: %s in %s" % [placed, seen])
		main.free()
