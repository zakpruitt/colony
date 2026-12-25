class_name ResourceSave
extends RefCounted
## The resources and beaten guardians in the save, kept apart from
## [Simulation] as [AreaSave] is.
##
## [code]resources[/code] is a dictionary of [ResourceDef] id to the count the party holds (one it
## has none of may be left out), and [code]guardians_beaten[/code] lists the ids of the areas whose
## guardian the party has beaten at least once. [code]guardian_stages[/code], optional, is a
## dictionary of area id to the deepest stage whose guardian was beaten there; an area beaten and
## not in it has its first guardian's. [code]gathered[/code], optional, lists the ids of
## the resources the party has ever held, in [method Content.resource_ids] order; a save without
## it was made before a swap could pay, so a resource held now or named by an upgrade bought past
## its [member UpgradeDef.resource_from_rank] was held. [code]forage_kept[/code], optional, is a
## dictionary of [ResourceDef] id to the hundredths of it the foragers keep for its next gain
## ([BenchWork]), 1 to 99 (one with none left out); a save without it keeps none.

## The key of the foragers' kept hundredths.
const FORAGE_KEPT: String = "forage_kept"
## The key of the deepest beaten guardian's stage by area.
const GUARDIAN_STAGES: String = "guardian_stages"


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
	var stages: Dictionary = {}
	for id: StringName in Content.area_ids():
		if sim.expedition.travel.beaten_stage(id) > 0:
			stages[String(id)] = sim.expedition.travel.beaten_stage(id)
	if not stages.is_empty():
		data[GUARDIAN_STAGES] = stages
	var gathered: Array = []
	for id: StringName in Content.resource_ids():
		if sim.camp.has_gathered(id):
			gathered.append(String(id))
	data["gathered"] = gathered
	var kept: Dictionary = {}
	for id: StringName in Content.resource_ids():
		if sim.expedition.bench.kept(id) > 0:
			kept[String(id)] = sim.expedition.bench.kept(id)
	data[FORAGE_KEPT] = kept


## Gives [param sim] the resources and beaten guardians of [param data], already checked and at
## the current version, after its areas: an area a beaten guardian opens is open, listed or not.
static func read(sim: Simulation, data: Dictionary) -> void:
	var held: Dictionary = data["resources"]
	for key: Variant in held:
		var id_text: String = key
		sim.party.set_resource(StringName(id_text), SaveChecks.whole(held[key]))
	for id: Variant in data["guardians_beaten"] as Array:
		var id_text: String = id
		# The area's first, unless the save says a deeper one.
		var first: int = Content.area(StringName(id_text)).guardian_stage
		sim.expedition.travel.note_beaten(StringName(id_text), first)
		for opened: StringName in sim.expedition.travel.open_after(StringName(id_text)):
			SaveChecks.tell_bent("open_areas", "'%s' opened, %s's guardian beaten" % [opened, id])
	var stages: Dictionary = data.get(GUARDIAN_STAGES, {})
	for key: Variant in stages:
		var id_text: String = key
		sim.expedition.travel.note_beaten(StringName(id_text), SaveChecks.whole(stages[key]))
	var gathered: Array[StringName] = []
	if data.has("gathered"):
		for id: Variant in data["gathered"] as Array:
			var id_text: String = id
			gathered.append(StringName(id_text))
	else:
		gathered = _gathered_before_swaps(sim)
	sim.camp.restore_gathered(gathered)
	var kept: Dictionary = data.get(FORAGE_KEPT, {})
	for key: Variant in kept:
		var id_text: String = key
		sim.expedition.bench.keep(StringName(id_text), SaveChecks.whole(kept[key]))


## The resources a save made before swaps had held: each held now, or named by an upgrade with a
## rank past its [member UpgradeDef.resource_from_rank], which only that resource could pay.
static func _gathered_before_swaps(sim: Simulation) -> Array[StringName]:
	var gathered: Array[StringName] = []
	for id: StringName in Content.resource_ids():
		if sim.party.resource(id) > 0:
			gathered.append(id)
			continue
		for upgrade_id: StringName in Content.upgrade_ids():
			var def: UpgradeDef = Content.upgrade(upgrade_id)
			if def.resource == id and sim.upgrades.rank(upgrade_id) > def.resource_from_rank:
				gathered.append(id)
				break
	return gathered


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
	if data.has(GUARDIAN_STAGES):
		SaveChecks.check_counts(
			problems, data[GUARDIAN_STAGES], GUARDIAN_STAGES, Content.area_ids(), 1
		)
	_check_gathered(problems, data)
	_check_kept(problems, data)


## Adds a problem for each thing wrong with the optional [code]gathered[/code] list.
static func _check_gathered(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("gathered"):
		return
	var gathered: Variant = data["gathered"]
	if not (gathered is Array):
		problems.append("gathered: not a list of resource ids")
		return
	var list: Array = gathered
	for i: int in list.size():
		if (
			typeof(list[i]) != TYPE_STRING
			or Content.resource_def(StringName(list[i] as String)) == null
		):
			problems.append("gathered[%d]: unknown resource '%s'" % [i, str(list[i])])
		elif list.find(list[i]) < i:
			problems.append("gathered[%d]: '%s' twice" % [i, list[i]])


## Adds a problem for each thing wrong with the optional [code]forage_kept[/code]: a known
## resource's whole hundredths from 0 to 99.
static func _check_kept(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has(FORAGE_KEPT):
		return
	var kept: Variant = data[FORAGE_KEPT]
	var known: Array[StringName] = Content.resource_ids()
	var before: int = problems.size()
	SaveChecks.check_counts(problems, kept, FORAGE_KEPT, known, 0)
	if problems.size() > before:
		return
	var counts: Dictionary = kept
	for key: Variant in counts:
		if SaveChecks.whole(counts[key]) > 99:
			problems.append("%s.%s: above 99 hundredths" % [FORAGE_KEPT, key])
