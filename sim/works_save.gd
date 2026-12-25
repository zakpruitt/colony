class_name WorksSave
extends RefCounted
## The camp's workshops in the save, kept apart from [Simulation] as [PetSave] is.
##
## [code]works[/code] is [code]{"workshops": {id: {"level", "held", "ticks_left", "fired"}},
## "materials": {id: count}, "great_works": {id: stage}}[/code]: each built workshop's level, the
## batches it holds (the one firing counted), the ticks left of the one firing and the batches it
## has fired; each material held; and the stages built of each great work. It is written only once
## a workshop or a stage is built, and [code]great_works[/code] only once a stage is; a save
## without either loads with none.


## The works of [param sim] as plain values, written into [param data]; nothing with none built.
static func write(sim: Simulation, data: Dictionary) -> void:
	if not sim.works.any():
		return
	var workshops: Dictionary = {}
	for id: StringName in Content.workshop_ids():
		if sim.works.level(id) == 0:
			continue
		workshops[String(id)] = {
			"level": sim.works.level(id),
			"held": sim.works.held(id),
			"ticks_left": sim.works.ticks_left(id),
			"fired": sim.works.fired(id),
		}
	var materials: Dictionary = {}
	for id: StringName in Content.material_ids():
		if sim.works.material(id) > 0:
			materials[String(id)] = sim.works.material(id)
	data["works"] = {"workshops": workshops, "materials": materials}
	var raised: Dictionary = {}
	for id: StringName in Content.great_work_ids():
		if sim.works.stage(id) > 0:
			raised[String(id)] = sim.works.stage(id)
	if not raised.is_empty():
		(data["works"] as Dictionary)["great_works"] = raised


## Gives [param sim] the works of [param data], already checked; nothing when it has none. More
## batches than a workshop's level holds now are held to what it holds.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("works"):
		return
	var saved: Dictionary = data["works"]
	var workshops: Dictionary = saved["workshops"]
	for key: Variant in workshops:
		var shop: Dictionary = workshops[key]
		var level: int = SaveChecks.whole(shop["level"])
		var held: int = SaveChecks.whole(shop["held"])
		var holds: int = Content.workshop(StringName(key as String)).level_holds[level - 1]
		if held > holds:
			var where: String = "works.workshops.%s.held" % key
			SaveChecks.tell_bent(where, "%d held to the %d its level holds" % [held, holds])
		sim.works.restore_workshop(
			StringName(key as String),
			level,
			mini(held, holds),
			SaveChecks.whole(shop["ticks_left"]),
			SaveChecks.whole(shop["fired"])
		)
	var materials: Dictionary = saved["materials"]
	for key: Variant in materials:
		sim.works.restore_material(StringName(key as String), SaveChecks.whole(materials[key]))
	var raised: Dictionary = saved.get("great_works", {})
	for key: Variant in raised:
		sim.works.great.restore(StringName(key as String), SaveChecks.whole(raised[key]))


## Adds a problem for each thing wrong with the works of [param data], naming the field. A save
## without them has none.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("works"):
		return
	var value: Variant = data["works"]
	if not (value is Dictionary):
		problems.append("works: not a dictionary of workshops and materials")
		return
	var saved: Dictionary = value
	var workshops: Variant = saved.get("workshops")
	if not (workshops is Dictionary):
		problems.append("works.workshops: missing or not a dictionary of workshops")
	else:
		var shops: Dictionary = workshops
		for key: Variant in shops:
			_check_workshop(problems, key, shops[key])
	if saved.has("great_works"):
		_check_great_works(problems, saved["great_works"])
	var materials: Variant = saved.get("materials")
	if not (materials is Dictionary):
		problems.append("works.materials: missing or not a dictionary of counts")
		return
	var counts: Dictionary = materials
	for key: Variant in counts:
		var where: String = "works.materials.%s" % str(key)
		if typeof(key) != TYPE_STRING or Content.material(StringName(key as String)) == null:
			problems.append("%s: unknown material" % where)
			continue
		SaveChecks.check_whole(problems, counts, key as String, 0, "works.materials.")


## Adds a problem for each thing wrong with the saved workshop [param key], [param value].
static func _check_workshop(problems: PackedStringArray, key: Variant, value: Variant) -> void:
	var where: String = "works.workshops.%s" % str(key)
	var def: WorkshopDef = null
	if typeof(key) == TYPE_STRING:
		def = Content.workshop(StringName(key as String))
	if def == null:
		problems.append("%s: unknown workshop" % where)
		return
	if not (value is Dictionary):
		problems.append("%s: not a workshop (level, held, ticks_left, fired)" % where)
		return
	var shop: Dictionary = value
	var prefix: String = where + "."
	SaveChecks.check_whole(problems, shop, "level", 1, prefix)
	SaveChecks.check_whole(problems, shop, "held", 0, prefix)
	SaveChecks.check_whole(problems, shop, "ticks_left", 0, prefix)
	SaveChecks.check_whole(problems, shop, "fired", 0, prefix)
	var level: int = SaveChecks.whole(shop.get("level"), 0)
	if level > def.levels():
		problems.append("%slevel: level %d is past the last, %d" % [prefix, level, def.levels()])


## Adds a problem for each thing wrong with the saved stages of the great works, [param value].
static func _check_great_works(problems: PackedStringArray, value: Variant) -> void:
	if not (value is Dictionary):
		problems.append("works.great_works: not a dictionary of stages")
		return
	var raised: Dictionary = value
	for key: Variant in raised:
		var where: String = "works.great_works.%s" % str(key)
		var def: GreatWorkDef = null
		if typeof(key) == TYPE_STRING:
			def = Content.great_work(StringName(key as String))
		if def == null:
			problems.append("%s: unknown great work" % where)
			continue
		SaveChecks.check_whole(problems, raised, key as String, 0, "works.great_works.")
		var built: int = SaveChecks.whole(raised.get(key), 0)
		if built > def.stages():
			problems.append("%s: stage %d is past the last, %d" % [where, built, def.stages()])
