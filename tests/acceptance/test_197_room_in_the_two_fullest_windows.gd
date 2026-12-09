extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/197-room-in-the-two-fullest-windows/spec.md, one per requirement:
## the hero window's choice of tab and the Tally's of measure and span are each a [UiChoice], the
## words each shows come from a class of their own, and nothing either window shows changes.

## The hero raised so it has talent points to spend, and the level it is raised to.
const KEEN_PLACE: int = 0
const KEEN_LEVEL: int = 12
## The hero who has fallen.
const DOWN_PLACE: int = 2
## The benched hero's id and class.
const BENCHED_ID: int = 9
const BENCHED_CLASS: StringName = &"rogue"
## Every line of the hero window a test may ask for, beside the stats' and the paragon cells'.
const HERO_LINES: Array[StringName] = [
	&"class",
	&"role",
	&"level",
	&"health",
	&"xp",
	&"activity",
	&"talent_points",
	&"paragon_points",
	&"microskills",
]
## Ticks stepped a frame while the party walks to its first fight, the frames it may take, and
## the frames played into the fight before it is read.
const WALK_TICKS: int = 5
const WALK_FRAMES: int = 2000
const INTO_FIGHT: int = 20
## The rooms [method TallyWindow.monsters_text] is asked to fit in.
const MONSTER_ROOMS: Array[float] = [40.0, 120.0, 400.0]
## UI pixels of tabs' content a hero window is cut to, so it scrolls.
const SHORT_ROOM: float = 60.0
## How many times R3 asks each question.
const ASKED: int = 1000

## The lines [method _note_controls] gives.
var _lines: PackedStringArray = []


func before_each() -> void:
	super()
	_lines = []


# --- R1 ------------------------------------------------------------------------


func test_r1_the_hero_window_shows_what_it_did() -> void:
	var main: Main = _quiet_main(ROOM_SMALL)
	var sim: Simulation = main.simulation
	assert_true(_into_fight(main), "setup: a fight")
	var battle: Battle = sim.expedition.battle
	var knight: Hero = sim.party.heroes[KEEN_PLACE]
	var healer: Hero = _of_class(sim, &"cleric")
	var monster: Combatant = battle.monsters[0]
	battle.combatant(knight.id).target_id = monster.id
	battle.combatant(healer.id).target_id = knight.id
	var named: String = Content.monster(monster.def_id).display_name
	assert_eq(_activity(main, knight), "Fighting %s" % named, "a hero fighting names its foe")
	assert_eq(_activity(main, healer), "Healing Knight", "a healer names whom it heals")
	var fallen: Hero = sim.party.heroes[DOWN_PLACE]
	battle.combatant(fallen.id).health = 0
	assert_eq(_activity(main, fallen), "Down", "a hero who has fallen")
	var benched := Hero.new(BENCHED_ID, Content.hero_class(BENCHED_CLASS))
	benched.upgrades = sim.party.upgrades
	sim.party.bench.append(benched)
	assert_eq(_activity(main, benched), "At Camp", "a benched hero")


func test_r1_the_tally_shows_what_it_did() -> void:
	var main: Main = _quiet_main(ROOM_SMALL)
	var tally: TallyWindow = main.hud.tally
	main.ui.windows.open_window(TallyWindow.ID)
	assert_true(_into_fight(main), "setup: a fight")
	main.hud.advance(STEP)
	assert_true(tally.text.rows()[0].begins_with("This fight: "), "the fight under way")
	assert_eq(tally.tally.fights(), 1, "setup: the first fight of the session")
	tally.spans.choose(Tally.Span.SESSION)
	main.hud.advance(STEP)
	var line: String = tally.text.rows()[0]
	assert_true(line.begins_with("Session: 1 fight in "), "one fight, said once: %s" % line)
	# Past six abilities, the smallest are one line, "Others", with what they add up to.
	var amounts: Dictionary[String, int] = {}
	for i: int in 8:
		amounts["Ability %d" % i] = 80 - 10 * i
	var names: Array[String] = TallyText.ability_names(amounts)
	var wanted: Array[String] = ["Ability 0", "Ability 1", "Ability 2", "Ability 3", "Ability 4"]
	wanted.append("Others")
	assert_eq(names, wanted, "five abilities and the others")
	assert_eq(amounts["Others"], 30 + 20 + 10, "the others summed")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_choice_steps_and_wraps() -> void:
	var choice := UiChoice.new([4, 7, 9] as Array[int], 7)
	var heard: Array[int] = [0, 0]
	choice.changed.connect(func() -> void: heard[0] += 1)
	choice.picked.connect(func() -> void: heard[1] += 1)
	assert_eq(choice.options(), [4, 7, 9] as Array[int], "its options, in order")
	assert_eq(choice.chosen(), 7, "the one it was made with")
	choice.next()
	assert_eq(choice.chosen(), 9, "next")
	choice.next()
	assert_eq(choice.chosen(), 4, "next from the last is the first")
	choice.previous()
	assert_eq(choice.chosen(), 9, "previous from the first is the last")
	choice.previous()
	assert_eq(choice.chosen(), 7, "previous")
	assert_eq(heard, [4, 4], "each change heard once")
	choice.choose(5)
	assert_eq(choice.chosen(), 7, "an option it does not hold changes nothing")
	assert_eq(heard, [4, 4], "and is not heard")
	choice.choose(7)
	assert_eq(heard, [4, 5], "the same option again: picked, not changed")
	choice.choose(4)
	assert_eq(choice.chosen(), 4, "chosen")
	assert_eq(heard, [5, 6], "a change heard once")
	assert_eq(
		UiChoice.new([1, 2] as Array[int], 3).chosen(), 1, "made with one it lacks: the first"
	)


func test_r2_each_window_is_moved_by_its_choice() -> void:
	var main: Main = _quiet_main(ROOM_SMALL)
	var hero: Hero = main.simulation.party.heroes[KEEN_PLACE]
	raise(hero, KEEN_LEVEL)
	main.hud.hero_windows.open_hero(hero.id)
	var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
	main.hud.advance(STEP)
	await _frames()
	# Each tab seen once first: a tab's first showing marks what it shows as seen.
	for tab: UiButton in shown.tab_buttons:
		_click(main, tab)
	for page: int in [HeroWindow.Page.TALENTS, HeroWindow.Page.SKILLS, HeroWindow.Page.STATS]:
		_click(main, shown.tab_buttons[page])
		var clicked: PackedStringArray = await _seen(main, shown)
		_click(main, shown.tab_buttons[(page + 1) % HeroWindow.TAB_NAMES.size()])
		shown.pages.choose(page)
		assert_eq(
			await _seen(main, shown), clicked, "page %d chosen shows what a click shows" % page
		)
		assert_eq(shown.pages.chosen(), page, "and is the page chosen")
	_press(main, KEY_E)
	var pressed: PackedStringArray = await _seen(main, shown)
	shown.pages.previous()
	shown.pages.next()
	assert_eq(await _seen(main, shown), pressed, "next shows what E shows")
	shown.close()
	var tally: TallyWindow = main.hud.tally
	var tally_window: UiWindow = main.ui.windows.window(TallyWindow.ID)
	main.ui.windows.open_window(TallyWindow.ID)
	main.hud.advance(STEP)
	await _frames()  # laid out, so a click lands on what it aims at
	for span: int in [Tally.Span.SESSION, Tally.Span.LAST_FIGHT]:
		for measure: int in [Tally.Measure.HEALING, Tally.Measure.TAKEN, Tally.Measure.DAMAGE]:
			_click(main, tally.span_buttons[span])
			_click(main, tally.tab_buttons[measure])
			var clicked: PackedStringArray = await _seen(main, tally_window)
			tally.measures.next()
			tally.spans.next()
			tally.spans.choose(span)
			tally.measures.choose(measure)
			var what: String = "measure %d span %d" % [measure, span]
			assert_eq(await _seen(main, tally_window), clicked, "%s chosen shows the clicks" % what)
			assert_eq([tally.measures.chosen(), tally.spans.chosen()], [measure, span], what)
	_press(main, KEY_Q)
	var keyed: PackedStringArray = await _seen(main, tally_window)
	tally.measures.next()
	tally.measures.previous()
	assert_eq(await _seen(main, tally_window), keyed, "previous shows what Q shows")


## Choosing the tab a hero window is already on shows it again from its top, as a press on the
## open tab always did: the window hears every choice ([signal UiChoice.picked]), not only a
## change.
func test_r2_the_open_tab_chosen_again_is_shown_from_its_top() -> void:
	var main: Main = _quiet_main(ROOM_SMALL)
	var hero: Hero = main.simulation.party.heroes[KEEN_PLACE]
	raise(hero, KEEN_LEVEL)
	main.hud.hero_windows.open_hero(hero.id)
	var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
	shown.set_body_height(HeroWindow.PAGE_Y + SHORT_ROOM)
	main.hud.advance(STEP)
	await _frames()
	var page: int = shown.pages.chosen()
	assert_true(shown.scrolls(), "setup: the window is short enough to scroll")
	await _scroll_down(shown)
	_click(main, shown.tab_buttons[page])
	assert_eq(shown.scroll.scroll_vertical, 0, "its open tab pressed again: at its top")
	assert_eq(shown.pages.chosen(), page, "and still open")
	await _scroll_down(shown)
	main.hud.hero_windows.open(hero.id, page)
	assert_eq(shown.scroll.scroll_vertical, 0, "opened on the tab it is on: at its top")
	assert_eq(shown.pages.chosen(), page, "still on it")


## Scrolls [param shown]'s tabs down as far as they go, and checks they moved.
func _scroll_down(shown: HeroWindow) -> void:
	shown.scroll.scroll_vertical = 10_000
	await _frames()
	assert_gt(shown.scroll.scroll_vertical, 0, "setup: scrolled down")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_readout_builds_no_node() -> void:
	var main: Main = _quiet_main(ROOM_SMALL)
	var hero: Hero = main.simulation.party.heroes[KEEN_PLACE]
	main.hud.hero_windows.open_hero(hero.id)
	var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
	main.ui.windows.open_window(TallyWindow.ID)
	var tally: TallyWindow = main.hud.tally
	tally.open_hero(hero.id)
	main.hud.advance(STEP)
	_ask(shown.readout, tally.text, hero.id)  # each tab brought up once, as it would show
	await _frames()
	var nodes: int = roundi(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphans: int = roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for i: int in ASKED:
		_ask(shown.readout, tally.text, hero.id)
	await _frames()
	assert_eq(roundi(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), nodes, "no node")
	var left: int = roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert_eq(left, orphans, "none left out of the tree")


## Asks every question of [param readout] and [param text] once.
func _ask(readout: HeroReadout, text: TallyText, hero_id: int) -> void:
	for key: StringName in HERO_LINES:
		readout.line(key)
		readout.line_colour(key)
	readout.line(&"stat_damage")
	readout.bar_fraction(&"health")
	readout.is_low()
	readout.health_colour()
	readout.portrait_edge()
	text.rows()
	text.side_path_rows()
	text.breakdown()
	text.status_line(hero_id)
	text.monsters_text(MONSTER_ROOMS[1])


# --- Helpers -----------------------------------------------------------------


## Plays [param main] until its party is in a fight and some way into it. True once it is.
func _into_fight(main: Main) -> bool:
	for i: int in WALK_FRAMES:
		_frame(main, WALK_TICKS)
		if main.simulation.expedition.state != Expedition.State.FIGHTING:
			continue
		for j: int in INTO_FIGHT:
			_frame(main, 1)
		if main.simulation.expedition.state == Expedition.State.FIGHTING:
			return true
	return false


## [param hero]'s window opened and brought up to date, and what it says the hero is doing.
func _activity(main: Main, hero: Hero) -> String:
	main.hud.hero_windows.open_hero(hero.id)
	var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
	main.hud.advance(STEP)
	return shown.readout.line(&"activity")


static func _of_class(sim: Simulation, class_id: StringName) -> Hero:
	for hero: Hero in sim.party.heroes:
		if hero.class_id == class_id:
			return hero
	return null


## The main scene in [param room], its UI layer's clock and tips stopped so nothing blinks or
## shows between one note and the next.
func _quiet_main(room: Vector2i) -> Main:
	var main: Main = _main(room)
	main.ui.set_process(false)
	main.ui.tip.set_process(false)
	return main


## The lines [method _note_controls] gives for [param root] after a frame of the HUD and a draw.
func _seen(main: Main, root: Control) -> PackedStringArray:
	main.hud.advance(STEP)
	await _frames()
	var kept: PackedStringArray = _lines
	_lines = []
	_note_controls(root)
	var seen: PackedStringArray = _lines
	_lines = kept
	return seen


## Every control under [param root]: where it is, whether it shows, and what a label, a button,
## a bar or a tally's hero line shows.
func _note_controls(root: Control) -> void:
	var all: Array[Control] = [root]
	_controls(root, all)
	for control: Control in all:
		var at: Vector2i = Vector2i(control.get_global_rect().position.round())
		var rect := Rect2i(at, Vector2i(control.size.round()))
		var line: String = "%s %s %s" % [_path(root, control), rect, control.visible]
		if control is Label:
			var label: Label = control as Label
			line += " '%s' %s" % [label.text, _colour(label).to_html()]
		if control is UiButton:
			var button: UiButton = control as UiButton
			line += " button '%s' lit %s" % [button.text, button.lit]
		if control is UiBar:
			var bar: UiBar = control as UiBar
			line += " bar %s %.2f" % [bar.fill, bar.fraction]
		if control is TallyWindow.HeroLine:
			var hero_line: TallyWindow.HeroLine = control as TallyWindow.HeroLine
			line += " box %s opened %s" % [hero_line.box_colours(), hero_line.opened]
		_lines.append(line)


## [param node]'s path from [param root], a node named by the engine ("@HBoxContainer@354", a
## count of the nodes made before it) by its class and place among its siblings instead.
static func _path(root: Node, node: Node) -> String:
	var parts: PackedStringArray = []
	var at: Node = node
	while at != root and at != null:
		var named: String = String(at.name)
		if named.begins_with("@"):
			named = "%s#%d" % [at.get_class(), at.get_index()]
		parts.insert(0, named)
		at = at.get_parent()
	return "/".join(parts)
