class_name HeroLooksWords
extends RefCounted
## What a hero window's Looks page ([HeroLooksPage]) says, and the colours it says it in: each
## kind's heading, a cosmetic's state on its row and its tooltip, and what is tried on. It reads
## the simulation and builds no node.

## What a row says at its right: its price, owned, worn, asking to be clicked again to buy, or
## how much gold is missing.
enum State { PRICE, OWNED, WORN, ARMED, NEEDS }

## The heading of each kind, in [enum CosmeticDef.Kind] order.
const HEADINGS: Array[String] = ["Colourways", "Effects", "Hats", "Skins", "Ability skins"]
const OWNED_WORDS: String = "Owned"
const WORN_WORDS: String = "Worn"
const ARMED_WORDS: String = "Buy for %s?"
const NEEDS_WORDS: String = "Needs %s more gold"
const TRYING_WORDS: String = "Trying on: %s"

var _simulation: Simulation
var _hero_id: int


## The words of hero [param hero_id]'s page.
func _init(simulation: Simulation, hero_id: int) -> void:
	_simulation = simulation
	_hero_id = hero_id


## The state of cosmetic [param id]'s row: [param armed] is the row waiting for a second click
## and [param told] the one saying what is missing (&"" for none).
func state_of(id: StringName, armed: StringName, told: StringName) -> State:
	var wardrobe: Wardrobe = _simulation.wardrobe
	if wardrobe.owns(id):
		return State.WORN if is_worn(id) else State.OWNED
	if id == armed and can_pay(id):
		return State.ARMED
	if id == told and not can_pay(id):
		return State.NEEDS
	return State.PRICE


## What the row of [param id] says in [param state].
func words_of(id: StringName, state: State) -> String:
	match state:
		State.OWNED:
			return OWNED_WORDS
		State.WORN:
			return WORN_WORDS
		State.ARMED:
			return ARMED_WORDS % UiFormat.group_thousands(Content.cosmetic(id).price)
		State.NEEDS:
			return NEEDS_WORDS % UiFormat.group_thousands(short_by(id))
	return UiFormat.group_thousands(Content.cosmetic(id).price)


## The colour the row of [param id] says it in: gold for what can be taken now, dim for a price
## out of reach, soft for owned and for what is missing, bone for what is worn.
func colour_of(id: StringName, state: State) -> StringName:
	match state:
		State.OWNED, State.NEEDS:
			return UiColours.SOFT
		State.WORN:
			return UiColours.BONE
		State.ARMED:
			return UiColours.GOLD
	return UiColours.GOLD if can_pay(id) else UiColours.FAINT


## The tooltip of [param id]'s row as it stands now: what it looks like, then what a click does.
func tip_of(id: StringName) -> String:
	var def: CosmeticDef = Content.cosmetic(id)
	var does: String = ""
	if _simulation.wardrobe.owns(id):
		does = "Click to take it off." if is_worn(id) else "Click to wear it."
	elif can_pay(id):
		does = (
			"Click to buy it for %s gold and wear it, then click again to be sure."
			% UiFormat.group_thousands(def.price)
		)
	else:
		does = "%s to buy it." % (NEEDS_WORDS % UiFormat.group_thousands(short_by(id)))
	return "%s\n%s" % [def.description, does]


## True when the hero's class wears cosmetic [param id] now.
func is_worn(id: StringName) -> bool:
	var hero: Hero = _hero()
	var def: CosmeticDef = Content.cosmetic(id)
	if hero == null or def == null:
		return false
	var wardrobe: Wardrobe = _simulation.wardrobe
	if def.kind == CosmeticDef.Kind.ABILITY_SKIN:
		return wardrobe.worn_on(hero.class_id, def.ability) == id
	return wardrobe.worn(hero.class_id, def.kind) == id


## True when the party holds the price of cosmetic [param id].
func can_pay(id: StringName) -> bool:
	return _simulation.party.gold >= Content.cosmetic(id).price


## The gold the party is short of cosmetic [param id]'s price; 0 when it can pay.
func short_by(id: StringName) -> int:
	return maxi(Content.cosmetic(id).price - _simulation.party.gold, 0)


## The heading over cosmetics of [param kind].
static func heading(kind: CosmeticDef.Kind) -> String:
	return HEADINGS[kind]


## What the page says under the figure while cosmetic [param id] is tried on (&"": nothing).
static func trying_on(id: StringName) -> String:
	if id.is_empty():
		return ""
	return TRYING_WORDS % Content.cosmetic(id).display_name


func _hero() -> Hero:
	return _simulation.party.hero(_hero_id)
