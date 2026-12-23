class_name CampStrip
extends HBoxContainer
## The row under the Camp's scene, on every tab: a [CampTile] for each thing the camp runs, so one
## look says what runs, how far along it is and what waits, and at its end the button that makes
## the round ([CampRound]). A tile comes once its thing can be used, the button with the first
## thing it could collect, and before any of them the strip is hidden.
##
## [method refresh], called every frame the Camp is open, words a tile only when what it says
## changed; a countdown is seen by the real minute and a bar by the pixel.

## A tile was clicked: [param tile_id] is a work's id, [constant GATHERING] or [constant BOARD].
signal picked(tile_id: StringName)
## The strip came or went: what shares its room is to be fitted again.
signal came_or_went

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
var _holder: Control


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
	var between := Control.new()
	between.name = "Between"
	between.mouse_filter = Control.MOUSE_FILTER_IGNORE
	between.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(between)
	_holder = Control.new()
	_holder.name = "Round"
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.custom_minimum_size = Vector2(BUTTON_WIDE, CampTile.TALL)
	add_child(_holder)
	button = UiButton.new(CampRound.COLLECT)
	button.name = "RoundButton"
	button.pressed.connect(trips.go)
	_holder.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func add_tips(tips: UiTip) -> void:
	for tile: CampTile in tiles:
		_readings.add_tip(tips, tile)
	tips.attach(button, func() -> String: return BUTTON_TIPS[button.text])


func tile_of(id: StringName) -> CampTile:
	for tile: CampTile in tiles:
		if tile.id == id:
			return tile
	return null


## Lights the tile of what the Camp shows on tab [param page], [param work] on the Works tab
## (any great work lights the one they share); none when no tile stands for it.
func light(page: ShopWindow.Page, work: StringName) -> void:
	var at: StringName = &""
	match page:
		ShopWindow.Page.HEROES:
			at = GATHERING
		ShopWindow.Page.REQUESTS:
			at = BOARD
		ShopWindow.Page.WORKS:
			at = BEACON if Content.great_work_ids().has(work) else work
	for tile: CampTile in tiles:
		tile.lit = tile.id == at


## The work the tile [param id] opens: its own, or the great work it speaks of now.
func work_of(id: StringName) -> StringName:
	return CampReadings.great_work(_simulation.works) if id == BEACON else id


## Brings every tile and the button up to date with the simulation.
func refresh() -> void:
	if _simulation == null:
		return
	for tile: CampTile in tiles:
		if _readings.show_on(tile):
			worded += 1
	_grow()
	var words: String = trips.words()
	if button.text != words:
		button.text = words
	button.offers = trips.waiting() > 0
	button.disabled = trips.waiting() == 0 and words == CampRound.COLLECT


## Shows the tiles that have come, and the button with the first hero or request.
func _grow() -> void:
	var missing: int = 0
	for tile: CampTile in tiles:
		_show(tile, not tile.locked)
		missing += int(tile.locked)
	_show(_holder, not tile_of(GATHERING).locked or not tile_of(BOARD).locked)
	var any: bool = missing < tiles.size()
	if visible != any:
		visible = any
		came_or_went.emit()


static func _show(part: Control, on: bool) -> void:
	if part.visible != on:
		part.visible = on


## UI pixels across a tile: its share of what the button leaves, however many show.
static func tile_wide() -> float:
	var gaps: float = GAP * (TILES.size() + 1.0)
	return floorf((ShopWindow.WIDE - BUTTON_WIDE - gaps) / TILES.size())


## The minutes of real time in [param ticks], as a countdown is worded by.
static func minutes(ticks: int) -> int:
	return floori(GamePace.real_of_ticks(ticks) / 60.0)


func _add(id: StringName, called: String) -> void:
	var tile := CampTile.new(id, called)
	tile.custom_minimum_size.x = tile_wide()
	tile.pressed.connect(picked.emit.bind(id))
	add_child(tile)
	tiles.append(tile)
