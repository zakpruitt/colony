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


## Gives [param sim] the draught of [param data], already checked; nothing when it has none. More
## ticks than the draught lasts now are held to its length.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("draught"):
		return
	var saved: Dictionary = data["draught"]
	var id := StringName(saved["id"] as String)
	var left: int = SaveChecks.whole(saved["ticks_left"])
	var length: int = Content.draught(id).ticks()
	if left > length:
		SaveChecks.tell_bent("draught.ticks_left", "%d held to its length, %d" % [left, length])
	sim.draughts.restore(id, mini(left, length))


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
	if typeof(id) != TYPE_STRING or Content.draught(StringName(id as String)) == null:
		problems.append("draught.id: unknown draught '%s'" % str(id))
	SaveChecks.check_whole(problems, saved, "ticks_left", 1, "draught.")
