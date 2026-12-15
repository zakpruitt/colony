class_name Wardrobe
extends RefCounted
## The cosmetics the colony owns and what each hero class wears. A field of [Simulation] with its
## own queue, as [Camp] is: a command waits for the next step, which applies it.
##
## A cosmetic is bought once, by the colony, for good. What is worn is kept by class, not by hero,
## so it holds for a hero on the bench and for a class not yet recruited. Nothing here changes what
## a hero can do: no rule of a fight or of the expedition reads it.


## One command waiting for the next step.
class Asked:
	enum Verb { BUY, WEAR, TAKE_OFF }

	var verb: Verb
	var class_id: StringName
	var id: StringName

	func _init(verb_in: Verb, class_in: StringName, id_in: StringName) -> void:
		verb = verb_in
		class_id = class_in
		id = id_in


var _party: Party
## The cosmetics owned, by id.
var _owned: Dictionary[StringName, bool] = {}
## Per class id, its slots worn: a slot ([method CosmeticDef.slot]) to the cosmetic's id. A class
## that wears nothing has no entry.
var _worn: Dictionary[StringName, Dictionary] = {}
var _asked: Array[Asked] = []
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


func _init(party: Party) -> void:
	_party = party
	_none.make_read_only()


## Asks to buy cosmetic [param id] at the next step. It is bought then if the id is known, not
## owned, and the party holds its price; otherwise nothing happens.
func buy(id: StringName) -> void:
	_asked.append(Asked.new(Asked.Verb.BUY, &"", id))


## Asks for class [param class_id] to wear cosmetic [param id] at the next step, in place of
## whatever its slot held. It is worn then if the colony owns it and it [method fits] the class.
func wear(class_id: StringName, id: StringName) -> void:
	_asked.append(Asked.new(Asked.Verb.WEAR, class_id, id))


## Asks for class [param class_id] to take off cosmetic [param id] at the next step: its slot is
## emptied then if it holds that cosmetic.
func take_off(class_id: StringName, id: StringName) -> void:
	_asked.append(Asked.new(Asked.Verb.TAKE_OFF, class_id, id))


## True once the colony has bought cosmetic [param id].
func owns(id: StringName) -> bool:
	return _owned.has(id)


## The cosmetic of [param kind] class [param class_id] wears, or &"" for none. An ability skin is
## asked of [method worn_on].
func worn(class_id: StringName, kind: CosmeticDef.Kind) -> StringName:
	if kind == CosmeticDef.Kind.ABILITY_SKIN:
		return &""
	return _in_slot(class_id, CosmeticDef.SLOTS[kind])


## The skin class [param class_id] wears on ability [param ability_id], or &"" for none.
func worn_on(class_id: StringName, ability_id: StringName) -> StringName:
	return _in_slot(class_id, ability_id)


## True when cosmetic [param id] is known and class [param class_id] may wear it
## ([method CosmeticDef.fits]), owned or not.
func fits(class_id: StringName, id: StringName) -> bool:
	var def: CosmeticDef = Content.cosmetic(id)
	return def != null and def.fits(class_id)


## True when cosmetic [param id] is known, not owned, and the party holds its price: what a buy
## asked now would find at the next step, unless the gold changes first.
func can_buy(id: StringName) -> bool:
	var def: CosmeticDef = Content.cosmetic(id)
	return def != null and not owns(id) and _party.gold >= def.price


## How much more gold the party needs to buy cosmetic [param id]: 0 when it holds the price, or
## when the cosmetic is owned or unknown.
func short_by(id: StringName) -> int:
	var def: CosmeticDef = Content.cosmetic(id)
	if def == null or owns(id):
		return 0
	return maxi(def.price - _party.gold, 0)


## Every cosmetic owned, in [method Content.cosmetic_ids] order.
func owned() -> Array[StringName]:
	var found: Array[StringName] = []
	if _owned.is_empty():
		return found
	for id: StringName in Content.cosmetic_ids():
		if _owned.has(id):
			found.append(id)
	return found


## What class [param class_id] wears, slot to cosmetic id, its slots in kind order and then its
## abilities' order; empty when it wears nothing.
func worn_by(class_id: StringName) -> Dictionary[StringName, StringName]:
	var found: Dictionary[StringName, StringName] = {}
	if not _worn.has(class_id):
		return found
	var slots: Dictionary = _worn[class_id]
	var order: Array[StringName] = []
	order.assign(CosmeticDef.SLOTS)
	order.append_array(Content.hero_class(class_id).abilities)
	for slot: StringName in order:
		if slots.has(slot):
			found[slot] = slots[slot]
	return found


## True when the colony owns any cosmetic: only then has the wardrobe a part in the state hash.
func any() -> bool:
	return not _owned.is_empty()


## The wardrobe as plain values for the state hash: what is owned, and by class what is worn.
func hash_parts() -> Array:
	var parts: Array = [owned()]
	for class_id: StringName in Content.hero_class_ids():
		var slots: Dictionary[StringName, StringName] = worn_by(class_id)
		if not slots.is_empty():
			parts.append([class_id, slots.keys(), slots.values()])
	return parts


## Sets what a save holds, at once: [param owned_ids] owned and, by class id, the cosmetics in
## [param worn_ids] worn, each in its own slot. Already checked: nothing is asked of the rules.
func restore(owned_ids: Array[StringName], worn_ids: Dictionary[StringName, Array]) -> void:
	_owned.clear()
	_worn.clear()
	for id: StringName in owned_ids:
		_owned[id] = true
	for class_id: StringName in worn_ids:
		for id: StringName in worn_ids[class_id]:
			_put_on(class_id, Content.cosmetic(id))


## Called by [method Simulation.step] after [method Roster.apply]: applies the commands asked for,
## in order. Returns the events, stamped [param tick]; on a step with nothing asked, a shared
## read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	if _asked.is_empty():
		return _none
	var events: Array[SimEvent] = []
	var asked: Array[Asked] = _asked
	_asked = []
	for one: Asked in asked:
		match one.verb:
			Asked.Verb.BUY:
				_buy(one.id, tick, events)
			Asked.Verb.WEAR:
				_wear(one.class_id, one.id, tick, events)
			Asked.Verb.TAKE_OFF:
				_take_off(one.class_id, one.id, tick, events)
	return events


func _buy(id: StringName, tick: int, events: Array[SimEvent]) -> void:
	if not can_buy(id):
		return
	var def: CosmeticDef = Content.cosmetic(id)
	_party.gold -= def.price
	_owned[id] = true
	var place: int = Content.cosmetic_ids().find(id)
	events.append(SimEvent.new(SimEvent.Kind.COSMETIC_BOUGHT, tick, -1, place, def.price))


## Wears [param id] on [param class_id] if owned and fitting; wearing what the slot already holds
## changes nothing and reports nothing.
func _wear(class_id: StringName, id: StringName, tick: int, events: Array[SimEvent]) -> void:
	if not owns(id) or not fits(class_id, id):
		return
	var def: CosmeticDef = Content.cosmetic(id)
	if _in_slot(class_id, def.slot()) == id:
		return
	_put_on(class_id, def)
	events.append(_told(SimEvent.Kind.COSMETIC_WORN, tick, class_id, id))


func _take_off(class_id: StringName, id: StringName, tick: int, events: Array[SimEvent]) -> void:
	var def: CosmeticDef = Content.cosmetic(id)
	if def == null or _in_slot(class_id, def.slot()) != id:
		return
	var slots: Dictionary = _worn[class_id]
	slots.erase(def.slot())
	if slots.is_empty():
		_worn.erase(class_id)
	events.append(_told(SimEvent.Kind.COSMETIC_TAKEN_OFF, tick, class_id, id))


func _put_on(class_id: StringName, def: CosmeticDef) -> void:
	if not _worn.has(class_id):
		_worn[class_id] = {}
	var slots: Dictionary = _worn[class_id]
	slots[def.slot()] = def.id


func _in_slot(class_id: StringName, slot: StringName) -> StringName:
	if not _worn.has(class_id):
		return &""
	var slots: Dictionary = _worn[class_id]
	var id: StringName = slots.get(slot, &"")
	return id


func _told(kind: SimEvent.Kind, tick: int, class_id: StringName, id: StringName) -> SimEvent:
	var source: int = Content.hero_class_ids().find(class_id)
	return SimEvent.new(kind, tick, source, Content.cosmetic_ids().find(id))
