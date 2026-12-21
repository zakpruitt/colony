class_name CampScene
extends Control
## The Camp window's scene: the camp at the labyrinth's mouth under a dusk sky, the fire burning
## and the benched heroes standing at it as the game's own figures, alive.
##
## It is drawn on a grid of [constant SCALE] UI pixels to a sprite pixel. The ground line stands
## [constant GROUND_RISE] above the scene's foot, so a taller scene shows more sky. Its backdrop
## (the sky in bands, the stars, the far ridge, the cliff with the labyrinth's mouth, the ground
## and the fire's warm pool on it) is this control's own drawing, painted again only when its size
## changes ([method _draw]). Over it stand the tents, the bedrolls and the fire, from the game's
## sheets, and the figures, each at its spot of [CampSpots].
##
## Each hero of [member Party.bench], in its order, up to four, stands at [code]seat_0[/code] to
## [code]seat_3[/code] facing the fire, made as the Looks page makes its figure, with its class's
## name under it in its colour; [method refresh] seats them again when the bench or what one wears
## changes. Only [method advance] moves anything: the figures at [constant CALM] of the game's
## pace and the flame at [constant AmbienceLevel.FLAME_RATE] frames a second. The window calls it
## only while open, and the figures take no time of their own. Pointing at a figure tips its class,
## level and where it is; clicking it says [signal hero_picked]. Nothing else takes the mouse.

## A benched hero's figure was clicked.
signal hero_picked(hero_id: int)

## UI pixels to a sprite pixel.
const SCALE: float = 2.0
## The share of the game's pace the figures move at.
const CALM: float = 0.6
## The scene's least and greatest height, in UI pixels.
const LEAST_TALL: float = 120.0
const MOST_TALL: float = 232.0
## UI pixels from the scene's foot up to the ground line: room for two lines of names.
const GROUND_RISE: float = 32.0
## The most heroes standing at the fire.
const SEATS: int = 4
## UI pixels between the feet and the first line of names.
const NAME_GAP: float = 4.0
## A figure's box for the mouse, in sprite pixels: as wide as a seat's room, as tall as a hero.
const FIGURE_BOX: Vector2 = Vector2(18, 30)
## The words under a figure's tip.
const AT_CAMP: String = "At Camp"
## The sentence at the scene's top left.
const PARTY_LINE: String = "The party is in %s"
## UI pixels the party's line stands in from the scene's top left.
const LINE_INSET: Vector2 = Vector2(6, 4)
## A name, not words a player reads: the help's check of window names reads every plain string.
const TENT_SHEET: StringName = &"res://assets/sprites/props/camp.png"
const FIRE_SHEET: StringName = &"res://assets/sprites/ambience/campfire.png"
const BED_SHEET: StringName = &"res://assets/sprites/ambience/bedroll.png"
const FLAMES: Array[StringName] = [&"flame_0", &"flame_1", &"flame_2", &"flame_3"]

## The things the colony's upgrades stand as, under everything else the scene shows.
var things: CampThings
## The benched heroes' figures, in seat order.
var figures: Array[CharacterSprite] = []
## The id of the hero standing at each seat, in seat order.
var seated: Array[int] = []
## The tents, left then right; a bedroll by each; the fire's logs and its flame.
var tents: Array[Sprite2D] = []
var bedrolls: Array[Sprite2D] = []
var logs: Sprite2D
var flame: Sprite2D
## Under each seat, its hero's class name; over each, the box that answers the mouse.
var names: Array[Label] = []
var figure_boxes: Array[Control] = []
## The sentence saying where the party is.
var party_line: Label
## How many times the backdrop was painted, and what it painted last, in order: each rect in UI
## pixels and its colour.
var backdrops: int = 0
var painted: Array[Rect2] = []
var painted_colours: Array[Color] = []

var _simulation: Simulation
var _looks: HeroLooks
var _flames: Array[Texture2D] = []
var _flame_frame: int = 0
var _time: float = 0.0
## Each seated figure's extras, which take no time of their own here: blinks and a drone
## ([HeroLife]), sparks ([HeroSparks]) and a ribbon ([HeroCloth]).
var _extras: Array[Node] = []
var _bench_seen := ShownValues.new()
var _line_seen := ShownValues.new()


func _init() -> void:
	name = "CampScene"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Call once. [param world] may be null: the figures wear nothing then.
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	if world != null:
		_looks = world.looks
	things = CampThings.new()
	add_child(things)
	things.setup(simulation, self)
	var tent: PixelSheet = PixelSheet.load_sheet(String(TENT_SHEET))
	var beds: PixelSheet = PixelSheet.load_sheet(String(BED_SHEET))
	var fire: PixelSheet = PixelSheet.load_sheet(String(FIRE_SHEET))
	for side: String in ["Left", "Right"]:
		var made: Sprite2D = _sprite(tent, &"tent", "Tent" + side)
		made.flip_h = side == "Right"
		tents.append(made)
	var rolls: Array = _parts_of(BED_SHEET)
	for side: String in ["Left", "Right"]:
		var roll: StringName = StringName(str(rolls[bedrolls.size() % rolls.size()]))
		bedrolls.append(_sprite(beds, roll, "Bedroll" + side))
	logs = _sprite(fire, &"logs", "Logs")
	for part: StringName in FLAMES:
		_flames.append(fire.part(part))
	flame = _sprite(fire, FLAMES[0], "Flame")
	for seat: int in SEATS:
		var label: Label = WindowText.label("Name%d" % seat, "", UiColours.BONE)
		label.visible = false
		names.append(label)
		add_child(label)
		var box := Control.new()
		box.name = "Figure%d" % seat
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.visible = false
		box.gui_input.connect(_on_box_input.bind(seat))
		figure_boxes.append(box)
		add_child(box)
	party_line = WindowText.label("PartyLine", "", UiColours.SOFT)
	party_line.position = LINE_INSET
	add_child(party_line)
	resized.connect(_place_all)


## Gives each figure's box its tip: the hero's class and level, and where it is.
func add_tips(tips: UiTip) -> void:
	for seat: int in SEATS:
		tips.attach(figure_boxes[seat], AT_CAMP, _tip_title.bind(seat))
	things.add_tips(tips)


## Seats the bench as it is now and rewords the party's line; cheap when neither changed.
func refresh() -> void:
	if _simulation == null:
		return
	things.refresh()
	var bench: Array[Hero] = _simulation.party.bench
	_bench_seen.begin()
	for i: int in mini(bench.size(), SEATS):
		var hero: Hero = bench[i]
		_bench_seen.see(hero.id)
		_bench_seen.see(hero.class_id)
		_bench_seen.see(_skin(hero.class_id))
		_bench_seen.see(_colourway(hero.class_id))
		_bench_seen.see(_hat(hero.class_id))
		_bench_seen.see(_effect(hero.class_id))
	if _bench_seen.changed():
		_seat(bench)
	var expedition: Expedition = _simulation.expedition
	_line_seen.begin()
	_line_seen.see(expedition.place)
	_line_seen.see(expedition.depth)
	if _line_seen.changed():
		WindowText.set_text(party_line, PARTY_LINE % PlaceText.here(_simulation, expedition.depth))


## Moves the figures and the flame on by delta seconds. The window calls it only while open.
func advance(delta: float) -> void:
	_time += delta
	things.advance(delta)
	var frame: int = floori(_time * AmbienceLevel.FLAME_RATE) % _flames.size()
	if frame != _flame_frame:
		_flame_frame = frame
		flame.texture = _flames[frame]
	var calm: float = delta * CALM
	for figure: CharacterSprite in figures:
		figure.advance(calm)
	for extra: Node in _extras:
		if extra is HeroLife:
			(extra as HeroLife).advance(calm)
		elif extra is HeroSparks:
			(extra as HeroSparks).advance(calm)
		elif extra is HeroCloth:
			(extra as HeroCloth).step(calm)


## Where spot stands in the scene, in its own UI pixels: the feet of what stands there.
func place_of(spot: StringName) -> Vector2:
	return Vector2(floorf(size.x / 2.0) + CampSpots.at(spot) * SCALE, _ground())


## The hero at seat [param seat], or null.
func hero_at(seat: int) -> Hero:
	if seat < 0 or seat >= seated.size() or _simulation == null:
		return null
	return _simulation.party.hero(seated[seat])


# --- Seating ---------------------------------------------------------------------


## Makes the figures of [param bench]'s first four again, each at its seat.
func _seat(bench: Array[Hero]) -> void:
	for figure: CharacterSprite in figures:
		figure.free()
	figures.clear()
	seated.clear()
	_extras.clear()
	for i: int in mini(bench.size(), SEATS):
		var figure: CharacterSprite = _figure_of(bench[i], i)
		if figure == null:
			continue
		figures.append(figure)
		seated.append(bench[i].id)
		add_child(figure)
		_collect_extras(figure)
		figure.play_idle()
	# Names and boxes stand over every figure.
	for seat: int in SEATS:
		move_child(names[seat], -1)
	for seat: int in SEATS:
		move_child(figure_boxes[seat], -1)
	_place_all()


## [param hero]'s figure at seat [param seat], dressed as its class is, facing the fire; null
## when its class has no sheet.
func _figure_of(hero: Hero, seat: int) -> CharacterSprite:
	var skin: StringName = _skin(hero.class_id)
	var sheet: String = HeroLooks.sheet_for(hero.class_id, skin)
	if not ResourceLoader.exists(sheet):
		return null
	var figure: CharacterSprite = CharacterSprite.create(sheet)
	if figure == null:
		return null
	figure.name = "Seat%d" % seat
	figure.scale = Vector2(SCALE, SCALE)
	figure.set_facing(1 if seat < SEATS / 2 else -1)
	# The world draws a Deepglow figure above its darkness; here it keeps the scene's order, its
	# ribbon first so it trails behind.
	figure.z_index = 0
	figure.z_as_relative = true
	for child: Node in figure.get_children():
		if child is HeroCloth:
			(child as HeroCloth).z_index = 0
			(child as HeroCloth).z_as_relative = true
			figure.move_child(child, 0)
		elif child is HeroSparks:
			var spark_look: ShaderMaterial = (child as HeroSparks).material as ShaderMaterial
			spark_look.set_shader_parameter(HeroMaterial.PIXEL, SCALE)
	HeroMaterial.scale_to(figure, SCALE)
	figure.look.skin = skin
	figure.look.colourway = _colourway(hero.class_id)
	figure.look.hat = _hat(hero.class_id)
	figure.look.beat = HeroEffects.beat_of(seat)
	figure.look.effect = _effect(hero.class_id)
	# Only advance moves it, so a closed Camp costs nothing.
	figure.process_mode = Node.PROCESS_MODE_DISABLED
	return figure


func _collect_extras(figure: CharacterSprite) -> void:
	var found: Array[Node] = figure.get_children()
	var mirror: Node = figure.get_node_or_null(^"Mirror")
	if mirror != null:
		found.append_array(mirror.get_children())
	for node: Node in found:
		if node is HeroLife or node is HeroSparks or node is HeroCloth:
			_extras.append(node)


## Stands every prop and figure at its spot, each name under its figure and each box over it.
func _place_all() -> void:
	if tents.is_empty():
		return
	tents[0].position = place_of(&"tent_left")
	tents[1].position = place_of(&"tent_right")
	bedrolls[0].position = place_of(&"bedroll_left")
	bedrolls[1].position = place_of(&"bedroll_right")
	logs.position = place_of(&"fire")
	flame.position = place_of(&"fire")
	for seat: int in SEATS:
		var shown: bool = seat < figures.size()
		names[seat].visible = shown
		figure_boxes[seat].visible = shown
		if not shown:
			continue
		var feet: Vector2 = place_of(StringName("seat_%d" % seat))
		figures[seat].position = feet
		var hero: Hero = hero_at(seat)
		WindowText.set_text(names[seat], hero.def().display_name)
		WindowText.set_colour(names[seat], ClassTint.of(hero))
		# The inner two names on the first line, the outer two under them: neighbours never meet.
		var outer: bool = seat == 0 or seat == SEATS - 1
		var below: float = feet.y + SCALE + NAME_GAP + (float(UiText.LINE_HEIGHT) if outer else 0.0)
		names[seat].position = Vector2(floorf(feet.x - WindowText.ink(names[seat]) / 2.0), below)
		var box := Rect2(
			feet.x - FIGURE_BOX.x * SCALE / 2.0,
			feet.y - FIGURE_BOX.y * SCALE,
			FIGURE_BOX.x * SCALE,
			(FIGURE_BOX.y + 1.0) * SCALE
		)
		figure_boxes[seat].position = box.position
		figure_boxes[seat].size = box.size


## A sprite of [param sheet]'s [param part], standing with the sheet's pivot at its position, at
## [constant SCALE], added to the scene.
## The part names the sheet at [param png_path] lists, in its order: the bedrolls are told
## apart by their place in the sheet, not by the names of their colours.
static func _parts_of(png_path: StringName) -> Array:
	var listed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(String(png_path).get_basename() + ".json")
	)
	if listed is Dictionary and (listed as Dictionary).get("parts", null) is Array:
		return (listed as Dictionary)["parts"]
	push_error("CampScene: %s lists no parts" % png_path)
	return [&""]


func _sprite(sheet: PixelSheet, part: StringName, node_name: String) -> Sprite2D:
	var made := Sprite2D.new()
	made.name = node_name
	made.texture = sheet.part(part)
	made.centered = false
	made.offset = -Vector2(sheet.pivot)
	made.scale = Vector2(SCALE, SCALE)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(made)
	return made


func _on_box_input(event: InputEvent, seat: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if seat < seated.size():
		hero_picked.emit(seated[seat])
		accept_event()


func _tip_title(seat: int) -> String:
	var hero: Hero = hero_at(seat)
	if hero == null:
		return ""
	return "%s, level %d" % [hero.def().display_name, hero.level]


func _skin(class_id: StringName) -> StringName:
	return _looks.skin_of(class_id) if _looks != null else &""


func _colourway(class_id: StringName) -> StringName:
	return _looks.colourway_of(class_id) if _looks != null else &""


func _hat(class_id: StringName) -> StringName:
	return _looks.hat_of(class_id) if _looks != null else &""


func _effect(class_id: StringName) -> StringName:
	return _looks.effect_of(class_id) if _looks != null else &""


# --- The backdrop ------------------------------------------------------------------


## The ground line, in UI pixels from the scene's top, on the grid.
func _ground() -> float:
	return floorf((size.y - GROUND_RISE) / SCALE) * SCALE


func _draw() -> void:
	backdrops += 1
	painted.clear()
	painted_colours.clear()
	CampBackdrop.paint(self, size, _ground() / SCALE, floorf(size.x / 2.0) / SCALE)


## Paints a rect of the backdrop, given in sprite pixels, and records it.
func paint(x: float, y: float, wide: float, tall: float, colour: Color) -> void:
	var rect := Rect2(x * SCALE, y * SCALE, wide * SCALE, tall * SCALE)
	painted.append(rect)
	painted_colours.append(colour)
	draw_rect(rect, colour)
