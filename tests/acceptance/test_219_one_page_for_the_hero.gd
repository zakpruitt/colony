extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 219, one page for the hero: a hero window has two tabs, Hero and Talents; Hero shows the
## stats and the small skills side by side, says what just changed on it, and draws nothing at
## rest.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
## The eight classes, four to a party.
const PARTIES: Array[Array] = [
	[&"knight", &"rogue", &"mage", &"cleric"],
	[&"ranger", &"tinker", &"witch_doctor", &"bard"],
]
## UI pixels under a column's heading.
const HEADING_GAP: float = 6.0
## Seconds a change flashes.
const FLASH_SECONDS: float = 0.4
## Frames a resting page is watched for.
const QUIET_FRAMES: int = 60

# --- Helpers -------------------------------------------------------------------


## [param hero]'s window in [param main], opened on [param page] and brought up to date.
func _shown_on(main: Main, hero: Hero, page: HeroWindow.Page) -> HeroWindow:
	main.hud.hero_windows.open(hero.id, page)
	for i: int in 3:
		main.hud.advance(STEP)
	await _frames()
	return main.hud.hero_windows.window_of(hero.id)


## [param label]'s box in [param page]'s pixels.
static func _in_page(page: HeroPage, label: Control) -> Rect2:
	var at: Vector2 = label.position
	var parent: Control = label.get_parent() as Control
	while parent != null and parent != page:
		at += parent.position
		parent = parent.get_parent() as Control
	return Rect2(at, label.size)


## The ink of [param label] in [param page]'s pixels: as wide as its widest line.
func _ink_in_page(page: HeroPage, label: Label) -> Rect2:
	var box: Rect2 = _in_page(page, label)
	box.size = _text_rect(label).size
	return box


## [param main]'s simulation made rich in camp upgrades and paragon points, so every reason a stat
## can have is long.
static func _long_reasons(main: Main) -> void:
	for id: StringName in Content.upgrade_ids():
		main.simulation.upgrades.set_rank(id, Content.upgrade(id).max_rank)
	for hero: Hero in main.simulation.party.heroes:
		for stat: TrainingDef.Stat in TrainingDef.Stat.values():
			hero.paragon.set_rank(stat, 300)


## Sends [param kind] about [param hero] to [param main]'s world as a fresh event (or one
## [param age] ticks old), with [param target] and [param amount].
static func _fresh_event(
	main: Main, kind: SimEvent.Kind, hero: Hero, target: int, amount: int
) -> void:
	var event := SimEvent.new(kind, main.simulation.tick, hero.id, target, amount)
	main.world.sim_event.emit(event)


func _is(label: Label, colour: StringName) -> bool:
	return _colour(label) == UiColours.colour(colour)


func _card_of(shown: HeroWindow, skill: StringName) -> HeroSkillsTab.Card:
	for card: HeroSkillsTab.Card in shown.skills.cards:
		if card.skill.id == skill:
			return card
	return null


# --- R1 ------------------------------------------------------------------------


func test_ability_shortcuts_find_the_right_head_without_learning() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		for id: StringName in [&"knight", &"rogue"]:
			var hero: Hero = _hero(main, id)
			raise(hero, 12)
			var shown: HeroWindow = await _shown_on(main, hero, HeroWindow.Page.HERO)
			var before: Array[StringName] = hero.talents().duplicate()
			for i: int in hero.def().abilities.size():
				var head: AbilityNode = shown.abilities.node(hero.def().abilities[i])
				shown.hero_page.actions.buttons[i].pressed.emit()
				assert_eq(shown.pages.chosen(), HeroWindow.Page.TALENTS)
				assert_gt(head._focus, 0.0)
				assert_eq(hero.talents(), before)
				assert_eq(shown.abilities.points.asked, TalentPoints.Ask.NOTHING)
				shown.pages.choose(HeroWindow.Page.HERO)
				assert_eq(head._focus, 0.0)
			shown.close()
		main.free()


func test_r1_two_tabs() -> void:
	# Spec 232 adds Looks after them.
	assert_eq(HeroWindow.Page.keys().slice(0, 2), ["HERO", "TALENTS"], "Hero first, then Talents")
	assert_eq(HeroWindow.TAB_NAMES.slice(0, 2), ["Hero", "Talents"] as Array[String], "named so")
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, &"knight")
	_click_frame(main, knight)
	var shown: HeroWindow = _window(main, knight)
	var names: Array[String] = []
	for button: UiButton in shown.tab_buttons:
		names.append(button.text)
	assert_eq(names, HeroWindow.TAB_NAMES, "a tab button each, Hero then Talents")
	assert_eq(shown.pages.chosen(), HeroWindow.Page.HERO, "a hero's frame opens Hero")
	assert_true(shown.hero_page != null and shown.hero_page.is_visible_in_tree(), "showing it")
	_press(main, KEY_E)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.TALENTS, "E: Talents")
	_press(main, KEY_E)
	_press(main, KEY_E)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.HERO, "E past Looks: back to Hero")
	_press(main, KEY_Q)
	_press(main, KEY_Q)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.TALENTS, "Q past Looks: Talents")
	_press(main, KEY_Q)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.HERO, "Q again: Hero")
	var tip: String = main.ui.tip.text_for(shown.tab_buttons[HeroWindow.Page.HERO])
	var said: PackedStringArray = tip.split("\n")
	assert_eq(said.size(), 2, "a sentence, then the keys: %s" % tip)
	assert_true(said[0].ends_with(".") and said[0].count(".") == 1, "one sentence: %s" % said[0])
	assert_true(said[0].contains("skill"), "it names the skills it holds: %s" % said[0])
	assert_eq(said[-1], "%s change tab" % KeyBook.label(&"tabs"), "the keys KeyBook gives")
	# A skill goal clicked opens Hero.
	shown.pages.choose(HeroWindow.Page.TALENTS)
	shown.close()
	for hero: Hero in main.simulation.party.heroes:
		if hero != knight:
			raise(hero, 40)
	knight.xp = 10
	main.hud.advance(STEP)
	main.hud.advance(Goals.CELEBRATE_SECONDS + 0.1)
	var goal: int = -1
	var lines: Array[String] = main.hud.goals.lines()
	for i: int in lines.size():
		if lines[i].begins_with("Knight learns"):
			goal = i
	assert_ne(goal, -1, "setup: the knight's skill goal shows: %s" % [lines])
	main.hud.goals.press(goal)
	main.hud.advance(STEP)
	assert_true(shown.is_open(), "the goal opens the knight's window")
	assert_eq(shown.pages.chosen(), HeroWindow.Page.HERO, "on Hero")
	# A skill learned shows on Hero: its card bursts there.
	set_level_keeping_health(knight, 3)
	var index: int = Content.microskill_ids().find(&"strongarm")
	_fresh_event(main, SimEvent.Kind.MICROSKILL_LEARNED, knight, index, 3)
	var card: HeroSkillsTab.Card = _card_of(shown, &"strongarm")
	assert_true(card != null and card.learned, "the card shows it learned")
	assert_true(main.ui.moment.is_bursting(card.slot), "and bursts on Hero")


# --- R2 ------------------------------------------------------------------------


func test_r2_two_columns() -> void:
	var edge: Color = UiColours.colour(&"edge")
	for room: Vector2i in ROOMS:
		for party: Array in PARTIES:
			var ids: Array[StringName] = []
			ids.assign(party)
			var main: Main = _party_of(ids, room)
			_long_reasons(main)
			for hero: Hero in main.simulation.party.heroes:
				raise(hero, 60)
			for hero: Hero in main.simulation.party.heroes:
				var what: String = "%s, %s" % [room, hero.class_id]
				var shown: HeroWindow = await _shown_on(main, hero, HeroWindow.Page.HERO)
				await _check_columns(main, shown, edge, what)
				shown.close()
			main.free()


func _check_columns(main: Main, shown: HeroWindow, edge: Color, what: String) -> void:
	var page: HeroPage = shown.hero_page
	assert_not_null(page, "%s: a Hero page" % what)
	if page == null:
		return
	var figure: TextureRect = page.landscape._figure
	assert_not_null(figure.texture, what)
	assert_true(page.landscape.get_global_rect().encloses(figure.get_global_rect()), what)
	assert_eq(page.actions.buttons.size(), 4, what)
	assert_lte(page.skills.get_global_rect().end.y, page.actions.get_global_rect().position.y, what)
	assert_lte(page.actions.get_global_rect().end.y, page.charms.get_global_rect().position.y, what)
	for i: int in page.actions.buttons.size():
		var slot: Rect2 = page.actions.buttons[i].get_global_rect()
		assert_true(slot.encloses(page.actions._icons[i].get_global_rect()), what)
		assert_true(slot.encloses(page.actions._names[i].get_global_rect()), what)
	var width: float = shown.content_width
	var split: float = floorf(width * 2.0 / 5.0)
	var rule: Rect2 = page.rule()
	assert_eq(rule.position, Vector2(split, 0), "%s: the hairline at two fifths" % what)
	assert_eq(rule.size.x, 1.0, "%s: one pixel" % what)
	# Spec 247: the charms run across the page under the columns, so the hairline stops over them.
	var foot: float = page.charms.position.y - HeroPage.GAP
	assert_gte(rule.end.y, foot, "%s: down the columns" % what)
	assert_lt(rule.end.y, page.charms.position.y, "%s: clear of the charms" % what)
	page.queue_redraw()
	await _frames()
	assert_true([rule, edge] in page.painted, "%s: painted edge" % what)
	assert_eq(page.position, Vector2.ZERO, "%s: the page at the top" % what)
	var headings: Array[Label] = [page.stats_heading, page.skills_heading]
	var columns: Array[Control] = [page.stats, page.skills]
	var texts: Array[String] = ["Stats", "Skills"]
	for i: int in 2:
		var heading: Label = headings[i]
		assert_eq(heading.text, texts[i], "%s: headed %s" % [what, texts[i]])
		assert_true(_is(heading, &"soft"), "%s: %s soft" % [what, texts[i]])
		assert_ne(heading.get_theme_font(&"font"), UiText.font(true), "%s: plain" % what)
		assert_eq(heading.position.y, 0.0, "%s: %s at the top" % [what, texts[i]])
		assert_eq(heading.size.y, UiText.LINE_HEIGHT, "%s: one size, one line" % what)
		var top: float = heading.position.y + UiText.LINE_HEIGHT + HEADING_GAP
		assert_eq(columns[i].position.y, top, "%s: %s 6 under its heading" % [what, texts[i]])
		assert_eq(heading.position.x, columns[i].position.x, "%s: over its column" % what)
	assert_eq(page.stats.position.x, 0.0, "%s: Stats at the left" % what)
	assert_gt(page.skills.position.x, rule.end.x, "%s: Skills right of the hairline" % what)
	# Left: the stat rows, each clear of the hairline and of the others.
	var rows: int = 0
	var stats: HeroStatsTab = page.stats
	var y: float = -1.0
	var under: int = 0
	var bottom: float = -1.0  # the foot of the row above, its reason's lines included
	for key: StringName in HeroStatsTab.KEYS:
		if not stats.name_labels[key].visible:
			continue
		rows += 1
		var named: Label = stats.name_labels[key]
		assert_true(_is(named, &"soft"), "%s: %s's name soft" % [what, key])
		assert_true(_is(stats.value_labels[key], &"bone"), "%s: %s's value bone" % [what, key])
		assert_gt(named.position.y, y, "%s: %s below the row before" % [what, key])
		if y >= 0.0:
			assert_gte(named.position.y - y, UiText.LINE_HEIGHT + 4.0, "%s: rows apart" % what)
		y = named.position.y
		if bottom >= 0.0:
			assert_gte(y, bottom, "%s: %s clear of the row above and its reason" % [what, key])
		bottom = y + UiText.LINE_HEIGHT
		if not stats.reason_labels[key].text.is_empty():
			var above: Label = stats.reason_labels[key]
			bottom = maxf(bottom, above.position.y + above.size.y)
		for label: Label in [named, stats.value_labels[key], stats.reason_labels[key]]:
			if label.text.is_empty():
				continue
			var ink: Rect2 = _ink_in_page(page, label)
			assert_lte(ink.end.x, rule.position.x, "%s: '%s' left of it" % [what, label.text])
		var reason: Label = stats.reason_labels[key]
		var value: Label = stats.value_labels[key]
		if reason.text.is_empty():
			continue
		if reason.position.y == value.position.y:  # beside its value
			assert_gt(reason.position.x, value.position.x + value.size.x, "%s: beside" % what)
		else:  # under its own row's value
			under += 1
			assert_eq(reason.position.x, value.position.x, "%s: %s under its value" % [what, key])
			assert_eq(reason.position.y, value.position.y + UiText.LINE_HEIGHT, "%s: below" % what)
	var healer: bool = shown.stats.name_labels[&"stat_healing"].visible
	assert_eq(rows, 7 if healer else 6, "%s: the stat rows as the Stats page had them" % what)
	assert_true(
		stats.line(&"stat_damage").contains(" Sharp Blades, "),
		"%s: a long reason, worded whole: %s" % [what, stats.line(&"stat_damage")]
	)
	assert_gt(under, 0, "%s: a reason too long for the column goes under its value" % what)
	# Right: every card clear of the hairline, inside the width.
	assert_gt(page.skills.cards.size(), 0, "%s: setup: cards" % what)
	for card: HeroSkillsTab.Card in page.skills.cards:
		for label: Label in [card.name_label, card.text_label, card.answers_label]:
			if not label.visible or label.text.is_empty():
				continue
			var ink: Rect2 = _ink_in_page(page, label)
			assert_gt(ink.position.x, rule.end.x, "%s: '%s' right of it" % [what, label.text])
			assert_lte(ink.end.x, width, "%s: '%s' inside the width" % [what, label.text])
	_check_fits(main, shown, what)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_badge_moves() -> void:
	var main: Main = _main(ROOM_LARGE)
	var rogue: Hero = _hero(main, &"rogue")
	var shown: HeroWindow = await _shown_on(main, rogue, HeroWindow.Page.TALENTS)
	var frame: HeroFrameView = _frame_of(main, rogue)
	var unspent: int = HeroWindow.unspent(rogue)
	assert_eq(rogue.microskills().size(), 0, "setup: nothing learned")
	set_level_keeping_health(rogue, 2)
	main.hud.advance(STEP)
	unspent = HeroWindow.unspent(rogue)
	var tab: UiButton = shown.tab_buttons[HeroWindow.Page.HERO]
	assert_true(shown.page_marked(HeroWindow.Page.HERO), "a skill learned marks Hero")
	assert_true(shown.skills_tag.is_visible_in_tree(), "the badge shows")
	assert_eq(shown.skills_tag.text(), "1", "counting one")
	assert_true(shown.skills_tag.get_global_rect().intersects(tab.get_global_rect()), "on Hero")
	assert_eq(frame.marker.count - unspent, 1, "and one on the frame")
	_click(main, tab)
	main.hud.advance(STEP)
	assert_eq(shown.pages.chosen(), HeroWindow.Page.HERO, "Hero open")
	assert_false(shown.page_marked(HeroWindow.Page.HERO), "opening Hero clears it")
	assert_false(shown.skills_tag.is_visible_in_tree(), "the badge gone")
	assert_eq(frame.marker.count, unspent, "and the frame's count with it")
	shown.pages.choose(HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	assert_false(shown.page_marked(HeroWindow.Page.HERO), "it does not come back")


# --- R4 ------------------------------------------------------------------------


func test_r4_what_just_changed() -> void:
	var main: Main = _main(ROOM_LARGE)
	for i: int in World.ANIMATE_TICKS * 4:  # far enough in that an event can be old
		main.simulation.step()
	var knight: Hero = _hero(main, &"knight")
	var shown: HeroWindow = await _shown_on(main, knight, HeroWindow.Page.HERO)
	var card: HeroSkillsTab.Card = _card_of(shown, &"strongarm")
	var value: Label = shown.stats.value_labels[&"stat_health"]
	assert_true(_is(value, &"bone"), "setup: health's value at rest")
	# A skill learned with Hero open: its name flashes.
	set_level_keeping_health(knight, 3)
	var index: int = Content.microskill_ids().find(&"strongarm")
	_fresh_event(main, SimEvent.Kind.MICROSKILL_LEARNED, knight, index, 3)
	main.hud.advance(STEP)
	assert_true(card.learned, "setup: learned")
	assert_true(_is(card.name_label, &"gold_hot"), "the card's name flashes gold_hot")
	# A level with Hero open: the values it changed flash.
	set_level_keeping_health(knight, 4)
	_fresh_event(main, SimEvent.Kind.LEVEL_UP, knight, -1, 4)
	main.hud.advance(STEP)
	assert_true(_is(value, &"gold_hot"), "health's value flashes gold_hot")
	var crit: Label = shown.stats.value_labels[&"stat_crit"]
	assert_true(_is(crit, &"bone"), "a value that did not change does not")
	var waited: float = STEP
	while waited < FLASH_SECONDS - 0.05:
		main.hud.advance(0.05)
		waited += 0.05
	assert_false(_is(value, &"bone"), "not at rest before 0.4 s")
	main.hud.advance(0.1)
	assert_true(_is(card.name_label, &"bone"), "the name at rest by 0.4 s")
	assert_true(_is(value, &"bone"), "the value at rest by 0.4 s")
	assert_eq(HeroPage.FLASH_SECONDS, FLASH_SECONDS, "over 0.4 s")
	# Changed while hidden: nothing flashes as the page shows again.
	shown.pages.choose(HeroWindow.Page.TALENTS)
	main.hud.advance(STEP)
	set_level_keeping_health(knight, 5)
	_fresh_event(main, SimEvent.Kind.LEVEL_UP, knight, -1, 5)
	main.hud.advance(STEP)
	shown.pages.choose(HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	assert_true(value.text.length() > 0 and _is(value, &"bone"), "hidden: at rest at once")
	# An old event (a catch-up's): nothing flashes.
	set_level_keeping_health(knight, 6)
	var old := SimEvent.new(SimEvent.Kind.LEVEL_UP, 0, knight.id, -1, 6)
	main.world.sim_event.emit(old)
	main.hud.advance(STEP)
	assert_true(_is(value, &"bone"), "a stale level: at rest")
	# Hidden mid-flash: back at rest.
	set_level_keeping_health(knight, 7)
	_fresh_event(main, SimEvent.Kind.LEVEL_UP, knight, -1, 7)
	main.hud.advance(STEP)
	assert_true(_is(value, &"gold_hot"), "setup: flashing")
	shown.close()
	main.hud.advance(STEP)
	assert_true(_is(value, &"bone"), "closed mid-flash: at rest")
	await _upgrade_flashes(main)


## An upgrade bought: every window open on Hero flashes the value it changed; one on Talents not.
func _upgrade_flashes(main: Main) -> void:
	var heroes: Array[Hero] = main.simulation.party.heroes
	var on_hero: Array[HeroWindow] = []
	for i: int in 2:
		on_hero.append(await _shown_on(main, heroes[i], HeroWindow.Page.HERO))
	var talents: HeroWindow = await _shown_on(main, heroes[2], HeroWindow.Page.TALENTS)
	var before: String = talents.stats.value_labels[&"stat_damage"].text
	var index: int = Content.upgrade_ids().find(&"sharp_blades")
	main.simulation.upgrades.set_rank(&"sharp_blades", 5)
	var event := SimEvent.new(SimEvent.Kind.UPGRADE_BOUGHT, main.simulation.tick, index, -1, 5)
	main.world.sim_event.emit(event)
	main.hud.advance(STEP)
	for each: HeroWindow in on_hero:
		var damage: Label = each.stats.value_labels[&"stat_damage"]
		assert_true(_is(damage, &"gold_hot"), "%s: an upgrade flashes damage" % each.window_id)
		assert_true(_is(each.stats.value_labels[&"stat_crit"], &"bone"), "and not crit")
	talents.pages.choose(HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	var hidden: Label = talents.stats.value_labels[&"stat_damage"]
	assert_ne(hidden.text, before, "setup: the window on Talents changed too")
	assert_true(_is(hidden, &"bone"), "the window on Talents: no flash")


# --- R5 ------------------------------------------------------------------------


func test_r5_one_height() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		for hero: Hero in main.simulation.party.heroes:
			raise(hero, 60)
			var shown: HeroWindow = await _shown_on(main, hero, HeroWindow.Page.TALENTS)
			var tall: float = shown.size.y
			shown = await _shown_on(main, hero, HeroWindow.Page.HERO)
			var what: String = "%s, %s" % [room, hero.class_id]
			assert_eq(shown.size.y, tall, "%s: as tall on Hero as on Talents" % what)
			assert_eq(shown.hero_page.position.y, 0.0, "%s: the columns at the top" % what)
			assert_false(shown.scrolls(), "%s: whole" % what)
			shown.close()
		main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_a_resting_page_draws_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	var rogue: Hero = _hero(main, &"rogue")
	raise(rogue, 8)
	var shown: HeroWindow = await _shown_on(main, rogue, HeroWindow.Page.HERO)
	for i: int in 30:
		main.hud.advance(STEP)
		await get_tree().process_frame
	var items: Array[CanvasItem] = []
	_items(shown.hero_page, items)
	assert_gt(items.size(), 10, "setup: the page's pieces")
	var draws: Array[int] = [0]
	var names: Array[String] = []
	for item: CanvasItem in items:
		item.draw.connect(
			func() -> void:
				draws[0] += 1
				names.append(String(item.name))
		)
	var worded: int = WindowText.changes
	for i: int in QUIET_FRAMES:
		main.hud.advance(STEP)
		await get_tree().process_frame
	assert_eq(draws[0], 0, "nothing drawn at rest: %s" % [names])
	assert_eq(WindowText.changes, worded, "nothing worded at rest")
