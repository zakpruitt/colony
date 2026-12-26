class_name TalentPoints
extends RefCounted
## What a hero window's Talents tab ([HeroAbilitiesTab]) has besides its four columns: the top row
## and the paragon medallions under the columns, and the question the top row asks.
##
## The paragon band, once the hero has paragon points or ranks, stands under the lowest node: a
## rule across the page, the points' line centred under it ([code]7 paragon points[/code]), and
## the medallions in one row centred under that ([constant RULE_GAP], [constant LINE_GAP],
## [constant CELLS_GAP], [constant PARAGON_CELL_GAP]). A click on a medallion puts a point in, ten
## ([constant AT_ONCE]) with Shift held, and its tip says so while the hero has more than one.
##
## The top row, a button tall, holds the unspent talent points in bold [code]gold[/code] at the
## font's one size ([code]2 points to spend[/code]), with none the paragon points waiting under the
## tree ([code]10 paragon points to spend, below[/code]), or with none of either, in
## [code]soft[/code], the level that brings the next ([code]Next point at level 6[/code]). At its
## right is an ordinary [code]Reset[/code] button (its price on it, and why it cannot be used beside
## it when it cannot). When
## a point is spent while the row shows, the number rolls down to its new value over [constant
## AbilityNode.BOUGHT_SECONDS] ([method shown_points]). While a question is asked ([enum Ask]) it
## takes the place of the points and the button, with its two answers: [code]Take back the Knight's
## talents for 2,500 gold? Paragon points stay.[/code] answered [code]Reset[/code] or [code]Not
## yet[/code], [code]Learn Fireball?[/code] answered [code]Learn[/code] or [code]Not yet[/code]. The
## tab that owns it
## connects the buttons, says when to ask and when to forget, and calls [method show_top] and
## [method show_paragon] when what they read has changed. Its controls are children of the tab
## ([member top_row] until a hero window moves it above what scrolls).

## What the top row is asking, if anything: a reset, or to learn a node ([member asked_node]).
enum Ask { NOTHING, RESET, LEARN }

## The top row's height: a button's.
const TOP_HEIGHT: float = UiTheme.BUTTON_HEIGHT
## How far down the tree starts: the top row.
const ROW_HEIGHT: float = TOP_HEIGHT
## UI pixels from the lowest node to the rule over the paragon band, from the rule to the points'
## line, and from the line to the medallions.
const RULE_GAP: float = 12.0
const LINE_GAP: float = 10.0
const CELLS_GAP: float = 6.0
## UI pixels between two things on a row, and between two medallions.
const ROW_GAP: float = 8.0
const PARAGON_CELL_GAP: float = 16.0
## The paragon points a click or a number key with Shift held puts in at once.
const AT_ONCE: int = 10
## The soft line of a medallion's tip while the hero has more than one point.
const SHIFT_TIP: String = "Shift: ten at once"
## Where a line of words stands in the top row: in its middle.
const LINE_Y: float = floorf((TOP_HEIGHT - UiText.LINE_HEIGHT) / 2.0)
## The answer that sends each question.
const ANSWERS: Dictionary[Ask, String] = {Ask.RESET: "Reset", Ask.LEARN: "Learn"}

## The top row (the points and the reset, or the question and its answers).
var top_row: Control
## The line of unspent talent points, or the level of the next, in large letters.
var points_label: Label
## The fresh start's button, its price on it, and why it cannot be used.
var reset_button: UiButton
var reset_reason_label: Label
## The question asked, and its two answers.
var ask_label: Label
var choose_button: UiButton
var not_yet_button: UiButton
## The paragon points waiting ([code]3 paragon points[/code], or when they come), and one
## medallion per stat.
var paragon_label: Label
var paragon_cells: Array[ParagonCell] = []
## The question asked now, the price a reset question named (if it changes, the question goes)
## and the node a learn question names.
var asked: Ask = Ask.NOTHING
var asked_price: int = 0
var asked_node: StringName = &""

## How many times the points line was worded: once a change of the number it shows.
var points_worded: int = 0
var _simulation: Simulation
var _hero_id: int = -1
var _host: Control
var _width: float = 0.0
var _middle: float = 0.0
## Where the rule over the paragon band and its medallions stand, in the tab's pixels.
var _rule_y: float = 0.0
var _paragon_y: float = 0.0
## The points the line shows, and the roll to a new number: where it started, where it goes and
## the seconds of it left.
var _shown: float = -1.0
var _roll_from: float = 0.0
var _roll_to: float = 0.0
var _roll_left: float = 0.0
## What the line words besides the number: the hero, and how many nodes its tree has.
var _hero: Hero
var _all: int = 0


## The parts of hero [param hero_id]'s tab [param host], [param width] UI pixels wide: the top row
## is made and put at the tab's top; the medallions wait for [method build_paragon].
func _init(simulation: Simulation, hero_id: int, width: float, host: Control) -> void:
	_simulation = simulation
	_hero_id = hero_id
	_host = host
	_width = width
	_middle = floorf((TOP_HEIGHT - UiTheme.BUTTON_HEIGHT) / 2.0)
	_build_top_row()


## Makes the medallions and the paragon points' line and puts them on the tab, their band under
## the lowest node, whose foot is at [param y].
func build_paragon(y: float) -> void:
	paragon_label = WindowText.label("Paragon", "", UiColours.SOFT)
	paragon_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_host.add_child(paragon_label)
	var stats: Array[StringName] = Content.training_ids()
	for i: int in stats.size():
		var cell := ParagonCell.new(stats[i], i)
		cell.medallion.clicked.connect(_on_medallion.bind(i))
		_host.add_child(cell)
		paragon_cells.append(cell)
	place_paragon(y)


## Puts the paragon band under the lowest node, whose foot is at [param y] on the tab: the rule,
## the points' line under it and the medallions in a row under that, centred on the tab's width.
func place_paragon(y: float) -> void:
	_rule_y = y + RULE_GAP
	var line_y: float = _rule_y + 1.0 + LINE_GAP
	paragon_label.position = Vector2(paragon_label.position.x, line_y)
	_paragon_y = line_y + UiText.LINE_HEIGHT + CELLS_GAP
	var wide: float = -PARAGON_CELL_GAP
	for cell: ParagonCell in paragon_cells:
		wide += cell.size.x + PARAGON_CELL_GAP
	var x: float = floorf((_width - wide) / 2.0)
	for cell: ParagonCell in paragon_cells:
		cell.position = Vector2(x, _paragon_y)
		x += cell.size.x + PARAGON_CELL_GAP


## Asks before a fresh start of [param hero], at its price now.
func ask_reset(hero: Hero) -> void:
	asked = Ask.RESET
	asked_price = Training.reset_price(hero)
	asked_node = &""


## Asks before learning node [param node_id].
func ask_learn(node_id: StringName) -> void:
	asked = Ask.LEARN
	asked_node = node_id
	asked_price = 0


## Forgets the question asked, unanswered.
func forget() -> void:
	asked = Ask.NOTHING
	asked_node = &""


## Why [param hero] cannot have a fresh start now ([code]Nothing to reset[/code],
## [code]In a fight[/code], [code]Not enough gold[/code]), or "" when it can.
func reset_reason(hero: Hero) -> String:
	if hero.talents().is_empty():
		return "Nothing to reset"
	if _simulation.expedition.battle != null:
		return "In a fight"
	if _simulation.party.gold < Training.reset_price(hero):
		return "Not enough gold"
	return ""


## True when the reset asked about can still be had at the price the question named.
func reset_still_stands(hero: Hero) -> bool:
	return Training.reset_price(hero) == asked_price and reset_reason(hero).is_empty()


## The top row's points line for [param hero], whose tree has [param all] nodes, showing
## [param points] to spend: [code]2 points to spend[/code], or with none
## [code]10 paragon points to spend, below[/code], [code]All 23 learned[/code], [code]No points
## left[/code] or [code]Next point at level 6[/code].
static func points_text(hero: Hero, all: int, points: int) -> String:
	if points > 0:
		return "%d point%s to spend" % [points, "" if points == 1 else "s"]
	var below: int = hero.paragon.points()
	if below > 0:
		return "%d paragon point%s to spend, below" % [below, "" if below == 1 else "s"]
	if hero.talents().size() >= all:
		return "All %d learned" % all
	if earned_all(hero):
		return "No points left"
	return "Next point at level %d" % next_paying_level(hero.level)


## True once [param hero] has earned every talent point it ever will: paragon points come next.
static func earned_all(hero: Hero) -> bool:
	return AbilityTree.points_at(hero.level) >= most_points()


## Every talent point a hero of any class earns.
static func most_points() -> int:
	return AbilityTree.points_at(last_paying_level())


## The level that earns a hero of any class its last talent point; paragon points come after it.
static func last_paying_level() -> int:
	return AbilityTree.last_paying_level()


## The first level above [param level_number] that earns a talent point, while any is to come.
static func next_paying_level(level_number: int) -> int:
	return AbilityTree.next_paying_level(level_number)


## The top row for [param hero], whose tree has [param all] nodes: the points line and the
## reset, or the question asked and its answers. With [param felt] a point spent rolls the
## number down to its new value; points gained, or any change unfelt, show at once.
func show_top(hero: Hero, all: int, felt: bool) -> void:
	_hero = hero
	_all = all
	var points: float = float(hero.talent_points())
	var heading: float = _roll_to if _roll_left > 0.0 else _shown
	if not felt or _shown < 0.0 or points > heading:
		_shown = points
		_roll_left = 0.0
	elif points < heading:
		_roll_from = _shown
		_roll_to = points
		_roll_left = AbilityNode.BOUGHT_SECONDS
	_word_points()
	var price: String = "Reset: %s gold" % UiFormat.group_thousands(Training.reset_price(hero))
	if reset_button.text != price:
		reset_button.text = price
		WindowText.fit_button(reset_button)
	var why: String = reset_reason(hero)
	reset_button.disabled = not why.is_empty()
	_show(reset_reason_label, why, UiColours.FAINT)
	var asking_now: bool = asked != Ask.NOTHING
	for control: Control in [ask_label, choose_button, not_yet_button]:
		control.visible = asking_now
	for control: Control in [reset_button, reset_reason_label, points_label]:
		control.visible = not asking_now
	reset_button.position = Vector2(_width - reset_button.size.x, _middle)
	reset_reason_label.position = Vector2(
		reset_button.position.x - ROW_GAP - reset_reason_label.size.x, LINE_Y
	)
	if not asking_now:
		return
	if choose_button.text != ANSWERS[asked]:
		choose_button.text = ANSWERS[asked]
	WindowText.fit_button(choose_button)
	_show(ask_label, _question(hero), UiColours.GOLD)
	not_yet_button.position = Vector2(_width - not_yet_button.size.x, _middle)
	choose_button.position = Vector2(
		not_yet_button.position.x - ROW_GAP - choose_button.size.x, _middle
	)
	ask_label.position = Vector2(choose_button.position.x - ROW_GAP - ask_label.size.x, LINE_Y)


## The medallions for [param hero], shown once it has paragon points or ranks, with the points
## waiting over them or when they come. Returns the tab's height: [param base] without the
## medallions, down to their foot with them.
func show_paragon(hero: Hero, base: float) -> float:
	var text: String = "Paragon points come after level %d" % last_paying_level()
	var colour: StringName = UiColours.SOFT
	if earned_all(hero):
		var points: int = hero.paragon.points()
		text = "%d paragon point%s" % [points, "" if points == 1 else "s"]
		colour = UiColours.GOLD if points > 0 else UiColours.SOFT
	_show(paragon_label, text, colour)
	paragon_label.position.x = floorf((_width - paragon_label.size.x) / 2.0)
	var shown: bool = _paragon_shown(hero)
	paragon_label.visible = shown
	for cell: ParagonCell in paragon_cells:
		cell.visible = shown
		cell.show_hero(hero)
	return height_for(hero, base)


## The tab's height for [param hero], whatever it shows now: [param base] without the
## medallions, down to their foot once the hero has paragon points or ranks.
func height_for(hero: Hero, base: float) -> float:
	if not _paragon_shown(hero):
		return base
	return _paragon_y + paragon_cells[0].size.y if not paragon_cells.is_empty() else _paragon_y


## True once [param hero] has paragon points or ranks: its medallions show.
func _paragon_shown(hero: Hero) -> bool:
	if hero.paragon.points() > 0:
		return true
	for cell: ParagonCell in paragon_cells:
		if hero.paragon.rank(Content.training(cell.id).stat) > 0:
			return true
	return false


## The line between the tree and the medallions, across the tab, in its pixels: empty while they
## do not show. The tab paints it.
func rule() -> Rect2:
	if not paragon_label.visible:
		return Rect2()
	return Rect2(0, _rule_y, _width, 1)


## Runs the medallions' pulses and flashes, and the points' roll, on by [param delta] seconds.
func advance(delta: float) -> void:
	for cell: ParagonCell in paragon_cells:
		cell.advance(delta)
	if _roll_left <= 0.0:
		return
	_roll_left -= delta
	if _roll_left <= 0.0001:
		_roll_left = 0.0
	var gone: float = 1.0 - _roll_left / AbilityNode.BOUGHT_SECONDS
	var was: int = roundi(_shown)
	_shown = lerpf(_roll_from, _roll_to, gone)
	if roundi(_shown) != was:
		_word_points()


## Ends a roll under way at once: the line at the hero's number.
func settle() -> void:
	if _roll_left <= 0.0:
		return
	_roll_left = 0.0
	_shown = _roll_to
	_word_points()


## The points the line shows now: the hero's, or while it rolls, between the number it had and
## its new one.
func shown_points() -> float:
	return _shown


## Words the points line from the number shown: bold gold with a point of either kind, soft without.
func _word_points() -> void:
	if _hero == null:
		return
	var whole: int = roundi(_shown)
	points_worded += 1
	WindowText.set_text(points_label, points_text(_hero, _all, whole))
	var some: bool = whole > 0 or _hero.paragon.points() > 0
	WindowText.set_colour(points_label, UiColours.GOLD if some else UiColours.SOFT)


## Puts [param count] of the hero's paragon points (as many as it has, up to that) into the stat of
## cell [param index] (0-based), if it has one and the tab shows. A click on the medallion and the
## number keys call it.
func spend_paragon(index: int, count: int = 1) -> void:
	var hero: Hero = _simulation.party.hero(_hero_id) if _simulation != null else null
	if hero == null or index < 0 or index >= paragon_cells.size():
		return
	# A press reaching a cell while the tab is hidden does nothing.
	if hero.paragon.points() <= 0 or not _host.is_visible_in_tree():
		return
	var stat: TrainingDef.Stat = Content.training(paragon_cells[index].id).stat
	_simulation.training.spend_paragon(hero.id, stat, count)


## A click on the medallion of cell [param index]: a point, or [constant AT_ONCE] with Shift held.
func _on_medallion(index: int) -> void:
	var shifted: bool = paragon_cells[index].medallion.shift_held
	spend_paragon(index, AT_ONCE if shifted else 1)


## Gives the top row's and the medallions' controls their tooltips, the points line
## [param points_tip].
func add_tips(tip: UiTip, points_tip: String) -> void:
	tip.attach(reset_button, "A fresh start gives every talent point back, for gold.")
	tip.attach(choose_button, _choose_tip)
	tip.attach(not_yet_button, "Keep the tree as it is.")
	tip.attach(points_label, points_tip)
	tip.attach(paragon_label, "Paragon points come with every level once the tree is earned.")
	for cell: ParagonCell in paragon_cells:
		var def: TrainingDef = Content.training(cell.id)
		var text: String = (
			"Put a paragon point into %s: %s."
			% [def.display_name, UiFormat.lower_first(def.description).trim_suffix(".")]
		)
		for control: Control in [cell.medallion, cell.name_label, cell.total_label]:
			tip.attach(control, text, "", _shift_tip)


## A medallion's soft line: [constant SHIFT_TIP] while the hero has more than one point.
func _shift_tip() -> String:
	var hero: Hero = _simulation.party.hero(_hero_id) if _simulation != null else null
	return SHIFT_TIP if hero != null and hero.paragon.points() > 1 else ""


func _choose_tip() -> String:
	if asked == Ask.LEARN:
		return "Spend a talent point on it."
	return "Give every node back for the gold named."


## The question asked, in words.
func _question(hero: Hero) -> String:
	if asked == Ask.LEARN:
		return "Learn %s?" % HeroAbilitiesTab.node_name(asked_node)
	var gold: String = UiFormat.group_thousands(Training.reset_price(hero))
	var talents: String = "Take back the %s's talents" % hero.def().display_name
	return "%s for %s gold? Paragon points stay." % [talents, gold]


func _build_top_row() -> void:
	top_row = Control.new()
	top_row.name = "TopRow"
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.size = Vector2(_width, TOP_HEIGHT)
	_host.add_child(top_row)
	points_label = WindowText.label("Points", "", UiColours.GOLD, true)
	points_label.position = Vector2(0, LINE_Y)
	points_label.mouse_filter = Control.MOUSE_FILTER_PASS
	top_row.add_child(points_label)
	reset_button = WindowText.button("Reset", "Reset")
	top_row.add_child(reset_button)
	reset_reason_label = _label("ResetReason", UiColours.FAINT)
	ask_label = _label("Ask", UiColours.GOLD)
	choose_button = WindowText.button("Choose", "Reset")
	top_row.add_child(choose_button)
	not_yet_button = WindowText.button("NotYet", "Not yet")
	top_row.add_child(not_yet_button)


func _label(label_name: String, colour: StringName) -> Label:
	var made: Label = WindowText.label(label_name, "", colour)
	top_row.add_child(made)
	return made


func _show(label: Label, text: String, colour: StringName) -> void:
	WindowText.set_text(label, text)
	WindowText.set_colour(label, colour)
