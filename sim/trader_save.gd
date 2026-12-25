class_name TraderSave
extends RefCounted
## The camp's trader in the save, kept apart from [Simulation] as [RequestSave] is.
##
## [code]trader[/code] is [code]{"here", "left", "offers"}[/code]: whether he is at the camp, the
## ticks until he leaves (or comes), and one entry a place, in order,
## [code]{"trade", "taken"}[/code], the trade empty ([code]""[/code]) for a place with none. It is
## written only once he is known; a save without it starts his first wait on the next step if a
## great work is begun in it.


## The trader of [param sim] as plain values, written into [param data]; nothing before he is known.
static func write(sim: Simulation, data: Dictionary) -> void:
	var trader: Trader = sim.trader
	if not trader.is_known():
		return
	var offers: Array = []
	for place: int in Trader.PLACES:
		offers.append({"trade": String(trader.offer_at(place)), "taken": trader.is_taken(place)})
	data["trader"] = {"here": trader.is_here(), "left": trader.ticks_left(), "offers": offers}


## Gives [param sim] the trader of [param data], already checked; nothing when it has none. An offer
## of a trade the content no longer has leaves its place empty.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has("trader"):
		return
	var saved: Dictionary = data["trader"]
	var offers: Array[StringName] = []
	var taken: Array[bool] = []
	for entry: Dictionary in saved["offers"] as Array:
		var id := StringName(entry["trade"] as String)
		var gone: bool = id != &"" and Content.trade(id) == null
		if gone:
			var where: String = "trader.offers[%d].trade" % offers.size()
			SaveChecks.tell_bent(where, "no trade '%s' now, the offer dropped" % id)
		offers.append(&"" if gone else id)
		taken.append(not gone and (entry["taken"] as bool))
	sim.trader.restore(saved["here"] as bool, SaveChecks.whole(saved["left"]), offers, taken)


## Adds a problem for each thing wrong with the trader of [param data], naming the field.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has("trader"):
		return
	if not (data["trader"] is Dictionary):
		problems.append("trader: not a trader (here, left, offers)")
		return
	var saved: Dictionary = data["trader"]
	if typeof(saved.get("here")) != TYPE_BOOL:
		problems.append("trader.here: missing or not true or false")
	SaveChecks.check_whole(problems, saved, "left", 1, "trader.")
	var offers: Variant = saved.get("offers")
	if not (offers is Array) or (offers as Array).size() != Trader.PLACES:
		problems.append("trader.offers: not a list of %d offers" % Trader.PLACES)
		return
	var seen: Array[String] = []
	for place: int in Trader.PLACES:
		var where: String = "trader.offers[%d]" % place
		var value: Variant = (offers as Array)[place]
		if not (value is Dictionary):
			problems.append("%s: not an offer (trade, taken)" % where)
			continue
		var entry: Dictionary = value
		if typeof(entry.get("taken")) != TYPE_BOOL:
			problems.append("%s.taken: missing or not true or false" % where)
		if typeof(entry.get("trade")) != TYPE_STRING:
			problems.append("%s.trade: missing or not a trade's id" % where)
			continue
		var id: String = entry["trade"]
		if id.is_empty():
			continue
		if seen.has(id):
			problems.append("%s.trade: '%s' is offered twice" % [where, id])
		seen.append(id)
