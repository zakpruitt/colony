class_name PetSave
extends RefCounted
## The pets in the save, kept apart from [Simulation] as [WardrobeSave] is.
##
## [code]pets[/code] is [code]{"found": [ids], "fielded": id or ""}[/code]: the pets found in
## [method Content.pet_ids] order, and the one going down with the party. A save with no
## [code]pets[/code] loads with none found.


## The pets of [param sim] as plain values, written into [param data].
static func write(sim: Simulation, data: Dictionary) -> void:
	var found: Array = []
	for id: StringName in sim.pets.found():
		found.append(String(id))
	data["pets"] = {"found": found, "fielded": String(sim.pets.fielded)}


## Gives [param sim] the pets of [param data], already checked; nothing when it has none.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("pets"):
		return
	var saved: Dictionary = data["pets"]
	var found: Array[StringName] = []
	for id: Variant in saved["found"] as Array:
		found.append(StringName(id as String))
	sim.pets.restore(found, StringName(saved["fielded"] as String))


## Adds a problem for each thing wrong with the pets of [param data], naming the field. A save
## without them has none.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("pets"):
		return
	var value: Variant = data["pets"]
	if not (value is Dictionary):
		problems.append("pets: not a dictionary of found and fielded")
		return
	var saved: Dictionary = value
	var found: Array[StringName] = []
	var list: Variant = saved.get("found")
	if not (list is Array):
		problems.append("pets.found: missing or not a list of pet ids")
	else:
		var ids: Array = list
		for i: int in ids.size():
			var where: String = "pets.found[%d]" % i
			var id: Variant = ids[i]
			if typeof(id) != TYPE_STRING or Content.pet(StringName(id as String)) == null:
				problems.append("%s: unknown pet '%s'" % [where, str(id)])
			elif found.has(StringName(id as String)):
				problems.append("%s: '%s' is in it twice" % [where, id])
			else:
				found.append(StringName(id as String))
	var fielded: Variant = saved.get("fielded")
	if typeof(fielded) != TYPE_STRING:
		problems.append('pets.fielded: missing or not a pet id or ""')
	elif (fielded as String) != "" and not found.has(StringName(fielded as String)):
		# With no list to go by, the pet going down is not said to be unfound as well.
		if list is Array:
			problems.append("pets.fielded: '%s' is not found" % fielded)
