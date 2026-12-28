class_name ShopWindow
extends WindowContent
## The Camp window on the UI layer, [constant WIDE] UI pixels across and [constant BAR_ROOM] more,
## kept for a scroll bar whether or not one shows, so it is the same on every tab: on top the camp
## itself ([member campsite], a [CampScene]), then the row of tab buttons ([CampTabs]) with the
## round's button at its end, then the tab. The Upgrades tab is
## the upgrade shop: one row ([ShopRow]) per upgrade of the Camp's shelf ([ShopShelf]), what is
## still for sale first and what is mastered, short, after it. The Buildings tab lists the
## Colony's shelf the same way, in [member colony_scroll]; each row's number key is its place in
## shop order, wherever it stands. Under either shelf stands one foot, outside what scrolls: the
## Auto-buy switch ([AutoBuySwitch]) at its left and a sentence in [code]soft[/code] at its right
## saying what it does, under a hairline. The Heroes tab ([RosterTab], in [member heroes_scroll])
## is where heroes are recruited and the four going down are chosen. The Pets tab ([PetsTab], in
## [member pets_scroll]) is where a pet found is sent down with the party. The Works tab
## ([WorksTab], in [member works_scroll]) builds the workshops, queues their batches and raises
## the great works. The Requests tab (in [member requests_scroll]) shows the notice
## board's requests; showing it from its button brings the camp's board into view, and the board
## clicked in the camp shows it. Every tab takes the room under the scene down to
## [constant HudFrame.FRAME_GAP] above the button bar and scrolls past it; the scene is as tall as
## its window's default place leaves once [constant ROWS_SHOWN] rows, the foot and the Works tab's
## tiles have their room ([method _fit]). It opens over the running game, never pauses it, and
## opens on the tab it last showed, unless that is a shelf with nothing left to buy and nobody
## asked for it ([method _leave_finished]). A figure clicked in the scene shows the Heroes tab.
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
## the front window on its Upgrades or Buildings tab (the window keys hear them); [kbd]Q[/kbd] and
## [kbd]E[/kbd] change tab, and [kbd]Esc[/kbd] closes the trip panel open on the Heroes tab (else
## it closes the window), while the Camp is in front. While it is
## closed, it words nothing. A shelf out of sight only runs its rows' glints on, and is brought up
## to date as it comes into view. The tag on the bar's Camp button, summed again when the simulation
## has stepped and as the window closes, counts the upgrades the party can pay for, on either
## shelf, the classes it can recruit, the pets found since the Pets tab last showed and what
## waits at the camp ([method WindowContent._show_badge]), as [member waits] counts it: each hero
## back with a haul, each work with something to do and each request done. Each tab's own share of
## it stands on its button ([method waiting_on]).
## A thing of the camp clicked shows its upgrade's tab, scrolled to its row, and a workshop or
## its keeper clicked shows the Works tab on that workshop; a purchase heard fresh
## while the Camp is open swells its thing ([method CampThings.swell]), and a workshop's level
## bought or batch done is that workshop's to show ([method CampWorkshop.hear]). The Beacon clicked
## shows the Works tab on the Beacon, and a stage of it raised, heard fresh while open, swells it
## and is announced.
##
## What a tab builds is in view as it is built: however that tab comes up, the camp is looked along
## to it ([method _look_along]), and to each work chosen on the Works tab's row.

## Its tabs, in the order of their buttons. [code]COLONY[/code] is the one named Buildings: it
## lists [enum UpgradeDef.Shelf]'s shelf of that name.
enum Page { UPGRADES, COLONY, HEROES, PETS, WORKS, REQUESTS }

## The window's id and title (its key is its entry's, in [WindowBook]).
const ID: StringName = &"shop"
const TITLE: String = "Camp"
## UI pixels between the tab row and the tab under it.
const TABS_GAP: int = 4
## What the Works tab's row of tiles takes with the gap under it.
const STRIP_TALL: float = CampTile.TALL + WorksTab.GAP
## A tab's width: a shelf's two columns and the gap; and the UI pixels beside it that a scroll
## bar takes when it shows.
const WIDE: float = ShopRow.WIDTH * 2 + ShopShelf.COLUMN_GAP
const BAR_ROOM: float = 6.0
## UI pixels between the board, the hairline and the trader on the Requests tab.
const ASKED_GAP: int = 6
## UI pixels of height that hold them all while the trader is here: with less, the requests are
## brief ([member BoardNote.brief]).
const ASKED_ROOM: float = 184.0
## The rows of a shelf the scene leaves room for at the window's default place.
const ROWS_SHOWN: int = 3
## UI pixels the Pets tab keeps clear at its right.
const SCROLL_ROOM: float = 12.0
## The sentence beside the Auto-buy switch.
const AUTO_BUY_LINE: String = "Buys the cheapest upgrade it can pay for"
## UI pixels between the rows and the foot.
const FOOT_GAP: int = 6
## Ticks an ask of the player's is remembered once made if its purchase is never heard (a shop
## with no world hears nothing): far longer than any purchase stays recent.
const ASK_TICKS: int = 100
## Seconds the closed window's rows are still run on after one last glinted or rolled.
const LIVELY_SECONDS: float = 0.5

## The row of tab buttons, and those buttons in [enum Page] order.
var tabs := CampTabs.new()
var tab_buttons: Array[UiButton] = tabs.buttons
## What the Upgrades tab and the Buildings tab scroll in.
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
## The Requests tab, the board over the trader, and what it scrolls in.
var board: BoardTab
var trader: TraderTab
var requests_scroll: ScrollContainer
## One row per upgrade, in [method Content.upgrade_ids] order: the Camp's shelf, then the
## Colony's.
var rows: Array[ShopRow] = []
## The Auto-buy switch at the foot of a shelf's tab, lit while auto-buy is on, and the sentence
## beside it.
var auto_buy_button: AutoBuySwitch
var auto_buy_caption: Label
## The tooltips of the rows, given by [method add_tips]; null until then.
var tip: UiTip
## How many times the closed window's tag was summed: a frame with no step of the simulation adds
## none, but for the one the window closes on.
var counted: int = 0
## What waits at the fire, the works and the board.
var waits := CampWaits.new()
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

## The camp over the tabs, and the Works tab's row of tiles.
var campsite := CampScene.new()
var strip: CampStrip
var _simulation: Simulation
var _world: World
var _page: Page = Page.UPGRADES
## The hairline between the board and the trader.
var _trader_line: ColorRect
## The foot under either shelf: a hairline, then the switch and its sentence.
var _foot_box: VBoxContainer
## The Upgrades tab's shelf and the Buildings tab's.
var _shelves: Dictionary[Page, ShopShelf] = {
	Page.UPGRADES: ShopShelf.new("Upgrades"), Page.COLONY: ShopShelf.new("Colony")
}
## True once a tab was asked for while the window was closed, until it next opens.
var _asked: bool = false
## The tabs with nothing in them yet. One that has opened leaves the list for good.
var _shut: Array[Page] = [Page.COLONY, Page.WORKS, Page.REQUESTS]
## The purchases the player asked for that have not been heard yet.
var _asks := ShopAsks.new()
## A switch asked for that the simulation has not applied yet (it applies on the next tick):
## 1 on, 0 off, -1 none.
var _asked_auto_buy: int = -1
## The simulation's tick when the closed window's tag was last summed; -1 before the first.
var _summed_at: int = -1
## Seconds a row may still be glinting or rolling while the window is closed: the rows are run
## on only until then.
var _lively: float = 0.0
## Whether the window was open at the last advance.
var _camp_was_open: bool = false
## The window book's entry for this window, found the first time the scene is sized.
var _entry: WindowEntry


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
	campsite.things.thing_picked.connect(show_upgrade)
	for id: StringName in campsite.workshops:
		campsite.workshops[id].picked.connect(show_work.bind(id))
	for work: CampGreatWork in campsite.great_works:
		work.picked.connect(show_work.bind(work.id))
	campsite.pets.picked.connect(set_page.bind(Page.PETS))
	campsite.board.picked.connect(set_page.bind(Page.REQUESTS))
	campsite.trader.picked.connect(set_page.bind(Page.REQUESTS))
	waits.setup(simulation)
	add_child(tabs)
	tabs.setup(simulation)
	tabs.picked.connect(_on_tab_pressed)
	var under_tabs: ColorRect = rule()
	add_child(under_tabs)
	upgrades_scroll = _scroll("UpgradesScroll")
	upgrades_scroll.add_child(_shelves[Page.UPGRADES])
	colony_scroll = _scroll("ColonyScroll")
	colony_scroll.add_child(_shelves[Page.COLONY])
	for id: StringName in Content.upgrade_ids():
		var tab: Page = _tab_of(id)
		var shelf: Array[ShopRow] = _shelves[tab].rows
		var row := ShopRow.new(id, shelf.size())
		row.buy_button.pressed.connect(_buy_on.bind(tab, shelf.size()))
		shelf.append(row)
		rows.append(row)
	_make_foot()
	# Only the scrolls reach into the bar's room; the picture stays on its grid of two pixels.
	for whole: Control in [campsite, tabs, under_tabs, _foot_box]:
		whole.custom_minimum_size.x = WIDE
		whole.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if world != null:
		var kinds: Array[SimEvent.Kind] = [
			SimEvent.Kind.UPGRADE_BOUGHT,
			SimEvent.Kind.BATCH_FIRED,
			SimEvent.Kind.WORKSHOP_BUILT,
			SimEvent.Kind.GREAT_WORK_RAISED,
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
	works.tile_chose.connect(_look_to)
	strip = works.strip
	requests_scroll = _scroll("RequestsScroll")
	var asked := VBoxContainer.new()
	asked.name = "Requests"
	asked.mouse_filter = Control.MOUSE_FILTER_IGNORE
	asked.add_theme_constant_override(&"separation", ASKED_GAP)
	requests_scroll.add_child(asked)
	board = BoardTab.new()
	board.moment = moment
	asked.add_child(board)
	board.setup(simulation, world)
	_trader_line = rule()
	asked.add_child(_trader_line)
	trader = TraderTab.new()
	trader.moment = moment
	asked.add_child(trader)
	trader.visibility_changed.connect(_follow_trader)
	trader.setup(simulation, world)
	_follow_trader()
	_fit()
	_show_page()
	for shelf: Page in _shelves:  # right before it is ever open
		_shelves[shelf].stand(simulation.upgrades, simulation.party)
	advance(0.0)


## The tab whose shelf holds upgrade [param id].
static func _tab_of(id: StringName) -> Page:
	if Content.upgrade(id).shelf == UpgradeDef.Shelf.COLONY:
		return Page.COLONY
	return Page.UPGRADES


## Shows the tab of the thing called [param id] and its place in the camp: a work's id (the
## draughts' too), [constant CampReadings.GATHERING] with the first hero back,
## [constant CampReadings.BOARD] or [constant CampReadings.TRADER]. A work not offered yet shows the
## one that brings it.
func show_thing(id: StringName) -> void:
	match id:
		CampReadings.GATHERING:
			set_page(Page.HEROES)
			_look_to_who_is_back()
		CampReadings.BOARD:
			_on_tab_pressed(Page.REQUESTS)
		CampReadings.TRADER:
			set_page(Page.REQUESTS)
			if _simulation.trader.is_here():
				campsite.show_spot(CampTrader.SPOT)
		_:
			var work: StringName = id
			if not works.works_offered().has(id):
				var beacon: bool = id == CampBeacon.BEACON
				work = CampWorkshop.KILN if beacon else CampWorkshop.APOTHECARY
			show_work(work)


## Shows the Works tab on work [param work_id].
func show_work(work_id: StringName) -> void:
	set_page(Page.WORKS)
	works.choose(work_id)
	if is_open():
		_look_along()
		advance(0.0)


## Looks along the camp to what the tab showing builds: the work chosen, or for a shelf the fire,
## as all that the upgrades stand as is about it. A tab that builds nothing, as the works before
## the first can be built, leaves the camp as the player looks at it.
func _look_along() -> void:
	if _shelves.has(_page):
		campsite.pan_to(0.0)
	elif _page == Page.WORKS and not _is_shut(_page):
		_look_to(works.chosen())


## Brings work [param work_id] into view in the camp; the draughts are poured at the apothecary.
func _look_to(work_id: StringName) -> void:
	var stands: bool = CampSpots.SPOTS.has(work_id)
	campsite.show_spot(work_id if stands else CampWorkshop.APOTHECARY)


## Brings the first hero back with a haul into view in the camp, or with nobody back the fire.
func _look_to_who_is_back() -> void:
	for seat: int in campsite.seated.size():
		if _simulation.gathering.state_of(campsite.seated[seat]) == Gathering.State.BACK:
			campsite.show_spot(CampScene.SEAT_SPOTS[seat])
			return
	campsite.pan_to(0.0)


## A tab's scroll, added to the window. It keeps the room its bar takes.
func _scroll(scroll_name: String, holder: Control = self) -> ScrollContainer:
	var made: ScrollContainer = scroll_box(scroll_name)
	made.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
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
	_foot_box.add_child(rule())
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
	tabs.add_tips(tips)
	heroes.add_tips(tips)
	pets.add_tips(tips)
	works.add_tips(tips)
	board.add_tips(tips)
	trader.add_tips(tips)
	campsite.add_tips(tips)


## [param row]'s card, its name [code]bone[/code] as an upgrade's is.
func _card_of(row: ShopRow) -> UiTip.Card:
	CardTint.show(tip, UiColours.BONE)
	return row.card(_simulation)


## Brings what shows up to date with the simulation while the shop is open (of the rows, the
## shelf's that shows), runs every row's flashes, and tells the bar its tag. Called every frame by
## the HUD; tests call it.
func advance(delta: float) -> void:
	if _simulation == null:
		return
	var catching_up: bool = _world != null and _world.catching_up()
	var open_now: bool = is_open()
	if open_now or catching_up or _lively > 0.0:
		_lively = maxf(_lively - delta, 0.0)
		for shelf: Page in _shelves:
			var shown: ShopShelf = _shelves[shelf]
			if catching_up:
				for row: ShopRow in shown.rows:
					row.stop()
			if open_now and shelf == _page:
				shown.refresh(_simulation.upgrades, _simulation.party, delta)
				continue
			for row: ShopRow in shown.rows:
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
	if open_now and _page == Page.REQUESTS:
		var tight: bool = requests_scroll.size.y < ASKED_ROOM and _simulation.trader.is_here()
		for note: BoardNote in board.notes:
			note.brief = tight
		board.refresh()
		trader.refresh(delta)
	waits.refresh()
	if open_now:
		for tab: int in Page.values():
			tabs.pin(tab, waiting_on(tab as Page), delta)
		_dim_shut()
		# The camp opens at the fire, even reopened while its close still eases out.
		if not _camp_was_open:
			campsite.look_from_start()
			_look_along()
		campsite.refresh()
		campsite.advance(delta)
		tabs.round_button.refresh()
		_show_badge(0)
	elif _camp_was_open or _simulation.tick != _summed_at:
		# Pets and the trader are seen while the window is open, with no step to tell of it.
		_summed_at = _simulation.tick
		counted += 1
		var waiting: int = 0
		for tab: int in Page.values():
			waiting += waiting_on(tab as Page)
		_show_badge(waiting)
	_camp_was_open = open_now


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


## What the Camp button counts for tab [param on]: the ranks of its shelf the party can pay for,
## the heroes back and the classes ready to join, the pets newly found, and what waits at the
## works, on the board and with the trader.
func waiting_on(on: Page) -> int:
	match on:
		Page.HEROES:
			return heroes_waiting() + RosterTab.recruitable(_simulation)
		Page.PETS:
			return pets.unseen()
		Page.WORKS:
			return works_waiting()
		Page.REQUESTS:
			return board_waiting() + trader.waiting()
	var count: int = 0
	for row: ShopRow in _shelves[on].rows:
		if _simulation.upgrades.can_pay(row.id, _simulation.party):
			count += 1
	return count


## What waits at the camp: the heroes back, and the works with something to do.
func heroes_waiting() -> int:
	return waits.heroes


func works_waiting() -> int:
	return waits.works.size()


## The requests done and waiting to be handed in.
func board_waiting() -> int:
	return waits.requests


## How many upgrades, of either shelf, the party can pay both prices of the next rank of.
func affordable_count() -> int:
	if _simulation == null:
		return 0
	return waiting_on(Page.UPGRADES) + waiting_on(Page.COLONY)


## Asks the simulation to buy the next rank of row [param index] (0-based) of the shelf showing,
## if the shop is open on a shelf's tab and the party can pay for it; otherwise does nothing.
func buy_row(index: int) -> void:
	_buy_on(_page, index)


## Buys row [param index] of the shelf on tab [param on], as [method buy_row] does, only while
## that tab shows.
func _buy_on(on: Page, index: int) -> void:
	if not is_open() or _page != on or not _shelves.has(on):
		return
	var shelf: Array[ShopRow] = _shelves[on].rows
	if index < 0 or index >= shelf.size():
		return
	var row: ShopRow = shelf[index]
	row.refresh(_simulation.upgrades, _simulation.party, 0.0)
	(colony_scroll if on == Page.COLONY else upgrades_scroll).ensure_control_visible(row)
	if row.affordable():
		_simulation.camp.buy_upgrade(row.id)
		_asks.add(row.id, _simulation.tick)


## Shows the tab of upgrade [param id]'s shelf, scrolled to its row, and what it stands as.
func show_upgrade(id: StringName) -> void:
	var tab: Page = _tab_of(id)
	set_page(tab)
	campsite.show_spot(StringName("thing_%s" % id))
	for row: ShopRow in rows:
		if row.id == id:
			# The tab was hidden: its rows are laid out only at the end of this frame.
			var scroll: ScrollContainer = colony_scroll if tab == Page.COLONY else upgrades_scroll
			scroll.ensure_control_visible.call_deferred(row)
			break


## Opens the window at the row of upgrade [param id], or for &"" on the tab it was left on.
func open_at(id: StringName) -> void:
	open()
	if id != &"":
		show_upgrade(id)


## The tab showing (or the one that will show when the window next opens).
func page() -> Page:
	return _page


## Shows tab [param which]: its button is lit and only its content shows, the trip panel closes and
## the camp is looked along to what the tab builds. While the window is closed, it opens on that
## tab, whatever is left to buy there.
func set_page(which: Page) -> void:
	_asked = not is_open()
	var comes: bool = _page != which and is_open()
	_page = which
	heroes.close_panel()
	if comes:
		_come_into_view()
	_show_page()
	_fit()
	if is_open():
		_look_along()
		advance(0.0)


## What the tab showing does as it comes into view: chosen while the window is open, or opened on.
func _come_into_view() -> void:
	match _page:
		Page.UPGRADES, Page.COLONY:
			_shelves[_page].stand(_simulation.upgrades, _simulation.party)
		Page.WORKS:
			works.opening(waits)
		Page.REQUESTS:
			board.shown()
			trader.shown()


func _shown() -> void:
	_leave_finished()
	_come_into_view()
	_follow_room()
	var holder: UiWindow = window()
	if holder != null and not holder.resized.is_connected(_keep_whole):
		holder.resized.connect(_keep_whole)
	# Opened over a hero window, it will stand under that one's title bar: its tab is shortened
	# for that before its place is worked out, then fitted again where it stands.
	_fit_at(_cascaded_top())
	_fit.call_deferred()
	advance(0.0)


## Turns, as the window opens with no tab asked for, from a shelf with nothing left to buy to the
## next tab along that still sells something, round past the last to the first.
func _leave_finished() -> void:
	var asked: bool = _asked
	_asked = false
	if asked or not _shelves.has(_page) or _sells(_page):
		return
	for step: int in range(1, Page.size()):
		var next: Page = ((_page + step) % Page.size()) as Page
		if _sells(next):
			_page = next
			_show_page()
			return


## True while tab [param on] has something to buy, now or later: a shelf until all of it is
## mastered, the Heroes tab until everyone is recruited. A pet is never bought; a batch, a draught
## and a trade always can be again.
func _sells(on: Page) -> bool:
	match on:
		Page.HEROES:
			var roster: Roster = _simulation.roster
			return roster.still_hidden() > 0 or not roster.waiting_at_camp().is_empty()
		Page.PETS:
			return false
		Page.WORKS, Page.REQUESTS:
			return true
	return not _shelves[on].is_finished(_simulation.upgrades)


## Draws faint the tabs whose page says only what will open it, until something on it can be seen.
func _dim_shut() -> void:
	for i: int in range(_shut.size() - 1, -1, -1):
		var on: Page = _shut[i]
		var shut: bool = _is_shut(on)
		tabs.dim(on, shut)
		if not shut:
			_shut.remove_at(i)


func _is_shut(on: Page) -> bool:
	match on:
		Page.WORKS:
			for id: StringName in Content.workshop_ids():
				if _simulation.expedition.travel.is_open(Content.workshop(id).opened_by):
					return false
			return true
		Page.REQUESTS:
			return not _simulation.requests.is_open() and not _simulation.trader.is_known()
	return _shelves[on].is_shut(_simulation.upgrades)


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
	heroes.close_panel()
	for row: ShopRow in rows:
		row.show_under_mouse(false)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = KeyBook.fresh_key(event)
	if key == null or (key.keycode != KEY_Q and key.keycode != KEY_E) or not _in_front():
		return
	var step: int = 1 if key.keycode == KEY_E else Page.size() - 1
	set_page(((_page + step) % Page.size()) as Page)
	get_viewport().set_input_as_handled()


## Esc with the trip panel open closes it; the window stays open (a second Esc closes it). Heard
## before the windows hear it.
func _input(event: InputEvent) -> void:
	if not KeyBook.pressed(event, KEY_ESCAPE) or not _in_front():
		return
	if not heroes.trip_panel.visible:
		return
	heroes.close_panel()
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
	heroes.trips = tabs.round_button.trips
	heroes_scroll.add_child(heroes)
	heroes.setup(simulation, world, WIDE)
	heroes.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)


## A tab's button shows its tab; that of the requests also brings the board into view.
func _on_tab_pressed(which: int) -> void:
	set_page(which as Page)
	if which == Page.REQUESTS:
		campsite.show_spot(CampBoard.SPOT)


func _on_hero_picked(_hero_id: int) -> void:
	set_page(Page.HEROES)


## Sizes the scene and the tabs. The scene is as tall as the room under the window's default
## place leaves once the tab row, [constant ROWS_SHOWN] rows, the foot and the Works tab's tiles
## have theirs, between [constant CampScene.LEAST_TALL] and [constant CampScene.MOST_TALL]. Every
## tab takes the room under it down to [constant HudFrame.FRAME_GAP] above the button bar, where
## the window is now (a shelf's rows less the foot), never under a row, and scrolls past it. Off a
## layer with a bar the scene is at its least and each tab as tall as those rows and the foot.
## Sizes are known only once the window is themed, in the tree: they are worked out again as it
## opens, moves, changes tab and as the cards change.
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
	_size_to(heroes_scroll, shelf_tall + foot)
	_size_to(pets_scroll, shelf_tall + foot)
	_size_to(works_scroll, shelf_tall + foot)
	_size_to(requests_scroll, shelf_tall + foot)


func _size_to(scroll: ScrollContainer, tall: float) -> void:
	var fitted := Vector2(WIDE + BAR_ROOM, tall)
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
	var tab: float = _rows_tall() + _foot_tall() + STRIP_TALL
	return clampf(floorf(room - tab), CampScene.LEAST_TALL, CampScene.MOST_TALL)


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
	var above: float = scene_tall + tabs_tall + 3 * TABS_GAP + 1
	var bottom: float = ui.bar.rect_in(ui.room()).position.y - HudFrame.FRAME_GAP
	return floorf(bottom - top - chrome - above)


## UI pixels the foot under a shelf takes with the gap above it: worked out from its parts, as a
## hidden foot's measure is not kept up to date while the window themes itself.
func _foot_tall() -> float:
	return FOOT_GAP + 1 + AutoBuySwitch.HEIGHT


## The line over the trader's part shows only while there is a part to divide off.
func _follow_trader() -> void:
	_trader_line.visible = trader.visible


func _show_page() -> void:
	upgrades_scroll.visible = _page == Page.UPGRADES
	colony_scroll.visible = _page == Page.COLONY
	_foot_box.visible = _shelves.has(_page)
	heroes_scroll.visible = _page == Page.HEROES
	pets_scroll.visible = _page == Page.PETS
	works_scroll.visible = _page == Page.WORKS
	requests_scroll.visible = _page == Page.REQUESTS
	tabs.light(_page)


## A one-pixel [code]edge[/code] hairline across the window.
static func rule() -> ColorRect:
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


## A wipe, which the camp's talk hears, or one of the board's events, which the Requests tab and
## the camp's board hear through this one listener.
func _heard_aside(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.PARTY_WIPED:
		campsite.talk.wiped_at(event.tick)
		return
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
