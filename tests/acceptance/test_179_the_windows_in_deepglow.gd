extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 179, the windows in Deepglow: a hero's things in its class's colour, gold for what you
## can take or afford, what you lack dim and underlined with dashes, a rank as pips of light.

## The scripts of the windows outside game/ui/windows/, which the test reads whole.
const SCRIPTS: Array[String] = [
	"res://game/ui/ui_icon.gd",
	"res://game/ui/font_specimen.gd",
	"res://game/ui/picture_specimen.gd",
	"res://game/ui/frame/hero_frame_view.gd",
	"res://game/ui/frame/ticker.gd",
	"res://game/hud/journal.gd",
	"res://game/hud/tally.gd",
	"res://game/hud/away_story.gd",
	"res://game/hud/side_path_tally.gd",
	"res://game/hud/side_path_words.gd",
	"res://game/hud/cache_reader.gd",
]
const WINDOWS_FOLDER: String = "res://game/ui/windows"
## The one file of the folder that is the shared pieces' (spec 177).
const SHARED: String = "window_text.gd"
## The world reads each class's pair of master-palette colours from the tally's script
## (game/effects/ability_effects.gd, outside this spec): those lines alone may name them.
const WORLD_PAIRS: Array[String] = ["const CLASS_BARS", "const OTHER_BAR"]
const WINDOW_IDS: Array[StringName] = [
	ShopWindow.ID, AreaMapWindow.ID, TallyWindow.ID, UiRoot.JOURNAL, UiRoot.ORDERS, UiRoot.HELP
]
## The share of a colour left in the dim half of a blink, and a class's share in a taken node.
const DIM: float = 0.35
const TAKEN: float = 0.16
## Seconds of half a blink: two steps of the bars' clock, which every blink on screen keeps.
const HALF_BLINK: float = UiBar.SHIMMER_SECONDS / 4.0
const ARMOR: StringName = &"stout_armor"
const CLAY: StringName = &"clay"
const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"


func _ui(colour_name: StringName) -> Color:
	return UiColours.colour(colour_name)


## Runs the bars' clock on to the start of [param step].
func _bars_at(step: int) -> void:
	for i: int in 400:
		if UiBar.step() == step:
			return
		UiBar.tick(0.01)
	fail_test("the bars' clock never came to step %d" % step)


func _content(main: Main, id: StringName) -> WindowContent:
	return main.ui.windows.window(id).content


func _shop(main: Main) -> ShopWindow:
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	return _content(main, ShopWindow.ID) as ShopWindow


func _map(main: Main) -> AreaMapWindow:
	main.ui.windows.open_window(AreaMapWindow.ID)
	_frame(main, 0)
	return _content(main, AreaMapWindow.ID) as AreaMapWindow


func _upgrade_row(shop: ShopWindow, id: StringName) -> ShopRow:
	for row: ShopRow in shop.rows:
		if row.id == id:
			return row
	return null


## [param hero]'s window on [param page], brought up to date.
func _on_page(main: Main, hero: Hero, page: HeroWindow.Page) -> HeroWindow:
	main.hud.hero_windows.open(hero.id, page)
	_frame(main, 0)
	return _window(main, hero)


## The box a panel is drawn in now.
func _box(panel: Control) -> StyleBoxFlat:
	return panel.get_theme_stylebox(&"panel") as StyleBoxFlat


## Every colour a window may show: the UI's list, gold's hot and dim, each class's and each
## area's tone, and the blends the windows make of them.
func _window_tones() -> Array[Color]:
	var colours: Array[Color] = []
	for colour_name: StringName in UiColours.NAMES:
		colours.append(_ui(colour_name))
	colours.append_array([_ui(&"gold_hot"), _ui(&"gold_dim")])
	colours.append(UiColours.over(UiColours.BONE, DIM))
	for class_id: StringName in Content.hero_class_ids():
		var tint: StringName = ClassTint.of_class(class_id)
		if tint == UiColours.BONE:
			continue
		var tone: DeepglowTone = UiColours.of_class(tint)
		colours.append_array([tone.colour, tone.hot, tone.dim])
		colours.append(UiColours.over(tint, TAKEN))
		colours.append(UiColours.over(tint, DIM, UiColours.MID))
	for area_id: StringName in Content.area_ids():
		var light: DeepglowTone = UiColours.of_area(area_id)
		colours.append_array([light.colour, light.hot, light.dim])
	return colours


## Every colour the windows of [param main] show now, by what shows it.
func _window_colours(main: Main) -> Dictionary[String, Color]:
	var found: Dictionary[String, Color] = {}
	var holders: Array[Control] = []
	for id: StringName in WINDOW_IDS:
		holders.append(main.ui.windows.window(id))
	for hero: Hero in main.simulation.party.heroes:
		var shown: HeroWindow = _window(main, hero)
		holders.append(shown)
		found["%s bar" % shown.name] = shown.health_colour()
		found["%s portrait" % shown.name] = shown.portrait_edge()
		if shown.abilities == null:
			continue
		for head: AbilityNode in shown.abilities.heads():
			var nodes: Array[AbilityNode] = [head]
			nodes.append_array(shown.abilities.rows(head.node_id))
			for node: AbilityNode in nodes:
				found["%s edge" % node.node_id] = _ui(node.frame_colour())
				found["%s inside" % node.node_id] = node.inside_colour()
		for cell: ParagonCell in shown.abilities.paragon_cells:
			found["%s %s edge" % [shown.name, cell.id]] = _ui(cell.medallion.frame_colour())
			found["%s %s fill" % [shown.name, cell.id]] = cell.medallion.fill_colour()
	for holder: Control in holders:
		for label: Label in _shown_labels(holder):
			found["%s/%s/%s" % [holder.name, label.get_parent().name, label.name]] = _colour(label)
	var shop: ShopWindow = _content(main, ShopWindow.ID) as ShopWindow
	for row: ShopRow in shop.rows:
		found["%s icon edge" % row.id] = _ui(row.icon.frame_colour())
		found["%s icon fill" % row.id] = row.icon.fill_colour()
		for i: int in row.pips.drawn_colours.size():
			found["%s pip %d" % [row.id, i]] = row.pips.drawn_colours[i]
	var map: AreaMapWindow = _content(main, AreaMapWindow.ID) as AreaMapWindow
	for row: AreaMapRow in map.rows:
		found["%s fill" % row.area_id] = _box(row).bg_color
		found["%s edge" % row.area_id] = _box(row).border_color
	var tally: TallyWindow = _content(main, TallyWindow.ID) as TallyWindow
	for bar: UiBar in tally.bars:
		found["tally %s" % bar.get_path()] = _ui(bar.fill)
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_no_state_colours() -> void:
	var texts: Dictionary[String, String] = {}
	scripts_in(WINDOWS_FOLDER, texts)
	assert_gte(texts.size(), 25, "the windows' folder is read")
	for path: String in texts.keys():
		if path.ends_with(SHARED):
			texts.erase(path)
	for path: String in SCRIPTS:
		texts[path] = FileAccess.get_file_as_string(path)
		assert_false(texts[path].is_empty(), "%s is read" % path)
	var old := RegEx.new()
	var names: PackedStringArray = []
	for old_name: StringName in UiColours.OLD:
		if not UiColours.NAMES.has(old_name):
			names.append(String(old_name))
	old.compile('&?"(%s)"' % "|".join(names))
	var palette := RegEx.new()
	palette.compile("\\bPalette\\b")
	for path: String in texts:
		var number: int = 0
		var pairs: bool = false
		for line: String in texts[path].split("\n"):
			number += 1
			var code: String = line.strip_edges()
			if code.begins_with("#"):
				continue
			var where: String = "%s:%d" % [path, number]
			assert_null(palette.search(code), "%s asks the master palette" % where)
			# The world's pairs: from the constant's line to the end of its table.
			if path.ends_with("tally_window.gd"):
				for start: String in WORLD_PAIRS:
					pairs = pairs or code.begins_with(start)
				if pairs:
					pairs = not (code == "}" or code.begins_with(WORLD_PAIRS[1]))
					continue
			var found: RegExMatch = old.search(code)
			assert_null(found, "%s passes an old colour name: %s" % [where, code])
	var view: String = texts.get("res://game/ui/frame/hero_frame_view.gd", "")
	assert_false(view.contains("GREEN_ABOVE") or view.contains("RED_BELOW"), "178's two go")
	# Every window open in a fight: each colour on a label or drawn by a piece is the UI's.
	var main: Main = _main(ROOM_LARGE)
	raise_party(main.simulation, 12)
	main.simulation.party.gold = RICH
	assert_not_null(_fight(main), "setup: a fight")
	for id: StringName in WINDOW_IDS:
		main.ui.windows.open_window(id)
	var pages: Array[HeroWindow.Page] = [
		HeroWindow.Page.STATS, HeroWindow.Page.TALENTS, HeroWindow.Page.SKILLS
	]
	var heroes: Array[Hero] = main.simulation.party.heroes
	for i: int in heroes.size():
		_on_page(main, heroes[i], pages[i % pages.size()])
	(_content(main, TallyWindow.ID) as TallyWindow).open_hero(heroes[0].id)
	_frame(main, 3)
	await _frames()
	var allowed: Array[Color] = _window_tones()
	var shown: Dictionary[String, Color] = _window_colours(main)
	assert_gt(shown.size(), 150, "the windows' colours are read")
	for what: String in shown:
		assert_true(
			allowed.has(shown[what]),
			"%s is #%s, no colour of the UI's" % [what, shown[what].to_html(false)]
		)


# --- R2, R7a -------------------------------------------------------------------


func test_r2_the_hero_window() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hero: Hero = _hero(main, &"knight")
	raise(hero, 12)
	var tint: StringName = ClassTint.of(hero)
	assert_eq(tint, &"knight", "a knight's things are the knight's colour")
	assert_eq(_ui(tint), UiColours.of_class(&"knight").colour, "the class's, from the list")
	var shown: HeroWindow = _on_page(main, hero, HeroWindow.Page.STATS)
	shown.advance(5.0)
	assert_eq(_colour(shown.class_label), _ui(tint), "the class's name in its colour")
	assert_eq(shown.portrait_edge(), _ui(tint), "the portrait's border too")
	assert_eq(shown.health_colour(), _ui(tint), "and the health bar")
	await _frames()
	assert_eq(shown.bars_drawn.size(), 2, "the body draws its two bars")
	if shown.bars_drawn.size() == 2:
		var tube: Rect2 = shown.bars_drawn[0]
		var thin: Rect2 = shown.bars_drawn[1]
		assert_gt(tube.size.y, float(UiBar.THIN_HEIGHT), "health is drawn as a tube")
		assert_eq(shown.bar_colours[0], _ui(tint), "in the class's colour")
		assert_eq(thin.size.y, float(UiBar.THIN_HEIGHT), "experience is drawn as the thin line")
		assert_eq(shown.bar_colours[1], _ui(&"bone"), "in bone")
		assert_eq(thin.position.y, tube.position.y, "on the health bar's line")
		assert_gt(thin.position.x, tube.end.x, "beside it")
	assert_eq(shown.line_colour(&"activity"), _ui(&"bone"), "the state word is bone")
	# The bars are drawn again as the tube's bands step, and not between steps.
	await _frames()
	await _frames()
	_bars_at(0)
	shown.advance(0.0)
	await _frames()
	var drawn: int = shown.body_draws
	shown.advance(0.0)
	await _frames()
	assert_eq(shown.body_draws, drawn, "nothing changed: the bars are not drawn again")
	_bars_at(1)
	shown.advance(0.0)
	await _frames()
	assert_eq(shown.body_draws, drawn + 1, "the bands stepped: drawn once more")
	# Low: the bar blinks, in the class's colour still.
	hero.health = maxi(hero.max_health() / 10, 1)
	shown.advance(5.0)
	assert_true(shown.is_low(), "setup: low on health")
	_bars_at(0)
	assert_eq(shown.health_colour(), _ui(tint), "low, the whole half of the blink")
	_bars_at(2)
	assert_eq(shown.health_colour(), UiColours.over(tint, DIM, UiColours.MID), "the dim half")
	# Down: the word blinks.
	hero.health = 0
	_bars_at(0)
	shown.advance(STEP)
	assert_eq(shown.line(&"activity"), "Down", "setup: down")
	assert_eq(shown.line_colour(&"activity"), _ui(&"bone"), "Down, whole")
	_bars_at(2)
	shown.advance(STEP)
	assert_eq(shown.line_colour(&"activity"), _ui(&"faint"), "Down, dim: it blinks")
	hero.health = hero.max_health()
	# The stats tab.
	for key: StringName in HeroStatsTab.KEYS:
		assert_eq(_colour(shown.stats.name_labels[key]), _ui(&"soft"), "%s: its name" % key)
		assert_eq(_colour(shown.stats.value_labels[key]), _ui(&"bone"), "%s: its number" % key)
		assert_eq(_colour(shown.stats.reason_labels[key]), _ui(&"gold"), "%s: its reason" % key)
	# The skills tab.
	var cards: Array[HeroSkillsTab.Card] = []
	cards.append_array(_on_page(main, hero, HeroWindow.Page.SKILLS).skills.cards)
	var fresh: Hero = _hero(main, &"rogue")
	cards.append_array(_on_page(main, fresh, HeroWindow.Page.SKILLS).skills.cards)
	var has: int = 0
	var lacks: int = 0
	for card: HeroSkillsTab.Card in cards:
		if card.learned:
			has += 1
			assert_eq(_colour(card.name_label), _ui(&"bone"), "%s: one it has" % card.name)
			assert_eq(_colour(card.answers_label), _ui(&"soft"), "%s: what it answers" % card.name)
		else:
			lacks += 1
			for label: Label in [card.name_label, card.text_label, card.answers_label]:
				assert_eq(_colour(label), _ui(&"faint"), "%s: one it lacks" % card.name)
	assert_gt(has, 0, "setup: a skill learned")
	assert_gt(lacks, 0, "setup: a skill to come")


# --- R3 ------------------------------------------------------------------------


func test_r3_talent_nodes() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hero: Hero = _hero(main, &"mage")
	raise(hero, 12)
	var tint: StringName = ClassTint.of(hero)
	var shown: HeroWindow = _on_page(main, hero, HeroWindow.Page.TALENTS)
	var tab: HeroAbilitiesTab = shown.abilities
	assert_gt(hero.talent_points(), 0, "setup: a point to spend")
	assert_eq(_colour(tab.points_label), _ui(&"gold"), "points to spend are gold")
	var heads: Array[AbilityNode] = tab.heads()
	var head: AbilityNode = heads[0]
	assert_eq(head.state(), AbilityNode.State.TAKEN, "the first ability is known")
	assert_eq(head.frame_colour(), tint, "a taken node: the class's border")
	assert_eq(head.inside_colour(), UiColours.over(tint, TAKEN), "the class at 16% over fill")
	assert_eq(head.picture.modulate, Color.WHITE, "its picture at full")
	assert_eq(_colour(head.name_label), _ui(tint), "a head's name is the class's colour")
	assert_eq(head.status_label.text, "Known")
	assert_eq(_colour(head.status_label), _ui(&"soft"), "Known is soft")
	var open: AbilityNode = null
	var closed: AbilityNode = null
	for each: AbilityNode in heads:
		var column: Array[AbilityNode] = [each]
		column.append_array(tab.rows(each.node_id))
		for node: AbilityNode in column:
			if node.state() == AbilityNode.State.OPEN and open == null:
				open = node
			if node.state() == AbilityNode.State.CLOSED and closed == null:
				closed = node
	assert_not_null(open, "setup: a node to take")
	assert_not_null(closed, "setup: a closed node")
	if open == null or closed == null:
		return
	open.advance(0.0)
	assert_true(open.is_pulsing(), "one to take blinks")
	var first: StringName = open.frame_colour()
	assert_true(first in [&"gold", &"gold_dim"], "in gold")
	UiBar.tick(HALF_BLINK)
	var second: StringName = open.frame_colour()
	assert_true(second in [&"gold", &"gold_dim"], "and gold's dim")
	assert_ne(first, second, "it blinks")
	assert_eq(open.inside_colour(), _ui(&"fill"), "on fill")
	assert_eq(closed.frame_colour(), &"edge", "a closed node: an edge border")
	assert_eq(closed.inside_colour(), _ui(&"fill"), "on fill")
	assert_eq(_colour(closed.name_label), _ui(&"soft"), "its name soft")
	assert_true(closed.has_lock(), "and a lock")
	# Taking it: the node takes the class's colour.
	var taking: StringName = open.node_id
	tab.press_node(taking)
	tab.confirm()
	_frame(main, 3)
	assert_true(hero.talents().has(taking), "setup: taken")
	var taken: AbilityNode = tab.node(taking)
	assert_eq(taken.state(), AbilityNode.State.TAKEN, "it shows taken")
	assert_eq(taken.frame_colour(), tint, "in the class's border")
	assert_eq(taken.inside_colour(), UiColours.over(tint, TAKEN), "and its fill")
	# A head closed: its picture at 25%.
	var last: AbilityNode = heads[heads.size() - 1]
	var was: AbilityNode.State = last.state()
	last.show_state(AbilityNode.State.CLOSED)
	assert_eq(last.picture.modulate, Color(0.25, 0.25, 0.25), "a closed picture at 25%")
	assert_eq(last.frame_colour(), &"edge", "in an edge border")
	last.show_state(was)
	assert_eq(last.picture.modulate, Color.WHITE, "and at full when not")
	# A paragon cell has the same three looks: with no rank and no point, a closed node's.
	assert_gt(tab.paragon_cells.size(), 0, "setup: paragon cells")
	assert_eq(hero.paragon_points(), 0, "setup: no paragon point yet")
	for cell: ParagonCell in tab.paragon_cells:
		var medal: UiIcon = cell.medallion
		cell.show_hero(hero)
		assert_eq(medal.tint, tint, "%s: the class's" % cell.id)
		assert_eq(medal.frame_colour(), &"edge", "%s closed: an edge border" % cell.id)
		assert_eq(medal.fill_colour(), _ui(&"fill"), "%s closed: fill" % cell.id)
		assert_eq(
			medal.picture_rect.modulate,
			Color(0.25, 0.25, 0.25),
			"%s: its picture at 25%%" % cell.id
		)
		assert_eq(_colour(cell.name_label), _ui(&"bone"), "%s: its name" % cell.id)
	# A point to spend: every cell blinks gold. One spent: that cell takes the class's colour.
	raise(hero, TalentPoints.last_paying_level(hero.def()) + 1)
	_frame(main, 2)
	assert_gt(hero.paragon_points(), 0, "setup: a paragon point")
	var spent: ParagonCell = tab.paragon_cells[0]
	for cell: ParagonCell in tab.paragon_cells:
		var first_edge: StringName = cell.medallion.frame_colour()
		assert_true(first_edge in [&"gold", &"gold_dim"], "%s to take: gold" % cell.id)
	var gold_edge: StringName = spent.medallion.frame_colour()
	UiBar.tick(HALF_BLINK)
	assert_ne(spent.medallion.frame_colour(), gold_edge, "and it blinks")
	assert_true(spent.medallion.frame_colour() in [&"gold", &"gold_dim"], "in gold's dim")
	while hero.paragon_points() > 0:
		main.simulation.spend_paragon(hero.id, Content.training(spent.id).stat)
		_frame(main, 1)
	_frame(main, 2)
	assert_gt(hero.paragon_rank(Content.training(spent.id).stat), 0, "setup: a rank held")
	assert_eq(spent.medallion.frame_colour(), tint, "held: the class's border")
	assert_eq(spent.medallion.fill_colour(), UiColours.over(tint, TAKEN), "held: its fill")
	assert_eq(spent.medallion.picture_rect.modulate, Color.WHITE, "held: its picture at full")
	var bare: UiIcon = tab.paragon_cells[1].medallion
	assert_eq(bare.frame_colour(), &"edge", "no point left: the others closed again")
	assert_eq(bare.fill_colour(), _ui(&"fill"), "on fill")


# --- R4 ------------------------------------------------------------------------


func test_r4_tooltips_of_a_heros_things() -> void:
	var main: Main = _main(ROOM_LARGE)
	var hero: Hero = _hero(main, &"mage")
	raise(hero, 12)
	var tint: StringName = ClassTint.of(hero)
	var tab: HeroAbilitiesTab = _on_page(main, hero, HeroWindow.Page.TALENTS).abilities
	var tip: UiTip = main.ui.tip
	var stands: Dictionary[AbilityNode.State, StringName] = {
		AbilityNode.State.TAKEN: &"soft",
		AbilityNode.State.OPEN: &"gold",
		AbilityNode.State.CLOSED: &"faint",
	}
	var seen: Dictionary[AbilityNode.State, bool] = {}
	# The shop's card first: a hero's card after it takes the class's colour again.
	var shop: ShopWindow = _shop(main)
	assert_not_null(tip.card_for(shop.rows[0]), "setup: an upgrade's card")
	assert_eq(_colour(tip.card_title), _ui(&"bone"), "an upgrade's name is bone")
	main.ui.windows.window(ShopWindow.ID).close()
	for head: AbilityNode in tab.heads():
		var column: Array[AbilityNode] = [head]
		column.append_array(tab.rows(head.node_id))
		for node: AbilityNode in column:
			var card: UiTip.Card = tip.card_for(node)
			assert_not_null(card, "%s has a card" % node.node_id)
			if card == null or not stands.has(node.state()):
				continue
			seen[node.state()] = true
			assert_eq(_colour(tip.card_title), _ui(tint), "%s: named in its class" % node.node_id)
			assert_eq(tip.card_title.get_theme_font(&"font"), UiText.font(true), "bold")
			assert_eq(_colour(tip.card_kind), _ui(&"soft"), "%s: its kind soft" % node.node_id)
			assert_eq(_colour(tip.card_body), _ui(&"soft"), "%s: its text soft" % node.node_id)
			assert_eq(
				card.stand_colour, stands[node.state()], "%s: %s" % [node.node_id, card.stand]
			)
	assert_eq(seen.size(), stands.size(), "a node taken, one to take and one closed were read")
	# Shown: the line of what you can do is gold on the card itself.
	var open: AbilityNode = null
	for head: AbilityNode in tab.heads():
		if head.state() == AbilityNode.State.OPEN:
			open = head
	assert_not_null(open, "setup: an ability to learn")
	if open == null:
		return
	tip.point_at(open.get_global_rect().get_center())
	tip.advance(UiTip.DELAY + STEP)
	tip.advance(STEP)
	assert_true(tip.card_shown(), "the card shows")
	assert_eq(tip.card_stand.text, "Click to learn")
	assert_eq(_colour(tip.card_stand), _ui(&"gold"), "what you can do is gold")
	assert_eq(_colour(tip.card_title), _ui(tint), "under the class's name")


# --- R5, R7a -------------------------------------------------------------------


func test_r5_the_camp_and_its_roster() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.party.gold = 0
	var shop: ShopWindow = _shop(main)
	await _frames()
	var row: ShopRow = shop.rows[0]
	# The row under the mouse.
	assert_null(_box(row), "at rest: no box")
	row.mouse_entered.emit()
	assert_true(row.is_under_mouse(), "the mouse is on it")
	assert_eq(_box(row).bg_color, _ui(&"mid"), "under the mouse: mid")
	assert_eq(_box(row).border_color, _ui(&"edge"), "with an edge border")
	var inside: Rect2 = row.name_label.get_global_rect()
	await _frames()
	assert_eq(row.name_label.get_global_rect(), inside, "and nothing on it moves")
	row.show_under_mouse(false)
	assert_null(_box(row), "it rests again")
	# Its words.
	assert_eq(_colour(row.name_label), _ui(&"bone"), "the name")
	assert_eq(_colour(row.gives_label), _ui(&"soft"), "what it raises")
	assert_eq(_colour(row.now_label), _ui(&"soft"), "what it gives now")
	assert_eq(_colour(row.next_label), _ui(&"bone"), "what the next rank gives")
	# Short of gold: off and dashed, a dashed line under the price, a picture's frame quiet.
	assert_true(row.buy_button.disabled, "no gold: Buy is off")
	assert_false(row.buy_button.lit, "and not lit")
	assert_gt(row.buy_button.dashes_drawn, 0, "its border dashed")
	assert_eq(row.short_marks.size(), 1, "one part of the price is short: the gold")
	assert_true(
		Rect2(Vector2.ZERO, row.buy_button.size).encloses(row.short_marks[0]),
		"the dashes are on the button"
	)
	assert_eq(_colour(row.needs_label), _ui(&"soft"), "a need is soft")
	assert_eq(row.icon.frame_colour(), &"edge", "a picture's frame: an edge border")
	assert_eq(row.icon.fill_colour(), _ui(&"mid"), "on mid")
	for i: int in row.pips.drawn_colours.size():
		assert_eq(row.pips.drawn_colours[i], _ui(&"fill"), "no rank held: every pip fill")
		assert_eq(row.pips.drawn_borders[i], _ui(&"edge"), "in an edge border")
	assert_gt(row.pips.drawn_colours.size(), 0, "the pips are drawn")
	assert_ne(_ui(&"edge"), _ui(&"mid"), "so an empty pip shows on a card under the mouse")
	# Short of gold and clay: a line under each. Rich, short of clay alone: under the clay.
	sim.upgrades.set_rank(ARMOR, 3)
	sim.expedition.travel.open[CLAYPITS] = true
	sim.party.set_resource(CLAY, 0)
	_frame(main, 0)
	await _frames()
	var armor: ShopRow = _upgrade_row(shop, ARMOR)
	assert_gt(sim.upgrades.resource_cost(ARMOR), 0, "setup: armor asks for clay")
	assert_eq(armor.short_marks.size(), 2, "short of both: two lines")
	var both: Array[Rect2] = armor.short_marks.duplicate()
	assert_gt(both[1].position.x, both[0].end.x, "the clay's right of the gold's")
	assert_true(Rect2(Vector2.ZERO, armor.buy_button.size).encloses(both[1]), "on the button")
	sim.party.gold = RICH
	_frame(main, 0)
	await _frames()
	assert_true(armor.buy_button.disabled, "short of clay: off")
	assert_eq(armor.short_marks, [both[1]] as Array[Rect2], "one part short: the clay alone")
	# Affordable: lit gold, nothing underlined, the frame gold.
	assert_false(row.buy_button.disabled, "rich: Buy is on")
	assert_true(row.buy_button.lit, "and lit")
	assert_true(row.buy_button.toggle_mode, "a button draws lit only so")
	assert_eq(row.short_marks.size(), 0, "nothing short")
	row.icon.advance(0.0)
	assert_true(row.icon.frame_colour() in [&"gold", &"gold_dim"], "to act on: gold")
	# A rank bought: its pip is bone, a filled rectangle.
	shop.buy_row(0)
	_frame(main, 2)
	for i: int in 4:
		_frame(main, 0, 0.5)
	await _frames()
	assert_eq(sim.upgrades.rank(row.id), 1, "setup: a rank held")
	assert_eq(row.pips.drawn_colours[0], _ui(&"bone"), "a rank held: bone")
	assert_eq(row.pips.drawn_borders[0], _ui(&"bone"), "whole, with no border")
	assert_eq(row.pips.drawn_colours[1], _ui(&"fill"), "the next: fill")
	assert_eq(row.pips.drawn_borders[1], _ui(&"edge"), "in an edge border")
	assert_gt(row.pips.drawn_boxes[0].get_area(), 0.0, "a filled rectangle")
	# The roster.
	shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	await _frames()
	assert_gt(shop.heroes.field_cards.size(), 0, "setup: the party's cards")
	for card: RosterCard in shop.heroes.field_cards:
		var hero: Hero = sim.party.hero(card.hero_id)
		var tint: StringName = ClassTint.of(hero)
		assert_eq(_colour(card.title_label), _ui(tint), "%s: its name in its colour" % tint)
		assert_eq(card.edge_colour(), tint, "%s: in the party, its border too" % tint)
		assert_eq(_box(card).border_color, _ui(tint), "%s: as drawn" % tint)
		assert_eq(_box(card).bg_color, _ui(&"fill"), "%s: on fill" % tint)
		assert_eq(_colour(card.level_label), _ui(&"bone"), "%s: its level" % tint)
	var one: RosterCard = shop.heroes.field_cards[0]
	one.lit = true
	assert_eq(_box(one).border_color, _ui(&"gold"), "the choice a swap starts from: gold")
	one.lit = false
	for card: RosterCard in shop.heroes.recruit_cards:
		assert_eq(card.edge_colour(), &"edge", "%s waits: a panel's border" % card.class_id)
		assert_eq(
			_colour(card.title_label),
			_ui(ClassTint.of_class(card.class_id)),
			"%s: its class's colour" % card.class_id
		)
		assert_eq(card.recruit_button.lit, not card.recruit_button.disabled, "lit when payable")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_map() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.expedition.last_stable_depth = 3
	sim.expedition.deepest_depth = 6
	set_party_level(sim, 5)
	var map: AreaMapWindow = _map(main)
	await _frames()
	var here: AreaMapRow = map.row(sim.expedition.area)
	assert_eq(sim.expedition.area, MOSSY, "setup: in Mossy Hollow")
	assert_eq(here.light(), &"mossy_hollow_light")
	assert_eq(_colour(here.name_label), UiColours.of_area(MOSSY).colour, "its light's colour")
	assert_eq(here.tag_label.text, AreaMapRow.HERE, "setup: the party is here")
	assert_eq(_colour(here.tag_label), _ui(&"bone"), "Here is bone")
	assert_eq(_colour(here.level_label), _ui(&"bone"), "an open area's level")
	assert_eq(_colour(here.stages_label), _ui(&"soft"), "and its stages")
	# The party's diamond: gold, just left of the tag, on the card.
	assert_gt(here.diamond_drawn.get_area(), 0.0, "the diamond is drawn")
	var tag_at: Rect2 = here.tag_label.get_global_rect()
	var diamond: Rect2 = here.diamond_drawn
	diamond.position += here.get_global_rect().position
	assert_lt(diamond.end.x, tag_at.position.x, "left of the tag")
	assert_gt(diamond.end.x, tag_at.position.x - 12.0, "and beside it")
	assert_true(tag_at.grow(2.0).intersects(diamond.grow_individual(0, 0, 12, 0)), "on its line")
	assert_true(here.get_global_rect().encloses(diamond), "on the card")
	assert_true(here.name_label.get_global_rect().end.x >= 0.0)
	# A closed area: its name soft, no diamond, sunk into the window.
	var closed: AreaMapRow = map.row(CLAYPITS)
	assert_false(closed.is_open, "setup: the Claypits are closed")
	assert_eq(_colour(closed.name_label), _ui(&"soft"), "a closed name is soft")
	assert_eq(_colour(closed.level_label), _ui(&"soft"), "what opens it is soft")
	assert_eq(_colour(closed.stages_label), _ui(&"faint"), "its level faint")
	assert_eq(closed.diamond_drawn.get_area(), 0.0, "no diamond where the party is not")
	assert_eq(closed.box_colours(), [&"fill", &"fill"] as Array[StringName], "no border")
	# The card's box.
	here.chosen = false
	assert_eq(here.box_colours(), [&"fill", &"edge"] as Array[StringName], "at rest")
	here.chosen = true
	assert_eq(here.box_colours()[1], &"gold", "chosen: a gold border")
	assert_eq(_box(here).border_color, _ui(&"gold"), "as drawn")
	# The foot.
	map.choose(MOSSY)
	_frame(main, 0)
	assert_eq(_colour(map.stage_label), _ui(&"bone"), "the stage is bone")
	assert_eq(_colour(map.risk_label), _ui(&"soft"), "the risk soft")
	await _frames()
	assert_eq(map.tick_drawn.get_area(), 0.0, "a safe stage: no tick")
	map.step_stage(4)
	assert_eq(map.risk(MOSSY, map.stage_shown()), DepthLadder.Risk.DANGEROUS, "setup: dangerous")
	_bars_at(0)
	_frame(main, 0)
	await _frames()
	assert_eq(_colour(map.stage_label), _ui(&"bone"), "dangerous: the stage is bone still")
	assert_eq(_colour(map.risk_label), _ui(&"soft"), "and the word soft")
	assert_eq(map.risk_label.text, "Dangerous", "the word says it")
	assert_gt(map.tick_drawn.get_area(), 0.0, "with the tick")
	assert_gt(map.tick_drawn.position.x, map.risk_label.position.x, "after the word")
	assert_eq(map.tick_colour, _ui(&"bone"), "bone in the whole half")
	_bars_at(2)
	_frame(main, 0)
	await _frames()
	assert_eq(map.tick_colour, UiColours.over(UiColours.BONE, DIM), "dim in the other: it blinks")


# --- R7 ------------------------------------------------------------------------


func test_r7_the_other_windows() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	# The tally in a fight.
	main.ui.windows.open_window(TallyWindow.ID)
	assert_not_null(_fight(main), "setup: a fight")
	var tally: TallyWindow = _content(main, TallyWindow.ID) as TallyWindow
	var heroes: Array[Hero] = sim.party.heroes
	_frame(main, 40)
	tally.open_hero(heroes[0].id)
	_frame(main, 1)
	assert_eq(tally.bars.size(), heroes.size(), "a bar a hero")
	for i: int in heroes.size():
		var tint: StringName = ClassTint.of(heroes[i])
		assert_eq(tally.bars[i].fill, tint, "%s: its bar in its colour" % tint)
		assert_false(tally.bars[i].thin, "%s: a tube" % tint)
	assert_gt(tally.ability_lines.size(), 0, "setup: the first hero's abilities")
	var own: StringName = ClassTint.of(heroes[0])
	for line: Control in tally.ability_lines:
		var found: Array[Node] = line.find_children("*", "UiBar", true, false)
		assert_eq(found.size(), 1, "an ability's bar")
		assert_eq((found[0] as UiBar).fill, own, "in its class's colour")
		assert_false((found[0] as UiBar).thin, "a tube")
	var first: TallyWindow.HeroLine = tally.hero_lines[0] as TallyWindow.HeroLine
	assert_eq(first.box_colours(), [&"mid", &"edge"] as Array[StringName], "an open line")
	var other: TallyWindow.HeroLine = tally.hero_lines[1] as TallyWindow.HeroLine
	assert_eq(other.box_colours(), [&"fill", &"fill"] as Array[StringName], "one at rest")
	# The journal: a gain gold, a loss soft, any other bone; a hero's name its class's colour.
	assert_eq(Journal.TONES[SimEvent.Kind.LEVEL_UP], &"gold", "a level is a gain")
	assert_eq(Journal.TONES[SimEvent.Kind.QUEST_DONE], &"gold", "a quest done too")
	assert_eq(Journal.TONES[SimEvent.Kind.PARTY_WIPED], &"soft", "a wipe is a loss")
	assert_eq(Journal.TONES[SimEvent.Kind.QUEST_MISSED], &"soft", "a quest missed a miss")
	for tone: StringName in Journal.TONES.values():
		assert_true(tone in [&"gold", &"soft"], "gold or soft, no other")
	assert_eq(Journal.FADE_COLOURS, [&"bone", &"soft", &"faint"] as Array[StringName])
	var journal: Journal = main.hud.journal
	main.ui.windows.open_window(UiRoot.JOURNAL)
	var view: JournalView = _content(main, UiRoot.JOURNAL) as JournalView
	var knight: Hero = _hero(main, &"knight")
	# A level gained, as the simulation tells it: the line it writes is gold.
	var level_up := SimEvent.new(SimEvent.Kind.LEVEL_UP, main.simulation.tick, -1, knight.id, 9)
	main.world.sim_event.emit(level_up)
	assert_eq(journal.sentence_of(0), "Knight reached level 9", "setup: the level's line")
	assert_eq(journal.tone_of(0), &"gold", "a level gained is written in gold")
	var wiped := SimEvent.new(SimEvent.Kind.PARTY_WIPED, main.simulation.tick, -1, -1, 0)
	main.world.sim_event.emit(wiped)
	assert_eq(journal.tone_of(0), &"soft", "a wipe in soft")
	assert_string_contains(journal.sentence_of(0), "Beaten", "and its word says so")
	main.ui.advance(STEP)
	assert_eq(view.sentence_colour(0), _ui(&"soft"), "the wipe as shown")
	assert_eq(view.sentence_colour(1), _ui(&"gold"), "the level as shown")
	assert_eq(_colour(view.name_label(1)), _ui(ClassTint.of(knight)), "its hero in its colour")
	assert_eq(view.name_label(1).position.x, 0.0, "at the line's start")
	# A closed journal does not bring its rows up to date; it does as it opens.
	main.ui.windows.close_window(UiRoot.JOURNAL)
	main.ui.advance(STEP)
	journal.announce("Written while it was closed")
	main.ui.advance(STEP)
	assert_ne(view.shown_lines()[0].get_slice("  ", 1), "Written while it was closed", "closed")
	main.ui.windows.open_window(UiRoot.JOURNAL)
	main.ui.advance(STEP)
	assert_eq(view.shown_lines()[0].get_slice("  ", 1), "Written while it was closed", "open")
	journal.announce("The Knight looks about")
	journal.write("The Knight found a thing")
	_frame(main, 0)
	view.refresh()
	assert_eq(journal.tone_of(0), &"gold", "what was gained is gold")
	assert_eq(journal.tone_of(1), &"bone", "any other line is bone")
	assert_eq(journal.count(), journal.lines().size(), "a colour a line")
	assert_eq(view.sentence_colour(0), _ui(&"gold"), "as shown")
	assert_eq(view.sentence_colour(1), _ui(&"bone"), "as shown")
	var named: Label = view.name_label(0)
	assert_true(named.visible, "the hero's name is picked out")
	assert_eq(named.text, knight.def().display_name, "the name alone")
	assert_eq(_colour(named), _ui(ClassTint.of(knight)), "in its class's colour")
	assert_eq(named.position.x, float(UiText.width("The ")), "over its own letters")
	assert_eq(journal.ticker_colour(), &"bone", "the ticker's fresh line is bone")
	# The away story.
	var report := AwayReport.new()
	report.seconds = 7200.0
	report.gold_gained = 1234
	report.area_before = MOSSY
	report.area_after = MOSSY
	report.depth_before = 3
	report.depth_after = 6
	report.wipes = 1
	report.quests_done = 4
	report.quests_missed = 2
	report.levels_gained[knight.id] = 2
	var by_label: Dictionary[String, AwayStory.Row] = {}
	var old_names: Array[StringName] = []
	for row: AwayStory.Row in AwayStory.rows(report, sim.party):
		by_label[row.label] = row
		for used: StringName in [row.colour, row.label_colour]:
			if UiColours.OLD.has(used) and not UiColours.NAMES.has(used):
				old_names.append(used)
	assert_eq(old_names, [] as Array[StringName], "no old colour in the story")
	assert_eq(by_label["Gold"].colour, &"gold", "gold gained")
	assert_eq(by_label["Quests done"].colour, &"gold", "quests done: a gain")
	assert_eq(by_label["Quests missed"].colour, &"soft", "quests missed: soft, its word says so")
	assert_eq(by_label["Wipes"].colour, &"soft", "wipes: soft")
	var levels: AwayStory.Row = by_label[knight.def().display_name]
	assert_eq(levels.colour, &"gold", "levels gained")
	assert_eq(levels.label_colour, ClassTint.of(knight), "the hero's name its class's")
	var away := AwayWindow.new(report, sim.party)
	add_child_autofree(away)
	for i: int in away.labels.size():
		if away.labels[i].text == knight.def().display_name:
			assert_eq(_colour(away.labels[i]), _ui(ClassTint.of(knight)), "on the window too")
			assert_eq(_colour(away.values[i]), _ui(&"gold"), "its levels gold")
	# Orders: the chosen option is a lit button.
	main.ui.windows.open_window(UiRoot.ORDERS)
	var orders: OrdersPanel = _content(main, UiRoot.ORDERS) as OrdersPanel
	_frame(main, 0)
	for order: int in orders.choice_buttons.size():
		var lit: int = 0
		for button: UiButton in orders.choice_buttons[order]:
			assert_true(button.toggle_mode, "a button that can draw lit")
			lit += 1 if button.lit else 0
		assert_eq(lit, 1, "%s: one option lit" % OrdersPanel.ORDER_NAMES[order])
		assert_eq(_colour(orders.name_labels[order]), _ui(&"soft"), "its name soft")
		assert_eq(_colour(orders.line_labels[order]), _ui(&"bone"), "what it means bone")
	# Help: each key in a key cap.
	main.ui.windows.open_window(UiRoot.HELP)
	var help: HelpPanel = _content(main, UiRoot.HELP) as HelpPanel
	await _frames()
	assert_eq(help.key_count(), KeyBook.entries().size(), "every key of the table")
	var window: Rect2 = main.ui.windows.window(UiRoot.HELP).get_global_rect()
	for index: int in help.key_count():
		var key: Label = help.key_label(index)
		var cap: Rect2 = help.cap_rect(index)
		assert_eq(_colour(key), _ui(&"soft"), "%s: a cap's letters are soft" % key.text)
		var ink := Rect2(key.position, Vector2(WindowText.ink(key), UiText.LINE_HEIGHT))
		ink.position.y += UiText.ASCENT - UiText.CAP_HEIGHT
		ink.size.y = UiText.CAP_HEIGHT
		var face: Rect2 = cap.grow_individual(-1.0, -1.0, -1.0, -2.0)
		assert_true(face.encloses(ink), "%s: its letters inside its cap" % key.text)
		var on_window: Rect2 = cap
		on_window.position += key.get_parent_control().get_global_rect().position
		assert_true(window.encloses(on_window), "%s: the cap is on the window" % key.text)
		if index > 0 and help.key_label(index - 1).position.x == key.position.x:
			var above: Rect2 = help.cap_rect(index - 1)
			assert_lt(above.end.y, cap.position.y, "%s: clear of the cap above" % key.text)
