class_name TripPanel
extends VBoxContainer
## The sending panel on the Heroes tab ([RosterTab]), under the bench's cards while a benched
## hero's [code]Send[/code] is pressed: a heading ([code]Send the Ranger to gather[/code]), a
## button for each open area in [method Content.area_ids] order with its resource's icon and its
## name (one chosen, lit), and a row for each trip in [method Content.trip_ids] order: its name,
## its length in real time ([code]2 h[/code]), what this hero would bring back of the chosen
## area's resource ([code]about 60 clay[/code], [method Gathering.haul_for]) and a
## [code]Send[/code] button, which says [signal sent]. It asks the simulation for nothing itself.
##
## Its statics word a trip for the card, the camp and their tips, the one place each is worked
## out.

## A row's Send was pressed: send [param hero_id] to [param area_id] on [param trip_id].
signal sent(hero_id: int, area_id: StringName, trip_id: StringName)

const HEADING: String = "Send the %s to gather"
const SEND: String = "Send"
## UI pixels between the panel's parts, between its area buttons and between a row's parts.
const SEPARATION: int = 4
const AREA_GAP: int = 4
const COLUMN_GAP: int = 12
## UI pixels an area button gives its icon beside its words.
const ICON_ROOM: float = 12.0

## The area buttons, one an open area; the chosen one is lit.
var area_buttons: Array[UiButton] = []
## One a trip, in [method Content.trip_ids] order.
var send_buttons: Array[UiButton] = []
var haul_labels: Array[Label] = []
var heading: Label

## The hero being sent, the areas its buttons are for, the area chosen, and each trip's haul.
var _hero_id: int = -1
var _areas: Array[StringName] = []
var _area: StringName = &""
var _hauls: Array[int] = []
var _trips: Array[StringName] = []
var _area_row: HBoxContainer
var _rows: GridContainer


func _init() -> void:
	name = "TripPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_constant_override(&"separation", SEPARATION)
	heading = WindowText.label("Heading", "", UiColours.BONE, true)
	add_child(heading)
	_area_row = HBoxContainer.new()
	_area_row.name = "Areas"
	_area_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area_row.add_theme_constant_override(&"separation", AREA_GAP)
	add_child(_area_row)
	_rows = GridContainer.new()
	_rows.name = "Trips"
	_rows.columns = 4
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override(&"h_separation", COLUMN_GAP)
	_rows.add_theme_constant_override(&"v_separation", 2)
	add_child(_rows)


## Shows the panel for [param hero], with the areas [param simulation] has open and its trips,
## the first area chosen.
func show_for(hero: Hero, simulation: Simulation) -> void:
	_hero_id = hero.id
	WindowText.set_text(heading, HEADING % hero.def().display_name)
	_clear(_area_row)
	_clear(_rows)
	area_buttons.clear()
	send_buttons.clear()
	haul_labels.clear()
	_areas.clear()
	_hauls.clear()
	_trips = Content.trip_ids()
	for area_id: StringName in Content.area_ids():
		if not simulation.expedition.travel.is_open(area_id):
			continue
		var button: UiButton = WindowText.button("Area_%s" % area_id, PlaceText.area_name(area_id))
		button.icon = ResourceIcon.texture(Content.area(area_id).resource)
		button.custom_minimum_size.x += ICON_ROOM
		button.pressed.connect(choose_area.bind(area_id))
		_area_row.add_child(button)
		area_buttons.append(button)
		_areas.append(area_id)
	for trip_id: StringName in _trips:
		var def: TripDef = Content.trip(trip_id)
		_rows.add_child(WindowText.label("Name_%s" % trip_id, def.display_name, UiColours.BONE))
		_rows.add_child(WindowText.label("Length_%s" % trip_id, length_text(def), UiColours.SOFT))
		var haul: Label = WindowText.label("Haul_%s" % trip_id, "", UiColours.SOFT)
		_rows.add_child(haul)
		haul_labels.append(haul)
		_hauls.append(simulation.gathering.haul_for(hero.id, trip_id))
		var send: UiButton = WindowText.button("Send_%s" % trip_id, SEND)
		send.pressed.connect(_send.bind(trip_id))
		_rows.add_child(send)
		send_buttons.append(send)
	visible = true
	choose_area(_areas[0] if not _areas.is_empty() else &"")


## Chooses area [param area_id]: its button is lit and the hauls name its resource.
func choose_area(area_id: StringName) -> void:
	_area = area_id
	for i: int in area_buttons.size():
		area_buttons[i].lit = _areas[i] == area_id
	var def: AreaDef = Content.area(area_id)
	for i: int in haul_labels.size():
		var noun: String = ResourceIcon.named(def.resource, _hauls[i]) if def != null else ""
		WindowText.set_text(haul_labels[i], "about %d %s" % [_hauls[i], noun])


## A trip's length in real time: [code]2 h[/code] for whole hours, else [code]1:30 h[/code].
static func length_text(def: TripDef) -> String:
	var seconds: float = GamePace.real(def.game_minutes * 60.0)
	if is_zero_approx(fmod(seconds, 3600.0)):
		return "%d h" % roundi(seconds / 3600.0)
	return "%s h" % UiFormat.hours_minutes(seconds)


## Real seconds until hero [param hero_id] of [param simulation] is back; 0 with no trip out.
static func seconds_left(simulation: Simulation, hero_id: int) -> float:
	return GamePace.real_of_ticks(simulation.gathering.ticks_left(hero_id))


## What hero [param hero_id] would bring if called home now: the haul cut to the share of the
## trip it has been out, as [method Gathering.call_home] cuts it.
static func called_haul(simulation: Simulation, hero_id: int) -> int:
	var def: TripDef = Content.trip(simulation.gathering.trip_of(hero_id))
	if def == null:
		return 0
	var length: int = maxi(def.ticks(), 1)
	var gone: int = clampi(length - simulation.gathering.ticks_left(hero_id), 0, length)
	return simulation.gathering.haul_of(hero_id) * gone / length


## [param count] of the resource of hero [param hero_id]'s trip's area: [code]60 clay[/code].
static func haul_text(simulation: Simulation, hero_id: int, count: int) -> String:
	var area: AreaDef = Content.area(simulation.gathering.area_of(hero_id))
	var noun: String = ResourceIcon.named(area.resource, count) if area != null else ""
	return "%d %s" % [count, noun]


func _send(trip_id: StringName) -> void:
	if _area != &"" and _hero_id >= 0:
		sent.emit(_hero_id, _area, trip_id)


static func _clear(holder: Control) -> void:
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
