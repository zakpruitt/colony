class_name RosterTab
extends VBoxContainer
## The Camp window's Heroes tab: who goes down, who waits at camp, and who could join.
##
## Two groups of hero cards ([RosterCard]), [code]Going down[/code] (the four, in formation
## order) and [code]At Camp[/code] (the bench, by id), two cards to a row; then, while a class
## whose artifact was found waits, [code]Found[/code]: a row per class, as wide as the two
## columns above so every group ends on the same right edge; last, a line telling how many heroes
## are still out there, while any is. As the tab is shown the classes that can be paid for come
## before the rest, [code]Found[/code] stands above [code]At Camp[/code] if nobody is on the bench
## ([method _take_order]), and the tab scrolls to those classes ([method _lead_to_payable]).
## Each heading is bold [code]soft[/code] with an [code]edge[/code] hairline after it to the
## tab's right ([method rule_after]). A waiting class's tooltip names the artifact found and the
## level the hero would arrive at.
##
## A swap is two clicks: a card's [code]Swap out[/code] (going down) or [code]Swap in[/code] (at
## camp) lights it ([method chosen]) and its button turns to [code]Cancel[/code]; the other
## group's buttons turn to [code]Choose[/code], and one of them asks the simulation for the swap
## ([method Roster.swap]), while its own group's are off. [code]Cancel[/code], a click on a card
## of its own group, or [kbd]Esc[/kbd] with the Camp in front ([ShopWindow]) drops the choice and
## asks for nothing. A swap button is on only while someone of the other group is free to be
## chosen; off, its tip says why. Whom to choose is said in the other group's heading row, after its
## words ([member choosing_line]). A choice is dropped when its last one to choose is sent away. A
## swap asked for names the other hero on both cards ([constant RosterCard.SWAPS_WITH]) until it is
## made or dropped. A click on a hero's picture opens its window ([method HeroWindows.open_hero]).
##
## A benched hero with no trip is sent gathering from its card's [code]Gather[/code]: the card is
## lit, its button turns to [code]Cancel[/code] and [member trip_panel] opens under the bench's
## cards; a row's [code]Send[/code] there asks [method Gathering.send] and closes it, as
## [code]Cancel[/code], [kbd]Esc[/kbd] and leaving the tab do asking nothing. It closes too when
## its hero is sent or swapped from elsewhere ([CampRound]). One panel is open at a time, and none
## while a swap is chosen (the Gather buttons are off then). While it is open the [code]Going
## down[/code] group is hidden, so the bench and the panel fit the page. A hero out is called home
## ([method Gathering.call_home]) and one back collected ([method Gathering.collect]) from the same
## button; a button pressed twice in one tick asks once.
##
## The cards are made again the moment the colony changes (a find, a recruit, a swap), in the
## frame the event is heard in, open or not; their words are brought up to date only while the
## tab shows ([method refresh]), and only when what they are made from changed. A find heard fresh
## gets a banner, a recruit a burst of its card and a banner, a swap a burst of both cards, and what
## a trip found, as it is collected, a burst of its hero's card; a stale event, or one heard while
## the world catches up, only moves the cards.
##
## A hero back says so on its card with what it found ([method TripTale.back_text]), and its
## [code]Collect[/code]'s tip is the trip's tale over what collecting gives.

const GOING_WORDS: String = "Going down"
const BENCH_WORDS: String = "At Camp"
const WAITING_WORDS: String = "Found"
const EMPTY_WORDS: String = "No one at Camp."
## The same while a class in Found, over it, can be paid for.
const EMPTY_RECRUIT: String = "No one at Camp. Recruit above."
## Why a swap button is off, its tip: no one at camp could come down, no one going down could be
## replaced, or another card of its group is chosen.
const BENCH_EMPTY: String = "No one is at Camp to take its place."
const BENCH_BACK: String = "Collect a haul first: no one else at Camp is free."
const BENCH_BUSY: String = "Everyone at Camp is out gathering or waiting to swap."
const FIELD_WAITS: String = "Everyone going down is already waiting to swap."
const CHOOSING_FIRST: String = "Finish the swap you started first, or cancel it."
## UI pixels: the gap between cards, above each heading, and between the tab's parts.
const CARD_GAP: int = 4
const SECTION_GAP: int = 6
const PART_GAP: int = 2
## The same three, up and down, where only closing them keeps the tab from scrolling.
const CARD_GAP_CLOSE: int = 2
const SECTION_GAP_CLOSE: int = 0
const PART_GAP_CLOSE: int = 1
## UI pixels between a heading's words and its hairline.
const HEADING_GAP: int = 6
## Hero cards to a row.
const COLUMNS: int = 2

## The hero cards going down (formation order) and at camp (id order), and the waiting classes'
## cards (in the order [method _take_order] gave).
var field_cards: Array[RosterCard] = []
var bench_cards: Array[RosterCard] = []
var recruit_cards: Array[RosterCard] = []
## Last on the tab: how many heroes are still out there; hidden while none is.
var hidden_line: Label
## In the heading row of the group to choose from while a card is lit: whom to choose ("" while
## none is).
var choosing_line: Label
## In the At Camp group while no hero is benched.
var empty_line: Label
var going_heading: Label
var bench_heading: Label
var waiting_heading: Label
## Opens a hero's window from its picture; given by [UiRoot], null without one.
var hero_windows: HeroWindows
## Marks the colony's changes: bursts and banners. Given through [ShopWindow]; null for none.
var moment: UiMoment
## Told of each trip collected from a card, so its hero can be sent there again. Given by the
## Camp; null for none.
var trips: CampRound
## Under the bench's cards while a hero is being sent: where to and for how long.
var trip_panel: TripPanel

var _simulation: Simulation
var _world: World
var _tip: UiTip
## UI pixels the tab is laid out across.
var _width: float = 0.0
var _going: GridContainer
## What the Going down group is made of, and the space it leaves over the bench's heading: hidden
## while the trip panel is open.
var _going_parts: Array[Control] = []
var _bench: GridContainer
## The Found heading's row, and the space over it or over the line of those out there.
var _waiting_line: Control
var _waiting_space: Control
## The space over each heading but the first.
var _spaces: Array[Control] = []
var _waiting: VBoxContainer
## The waiting classes top to bottom, and whether their group stands over At Camp, both as the tab
## was last shown ([method _take_order]).
var _found_order: Array[StringName] = []
var _found_above: bool = false
## The hero id of the lit card, or -1.
var _chosen: int = -1
## The hero id the trip panel is open for, or -1.
var _sending: int = -1
## The tick each hero's trip button last asked the simulation on.
var _asked_at: Dictionary[int, int] = {}
## The page's height and the tab's own when the gaps were last chosen ([method _fit_gaps]).
var _gaps_for: Vector2 = Vector2.ZERO
## What the cards were last made from, and what their words were.
var _made_from: ShownValues = ShownValues.new()
var _worded_from: ShownValues = ShownValues.new()


func _init() -> void:
	name = "RosterTab"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", PART_GAP)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _simulation != null and is_visible_in_tree():
		_take_order()
		_stand_in_order()
		# Its cards have their places only once the containers are laid out, later this frame.
		_lead_to_payable.call_deferred()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for card: RosterCard in bench_cards:
		if card.points_tag.visible:
			card.points_tag.advance(delta)


## Call once: the tab shows [param simulation]'s colony across [param width] UI pixels, and hears
## [param world]'s events (null: none).
func setup(simulation: Simulation, world: World, width: float) -> void:
	_simulation = simulation
	_world = world
	_width = width
	going_heading = _heading("GoingDown", GOING_WORDS, 0)
	_going = _grid("Going")
	bench_heading = _heading("AtCamp", BENCH_WORDS, SECTION_GAP)
	var bench_line: Control = bench_heading.get_parent() as Control
	_going_parts = [going_heading.get_parent() as Control, _going, _spaces[0]]
	_bench = _grid("Bench")
	trip_panel = TripPanel.new()
	trip_panel.sent.connect(_on_sent)
	add_child(trip_panel)
	empty_line = WindowText.label("Empty", EMPTY_WORDS, UiColours.SOFT)
	add_child(empty_line)
	choosing_line = WindowText.label("Choosing", "", UiColours.GOLD)
	choosing_line.visible = false
	bench_line.add_child(choosing_line)
	waiting_heading = _heading("Waiting", WAITING_WORDS, SECTION_GAP)
	_waiting_line = waiting_heading.get_parent() as Control
	_waiting_space = _spaces[-1]
	_waiting = VBoxContainer.new()
	_waiting.name = "Recruits"
	_waiting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_waiting.add_theme_constant_override(&"separation", CARD_GAP)
	add_child(_waiting)
	hidden_line = WindowText.label("Hidden", "", UiColours.SOFT)
	add_child(hidden_line)
	if world != null:
		var kinds: Array[SimEvent.Kind] = [
			SimEvent.Kind.ARTIFACT_FOUND,
			SimEvent.Kind.HERO_RECRUITED,
			SimEvent.Kind.HERO_FIELDED,
			SimEvent.Kind.TRIP_FIND,
		]
		world.listeners.hear(_on_sim_event, kinds)
	_make_cards()


## Gives the cards their tooltips, and those made later too.
func add_tips(tips: UiTip) -> void:
	_tip = tips
	trip_panel.add_tips(tips)
	_tip_cards()


## Brings the cards and their words up to date with the simulation. Called every frame the tab
## shows; it words only what changed.
func refresh() -> void:
	if _simulation == null:
		return
	_follow_colony()
	if _sending >= 0 and not _at_rest(_sending):
		_close_panel()
	_word()
	for card: RosterCard in bench_cards:
		var out: bool = _simulation.gathering.state_of(card.hero_id) == Gathering.State.OUT
		card.show_progress(
			CampProgress.trip(_simulation.gathering, card.hero_id) if out else CampProgress.NONE
		)
	for card: RosterCard in recruit_cards:
		card.show_gold(_simulation.roster.lacks(card.class_id))
	_fit_gaps()


## The hero id of the lit card, or -1.
func chosen() -> int:
	return _chosen


## The hairline after heading [param label], or null for a label that is no heading.
func rule_after(label: Label) -> ColorRect:
	var line: HBoxContainer = label.get_parent() as HBoxContainer
	if line == null or line.get_parent() != self:
		return null
	return line.get_node_or_null(^"Rule") as ColorRect


## Unlights the lit card and closes the trip panel, asking for nothing.
func drop_choice() -> void:
	_close_panel()
	_light(-1)


## The line telling of [param count] classes whose artifacts are not found yet.
static func hidden_text(count: int) -> String:
	if count == 1:
		return "1 more hero is out there. Its artifact lies in caches down the side paths."
	return (
		"%d more heroes are out there. Their artifacts lie in caches down the side paths." % count
	)


## How many classes [param simulation]'s party can recruit now.
static func recruitable(simulation: Simulation) -> int:
	var count: int = 0
	for class_id: StringName in simulation.party.artifacts:
		if simulation.roster.can_recruit(class_id):
			count += 1
	return count


# --- Cards ---------------------------------------------------------------------


## Makes the cards again if who is in the colony, or who waits, changed; true if they were.
func _follow_colony() -> bool:
	var party: Party = _simulation.party
	_made_from.begin()
	for hero: Hero in party.heroes:
		_made_from.see(hero.id)
	_made_from.see(-1)
	for hero: Hero in party.bench:
		_made_from.see(hero.id)
	_made_from.see(-1)
	for class_id: StringName in party.artifacts:
		_made_from.see(_simulation.roster.is_waiting(class_id))
	_made_from.see(_simulation.roster.still_hidden())
	if not _made_from.changed():
		return false
	_make_cards()
	return true


func _make_cards() -> void:
	_chosen = -1
	_close_panel()
	for card: RosterCard in field_cards + bench_cards + recruit_cards:
		card.get_parent().remove_child(card)
		card.queue_free()
	field_cards.clear()
	bench_cards.clear()
	recruit_cards.clear()
	var hero_width: float = floorf((_width - CARD_GAP * (COLUMNS - 1)) / COLUMNS)
	var party: Party = _simulation.party
	for hero: Hero in party.heroes:
		field_cards.append(_hero_card(hero, false, hero_width, _going))
	for hero: Hero in party.bench:
		bench_cards.append(_hero_card(hero, true, hero_width, _bench))
	for class_id: StringName in _simulation.roster.waiting_at_camp():
		var card: RosterCard = RosterCard.for_recruit(class_id, hero_width * COLUMNS + CARD_GAP)
		card.recruit_button.pressed.connect(_recruit.bind(class_id))
		_waiting.add_child(card)
		recruit_cards.append(card)
	empty_line.visible = bench_cards.is_empty()
	_bench.visible = not bench_cards.is_empty()
	_waiting.visible = not recruit_cards.is_empty()
	var unfound: int = _simulation.roster.still_hidden()
	if unfound > 0:
		var lines: Array[String] = WindowText.wrap(hidden_text(unfound), _width)
		WindowText.set_text(hidden_line, "\n".join(PackedStringArray(lines)))
	hidden_line.visible = unfound > 0
	_waiting_line.visible = _waiting.visible
	# With no card over it the line of those out there follows the one that says so.
	_waiting_space.visible = _waiting.visible or (unfound > 0 and _bench.visible)
	if not is_visible_in_tree():
		_take_order()
	_stand_in_order()
	_worded_from = ShownValues.new()
	_tip_cards()
	_word()


## Takes the order of the waiting classes, those that can be paid for now first and each part in
## [method Roster.waiting_at_camp] order, and whether Found stands over At Camp: it does while
## the bench is empty. Both hold until the tab is next shown, so nothing moves under a pointer about
## to click.
func _take_order() -> void:
	var roster: Roster = _simulation.roster
	var waiting: Array[StringName] = roster.waiting_at_camp()
	_found_order = waiting.filter(roster.can_recruit)
	for class_id: StringName in waiting:
		if not _found_order.has(class_id):
			_found_order.append(class_id)
	_found_above = _simulation.party.bench.is_empty()


## Stands the groups and the waiting classes' cards in the order taken as the tab was shown; a class
## found after that comes last.
func _stand_in_order() -> void:
	for card: RosterCard in recruit_cards:
		if not _found_order.has(card.class_id):
			_found_order.append(card.class_id)
	recruit_cards.sort_custom(
		func(a: RosterCard, b: RosterCard) -> bool:
			return _found_order.find(a.class_id) < _found_order.find(b.class_id)
	)
	for i: int in recruit_cards.size():
		_waiting.move_child(recruit_cards[i], i)
	# With Found gone and someone at camp, a class found later comes under them.
	_found_above = _found_above and (bench_cards.is_empty() or not recruit_cards.is_empty())
	var camp: Array[Control] = [
		_spaces[0], bench_heading.get_parent() as Control, _bench, trip_panel, empty_line
	]
	var found: Array[Control] = [_waiting_space, _waiting_line, _waiting]
	var parts: Array[Control] = found + camp if _found_above else camp + found
	parts.append(hidden_line)
	for part: Control in parts:
		move_child(part, -1)


func _hero_card(hero: Hero, at_camp: bool, width: float, group: Control) -> RosterCard:
	var card: RosterCard = RosterCard.for_hero(hero, at_camp, width)
	card.looks = _world.looks if _world != null else null
	card.swap_button.pressed.connect(_on_swap.bind(card))
	if at_camp:
		card.trip_button.pressed.connect(_on_trip.bind(card))
	card.picture.pressed.connect(_open_window.bind(hero.id))
	card.pressed.connect(_on_card_pressed.bind(card))
	group.add_child(card)
	return card


func _tip_cards() -> void:
	if _tip == null:
		return
	for card: RosterCard in field_cards + bench_cards:
		# The button stops the mouse, so over it the card's own tip does not answer: the button gives
		# the card's words itself while it has none of its own.
		var swapped: RosterCard = card
		_tip.attach(card.swap_button, func() -> String: return _swap_tip(swapped))
		var id: int = card.hero_id
		_tip.attach(card, func() -> String: return _hero_tip(id))
	for card: RosterCard in bench_cards:
		var shown: RosterCard = card
		_tip.attach(card.trip_button, func() -> String: return shown.trip_tip)
	for card: RosterCard in recruit_cards:
		var class_id: StringName = card.class_id
		_tip.attach(card.recruit_button, func() -> String: return _recruit_tip(class_id))
		_tip.attach(card, func() -> String: return _waiting_tip(class_id))


func _hero_tip(hero_id: int) -> String:
	var hero: Hero = _simulation.party.hero(hero_id)
	return RosterCard.tip_text(hero) if hero != null else ""


## Why [param card]'s swap button is off, or the card's own tip while it is on.
func _swap_tip(card: RosterCard) -> String:
	return card.swap_tip if not card.swap_tip.is_empty() else _hero_tip(card.hero_id)


func _recruit_tip(class_id: StringName) -> String:
	var def: HeroClassDef = Content.hero_class(class_id)
	if def == null:
		return ""
	var short: String = RosterCard.short_text(def, _simulation.roster.lacks(class_id))
	if not short.is_empty():
		return "Recruit the %s. %s." % [def.display_name, short]
	return "Recruit the %s to join the colony at Camp." % def.display_name


## A waiting class's card's tooltip: the artifact found and the level the hero would arrive at,
## [code]Tinker's Wrench found: the Tinker arrives at level 59.[/code]
func _waiting_tip(class_id: StringName) -> String:
	var def: HeroClassDef = Content.hero_class(class_id)
	if def == null:
		return ""
	return (
		"%s found: the %s arrives at level %d."
		% [def.artifact_name, def.display_name, _simulation.roster.recruit_level()]
	)


## Words every card and the choosing line, when what they are made from changed.
func _word() -> void:
	var party: Party = _simulation.party
	var roster: Roster = _simulation.roster
	_worded_from.begin()
	for card: RosterCard in field_cards:
		_see_hero(party.hero(card.hero_id))
	for card: RosterCard in bench_cards:
		_see_hero(party.hero(card.hero_id))
		_see_trip(card.hero_id)
	_worded_from.see(_chosen)
	_worded_from.see(_sending)
	if not recruit_cards.is_empty():
		_worded_from.see(roster.recruit_level())
	for card: RosterCard in recruit_cards:
		var lacking: Vector2i = roster.lacks(card.class_id)
		_worded_from.see(roster.can_recruit(card.class_id))
		_worded_from.see(lacking.y)
	if not _worded_from.changed():
		return
	var lit: RosterCard = _card_of(_chosen)
	if lit != null and not (_is_free(lit) and _why_no_swap(lit).is_empty()):
		_chosen = -1
		lit = null
	for card: RosterCard in field_cards + bench_cards:
		_show_hero(card, lit)
	for card: RosterCard in recruit_cards:
		card.show_recruit(
			roster.lacks(card.class_id), roster.can_recruit(card.class_id), roster.recruit_level()
		)
	WindowText.set_text(empty_line, EMPTY_RECRUIT if recruitable(_simulation) > 0 else EMPTY_WORDS)
	_show_choosing(lit)


## Says whom to choose for [param lit], the card a swap starts from (null for none), after the
## heading of the group to choose from.
func _show_choosing(lit: RosterCard) -> void:
	WindowText.set_text(choosing_line, _choosing_text())
	choosing_line.visible = lit != null
	if lit == null:
		return
	var heading: Label = going_heading if lit.benched else bench_heading
	var line: Node = heading.get_parent()
	if choosing_line.get_parent() != line:
		choosing_line.reparent(line, false)
	line.move_child(choosing_line, heading.get_index() + 1)


func _see_hero(hero: Hero) -> void:
	_worded_from.see(hero.level if hero != null else 0)
	_worded_from.see(hero.talents_changed if hero != null else 0)
	_worded_from.see(HeroWindow.unspent(hero) if hero != null else 0)
	_worded_from.see(_simulation.roster.swap_waits(hero.id) if hero != null else false)


## What a bench card's trip words and its button's tip are made from: its state, the minutes left
## and what it would bring if called home while out (each changes at most once a real minute or
## two), and once back the haul, the find, its worth, the tale and, with a find, the material
## salvage would give now.
func _see_trip(hero_id: int) -> void:
	var gathering: Gathering = _simulation.gathering
	var state: Gathering.State = gathering.state_of(hero_id)
	_worded_from.see(state)
	if state == Gathering.State.OUT:
		_worded_from.see(UiFormat.minutes_up(TripPanel.seconds_left(_simulation, hero_id)))
		_worded_from.see(gathering.called_haul(hero_id))
	elif state == Gathering.State.BACK:
		_worded_from.see(gathering.haul_of(hero_id))
		_worded_from.see(gathering.find_of(hero_id))
		_worded_from.see(gathering.find_amount_of(hero_id))
		_worded_from.see(gathering.tale_of(hero_id))
		# Salvage gives the material of the first workshop built when it is collected.
		if gathering.find_of(hero_id) != &"":
			_worded_from.see(TripRules.salvaged(_simulation.works))


## Words [param card] and its swap button, with [param lit] the card a swap starts from (null
## for none).
func _show_hero(card: RosterCard, lit: RosterCard) -> void:
	var hero: Hero = _simulation.party.hero(card.hero_id)
	if hero != null:
		card.show_hero(hero, _swaps_with(hero.id))
	if card.benched:
		_show_trip(card)
	card.lit = card == lit or card.hero_id == _sending
	var resting: String = RosterCard.SWAP_IN if card.benched else RosterCard.SWAP_OUT
	if lit == null:
		card.show_swap(resting, _why_no_swap(card))
	elif card == lit:
		card.show_swap(RosterCard.CANCEL)
	elif card.benched != lit.benched:
		card.show_swap(RosterCard.CHOOSE)
	else:
		card.show_swap(resting, CHOOSING_FIRST)


## The class of the hero that hero [param hero_id] waits to swap with, by name; "" for no swap.
func _swaps_with(hero_id: int) -> String:
	for asked: Vector2i in _simulation.roster.waiting():
		if asked.x == hero_id or asked.y == hero_id:
			var other: Hero = _simulation.party.hero(asked.y if asked.x == hero_id else asked.x)
			return other.def().display_name
	return ""


## Words bench [param card] for its hero's trip, and its button: [constant RosterCard.CANCEL]
## while the panel is open for it, off while a swap is chosen.
func _show_trip(card: RosterCard) -> void:
	var id: int = card.hero_id
	var gathering: Gathering = _simulation.gathering
	var state: Gathering.State = gathering.state_of(id)
	var area: StringName = gathering.area_of(id)
	match state:
		Gathering.State.OUT:
			var seconds: float = TripPanel.seconds_left(_simulation, id)
			var left: String = UiFormat.duration(seconds, true)
			var resource: StringName = Content.area(area).resource
			var called: int = gathering.called_haul(id)
			var haul: String = TripPanel.haul_text(_simulation, id, called)
			card.show_trip(
				state,
				(
					"Gathering %s in %s, back in %s"
					% [ResourceIcon.plural(resource), ResourceIcon.in_sentence(area), left]
				),
				"Comes home now with %s" % (haul if called > 0 else "nothing")
			)
		Gathering.State.BACK:
			card.show_trip(
				state, TripTale.back_text(_simulation, id), TripTale.collect_tip(_simulation, id)
			)
		_:
			card.show_trip(state, "", "")
			if id == _sending:
				card.trip_button.text = RosterCard.CANCEL
			card.trip_button.disabled = _chosen >= 0


## True while [param card]'s hero could take part in a swap.
func _is_free(card: RosterCard) -> bool:
	return _at_rest(card.hero_id)


## True while hero [param hero_id] has no trip and waits for no swap.
func _at_rest(hero_id: int) -> bool:
	return (
		_simulation.gathering.state_of(hero_id) == Gathering.State.NONE
		and not _simulation.roster.swap_waits(hero_id)
	)


## Why no hero of the other group could be swapped with [param card]'s; "" while one could.
func _why_no_swap(card: RosterCard) -> String:
	var others: Array[RosterCard] = field_cards if card.benched else bench_cards
	if others.any(_is_free):
		return ""
	if card.benched:
		return FIELD_WAITS
	if others.is_empty():
		return BENCH_EMPTY
	for other: RosterCard in others:
		if _simulation.gathering.state_of(other.hero_id) == Gathering.State.BACK:
			return BENCH_BACK
	return BENCH_BUSY


func _choosing_text() -> String:
	var lit: RosterCard = _card_of(_chosen)
	if lit == null:
		return ""
	var named: String = Content.hero_class(lit.class_id).display_name
	if lit.benched:
		return "Choose who the %s replaces" % named
	return "Choose who replaces the %s" % named


func _card_of(hero_id: int) -> RosterCard:
	if hero_id < 0:
		return null
	for card: RosterCard in field_cards:
		if card.hero_id == hero_id:
			return card
	for card: RosterCard in bench_cards:
		if card.hero_id == hero_id:
			return card
	return null


# --- Clicks --------------------------------------------------------------------


## A Swap: lights [param card], drops the choice, or asks for the swap.
func _on_swap(card: RosterCard) -> void:
	var lit: RosterCard = _card_of(_chosen)
	if lit == null:
		_close_panel()
		_light(card.hero_id)
		return
	if card == lit or card.benched == lit.benched:
		_light(-1)
		return
	var coming: RosterCard = card if card.benched else lit
	var leaving: RosterCard = lit if card.benched else card
	_simulation.roster.swap(coming.hero_id, leaving.hero_id)
	_light(-1)


## A click on [param card] itself drops a choice made in its own group.
func _on_card_pressed(card: RosterCard) -> void:
	var lit: RosterCard = _card_of(_chosen)
	if lit != null and lit.benched == card.benched:
		_light(-1)


func _light(hero_id: int) -> void:
	_chosen = hero_id
	_word()
	if _chosen >= 0:
		_show_instruction.call_deferred()


## A trip button: opens or closes the panel for a hero with no trip, calls one out home, or
## collects what one back brought.
func _on_trip(card: RosterCard) -> void:
	var id: int = card.hero_id
	var gathering: Gathering = _simulation.gathering
	match gathering.state_of(id):
		Gathering.State.OUT:
			if _first_ask(id):
				gathering.call_home(id)
		Gathering.State.BACK:
			if _first_ask(id):
				if trips != null:
					trips.note(id)
				gathering.collect(id)
		_:
			if _chosen >= 0:
				return
			if _sending == id:
				_close_panel()
			else:
				_sending = id
				trip_panel.show_for(_simulation.party.hero(id), _simulation)
				_show_going(false)
				_show_panel.call_deferred()
			_word()


func _on_sent(hero_id: int, area_id: StringName, trip_id: StringName) -> void:
	if _first_ask(hero_id):
		_simulation.gathering.send(hero_id, area_id, trip_id)
	_close_panel()
	_word()


## True, and remembered, unless hero [param hero_id]'s button already asked this tick.
func _first_ask(hero_id: int) -> bool:
	if _asked_at.get(hero_id, -1) == _simulation.tick:
		return false
	_asked_at[hero_id] = _simulation.tick
	return true


func _close_panel() -> void:
	_sending = -1
	if trip_panel != null:
		trip_panel.visible = false
	_show_going(true)


func _show_going(shown: bool) -> void:
	for part: Control in _going_parts:
		part.visible = shown


## Scrolls the tab so the open panel shows, once it is laid out.
func _show_panel() -> void:
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll != null and trip_panel.visible:
		scroll.ensure_control_visible(trip_panel)


## Scrolls the tab so the heading row that says whom to choose shows, once it is laid out; not at
## all while it is in view.
func _show_instruction() -> void:
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll != null and choosing_line.visible:
		scroll.ensure_control_visible(choosing_line.get_parent() as Control)


func _open_window(hero_id: int) -> void:
	if hero_windows != null:
		hero_windows.open_hero(hero_id)


func _recruit(class_id: StringName) -> void:
	if _simulation.roster.can_recruit(class_id):
		_simulation.roster.recruit(class_id)


# --- Moments -------------------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.ARTIFACT_FOUND, SimEvent.Kind.HERO_RECRUITED, SimEvent.Kind.HERO_FIELDED:
			pass
		SimEvent.Kind.TRIP_FIND:
			# A find given as it is collected lights its hero's card, as a buy lights its row.
			if moment != null and (_world == null or _world.may_animate(event)):
				_burst(_card_of(event.source_id), event)
			return
		_:
			return
	_follow_colony()
	_word()
	if moment == null or (_world != null and not _world.may_animate(event)):
		return  # a stale change: the cards simply show the truth
	var ids: Array[StringName] = Content.hero_class_ids()
	match event.kind:
		SimEvent.Kind.ARTIFACT_FOUND:
			if event.target_id < 0 or event.target_id >= ids.size():
				return
			var def: HeroClassDef = Content.hero_class(ids[event.target_id])
			moment.announce_picture(
				RosterCard.artifact_of(def),
				"Found a %s" % def.artifact_name,
				"A %s waits at Camp" % def.display_name,
				event
			)
		SimEvent.Kind.HERO_RECRUITED:
			var hero: Hero = _simulation.party.hero(event.source_id)
			if hero == null:
				return
			_burst(_card_of(hero.id), event)
			moment.announce_picture(
				RosterCard.portrait(hero.def()),
				"The %s joins the colony" % hero.def().display_name,
				"",
				event
			)
		SimEvent.Kind.HERO_FIELDED:
			_burst(_card_of(event.source_id), event)
			_burst(_card_of(event.target_id), event)


func _burst(card: RosterCard, event: SimEvent) -> void:
	if card != null and card.is_visible_in_tree():
		moment.burst(card, event)


# --- Room ----------------------------------------------------------------------


## Scrolls the tab no further than it takes to show the cards of the classes that can be paid for
## whole, the first of them where the page is too short for all; not at all while there is none.
func _lead_to_payable() -> void:
	var page: ScrollContainer = get_parent() as ScrollContainer
	if page == null or not is_visible_in_tree():
		return
	var payable: Array[RosterCard] = recruit_cards.filter(
		func(card: RosterCard) -> bool: return _simulation.roster.can_recruit(card.class_id)
	)
	if payable.is_empty():
		return
	var top: float = _waiting.position.y + payable[0].position.y
	var foot: float = _waiting.position.y + payable[-1].get_rect().end.y
	var place: float = maxf(page.scroll_vertical, foot - page.size.y)
	page.scroll_vertical = ceili(minf(place, top))


## Closes the gaps up and down where that alone keeps the tab from scrolling: in the small room
## with heroes out, whose lines fold. Measures only when the page's height or the tab's own is new.
func _fit_gaps() -> void:
	var page: ScrollContainer = get_parent() as ScrollContainer
	if page == null:
		return
	var room: float = page.size.y
	if _gaps_for == Vector2(room, get_combined_minimum_size().y):
		return
	_set_gaps(false)
	if get_combined_minimum_size().y > room:
		_set_gaps(true)
		if get_combined_minimum_size().y > room:
			_set_gaps(false)
	_gaps_for = Vector2(room, get_combined_minimum_size().y)


func _set_gaps(close: bool) -> void:
	add_theme_constant_override(&"separation", PART_GAP_CLOSE if close else PART_GAP)
	for grid: GridContainer in [_going, _bench]:
		grid.add_theme_constant_override(&"v_separation", CARD_GAP_CLOSE if close else CARD_GAP)
	for space: Control in _spaces:
		space.custom_minimum_size.y = SECTION_GAP_CLOSE if close else SECTION_GAP


# --- Building ------------------------------------------------------------------


## A heading, bold [code]soft[/code], and the [code]edge[/code] hairline after it to the tab's
## right, [param gap] pixels under what is above.
func _heading(heading_name: String, text: String, gap: int) -> Label:
	if gap > 0:
		var space := Control.new()
		space.mouse_filter = Control.MOUSE_FILTER_IGNORE
		space.custom_minimum_size.y = gap
		add_child(space)
		_spaces.append(space)
	var line := HBoxContainer.new()
	line.name = "%sLine" % heading_name
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", HEADING_GAP)
	add_child(line)
	var made: Label = WindowText.label(heading_name, text, UiColours.SOFT, true)
	line.add_child(made)
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = UiColours.colour(UiColours.EDGE)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(rule)
	return made


func _grid(grid_name: String) -> GridContainer:
	var made := GridContainer.new()
	made.name = grid_name
	made.columns = COLUMNS
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"h_separation", CARD_GAP)
	made.add_theme_constant_override(&"v_separation", CARD_GAP)
	add_child(made)
	return made
