class_name TripSave
extends RefCounted
## The gathering trips in the save, kept apart from [Simulation] as [PetSave] is.
##
## [code]trips[/code] lists one entry a hero with a trip, in bench order:
## [code]{"hero", "area", "trip", "ticks_left", "haul", "back"}[/code]. It is written only while a
## trip exists; a save without it loads with none. [code]hero[/code] is the id the hero takes on
## loading ([RosterSave] saves no ids: the heroes going down take 1, 2 ... and the bench the next),
## so a trip follows its hero whatever id it had before.


## The trips of [param sim] as plain values, written into [param data]; nothing with none.
static func write(sim: Simulation, data: Dictionary) -> void:
	if not sim.gathering.any():
		return
	var trips: Array = []
	var bench: Array[Hero] = sim.party.bench
	for i: int in bench.size():
		var id: int = bench[i].id
		var state: Gathering.State = sim.gathering.state_of(id)
		if state == Gathering.State.NONE:
			continue
		(
			trips
			. append(
				{
					"hero": sim.party.heroes.size() + 1 + i,
					"area": String(sim.gathering.area_of(id)),
					"trip": String(sim.gathering.trip_of(id)),
					"ticks_left": sim.gathering.ticks_left(id),
					"haul": sim.gathering.haul_of(id),
					"back": state == Gathering.State.BACK,
				}
			)
		)
	data["trips"] = trips


## Gives [param sim] the trips of [param data], already checked, after its heroes are read;
## nothing when it has none.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("trips"):
		return
	for value: Variant in data["trips"] as Array:
		var saved: Dictionary = value
		var back: bool = saved["back"]
		sim.gathering.restore(
			SaveChecks.whole(saved["hero"]),
			StringName(saved["area"] as String),
			StringName(saved["trip"] as String),
			SaveChecks.whole(saved["ticks_left"]),
			SaveChecks.whole(saved["haul"]),
			back
		)


## Adds a problem for each thing wrong with the trips of [param data], naming the field. A save
## without them has none.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("trips"):
		return
	var value: Variant = data["trips"]
	if not (value is Array):
		problems.append("trips: not a list of trips")
		return
	var going_down: int = -1
	var benched: int = -1
	if data.get("heroes") is Array and data.get("bench") is Array:
		going_down = (data["heroes"] as Array).size()
		benched = (data["bench"] as Array).size()
	var seen: Dictionary[int, bool] = {}
	var trips: Array = value
	for i: int in trips.size():
		var where: String = "trips[%d]" % i
		if not (trips[i] is Dictionary):
			problems.append("%s: not a trip (hero, area, trip, ticks_left, haul, back)" % where)
			continue
		var saved: Dictionary = trips[i]
		_check_hero(problems, saved, where, going_down, benched, seen)
		var area: Variant = saved.get("area")
		if typeof(area) != TYPE_STRING or Content.area(StringName(area as String)) == null:
			problems.append("%s.area: unknown area '%s'" % [where, str(area)])
		var trip: Variant = saved.get("trip")
		if typeof(trip) != TYPE_STRING or Content.trip(StringName(trip as String)) == null:
			problems.append("%s.trip: unknown trip '%s'" % [where, str(trip)])
		SaveChecks.check_whole(problems, saved, "ticks_left", 0, where + ".")
		SaveChecks.check_whole(problems, saved, "haul", 0, where + ".")
		if typeof(saved.get("back")) != TYPE_BOOL:
			problems.append("%s.back: missing or not true or false" % where)


## Adds a problem unless the trip's hero is a benched hero of the save, [param going_down] and
## [param benched] long (-1 when either list is unreadable, which the roster's check names), and
## in no trip before; adds it to [param seen].
static func _check_hero(
	problems: PackedStringArray,
	saved: Dictionary,
	where: String,
	going_down: int,
	benched: int,
	seen: Dictionary[int, bool]
) -> void:
	var value: Variant = saved.get("hero")
	if not SaveChecks.is_whole(value):
		problems.append("%s.hero: missing or not a whole number" % where)
		return
	var id: int = SaveChecks.whole(value)
	if going_down >= 0 and (id < 1 or id > going_down + benched):
		problems.append("%s.hero: unknown hero %d" % [where, id])
	elif going_down >= 0 and id <= going_down:
		problems.append("%s.hero: hero %d is not on the bench" % [where, id])
	elif seen.has(id):
		problems.append("%s.hero: hero %d is in it twice" % [where, id])
	seen[id] = true
