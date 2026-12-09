extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/197-room-in-the-two-fullest-windows/spec.md, one per requirement:
## the hero window's choice of tab and the Tally's of measure and span are each a [UiChoice], the
## words each shows come from a class of their own, and nothing either window shows changes.

## The fingerprints of R1's walks through each window, both rooms, as recorded on `dev`.
const HERO_ON_DEV: int = 2921648959
const TALLY_ON_DEV: int = 1717616542
## The hero raised so it has talent points to spend, and the level it is raised to.
const KEEN_PLACE: int = 0
const KEEN_LEVEL: int = 12
## The hero brought low, and the share of its health it is left with.
const HURT_PLACE: int = 1
const HURT_SHARE: float = 0.1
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
## The header lines whose colour is asked.
const HEADER_LINES: Array[StringName] = [&"role", &"level", &"health", &"xp", &"activity"]
## Ticks stepped a frame while the party walks to its first fight, the frames it may take, and
## the frames played into the fight before it is read.
const WALK_TICKS: int = 5
const WALK_FRAMES: int = 2000
const INTO_FIGHT: int = 60
## The rooms [method TallyWindow.monsters_text] is asked to fit in.
const MONSTER_ROOMS: Array[float] = [40.0, 120.0, 400.0]
## UI pixels of tabs' content a hero window is cut to, so it scrolls.
const SHORT_ROOM: float = 60.0
## How many times R3 asks each question.
const ASKED: int = 1000

## The lines of the fingerprint being taken.
var _lines: PackedStringArray = []


func before_each() -> void:
	super()
	_lines = []


# --- R1 ------------------------------------------------------------------------


func test_r1_the_hero_window_shows_what_it_did() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		await _walk_hero_windows(room)
	var found: int = "\n".join(_lines).hash()
	assert_eq(found, HERO_ON_DEV, "the hero window shows what it did (%d lines)" % _lines.size())
	if found != HERO_ON_DEV:
		gut.p("Fingerprint now: %d" % found)


func test_r1_the_tally_shows_what_it_did() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		await _walk_tally(room)
	var found: int = "\n".join(_lines).hash()
	assert_eq(found, TALLY_ON_DEV, "the tally shows what it did (%d lines)" % _lines.size())
	if found != TALLY_ON_DEV:
		gut.p("Fingerprint now: %d" % found)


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


# --- The walks -----------------------------------------------------------------


## A hero with points to spend, one low on health, one fallen and one benched, each window
## walked through its tabs by keys and by clicks, in [param room].
func _walk_hero_windows(room: Vector2i) -> void:
	var main: Main = _quiet_main(room)
	var sim: Simulation = main.simulation
	var keen: Hero = sim.party.heroes[KEEN_PLACE]
	raise(keen, KEEN_LEVEL)
	var hurt: Hero = sim.party.heroes[HURT_PLACE]
	hurt.health = maxi(1, roundi(hurt.max_health() * HURT_SHARE))
	var benched := Hero.new(BENCHED_ID, Content.hero_class(BENCHED_CLASS))
	benched.upgrades = sim.party.upgrades
	sim.party.bench.append(benched)
	var fallen: Hero = sim.party.heroes[DOWN_PLACE]
	fallen.health = 0
	_frame(main, 0)
	for hero: Hero in [keen, hurt, fallen, benched]:
		_lines.append("room %s hero %d" % [room, hero.id])
		main.hud.hero_windows.open_hero(hero.id)
		var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
		main.hud.advance(STEP)
		assert_true(shown.is_open(), "%d: its window opens" % hero.id)
		await _note_hero(main, shown, "opened")
		for i: int in 3:
			_press(main, KEY_E)
			await _note_hero(main, shown, "E %d" % i)
		for i: int in 3:
			_press(main, KEY_Q)
			await _note_hero(main, shown, "Q %d" % i)
		for tab: UiButton in shown.tab_buttons:
			_click(main, tab)
			await _note_hero(main, shown, "clicked %s" % tab.name)
		shown.close()
		main.hud.advance(STEP)


## The Tally mid-fight, with a hero opened, after a wipe and with a side path worked, each walked
## through its measures by keys and clicks and its spans by clicks, in [param room].
func _walk_tally(room: Vector2i) -> void:
	var main: Main = _quiet_main(room)
	var sim: Simulation = main.simulation
	var tally: TallyWindow = main.hud.tally
	main.ui.windows.open_window(TallyWindow.ID)
	main.hud.advance(STEP)
	var fighting: bool = false
	for i: int in WALK_FRAMES:
		_frame(main, WALK_TICKS)
		if sim.expedition.state == Expedition.State.FIGHTING:
			fighting = true
			break
	assert_true(fighting, "setup: a fight")
	for i: int in INTO_FIGHT:
		_frame(main, WALK_TICKS)
	_lines.append("room %s mid-fight" % room)
	await _walk_measures(main, tally)
	_click(main, tally.hero_lines[1])
	_lines.append("hero opened")
	await _walk_measures(main, tally)
	if sim.expedition.battle != null:
		for fighter: Combatant in sim.expedition.battle.heroes:
			fighter.health = 0
	var wiped: bool = false
	for i: int in WALK_FRAMES:
		_frame(main)
		if sim.expedition.state == Expedition.State.REVIVING:
			wiped = true
			break
	assert_true(wiped, "setup: a wipe")
	_lines.append("after a wipe")
	await _walk_measures(main, tally)
	for kind: SimEvent.Kind in [SimEvent.Kind.GATE_OPENED, SimEvent.Kind.CACHE_OPENED]:
		tally.tally.observe(SimEvent.new(kind, sim.tick, -1, -1, 0))
	main.hud.advance(STEP)
	_lines.append("side path worked")
	await _walk_measures(main, tally)


## Each measure by the keys round and back and by the tabs, then each span by its button.
func _walk_measures(main: Main, tally: TallyWindow) -> void:
	await _note_tally(main, tally, "as it stood")
	for i: int in 3:
		_press(main, KEY_E)
		await _note_tally(main, tally, "E %d" % i)
	for i: int in 3:
		_press(main, KEY_Q)
		await _note_tally(main, tally, "Q %d" % i)
	for tab: UiButton in tally.tab_buttons:
		_click(main, tab)
		await _note_tally(main, tally, "clicked %s" % tab.name)
	for span: UiButton in tally.span_buttons:
		_click(main, span)
		await _note_tally(main, tally, "clicked %s" % span.name)
		for tab: UiButton in tally.tab_buttons:
			_click(main, tab)
			await _note_tally(main, tally, "and %s" % tab.name)


# --- The fingerprints ----------------------------------------------------------


## The main scene in [param room], its UI layer's clock and tips stopped so nothing blinks or
## shows between one note and the next.
func _quiet_main(room: Vector2i) -> Main:
	var main: Main = _main(room)
	main.ui.set_process(false)
	main.ui.tip.set_process(false)
	return main


## Notes what [param shown] shows and answers, after it has drawn.
func _note_hero(main: Main, shown: HeroWindow, moment: String) -> void:
	to_blink_whole()
	main.hud.advance(STEP)
	await _frames()
	_lines.append("-- %s" % moment)
	_note_controls(shown)
	_lines.append("drawn %s %s" % [_boxes_of(shown.bars_drawn), _colours_of(shown.bar_colours)])
	_lines.append("page %d" % _page_of(shown))
	for page: int in HeroWindow.TAB_NAMES.size():
		_lines.append("marked %d %s" % [page, _marked(shown, page as HeroWindow.Page)])
	_note_readout(shown)
	# The dim half of the blink: a low hero's bar and a fallen hero's state word.
	to_blink_dim()
	main.hud.advance(STEP)
	await _frames()
	_lines.append("dim %s %s" % [_boxes_of(shown.bars_drawn), _colours_of(shown.bar_colours)])
	_lines.append("dim health %s" % shown.readout.health_colour().to_html())
	_lines.append("dim activity %s" % shown.readout.line_colour(&"activity").to_html())


## The hero window's answers about its words and numbers.
func _note_readout(shown: HeroWindow) -> void:
	_lines.append("low %s" % shown.readout.is_low())
	_lines.append("health %s" % shown.readout.health_colour().to_html())
	_lines.append("edge %s" % shown.readout.portrait_edge().to_html())
	for key: StringName in [&"health", &"xp"]:
		_lines.append("bar %s %.2f" % [key, shown.readout.bar_fraction(key)])
	for key: StringName in HEADER_LINES:
		_lines.append("colour %s %s" % [key, shown.readout.line_colour(key).to_html()])
	var keys: Array[StringName] = HERO_LINES.duplicate()
	keys.append_array(HeroStatsTab.STAT_NAMES.keys())
	for cell: ParagonCell in shown.points.paragon_cells:
		keys.append(StringName("training_" + String(cell.id)))
	for key: StringName in keys:
		_lines.append("line %s %s" % [key, shown.readout.line(key)])


## Notes what the tally shows and answers, after it has drawn.
func _note_tally(main: Main, tally: TallyWindow, moment: String) -> void:
	to_blink_whole()
	main.hud.advance(STEP)
	await _frames()
	_lines.append("-- %s" % moment)
	_note_controls(main.ui.windows.window(TallyWindow.ID))
	_lines.append("measure %d span %d" % [_measure_of(tally), _span_of(tally)])
	_note_text(main, tally)
	for hero: Hero in main.simulation.party.heroes:
		var bars: String = "%.2f %.2f" % [tally.bar_goal(hero.id), tally.bar_fraction(hero.id)]
		_lines.append("hero %d bars %s" % [hero.id, bars])
	_lines.append("name width %d" % tally.ability_name_width())


## The tally's answers about its words.
func _note_text(main: Main, tally: TallyWindow) -> void:
	_lines.append("rows %s" % [tally.text.rows()])
	_lines.append("side paths %s" % [tally.text.side_path_rows()])
	_lines.append("breakdown %s" % [tally.text.breakdown()])
	var ids: Array[int] = []
	for hero: Hero in main.simulation.party.heroes:
		ids.append(hero.id)
	var battle: Battle = main.simulation.expedition.battle
	if battle != null:
		for monster: Combatant in battle.monsters:
			ids.append(monster.id)
	for id: int in ids:
		_lines.append("status %d %s" % [id, tally.text.status_line(id)])
	for room: float in MONSTER_ROOMS:
		_lines.append("monsters %d %s" % [room, tally.text.monsters_text(room)])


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


static func _boxes_of(rects: Array[Rect2]) -> String:
	var parts: PackedStringArray = []
	for rect: Rect2 in rects:
		parts.append(str(Rect2i(Vector2i(rect.position.round()), Vector2i(rect.size.round()))))
	return ", ".join(parts)


static func _colours_of(colours: PackedColorArray) -> String:
	var parts: PackedStringArray = []
	for colour: Color in colours:
		parts.append(colour.to_html())
	return ", ".join(parts)


# --- What moved ----------------------------------------------------------------


static func _page_of(shown: HeroWindow) -> int:
	return shown.pages.chosen()


static func _marked(shown: HeroWindow, page: HeroWindow.Page) -> bool:
	return shown.page_marked(page)


static func _measure_of(tally: TallyWindow) -> int:
	return tally.measures.chosen()


static func _span_of(tally: TallyWindow) -> int:
	return tally.spans.chosen()
