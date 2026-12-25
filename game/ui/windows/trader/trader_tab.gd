class_name TraderTab
extends VBoxContainer
## The trader's part of the Camp window's Requests tab: the camp's trader ([Trader]).
## Its heading says how long he stays,
## or until he is back, with a bar; under it, while he is here, a [TradeCard] for each of his
## offers, and one line while he is not. The whole part is hidden until a great work can be seen on
## the Works tab: raising one is what brings him.
##
## A card's button asks [method Trader.trade]; the card changes on the event ([method hear]).
## What the cards say is read at most every [constant READ_EVERY] seconds while the tab shows,
## and never while it does not.

## What he will do, before anyone has come.
const SAYS: String = (
	"He gives what the colony is short of for what it has too much of," + " three offers a visit."
)
## What the tab says before anyone has been drawn, and while he is gone.
const UNKNOWN: String = "Raise the first stage of a great work, and word of it will bring a trader."
const GONE: String = "He is on the road, and brings three new offers with him."
const TIP: String = "You have %s. Each offer can be taken once while he is here."
const CARD_GAP: int = 12
const READ_EVERY: float = 0.25

var heading: Label
var time_label: Label
var bar: UiBar
var line: Label
## What he will do, until anyone is drawn.
var coming: ComingCard
var cards: Array[TradeCard] = []
## Marks a trade done. Given by the Camp; null for none.
var moment: UiMoment
## How many times something was worded: still frames add none.
var worded: int = 0

var _simulation: Simulation
var _world: World
var _top: HBoxContainer
var _row: HBoxContainer
var _since: float = READ_EVERY
## True from the time he comes until the tab is seen.
var _unseen: bool = false
var _head_seen := ShownValues.new()
var _seen: Array[ShownValues] = []


func _init() -> void:
	name = "TraderTab"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 6)


func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	_world = world
	_unseen = simulation.trader.is_here()
	custom_minimum_size.x = ShopWindow.WIDE
	visible = _can_come()
	_top = HBoxContainer.new()
	_top.name = "Heading"
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	heading = WindowText.label("Name", "The trader", UiColours.BONE, true)
	_top.add_child(heading)
	bar = WorkshopPanel.heading_bar(_top)
	time_label = WindowText.label("Time", "", UiColours.SOFT)
	_top.add_child(time_label)
	var parts: Array[StringName] = [&"body", &"arm", &"weapon", &"head"]
	coming = ComingCard.new(ComingCard.looks_of(CampTrader.SHEET, parts), "The trader", SAYS)
	add_child(coming)
	line = WindowText.label("Line", UNKNOWN, UiColours.SOFT)
	add_child(line)
	_row = HBoxContainer.new()
	_row.name = "Offers"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override(&"separation", CARD_GAP)
	add_child(_row)
	var each: float = floorf((ShopWindow.WIDE - CARD_GAP * (Trader.PLACES - 1)) / Trader.PLACES)
	for place: int in Trader.PLACES:
		# A burst connects to its control's container, so each card has a plain holder of its own.
		var holder := Control.new()
		holder.name = "Place%d" % place
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = Vector2(each, TradeCard.TALL)
		_row.add_child(holder)
		var card := TradeCard.new()
		card.name = "Card"
		holder.add_child(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.clicked.connect(_on_clicked.bind(place))
		cards.append(card)
		_seen.append(ShownValues.new())


func add_tips(tips: UiTip) -> void:
	for place: int in cards.size():
		tips.attach(cards[place].button, _button_tip.bind(place))


## The tab is shown: he has been seen, and everything is read on the next refresh.
func shown() -> void:
	_unseen = false
	_since = READ_EVERY


## 1 while he is here and the tab has not been seen since he came.
func waiting() -> int:
	return 1 if _unseen and _simulation.trader.is_here() else 0


## Brings the tab up to date. The Camp calls it every frame the tab shows.
func refresh(delta: float) -> void:
	if _simulation == null:
		return
	_unseen = false
	_since += delta
	if _since < READ_EVERY:
		return
	_since = 0.0
	var trader: Trader = _simulation.trader
	var here: bool = trader.is_here()
	var can_come: bool = _can_come()
	if visible != can_come:
		visible = can_come
	_head_seen.begin()
	_head_seen.see(trader.is_known())
	_head_seen.see(here)
	_head_seen.see(UiFormat.minutes_up(GamePace.real_of_ticks(trader.ticks_left())))
	if _head_seen.changed():
		worded += 1
		_top.visible = trader.is_known()
		_row.visible = here
		line.visible = not here
		coming.visible = not trader.is_known()
		WindowText.set_text(line, GONE if trader.is_known() else UNKNOWN)
		WindowText.set_text(time_label, TradeWords.time_line(trader))
		bar.fill = CampTrader.LIGHT if here else UiColours.SOFT
	if trader.is_known():
		bar.fraction = CampProgress.in_pixels(TradeWords.time_share(trader), bar.size.x)
	if here:
		for place: int in cards.size():
			_show_card(trader, place)


## True once a great work can be seen, or he is on his rounds already.
func _can_come() -> bool:
	if _simulation.trader.is_known():
		return true
	for id: StringName in Content.great_work_ids():
		if GreatWorkPanel.seen(Content.great_work(id), _simulation.works):
			return true
	return false


## Hears one of the trader's three events, as the Camp passes it on.
func hear(event: SimEvent) -> void:
	_since = READ_EVERY
	if event.kind == SimEvent.Kind.TRADER_CAME:
		_unseen = not is_visible_in_tree()
	if event.kind != SimEvent.Kind.TRADE_DONE or not is_visible_in_tree():
		return
	if event.source_id < 0 or event.source_id >= cards.size() or moment == null:
		return
	if _world == null or _world.may_animate(event):
		moment.burst(cards[event.source_id], event)


static func hears(kind: SimEvent.Kind) -> bool:
	return (
		kind == SimEvent.Kind.TRADER_CAME
		or kind == SimEvent.Kind.TRADER_LEFT
		or kind == SimEvent.Kind.TRADE_DONE
	)


func _show_card(trader: Trader, place: int) -> void:
	var id: StringName = trader.offer_at(place)
	var def: TradeDef = Content.trade(id) if id != &"" else null
	var seen: ShownValues = _seen[place]
	seen.begin()
	seen.see(id)
	if def != null:
		seen.see(trader.is_taken(place))
		seen.see(trader.wants_of(id))
		seen.see(trader.gives_of(id))
		seen.see(trader.held(def.wants))
		seen.see(trader.held(def.gives))
	if not seen.changed():
		return
	worded += 1
	if def == null:
		cards[place].show_none()
	else:
		cards[place].show_offer(def, trader, place)


## What the colony holds of what offer [param place] gives.
func _button_tip(place: int) -> String:
	var id: StringName = _simulation.trader.offer_at(place)
	if id == &"":
		return ""
	var gives: StringName = Content.trade(id).gives
	return TIP % TradeWords.amount(gives, _simulation.trader.held(gives))


func _on_clicked(place: int) -> void:
	_simulation.trader.trade(place)
