class_name OrdersPanel
extends WindowContent
## The party's orders: one row per order, its name bold in a column and what it decides beside it
## in [code]soft[/code], over a card per choice: a picture, the choice's name and what it does in a
## few words ([method in_brief]), the one in force framed in [code]bone[/code] with its picture
## lit. With the mouse on a choice the line over the row is that choice's full sentence, and back as
## the mouse leaves. A hairline parts two rows. Choices share the width equally, so a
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
## What each order decides, by order: the line over its row while the mouse is on none of its
## choices.
const ASKS: Array[String] = [
	"When the party stops to rest.",
	"What the party does when a guardian blocks its way.",
	"Whether the party leaves the main path to open gates.",
]
const TITLE: String = "Party orders"
## The width of an order's name column, and of the line explaining its choice, in UI pixels.
const NAME_WIDTH: int = 72
const LINE_WIDTH: int = 360
## What the Challenge card says, and its tooltip, while the party keeps from a guardian that beat
## it: a click on it sends the party back at once.
const WAITING: String = "Waiting after a loss: click to go now"
const WAITING_TIP: String = (
	"Beaten, the party keeps away for now. " + "It goes back by itself, or at once on a click."
)
## The pixels between a row's name, its choices and its line; between two choices; above and
## below each hairline.
const COLUMN_GAP: int = 8
const CHOICE_GAP: int = 4
const ROW_GAP: int = 3

## Each choice explained in one full sentence, by order then value: the line over its row.
static var _sentences: Array[Array] = [
	[
		_below(
			"Cautious: the party rests when any hero drops below %d%% health.",
			Expedition.Pace.CAUTIOUS
		),
		_below(
			"Steady: the party rests when any hero drops below %d%% health.", Expedition.Pace.STEADY
		),
		_below(
			"Bold: the party rests only when a hero drops below %d%% health.", Expedition.Pace.BOLD
		),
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
## What each choice does in a few words, by order then value: on its card, under its name, so
## every choice reads before it is chosen.
static var _few_words: Array[Array] = [
	[
		_below("Rests below %d%% health", Expedition.Pace.CAUTIOUS),
		_below("Rests below %d%% health", Expedition.Pace.STEADY),
		_below("Rests below %d%% health", Expedition.Pace.BOLD)
	],
	["Fights them", "Keeps away"],
	["Takes those it can open", "Keeps to the main path"],
]
## Each choice's tooltip, by order then value: one plain sentence.
static var _tips: Array[Array] = [
	[
		_below(
			"Safest: the party rests when any hero drops below %d%% health.",
			Expedition.Pace.CAUTIOUS
		),
		_below(
			"The usual: the party rests when any hero drops below %d%% health.",
			Expedition.Pace.STEADY
		),
		_below(
			"Fastest but riskier: the party rests only when a hero drops below %d%% health.",
			Expedition.Pace.BOLD
		),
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
	const HEART: Array[String] = [
		"..#...#..",
		".###.###.",
		"#########",
		"#########",
		".#######.",
		"..#####..",
		"...###...",
		"....#...."
	]
	const SWORDS: Array[String] = [
		"#.......#",
		"##.....##",
		".##...##.",
		"..##.##..",
		"...###...",
		".#.###.#.",
		"..##.##..",
		".##...##.",
		"#..#.#..#"
	]
	const SIGNPOST: Array[String] = [
		"....#...#",
		"...######",
		"....#...#",
		"#...#....",
		"######...",
		"#...#....",
		"....#....",
		"....#....",
		"...###..."
	]
	const ARROW: Array[String] = [
		".....#...",
		".....##..",
		".....###.",
		"#########",
		"#########",
		".....###.",
		".....##..",
		".....#..."
	]
	## The picture's height, its inset from the card's edge, and the card's height: the picture,
	## then the choice's name and what it does, a line each.
	const PICTURE_TALL: int = 28
	const INSET: int = 2
	const NAME_GAP: int = 3
	const TALL: int = INSET + PICTURE_TALL + NAME_GAP + 2 * UiText.LINE_HEIGHT + 4
	## How strongly the scenery shows on a card not chosen, at rest and under the mouse.
	const DIM: float = 0.35
	const DIM_UNDER: float = 0.7
	## A check at the picture's top left on the chosen card, on a two-pixel grid.
	const CHECK: Array[String] = ["....#", "...#.", "#.#..", ".#..."]

	## What the choice does in a few words, drawn under its name.
	var does: String = "":
		set(words):
			if words != does:
				does = words
				queue_redraw()
	## What the last draw painted, for tests: the frame round the card (no area unless chosen)
	## and the colour of the words saying what it does.
	var frame_drawn: Rect2 = Rect2()
	var does_colour: Color
	var _picture: Control
	var _sign := Control.new()
	var _order: int
	var _value: int

	func _init(words: String, order: int, value: int, what_it_does: String) -> void:
		super(words)
		_order = order
		_value = value
		does = what_it_does
		custom_minimum_size.y = TALL
		_picture = Landscape.new(UiColours.SOFT, [value, 0, 3][order] as int)
		_picture.clip_contents = true
		add_child(_picture)
		_picture.position = Vector2(INSET, INSET)
		_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_picture.add_child(_sign)
		_sign.draw.connect(_emblem)
		resized.connect(_fit_picture)

	func _fit_picture() -> void:
		_picture.size = Vector2(size.x - 2 * INSET, PICTURE_TALL)
		_sign.size = _picture.size

	func name_rect() -> Rect2:
		var box: Rect2 = super.name_rect()
		box.position.y = INSET + PICTURE_TALL + NAME_GAP
		return box

	## Where the words saying what the choice does are drawn, under its name.
	func does_rect() -> Rect2:
		var wide: float = UiText.width(does) - UiText.SPACING
		var top: float = name_rect().end.y
		return Rect2(floorf((size.x - wide) / 2.0), top, wide, UiText.LINE_HEIGHT)

	# The chosen card is framed in bone with its scenery lit; the others' scenery is dimmed, so
	# the choice reads at a glance. The engine's band under a chosen button is left out: the
	# frame says it.
	func _draw() -> void:
		cap_drawn = Rect2()
		band_drawn = Rect2()
		frame_drawn = Rect2()
		var sunk := Vector2(0, SINK if is_held() else 0)
		var bone: Color = UiColours.colour(UiColours.BONE)
		if lit:
			frame_drawn = Rect2(Vector2.ZERO, size)
			draw_rect(Rect2(0, 0, size.x, 1), bone)
			draw_rect(Rect2(0, size.y - 1, size.x, 1), bone)
			draw_rect(Rect2(0, 0, 1, size.y), bone)
			draw_rect(Rect2(size.x - 1, 0, 1, size.y), bone)
		var shown: float = 1.0 if lit else (DIM_UNDER if is_hovered() else DIM)
		_picture.self_modulate = Color(1, 1, 1, shown)
		var line: Rect2 = name_rect()
		var named: Color = bone if lit or is_hovered() else UiColours.colour(UiColours.SOFT)
		draw_string(
			UiText.font(true),
			(
				Vector2(
					floorf((size.x - UiText.width(text, true) + UiText.SPACING) / 2.0),
					line.position.y
				)
				+ Vector2(0, UiText.ASCENT)
				+ sunk
			),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			UiText.SIZE,
			named
		)
		text_drawn = named
		does_colour = UiColours.colour(UiColours.SOFT)
		var under: Rect2 = does_rect()
		draw_string(
			UiText.font(),
			under.position + Vector2(0, UiText.ASCENT) + sunk,
			does,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			UiText.SIZE,
			does_colour
		)
		_sign.queue_redraw()

	func _emblem() -> void:
		var x: float = floorf(_picture.size.x / 2)
		var lift: int = -1 if is_held() else (1 if is_hovered() and not lit else 0)
		var light: Color = UiColours.colour(UiColours.BONE if lit else UiColours.SOFT)
		var rows: Array[String] = HEART
		if _order == PartyOrders.GUARDIANS:
			var challenge: bool = _value == Expedition.GuardianOrder.CHALLENGE
			rows = SWORDS if challenge else PixelRows.SHIELD
		elif _order == PartyOrders.SIDE_PATHS:
			rows = SIGNPOST if _value == Expedition.SidePaths.EXPLORE else ARROW
		var top: float = floorf((PICTURE_TALL - rows.size() * 2) / 2.0) - lift
		PixelRows.draw_raised(_sign, rows, Vector2(x - 9, top), light, 2.0, 2.0)
		if lit:
			PixelRows.draw_raised(_sign, CHECK, Vector2(4, 4), light, 2.0)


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
			var does: String = OrdersPanel.in_brief(order, value)
			var button := OrderCard.new(names[value], order, value, does)
			button.name = names[value]
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.pressed.connect(choose.bind(order, value))
			button.mouse_entered.connect(_point.bind(order, value))
			button.mouse_exited.connect(_point.bind(order, -1))
			choices.add_child(button)
			buttons.append(button)
			if tips != null:
				tips.attach(button, _tip_now.bind(order, value))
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
			var card: OrderCard = buttons[value]
			card.lit = value == shown
			card.does = WAITING if _waits(order, value) else OrdersPanel.in_brief(order, value)
		var text: String = ASKS[order]
		if _pointed[order] >= 0:
			text = OrdersPanel.sentence(order, _pointed[order])
		if line_labels[order].text != text:
			line_labels[order].text = text


## The line explaining [param order]'s current choice ([constant PartyOrders.PACE] 0,
## [constant PartyOrders.GUARDIANS] 1 or [constant PartyOrders.SIDE_PATHS] 2), as the panel
## shows it.
func line(order: int) -> String:
	if order < 0 or order >= _sentences.size():
		return ""
	var shown: int = _lit(order)
	if shown < 0 or shown >= _sentences[order].size():
		return ""
	return OrdersPanel.sentence(order, shown)


## Sends [param value] for [param order] to the simulation, and lights it at once.
func choose(order: int, value: int) -> void:
	if _simulation == null or order < 0 or order >= _sentences.size():
		return
	if value < 0 or value >= _sentences[order].size():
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


## [param words] with the share of health below which a party at [param pace] rests put in, as a
## whole percentage.
static func _below(words: String, pace: Expedition.Pace) -> String:
	return words % roundi(PartyOrders.rest_below(pace) * 100.0)


## The sentence over its row that explains one choice.
static func sentence(order: int, value: int) -> String:
	var text: String = _sentences[order][value]
	return text


## What one choice does in a few words, as its card says it.
static func in_brief(order: int, value: int) -> String:
	var text: String = _few_words[order][value]
	return text


## The tooltip sentence of one choice.
static func tip(order: int, value: int) -> String:
	var text: String = _tips[order][value]
	return text


## The tooltip of one choice as things stand.
func _tip_now(order: int, value: int) -> String:
	return WAITING_TIP if _waits(order, value) else OrdersPanel.tip(order, value)


## True of the Challenge card while that is the order and the party keeps from a guardian that beat
## it.
func _waits(order: int, value: int) -> bool:
	if order != PartyOrders.GUARDIANS or value != Expedition.GuardianOrder.CHALLENGE:
		return false
	return _current(order) == value and _simulation.expedition.wariness.is_wary()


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
