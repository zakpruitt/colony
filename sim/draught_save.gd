class_name DraughtSave
extends RefCounted
## The draught running in the save, kept apart from [Simulation] as [TripSave] is.
##
## [code]draught[/code] is [code]{"id", "ticks_left"}[/code]: the draught running and the ticks
## until it is spent. It is written only while one runs; a save without it loads with none.


## The draught running in [param sim] as plain values, written into [param data]; nothing with
## none.
static func write(sim: Simulation, data: Dictionary) -> void:
	if sim.draughts.running() == &"":
		return
	data["draught"] = {
		"id": String(sim.draughts.running()),
		"ticks_left": sim.draughts.ticks_left(),
	}


## Gives [param sim] the draught of [param data], already checked; nothing when it has none.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("draught"):
		return
	var saved: Dictionary = data["draught"]
	sim.draughts.restore(StringName(saved["id"] as String), SaveChecks.whole(saved["ticks_left"]))


## Adds a problem for each thing wrong with the draught of [param data], naming the field. A save
## without one has none.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("draught"):
		return
	var value: Variant = data["draught"]
	if not (value is Dictionary):
		problems.append("draught: not a draught (id, ticks_left)")
		return
	var saved: Dictionary = value
	var id: Variant = saved.get("id")
	var def: DraughtDef = null
	if typeof(id) == TYPE_STRING:
		def = Content.draught(StringName(id as String))
	if def == null:
		problems.append("draught.id: unknown draught '%s'" % str(id))
	var left: Variant = saved.get("ticks_left")
	if not SaveChecks.is_whole(left):
		problems.append("draught.ticks_left: missing or not a whole number")
	elif def != null and (SaveChecks.whole(left) < 1 or SaveChecks.whole(left) > def.ticks()):
		problems.append(
			"draught.ticks_left: %d is not from 1 to %d" % [SaveChecks.whole(left), def.ticks()]
		)
