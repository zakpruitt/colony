class_name CampReadings
extends RefCounted
## What a [CampTile] says of the thing it stands for, wherever it stands: its value, its bar,
## whether it waits for the player and its tooltip, read from the simulation. The Works tab's row
## ([CampStrip]) and the frame's [CampWatch] both word their tiles here. In the row each great work
## has its own tile; on the watch they share one, [constant GREAT_WORK], which speaks of the one
## [method great_work] picks.

## The tiles only the frame's watch has: the great works' shared one, the heroes gathering, the
## notice board and the trader.
const GREAT_WORK: StringName = &"great_work"
const GATHERING: StringName = &"gathering"
const BOARD: StringName = &"board"
const TRADER: StringName = CampTrader.SPOT
## The workshops that stand first among the works, in this order.
const WORKSHOPS: Array[StringName] = [&"kiln", &"apothecary"]
## What the tiles are called that are not a workshop's: a workshop's name is its definition's.
const NAMES: Dictionary[StringName, String] = {
	CampStrip.DRAUGHT: "Draught",
	CampStrip.BEACON: "Beacon",
	CampTree.TREE: "Tree",
	GREAT_WORK: "Beacon",
	GATHERING: "Gathering",
	BOARD: "Requests",
	TRADER: "Trader",
}
const TIPS: Dictionary[StringName, String] = {
	CampStrip.DRAUGHT: "Tonics poured as a boon to the whole party. The bar is what is left of it.",
	GATHERING: "Heroes sent from Camp to fetch what an area gives.",
	BOARD: "The request furthest along, or how many are done.",
	TRADER: "At the Camp with three offers. The bar is how long he stays.",
}
const GREAT_TIP: String = "%s: what is in store against its next stage."

var _simulation: Simulation
var _lights: Dictionary[StringName, StringName] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation
	for id: StringName in Content.workshop_ids():
		_lights[id] = CampProgress.light_of(Content.workshop(id))


static func is_workshop(id: StringName) -> bool:
	return Content.workshop(id) != null


## What the tile called [param id] is named.
static func name_of(id: StringName) -> String:
	return Content.workshop(id).display_name if is_workshop(id) else NAMES[id]


## Brings [param tile] up to date. True when it was worded again: a still one never is.
func show_on(tile: CampTile) -> bool:
	if tile.id == GREAT_WORK or Content.great_work_ids().has(tile.id):
		return _great_work(tile)
	match tile.id:
		CampStrip.DRAUGHT:
			return _draught(tile)
		GATHERING:
			return _gathering(tile)
		BOARD:
			return _board(tile)
		TRADER:
			return _trader(tile)
	return _workshop(tile)


## True while the thing called [param id] moves on by itself to an end: a batch, a trip,
## the trader's stay.
func runs(id: StringName) -> bool:
	if is_workshop(id):
		return _simulation.works.held(id) > 0
	if id == TRADER:
		return _simulation.trader.is_here()
	if id == GATHERING:
		for hero: Hero in _simulation.party.bench:
			if _simulation.gathering.state_of(hero.id) == Gathering.State.OUT:
				return true
	return false


## The great work its one tile speaks of: the first whose next stage can be paid for, else the
## first seen and not finished, else the first seen; the first of all before any is.
static func great_work(works: Works) -> StringName:
	var ids: Array[StringName] = Content.great_work_ids()
	var unfinished: StringName = &""
	var seen: StringName = &""
	for id: StringName in ids:
		var def: GreatWorkDef = Content.great_work(id)
		if not GreatWorkPanel.seen(def, works):
			continue
		if works.can_raise(id):
			return id
		if unfinished == &"" and works.stage(id) < def.stages():
			unfinished = id
		if seen == &"":
			seen = id
	if unfinished != &"":
		return unfinished
	return seen if seen != &"" else ids[0]


## What the tile called [param id] speaks of now: itself, but for [constant GREAT_WORK].
func spoken_of(id: StringName) -> StringName:
	return great_work(_simulation.works) if id == GREAT_WORK else id


## Gives [param tile] its tip, [param after] added to its words: read as it shows, as the great
## works' tile changes what it speaks of.
func add_tip(tips: UiTip, tile: CampTile, after: String = "") -> void:
	var says: Callable = func() -> String: return _tip_of(tile.id) + after
	tips.attach(tile, says, func() -> String: return tile.title.text)


func _tip_of(id: StringName) -> String:
	var great: GreatWorkDef = Content.great_work(spoken_of(id))
	return tip(id) if great == null else GREAT_TIP % great.display_name


static func tip(id: StringName) -> String:
	if is_workshop(id):
		var works: String = Content.workshop(id).works
		return "%s one batch at a time, through whatever the party does." % works
	return TIPS[id]


func _workshop(tile: CampTile) -> bool:
	var works: Works = _simulation.works
	var id: StringName = tile.id
	var open: bool = _simulation.expedition.travel.is_open(Content.workshop(id).opened_by)
	var level: int = works.level(id)
	var share: float = CampProgress.batch(works, id)
	tile.fill(maxf(share, 0.0) if level > 0 else CampProgress.NONE, _lights[id])
	var can: bool = CampWaits.work_waits(_simulation, id)
	var held: int = works.held(id)
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(open)
	seen.see(level > 0)
	seen.see(can)
	seen.see(held > 0)
	var wanted: bool = MaterialRules.has_use(_simulation.works, Content.workshop(id).output)
	seen.see(wanted)
	seen.see(_minutes(works.ticks_left(id)))
	if not seen.changed():
		return false
	if held > 0:
		tile.word(_left(works.ticks_left(id)))
	elif level > 0:
		tile.word(WorkshopPanel.rest_word(wanted), can)
	elif open:
		tile.word("Build", can)
	else:
		tile.word(CampStrip.CLOSED, false, true)
	return true


func _draught(tile: CampTile) -> bool:
	var draughts: Draughts = _simulation.draughts
	var running: StringName = draughts.running()
	var share: float = CampProgress.draught(draughts)
	tile.fill(share, DraughtWords.colour_of(running) if running != &"" else UiColours.SOFT)
	var offered: bool = DraughtWords.offered(_simulation.works)
	var can: bool = CampWaits.work_waits(_simulation, tile.id)
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(running)
	seen.see(offered)
	seen.see(can)
	seen.see(DraughtWords.minutes_left(draughts.ticks_left()) if running != &"" else -1)
	if not seen.changed():
		return false
	if running != &"":
		tile.word(DraughtWords.left(draughts.ticks_left()))
	elif offered:
		tile.word("Pour" if can else "None", can)
	else:
		tile.word(CampStrip.CLOSED, false, true)
	return true


func _great_work(tile: CampTile) -> bool:
	var works: Works = _simulation.works
	var id: StringName = spoken_of(tile.id)
	var def: GreatWorkDef = Content.great_work(id)
	var open: bool = GreatWorkPanel.seen(def, works)
	var stage: int = works.stage(id)
	var held: int = works.material(def.material)
	var can: bool = CampWaits.work_waits(_simulation, id)
	tile.fill(CampProgress.stage(works, id) if open else CampProgress.NONE, UiColours.GOLD)
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(id)
	seen.see(open)
	seen.see(stage)
	seen.see(held)
	seen.see(can)
	if not seen.changed():
		return false
	WindowText.set_text(tile.title, NAMES[id])
	if not open:
		tile.word(CampStrip.CLOSED, false, true)
	elif stage >= def.stages():
		tile.word("Done")
	elif can:
		tile.word("Build", true)
	else:
		tile.word("%d / %d" % [held, def.stage_prices[stage]])
	return true


func _gathering(tile: CampTile) -> bool:
	var gathering: Gathering = _simulation.gathering
	var back: int = gathering.waiting()
	var soonest: int = -1
	for hero: Hero in _simulation.party.bench:
		if gathering.state_of(hero.id) != Gathering.State.OUT:
			continue
		if soonest < 0 or gathering.ticks_left(hero.id) < gathering.ticks_left(soonest):
			soonest = hero.id
	var benched: int = _simulation.party.bench.size()
	tile.fill(CampProgress.trip(gathering, soonest), UiColours.BONE)
	var left: int = gathering.ticks_left(soonest) if soonest >= 0 else 0
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(back)
	seen.see(benched)
	seen.see(_minutes(left) if soonest >= 0 else -1)
	if not seen.changed():
		return false
	if back > 0:
		tile.word("%d back" % back, true)
	elif soonest >= 0:
		tile.word(_left(left))
	elif benched > 0:
		tile.word("%d idle" % benched)
	else:
		tile.word("No one", false, true)
	return true


func _board(tile: CampTile) -> bool:
	var requests: Requests = _simulation.requests
	var open: bool = requests.is_open()
	var done: int = requests.waiting()
	var best: int = -1
	var share: float = CampProgress.NONE
	for place: int in Requests.PLACES:
		var id: StringName = requests.request_at(place)
		if not open or id == &"":
			continue
		var along: float = float(requests.progress_at(place)) / Content.request(id).count
		if along > share:
			share = along
			best = place
	tile.fill(minf(share, 1.0), UiColours.GOLD if done > 0 else UiColours.BONE)
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(open)
	seen.see(done)
	seen.see(requests.request_at(best) if best >= 0 else &"")
	seen.see(requests.progress_at(best) if best >= 0 else -1)
	if not seen.changed():
		return false
	if not open:
		tile.word(CampStrip.CLOSED, false, true)
	elif done > 0:
		tile.word("%d done" % done, true)
	elif best >= 0:
		var count: int = Content.request(requests.request_at(best)).count
		tile.word("%d / %d" % [requests.progress_at(best), count])
	else:
		tile.word("None")
	return true


func _trader(tile: CampTile) -> bool:
	var trader: Trader = _simulation.trader
	var here: bool = trader.is_here()
	tile.fill(TradeWords.time_share(trader) if here else CampProgress.NONE, CampTrader.LIGHT)
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(here)
	seen.see(_minutes(trader.ticks_left()))
	if not seen.changed():
		return false
	tile.word(_left(trader.ticks_left()) if here else "Away")
	return true


static func _left(ticks: int) -> String:
	return UiFormat.duration(GamePace.real_of_ticks(ticks), true)


## What [method _left] reads for [param ticks], as a number.
static func _minutes(ticks: int) -> int:
	return UiFormat.minutes_up(GamePace.real_of_ticks(ticks))
