class_name TalentPoints
extends RefCounted
## What every hero window's Talents tab has, whichever tree it shows ([HeroTalentsTab] for a
## class with paths, [HeroAbilitiesTab] for one with four abilities): the top row and the paragon
## medallions under the tree, and the question the top row asks.
##
## The top row holds the unspent talent points in large letters ([code]2 points to spend[/code]),
## or the level that brings the next ([code]Next point at level 6[/code]), with the
## [code]Reset[/code] button at the right (its price on it, and why it cannot be used beside it
## when it cannot). While a question is asked ([enum Ask]) it takes the place of the points and the
## button, with its two answers: [code]Reset the Knight's tree for 120 gold?[/code] answered
## [code]Reset[/code] or [code]Not yet[/code], [code]Learn Fireball?[/code] answered
## [code]Learn[/code] or [code]Not yet[/code]. The tab that owns it connects the buttons, says
## when to ask and when to forget, and calls [method show_top] and [method show_paragon] when what
## they read has changed. Its controls are children of the tab ([member top_row] until a hero
## window moves it above what scrolls).

## What the top row is asking, if anything: a reset, or to learn a node ([member asked_node]).
enum Ask { NOTHING, RESET, LEARN }

## The top row's height: the points in letters twice the UI font's size.
const TOP_HEIGHT: float = UiText.LINE_HEIGHT * 2.0
## The points' letters, as a multiple of the UI font's size.
const POINTS_SCALE: int = 2
## How far down the tree starts: the top row.
const ROW_HEIGHT: float = TOP_HEIGHT
## UI pixels between the tree's foot and the paragon medallions.
const PARAGON_GAP: float = 9.0
## UI pixels between two things on a row, and between two medallions.
const ROW_GAP: float = 8.0
const PARAGON_CELL_GAP: float = 8.0
## Where a line of words stands in the top row: in its middle.
const LINE_Y: float = floorf((TOP_HEIGHT - UiText.LINE_HEIGHT) / 2.0)
## The answer that sends each question.
const ANSWERS: Dictionary[Ask, String] = {Ask.RESET: "Reset", Ask.LEARN: "Learn"}
## A level past the one that earns any class its last talent point.
const FAR_LEVEL: int = 1000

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

var _simulation: Simulation
var _hero_id: int = -1
var _host: Control
var _width: float = 0.0
var _middle: float = 0.0
var _paragon_y: float = 0.0


## The parts of hero [param hero_id]'s tab [param host], [param width] UI pixels wide: the top row
## is made and put at the tab's top; the medallions wait for [method build_paragon].
func _init(simulation: Simulation, hero_id: int, width: float, host: Control) -> void:
	_simulation = simulation
	_hero_id = hero_id
	_host = host
	_width = width
	_middle = floorf((TOP_HEIGHT - UiTheme.BUTTON_HEIGHT) / 2.0)
	_build_top_row()


## Makes the medallions and the paragon points' line and puts them on the tab, their band at
## [param y].
func build_paragon(y: float) -> void:
	paragon_label = WindowText.label("Paragon", "", &"steel")
	paragon_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_host.add_child(paragon_label)
	var stats: Array[StringName] = Content.training_ids()
	for i: int in stats.size():
		var cell := ParagonCell.new(stats[i], i)
		cell.medallion.clicked.connect(spend_paragon.bind(i))
		_host.add_child(cell)
		paragon_cells.append(cell)
	place_paragon(y)


## Puts the medallions' band at [param y] on the tab: the paragon points' line beside them.
func place_paragon(y: float) -> void:
	_paragon_y = y
	paragon_label.position = Vector2(0, y + floorf((TalentNode.SLOT.y - UiText.LINE_HEIGHT) / 2.0))
	for cell: ParagonCell in paragon_cells:
		cell.position = Vector2(cell.position.x, y)


## Asks before a fresh start of [param hero], at its price now.
func ask_reset(hero: Hero) -> void:
	asked = Ask.RESET
	asked_price = Simulation.reset_price(hero)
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
	if _simulation.party.gold < Simulation.reset_price(hero):
		return "Not enough gold"
	return ""


## True when the reset asked about can still be had at the price the question named.
func reset_still_stands(hero: Hero) -> bool:
	return Simulation.reset_price(hero) == asked_price and reset_reason(hero).is_empty()


## The top row's points line for [param hero], whose tree has [param all] nodes:
## [code]2 points to spend[/code], or with none [code]All 23 learned[/code],
## [code]No points left[/code] or [code]Next point at level 6[/code].
static func points_text(hero: Hero, all: int) -> String:
	var points: int = hero.talent_points()
	if points > 0:
		return "%d point%s to spend" % [points, "" if points == 1 else "s"]
	if hero.talents().size() >= all:
		return "All %d learned" % all
	if TalentRules.points_at(hero.def(), hero.level) >= most_points(hero.def()):
		return "No points left"
	return "Next point at level %d" % next_paying_level(hero)


## Every talent point a hero of [param class_def] earns: the points stop at a level far below
## [constant FAR_LEVEL].
static func most_points(class_def: HeroClassDef) -> int:
	return TalentRules.points_at(class_def, FAR_LEVEL)


## The level that earns a hero of [param class_def] its last talent point; paragon points come
## after it.
static func last_paying_level(class_def: HeroClassDef) -> int:
	var most: int = most_points(class_def)
	var level: int = 1
	while level < FAR_LEVEL and TalentRules.points_at(class_def, level) < most:
		level += 1
	return level


## The first level above [param hero]'s that earns it a talent point.
static func next_paying_level(hero: Hero) -> int:
	var level: int = hero.level + 1
	while level < FAR_LEVEL and not TalentRules.level_pays(hero.def(), level):
		level += 1
	return level


## The top row for [param hero]: the points line ([param text], the palette colour
## [param colour]) and the reset, or the question asked and its answers.
func show_top(hero: Hero, text: String, colour: StringName) -> void:
	if points_label.text != text:
		points_label.text = text
	points_label.size = Vector2(
		UiText.width(text, true) * POINTS_SCALE, UiText.LINE_HEIGHT * POINTS_SCALE
	)
	WindowText.set_colour(points_label, colour)
	var price: String = "Reset %s" % UiFormat.group_thousands(Simulation.reset_price(hero))
	if reset_button.text != price:
		reset_button.text = price
		WindowText.fit_button(reset_button)
	var why: String = reset_reason(hero)
	reset_button.disabled = not why.is_empty()
	_show(reset_reason_label, why, &"slate")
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
	_show(ask_label, _question(hero), &"yellow")
	not_yet_button.position = Vector2(_width - not_yet_button.size.x, _middle)
	choose_button.position = Vector2(
		not_yet_button.position.x - ROW_GAP - choose_button.size.x, _middle
	)
	ask_label.position = Vector2(choose_button.position.x - ROW_GAP - ask_label.size.x, LINE_Y)


## The medallions for [param hero], shown once it has paragon points or ranks, with the points
## waiting beside them or when they come. Returns the tab's height: [param base] without the
## medallions, down to their foot with them.
func show_paragon(hero: Hero, base: float) -> float:
	var earned_all: bool = TalentRules.points_at(hero.def(), hero.level) >= most_points(hero.def())
	var text: String = "Paragon points come after level %d" % last_paying_level(hero.def())
	var colour: StringName = &"steel"
	var ranks: int = 0
	for cell: ParagonCell in paragon_cells:
		ranks += hero.paragon_rank(Content.training(cell.id).stat)
	if earned_all:
		var points: int = hero.paragon_points()
		text = "%d paragon point%s" % [points, "" if points == 1 else "s"]
		colour = &"yellow" if points > 0 else &"steel"
	_show(paragon_label, text, colour)
	var shown: bool = hero.paragon_points() > 0 or ranks > 0
	paragon_label.visible = shown
	var x: float = paragon_label.size.x + PARAGON_CELL_GAP * 2.0
	for cell: ParagonCell in paragon_cells:
		cell.visible = shown
		cell.show_hero(hero)
		cell.position.x = x
		x += cell.size.x + PARAGON_CELL_GAP
	if not shown:
		return base
	return _paragon_y + paragon_cells[0].size.y if not paragon_cells.is_empty() else _paragon_y


## Draws the line between the tree and the medallions on the tab, while they show.
func draw_rule() -> void:
	if paragon_label.visible:
		var line_y: float = _paragon_y - ceilf(PARAGON_GAP / 2.0)
		_host.draw_rect(Rect2(0, line_y, _width, 1), Palette.color(&"dusk"))


## Runs the medallions' pulses and flashes on by [param delta] seconds.
func advance(delta: float) -> void:
	for cell: ParagonCell in paragon_cells:
		cell.advance(delta)


## Puts one of the hero's paragon points into the stat of cell [param index] (0-based), if it has
## one and the tab shows. A click on the medallion and the number keys call it.
func spend_paragon(index: int) -> void:
	var hero: Hero = _simulation.party.hero(_hero_id) if _simulation != null else null
	if hero == null or index < 0 or index >= paragon_cells.size():
		return
	# A press reaching a cell while the tab is hidden does nothing.
	if hero.paragon_points() <= 0 or not _host.is_visible_in_tree():
		return
	_simulation.spend_paragon(hero.id, Content.training(paragon_cells[index].id).stat)


## Starts the flash of the cell of stat position [param index] (a point just went in).
func flash_paragon(index: int) -> void:
	if index >= 0 and index < paragon_cells.size():
		paragon_cells[index].start_flash()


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
			tip.attach(control, text)


func _choose_tip() -> String:
	if asked == Ask.LEARN:
		return "Spend a talent point on it."
	return "Give every node back for the gold named."


## The question asked, in words.
func _question(hero: Hero) -> String:
	if asked == Ask.LEARN:
		var ability: AbilityDef = Content.ability(asked_node)
		var named: String = ability.display_name if ability != null else _augment_name(asked_node)
		return "Learn %s?" % named
	var gold: String = UiFormat.group_thousands(Simulation.reset_price(hero))
	return "Reset the %s's tree for %s gold?" % [hero.def().display_name, gold]


## The name of augment node [param node_id] ([code]<ability id>.<augment id>[/code]).
static func _augment_name(node_id: StringName) -> String:
	var parts: PackedStringArray = String(node_id).split(".")
	var ability: AbilityDef = Content.ability(StringName(parts[0])) if parts.size() == 2 else null
	if ability == null:
		return String(node_id)
	for each: AugmentDef in ability.augments:
		if each.id == StringName(parts[1]):
			return each.display_name
	return String(node_id)


func _build_top_row() -> void:
	top_row = Control.new()
	top_row.name = "TopRow"
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.size = Vector2(_width, TOP_HEIGHT)
	_host.add_child(top_row)
	points_label = WindowText.label("Points", "", &"yellow", true)
	points_label.add_theme_font_size_override(&"font_size", UiText.SIZE * POINTS_SCALE)
	points_label.mouse_filter = Control.MOUSE_FILTER_PASS
	top_row.add_child(points_label)
	reset_button = WindowText.button("Reset", "Reset")
	top_row.add_child(reset_button)
	reset_reason_label = _label("ResetReason", &"slate")
	ask_label = _label("Ask", &"yellow")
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
