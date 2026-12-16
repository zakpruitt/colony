class_name Charms
extends RefCounted
## The charms the colony has found, how many times each, and which hero class wears which. A field
## of [Simulation] with its own queue, as [Pets] is: a command waits for the next step, which
## applies it.
##
## A charm is found when a monster of its kind drops it ([CharmFinds]); found again it ranks up
## ([method CharmDef.rank_at]). A class the colony has recruited, going down or benched, wears at
## most one, and a charm is worn by at most one. A worn charm's ability is its wearer's last
## passive in a fight ([method ability_of]); a fight keeps what it began with.

var _party: Party
## How many times each charm found has been found, by id.
var _finds: Dictionary[StringName, int] = {}
## The charm each class wears, by class id; a class wearing none is not in it.
var _worn: Dictionary[StringName, StringName] = {}
## The classes asked to wear something, in order, and what each asked for (&"" for none).
var _asked_classes: Array[StringName] = []
var _asked_charms: Array[StringName] = []
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


## The charms of the colony of [param party].
func _init(party: Party) -> void:
	_party = party
	_none.make_read_only()


## How many times charm [param id] has been found; 0 for none or an unknown id.
func finds(id: StringName) -> int:
	var count: int = _finds.get(id, 0)
	return count


## The rank of charm [param id]: 0 while not found.
func rank(id: StringName) -> int:
	return CharmDef.rank_at(finds(id))


## The charm class [param class_id] wears, or &"" for none.
func worn_by(class_id: StringName) -> StringName:
	var id: StringName = _worn.get(class_id, &"")
	return id


## The class wearing charm [param id], or &"".
func wearer(id: StringName) -> StringName:
	if id == &"":
		return &""
	for class_id: StringName in _worn:
		if _worn[class_id] == id:
			return class_id
	return &""


## Asks for class [param class_id] to wear charm [param id] from the next step, taking it from any
## other hero wearing it; &"" takes its charm off. An unknown or unrecruited class, an unfound
## charm, or the one that class already wears, changes nothing then.
func wear(class_id: StringName, id: StringName) -> void:
	_asked_classes.append(class_id)
	_asked_charms.append(id)


## The colony finds charm [param id] once more, at once; false, and nothing changes, when it is
## unknown or found [method CharmDef.finds_for] its highest rank times already. The simulation's
## own call on a find ([CharmFinds]), and a tool's or a test's: not a command, so it skips the
## queue.
func give(id: StringName) -> bool:
	if Content.charm(id) == null:
		return false
	var count: int = finds(id)
	if count >= CharmDef.finds_for(CharmDef.HIGHEST_RANK):
		return false
	_finds[id] = count + 1
	return true


## The ability class [param class_id]'s charm gives it in a fight at the charm's rank now, or null
## when it wears none.
func ability_of(class_id: StringName) -> AbilityDef:
	if _worn.is_empty():
		return null
	var id: StringName = worn_by(class_id)
	if id == &"":
		return null
	return Content.charm(id).ability_at(rank(id))


## Every charm found, in [method Content.charm_ids] order.
func found() -> Array[StringName]:
	var ids: Array[StringName] = []
	if _finds.is_empty():
		return ids
	for id: StringName in Content.charm_ids():
		if _finds.has(id):
			ids.append(id)
	return ids


## Each class wearing a charm, in [method Content.hero_class_ids] order.
func wearers() -> Array[StringName]:
	var classes: Array[StringName] = []
	if _worn.is_empty():
		return classes
	for class_id: StringName in Content.hero_class_ids():
		if _worn.has(class_id):
			classes.append(class_id)
	return classes


## True when the colony has found any charm: only then have the charms a part in the state hash.
func any() -> bool:
	return not _finds.is_empty()


## The charms as plain values for the state hash: the finds and who wears what.
func hash_parts() -> Array:
	var counts: Array = []
	for id: StringName in found():
		counts.append([id, _finds[id]])
	var worn: Array = []
	for class_id: StringName in wearers():
		worn.append([class_id, _worn[class_id]])
	return [counts, worn]


## Sets what a save holds, at once: [param counts] the finds by charm id and [param worn] the
## charm by class id. Already checked: nothing is asked of the rules.
func restore(counts: Dictionary[StringName, int], worn: Dictionary[StringName, StringName]) -> void:
	_finds = counts.duplicate()
	_worn = worn.duplicate()


## Called by [method Simulation.step] after [method Pets.apply]: applies the charms asked for, in
## order, each class whose charm changed reported as [constant SimEvent.Kind.CHARM_WORN], the one
## it was taken from first. Returns the events, stamped [param tick]; on a step with nothing asked,
## a shared read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	if _asked_classes.is_empty():
		return _none
	var events: Array[SimEvent] = []
	var classes: Array[StringName] = _asked_classes
	var charms: Array[StringName] = _asked_charms
	_asked_classes = []
	_asked_charms = []
	for i: int in classes.size():
		var class_id: StringName = classes[i]
		var id: StringName = charms[i]
		if not _party.has_class(class_id) or worn_by(class_id) == id:
			continue
		if id != &"" and finds(id) == 0:
			continue
		var from: StringName = wearer(id)
		if from != &"":
			_worn.erase(from)
			events.append(_told(from, tick))
		if id == &"":
			_worn.erase(class_id)
		else:
			_worn[class_id] = id
		events.append(_told(class_id, tick))
	return events


## A [constant SimEvent.Kind.CHARM_WORN] for class [param class_id] as it stands now.
func _told(class_id: StringName, tick: int) -> SimEvent:
	var hero_id: int = -1
	for hero: Hero in _party.heroes:
		if hero.class_id == class_id:
			hero_id = hero.id
	var id: StringName = worn_by(class_id)
	var place: int = Content.charm_ids().find(id) if id != &"" else -1
	return SimEvent.new(SimEvent.Kind.CHARM_WORN, tick, hero_id, place)
