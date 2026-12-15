class_name WardrobeSave
extends RefCounted
## The wardrobe in the save, kept apart from [Simulation] as [RosterSave] is.
##
## [code]wardrobe[/code] is [code]{"owned": [ids], "worn": {class id: {slot: id}}}[/code]: the
## cosmetics owned in [method Content.cosmetic_ids] order, and by class what it wears, a slot being
## a kind's name in lower case or, for an ability's skin, the ability's id
## ([method CosmeticDef.slot]). A save with no [code]wardrobe[/code] loads with nothing owned or
## worn.


## The wardrobe of [param sim] as plain values, written into [param data].
static func write(sim: Simulation, data: Dictionary) -> void:
	var owned: Array = []
	for id: StringName in sim.wardrobe.owned():
		owned.append(String(id))
	var worn: Dictionary = {}
	for class_id: StringName in Content.hero_class_ids():
		var slots: Dictionary[StringName, StringName] = sim.wardrobe.worn_by(class_id)
		if slots.is_empty():
			continue
		var saved: Dictionary = {}
		for slot: StringName in slots:
			saved[String(slot)] = String(slots[slot])
		worn[String(class_id)] = saved
	data["wardrobe"] = {"owned": owned, "worn": worn}


## Gives [param sim] the wardrobe of [param data], already checked; nothing when it has none.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("wardrobe"):
		return
	var saved: Dictionary = data["wardrobe"]
	var owned: Array[StringName] = []
	for id: Variant in saved["owned"] as Array:
		owned.append(StringName(id as String))
	var worn: Dictionary[StringName, Array] = {}
	var by_class: Dictionary = saved["worn"]
	for class_key: Variant in by_class:
		var ids: Array[StringName] = []
		var slots: Dictionary = by_class[class_key]
		for slot: Variant in slots:
			ids.append(StringName(slots[slot] as String))
		worn[StringName(class_key as String)] = ids
	sim.wardrobe.restore(owned, worn)


## Adds a problem for each thing wrong with the wardrobe of [param data], naming the field. A save
## without one has none.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("wardrobe"):
		return
	var value: Variant = data["wardrobe"]
	if not (value is Dictionary):
		problems.append("wardrobe: not a dictionary of owned and worn")
		return
	var saved: Dictionary = value
	var owned: Array[StringName] = _check_owned(problems, saved.get("owned"))
	# With no list to go by, what is worn is not said to be unowned as well.
	if not (saved.get("owned") is Array):
		owned.assign(Content.cosmetic_ids())
	var worn: Variant = saved.get("worn")
	if not (worn is Dictionary):
		problems.append("wardrobe.worn: missing or not a dictionary of classes")
		return
	var by_class: Dictionary = worn
	for class_key: Variant in by_class:
		var where: String = "wardrobe.worn.%s" % str(class_key)
		if (
			typeof(class_key) != TYPE_STRING
			or Content.hero_class(StringName(class_key as String)) == null
		):
			problems.append("%s: unknown hero class '%s'" % [where, str(class_key)])
			continue
		var slots: Variant = by_class[class_key]
		if not (slots is Dictionary):
			problems.append("%s: not a dictionary of slots" % where)
			continue
		_check_slots(problems, slots as Dictionary, StringName(class_key as String), owned, where)


## Adds a problem for each thing wrong with the saved list of owned cosmetics; returns the ids in
## it that are good.
static func _check_owned(problems: PackedStringArray, value: Variant) -> Array[StringName]:
	var found: Array[StringName] = []
	if not (value is Array):
		problems.append("wardrobe.owned: missing or not a list of cosmetic ids")
		return found
	var list: Array = value
	for i: int in list.size():
		var where: String = "wardrobe.owned[%d]" % i
		var id: Variant = list[i]
		if typeof(id) != TYPE_STRING or Content.cosmetic(StringName(id as String)) == null:
			problems.append("%s: unknown cosmetic '%s'" % [where, str(id)])
		elif found.has(StringName(id as String)):
			problems.append("%s: '%s' is in it twice" % [where, id])
		else:
			found.append(StringName(id as String))
	return found


## Adds a problem for each slot of [param slots], what class [param class_id] wears, that holds
## an unknown cosmetic, one not in [param owned], one that does not fit the class, or one that
## belongs in another slot.
static func _check_slots(
	problems: PackedStringArray,
	slots: Dictionary,
	class_id: StringName,
	owned: Array[StringName],
	where: String
) -> void:
	for slot: Variant in slots:
		var at: String = "%s.%s" % [where, str(slot)]
		var id: Variant = slots[slot]
		var def: CosmeticDef = null
		if typeof(id) == TYPE_STRING:
			def = Content.cosmetic(StringName(id as String))
		if def == null:
			problems.append("%s: unknown cosmetic '%s'" % [at, str(id)])
		elif not owned.has(def.id):
			problems.append("%s: '%s' is not owned" % [at, def.id])
		elif not def.fits(class_id):
			problems.append("%s: '%s' does not fit %s" % [at, def.id, class_id])
		elif typeof(slot) != TYPE_STRING or StringName(slot as String) != def.slot():
			problems.append("%s: '%s' goes in %s, not %s" % [at, def.id, def.slot(), str(slot)])
