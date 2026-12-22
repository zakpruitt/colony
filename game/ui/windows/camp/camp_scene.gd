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
##
## A benched hero out gathering ([Gathering]) keeps its seat but no figure stands there: a pennant
## does ([CampMark]), with the real time until it is back under it in [code]soft[/code] in place of
## its name. One back stands at its seat again with a sack at its feet, and what it brought under it
## in [code]gold[/code]. Their tips say where it is and when it is back, or what it brought and,
## under that, its trip's tale, which it also says in a bubble over its head ([member tales]). The
## words under a seat change only when they would read otherwise, once a real minute while a trip
## runs.
##
## The camp reaches [member reach] sprite pixels right of the fire; the cliff is its left end.
## When it reaches past the view, the view looks along it from [member pan] (0: the fire in the
## middle) by a drag, the wheel or the arrows at its edges ([CampPan], [member looking]), and
## everything stands at its spot less the pan ([method place_of]). The backdrop is painted again,
## and everything placed again, only on a frame the pan moved.

## A benched hero's figure was clicked.
signal hero_picked(hero_id: int)

## UI pixels to a sprite pixel.
const SCALE: float = 2.0
## The share of the game's pace the figures move at.
const CALM: float = 0.6
## The scene's least and greatest height, in UI pixels.
const LEAST_TALL: float = 120.0
const MOST_TALL: float = 204.0
## UI pixels from the scene's foot up to the ground line: room for two lines of names.
const GROUND_RISE: float = 32.0
## The most heroes standing at the fire.
const SEATS: int = 4
## Sprite pixels a sack stands from its hero's feet, toward the fire.
const SACK_STEP: float = 8.0
## The least width of an arrow at the scene's edge, in UI pixels.
const ARROW_WIDE: float = 18.0
## UI pixels between the feet and the first line of names.
const NAME_GAP: float = 4.0
## A figure's box for the mouse, in sprite pixels: as wide as a seat's room, as tall as a hero.
const FIGURE_BOX: Vector2 = Vector2(18, 30)
## Each seat's spot, by seat.
const SEAT_SPOTS: Array[StringName] = [&"seat_0", &"seat_1", &"seat_2", &"seat_3"]
## The words under a figure's tip.
const AT_CAMP: String = "At Camp"
## The sentence at the scene's top, beside the rank.
const PARTY_LINE: String = "The party is in %s"
## UI pixels the rank stands in from the scene's top left.
const LINE_INSET: Vector2 = Vector2(6, 4)
## A name, not words a player reads: the help's check of window names reads every plain string.
const TENT_SHEET: StringName = &"res://assets/sprites/props/camp.png"
const FIRE_SHEET: StringName = &"res://assets/sprites/ambience/campfire.png"
const BED_SHEET: StringName = &"res://assets/sprites/ambience/bedroll.png"
const FLAMES: Array[StringName] = [&"flame_0", &"flame_1", &"flame_2", &"flame_3"]

## The things the colony's upgrades stand as, under everything else the scene shows.
var things: CampThings
## Each workshop standing in the camp, by id, in [method Content.workshop_ids] order: over the
## things and under everything else.
var workshops: Dictionary[StringName, CampWorkshop] = {}
## The same workshops in the same order, to loop over without making an array a frame.
var workshop_list: Array[CampWorkshop] = []
## The kiln and its potter: [code]workshops[&"kiln"][/code].
var kiln: CampWorkshop
## The Beacon and its light, over the workshops and under everything else.
var beacon: CampBeacon
## The Elder Tree, right of the notice board, drawn with the Beacon.
var tree: CampTree
## The great works standing in the camp, in [method Content.great_work_ids] order.
var great_works: Array[CampGreatWork] = []
## The trophies of the guardians beaten, over the Beacon and under everything else.
var trophies: CampTrophies
## The notice board, over the trophies and under everything else.
var board: CampBoard
## The trader while he is here, over the board and under everything else.
var trader: CampTrader
## The bars at the foot of what runs, over the trader and under everything else.
var bars: CampBars
## The camp's rank, at the scene's top left, the party's line beside it.
var rank_plate: CampRankPlate
## What the heroes back from a trip say, over their heads.
var tales: CampTales
## What the heroes at the fire say to each other now and then, over their heads.
var talk: CampTalk
## The pets found and not going down, by the fire in front of the heroes.
var pets: CampPets
## The benched heroes' figures, in seat order; null at a seat whose hero is out gathering.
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
## The pennant standing at each seat whose hero is out, by seat; null where there is none.
var pennants: Array[Control] = []
## The sack at each seat whose hero is back, by seat; null where there is none.
var sacks: Array[Control] = []
## The sentence saying where the party is.
var party_line: Label
## How many times the backdrop was painted, and what it painted last, in order: each rect in UI
## pixels and its colour.
var backdrops: int = 0
var painted: Array[Rect2] = []
var painted_colours: Array[Color] = []
## Where each of [constant CampBackdrop.LAYERS] begins in [member painted], in that order: each
## ends where the next begins, the last at the end.
var painted_from: PackedInt32Array = PackedInt32Array()
## Sprite pixels right of the fire the camp reaches to; a test sets it and calls [method refresh].
var reach: float = CampSpots.REACH
## Sprite pixels the view's middle stands right of the fire.
var pan: float
## The arrows at the scene's edges, left then right.
var pan_arrows: Array[UiButton]
## What looks along the camp: the drag, the wheel, the arrows and the ease.
var looking: CampPan
## How many times everything was stood at its spot, and a seat's words worked out.
var placings: int = 0
var wordings: int = 0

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
var _trip_seen := ShownValues.new()
## What each seat was last made from.
var _seat_seen: Array[ShownValues] = []
## UI pixels each seat's name stands left of its feet, from its words' ink, and what a click on
## each seat does: made once, as a pan places and a box hears every frame.
var _name_left: PackedFloat32Array = PackedFloat32Array()
var _seat_picks: Array[Callable] = []
## The reach the room to pan was last worked out for.
var _reach_seen: float = -1.0


func _init() -> void:
	name = "CampScene"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	looking = CampPan.new(self)
	painted_from.resize(CampBackdrop.LAYERS.size())


## Call once. [param world] may be null: the figures wear nothing then.
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	if world != null:
		_looks = world.looks
	things = CampThings.new()
	add_child(things)
	things.setup(simulation, self)
	for id: StringName in Content.workshop_ids():
		if CampWorkshop.row_of(id) == null:
			continue
		var workshop := CampWorkshop.new()
		add_child(workshop)
		workshop.setup(simulation, world, self, id)
		workshops[id] = workshop
		workshop_list.append(workshop)
	kiln = workshops.get(CampWorkshop.KILN, null)
	beacon = CampBeacon.new()
	tree = CampTree.new()
	great_works = [beacon, tree]
	for work: CampGreatWork in great_works:
		add_child(work)
		work.setup(simulation, self)
	trophies = CampTrophies.new()
	add_child(trophies)
	trophies.setup(simulation, self)
	board = CampBoard.new()
	add_child(board)
	board.setup(simulation, self)
	trader = CampTrader.new()
	add_child(trader)
	trader.setup(simulation, self)
	bars = CampBars.new()
	add_child(bars)
	bars.setup(simulation, self)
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
	_name_left.resize(SEATS)
	for seat: int in SEATS:
		_seat_picks.append(_pick_seat.bind(seat))
		pennants.append(null)
		sacks.append(null)
		_seat_seen.append(ShownValues.new())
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
	pets = CampPets.new()
	add_child(pets)
	pets.setup(simulation, self)
	tales = CampTales.new()
	add_child(tales)
	tales.setup(simulation, self)
	talk = CampTalk.new()
	add_child(talk)
	talk.setup(simulation, self)
	party_line = WindowText.label("PartyLine", "", UiColours.SOFT)
	party_line.position = LINE_INSET + Vector2(CampRankPlate.WIDE + 2.0 * LINE_INSET.x, 0)
	add_child(party_line)
	rank_plate = CampRankPlate.new()
	rank_plate.position = LINE_INSET  # over the hill of the mouth, where nothing tall is built
	add_child(rank_plate)
	rank_plate.setup(simulation)
	for side: int in [-1, 1]:
		var arrow := UiButton.new("<" if side < 0 else ">")
		arrow.name = "PanLeft" if side < 0 else "PanRight"
		arrow.quiet = true
		arrow.visible = false
		arrow.pressed.connect(_on_arrow.bind(side))
		pan_arrows.append(arrow)
		add_child(arrow)
	resized.connect(_on_resized)


## Gives each figure's box its tip: the hero's class and level, and where it is. The arrows'
## are given first: they stand over everything.
func add_tips(tips: UiTip) -> void:
	for arrow: UiButton in pan_arrows:
		tips.attach(arrow, CampPan.ARROW_TIP)
	rank_plate.add_tips(tips)
	pets.add_tips(tips)
	for seat: int in SEATS:
		tips.attach(figure_boxes[seat], _tip_text.bind(seat), _tip_title.bind(seat))
	for workshop: CampWorkshop in workshop_list:
		workshop.add_tips(tips)
	trader.add_tips(tips)
	for work: CampGreatWork in great_works:
		work.add_tips(tips)
	trophies.add_tips(tips)
	board.add_tips(tips)
	things.add_tips(tips)


## Seats the bench as it is now and rewords the party's line; cheap when neither changed.
func refresh() -> void:
	if _simulation == null:
		return
	things.refresh()
	for workshop: CampWorkshop in workshop_list:
		workshop.refresh()
	for work: CampGreatWork in great_works:
		work.refresh()
	trophies.refresh()
	board.refresh()
	trader.refresh()
	if reach != _reach_seen:
		_reach_seen = reach
		_room_changed()
	var bench: Array[Hero] = _simulation.party.bench
	var count: int = mini(bench.size(), SEATS)
	_bench_seen.begin()
	for i: int in count:
		_bench_seen.see(bench[i].id)
	var all: bool = _bench_seen.changed()
	if all:
		_clear_seats(bench, count)
	var made: bool = all
	for i: int in count:
		if _seat_changed(i, bench[i]) or all:
			_make_seat(i, bench[i])
			made = true
	if made:
		_extras.clear()
		for figure: CharacterSprite in figures:
			if figure != null:
				_collect_extras(figure)
		# Names and boxes stand over every figure.
		for seat: int in SEATS:
			move_child(names[seat], -1)
		for seat: int in SEATS:
			move_child(figure_boxes[seat], -1)
		move_child(pets, -1)
		move_child(tales, -1)
		move_child(talk, -1)
		for arrow: UiButton in pan_arrows:
			move_child(arrow, -1)
		_place_all()
	_trip_seen.begin()
	for id: int in seated:
		match _trip_state(id):
			Gathering.State.OUT:
				_trip_seen.see(floori(TripPanel.seconds_left(_simulation, id) / 60.0))
			Gathering.State.BACK:
				_trip_seen.see(_simulation.gathering.haul_of(id))
			_:
				_trip_seen.see(-1)
	if _trip_seen.changed():
		_place_all()
	bars.refresh()
	tales.refresh()
	pets.refresh()
	var expedition: Expedition = _simulation.expedition
	_line_seen.begin()
	_line_seen.see(expedition.place)
	_line_seen.see(expedition.depth)
	if _line_seen.changed():
		WindowText.set_text(party_line, PARTY_LINE % PlaceText.here(_simulation, expedition.depth))


## Moves the figures and the flame on by delta seconds. The window calls it only while open.
func advance(delta: float) -> void:
	_time += delta
	if looking.advance(delta):
		_panned()
	things.advance(delta)
	for workshop: CampWorkshop in workshop_list:
		workshop.advance(delta)
	for work: CampGreatWork in great_works:
		work.advance(delta)
	trophies.advance(delta)
	board.advance(delta)
	trader.advance(delta)
	rank_plate.advance(delta)
	tales.advance(delta)
	talk.advance(delta)
	pets.advance(delta)
	var frame: int = floori(_time * AmbienceLevel.FLAME_RATE) % _flames.size()
	if frame != _flame_frame:
		_flame_frame = frame
		flame.texture = _flames[frame]
	var calm: float = delta * CALM
	for figure: CharacterSprite in figures:
		if figure != null:
			figure.advance(calm)
	for extra: Node in _extras:
		if extra is HeroLife:
			(extra as HeroLife).advance(calm)
		elif extra is HeroSparks:
			(extra as HeroSparks).advance(calm)
		elif extra is HeroCloth:
			(extra as HeroCloth).step(calm)


## Where spot stands in the scene, in its own UI pixels at the pan now: the feet of what stands
## there. What stands outside the view is clipped.
func place_of(spot: StringName) -> Vector2:
	return Vector2(floorf(size.x / 2.0) + (CampSpots.at(spot) - pan) * SCALE, _ground())


## The pan's greatest value for the scene's size now.
func pan_room() -> float:
	return looking.room()


## Eases the pan to [param to], held to its range.
func pan_to(to: float) -> void:
	looking.ease_to(to)


## Eases the pan so [param spot] stands in the view's middle; nothing when it is well in view,
## a workshop's whole room with it.
func show_spot(spot: StringName) -> void:
	looking.show_spot(spot, CampWorkshop.half_of(spot))


## The hero at seat [param seat], or null.
func hero_at(seat: int) -> Hero:
	if seat < 0 or seat >= seated.size() or _simulation == null:
		return null
	return _simulation.party.hero(seated[seat])


# --- Seating ---------------------------------------------------------------------


## Takes every seat away and seats the ids of [param bench]'s first [param count], with no
## figure yet.
func _clear_seats(bench: Array[Hero], count: int) -> void:
	for seat: int in SEATS:
		_free_seat(seat)
	figures.clear()
	figures.resize(count)
	seated.clear()
	for i: int in count:
		seated.append(bench[i].id)


## True when what seat [param seat] shows of [param hero] changed: its class, what it wears, or
## its trip's state.
func _seat_changed(seat: int, hero: Hero) -> bool:
	var seen: ShownValues = _seat_seen[seat]
	seen.begin()
	seen.see(hero.class_id)
	seen.see(_skin(hero.class_id))
	seen.see(_colourway(hero.class_id))
	seen.see(_hat(hero.class_id))
	seen.see(_effect(hero.class_id))
	seen.see(_trip_state(hero.id))
	return seen.changed()


## Makes seat [param seat] again for [param hero] alone, the other seats' figures kept as they
## are: its figure, or its pennant while it is out, and a sack while it is back.
func _make_seat(seat: int, hero: Hero) -> void:
	_free_seat(seat)
	var state: Gathering.State = _trip_state(hero.id)
	if state == Gathering.State.OUT:
		pennants[seat] = CampMark.pennant(ClassTint.of(hero))
		add_child(pennants[seat])
		return
	var figure: CharacterSprite = _figure_of(hero, seat)
	if figure != null:
		figures[seat] = figure
		add_child(figure)
		figure.play_idle()
	if state == Gathering.State.BACK:
		sacks[seat] = CampMark.sack()
		add_child(sacks[seat])


func _free_seat(seat: int) -> void:
	if seat < figures.size() and figures[seat] != null:
		figures[seat].free()
		figures[seat] = null
	for mark: Control in [pennants[seat], sacks[seat]]:
		if mark != null:
			mark.free()
	pennants[seat] = null
	sacks[seat] = null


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
## With [param word] off (a pan) the names keep their words and are only moved.
func _place_all(word: bool = true) -> void:
	if tents.is_empty():
		return
	placings += 1
	bars.place()
	tents[0].position = place_of(&"tent_left")
	tents[1].position = place_of(&"tent_right")
	bedrolls[0].position = place_of(&"bedroll_left")
	bedrolls[1].position = place_of(&"bedroll_right")
	logs.position = place_of(&"fire")
	flame.position = place_of(&"fire")
	for seat: int in SEATS:
		var shown: bool = seat < seated.size()
		names[seat].visible = shown
		figure_boxes[seat].visible = shown
		if not shown:
			continue
		var feet: Vector2 = place_of(SEAT_SPOTS[seat])
		if figures[seat] != null:
			figures[seat].position = feet
		if pennants[seat] != null:
			(pennants[seat] as CampMark).stand_at(feet)
		if sacks[seat] != null:
			var toward_fire: float = SACK_STEP * SCALE * (1.0 if seat < SEATS / 2 else -1.0)
			(sacks[seat] as CampMark).stand_at(feet + Vector2(toward_fire, 0.0))
		if word:
			_word_name(seat)
			_name_left[seat] = floorf(-WindowText.ink(names[seat]) / 2.0)
		# The inner two names on the first line, the outer two under them: neighbours never meet.
		var outer: bool = seat == 0 or seat == SEATS - 1
		var below: float = feet.y + SCALE + NAME_GAP + (float(UiText.LINE_HEIGHT) if outer else 0.0)
		names[seat].position = Vector2(feet.x + _name_left[seat], below)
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
	if looking.hear(event, figure_boxes[seat], _seat_picks[seat]):
		accept_event()


func _pick_seat(seat: int) -> void:
	if seat < seated.size():
		hero_picked.emit(seated[seat])


func _gui_input(event: InputEvent) -> void:
	if looking.hear(event, self, Callable()):
		accept_event()


# --- Looking along it ----------------------------------------------------------


## Puts the pan back at 0 at once: the Camp calls it as it opens.
func look_from_start() -> void:
	tales.opened()
	talk.opened()
	trophies.opened()
	board.opened()
	trader.opened()
	rank_plate.opened()
	if looking.rest_at_start():
		_panned()


## Stands everything at its spot for the pan now, the arrows as they show, and paints the
## backdrop again.
func _panned() -> void:
	_place_all(false)
	things.place()
	for workshop: CampWorkshop in workshop_list:
		workshop.place()
	for work: CampGreatWork in great_works:
		work.place()
	trophies.place()
	board.place()
	trader.place()
	pets.place()
	party_line.visible = pan <= 0.0  # slid along, the Beacon's lamp is behind it
	_show_arrows()
	queue_redraw()


func _on_resized() -> void:
	_place_all()
	_room_changed()


## The room to pan changed: the pan held to it, the scene takes the mouse only while there is
## room, and the arrows shown as they should be.
func _room_changed() -> void:
	mouse_filter = (
		Control.MOUSE_FILTER_STOP if looking.room() > 0.0 else Control.MOUSE_FILTER_IGNORE
	)
	if looking.hold() and things != null:
		_panned()
		return
	_show_arrows()


## Each arrow at its edge, middle height, shown while there is more of the camp that way.
func _show_arrows() -> void:
	var most: float = looking.room()
	for i: int in pan_arrows.size():
		var arrow: UiButton = pan_arrows[i]
		arrow.visible = (pan > 0.0) if i == 0 else (pan < most)
		if not arrow.visible:
			continue
		var least: Vector2 = arrow.get_combined_minimum_size()
		arrow.size = Vector2(maxf(least.x, ARROW_WIDE), least.y)
		var x: float = 0.0 if i == 0 else size.x - arrow.size.x
		arrow.position = Vector2(x, floorf((size.y - arrow.size.y) / 2.0))


func _on_arrow(side: int) -> void:
	looking.ease_to(looking.goal() + side * CampPan.ARROW_STEP)


## Words the name under seat [param seat]: its hero's class in its colour, the time until it is
## back in [code]soft[/code] while it is out, or what it brought in [code]gold[/code] once back.
func _word_name(seat: int) -> void:
	wordings += 1
	var hero: Hero = hero_at(seat)
	match _trip_state(hero.id):
		Gathering.State.OUT:
			var left: float = TripPanel.seconds_left(_simulation, hero.id)
			WindowText.set_text(names[seat], UiFormat.hours_minutes(left))
			WindowText.set_colour(names[seat], UiColours.SOFT)
		Gathering.State.BACK:
			var haul: int = _simulation.gathering.haul_of(hero.id)
			WindowText.set_text(names[seat], TripPanel.haul_text(_simulation, hero.id, haul))
			WindowText.set_colour(names[seat], UiColours.GOLD)
		_:
			WindowText.set_text(names[seat], hero.def().display_name)
			WindowText.set_colour(names[seat], ClassTint.of(hero))


## The words of seat [param seat]'s tip under its title: where its hero is.
func _tip_text(seat: int) -> String:
	var hero: Hero = hero_at(seat)
	if hero == null:
		return AT_CAMP
	var id: int = hero.id
	match _trip_state(id):
		Gathering.State.OUT:
			var area: String = ResourceIcon.in_sentence(_simulation.gathering.area_of(id))
			var left: String = UiFormat.hours_minutes(TripPanel.seconds_left(_simulation, id))
			return "Gathering in %s. Back in %s." % [area, left]
		Gathering.State.BACK:
			var haul: int = _simulation.gathering.haul_of(id)
			var back: String = (
				"%s. Back with %s." % [AT_CAMP, TripPanel.haul_text(_simulation, id, haul)]
			)
			var tale: String = TripTale.of(_simulation, id)
			return back if tale.is_empty() else "%s\n%s" % [back, tale]
	return AT_CAMP


func _trip_state(hero_id: int) -> Gathering.State:
	return _simulation.gathering.state_of(hero_id) if _simulation != null else Gathering.State.NONE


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
	CampBackdrop.paint(self, size, _ground() / SCALE, floorf(size.x / 2.0) / SCALE, pan)


## Paints a rect of the backdrop, given in sprite pixels of the view, and records it.
func paint(x: float, y: float, wide: float, tall: float, colour: Color) -> void:
	var rect := Rect2(x * SCALE, y * SCALE, wide * SCALE, tall * SCALE)
	painted.append(rect)
	painted_colours.append(colour)
	draw_rect(rect, colour)
