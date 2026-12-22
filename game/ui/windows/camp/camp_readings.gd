class_name CampReadings
extends RefCounted
## What a [CampTile] says of the thing it stands for, wherever it stands: its value, its bar,
## whether it waits for the player and its tooltip, read from the simulation. The Camp's strip
## ([CampStrip]) and the frame's [CampWatch] both word their tiles here.

## The trader's tile, which only the frame's watch has.
const TRADER: StringName = CampTrader.SPOT
const WORKSHOPS: Array[StringName] = [&"kiln", &"apothecary"]
const NAMES: Dictionary[StringName, String] = {
	&"kiln": "Kiln",
	&"apothecary": "Apothecary",
	CampStrip.DRAUGHT: "Draught",
	CampStrip.BEACON: "Beacon",
	CampStrip.GATHERING: "Gathering",
	CampStrip.BOARD: "Board",
	TRADER: "Trader",
}
const TIPS: Dictionary[StringName, String] = {
	CampStrip.DRAUGHT: "Tonics poured as a boon to the whole party. The bar is what is left of it.",
	CampStrip.BEACON: "The great work: what is in store against its next stage.",
	CampStrip.GATHERING: "Heroes sent from Camp to fetch what an area gives.",
	CampStrip.BOARD: "The request furthest along, or how many are done.",
	TRADER: "At the Camp with three offers. The bar is how long he stays.",
}

var _simulation: Simulation
var _lights: Dictionary[StringName, StringName] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation
	for id: StringName in WORKSHOPS:
		_lights[id] = CampProgress.light_of(Content.workshop(id))


## Brings [param tile] up to date. True when it was worded again: a still one never is.
func show_on(tile: CampTile) -> bool:
	match tile.id:
		CampStrip.DRAUGHT:
			return _draught(tile)
		CampStrip.BEACON:
			return _beacon(tile)
		CampStrip.GATHERING:
			return _gathering(tile)
		CampStrip.BOARD:
			return _board(tile)
		TRADER:
			return _trader(tile)
	return _workshop(tile)


## True while the thing called [param id] moves on by itself to an end: a batch, a trip,
## the trader's stay.
func runs(id: StringName) -> bool:
	if WORKSHOPS.has(id):
		return _simulation.works.held(id) > 0
	if id == TRADER:
		return _simulation.trader.is_here()
	if id == CampStrip.GATHERING:
		for hero: Hero in _simulation.party.bench:
			if _simulation.gathering.state_of(hero.id) == Gathering.State.OUT:
				return true
	return false


static func tip(id: StringName) -> String:
	if WORKSHOPS.has(id):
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
	var can: bool = works.can_queue(id) if level > 0 else works.can_build(id)
	var held: int = works.held(id)
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(open)
	seen.see(level > 0)
	seen.see(can)
	seen.see(held > 0)
	seen.see(CampStrip.minutes(works.ticks_left(id)))
	if not seen.changed():
		return false
	if held > 0:
		tile.word(_left(works.ticks_left(id)))
	elif level > 0:
		tile.word("Idle", can)
	elif open:
		tile.word("Build", can)
	else:
		tile.word(CampStrip.LOCKED, false, true)
	return true


func _draught(tile: CampTile) -> bool:
	var draughts: Draughts = _simulation.draughts
	var running: StringName = draughts.running()
	var share: float = CampProgress.draught(draughts)
	tile.fill(share, DraughtWords.colour_of(running) if running != &"" else UiColours.SOFT)
	var offered: bool = DraughtWords.offered(_simulation.works)
	var can: bool = DraughtWords.waits(_simulation)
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
		tile.word(CampStrip.LOCKED, false, true)
	return true


func _beacon(tile: CampTile) -> bool:
	var works: Works = _simulation.works
	var def: GreatWorkDef = Content.great_work(CampStrip.BEACON)
	var open: bool = GreatWorkPanel.seen(def, works)
	var stage: int = works.stage(CampStrip.BEACON)
	var held: int = works.material(def.material)
	var can: bool = works.can_raise(CampStrip.BEACON)
	tile.fill(
		CampProgress.stage(works, CampStrip.BEACON) if open else CampProgress.NONE, UiColours.GOLD
	)
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(open)
	seen.see(stage)
	seen.see(held)
	seen.see(can)
	if not seen.changed():
		return false
	if not open:
		tile.word(CampStrip.LOCKED, false, true)
	elif stage >= def.stages():
		tile.word("Lit")
	elif can:
		tile.word("Raise", true)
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
	seen.see(CampStrip.minutes(left) if soonest >= 0 else -1)
	if not seen.changed():
		return false
	if back > 0:
		tile.word("%d back" % back, true)
	elif soonest >= 0:
		tile.word(_left(left))
	elif benched > 0:
		tile.word("%d at Camp" % benched)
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
		tile.word(CampStrip.LOCKED, false, true)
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
	seen.see(CampStrip.minutes(trader.ticks_left()))
	if not seen.changed():
		return false
	tile.word(_left(trader.ticks_left()) if here else "Away")
	return true


static func _left(ticks: int) -> String:
	return UiFormat.hours_minutes(GamePace.real_of_ticks(ticks))
