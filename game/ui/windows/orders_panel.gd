class_name OrdersPanel
extends WindowContent
## The party's orders: one row per order, its name bold in a column, a button per choice with the
## one in force lit, and what that choice means in a full sentence above them, in
## [code]soft[/code]; with the mouse on a choice the sentence is that choice's, and back as the
## mouse leaves. A hairline parts two rows. Choices share the width equally, so a
## change lights a button and moves nothing. It is the content of the Orders window ([kbd]O[/kbd],
## its button on the button bar, or a click on a held guardian's goal); it never pauses the game.
##
## It reads the orders from the simulation each time it is advanced, so a loaded save shows the
## saved orders; a click sends [method Simulation.set_pace],
## [method Simulation.set_guardian_order] or [method Simulation.set_side_paths], and the choice
## is lit at once, before the simulation applies it on its next step. From that step on each row
## lights the simulation's own value again, whatever it holds.

## The rows, in order: [constant PartyOrders.PACE], [constant PartyOrders.GUARDIANS], then
## [constant PartyOrders.SIDE_PATHS].
const ORDER_NAMES: Array[String] = ["Pace", "Guardians", "Side paths"]
## The name of each pace, guardian order and side path order, by value: [enum Expedition.Pace],
## [enum Expedition.GuardianOrder] and [enum Expedition.SidePaths].
const PACE_NAMES: Array[String] = ["Cautious", "Steady", "Bold"]
const GUARDIAN_NAMES: Array[String] = ["Challenge", "Hold"]
const SIDE_PATH_NAMES: Array[String] = ["Explore", "Press on"]
## Each order's choices, by order.
const CHOICE_NAMES: Array[Array] = [PACE_NAMES, GUARDIAN_NAMES, SIDE_PATH_NAMES]
## Each choice explained in one full sentence, by order then value: the line over its row.
const LINES: Array[Array] = [
	[
		"Cautious: the party rests when any hero drops below 80% health.",
		"Steady: the party rests when any hero drops below 60% health.",
		"Bold: the party rests only when a hero drops below 40% health.",
	],
	[
		"Challenge: the party fights each guardian that blocks its way.",
		"Hold: the party keeps away from living guardians until told.",
	],
	[
		"The party takes every side path it can open.",
		"The party walks past every gate it meets.",
	],
]
## Each choice's tooltip, by order then value: one plain sentence.
const TIPS: Array[Array] = [
	[
		"Safest: the party rests when any hero drops below 80% health.",
		"The usual: the party rests when any hero drops below 60% health.",
		"Fastest but riskier: the party rests only when a hero drops below 40% health.",
	],
	[
		"The party fights each guardian that blocks its way on.",
		"The party stays away from living guardians and keeps hunting until told.",
	],
	[
		"The party turns onto each side path whose gate one of its heroes can open.",
		"The party keeps to the main course and leaves every gate closed.",
	],
]
const TITLE: String = "Party orders"
## The width of an order's name column, and of the line explaining its choice, in UI pixels.
const NAME_WIDTH: int = 72
const LINE_WIDTH: int = 360
## The pixels between a row's name, its choices and its line; between two choices; above and
## below each hairline.
const COLUMN_GAP: int = 8
const CHOICE_GAP: int = 4
const ROW_GAP: int = 3

## A button per choice, by order then value, as [enum Expedition.Pace],
## [enum Expedition.GuardianOrder] and [enum Expedition.SidePaths] number them.
var choice_buttons: Array[Array] = []
## Each row's name ("Pace", "Guardians", "Side paths") and the line explaining its current
## choice.
var name_labels: Array[Label] = []
var line_labels: Array[Label] = []
## The hairline between each two rows.
var rules: Array[ColorRect] = []

var _simulation: Simulation
## A choice asked for that the simulation has not applied yet (it applies on its next step), by
## order; -1 when none.
var _asked: Array[int] = [-1, -1, -1]
## The simulation's tick when the last choice was asked for: once it has stepped past it, the
## simulation's own values are shown, whatever they are.
var _asked_tick: int = 0
## The choice the mouse is on, by order; -1 when none.
var _pointed: Array[int] = [-1, -1, -1]


class OrderCard:
	extends UiButton
	const Landscape = preload("res://game/ui/windows/hero_landscape.gd")
	const EMBLEMS: Array[Array] = [
		[
			"..#...#..",
			".###.###.",
			"#########",
			"#########",
			".#######.",
			"..#####..",
			"...###...",
			"....#...."
		],
		[
			"#.......#",
			"##.....##",
			".##...##.",
			"..##.##..",
			"...###...",
			".#.###.#.",
			"..##.##..",
			".##...##.",
			"#..#.#..#"
		],
		[
			"....#...#",
			"...######",
			"....#...#",
			"#...#....",
			"######...",
			"#...#....",
			"....#....",
			"....#....",
			"...###..."
		],
		[
			"....#....",
			"..#####..",
			"#########",
			"#...#...#",
			"#...#...#",
			".#..#..#.",
			"..#.#.#..",
			"...###...",
			"....#...."
		],
		[
			".....#...",
			".....##..",
			".....###.",
			"#########",
			"#########",
			".....###.",
			".....##..",
			".....#..."
		],
	]
	var _picture: Control
	var _sign := Control.new()
	var _order: int
	var _value: int

	func _init(words: String, order: int, value: int) -> void:
		super(words)
		_order = order
		_value = value
		custom_minimum_size.y = 70
		_picture = Landscape.new(UiColours.SOFT, [value, 0, 3][order] as int)
		add_child(_picture)
		_picture.position = Vector2(2, 2)
		_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_picture.add_child(_sign)
		_sign.draw.connect(_emblem)
		resized.connect(_fit_picture)

	func _fit_picture() -> void:
		_picture.size = Vector2(size.x - 4, 46)

	func name_rect() -> Rect2:
		var box: Rect2 = super.name_rect()
		box.position.y = size.y - 17
		return box

	func _draw() -> void:
		super._draw()
		_sign.queue_redraw()

	func _emblem() -> void:
		var x: float = floorf(_picture.size.x / 2)
		var lift: int = -1 if is_held() else (2 if is_hovered() else 0)
		var light: Color = UiColours.colour(UiColours.GOLD if lit else UiColours.BONE)
		var dark: Color = UiColours.colour(UiColours.FILL)
		var index: int = 0
		if _order == PartyOrders.GUARDIANS:
			index = 1 if _value == Expedition.GuardianOrder.CHALLENGE else 3
		elif _order == PartyOrders.SIDE_PATHS:
			index = 2 if _value == Expedition.SidePaths.EXPLORE else 4
		var y: float = 12 - lift
		for row: String in EMBLEMS[index]:
			for col: int in row.length():
				if row[col] == "#":
					var at := Rect2(x - 9 + col * 2, y, 2, 2)
					_sign.draw_rect(Rect2(at.position + Vector2.DOWN * 2, at.size), dark)
					_sign.draw_rect(at, light)
			y += 2
		if _order == PartyOrders.PACE:
			for i: int in 5:
				var pip := Rect2(x - 17 + i * 7, 34 - lift, 6, 3)
				_sign.draw_rect(pip.grow(1), dark)
				_sign.draw_rect(pip, light if i < 4 - _value else UiColours.colour(UiColours.EDGE))
		if lit:
			_sign.draw_rect(Rect2(4, 4, 5, 5), light)
			_sign.draw_rect(Rect2(5, 5, 3, 3), dark)


func _init() -> void:
	name = "OrdersPanel"
	closes_away = false


## Call once, before the first advance. [param tips] gives each choice its sentence as a tooltip
## (may be null).
func setup(simulation: Simulation, tips: UiTip) -> void:
	_simulation = simulation
	add_theme_constant_override(&"separation", ROW_GAP)
	for order: int in ORDER_NAMES.size():
		if order > 0:
			rules.append(_rule())
		var line_row := HBoxContainer.new()
		line_row.name = "Row%d" % order
		line_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line_row.add_theme_constant_override(&"separation", COLUMN_GAP)
		add_child(line_row)
		var title: Label = UiText.label(ORDER_NAMES[order], UiColours.BONE, true)
		title.custom_minimum_size.x = NAME_WIDTH
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line_row.add_child(title)
		name_labels.append(title)
		var choices := HBoxContainer.new()
		choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
		choices.add_theme_constant_override(&"separation", CHOICE_GAP)
		add_child(choices)
		var names: Array[String] = []
		names.assign(CHOICE_NAMES[order])
		var buttons: Array[UiButton] = []
		for value: int in names.size():
			var button := OrderCard.new(names[value], order, value)
			button.name = names[value]
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.pressed.connect(choose.bind(order, value))
			button.mouse_entered.connect(_point.bind(order, value))
			button.mouse_exited.connect(_point.bind(order, -1))
			choices.add_child(button)
			buttons.append(button)
			if tips != null:
				tips.attach(button, OrdersPanel.tip(order, value))
		choice_buttons.append(buttons)
		var explained: Label = UiText.label("", UiColours.SOFT)
		explained.custom_minimum_size.x = LINE_WIDTH
		explained.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line_row.add_child(explained)
		line_labels.append(explained)
	advance(0.0)


## Brings the rows up to date with the simulation. Called every frame by [UiRoot]; tests call it.
func advance(_delta: float) -> void:
	if _simulation == null:
		return
	var stepped: bool = _simulation.tick != _asked_tick
	for order: int in choice_buttons.size():
		if _asked[order] >= 0 and (stepped or _asked[order] == _current(order)):
			_asked[order] = -1
		var shown: int = _lit(order)
		var buttons: Array = choice_buttons[order]
		for value: int in buttons.size():
			(buttons[value] as UiButton).lit = value == shown
		var text: String = line(order)
		if _pointed[order] >= 0:
			text = LINES[order][_pointed[order]]
		if line_labels[order].text != text:
			line_labels[order].text = text


## The line explaining [param order]'s current choice ([constant PartyOrders.PACE] 0,
## [constant PartyOrders.GUARDIANS] 1 or [constant PartyOrders.SIDE_PATHS] 2), as the panel
## shows it.
func line(order: int) -> String:
	if order < 0 or order >= LINES.size():
		return ""
	var lines: Array = LINES[order]
	var shown: int = _lit(order)
	if shown < 0 or shown >= lines.size():
		return ""
	var text: String = lines[shown]
	return text


## Sends [param value] for [param order] to the simulation, and lights it at once.
func choose(order: int, value: int) -> void:
	if _simulation == null or order < 0 or order >= LINES.size():
		return
	if value < 0 or value >= (LINES[order] as Array).size():
		return
	_asked[order] = value
	_asked_tick = _simulation.tick
	match order:
		PartyOrders.PACE:
			_simulation.set_pace(value as Expedition.Pace)
		PartyOrders.GUARDIANS:
			_simulation.set_guardian_order(value as Expedition.GuardianOrder)
		PartyOrders.SIDE_PATHS:
			_simulation.set_side_paths(value as Expedition.SidePaths)
	advance(0.0)


## The tooltip sentence of one choice.
static func tip(order: int, value: int) -> String:
	var text: String = TIPS[order][value]
	return text


func _hidden() -> void:
	_pointed = [-1, -1, -1]
	advance(0.0)


## The explanation previews the choice under the mouse until the pointer leaves.
func _point(order: int, value: int) -> void:
	_pointed[order] = value
	advance(0.0)


## A one-pixel [code]edge[/code] hairline across the rows.
func _rule() -> ColorRect:
	var made := ColorRect.new()
	made.color = UiColours.colour(UiColours.EDGE)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.custom_minimum_size.y = 1
	add_child(made)
	return made


## The simulation's own value of [param order].
func _current(order: int) -> int:
	match order:
		PartyOrders.PACE:
			return _simulation.expedition.pace
		PartyOrders.SIDE_PATHS:
			return _simulation.expedition.side_paths
	return _simulation.expedition.guardian_order


## The value lit for [param order]: the one asked for until the simulation applies it, then its own.
func _lit(order: int) -> int:
	if _simulation == null:
		return -1
	return _asked[order] if _asked[order] >= 0 else _current(order)
