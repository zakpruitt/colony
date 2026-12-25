class_name TripPanel
extends VBoxContainer
## The sending panel on the Heroes tab ([RosterTab]), under the bench's cards while a benched
## hero's [code]Gather[/code] is pressed: a heading ([code]Send the Ranger to gather[/code]), a
## button for each open area in [method Content.area_ids] order with its resource's icon and its
## name (one chosen, lit), and a row for each trip in [method Content.trip_ids] order: its name,
## its length in real time ([code]2 h[/code]), what this hero would bring back of the chosen
## area's resource ([code]about 60 clay[/code], [method Gathering.haul_for], its knack counted), a
## [code]Send[/code] button, which says [signal sent], and its chance of a find in
## [code]faint[/code] ([code]a find: 35%[/code]). It asks the simulation for nothing itself.
##
## The button of the area the hero's class has a knack for carries a small [code]gold[/code] star
## before its icon and says the knack in its tip ([method TripTale.knack_text]), and the panel opens
## on that area; while it is closed, or for a class with none, it opens on the first.
##
## Its statics word a trip for the card, the camp and their tips, the one place each is worked
## out; what a hero called home would bring is the simulation's ([method Gathering.called_haul]).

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
## The knack's star, a row of UI pixels to a string, and the room it takes before the icon.
const STAR: PackedStringArray = ["..#..", ".###.", "#####", ".###.", ".#.#."]
const STAR_ROOM: float = 8.0

## The area buttons, one an open area; the chosen one is lit.
var area_buttons: Array[UiButton] = []
## One a trip, in [method Content.trip_ids] order.
var send_buttons: Array[UiButton] = []
var haul_labels: Array[Label] = []
var chance_labels: Array[Label] = []
var heading: Label
## The place in [member area_buttons] of the button with the star, or -1; where the star was last
## drawn on it, in its own pixels, and in what colour.
var star_on: int = -1
var star_drawn: Rect2 = Rect2()
var star_colour: Color

## The hero being sent, the areas its buttons are for, the area chosen, and each trip's haul.
var _hero_id: int = -1
var _areas: Array[StringName] = []
var _area: StringName = &""
var _hauls: Array[int] = []
var _trips: Array[StringName] = []
## The trips the hauls are asked of, for the area chosen.
var _gathering: Gathering
var _tips: UiTip
var _area_row: HBoxContainer
var _rows: GridContainer


func _init() -> void:
	name = "TripPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_constant_override(&"separation", SEPARATION)
	# On one line with the areas: the small room has no height for a line more.
	var head := HBoxContainer.new()
	head.name = "Head"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", COLUMN_GAP)
	add_child(head)
	heading = WindowText.label("Heading", "", UiColours.BONE, true)
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(heading)
	_area_row = HBoxContainer.new()
	_area_row.name = "Areas"
	_area_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area_row.add_theme_constant_override(&"separation", AREA_GAP)
	head.add_child(_area_row)
	_rows = GridContainer.new()
	_rows.name = "Trips"
	_rows.columns = 5
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override(&"h_separation", COLUMN_GAP)
	_rows.add_theme_constant_override(&"v_separation", 2)
	add_child(_rows)


## Gives the star's button of each hero shown from now on its tip.
func add_tips(tips: UiTip) -> void:
	_tips = tips


## Shows the panel for [param hero], with the areas [param simulation] has open and its trips,
## its knack's area chosen, or the first while that is closed.
func show_for(hero: Hero, simulation: Simulation) -> void:
	_hero_id = hero.id
	_gathering = simulation.gathering
	WindowText.set_text(heading, HEADING % hero.def().display_name)
	_clear(_area_row)
	_clear(_rows)
	area_buttons.clear()
	send_buttons.clear()
	haul_labels.clear()
	chance_labels.clear()
	_areas.clear()
	_hauls.clear()
	_trips = Content.trip_ids()
	star_on = -1
	star_drawn = Rect2()
	var knack: StringName = hero.def().knack
	for area_id: StringName in Content.area_ids():
		if not simulation.expedition.travel.is_open(area_id):
			continue
		var button: UiButton = WindowText.button("Area_%s" % area_id, PlaceText.area_name(area_id))
		button.icon = ResourceIcon.texture(Content.area(area_id).resource)
		# A button sizes itself to its words as it readies: the icon's room is given after that.
		var wide: float = button.custom_minimum_size.x + ICON_ROOM
		button.ready.connect(func() -> void: button.custom_minimum_size.x = wide)
		if area_id == knack:
			star_on = area_buttons.size()
			button.ready.connect(_make_room_for_star.bind(button))
			button.draw.connect(_draw_star.bind(button))
			if _tips != null:
				_tips.attach(button, TripTale.knack_text(hero.def()))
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
		_hauls.append(0)
		var send: UiButton = WindowText.button("Send_%s" % trip_id, SEND)
		ButtonRoom.tighten(send, RosterCard.SWAP_PAD_Y)
		send.pressed.connect(_send.bind(trip_id))
		_rows.add_child(send)
		send_buttons.append(send)
		var chance: String = TripTale.chance_text(def.find_chance)
		var finds: Label = WindowText.label("Chance_%s" % trip_id, chance, UiColours.FAINT)
		_rows.add_child(finds)
		chance_labels.append(finds)
	visible = true
	var first: StringName = _areas[0] if not _areas.is_empty() else &""
	choose_area(knack if star_on >= 0 else first)


## Chooses area [param area_id]: its button is lit and the hauls name its resource.
func choose_area(area_id: StringName) -> void:
	_area = area_id
	for i: int in area_buttons.size():
		area_buttons[i].lit = _areas[i] == area_id
	var def: AreaDef = Content.area(area_id)
	for i: int in haul_labels.size():
		_hauls[i] = _gathering.haul_for(_hero_id, _trips[i], area_id) if _gathering != null else 0
		var noun: String = ResourceIcon.named(def.resource, _hauls[i]) if def != null else ""
		WindowText.set_text(haul_labels[i], "about %d %s" % [_hauls[i], noun])


## A trip's length in real time: [code]2 h[/code].
static func length_text(def: TripDef) -> String:
	return UiFormat.duration(GamePace.real(def.game_minutes * 60.0), false)


## Real seconds until hero [param hero_id] of [param simulation] is back; 0 with no trip out.
static func seconds_left(simulation: Simulation, hero_id: int) -> float:
	return GamePace.real_of_ticks(simulation.gathering.ticks_left(hero_id))


## [param count] of the resource of hero [param hero_id]'s trip's area: [code]60 clay[/code].
static func haul_text(simulation: Simulation, hero_id: int, count: int) -> String:
	var area: AreaDef = Content.area(simulation.gathering.area_of(hero_id))
	var noun: String = ResourceIcon.named(area.resource, count) if area != null else ""
	return "%d %s" % [count, noun]


## Gives [param button] room for the star before its icon: its icon and words start that much
## further in, and it is that much wider.
func _make_room_for_star(button: UiButton) -> void:
	var box: StyleBox = button.get_theme_stylebox(&"normal").duplicate() as StyleBox
	box.set_content_margin(SIDE_LEFT, box.get_margin(SIDE_LEFT) + STAR_ROOM)
	button.add_theme_stylebox_override(&"normal", box)
	button.custom_minimum_size.x += STAR_ROOM


## Paints the star on [param button], over its plate, in the room before its icon.
func _draw_star(button: UiButton) -> void:
	star_colour = UiColours.colour(UiColours.GOLD)
	var icon: Rect2 = button.icon_rect()
	var at := Vector2(
		icon.position.x - STAR_ROOM, floorf((button.size.y - STAR.size()) / 2.0) + button.sunk_drawn
	)
	for y: int in STAR.size():
		for x: int in STAR[y].length():
			if STAR[y][x] == "#":
				button.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), star_colour)
	star_drawn = Rect2(at, Vector2(STAR[0].length(), STAR.size()))


func _send(trip_id: StringName) -> void:
	if _area != &"" and _hero_id >= 0:
		sent.emit(_hero_id, _area, trip_id)


static func _clear(holder: Control) -> void:
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
