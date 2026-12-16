class_name CharmSave
extends RefCounted
## The charms in the save, kept apart from [Simulation] as [PetSave] is.
##
## [code]charms[/code] is [code]{"finds": {id: count}, "worn": {class: id}}[/code]: how many times
## each charm found was found (1 to the highest rank's finds), and the charm each class wears. A
## save with no [code]charms[/code] loads with none found.


## The charms of [param sim] as plain values, written into [param data].
static func write(sim: Simulation, data: Dictionary) -> void:
	var counts: Dictionary = {}
	for id: StringName in sim.charms.found():
		counts[String(id)] = sim.charms.finds(id)
	var worn: Dictionary = {}
	for class_id: StringName in sim.charms.wearers():
		worn[String(class_id)] = String(sim.charms.worn_by(class_id))
	data["charms"] = {"finds": counts, "worn": worn}


## Gives [param sim] the charms of [param data], already checked; nothing when it has none.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("charms"):
		return
	var saved: Dictionary = data["charms"]
	var counts: Dictionary[StringName, int] = {}
	var finds: Dictionary = saved["finds"]
	for key: Variant in finds:
		counts[StringName(key as String)] = SaveChecks.whole(finds[key])
	var worn: Dictionary[StringName, StringName] = {}
	var wearing: Dictionary = saved["worn"]
	for key: Variant in wearing:
		worn[StringName(key as String)] = StringName(wearing[key] as String)
	sim.charms.restore(counts, worn)


## Adds a problem for each thing wrong with the charms of [param data], naming the field. A save
## without them has none.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("charms"):
		return
	var value: Variant = data["charms"]
	if not (value is Dictionary):
		problems.append("charms: not a dictionary of finds and worn")
		return
	var saved: Dictionary = value
	var found: Dictionary[StringName, bool] = {}
	var finds: Variant = saved.get("finds")
	if not (finds is Dictionary):
		problems.append("charms.finds: missing or not a dictionary of counts")
	else:
		_check_finds(problems, finds as Dictionary, found)
	var worn: Variant = saved.get("worn")
	if not (worn is Dictionary):
		problems.append("charms.worn: missing or not a dictionary of charms by class")
	else:
		# With no finds to go by, a worn charm is not said to be unfound as well.
		_check_worn(problems, worn as Dictionary, found, finds is Dictionary)


## Adds a problem for each count of [param finds] that is not a known charm's 1 to the highest
## rank's finds; notes each charm found in [param found].
static func _check_finds(
	problems: PackedStringArray, finds: Dictionary, found: Dictionary[StringName, bool]
) -> void:
	var most: int = CharmDef.finds_for(CharmDef.HIGHEST_RANK)
	for key: Variant in finds:
		var where: String = "charms.finds.%s" % str(key)
		if typeof(key) != TYPE_STRING or Content.charm(StringName(key as String)) == null:
			problems.append("%s: unknown charm '%s'" % [where, str(key)])
			continue
		var count: Variant = finds[key]
		if not SaveChecks.is_whole(count):
			problems.append("%s: missing or not a whole number" % where)
		elif SaveChecks.whole(count) < 1 or SaveChecks.whole(count) > most:
			problems.append(
				"%s: %d finds is outside 1 to %d" % [where, SaveChecks.whole(count), most]
			)
		else:
			found[StringName(key as String)] = true


## Adds a problem for each class of [param worn] that is unknown, and each charm worn that is
## unknown, not in [param found] (when [param known]) or worn by an earlier class too.
static func _check_worn(
	problems: PackedStringArray, worn: Dictionary, found: Dictionary[StringName, bool], known: bool
) -> void:
	var seen: Dictionary[StringName, String] = {}
	for key: Variant in worn:
		var where: String = "charms.worn.%s" % str(key)
		if typeof(key) != TYPE_STRING or Content.hero_class(StringName(key as String)) == null:
			problems.append("%s: unknown class '%s'" % [where, str(key)])
			continue
		var id: Variant = worn[key]
		if typeof(id) != TYPE_STRING or Content.charm(StringName(id as String)) == null:
			problems.append("%s: unknown charm '%s'" % [where, str(id)])
			continue
		var charm := StringName(id as String)
		if seen.has(charm):
			problems.append("%s: '%s' is worn by %s too" % [where, id, seen[charm]])
		elif known and not found.has(charm):
			problems.append("%s: '%s' is not found" % [where, id])
		if not seen.has(charm):
			seen[charm] = key as String
