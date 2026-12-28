class_name TripSave
extends RefCounted
## The gathering trips in the save, kept apart from [Simulation] as [PetSave] is.
##
## [code]trips[/code] lists one entry a hero with a trip, in bench order, at most
## [constant Gathering.PACKS]:
## [code]{"hero", "area", "trip", "ticks_left", "haul", "back"}[/code]. It is written only while a
## trip exists; a save without it loads with none. [code]hero[/code] is the id the hero takes on
## loading ([RosterSave] saves no ids: the heroes going down take 1, 2 ... and the bench the next),
## so a trip follows its hero whatever id it had before. A trip back may also hold
## [code]"find"[/code], [code]"find_amount"[/code] and [code]"tale"[/code], each written only when
## it has one.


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
		var entry: Dictionary = {
			"hero": sim.party.heroes.size() + 1 + i,
			"area": String(sim.gathering.area_of(id)),
			"trip": String(sim.gathering.trip_of(id)),
			"ticks_left": sim.gathering.ticks_left(id),
			"haul": sim.gathering.haul_of(id),
			"back": state == Gathering.State.BACK,
		}
		_write_story(sim.gathering, id, entry)
		trips.append(entry)
	data["trips"] = trips


## Adds hero [param id]'s find, its amount and its tale to [param entry], each only when it has one.
static func _write_story(gathering: Gathering, id: int, entry: Dictionary) -> void:
	if gathering.find_of(id) != &"":
		entry["find"] = String(gathering.find_of(id))
	if gathering.find_amount_of(id) > 0:
		entry["find_amount"] = gathering.find_amount_of(id)
	if gathering.tale_of(id) != &"":
		entry["tale"] = String(gathering.tale_of(id))


## Gives [param sim] the trips of [param data], already checked, after its heroes are read;
## nothing when it has none. A find or a tale the content no longer has is dropped from its trip.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("trips"):
		return
	var trips: Array = data["trips"]
	for i: int in trips.size():
		var saved: Dictionary = trips[i]
		var find := StringName(saved.get("find", "") as String)
		if saved.has("find") and Content.find(find) == null:
			SaveChecks.tell_bent("trips[%d].find" % i, "no find '%s' now, dropped" % find)
			find = &""
		var tale := StringName(saved.get("tale", "") as String)
		if saved.has("tale") and Content.tale(tale) == null:
			SaveChecks.tell_bent("trips[%d].tale" % i, "no tale '%s' now, dropped" % tale)
			tale = &""
		var back: bool = saved["back"]
		sim.gathering.restore(
			SaveChecks.whole(saved["hero"]),
			StringName(saved["area"] as String),
			StringName(saved["trip"] as String),
			SaveChecks.whole(saved["ticks_left"]),
			SaveChecks.whole(saved["haul"]),
			back,
			find,
			SaveChecks.whole(saved.get("find_amount", 0)),
			tale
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
	if trips.size() > Gathering.PACKS:
		problems.append("trips: %d, more than %d" % [trips.size(), Gathering.PACKS])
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
		_check_story(problems, saved, where)


## Adds a problem for a find or a tale that is no id, a negative amount, or any of the three
## on a trip still out.
static func _check_story(problems: PackedStringArray, saved: Dictionary, where: String) -> void:
	var out: bool = saved.get("back") is bool and not saved["back"]
	if saved.has("find"):
		if typeof(saved["find"]) != TYPE_STRING:
			problems.append("%s.find: not a find's id" % where)
		elif out:
			problems.append("%s.find: a trip still out has found nothing yet" % where)
	if saved.has("find_amount"):
		SaveChecks.check_whole(problems, saved, "find_amount", 0, where + ".")
		if out:
			problems.append("%s.find_amount: a trip still out has found nothing yet" % where)
	if saved.has("tale"):
		if typeof(saved["tale"]) != TYPE_STRING:
			problems.append("%s.tale: not a tale's id" % where)
		elif out:
			problems.append("%s.tale: a trip still out has no tale yet" % where)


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
