class_name RosterTab
extends VBoxContainer
## The Camp window's Heroes tab: who goes down, who could go instead, and who could join.
##
## Four rows ([RosterRow]), one for each role in the roles' order, that never change place or
## height: the hero going down in the role's spot, under the heading [code]Going down[/code], and
## beside it the others of the role, under [code]At Camp[/code]. Each heading is bold
## [code]soft[/code] with an [code]edge[/code] hairline after it to the end of what it heads
## ([method rule_after]). Once more heroes are at camp than there are packs
## ([constant Gathering.PACKS]), how many are taken stands after [code]At Camp[/code]
## ([member packs_label]). Pointed at, a role's name says its job, a hero's card its level and its
## points, and a waiting class's the artifact found and the level the hero would arrive at. A click
## on a hero's picture opens its window ([method HeroWindows.open_hero]).
##
## A card's [code]Swap[/code] asks for its hero to go down in place of the one of its role
## ([method Roster.swap]); its price recruits it ([method Roster.recruit]).
##
## A hero at camp with no trip is sent gathering from its card's [code]Gather[/code]: the card is
## lit, its button turns to [code]Cancel[/code], and [member trip_panel] opens under its row while
## the other rows step aside. A line's [code]Send[/code] there asks [method Gathering.send] and
## closes it, as [code]Cancel[/code], [kbd]Esc[/kbd] with the Camp in front ([ShopWindow]) and
## leaving the tab do asking nothing. It closes too when its hero is sent or asked down from
## elsewhere ([CampRound]), and as the last pack goes to another: the other heroes' buttons are
## dull until a haul is collected. A hero out is called home ([method Gathering.call_home]) and one
## back collected ([method Gathering.collect]) from the same button; a button pressed twice in one
## tick asks once.
##
## A row's cards are made again the moment who stands in it changes (a find, a recruit, a swap), in
## the frame the event is heard in, open or not; their words are brought up to date every frame the
## tab shows ([method refresh]), and only when what they are made from changed. A find heard fresh
## gets a banner, a recruit a burst of its card and a banner, a swap a burst of both cards, and what
## a trip found, as it is collected, a burst of its hero's card; a stale event, or one heard while
## the world catches up, only changes the cards.
##
## A hero back says so on its card with what it found ([method TripTale.back_text]), and its
## [code]Collect[/code]'s tip is the trip's tale over what collecting gives.

const GOING_WORDS: String = "Going down"
const BENCH_WORDS: String = "At Camp"
const PACKS_WORDS: String = "%d of %d out"
## The least and the most UI pixels between the tab's parts, and those between a heading's words
## and its hairline.
const PART_GAP: int = 3
const PART_GAP_MOST: int = 12
const HEADING_GAP: int = 6

## One for each role, in the roles' order.
var rows: Array[RosterRow] = []
## The rows' cards: of the heroes going down, by role; of those at camp, by hero id; and of the
## classes waiting, by role.
var field_cards: Array[RosterCard] = []
var bench_cards: Array[RosterCard] = []
var recruit_cards: Array[RosterCard] = []
var going_heading: Label
var bench_heading: Label
## How many heroes have a trip of how many can, hidden while everyone at camp can.
var packs_label: Label
## Opens a hero's window from its picture; given by [UiRoot], null without one.
var hero_windows: HeroWindows
## Marks the colony's changes: bursts and banners. Given through [ShopWindow]; null for none.
var moment: UiMoment
## Told of each trip collected from a card, so its hero can be sent there again. Given by the
## Camp; null for none.
var trips: CampRound
## Under a row while a hero of it is being sent: where to and for how long.
var trip_panel: TripPanel

var _simulation: Simulation
var _world: World
var _tip: UiTip
## The hero id the trip panel is open for, or -1.
var _sending: int = -1
## The tick each hero's trip button last asked the simulation on.
var _asked_at: Dictionary[int, int] = {}
## Who is in the colony, as the rows were last told of, and what the packs' line was made from.
var _made_from: ShownValues = ShownValues.new()
var _packs_from: ShownValues = ShownValues.new()


func _init() -> void:
	name = "RosterTab"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", PART_GAP)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		for row: RosterRow in rows:
			row.stand_as_listed()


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
	var headings := HBoxContainer.new()
	headings.name = "Headings"
	headings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	headings.add_theme_constant_override(&"separation", int(RosterRow.GAP))
	add_child(headings)
	going_heading = _heading(headings, "GoingDown", GOING_WORDS)
	(going_heading.get_parent() as Control).custom_minimum_size.x = RosterRow.GOING_WIDE
	bench_heading = _heading(headings, "AtCamp", BENCH_WORDS)
	(bench_heading.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	packs_label = WindowText.label("Packs", "", UiColours.SOFT)
	bench_heading.add_sibling(packs_label)
	for role: HeroClassDef.Role in HeroClassDef.Role.values():
		var row := RosterRow.new()
		row.card_made.connect(_on_card_made)
		row.setup(simulation, world.looks if world != null else null, role, width)
		add_child(row)
		rows.append(row)
	trip_panel = TripPanel.new()
	trip_panel.sent.connect(_on_sent)
	add_child(trip_panel)
	var page: Control = get_parent() as Control
	if page != null:
		page.resized.connect(_spread.bind(page))
	if world != null:
		var kinds: Array[SimEvent.Kind] = [
			SimEvent.Kind.ARTIFACT_FOUND,
			SimEvent.Kind.HERO_RECRUITED,
			SimEvent.Kind.HERO_FIELDED,
			SimEvent.Kind.TRIP_FIND,
		]
		world.listeners.hear(_on_sim_event, kinds)
	refresh()


## Gives the roles' names and the cards their tooltips, and the cards made later too.
func add_tips(tips: UiTip) -> void:
	_tip = tips
	trip_panel.add_tips(tips)
	for row: RosterRow in rows:
		# First: the name stands on a card, whose tip would answer for it.
		tips.attach(row.role_label, RosterRow.JOBS[row.role])
	for card: RosterCard in field_cards + bench_cards + recruit_cards:
		_tip_card(card)


## Brings the rows up to date with the simulation. Called every frame the tab shows; it words only
## what changed.
func refresh() -> void:
	_follow_colony()
	_count_packs()
	if _sending >= 0 and not _can_go(_sending):
		close_panel()
	for row: RosterRow in rows:
		row.refresh(_sending)


## The hairline after heading [param label], or null for a label that is no heading.
func rule_after(label: Label) -> ColorRect:
	return label.get_parent().get_node_or_null(^"Rule") as ColorRect


## Closes the trip panel, asking for nothing, and brings the other rows back.
func close_panel() -> void:
	if _sending < 0:
		return
	_sending = -1
	trip_panel.visible = false
	for row: RosterRow in rows:
		row.visible = true
	refresh()


## How many classes [param simulation]'s party can recruit now.
static func recruitable(simulation: Simulation) -> int:
	var count: int = 0
	for class_id: StringName in simulation.party.artifacts:
		if simulation.roster.can_recruit(class_id):
			count += 1
	return count


# --- Cards ---------------------------------------------------------------------


## Has the rows make their cards again if who is in the colony, or who waits, changed.
func _follow_colony() -> void:
	var party: Party = _simulation.party
	_made_from.begin()
	for hero: Hero in party.heroes:
		_made_from.see(hero.id)
	_made_from.see(-1)
	for hero: Hero in party.bench:
		_made_from.see(hero.id)
	_made_from.see(-1)
	for class_id: StringName in party.artifacts:
		_made_from.see(class_id)
	if not _made_from.changed():
		return
	field_cards.clear()
	bench_cards.clear()
	recruit_cards.clear()
	for row: RosterRow in rows:
		row.follow()
		if row.going != null:
			field_cards.append(row.going)
		for card: RosterCard in row.beside:
			(bench_cards if card.benched else recruit_cards).append(card)
	bench_cards.sort_custom(
		func(a: RosterCard, b: RosterCard) -> bool: return a.hero_id < b.hero_id
	)


## Words how many of the packs are taken; nothing while there is one for each hero at camp.
func _count_packs() -> void:
	var at_camp: int = _simulation.party.bench.size()
	var out: int = _simulation.gathering.packs_out()
	_packs_from.begin()
	_packs_from.see(at_camp)
	_packs_from.see(out)
	if not _packs_from.changed():
		return
	packs_label.visible = at_camp > Gathering.PACKS
	WindowText.set_text(packs_label, PACKS_WORDS % [out, Gathering.PACKS])


func _on_card_made(card: RosterCard) -> void:
	if card.hero_id >= 0:
		card.picture.pressed.connect(_open_window.bind(card.hero_id))
	if card.benched:
		card.swap_button.pressed.connect(_swap.bind(card.hero_id))
		card.trip_button.pressed.connect(_on_trip.bind(card.hero_id))
	if card.recruit_button != null:
		card.recruit_button.pressed.connect(_recruit.bind(card.class_id))
	if _tip != null:
		_tip_card(card)


## Gives [param card] and its buttons their tips. A button stops the mouse, so over it the card's
## own tip does not answer: one with nothing to add gives the card's.
func _tip_card(card: RosterCard) -> void:
	if card.hero_id < 0:
		_tip.attach(card.recruit_button, _recruit_tip.bind(card.class_id))
		_tip.attach(card, _waiting_tip.bind(card.class_id))
		return
	if card.benched:
		_tip.attach(card.trip_button, func() -> String: return card.trip_tip)
		_tip.attach(card.swap_button, _hero_tip.bind(card.hero_id))
	_tip.attach(card, _hero_tip.bind(card.hero_id))


func _hero_tip(hero_id: int) -> String:
	var hero: Hero = _simulation.party.hero(hero_id)
	return RosterCard.tip_text(hero) if hero != null else ""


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


func _card_of(hero_id: int) -> RosterCard:
	for card: RosterCard in field_cards:
		if card.hero_id == hero_id:
			return card
	for card: RosterCard in bench_cards:
		if card.hero_id == hero_id:
			return card
	return null


# --- Clicks --------------------------------------------------------------------


func _swap(hero_id: int) -> void:
	_simulation.roster.swap(hero_id)
	refresh()


## A trip button: opens or closes the panel for a hero with no trip, calls one out home, or
## collects what one back brought.
func _on_trip(hero_id: int) -> void:
	var gathering: Gathering = _simulation.gathering
	match gathering.state_of(hero_id):
		Gathering.State.OUT:
			if _first_ask(hero_id):
				gathering.call_home(hero_id)
		Gathering.State.BACK:
			if _first_ask(hero_id):
				if trips != null:
					trips.note(hero_id)
				gathering.collect(hero_id)
		_:
			if _sending == hero_id:
				close_panel()
			else:
				_open_panel(hero_id)


func _open_panel(hero_id: int) -> void:
	_sending = hero_id
	trip_panel.show_for(_simulation.party.hero(hero_id), _simulation)
	for row: RosterRow in rows:
		row.visible = row.beside.has(_card_of(hero_id))
	refresh()
	_show_panel.call_deferred()


## Scrolls the tab so the open panel shows, once it is laid out: the page is short where the Camp
## stands low.
func _show_panel() -> void:
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll != null and trip_panel.visible:
		scroll.ensure_control_visible(trip_panel)


func _on_sent(hero_id: int, area_id: StringName, trip_id: StringName) -> void:
	if _first_ask(hero_id):
		_simulation.gathering.send(hero_id, area_id, trip_id)
	close_panel()


## True, and remembered, unless hero [param hero_id]'s button already asked this tick.
func _first_ask(hero_id: int) -> bool:
	if _asked_at.get(hero_id, -1) == _simulation.tick:
		return false
	_asked_at[hero_id] = _simulation.tick
	return true


## True while hero [param hero_id] could be sent gathering: at camp with no trip, not asked down,
## and a pack free.
func _can_go(hero_id: int) -> bool:
	var card: RosterCard = _card_of(hero_id)
	return (
		card != null
		and card.benched
		and _simulation.gathering.state_of(hero_id) == Gathering.State.NONE
		and _simulation.gathering.packs_out() < Gathering.PACKS
		and not _simulation.roster.swap_waits(hero_id)
	)


func _open_window(hero_id: int) -> void:
	if hero_windows != null:
		hero_windows.open_hero(hero_id)


func _recruit(class_id: StringName) -> void:
	if _simulation.roster.can_recruit(class_id):
		_simulation.roster.recruit(class_id)


# --- Moments -------------------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	refresh()
	if moment == null or not _world.may_animate(event):
		return  # a stale change: the cards simply show the truth
	match event.kind:
		SimEvent.Kind.ARTIFACT_FOUND:
			var ids: Array[StringName] = Content.hero_class_ids()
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
			_burst(hero.id, event)
			moment.announce_picture(
				RosterCard.portrait(hero.def()),
				"The %s joins the colony" % hero.def().display_name,
				"",
				event
			)
		SimEvent.Kind.HERO_FIELDED:
			_burst(event.source_id, event)
			_burst(event.target_id, event)
		SimEvent.Kind.TRIP_FIND:
			# A find given as it is collected lights its hero's card, as a buy lights its row.
			_burst(event.source_id, event)


func _burst(hero_id: int, event: SimEvent) -> void:
	var card: RosterCard = _card_of(hero_id)
	if card != null and card.is_visible_in_tree():
		moment.burst(card, event)


# --- Building ------------------------------------------------------------------


## Shares what height [param page] has to spare among the gaps between the rows. It is the room's
## and the window's place's to give, so nothing the colony does moves a row.
func _spread(page: Control) -> void:
	var spare: float = page.size.y - UiText.LINE_HEIGHT - rows.size() * RosterCard.TALL
	var gap: int = clampi(floori(spare / rows.size()), PART_GAP, PART_GAP_MOST)
	add_theme_constant_override(&"separation", gap)


## A heading in [param line], bold [code]soft[/code], and the [code]edge[/code] hairline after it.
func _heading(line: HBoxContainer, heading_name: String, text: String) -> Label:
	var part := HBoxContainer.new()
	part.name = "%sLine" % heading_name
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	part.add_theme_constant_override(&"separation", HEADING_GAP)
	line.add_child(part)
	var made: Label = WindowText.label(heading_name, text, UiColours.SOFT, true)
	part.add_child(made)
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = UiColours.colour(UiColours.EDGE)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	part.add_child(rule)
	return made
