class_name ResourceSave
extends RefCounted
## The resources and beaten guardians in the save, kept apart from
## [Simulation] as [AreaSave] is.
##
## [code]resources[/code] is a dictionary of [ResourceDef] id to the count the party holds (one it
## has none of may be left out), and [code]guardians_beaten[/code] lists the ids of the areas whose
## guardian the party has beaten at least once.


## The party's resources and the beaten guardians of [param sim] as plain values, written into
## [param data].
static func write(sim: Simulation, data: Dictionary) -> void:
	var held: Dictionary = {}
	for id: StringName in Content.resource_ids():
		if sim.party.resource(id) > 0:
			held[String(id)] = sim.party.resource(id)
	data["resources"] = held
	var beaten: Array = []
	for id: StringName in Content.area_ids():
		if sim.expedition.travel.is_beaten(id):
			beaten.append(String(id))
	data["guardians_beaten"] = beaten


## Gives [param sim] the resources and beaten guardians of [param data], already checked and at
## the current version.
static func read(sim: Simulation, data: Dictionary) -> void:
	var held: Dictionary = data["resources"]
	for key: Variant in held:
		var id_text: String = key
		sim.party.set_resource(StringName(id_text), SaveChecks.whole(held[key]))
	for id: Variant in data["guardians_beaten"] as Array:
		var id_text: String = id
		sim.expedition.travel.guardians_beaten[StringName(id_text)] = true


## Adds a problem for each thing wrong with the resources and beaten guardians in [param data],
## naming the field.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	SaveChecks.check_counts(problems, data.get("resources"), "resources", Content.resource_ids(), 0)
	var beaten: Variant = data.get("guardians_beaten")
	if not (beaten is Array):
		problems.append("guardians_beaten: missing or not a list of area ids")
		return
	var list: Array = beaten
	for i: int in list.size():
		if typeof(list[i]) != TYPE_STRING or Content.area(StringName(list[i] as String)) == null:
			problems.append("guardians_beaten[%d]: unknown area '%s'" % [i, str(list[i])])
