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
## The tiles, in their order: as many as have room for their words.
const TILES: Array[StringName] = [&"kiln", &"apothecary", DRAUGHT, BEACON, GATHERING, BOARD]
const GAP: int = 4
## UI pixels across the button.
const BUTTON_WIDE: float = 92.0
const LOCKED: String = "Locked"
const BUTTON_TIPS: Dictionary[String, String] = {
	CampRound.COLLECT: "Collects every hero back from a trip and hands in every request done.",
	CampRound.AGAIN: "Sends each hero at Camp back on the trip it last came home from.",
}

## The tiles, in their order.
var tiles: Array[CampTile] = []
## The round's button.
var button: UiButton
var trips: CampRound
## How many times a tile was worded: a still frame adds none.
var worded: int = 0

var _simulation: Simulation
var _readings: CampReadings


func _init() -> void:
	name = "Strip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


func setup(simulation: Simulation) -> void:
	_simulation = simulation
	trips = CampRound.new(simulation)
	_readings = CampReadings.new(simulation)
	for id: StringName in TILES:
		_add(id, CampReadings.NAMES[id])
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
		tips.attach(tile, CampReadings.tip(tile.id), tile.title.text)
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
		if _readings.show_on(tile):
			worded += 1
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
