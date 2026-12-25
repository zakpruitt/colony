class_name CampTabs
extends HBoxContainer
## The Camp window's one row to find your way by ([ShopWindow]): a button a tab, its picture
## ([CampIcons]) before its name, the one showing lit, and on every other the number of what waits
## there, at its top right corner ([UiBadge]). The tab showing carries none: what waits is lit on
## it. A tab with nothing in it yet is [code]faint[/code] ([method dim]), and can be clicked. At the
## row's right end stands the round's button ([CampRoundButton]).

## A tab's button was pressed.
signal picked(page: int)

## The buttons' words and tooltips, in [enum ShopWindow.Page] order.
const NAMES: Array[String] = ["Upgrades", "Buildings", "Heroes", "Pets", "Works", "Requests"]
const TIPS: Array[String] = [
	"Spend gold on upgrades for the whole party.",
	"Build with gold and every resource. Each opens as a guardian falls.",
	"Recruit heroes, and choose the four who go down.",
	"The pets found, and which one goes down with the party.",
	"Workshops that turn what the areas give into something new.",
	"Work for the party, and the trader who comes to the Camp now and then.",
]
## UI pixels between two buttons, and how far a tag stands in from its button's corner.
const GAP: int = 12
const PIN_IN: float = 6.0
## Padding over and under a tab's picture: with it a tab is as tall as a button of words.
const PAD_Y: int = 2
const STATES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]

## The buttons and their tags, in [enum ShopWindow.Page] order.
var buttons: Array[UiButton] = []
var tags: Array[UiBadge] = []
var round_button := CampRoundButton.new()


func _init() -> void:
	name = "Tabs"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	var room := StyleBoxEmpty.new()
	room.content_margin_left = UiTheme.BUTTON_PAD_X + 1
	room.content_margin_right = UiTheme.BUTTON_PAD_X + 1
	room.content_margin_top = PAD_Y + 1
	room.content_margin_bottom = PAD_Y + 1
	for i: int in NAMES.size():
		var tab := UiButton.new(NAMES[i])
		tab.quiet = true
		tab.icon = CampIcons.picture(CampIcons.TABS[i])
		tab.add_theme_font_override(&"font", UiText.font())  # its words right after its picture
		for state: StringName in STATES:
			tab.add_theme_stylebox_override(state, room)
		tab.name = "%sTab" % NAMES[i]
		tab.pressed.connect(picked.emit.bind(i))
		add_child(tab)
		buttons.append(tab)
		var tag := UiBadge.new()
		tag.name = "%sTag" % NAMES[i]
		tab.add_child(tag)
		tags.append(tag)
	var between := Control.new()
	between.name = "Between"
	between.mouse_filter = Control.MOUSE_FILTER_IGNORE
	between.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(between)
	add_child(round_button)


func setup(simulation: Simulation) -> void:
	round_button.setup(simulation)


func add_tips(tips: UiTip) -> void:
	for i: int in buttons.size():
		tips.attach(buttons[i], TIPS[i])
	round_button.add_tips(tips)


## Lights [param page]'s button alone.
func light(page: int) -> void:
	for i: int in buttons.size():
		buttons[i].lit = i == page


## Draws [param page]'s button [code]faint[/code], its picture dim, as the tile of a closed work is
## ([CampTile]), lit or not; with [param faint] false, as the others.
func dim(page: int, faint: bool) -> void:
	if buttons[page].set_text_colour(UiColours.FAINT if faint else &""):
		var picture: Texture2D = CampIcons.picture(CampIcons.TABS[page])
		buttons[page].icon = _dimmed(picture) if faint else picture


## [param picture] as strong as an off button's: a [UiButton] draws its icon whole while it is on.
static func _dimmed(picture: Texture2D) -> Texture2D:
	var image: Image = picture.get_image()
	for y: int in image.get_height():
		for x: int in image.get_width():
			image.set_pixel(x, y, image.get_pixel(x, y) * UiButton.ICON_OFF)
	return ImageTexture.create_from_image(image)


## Shows [param count] on [param page]'s tag while above 0 and its tab is not the one showing, and
## runs its pulse on by [param delta] seconds.
func pin(page: int, count: int, delta: float) -> void:
	var tag: UiBadge = tags[page]
	var tab: UiButton = buttons[page]
	tag.count = count
	var shown: bool = count > 0 and not tab.lit
	if tag.visible != shown:
		tag.visible = shown
	if not shown:
		return
	var at := Vector2(tab.size.x - PIN_IN, -PIN_IN)
	if tag.position != at:
		tag.position = at
	tag.advance(delta)
