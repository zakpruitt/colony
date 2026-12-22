class_name CampTabs
extends HBoxContainer
## The Camp window's row of tab buttons ([ShopWindow]): the one showing lit, and on every other
## the number of what waits there, at its top right corner ([UiBadge]). The tab showing carries
## none: what waits is lit on it.

## A tab's button was pressed.
signal picked(page: int)

## The buttons' words and tooltips, in [enum ShopWindow.Page] order.
const NAMES: Array[String] = ["Upgrades", "Buildings", "Heroes", "Pets", "Works", "Board", "Trader"]
const TIPS: Array[String] = [
	"Spend gold on upgrades for the whole party.",
	"Build with gold and every resource. Each opens as a guardian falls.",
	"Recruit heroes, and choose the four who go down.",
	"The pets found, and which one goes down with the party.",
	"Workshops that turn what the areas give into something new.",
	"The Camp's requests: work for the party, paid when handed in.",
	"Who comes to the Camp now and then, with three offers.",
]
## UI pixels between two buttons, and how far a tag stands in from its button's corner.
const GAP: int = 12
const PIN_IN: float = 6.0

## The buttons and their tags, in [enum ShopWindow.Page] order.
var buttons: Array[UiButton] = []
var tags: Array[UiBadge] = []


func _init() -> void:
	name = "Tabs"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	for i: int in NAMES.size():
		var tab := UiButton.new(NAMES[i])
		tab.quiet = true
		tab.name = "%sTab" % NAMES[i]
		tab.pressed.connect(picked.emit.bind(i))
		add_child(tab)
		buttons.append(tab)
		var tag := UiBadge.new()
		tag.name = "%sTag" % NAMES[i]
		tab.add_child(tag)
		tags.append(tag)


func add_tips(tips: UiTip) -> void:
	for i: int in buttons.size():
		tips.attach(buttons[i], TIPS[i])


## Lights [param page]'s button alone.
func light(page: int) -> void:
	for i: int in buttons.size():
		buttons[i].lit = i == page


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
