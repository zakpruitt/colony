class_name HeroLooksWords
extends RefCounted
## What a hero window's Looks page ([HeroLooksPage]) says, and the colours it says it in: each
## kind's heading, a cosmetic's state on its row and its tooltip, what is tried on, and under it
## what a click on that row does. It reads the simulation and builds no node.

## What a row says at its right: its price, owned, worn, asking to be clicked again to buy, or
## how much gold is missing.
enum State { PRICE, OWNED, WORN, ARMED, NEEDS }

## The heading of each kind, in [enum CosmeticDef.Kind] order.
const HEADINGS: Array[String] = ["Colourways", "Effects", "Hats", "Skins", "Abilities"]
const OWNED_WORDS: String = "Owned"
const WORN_WORDS: String = "Worn"
const ARMED_WORDS: String = "Buy for %s?"
const NEEDS_WORDS: String = "Needs %s more gold"
const TRYING_WORDS: String = "Trying on: %s"
## What a click on the row pointed at does, and what the page says with no row pointed at.
const POINT_WORDS: String = "Point at a look to try it on"
const WEAR_WORDS: String = "Click to wear it"
const TAKE_OFF_WORDS: String = "Click to take it off"
const BUY_WORDS: String = "Click to buy it for %s gold"
const SURE_WORDS: String = "Click again to buy and wear it"
## An ability skin's row: the skin's name, then its ability's.
const SKIN_NAME: String = "%s: %s"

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
	if id == armed and wardrobe.can_buy(id):
		return State.ARMED
	if id == told and not wardrobe.can_buy(id):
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
			return NEEDS_WORDS % UiFormat.group_thousands(_simulation.wardrobe.short_by(id))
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
	return UiColours.GOLD if _simulation.wardrobe.can_buy(id) else UiColours.FAINT


## The tooltip of [param id]'s row as it stands now: what it looks like, then what a click does.
func tip_of(id: StringName) -> String:
	var def: CosmeticDef = Content.cosmetic(id)
	var does: String = ""
	if _simulation.wardrobe.owns(id):
		does = "Click to take it off." if is_worn(id) else "Click to wear it."
	elif _simulation.wardrobe.can_buy(id):
		does = (
			"Click to buy it for %s gold and wear it, then click again to be sure."
			% UiFormat.group_thousands(def.price)
		)
	else:
		var short: int = _simulation.wardrobe.short_by(id)
		does = "%s to buy it." % (NEEDS_WORDS % UiFormat.group_thousands(short))
	return "%s\n%s" % [def.description, does]


## What a click on cosmetic [param id]'s row does, said under the figure as it is tried on
## ([param armed] the row waiting for a second click); with [param id] &"", to point at a row.
func hint_of(id: StringName, armed: StringName) -> String:
	if id.is_empty():
		return POINT_WORDS
	var wardrobe: Wardrobe = _simulation.wardrobe
	if wardrobe.owns(id):
		return TAKE_OFF_WORDS if is_worn(id) else WEAR_WORDS
	if not wardrobe.can_buy(id):
		return NEEDS_WORDS % UiFormat.group_thousands(wardrobe.short_by(id))
	if id == armed:
		return SURE_WORDS
	return BUY_WORDS % UiFormat.group_thousands(Content.cosmetic(id).price)


## The colour of [method hint_of]'s words: gold while a buy waits for its second click, the
## quietest for the hint to point, soft for the rest.
func hint_colour(id: StringName, armed: StringName) -> StringName:
	if id.is_empty():
		return UiColours.FAINT
	if id == armed and _simulation.wardrobe.can_buy(id):
		return UiColours.GOLD
	return UiColours.SOFT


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


## The heading over cosmetics of [param kind].
static func heading(kind: CosmeticDef.Kind) -> String:
	return HEADINGS[kind]


## The name on cosmetic [param id]'s row: its own, and an ability skin's ability's after it.
static func row_name(id: StringName) -> String:
	var def: CosmeticDef = Content.cosmetic(id)
	var ability: AbilityDef = Content.ability(def.ability) if not def.ability.is_empty() else null
	if def.kind != CosmeticDef.Kind.ABILITY_SKIN or ability == null:
		return def.display_name
	return SKIN_NAME % [def.display_name, ability.display_name]


## What the page says under the figure while cosmetic [param id] is tried on (&"": nothing).
static func trying_on(id: StringName) -> String:
	if id.is_empty():
		return ""
	return TRYING_WORDS % Content.cosmetic(id).display_name


func _hero() -> Hero:
	return _simulation.party.hero(_hero_id)
