class_name RosterRow
extends Control
## One role's row on the Heroes tab ([RosterTab]), as tall as a card ([constant RosterCard.TALL])
## whatever stands in it: the hero going down in the role's spot, under the role's name; beside it
## the others of the role, each a hero at camp or a class found and not yet recruited; and after
## the last, one line for those not found, which says how many they are and nothing of who. A role
## the game has one hero of has nothing beside.
##
## Those beside stand in the order the game lists its classes ([method Content.hero_class_ids]) as
## the tab comes into view ([method stand_as_listed]). While it shows each keeps its place: the two
## of a swap trade theirs, and a class found takes the next free one. The places are as wide in
## every row, the widest that hold all there are of any role, in play or in the colony already, two
## at the least and [constant PLACES] at the most ([method place_wide]).
##
## The row makes its cards ([method follow]) and words them ([method refresh]). What pressing them
## does is the tab's, told of each as it is made ([signal card_made]).

signal card_made(card: RosterCard)

## The most heroes a row has room for beside the one going down.
const PLACES: int = 3
## UI pixels: the width of the card of the one going down, the gap after it, and the gap between
## two beside it.
const GOING_WIDE: float = 134.0
const GAP: float = 8.0
const CARD_GAP: float = 4.0
## What a role's name says pointed at.
const JOBS: Dictionary[HeroClassDef.Role, String] = {
	HeroClassDef.Role.TANK: "The tank: every monster goes for it while it stands.",
	HeroClassDef.Role.DAMAGE: "Deals the most damage by far.",
	HeroClassDef.Role.SUPPORT: "Makes the whole party faster and stronger.",
	HeroClassDef.Role.HEALER: "Mends whoever is hurt.",
}
## The line for one not found, and for more.
const ONE_HIDDEN: String = "One more is out there. Its artifact lies in a cache down a side path."
const MORE_HIDDEN: String = "%d more are out there. Their artifacts lie in caches down side paths."
## The tip of a hero's Gather while each of [constant Gathering.PACKS] packs is taken: by who is
## out, or with one of them back, whose pack is free once its haul is collected.
const PACKS_TAKEN: String = "Three are out already."
const PACK_WAITS: String = "Collect from one who is back first."

var role: HeroClassDef.Role
var role_label: Label
## The card of the hero going down; null for a party with nobody in the role's spot.
var going: RosterCard
## The cards beside it, in their places from the left.
var beside: Array[RosterCard] = []
var hidden_label: Label

var _simulation: Simulation
var _looks: HeroLooks
## The width of a place beside the one going down.
var _wide: float = 0.0
## Who the cards were last made for, and what their words were made from.
var _made_for: Array = []
var _worded_from := ShownValues.new()


## Call once: the row is [param for_role]'s in [param simulation]'s colony, [param wide] UI pixels
## across, its heroes drawn in what they wear by [param looks] (null: their classes' own).
func setup(
	simulation: Simulation, looks: HeroLooks, for_role: HeroClassDef.Role, wide: float
) -> void:
	_simulation = simulation
	_looks = looks
	role = for_role
	name = "Row%s" % HeroWindow.ROLE_WORDS[role]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(wide, RosterCard.TALL)
	size = custom_minimum_size
	hidden_label = WindowText.label("Hidden", "", UiColours.SOFT)
	add_child(hidden_label)
	role_label = WindowText.label("Role", HeroWindow.ROLE_WORDS[role], UiColours.SOFT, true)
	role_label.mouse_filter = Control.MOUSE_FILTER_PASS
	role_label.position.x = RosterCard.PAD + RosterCard.BOX.x + RosterCard.GAP
	add_child(role_label)


## Makes the row's cards again if who stands in it, or how wide its places are, changed; true if
## it did.
func follow() -> bool:
	var party: Party = _simulation.party
	_wide = place_wide(size.x, party)
	var down: Hero = party.heroes[role] if role < party.heroes.size() else null
	var at_camp: Array[StringName] = []
	var found: Array[StringName] = []
	var unfound: int = 0
	for class_id: StringName in Content.hero_class_ids():
		if Content.hero_class(class_id).role != role:
			continue
		if _benched(class_id) != null:
			at_camp.append(class_id)
		elif _simulation.roster.is_waiting(class_id):
			found.append(class_id)
		elif _simulation.roster.is_hidden(class_id):
			unfound += 1
	var now: Array = [down.id if down != null else -1, at_camp, found, unfound, _wide]
	if now == _made_for:
		return false
	_made_for = now
	var places: Array[StringName] = _kept(_beside_now(), at_camp + found)
	for card: RosterCard in [going] + beside:
		if card != null:
			remove_child(card)
			card.queue_free()
	going = _add(RosterCard.for_hero(down, false, GOING_WIDE)) if down != null else null
	beside.clear()
	for class_id: StringName in places:
		var hero: Hero = _benched(class_id)
		var made: RosterCard
		if hero != null:
			made = RosterCard.for_hero(hero, true, _wide)
		else:
			made = RosterCard.for_recruit(class_id, _wide)
		beside.append(_add(made))
	_place(unfound)
	_worded_from = ShownValues.new()
	return true


## Stands those beside in the order the game lists its classes.
func stand_as_listed() -> void:
	var listed: Array[StringName] = Content.hero_class_ids()
	beside.sort_custom(
		func(a: RosterCard, b: RosterCard) -> bool:
			return listed.find(a.class_id) < listed.find(b.class_id)
	)
	for i: int in beside.size():
		beside[i].position.x = _place_left(i)


## Brings the cards' words and buttons up to date with the simulation, wording only on a change;
## [param sending] is the hero the trip panel is open for, or -1. Called every frame the tab shows.
func refresh(sending: int) -> void:
	_word(sending)
	for card: RosterCard in beside:
		if card.hero_id < 0:
			card.show_gold(_simulation.roster.lacks(card.class_id))
			continue
		var gathering: Gathering = _simulation.gathering
		var out: bool = gathering.state_of(card.hero_id) == Gathering.State.OUT
		card.show_progress(CampProgress.trip(gathering, card.hero_id) if out else CampProgress.NONE)


## The width of a place beside the one going down, in a row [param wide] UI pixels across: of all
## in play and, given [param party], whoever else its colony has or found.
static func place_wide(wide: float, party: Party = null) -> float:
	var fullest: int = 2
	for of_role: HeroClassDef.Role in HeroClassDef.Role.values():
		var others: int = -1
		for class_id: StringName in Content.hero_class_ids():
			var def: HeroClassDef = Content.hero_class(class_id)
			if def.role == of_role and (def.in_play() or _is_in(party, class_id)):
				others += 1
		fullest = clampi(others, fullest, PLACES)
	return floorf((wide - GOING_WIDE - GAP - (fullest - 1) * CARD_GAP) / fullest)


## True when [param party]'s colony has a hero of [param class_id], or its artifact.
static func _is_in(party: Party, class_id: StringName) -> bool:
	return party != null and (party.has_class(class_id) or party.artifacts.has(class_id))


func _place_left(place: int) -> float:
	return GOING_WIDE + GAP + place * (_wide + CARD_GAP)


## The hero at camp of class [param class_id], or null.
func _benched(class_id: StringName) -> Hero:
	for hero: Hero in _simulation.party.bench:
		if hero.class_id == class_id:
			return hero
	return null


func _beside_now() -> Array[StringName]:
	var ids: Array[StringName] = []
	for card: RosterCard in beside:
		ids.append(card.class_id)
	return ids


## [param now], the classes beside with those at camp first, in their places: each that [param was]
## there where it stood, a hero back from the four where the one gone down stood, and a class
## found after the last.
static func _kept(was: Array[StringName], now: Array[StringName]) -> Array[StringName]:
	var kept: Array[StringName] = was.duplicate()
	for class_id: StringName in now:
		if kept.has(class_id):
			continue
		var free: int = kept.find_custom(func(id: StringName) -> bool: return not now.has(id))
		if free < 0:
			kept.append(class_id)
		else:
			kept[free] = class_id
	return kept.filter(func(id: StringName) -> bool: return now.has(id))


## [param card] in the row, under the role's name, and its maker told of it.
func _add(card: RosterCard) -> RosterCard:
	card.looks = _looks
	add_child(card)
	move_child(card, 0)
	card_made.emit(card)
	return card


## Places the cards beside, and after them the line for the [param unfound].
func _place(unfound: int) -> void:
	for i: int in beside.size():
		beside[i].position.x = _place_left(i)
	hidden_label.visible = unfound > 0
	if unfound == 0:
		return
	var left: float = _place_left(beside.size()) + RosterCard.PAD
	var told: String = ONE_HIDDEN if unfound == 1 else MORE_HIDDEN % unfound
	WindowText.set_text(hidden_label, "\n".join(WindowText.wrap(told, size.x - left)))
	hidden_label.position = Vector2(left, RosterCard.NAME_TOP)


func _word(sending: int) -> void:
	var roster: Roster = _simulation.roster
	_worded_from.begin()
	_worded_from.see(sending)
	_worded_from.see(_why_not())
	if going != null:
		_see_hero(going.hero_id)
	for card: RosterCard in beside:
		if card.hero_id >= 0:
			_see_hero(card.hero_id)
			_see_trip(card.hero_id)
		else:
			_worded_from.see(roster.can_recruit(card.class_id))
			_worded_from.see(roster.lacks(card.class_id).y)
			_worded_from.see(roster.recruit_level())
	if not _worded_from.changed():
		return
	if going != null:
		going.show_hero(_simulation.party.hero(going.hero_id))
	for card: RosterCard in beside:
		if card.hero_id >= 0:
			card.lit = card.hero_id == sending
			_show_at_camp(card)
		else:
			card.show_recruit(
				roster.lacks(card.class_id),
				roster.can_recruit(card.class_id),
				roster.recruit_level()
			)


## What a hero's words and buttons are made from but for its trip.
func _see_hero(hero_id: int) -> void:
	var hero: Hero = _simulation.party.hero(hero_id)
	_worded_from.see(hero.level)
	_worded_from.see(hero.talents_changed)
	_worded_from.see(HeroWindow.unspent(hero))
	_worded_from.see(_simulation.roster.swap_waits(hero_id))


## What a trip's words and its button's tip are made from: its state, the minutes left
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


## Words the card of a hero at camp: its level or that it is asked down, or its trip, and what can
## be pressed.
func _show_at_camp(card: RosterCard) -> void:
	var id: int = card.hero_id
	var gathering: Gathering = _simulation.gathering
	var state: Gathering.State = gathering.state_of(id)
	var roster: Roster = _simulation.roster
	card.show_hero(_simulation.party.hero(id), roster.can_swap(id), roster.swap_waits(id))
	match state:
		Gathering.State.OUT:
			var left: String = UiFormat.duration(TripPanel.seconds_left(_simulation, id), true)
			var where: String = ResourceIcon.in_sentence(gathering.area_of(id))
			var called: int = gathering.called_haul(id)
			var haul: String = (
				TripPanel.haul_text(_simulation, id, called) if called > 0 else "nothing"
			)
			card.show_trip(
				state, "In %s, back in %s" % [where, left], "Comes home now with %s" % haul
			)
		Gathering.State.BACK:
			card.show_trip(
				state, TripTale.back_text(_simulation, id), TripTale.collect_tip(_simulation, id)
			)
		_:
			var why_not: String = _why_not()
			card.show_trip(state, "", why_not, not why_not.is_empty())


## Why a hero with no trip cannot be sent on one; "" while it can.
func _why_not() -> String:
	var gathering: Gathering = _simulation.gathering
	if gathering.packs_out() < Gathering.PACKS:
		return ""
	return PACK_WAITS if gathering.waiting() > 0 else PACKS_TAKEN
