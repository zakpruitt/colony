class_name CampStrip
extends HBoxContainer
## The row under the Camp's scene, on every tab: a [CampTile] for each thing the camp runs, so one
## look says what runs, how far along it is and what waits, and at its end the button that makes
## the round ([CampRound]).
##
## [method refresh], called every frame the Camp is open, words a tile only when what it says
## changed; a countdown is seen by the real minute and a bar by the pixel.

## A tile was clicked: [param tile_id] is a work's id, [constant GATHERING] or [constant BOARD].
signal picked(tile_id: StringName)

const DRAUGHT: StringName = DraughtsPanel.ID
const BEACON: StringName = CampBeacon.BEACON
const GATHERING: StringName = &"gathering"
const BOARD: StringName = &"board"
const GAP: int = 4
## UI pixels across the button.
const BUTTON_WIDE: float = 92.0
const LOCKED: String = "Locked"
const BUTTON_TIPS: Dictionary[String, String] = {
	CampRound.COLLECT: "Collects every hero back from a trip and hands in every request done.",
	CampRound.AGAIN: "Sends each hero at camp back on the trip it last came home from.",
}

## The tiles, in their order.
var tiles: Array[CampTile] = []
## The round's button.
var button: UiButton
var trips: CampRound
## How many times a tile was worded: a still frame adds none.
var worded: int = 0

var _simulation: Simulation
var _tips: Dictionary[StringName, String] = {}
var _lights: Dictionary[StringName, StringName] = {}


func _init() -> void:
	name = "Strip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


func setup(simulation: Simulation) -> void:
	_simulation = simulation
	trips = CampRound.new(simulation)
	_tips = {
		DRAUGHT: "Tonics poured as a boon to the whole party. The bar is what is left of it.",
		BEACON: "The great work: what is in store against its next stage.",
		GATHERING: "Heroes sent from camp to fetch what an area gives.",
		BOARD: "The request furthest along, or how many are done.",
	}
	for id: StringName in [&"kiln", &"apothecary"]:
		var def: WorkshopDef = Content.workshop(id)
		_lights[id] = CampProgress.light_of(def)
		_tips[id] = "%s one batch at a time, through whatever the party does." % def.works
		_add(id, def.display_name)
	_add(DRAUGHT, "Draught")
	_add(BEACON, "Beacon")
	_add(GATHERING, "Gathering")
	_add(BOARD, "Board")
	var holder := Control.new()
	holder.name = "Round"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(BUTTON_WIDE, CampTile.TALL)
	add_child(holder)
	button = UiButton.new(CampRound.COLLECT)
	button.name = "RoundButton"
	button.pressed.connect(trips.go)
	holder.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func add_tips(tips: UiTip) -> void:
	for tile: CampTile in tiles:
		tips.attach(tile, _tips[tile.id], tile.title.text)
	tips.attach(button, func() -> String: return BUTTON_TIPS[button.text])


func tile_of(id: StringName) -> CampTile:
	for tile: CampTile in tiles:
		if tile.id == id:
			return tile
	return null


## Brings every tile and the button up to date with the simulation.
func refresh() -> void:
	if _simulation == null:
		return
	for tile: CampTile in tiles:
		match tile.id:
			DRAUGHT:
				_draught(tile)
			BEACON:
				_beacon(tile)
			GATHERING:
				_gathering(tile)
			BOARD:
				_board(tile)
			_:
				_workshop(tile)
	var words: String = trips.words()
	if button.text != words:
		button.text = words
	button.offers = trips.waiting() > 0
	button.disabled = trips.waiting() == 0 and words == CampRound.COLLECT


## The minutes of real time in [param ticks], as a countdown is worded by.
static func minutes(ticks: int) -> int:
	return floori(GamePace.real_of_ticks(ticks) / 60.0)


func _add(id: StringName, called: String) -> void:
	var tile := CampTile.new(id, called)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.pressed.connect(picked.emit.bind(id))
	add_child(tile)
	tiles.append(tile)


func _workshop(tile: CampTile) -> void:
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
	seen.see(minutes(works.ticks_left(id)))
	if not seen.changed():
		return
	worded += 1
	if held > 0:
		tile.word(_left(works.ticks_left(id)))
	elif level > 0:
		tile.word("Idle", can)
	elif open:
		tile.word("Build", can)
	else:
		tile.word(LOCKED, false, true)


func _draught(tile: CampTile) -> void:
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
		return
	worded += 1
	if running != &"":
		tile.word(DraughtWords.left(draughts.ticks_left()))
	elif offered:
		tile.word("Pour" if can else "None", can)
	else:
		tile.word(LOCKED, false, true)


func _beacon(tile: CampTile) -> void:
	var works: Works = _simulation.works
	var def: GreatWorkDef = Content.great_work(BEACON)
	var open: bool = GreatWorkPanel.seen(def, works)
	var stage: int = works.stage(BEACON)
	var held: int = works.material(def.material)
	var can: bool = works.can_raise(BEACON)
	tile.fill(CampProgress.stage(works, BEACON) if open else CampProgress.NONE, UiColours.GOLD)
	var seen: ShownValues = tile.seen
	seen.begin()
	seen.see(open)
	seen.see(stage)
	seen.see(held)
	seen.see(can)
	if not seen.changed():
		return
	worded += 1
	if not open:
		tile.word(LOCKED, false, true)
	elif stage >= def.stages():
		tile.word("Lit")
	elif can:
		tile.word("Raise", true)
	else:
		tile.word("%d / %d" % [held, def.stage_prices[stage]])


func _gathering(tile: CampTile) -> void:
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
	seen.see(minutes(left) if soonest >= 0 else -1)
	if not seen.changed():
		return
	worded += 1
	if back > 0:
		tile.word("%d back" % back, true)
	elif soonest >= 0:
		tile.word(_left(left))
	elif benched > 0:
		tile.word("%d at camp" % benched)
	else:
		tile.word("No one", false, true)


func _board(tile: CampTile) -> void:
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
		return
	worded += 1
	if not open:
		tile.word(LOCKED, false, true)
	elif done > 0:
		tile.word("%d done" % done, true)
	elif best >= 0:
		var count: int = Content.request(requests.request_at(best)).count
		tile.word("%d / %d" % [requests.progress_at(best), count])
	else:
		tile.word("None")


static func _left(ticks: int) -> String:
	return UiFormat.hours_minutes(GamePace.real_of_ticks(ticks))
