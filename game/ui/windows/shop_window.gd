class_name ShopWindow
extends WindowContent
## The Camp window on the UI layer, [constant WIDE] UI pixels across: on top the camp itself
## ([member campsite], a [CampScene]), then the strip of what runs ([member strip], a [CampStrip]),
## then the six tab buttons, then the tab. The Upgrades tab is
## the upgrade shop: one row ([ShopRow]) per upgrade of the Camp's shelf in shop order, in two
## columns of [constant ShopRow.WIDTH] with [constant COLUMN_GAP] between, down the left column
## first, an [code]edge[/code] hairline between rows. The Colony tab lists the Colony's shelf the
## same way, in [member colony_scroll]; each row's number key is its place on its shelf, so
## [kbd]1[/kbd] is the top left row. Under either shelf stands one foot, outside what scrolls: the
## Auto-buy switch ([AutoBuySwitch]) at its left and a sentence in [code]soft[/code] at its right
## saying what it does, under a hairline. The Heroes tab ([RosterTab], in [member heroes_scroll])
## is where heroes are recruited and the four going down are chosen. The Pets tab ([PetsTab], in
## [member pets_scroll]) is where a pet found is sent down with the party. The Works tab
## ([WorksTab], in [member works_scroll]) builds the workshops, queues their batches and raises
## the great works. The Board tab ([BoardTab], in [member board_scroll]) shows the notice
## board's requests; showing it from its button brings the camp's board into view, and the
## board clicked in the camp shows it. Every tab takes
## the room under the scene down to [constant HudFrame.FRAME_GAP] above the button bar and
## scrolls past it;
## the scene is as tall as its window's default place leaves once [constant ROWS_SHOWN] rows and
## the foot have their room ([method _fit]). It opens over the running game, never pauses it, and
## opens on the tab it last showed. A figure clicked in the scene shows the Heroes tab.
##
## Every frame ([method advance], called by the HUD) it reads ranks, prices, gold and resources
## from the simulation, so it cannot drift; a buy goes through [method Camp.buy_upgrade] and
## the switch through [method Camp.set_auto_buy].
##
## On [constant SimEvent.Kind.UPGRADE_BOUGHT] heard fresh (recent, and not while the world catches
## up) the row's pips glint, whoever bought it; a purchase the player asked for (the shop remembers
## each ask and its tick, and the simulation applies it on the next) also rolls the rank on the
## row's box and bursts its icon through [member moment]. Every fifth rank and the top one get a
## banner with the upgrade's picture. A stale purchase starts none of it. The number keys buy a
## shelf's rows ([kbd]1[/kbd] its first) and [kbd]B[/kbd] switches auto-buy while the Camp is
## the front window on its Upgrades or Colony tab (the window keys hear them); [kbd]Q[/kbd] and
## [kbd]E[/kbd] change tab, and [kbd]Esc[/kbd] drops a choice of swap or closes the sending panel
## on the Heroes tab (else it closes the window), while the Camp is in front. While it is
## closed, it words nothing: its rows only run their glints on, and are brought up to date as it
## opens; its tag on the bar's Camp button counts the upgrades the party can pay for, on either
## shelf, the classes it can recruit, the pets found since the Pets tab last showed and what
## waits at the camp ([method WindowContent._show_badge]): each hero back with a haul, each idle
## workshop that could take a batch, each great work's stage that could be paid, a draught
## that could be poured while none runs ([method DraughtWords.waits]) and each request done
## ([method board_waiting]). Those last are marked on the Heroes, Works and Board tabs too
## ([member heroes_tag], [member works_tag], [member board_tag]); the works' and heroes' are
## worked out only as setup ends, as the Works tab opens and on the frame after an event that
## can move them is heard.
## A thing of the camp clicked shows its upgrade's tab, scrolled to its row, and a workshop or
## its keeper clicked shows the Works tab on that workshop; a purchase heard fresh
## while the Camp is open swells its thing ([method CampThings.swell]), and a workshop's level
## bought or batch done is that workshop's to show ([method CampWorkshop.hear]). A work chosen on
## the Works tab's row that stands in the camp is brought into view
## ([method CampScene.show_spot]). The Beacon clicked shows the
## Works tab on the Beacon, and a stage of it raised, heard fresh while open, swells it and is
## announced.

## Its seven tabs, in the order of their buttons.
enum Page { UPGRADES, COLONY, HEROES, PETS, WORKS, BOARD, TRADER }

## The window's id and title (its key is its entry's, in [WindowBook]).
const ID: StringName = &"shop"
const TITLE: String = "Camp"
## The tab buttons' words and tooltips, in [enum Page] order.
const TAB_NAMES: Array[String] = [
	"Upgrades", "Colony", "Heroes", "Pets", "Works", "Board", "Trader"
]
const TAB_TIPS: Array[String] = [
	"Spend gold on upgrades for the whole party.",
	"Spend gold and every resource on the colony's upgrades, opened as guardians fall.",
	"Recruit heroes, and choose the four who go down.",
	"The pets found, and which one goes down with the party.",
	"Workshops that turn what the areas give into something new.",
	"The Camp's requests: work for the party, paid when handed in.",
	"Who comes to the Camp now and then, with three offers.",
]
## UI pixels between the tab row and the tab under it, and the room a scroll bar takes at the
## right of the Heroes tab.
const TABS_GAP: int = 4
## What the strip takes with the gap under it, while it shows.
const STRIP_TALL: float = CampTile.TALL + TABS_GAP
## UI pixels between a shelf's two columns, and the content's width: two columns and the gap.
const COLUMN_GAP: int = 12
const WIDE: float = ShopRow.WIDTH * 2 + COLUMN_GAP
## The rows of a shelf the scene leaves room for at the window's default place.
const ROWS_SHOWN: int = 3
const SCROLL_ROOM: float = 12.0
## The sentence beside the Auto-buy switch.
const AUTO_BUY_LINE: String = "Buys the cheapest upgrade it can pay for"
## UI pixels between rows (their own height is the space; a hairline divides them), and between
## the rows and the foot.
const ROW_GAP: int = 0
const FOOT_GAP: int = 6
## Ticks an ask of the player's is remembered once made if its purchase is never heard (a shop
## with no world hears nothing): far longer than any purchase stays recent.
const ASK_TICKS: int = 100
## Seconds the closed window's rows are still run on after one last glinted or rolled.
const LIVELY_SECONDS: float = 0.5
## UI pixels a tab's marker stands in from its button's top right corner, as on a hero window.
const PIN_IN: float = 6.0

## The tab buttons, in [enum Page] order; the open one is lit.
var tab_buttons: Array[UiButton] = []
## What the Upgrades tab and the Colony tab scroll in.
var upgrades_scroll: ScrollContainer
var colony_scroll: ScrollContainer
## The Heroes tab, and what it scrolls in.
var heroes: RosterTab
var heroes_scroll: ScrollContainer
## The Pets tab, and what it scrolls in.
var pets: PetsTab
var pets_scroll: ScrollContainer
## The Works tab, and what it scrolls in.
var works: WorksTab
var works_scroll: ScrollContainer
## The Board tab, and what it scrolls in.
var board: BoardTab
var board_scroll: ScrollContainer
## The Trader tab, and what it scrolls in.
var trader: TraderTab
var trader_scroll: ScrollContainer
## One row per upgrade, in [method Content.upgrade_ids] order: the Camp's shelf, then the
## Colony's.
var rows: Array[ShopRow] = []
## The Auto-buy switch at the foot of a shelf's tab, lit while auto-buy is on, and the sentence
## beside it.
var auto_buy_button: AutoBuySwitch
var auto_buy_caption: Label
## The markers on the Heroes and Works tabs' buttons: [method heroes_waiting] and
## [method works_waiting].
var heroes_tag: UiBadge
var works_tag: UiBadge
var board_tag: UiBadge
var trader_tag: UiBadge
## The tooltips of the rows, given by [method add_tips]; null until then.
var tip: UiTip
## How many times the tag's count was worked out from the simulation: a frame where nothing it
## counts changed adds none.
var counted: int = 0
## How many times what waits was worked out, and the board asked what is done: a still frame
## adds none.
var waits_counted: int = 0
var board_counted: int = 0
## Marks a purchase, a find, a recruit and a swap: the bursts and the banners. Given by [Main];
## null for none.
var moment: UiMoment:
	set(value):
		moment = value
		if heroes != null:
			heroes.moment = value
		if pets != null:
			pets.moment = value
		if board != null:
			board.moment = value
		if trader != null:
			trader.moment = value

## The camp over the tabs, and under it the row of what runs ([CampStrip]).
var campsite := CampScene.new()
var strip := CampStrip.new()
var _simulation: Simulation
var _world: World
var _page: Page = Page.UPGRADES
## The Upgrades tab and the Colony tab: each two columns of rows.
var _upgrades: HBoxContainer
var _colony: HBoxContainer
## The foot under either shelf: a hairline, then the switch and its sentence.
var _foot_box: VBoxContainer
## Each shelf's rows, in shop order: what the number keys buy on its tab.
var _shelves: Dictionary[Page, Array] = {Page.UPGRADES: [], Page.COLONY: []}
## The purchases the player asked for that have not been heard yet.
var _asks := ShopAsks.new()
## A switch asked for that the simulation has not applied yet (it applies on the next tick):
## 1 on, 0 off, -1 none.
var _asked_auto_buy: int = -1
## What the tag's count was last worked out from.
var _counted_from: ShownValues = ShownValues.new()
## Seconds a row may still be glinting or rolling while the window is closed: the rows are run
## on only until then.
var _lively: float = 0.0
## Whether the window was open at the last advance.
var _camp_was_open: bool = false
## The window book's entry for this window, found the first time the scene is sized.
var _entry: WindowEntry
## What waits, as last worked out, and whether an event heard since may have moved it.
var _heroes_waiting: int = 0
var _works_waiting: int = 0
var _waits_stale: bool = true
## The requests done, as last asked of the board, and whether a board's event heard since may
## have moved it.
var _board_waiting: int = 0
var _board_stale: bool = true
## The workshops idle and the great works payable, as last worked out.
var _idle: Array[StringName] = []
var _payable: Array[StringName] = []
## The places in [method Content.resource_ids] of the resources a workshop's batch takes: a gain
## of one of them can let a batch be queued.
var _batch_inputs: Array[int] = []


func _init() -> void:
	super()
	name = "ShopWindow"
	add_theme_constant_override(&"separation", TABS_GAP)


## Call once, before the first advance. [param world] may be null (no flashes then).
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	_world = world
	add_child(campsite)
	campsite.setup(simulation, world)
	campsite.custom_minimum_size = Vector2(WIDE, CampScene.LEAST_TALL)
	campsite.hero_picked.connect(_on_hero_picked)
	campsite.things.thing_picked.connect(_on_thing_picked)
	for id: StringName in campsite.workshops:
		campsite.workshops[id].picked.connect(show_work.bind(id))
	for work: CampGreatWork in campsite.great_works:
		work.picked.connect(show_work.bind(work.id))
	campsite.pets.picked.connect(set_page.bind(Page.PETS))
	campsite.board.picked.connect(set_page.bind(Page.BOARD))
	campsite.trader.picked.connect(set_page.bind(Page.TRADER))
	add_child(strip)
	strip.setup(simulation)
	strip.picked.connect(_on_tile_picked)
	strip.came_or_went.connect(_fit)
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.add_theme_constant_override(&"separation", 12)
	add_child(tabs)
	for i: int in TAB_NAMES.size():
		var tab := UiButton.new(TAB_NAMES[i])
		tab.quiet = true
		tab.name = "%sTab" % TAB_NAMES[i]
		tab.pressed.connect(_on_tab_pressed.bind(i as Page))
		tabs.add_child(tab)
		tab_buttons.append(tab)
	heroes_tag = _tag_on(tab_buttons[Page.HEROES], "HeroesTag")
	works_tag = _tag_on(tab_buttons[Page.WORKS], "WorksTag")
	board_tag = _tag_on(tab_buttons[Page.BOARD], "BoardTag")
	trader_tag = _tag_on(tab_buttons[Page.TRADER], "TraderTag")
	add_child(_rule())
	upgrades_scroll = _scroll("UpgradesScroll")
	_upgrades = _shelf("Upgrades", upgrades_scroll)
	colony_scroll = _scroll("ColonyScroll")
	_colony = _shelf("Colony", colony_scroll)
	var counts: Dictionary[Page, int] = {Page.UPGRADES: 0, Page.COLONY: 0}
	for id: StringName in Content.upgrade_ids():
		counts[_tab_of(id)] += 1
	for id: StringName in Content.upgrade_ids():
		var tab: Page = _tab_of(id)
		var shelf: Array = _shelves[tab]
		var holder: HBoxContainer = _colony if tab == Page.COLONY else _upgrades
		var left: int = ceili(counts[tab] / 2.0)
		var column: VBoxContainer = holder.get_child(0 if shelf.size() < left else 1)
		if column.get_child_count() > 0:
			column.add_child(_rule())
		var row := ShopRow.new(id, shelf.size())
		row.buy_button.pressed.connect(_buy_on.bind(tab, shelf.size()))
		column.add_child(row)
		shelf.append(row)
		rows.append(row)
	_make_foot()
	if world != null:
		var kinds: Array[SimEvent.Kind] = [
			SimEvent.Kind.UPGRADE_BOUGHT,
			SimEvent.Kind.BATCH_FIRED,
			SimEvent.Kind.WORKSHOP_BUILT,
			SimEvent.Kind.BATCH_QUEUED,
			SimEvent.Kind.GREAT_WORK_RAISED,
			SimEvent.Kind.TRIP_ENDED,
			SimEvent.Kind.TRIP_COLLECTED,
			SimEvent.Kind.RESOURCE_GAINED,
			SimEvent.Kind.HERO_RECRUITED,
			SimEvent.Kind.PARTY_WIPED,
			SimEvent.Kind.DRAUGHT_POURED,
			SimEvent.Kind.DRAUGHT_SPENT,
			SimEvent.Kind.REQUEST_POSTED,
			SimEvent.Kind.REQUEST_DONE,
			SimEvent.Kind.REQUEST_PAID,
			SimEvent.Kind.REQUEST_DISMISSED,
			SimEvent.Kind.TRADER_CAME,
			SimEvent.Kind.TRADER_LEFT,
			SimEvent.Kind.TRADE_DONE,
		]
		world.listeners.hear(_on_sim_event, kinds)
	var resources: Array[StringName] = Content.resource_ids()
	for id: StringName in Content.workshop_ids():
		for input: StringName in Content.workshop(id).inputs:
			var place: int = resources.find(input)
			if place >= 0 and not _batch_inputs.has(place):
				_batch_inputs.append(place)
	_build_heroes(simulation, world)
	pets_scroll = _scroll("PetsScroll")
	pets = PetsTab.new()
	pets.moment = moment
	pets_scroll.add_child(pets)
	pets.setup(simulation, world, WIDE - SCROLL_ROOM)
	works_scroll = _scroll("WorksScroll")
	works = WorksTab.new()
	works_scroll.add_child(works)
	works.setup(simulation, world, WIDE)
	works.row_chose.connect(_on_work_chosen)
	board_scroll = _scroll("BoardScroll")
	board = BoardTab.new()
	board.moment = moment
	board_scroll.add_child(board)
	board.setup(simulation, world)
	trader_scroll = _scroll("TraderScroll")
	trader = TraderTab.new()
	trader.moment = moment
	trader_scroll.add_child(trader)
	trader.setup(simulation, world)
	_fit()
	_show_page()
	for row: ShopRow in rows:
		row.refresh(simulation.upgrades, simulation.party, 0.0)  # right before it is ever open
	advance(0.0)


## A shelf's tab in [param holder]: two columns, each [constant ShopRow.WIDTH] wide, its rows
## added by [method setup].
func _shelf(page_name: String, holder: Control) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.name = page_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"separation", COLUMN_GAP)
	holder.add_child(made)
	for side: String in ["Left", "Right"]:
		var column := VBoxContainer.new()
		column.name = side
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.custom_minimum_size.x = ShopRow.WIDTH
		column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		column.add_theme_constant_override(&"separation", ROW_GAP)
		made.add_child(column)
	return made


## The tab whose shelf holds upgrade [param id].
static func _tab_of(id: StringName) -> Page:
	if Content.upgrade(id).shelf == UpgradeDef.Shelf.COLONY:
		return Page.COLONY
	return Page.UPGRADES


## Shows the Works tab on work [param work_id].
func show_work(work_id: StringName) -> void:
	set_page(Page.WORKS)
	works.choose(work_id)
	if is_open():
		advance(0.0)


## A work chosen on the Works tab's row that stands in the camp is brought into view.
func _on_work_chosen(work_id: StringName) -> void:
	if CampSpots.SPOTS.has(work_id):
		campsite.show_spot(work_id)


## The Works tab chooses its work as it opens, from what waits now.
func _open_works() -> void:
	if _waits_stale:
		_count_waits()
	works.opening()


## A tab's scroll, up and down only, added to the window.
func _scroll(scroll_name: String, holder: Control = self) -> ScrollContainer:
	var made := ScrollContainer.new()
	made.name = scroll_name
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	made.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	holder.add_child(made)
	return made


## The foot under either shelf, added to the window after them: a gap, a hairline, then the
## Auto-buy switch at its left and its sentence at its right.
func _make_foot() -> void:
	_foot_box = VBoxContainer.new()
	_foot_box.name = "Foot"
	_foot_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot_box.add_theme_constant_override(&"separation", 0)
	add_child(_foot_box)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size.y = FOOT_GAP - TABS_GAP
	_foot_box.add_child(spacer)
	_foot_box.add_child(_rule())
	var line := HBoxContainer.new()
	line.name = "AutoBuyRow"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot_box.add_child(line)
	auto_buy_button = AutoBuySwitch.new(KeyBook.label(&"auto_buy"))
	auto_buy_button.pressed.connect(toggle_auto_buy)
	line.add_child(auto_buy_button)
	auto_buy_caption = UiText.label(AUTO_BUY_LINE, UiColours.SOFT)
	auto_buy_caption.name = "AutoBuyCaption"
	auto_buy_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_buy_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	auto_buy_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(auto_buy_caption)


## Gives each row its tooltip, a card: the picture, both prices of the next rank and where
## the resource comes from. Call once, after the shop is in its
## window.
func add_tips(tips: UiTip) -> void:
	tip = tips
	for row: ShopRow in rows:
		tip.attach_card(row, _card_of.bind(row))
	for i: int in tab_buttons.size():
		tip.attach(tab_buttons[i], TAB_TIPS[i])
	heroes.add_tips(tips)
	pets.add_tips(tips)
	works.add_tips(tips)
	board.add_tips(tips)
	trader.add_tips(tips)
	strip.add_tips(tips)
	campsite.add_tips(tips)


## [param row]'s card, its name [code]bone[/code] as an upgrade's is.
func _card_of(row: ShopRow) -> UiTip.Card:
	CardTint.show(tip, UiColours.BONE)
	return row.card(_simulation)


## Brings every row up to date with the simulation while the shop is open, runs the flashes, and
## tells the bar its tag. Called every frame by the HUD; tests call it.
func advance(delta: float) -> void:
	if _simulation == null:
		return
	var catching_up: bool = _world != null and _world.catching_up()
	var open_now: bool = is_open()
	if open_now or catching_up or _lively > 0.0:
		_lively = maxf(_lively - delta, 0.0)
		for row: ShopRow in rows:
			if catching_up:
				row.stop()
			if open_now:
				row.refresh(_simulation.upgrades, _simulation.party, delta)
			else:
				row.run_on(delta)
				if row.flash() > 0.0 or row.stepping():
					_lively = maxf(_lively, LIVELY_SECONDS)
	_asks.forget(_simulation.tick - ASK_TICKS)
	if _asked_auto_buy >= 0 and (_asked_auto_buy == 1) == _simulation.camp.auto_buy:
		_asked_auto_buy = -1
	auto_buy_button.show_on(auto_buy_on())
	if open_now and _page == Page.HEROES:
		heroes.refresh()
	if open_now and _page == Page.PETS:
		pets.refresh()
	works.advance(delta)
	if open_now and _page == Page.WORKS:
		works.refresh()
	board.advance(delta)
	if open_now and _page == Page.BOARD:
		board.refresh()
	if open_now and _page == Page.TRADER:
		trader.refresh(delta)
	if _waits_stale:
		_count_waits()
	if _board_stale:
		_count_board()
	if open_now:
		_pin(heroes_tag, _heroes_waiting, delta)
		_pin(works_tag, _works_waiting, delta)
		_pin(board_tag, board_waiting(), delta)
		_pin(trader_tag, trader.waiting(), delta)
		# The camp opens at the fire, even reopened while its close still eases out.
		if not _camp_was_open:
			campsite.look_from_start()
		campsite.refresh()
		campsite.advance(delta)
		strip.refresh()
		strip.light(_page, works.chosen())
		# An empty look forgets what was counted, so the tag is counted anew as the window closes.
		_counted_from.begin()
		_counted_from.changed()
		_show_badge(0)
	elif _count_changed():
		counted += 1
		var waiting: int = _heroes_waiting + _works_waiting + board_waiting()
		waiting += trader.waiting()
		_show_badge(
			affordable_count() + RosterTab.recruitable(_simulation) + pets.unseen() + waiting
		)
	_camp_was_open = open_now


## True when anything the closed window's tag counts has changed since it was last counted: the
## gold, each resource, each upgrade's rank, who is in the colony, which classes wait and how
## many pets are new.
func _count_changed() -> bool:
	var party: Party = _simulation.party
	_counted_from.begin()
	_counted_from.see(party.gold)
	for id: StringName in Content.resource_ids():
		_counted_from.see(party.resource(id))
	for row: ShopRow in rows:
		_counted_from.see(_simulation.upgrades.rank(row.id))
		_counted_from.see(_simulation.upgrades.is_open(row.id))
	_counted_from.see(party.heroes.size())
	_counted_from.see(party.bench.size())
	for class_id: StringName in party.artifacts:
		_counted_from.see(_simulation.roster.is_waiting(class_id))
	_counted_from.see(pets.unseen())
	_counted_from.see(_heroes_waiting)
	_counted_from.see(_works_waiting)
	_counted_from.see(board_waiting())
	_counted_from.see(trader.waiting())
	return _counted_from.changed()


## True when the switch shows auto-buy as on: the switch asked for, until the simulation applies
## it, then the simulation's own.
func auto_buy_on() -> bool:
	if _asked_auto_buy >= 0:
		return _asked_auto_buy == 1
	return _simulation != null and _simulation.camp.auto_buy


## Asks the simulation to switch auto-buy over, if the shop is open on a shelf's tab; otherwise
## does nothing.
func toggle_auto_buy() -> void:
	if not is_open() or _simulation == null or not _shelves.has(_page):
		return
	var enabled: bool = not auto_buy_on()
	_asked_auto_buy = 1 if enabled else 0
	_simulation.camp.set_auto_buy(enabled)
	advance(0.0)


## What waits on each tab: heroes back, and the idle workshops, the payable stages and a
## draught to pour.
func heroes_waiting() -> int:
	return _heroes_waiting


func works_waiting() -> int:
	return _works_waiting


## The requests done and waiting to be handed in.
func board_waiting() -> int:
	return _board_waiting


## Asks the board how many requests are done. Without a world nothing is heard, so it is asked
## again on every frame.
func _count_board() -> void:
	_board_stale = _world == null
	board_counted += 1
	_board_waiting = _simulation.requests.waiting()


## Works out what waits from the simulation: the heroes back with a haul, what
## [method WorksTab.waiting] finds at the works and a draught to pour. Without a
## world nothing is heard, so it is worked out again on every frame.
func _count_waits() -> void:
	_waits_stale = _world == null
	waits_counted += 1
	_heroes_waiting = _simulation.gathering.waiting()
	WorksTab.waiting(_simulation.works, _idle, _payable)
	var draught: bool = DraughtWords.waits(_simulation)
	_works_waiting = _idle.size() + _payable.size() + (1 if draught else 0)
	if works != null:
		works.mark(_idle, _payable, draught)


## Notes that [param event] may have moved what waits: a trip ended or collected, a workshop's
## batch or level, a stage raised, a draught poured or spent, or a resource a batch takes gained
## or spent.
func _note_waits(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.RESOURCE_GAINED:
		_waits_stale = _waits_stale or _batch_inputs.has(event.target_id)
	else:
		_waits_stale = true


## A marker for [param tab]'s top right corner, hidden until it counts something.
func _tag_on(tab: UiButton, tag_name: String) -> UiBadge:
	var tag := UiBadge.new()
	tag.name = tag_name
	tab.add_child(tag)
	return tag


## Shows [param count] on [param tag] at its tab's top right corner while above 0, and runs its
## pulse on by [param delta] seconds.
func _pin(tag: UiBadge, count: int, delta: float) -> void:
	tag.count = count
	var shown: bool = count > 0
	if tag.visible != shown:
		tag.visible = shown
	if not shown:
		return
	var tab: Control = tag.get_parent() as Control
	var at := Vector2(tab.size.x - PIN_IN, -PIN_IN)
	if tag.position != at:
		tag.position = at
	tag.advance(delta)


## How many upgrades, of either shelf, the party can pay both prices of the next rank of.
func affordable_count() -> int:
	if _simulation == null:
		return 0
	var count: int = 0
	for row: ShopRow in rows:
		if _simulation.upgrades.can_pay(row.id, _simulation.party):
			count += 1
	return count


## Asks the simulation to buy the next rank of row [param index] (0-based) of the shelf showing,
## if the shop is open on a shelf's tab and the party can pay for it; otherwise does nothing.
func buy_row(index: int) -> void:
	_buy_on(_page, index)


## Buys row [param index] of the shelf on tab [param on], as [method buy_row] does, only while
## that tab shows.
func _buy_on(on: Page, index: int) -> void:
	if not is_open() or _page != on or not _shelves.has(on):
		return
	var shelf: Array = _shelves[on]
	if index < 0 or index >= shelf.size():
		return
	var row: ShopRow = shelf[index]
	row.refresh(_simulation.upgrades, _simulation.party, 0.0)
	(colony_scroll if on == Page.COLONY else upgrades_scroll).ensure_control_visible(row)
	if row.affordable():
		_simulation.camp.buy_upgrade(row.id)
		_asks.add(row.id, _simulation.tick)


## The tab showing (or the one that will show when the window next opens).
func page() -> Page:
	return _page


## Shows tab [param which]: its button is lit and only its content shows. A choice of swap is
## dropped.
func set_page(which: Page) -> void:
	var opening: bool = which == Page.WORKS and _page != which
	if which == Page.BOARD and _page != which:
		board.shown()
	if which == Page.TRADER:
		trader.shown()
	_page = which
	heroes.drop_choice()
	if opening:
		_open_works()
	_show_page()
	_fit()
	if is_open():
		advance(0.0)


func _shown() -> void:
	if _page == Page.WORKS:
		_open_works()
	if _page == Page.BOARD:
		board.shown()
	if _page == Page.TRADER:
		trader.shown()
	strip.refresh()  # whether it shows is part of what is fitted
	_follow_room()
	var holder: UiWindow = window()
	if holder != null and not holder.resized.is_connected(_keep_whole):
		holder.resized.connect(_keep_whole)
	# Opened over a hero window, it will stand under that one's title bar: its tab is shortened
	# for that before its place is worked out, then fitted again where it stands.
	_fit_at(_cascaded_top())
	_fit.call_deferred()
	advance(0.0)


## Where the window's top will stand as it opens: under the title bar of the lowest hero window
## open, or where it is.
func _cascaded_top() -> float:
	var holder: UiWindow = window()
	var ui: UiRoot = _layer()
	if holder == null or ui == null:
		return 0.0
	var top: float = holder.position.y
	for other: UiWindow in ui.windows.order():
		if other is HeroWindow and other.is_open():
			top = maxf(top, other.position.y + HeroWindows.CASCADE.y)
	return top


## Keeps a window the player moved wholly in the room as it grows: the scene grows with the room,
## after the window was kept inside it.
func _keep_whole() -> void:
	var holder: UiWindow = window()
	var ui: UiRoot = _layer()
	if holder == null or ui == null or not holder.placed or holder.is_dragging():
		return
	holder.fit_in(Vector2(ui.room()))


func _hidden() -> void:
	heroes.drop_choice()
	campsite.things.stop_swells()
	for row: ShopRow in rows:
		row.show_under_mouse(false)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = KeyBook.fresh_key(event)
	if key == null or (key.keycode != KEY_Q and key.keycode != KEY_E) or not _in_front():
		return
	var step: int = 1 if key.keycode == KEY_E else TAB_NAMES.size() - 1
	set_page(((_page + step) % TAB_NAMES.size()) as Page)
	get_viewport().set_input_as_handled()


## Esc with a choice of swap made, or the sending panel open, drops it; the window stays open (a
## second Esc closes it). Heard before the windows hear it.
func _input(event: InputEvent) -> void:
	if not KeyBook.pressed(event, KEY_ESCAPE) or not _in_front():
		return
	if heroes.chosen() < 0 and not heroes.trip_panel.visible:
		return
	heroes.drop_choice()
	get_viewport().set_input_as_handled()


## True while the Camp is open and the front window of all.
func _in_front() -> bool:
	var holder: UiWindow = window()
	if holder == null or not holder.is_open():
		return false
	var windows: UiWindows = holder.get_parent() as UiWindows
	return windows == null or windows.front() == holder


func _build_heroes(simulation: Simulation, world: World) -> void:
	heroes_scroll = _scroll("HeroesScroll")
	heroes = RosterTab.new()
	heroes.moment = moment
	heroes.trips = strip.trips
	heroes_scroll.add_child(heroes)
	heroes.setup(simulation, world, WIDE - SCROLL_ROOM)
	heroes.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_fit()
	_show_page()


## A tab's button shows its tab; the Board's and the Trader's also bring what
## they are of into view.
func _on_tab_pressed(which: Page) -> void:
	set_page(which)
	if which == Page.BOARD:
		campsite.show_spot(CampBoard.SPOT)
	elif which == Page.TRADER and _simulation.trader.is_here():
		campsite.show_spot(CampTrader.SPOT)


## A tile of the strip shows its tab, a work's on that work, and its place in the camp: the fire
## for the gatherers. A work not offered yet shows the one that brings it.
func _on_tile_picked(id: StringName) -> void:
	match id:
		CampStrip.GATHERING:
			set_page(Page.HEROES)
			campsite.pan_to(0.0)
		CampStrip.BOARD:
			_on_tab_pressed(Page.BOARD)
		CampReadings.TRADER:
			_on_tab_pressed(Page.TRADER)
		_:
			var work: StringName = strip.work_of(id)
			if not works.works_offered().has(work):
				work = CampWorkshop.KILN if id == CampStrip.BEACON else CampWorkshop.APOTHECARY
			show_work(work)
			var stands: bool = CampSpots.SPOTS.has(work)
			campsite.show_spot(work if stands else CampWorkshop.APOTHECARY)


func _on_hero_picked(_hero_id: int) -> void:
	set_page(Page.HEROES)


## Shows the tab of upgrade [param id]'s shelf, scrolled to its row.
func _on_thing_picked(id: StringName) -> void:
	var tab: Page = _tab_of(id)
	set_page(tab)
	for row: ShopRow in rows:
		if row.id == id:
			# The tab was hidden: its rows are laid out only at the end of this frame.
			var scroll: ScrollContainer = colony_scroll if tab == Page.COLONY else upgrades_scroll
			scroll.ensure_control_visible.call_deferred(row)
			break


## Sizes the scene and the tabs. The scene is as tall as the room under the window's default
## place leaves once the tab row, [constant ROWS_SHOWN] rows and the foot have theirs, between
## [constant CampScene.LEAST_TALL] and [constant CampScene.MOST_TALL]. Every tab takes the room
## under it down to [constant HudFrame.FRAME_GAP] above the button bar, where the window is now
## (a shelf's rows less the foot), never under a row, and scrolls past it. Off a layer with a bar
## the scene is at its least and each tab as tall as those rows and the foot. Sizes are
## known only once the window is themed, in the tree: they are worked out again as it opens,
## moves, changes tab and as the cards change.
func _fit() -> void:
	_fit_at(window().position.y if window() != null else 0.0)


## Fits as [method _fit] does for the window's top at [param top].
func _fit_at(top: float) -> void:
	var scene_tall: float = _scene_tall()
	var scene := Vector2(WIDE, scene_tall)
	if campsite.custom_minimum_size != scene:
		campsite.custom_minimum_size = scene
	var foot: float = _foot_tall()
	var room: float = _room_under(scene_tall, top)
	if is_inf(room):
		room = _rows_tall() + foot
	var shelf_tall: float = maxf(room - foot, ShopRow.HEIGHT)
	_size_to(upgrades_scroll, shelf_tall)
	_size_to(colony_scroll, shelf_tall)
	heroes.fit_width(WIDE - SCROLL_ROOM)
	_size_to(heroes_scroll, shelf_tall + foot)
	if pets != null:
		pets.fit_width(WIDE - SCROLL_ROOM)
		_size_to(pets_scroll, shelf_tall + foot)
	if works != null:
		works.fit_width(WIDE)
		_size_to(works_scroll, shelf_tall + foot)
	if trader_scroll != null:
		_size_to(board_scroll, shelf_tall + foot)
		_size_to(trader_scroll, shelf_tall + foot)


func _size_to(scroll: ScrollContainer, tall: float) -> void:
	var fitted := Vector2(WIDE, tall)
	if scroll.custom_minimum_size != fitted:
		scroll.custom_minimum_size = fitted


## The scene's height for the room the window has at its entry's place ([WindowBook]), which is
## its default place but where an open window took it elsewhere.
func _scene_tall() -> float:
	var holder: UiWindow = window()
	var ui: UiRoot = _layer()
	if holder == null or ui == null:
		return CampScene.LEAST_TALL
	if _entry == null:
		for entry: WindowEntry in ui.entries:
			if entry.id == holder.window_id:
				_entry = entry
	var home: float = holder.default_place.y
	if _entry != null:
		var place: Vector2 = _entry.place.call(holder, ui.window_area(), ui.windows)
		home = place.y
	var room: float = _room_under(0.0, home)
	if is_inf(room):
		return CampScene.LEAST_TALL
	if not strip.visible:
		room -= STRIP_TALL  # the scene keeps its height as the strip comes
	return clampf(
		floorf(room - _rows_tall() - _foot_tall()), CampScene.LEAST_TALL, CampScene.MOST_TALL
	)


## UI pixels [constant ROWS_SHOWN] rows of a shelf take, a hairline between them.
static func _rows_tall() -> float:
	return ROWS_SHOWN * ShopRow.HEIGHT + (ROWS_SHOWN - 1)


## UI pixels a tab under a scene [param scene_tall] high has, with the window's top at
## [param top], before it comes within [constant HudFrame.FRAME_GAP] of the button bar's top; no
## end while the window is not on a layer with a bar.
func _room_under(scene_tall: float, top: float) -> float:
	var holder: UiWindow = window()
	var ui: UiRoot = _layer()
	if holder == null or ui == null or ui.bar == null:
		return INF
	var chrome: float = holder.get_combined_minimum_size().y - get_combined_minimum_size().y
	var tabs_tall: float = tab_buttons[0].get_combined_minimum_size().y
	var strip_tall: float = STRIP_TALL if strip.visible else 0.0
	var above: float = scene_tall + strip_tall + tabs_tall + 3 * TABS_GAP + 1
	var bottom: float = ui.bar.rect_in(ui.room()).position.y - HudFrame.FRAME_GAP
	return floorf(bottom - top - chrome - above)


## UI pixels the foot under a shelf takes with the gap above it: worked out from its parts, as a
## hidden foot's measure is not kept up to date while the window themes itself.
func _foot_tall() -> float:
	return FOOT_GAP + 1 + AutoBuySwitch.HEIGHT


func _show_page() -> void:
	upgrades_scroll.visible = _page == Page.UPGRADES
	colony_scroll.visible = _page == Page.COLONY
	_foot_box.visible = _shelves.has(_page)
	heroes_scroll.visible = _page == Page.HEROES
	if pets_scroll != null:
		pets_scroll.visible = _page == Page.PETS
	if works_scroll != null:
		works_scroll.visible = _page == Page.WORKS
	if board_scroll != null:
		board_scroll.visible = _page == Page.BOARD
	if trader_scroll != null:
		trader_scroll.visible = _page == Page.TRADER
	for i: int in tab_buttons.size():
		tab_buttons[i].lit = i == _page


## A one-pixel [code]edge[/code] hairline across the window.
func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = UiColours.colour(UiColours.EDGE)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = 1
	return line


func _on_sim_event(event: SimEvent) -> void:
	if board != null and BoardTab.moves_pay(event.kind):
		board.pay_moved()
	if event.kind == SimEvent.Kind.PARTY_WIPED or BoardTab.hears(event.kind):
		_heard_aside(event)
		return
	if TraderTab.hears(event.kind):
		trader.hear(event)
		if is_open():
			campsite.trader.hear(event)
		return
	_note_waits(event)
	if event.kind == SimEvent.Kind.BATCH_FIRED or event.kind == SimEvent.Kind.WORKSHOP_BUILT:
		works.hear(event)  # one listener for the window: the Works tab hears through it
		if is_open():
			for workshop: CampWorkshop in campsite.workshop_list:
				workshop.hear(event)
		return
	if event.kind == SimEvent.Kind.GREAT_WORK_RAISED:
		_raised(event)
	elif event.kind == SimEvent.Kind.DRAUGHT_POURED:
		works.hear(event)
	elif event.kind == SimEvent.Kind.UPGRADE_BOUGHT:
		_bought(event)


## An upgrade bought: its row flashes, and steps and bursts when the player asked for it.
func _bought(event: SimEvent) -> void:
	if event.source_id < 0 or event.source_id >= rows.size():
		return
	var row: ShopRow = rows[event.source_id]
	var players: bool = _asks.take(row.id, event.tick)
	if _world != null and not _world.may_animate(event):
		return  # a stale purchase: the row simply shows the truth
	row.start_flash(event.amount)
	_lively = LIVELY_SECONDS
	if is_open():
		campsite.things.swell(row.id)
	if players:
		row.start_step(event.amount - 1)
		if moment != null and row.icon.is_visible_in_tree():
			moment.burst(row.icon, event)
	var def: UpgradeDef = Content.upgrade(row.id)
	if moment != null and ShopRow.is_milestone(def, event.amount):
		moment.announce(
			row.id,
			ShopRow.milestone_headline(def, event.amount),
			ShopRow.milestone_line(def, event.amount),
			event
		)


## A wipe, which the camp's talk hears, or one of the board's events, which the Board tab and
## the camp's board hear through this one listener.
func _heard_aside(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.PARTY_WIPED:
		campsite.talk.wiped_at(event.tick)
		return
	_board_stale = true
	if board == null:
		return
	board.hear(event)
	if is_open():
		campsite.board.hear(event)


## A stage of a great work raised: heard fresh while the Camp is open, it swells in its new look
## and a banner names the stage.
func _raised(event: SimEvent) -> void:
	works.hear(event)
	if not is_open() or (_world != null and not _world.may_animate(event)):
		return
	for work: CampGreatWork in campsite.great_works:
		if Content.great_work_ids().find(work.id) == event.source_id:
			work.announce(event, moment)
