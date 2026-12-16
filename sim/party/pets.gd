class_name Pets
extends RefCounted
## The pets the colony has found, and the one that goes down with the party. A field of
## [Simulation] with its own queue, as [Wardrobe] is: a command waits for the next step, which
## applies it.
##
## A pet is found once, for good, when a monster drops it ([PetFinds]); it waits at camp until
## it is fielded. At most one goes down, and it takes no hero's place. A fight keeps the pet it
## began with ([BattlePet]).

## The pet going down with the party, or &"" for none. Read-only outside the class: see
## [method field].
var fielded: StringName:
	get:
		return _fielded
	set(_value):
		push_error("Pets.fielded is read-only; call field() to change it")

var _fielded: StringName = &""
## The pets found, by id.
var _found: Dictionary[StringName, bool] = {}
## The pets asked to go down, in order; &"" asks for none.
var _asked: Array[StringName] = []
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


func _init() -> void:
	_none.make_read_only()


## Every pet found, in [method Content.pet_ids] order.
func found() -> Array[StringName]:
	var ids: Array[StringName] = []
	if _found.is_empty():
		return ids
	for id: StringName in Content.pet_ids():
		if _found.has(id):
			ids.append(id)
	return ids


## True once the colony has found pet [param id].
func has(id: StringName) -> bool:
	return _found.has(id)


## Asks for pet [param id] to go down with the party at the next step, in place of any other;
## &"" sends the one going down back to camp. An unknown or unfound pet, or the one already
## going down, changes nothing then.
func field(id: StringName) -> void:
	_asked.append(id)


## The colony finds pet [param id] at once; false, and nothing changes, when it is unknown or
## already found. It waits at camp. The simulation's own call on a find ([PetFinds]), and a tool's
## or a test's: not a command the player gives, so it skips the queue.
func give(id: StringName) -> bool:
	if Content.pet(id) == null or has(id):
		return false
	_found[id] = true
	return true


## True when the colony has found any pet: only then have the pets a part in the state hash.
func any() -> bool:
	return not _found.is_empty()


## The pets as plain values for the state hash: those found and the one going down.
func hash_parts() -> Array:
	return [found(), _fielded]


## Sets what a save holds, at once: [param found_ids] found and [param fielded_id] going down.
## Already checked: nothing is asked of the rules.
func restore(found_ids: Array[StringName], fielded_id: StringName) -> void:
	_found.clear()
	for id: StringName in found_ids:
		_found[id] = true
	_fielded = fielded_id


## Called by [method Simulation.step] after [method Wardrobe.apply]: applies the pets asked for,
## in order, each reported as [constant SimEvent.Kind.PET_FIELDED]. Returns the events, stamped
## [param tick]; on a step with nothing asked, a shared read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	if _asked.is_empty():
		return _none
	var events: Array[SimEvent] = []
	var asked: Array[StringName] = _asked
	_asked = []
	for id: StringName in asked:
		if id == _fielded or (id != &"" and not has(id)):
			continue
		_fielded = id
		var place: int = Content.pet_ids().find(id) if id != &"" else -1
		events.append(SimEvent.new(SimEvent.Kind.PET_FIELDED, tick, -1, place))
	return events
