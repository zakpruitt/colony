class_name TradeCard
extends PanelContainer
## One offer of the trader's on the Camp's Trader tab ([TraderTab]): what he wants and what he
## gives, each with its icon and what the colony holds of it, and [member button]. Taken, it has
## a tick for the button and its words are dim; with no offer it says only [constant NONE].

signal clicked

const TRADE: String = "Trade"
const NONE: String = "Nothing more this time"
const TAKEN: String = "Traded"
const PAD: int = 10
## UI pixels across the room of an icon, and its height.
const ICON_ROOM: Vector2 = Vector2(20, 18)
const BUTTON_WIDE: float = 84.0

var wants: Label
var wants_held: Label
var gives: Label
var gives_held: Label
var button: UiButton
var done_label: Label
var none_label: Label

var _wants_icon: TextureRect
var _gives_icon: TextureRect
var _tick: CheckMark
var _body: VBoxContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", UiTheme.box(UiColours.MID, UiColours.EDGE, PAD, PAD - 4))
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override(&"separation", 3)
	add_child(_body)
	_body.add_child(WindowText.label("WantsTitle", "He wants", UiColours.SOFT))
	_wants_icon = _icon()
	wants = _thing("Wants", _wants_icon)
	wants_held = WindowText.label("WantsHeld", "", UiColours.SOFT)
	_body.add_child(wants_held)
	var rule := ColorRect.new()
	rule.color = UiColours.colour(UiColours.EDGE)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	_body.add_child(rule)
	_body.add_child(WindowText.label("GivesTitle", "And gives", UiColours.SOFT))
	_gives_icon = _icon()
	gives = _thing("Gives", _gives_icon)
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	foot.custom_minimum_size.y = UiTheme.BUTTON_HEIGHT  # as tall with no button
	_body.add_child(foot)
	gives_held = WindowText.label("GivesHeld", "", UiColours.SOFT)
	gives_held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gives_held.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(gives_held)
	done_label = WindowText.label("Done", TAKEN, UiColours.SOFT)
	done_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(done_label)
	_tick = CheckMark.new()
	_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_tick)
	button = UiButton.new(TRADE)
	button.name = "Trade"
	# A button sizes itself to its words as it readies: the room is given after that.
	button.ready.connect(func() -> void: button.custom_minimum_size.x = BUTTON_WIDE)
	button.pressed.connect(clicked.emit)
	foot.add_child(button)
	none_label = WindowText.label("None", NONE, UiColours.FAINT)
	none_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	none_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(none_label)
	show_none()


func show_none() -> void:
	_body.visible = false
	none_label.visible = true


## Shows trade [param def] as [param trader] offers it at [param place].
func show_offer(def: TradeDef, trader: Trader, place: int) -> void:
	_body.visible = true
	none_label.visible = false
	var taken: bool = trader.is_taken(place)
	var asked: int = trader.wants_of(def.id)
	var has: int = trader.held(def.wants)
	_picture(_wants_icon, def.wants, taken)
	_picture(_gives_icon, def.gives, taken)
	WindowText.set_text(wants, TradeWords.amount(def.wants, asked))
	WindowText.set_text(gives, TradeWords.amount(def.gives, trader.gives_of(def.id)))
	for label: Label in [wants, gives]:
		WindowText.set_colour(label, UiColours.FAINT if taken else UiColours.BONE)
	var short: int = asked - has
	if short > 0 and not taken:
		WindowText.set_text(wants_held, "You have %s, %s short" % [_count(has), _count(short)])
	else:
		WindowText.set_text(wants_held, "You have %s" % _count(has))
	WindowText.set_text(gives_held, "You have %s" % _count(trader.held(def.gives)))
	var can: bool = trader.can_trade(place)
	button.visible = not taken
	button.disabled = not can
	button.offers = can
	done_label.visible = taken
	_tick.visible = taken


static func _count(value: int) -> String:
	return UiFormat.group_thousands(value)


static func _picture(rect: TextureRect, thing: StringName, dim: bool) -> void:
	var texture: Texture2D = TradeWords.icon(thing)
	if rect.texture != texture:
		rect.texture = texture
		# The coin is drawn at 16 pixels, everything else at 8 or under: whole multiples only.
		var tall: float = texture.get_size().y if texture != null else 0.0
		rect.custom_minimum_size = Vector2.ZERO
		if texture != null:
			rect.custom_minimum_size = texture.get_size() * (1.0 if tall > 9.0 else 2.0)
	rect.modulate.a = 0.4 if dim else 1.0


static func _icon() -> TextureRect:
	var made := TextureRect.new()
	made.name = "Icon"
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_SCALE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return made


## A line of the card: [param icon] in the middle of its room, and the words after it, returned.
func _thing(line_name: String, icon: TextureRect) -> Label:
	var line := HBoxContainer.new()
	line.name = line_name + "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 6)
	_body.add_child(line)
	var room := CenterContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.custom_minimum_size = ICON_ROOM
	line.add_child(room)
	room.add_child(icon)
	var made: Label = WindowText.label(line_name, "", UiColours.BONE, true)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(made)
	return made
