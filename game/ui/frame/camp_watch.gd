class_name CampWatch
extends FramePiece
## What the Camp has running, on the frame of the screen under the goals: a [CampTile] for each
## batch and trip under way and the trader while he is here, with its bar, and for each thing
## that waits for the player, in gold. They stand two to a line; one whose words need more than
## half has a line to itself. A click on one opens the Camp at what it speaks of
## ([signal picked]). The draught has its own mark ([DraughtMark]), and what only stands (a
## request part done, the Beacon short of firebrick) is left to the Camp. A thing to build that
## the goals above already ask for has no tile.
##
## Hidden while nothing runs or waits, with the goals ([kbd]G[/kbd]), and while the Camp is open,
## whose tabs and tiles say the same.

## The Camp is asked for [param thing], as [method ShopWindow.show_thing] takes it.
signal picked(thing: StringName)

const SHOWN: Array[StringName] = [
	&"kiln",
	&"apothecary",
	CampReadings.GREAT_WORK,
	CampReadings.GATHERING,
	CampReadings.BOARD,
	CampReadings.TRADER
]
const ACROSS: int = 2
const GAP: float = 2.0
## Seconds between two looks at the simulation: what it shows is told by the minute.
const LOOK_EVERY: float = 0.25

var tiles: Array[CampTile] = []
## How many times a tile was worded: a still frame adds none.
var worded: int = 0

var _simulation: Simulation
var _goals: Goals
var _shop: ShopWindow
var _readings: CampReadings
var _since: float = 0.0
## The tick last looked at: nothing it shows moves without one. -1 to look whatever the tick.
var _seen_tick: int = -1
var _wide: float = GoalsView.MIN_WIDTH


func _init() -> void:
	name = "CampWatch"
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for id: StringName in SHOWN:
		var tile := CampTile.new(id, CampReadings.name_of(id))
		tile.visible = false
		tile.pressed.connect(_on_pressed.bind(id))
		add_child(tile)
		tiles.append(tile)


## Call once: the plate watches [param simulation], and hides with [param goals] and while
## [param shop] is open.
func setup(simulation: Simulation, goals: Goals, shop: ShopWindow) -> void:
	_simulation = simulation
	_goals = goals
	_shop = shop
	_readings = CampReadings.new(simulation)
	refresh()


func _on_pressed(id: StringName) -> void:
	picked.emit(_readings.spoken_of(id))


func tile_of(id: StringName) -> CampTile:
	return tiles[SHOWN.find(id)]


func advance(delta: float) -> void:
	if not _has_room():
		visible = false
		_since = LOOK_EVERY  # out of sight it looks at nothing, and at once when it is back
		_seen_tick = -1
		return
	_since += delta
	if _since >= LOOK_EVERY and _simulation.tick != _seen_tick:
		refresh()


func catch_up() -> void:
	refresh()


## As wide as [param width], the column's; shown again only on a change.
func match_width(width: float) -> void:
	if width != _wide:
		_wide = width
		refresh()


## Shows what runs and what waits as the simulation has them now.
func refresh() -> void:
	if _simulation == null or not _has_room():
		return
	_since = 0.0
	_seen_tick = _simulation.tick
	_lay_out()  # a tile fills its bar by the pixel, so it has its width first
	for tile: CampTile in tiles:
		if _readings.show_on(tile):
			worded += 1
		var shown: bool = _readings.runs(tile.id) or (tile.waits and not _said_above(tile.id))
		if tile.visible != shown:
			tile.visible = shown
	_lay_out()
	visible = size.y > 0.0


func add_tips(tips: UiTip) -> void:
	for tile: CampTile in tiles:
		_readings.add_tip(tips, tile, " Click to open the Camp there.")


## True while the goals are shown and the Camp is closed.
func _has_room() -> bool:
	return _goals.is_shown() and not _shop.is_open()


## True when a goal showing asks to build what the tile [param id] would: a workshop's first level
## or a great work's next stage, now to be paid for.
func _said_above(id: StringName) -> bool:
	var work: StringName = _readings.spoken_of(id)
	for i: int in _goals.count():
		var goal: Goals.Goal = _goals.goal_at(i)
		if goal.work != work or goal.celebrate > 0.0 or not CampGoal.is_payable(goal):
			continue
		return goal.target == 1 or not CampReadings.is_workshop(id)
	return false


func _lay_out() -> void:
	var each: float = floorf((_wide - GAP * (ACROSS - 1)) / ACROSS)
	var lines: int = 0
	var across: int = ACROSS  # how many of the line are taken: none is begun yet
	for tile: CampTile in tiles:
		var alone: bool = tile.needed_width() > each
		var room := Vector2(_wide if alone else each, CampTile.TALL)
		if tile.size != room:
			tile.size = room
		if not tile.visible:
			continue
		if alone or across == ACROSS:
			lines += 1
			across = 0
		var place := Vector2(across * (each + GAP), (lines - 1) * (CampTile.TALL + GAP))
		if tile.position != place:
			tile.position = place
		across = ACROSS if alone else across + 1
	var shape := Vector2(_wide, maxf(lines * (CampTile.TALL + GAP) - GAP, 0.0))
	if size != shape:
		size = shape
