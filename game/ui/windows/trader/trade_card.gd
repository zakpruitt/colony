class_name TradeCard
extends PanelContainer
## One offer of the trader's on the Camp's Requests tab ([TraderTab]), read as a recipe: what he
## wants [code]>[/code] what he gives, each with its icon, and under it a thin bar and what the
## colony holds of what he wants ([code]29 / 90[/code]), and [member button]. The bar is full and
## gold once the offer can be paid. Taken, it has a tick for the button, what is held in words for
## the bar, and its words are dim; with no offer it says only [constant NONE].

signal clicked

const TRADE: String = "Trade"
const NONE: String = "Nothing more this time"
const TAKEN: String = "Traded"
const PAD: int = 6
## UI pixels down a card.
const TALL: float = 51.0
## UI pixels across the room of an icon, and its height.
const ICON_ROOM: Vector2 = Vector2(16, 18)
const BUTTON_WIDE: float = 60.0
## UI pixels between the bar, its count and the button.
const FOOT_GAP: int = 6

var wants: Label
var wants_held: Label
var gives: Label
## How much of what he wants is held.
var bar: UiBar
var button: UiButton
var done_label: Label
var none_label: Label

var _wants_icon: TextureRect
var _gives_icon: TextureRect
var _tick: CheckMark
var _body: VBoxContainer
## The share of what he wants that is held, 0 to 1.
var _share: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", UiTheme.box(UiColours.MID, UiColours.EDGE, PAD, PAD - 2))
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override(&"separation", 0)
	add_child(_body)
	var recipe: HBoxContainer = _line("Recipe")
	_wants_icon = _icon(recipe)
	wants = _words(recipe, WindowText.label("Wants", "", UiColours.BONE, true))
	_words(recipe, WindowText.label("Arrow", ">", UiColours.SOFT))
	_gives_icon = _icon(recipe)
	gives = _words(recipe, WindowText.label("Gives", "", UiColours.BONE, true))
	var foot: HBoxContainer = _line("Foot")
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	foot.custom_minimum_size.y = UiTheme.BUTTON_HEIGHT  # as tall with no button
	foot.add_theme_constant_override(&"separation", FOOT_GAP)
	bar = UiBar.new()
	bar.track = UiColours.FILL
	bar.thin = true
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.resized.connect(_fill_bar)
	foot.add_child(bar)
	wants_held = _words(foot, WindowText.label("WantsHeld", "", UiColours.SOFT))
	done_label = _words(foot, WindowText.label("Done", TAKEN, UiColours.SOFT))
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
	var can: bool = trader.can_trade(place)
	bar.visible = not taken
	bar.fill = UiColours.GOLD if can else TradeWords.light_of(def.wants)
	_share = clampf(float(has) / maxi(asked, 1), 0.0, 1.0)
	_fill_bar()
	WindowText.set_text(wants_held, TradeWords.held(has, asked, taken))
	WindowText.set_colour(wants_held, UiColours.SOFT if taken else UiColours.BONE)
	# With no bar to push it, the words themselves keep the tick at the card's right.
	wants_held.size_flags_horizontal = Control.SIZE_EXPAND_FILL if taken else Control.SIZE_FILL
	button.visible = not taken
	button.disabled = not can
	button.offers = can
	done_label.visible = taken
	_tick.visible = taken


## Fills the bar to whole pixels of its width, so one a little short never rounds up to full.
func _fill_bar() -> void:
	bar.fraction = CampProgress.in_pixels(_share, bar.size.x)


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


## A line across the card.
func _line(line_name: String) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.name = line_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"separation", 5)
	_body.add_child(made)
	return made


## An empty icon in the middle of its room in [param line].
static func _icon(line: HBoxContainer) -> TextureRect:
	var room := CenterContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.custom_minimum_size = ICON_ROOM
	line.add_child(room)
	var made := TextureRect.new()
	made.name = "Icon"
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_SCALE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	room.add_child(made)
	return made


static func _words(line: HBoxContainer, label: Label) -> Label:
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(label)
	return label
