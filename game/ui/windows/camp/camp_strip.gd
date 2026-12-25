class_name CampStrip
extends HBoxContainer
## The Works tab's own row ([WorksTab]), over the panel of the work chosen: a [CampTile] for each
## work the tab can show, so one look says what each is at, how far along it is and what waits. A
## workshop has its tile from the first, a closed one [code]faint[/code]; the draughts and each
## great work once they can be seen.
##
## [method refresh], called every frame the tab shows, words a tile only when what it says
## changed; a countdown is seen by the real minute and a bar by the pixel.

## The Camp is asked, from outside it, for what a tile of the frame's [CampWatch] speaks of:
## [param tile_id] is a work's id, [constant DRAUGHT], [constant GATHERING], [constant BOARD] or
## [constant CampReadings.TRADER]. [constant BEACON] there is the one tile the great works share.
@warning_ignore("unused_signal")
signal picked(tile_id: StringName)
## The tile of work [param work_id] was clicked.
signal chose(work_id: StringName)

const DRAUGHT: StringName = DraughtsPanel.ID
const BEACON: StringName = CampBeacon.BEACON
const GATHERING: StringName = &"gathering"
const BOARD: StringName = &"board"
const GAP: int = 4
const CLOSED: String = "Closed"

## The tiles, in their order.
var tiles: Array[CampTile] = []
## How many times a tile was worded: a still frame adds none.
var worded: int = 0

var _readings: CampReadings


func _init() -> void:
	name = "Strip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


## Call once: a tile for each of [param works], together as wide as [param width]. A tile keeps
## its width however many show.
func setup(simulation: Simulation, works: Array[StringName], width: float) -> void:
	_readings = CampReadings.new(simulation, true)
	var wide: float = floorf((width - GAP * (works.size() - 1)) / works.size())
	for id: StringName in works:
		var tile := CampTile.new(id, CampReadings.NAMES[id], CampIcons.picture(id))
		tile.custom_minimum_size.x = wide
		tile.pressed.connect(chose.emit.bind(id))
		add_child(tile)
		tiles.append(tile)


func add_tips(tips: UiTip) -> void:
	for tile: CampTile in tiles:
		_readings.add_tip(tips, tile)


func tile_of(id: StringName) -> CampTile:
	for tile: CampTile in tiles:
		if tile.id == id:
			return tile
	return null


## Brings every tile up to date with the simulation, the one of [param chosen] lit.
func refresh(chosen: StringName) -> void:
	for tile: CampTile in tiles:
		if _readings.show_on(tile):
			worded += 1
		tile.lit = tile.id == chosen
		var shown: bool = not tile.locked or CampReadings.WORKSHOPS.has(tile.id)
		if tile.visible != shown:
			tile.visible = shown


## The whole minutes of real time in [param ticks].
static func minutes(ticks: int) -> int:
	return floori(GamePace.real_of_ticks(ticks) / 60.0)
