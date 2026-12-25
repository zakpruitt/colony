class_name RequestSave
extends RefCounted
## The notice board in the save, kept apart from [Simulation] as [TripSave] is.
##
## [code]requests[/code] is [code]{"open", "places"}[/code], with [code]places[/code] one entry a
## place on the board, in order: [code]{"request", "area", "progress", "wait"}[/code], the request
## and its area empty ([code]""[/code]) for an empty place, whose [code]wait[/code] is the ticks
## until it fills. It is written only once the board is open; a save without it loads with the
## board shut, and opens it at once if a guardian is beaten in it.


## The board of [param sim] as plain values, written into [param data]; nothing while it is shut.
static func write(sim: Simulation, data: Dictionary) -> void:
	var board: Requests = sim.requests
	if not board.is_open():
		return
	var places: Array = []
	for place: int in Requests.PLACES:
		(
			places
			. append(
				{
					"request": String(board.request_at(place)),
					"area": String(board.area_at(place)),
					"progress": board.progress_at(place),
					"wait": board.wait_at(place),
				}
			)
		)
	data["requests"] = {"open": true, "places": places}


## Gives [param sim] the board of [param data], already checked, after its areas are read; with
## none, the board opens if a guardian is beaten. A request the content no longer has leaves its
## place empty, to fill on the first step, and a progress past its request's count is held to it.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("requests"):
		if not sim.expedition.travel.guardians_beaten.is_empty():
			sim.requests.open_board()
		return
	var saved: Dictionary = data["requests"]
	if not (saved["open"] as bool):
		return
	var places: Array = saved["places"]
	for place: int in Requests.PLACES:
		var entry: Dictionary = places[place]
		var where: String = "requests.places[%d]" % place
		var id := StringName(entry["request"] as String)
		var progress: int = SaveChecks.whole(entry["progress"])
		var wait: int = SaveChecks.whole(entry["wait"])
		var def: RequestDef = Content.request(id)
		if def == null and id != &"":
			SaveChecks.tell_bent(where + ".request", "no request '%s' now, taken down" % id)
			id = &""
			wait = 0
		elif def != null and progress > def.count:
			var change: String = "%d held to its count, %d" % [progress, def.count]
			SaveChecks.tell_bent(where + ".progress", change)
			progress = def.count
		sim.requests.restore(place, id, StringName(entry["area"] as String), progress, wait)


## Adds a problem for each thing wrong with the board of [param data], naming the field. A save
## without one has a shut board.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("requests"):
		return
	var value: Variant = data["requests"]
	if not (value is Dictionary):
		problems.append("requests: not a board (open, places)")
		return
	var saved: Dictionary = value
	if typeof(saved.get("open")) != TYPE_BOOL:
		problems.append("requests.open: missing or not true or false")
	var places: Variant = saved.get("places")
	if not (places is Array) or (places as Array).size() != Requests.PLACES:
		problems.append("requests.places: not a list of %d places" % Requests.PLACES)
		return
	var seen: Dictionary[String, bool] = {}
	var open_areas: Variant = data.get("open_areas")
	var beaten: Variant = data.get("guardians_beaten")
	var known: Array = [
		open_areas if open_areas is Array else null, beaten if beaten is Array else null
	]
	for i: int in Requests.PLACES:
		var where: String = "requests.places[%d]" % i
		var entry: Variant = (places as Array)[i]
		if not (entry is Dictionary):
			problems.append("%s: not a place (request, area, progress, wait)" % where)
			continue
		_check_place(problems, entry as Dictionary, where, seen)
		_check_reach(problems, entry as Dictionary, where, known)


## Adds a problem for a request that is no id, an unknown area, a request on the board twice, or a
## progress or a wait that is not a whole number from 0.
static func _check_place(
	problems: PackedStringArray, entry: Dictionary, where: String, seen: Dictionary[String, bool]
) -> void:
	var id: Variant = entry.get("request")
	if typeof(id) != TYPE_STRING:
		problems.append("%s.request: missing or not a request's id" % where)
	elif (id as String) != "":
		if seen.has(id as String):
			problems.append("%s.request: '%s' is on the board twice" % [where, id])
		seen[id as String] = true
	var area: Variant = entry.get("area")
	var empty: bool = typeof(id) == TYPE_STRING and (id as String) == ""
	if typeof(area) != TYPE_STRING:
		problems.append("%s.area: missing or not an area's id" % where)
	elif (
		not (empty and (area as String) == "") and Content.area(StringName(area as String)) == null
	):
		problems.append("%s.area: unknown area '%s'" % [where, area])
	SaveChecks.check_whole(problems, entry, "progress", 0, where + ".")
	SaveChecks.check_whole(problems, entry, "wait", 0, where + ".")


## Adds a problem for a request whose area is not among the save's open areas, and for a
## [code]GUARDIAN[/code] request whose area's guardian the save has not beaten. [param known]
## holds the save's [code]open_areas[/code] and [code]guardians_beaten[/code], each null when
## unreadable (their own checks name that).
static func _check_reach(
	problems: PackedStringArray, entry: Dictionary, where: String, known: Array
) -> void:
	var id: Variant = entry.get("request")
	var area: Variant = entry.get("area")
	if typeof(id) != TYPE_STRING or typeof(area) != TYPE_STRING:
		return
	var def: RequestDef = Content.request(StringName(id as String))
	if def == null or Content.area(StringName(area as String)) == null:
		return
	if known[0] != null and not (known[0] as Array).has(area):
		problems.append("%s.area: '%s' is not open" % [where, area])
	elif (
		def.kind == RequestDef.Kind.GUARDIAN
		and known[1] != null
		and not (known[1] as Array).has(area)
	):
		problems.append("%s.area: the guardian of '%s' is not beaten" % [where, area])
