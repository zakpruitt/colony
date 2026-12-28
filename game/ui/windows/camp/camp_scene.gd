class_name CampScene
extends Control
## The Camp window's scene: the camp at the labyrinth's mouth under a dusk sky, the fire burning
## and the benched heroes standing about it as the game's own figures, alive.
##
## It is drawn on a grid of [constant SCALE] UI pixels to a sprite pixel. The ground line stands
## [constant GROUND_RISE] above the scene's foot, so a taller scene shows more sky. Its backdrop
## (the sky in bands, the stars, the far ridge, the cliff with the labyrinth's mouth, the ground
## and the fire's warm pool on it) is this control's own drawing, painted again only when its size
## changes ([method _draw]). Over it stand the tents, the bedrolls and the fire, from the game's
## sheets, and the figures, each at its spot of [CampSpots].
##
## Each hero of [member Party.bench], in its order, up to [constant SEATS], stands at its seat
## ([constant SEAT_SPOTS]), the first four at the fire and the others about the camp, facing what it
## stands by ([method CampSpots.facing]). It is made as the Looks page makes its figure, with its
## class's name under it in its colour; [method refresh] seats them again when the bench or what one
## wears changes. Only [method advance] moves anything: the figures at [constant CALM] of the
## game's pace and the flame at [constant AmbienceLevel.FLAME_RATE] frames a second. The window
## calls it only while open, and the figures take no time of their own; one whose seat is out of
## view is hidden and not moved, so what a frame costs is what the view holds. Pointing at a figure
## tips its class, level and where it is; clicking it says [signal hero_picked]. Nothing else takes
## the mouse.
##
## A benched hero out gathering ([Gathering]) keeps its seat but no figure stands there: a pennant
## does ([CampMark]), with its trip's bar ([CampBars]) and no words under it: its tip says how long
## it has left. One back stands at its seat again with a sack at its feet, and what it brought under
## it in [code]gold[/code]. Their tips say where it is and when it is back, or what it brought and,
## under that, its trip's tale, which it also says in a bubble over its head ([member tales]).
## The words under a seat change only when they would read otherwise.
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
## The most heroes standing in it.
const SEATS: int = 9
## Sprite pixels a sack stands from its hero's feet, toward what it faces.
const SACK_STEP: float = 8.0
## The least width of an arrow at the scene's edge, in UI pixels.
const ARROW_WIDE: float = 18.0
## UI pixels between the feet and the first line of names.
const NAME_GAP: float = 4.0
## A figure's box for the mouse, in sprite pixels: as wide as a seat's room, as tall as a hero.
const FIGURE_BOX: Vector2 = Vector2(18, 30)
## Each seat's spot, by seat: the four at the fire, then by how far each stands from it.
const SEAT_SPOTS: Array[StringName] = [
	&"seat_0",
	&"seat_1",
	&"seat_2",
	&"seat_3",
	&"seat_4",
	&"seat_5",
	&"seat_6",
	&"seat_7",
	&"seat_8",
]
## Sprite pixels the words under a seat may take: two seats nearer than this have them on two lines.
const NAME_ROOM: int = 40
## Sprite pixels out of view a seat stands before nothing of its hero shows: as far as the longest
## of what trails behind one, a snake's tail.
const OUT_OF_VIEW: float = 39.0
## The words under a figure's tip.
const AT_CAMP: String = "At Camp"
## UI pixels the rank stands in from the scene's top left.
const LINE_INSET: Vector2 = Vector2(6, 4)
## A name, not words a player reads: the help's check of window names reads every plain string.
const TENT_SHEET: StringName = &"res://assets/sprites/props/camp.png"
const FIRE_SHEET: StringName = &"res://assets/sprites/ambience/campfire.png"
const BED_SHEET: StringName = &"res://assets/sprites/ambience/bedroll.png"
const FLAMES: Array[StringName] = [&"flame_0", &"flame_1", &"flame_2", &"flame_3"]

## The light of its fires and lamps, over the backdrop and under everything else.
var light: CampLight
## Everything that stands or speaks in it by a class of its own, in the order it is drawn.
var pieces: Array[CampPiece] = []
## The things the colony's upgrades stand as, over the light and under everything else.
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
## The camp's rank, at the scene's top left.
var rank_plate: CampRankPlate
## What the heroes back from a trip say, over their heads.
var tales: CampTales
## What the heroes in view say to each other now and then, over their heads.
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
## Under each seat, its hero's class name, or its haul; over each, the box that answers the mouse.
var names: Array[Label] = []
var figure_boxes: Array[Control] = []
## The pennant standing at each seat whose hero is out, by seat; null where there is none.
var pennants: Array[Control] = []
## The sack at each seat whose hero is back, by seat; null where there is none.
var sacks: Array[Control] = []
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
## Where in [member pieces] those drawn over the tents and the figures begin.
var _over_figures: int = 0
var _flames: Array[Texture2D] = []
var _flame_frame: int = 0
var _time: float = 0.0
## The extras of each figure in view, which take no time of their own here: blinks and a drone
## ([HeroLife]), sparks ([HeroSparks]) and a ribbon ([HeroCloth]).
var _extras: Array[Node] = []
var _bench_seen := ShownValues.new()
var _trip_seen := ShownValues.new()
## What each seat was last made from.
var _seat_seen: Array[ShownValues] = []
## UI pixels each seat's name stands left of its feet, from its words' ink, and below them; and what
## a click on each seat does: made once, as a pan places and a box hears every frame.
var _name_left: PackedFloat32Array = PackedFloat32Array()
var _name_below: PackedFloat32Array = PackedFloat32Array()
var _seat_picks: Array[Callable] = []
## The seats from the fire outward, the order their heroes are drawn in.
var _outward: Array[int] = []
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
	light = CampLight.new()
	add_child(light)
	light.setup(self)
	things = CampThings.new()
	_stand(things)
	for id: StringName in Content.workshop_ids():
		if CampWorkshop.row_of(id) != null:
			workshops[id] = CampWorkshop.new(id, world)
			workshop_list.append(workshops[id])
			_stand(workshops[id])
	kiln = workshops.get(CampWorkshop.KILN, null)
	beacon = CampBeacon.new()
	tree = CampTree.new()
	great_works = [beacon, tree]
	for work: CampGreatWork in great_works:
		_stand(work)
	trophies = CampTrophies.new()
	_stand(trophies)
	board = CampBoard.new()
	_stand(board)
	trader = CampTrader.new()
	_stand(trader)
	bars = CampBars.new()
	_stand(bars)
	_make_props()
	_make_seats()
	_over_figures = pieces.size()
	pets = CampPets.new()
	_stand(pets)
	tales = CampTales.new()
	_stand(tales)
	talk = CampTalk.new()
	_stand(talk)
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


## Adds [param piece] over what the scene holds already.
func _stand(piece: CampPiece) -> void:
	add_child(piece)
	piece.setup(_simulation, self)
	pieces.append(piece)


## The tents, the bedrolls and the fire.
func _make_props() -> void:
	var tent: PixelSheet = PixelSheet.load_sheet(String(TENT_SHEET))
	var beds: PixelSheet = PixelSheet.load_sheet(String(BED_SHEET))
	var fire: PixelSheet = PixelSheet.load_sheet(String(FIRE_SHEET))
	for side: String in ["Left", "Right"]:
		var made: Sprite2D = _sprite(tent, &"tent", "Tent" + side)
		made.flip_h = side == "Right"
		light.wear(made)
		tents.append(made)
	# Told apart by their place in the sheet, not by the names of their colours.
	var rolls: PackedStringArray = beds.part_names
	for side: String in ["Left", "Right"]:
		var roll: StringName = StringName(rolls[bedrolls.size() % rolls.size()])
		bedrolls.append(_sprite(beds, roll, "Bedroll" + side))
		light.wear(bedrolls[-1])
	logs = _sprite(fire, &"logs", "Logs")
	for part: StringName in FLAMES:
		_flames.append(fire.part(part))
	flame = _sprite(fire, FLAMES[0], "Flame")


## Each seat's name and its box, empty.
func _make_seats() -> void:
	_outward.assign(range(SEATS))
	_outward.sort_custom(
		func(a: int, b: int) -> bool:
			return absi(CampSpots.at(SEAT_SPOTS[a])) < absi(CampSpots.at(SEAT_SPOTS[b]))
	)
	_name_left.resize(SEATS)
	for seat: int in SEATS:
		var line: float = float(UiText.LINE_HEIGHT) if _is_outer_of_two(seat) else 0.0
		_name_below.append(SCALE + NAME_GAP + line)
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


## Gives each figure's box its tip: the hero's class and level, and where it is. The first box
## given its tip answers where two are, so they are given from the front of the scene to its back:
## the arrows stand over everything.
func add_tips(tips: UiTip) -> void:
	for arrow: UiButton in pan_arrows:
		tips.attach(arrow, CampPan.ARROW_TIP)
	rank_plate.add_tips(tips)
	for i: int in range(pieces.size() - 1, _over_figures - 1, -1):
		pieces[i].add_tips(tips)
	for seat: int in SEATS:
		tips.attach(figure_boxes[seat], _tip_text.bind(seat), _tip_title.bind(seat))
	for i: int in range(_over_figures - 1, -1, -1):
		pieces[i].add_tips(tips)


## Shows the camp as the simulation has it now; cheap when nothing it shows changed.
func refresh() -> void:
	if _simulation == null:
		return
	if reach != _reach_seen:
		_reach_seen = reach
		_room_changed()
	_seat_bench()
	for piece: CampPiece in pieces:
		piece.refresh()
	light.refresh()  # of what the pieces show now


## Moves everything on by delta seconds. The window calls it only while open.
func advance(delta: float) -> void:
	_time += delta
	if looking.advance(delta):
		_panned()
	light.advance(delta)
	for piece: CampPiece in pieces:
		piece.advance(delta)
	rank_plate.advance(delta)
	var frame: int = floori(_time * AmbienceLevel.FLAME_RATE) % _flames.size()
	if frame != _flame_frame:
		_flame_frame = frame
		flame.texture = _flames[frame]
	var calm: float = delta * CALM
	for figure: CharacterSprite in figures:
		if figure != null and figure.visible:
			figure.advance(calm)
	WindowFigure.advance_extras(_extras, calm)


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


## Eases the pan so [param spot] stands in the view's middle; the pan stays when it is well in view
## already, a workshop's whole room with it ([method CampPan.show_spot]).
func show_spot(spot: StringName) -> void:
	looking.show_spot(spot, CampWorkshop.half_of(spot))


## The hero at seat [param seat], or null.
func hero_at(seat: int) -> Hero:
	if seat < 0 or seat >= seated.size() or _simulation == null:
		return null
	return _simulation.party.hero(seated[seat])


# --- Seating ---------------------------------------------------------------------


## Seats the bench as it is now; cheap when it did not change.
func _seat_bench() -> void:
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
		# What a hero trails, away from the fire, passes behind whoever stands there.
		for seat: int in _outward:
			var figure: CharacterSprite = figures[seat] if seat < count else null
			for stands: CanvasItem in [figure, pennants[seat], sacks[seat]]:
				if stands != null:
					move_child(stands, -1)
		# Names and boxes stand over every figure.
		for seat: int in SEATS:
			move_child(names[seat], -1)
		for seat: int in SEATS:
			move_child(figure_boxes[seat], -1)
		for i: int in range(_over_figures, pieces.size()):
			move_child(pieces[i], -1)
		for arrow: UiButton in pan_arrows:
			move_child(arrow, -1)
		_place_all()
		_gather_extras()
	_trip_seen.begin()
	for id: int in seated:
		var back: bool = _trip_state(id) == Gathering.State.BACK
		_trip_seen.see(_simulation.gathering.haul_of(id) if back else -1)
	if _trip_seen.changed():
		_place_all()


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


## [param hero]'s figure at seat [param seat], dressed as its class is, facing what it stands by;
## null when its class has no sheet.
func _figure_of(hero: Hero, seat: int) -> CharacterSprite:
	var skin: StringName = _skin(hero.class_id)
	var figure: CharacterSprite = WindowFigure.create(HeroLooks.sheet_for(hero.class_id, skin))
	if figure == null:
		return null
	figure.name = "Seat%d" % seat
	figure.set_facing(CampSpots.facing(SEAT_SPOTS[seat]))
	WindowFigure.scale_to(figure, SCALE)
	figure.look.skin = skin
	figure.look.colourway = _colourway(hero.class_id)
	figure.look.hat = _hat(hero.class_id)
	figure.look.beat = HeroEffects.beat_of(seat)
	figure.look.effect = _effect(hero.class_id)
	return figure


## Stands every prop and figure at its spot, each name under its figure and each box over it.
## With [param word] off (a pan) the names keep their words and are only moved.
func _place_all(word: bool = true) -> void:
	if tents.is_empty():
		return
	placings += 1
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
			var before: float = SACK_STEP * SCALE * CampSpots.facing(SEAT_SPOTS[seat])
			(sacks[seat] as CampMark).stand_at(feet + Vector2(before, 0.0))
		if word:
			_word_name(seat)
			_name_left[seat] = floorf(-WindowText.ink(names[seat]) / 2.0)
		names[seat].position = feet + Vector2(_name_left[seat], _name_below[seat])
		var box := Rect2(
			feet.x - FIGURE_BOX.x * SCALE / 2.0,
			feet.y - FIGURE_BOX.y * SCALE,
			FIGURE_BOX.x * SCALE,
			(FIGURE_BOX.y + 1.0) * SCALE
		)
		figure_boxes[seat].position = box.position
		figure_boxes[seat].size = box.size
	_show_seen()


## True when another seat stands within [constant NAME_ROOM] of seat [param seat], nearer the fire:
## of two side by side the outer one's name is on the second line, so they never meet.
static func _is_outer_of_two(seat: int) -> bool:
	var at: int = CampSpots.at(SEAT_SPOTS[seat])
	for spot: StringName in SEAT_SPOTS:
		var other: int = CampSpots.at(spot)
		if absi(other - at) < NAME_ROOM and absi(other) < absi(at):
			return true
	return false


## Shows the figures whose seats are in view, and only those: the rest are not moved either.
func _show_seen() -> void:
	var beyond: float = OUT_OF_VIEW * SCALE
	var changed: bool = false
	for figure: CharacterSprite in figures:
		if figure == null:
			continue
		var seen: bool = figure.position.x > -beyond and figure.position.x < size.x + beyond
		if figure.visible != seen:
			figure.visible = seen
			changed = true
	if changed:
		_gather_extras()


## The extras of the figures that show, to be moved with them.
func _gather_extras() -> void:
	_extras.clear()
	for figure: CharacterSprite in figures:
		if figure != null and figure.visible:
			_extras.append_array(WindowFigure.extras_of(figure))


## A sprite of [param sheet]'s [param part], standing with the sheet's pivot at its position, at
## [constant SCALE], added to the scene.
func _sprite(sheet: PixelSheet, part: StringName, node_name: String) -> Sprite2D:
	var made: Sprite2D = CampPiece.sprite(sheet, part, node_name, self)
	made.scale = Vector2(SCALE, SCALE)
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
	for piece: CampPiece in pieces:
		piece.opened()
	rank_plate.opened()
	if looking.rest_at_start():
		_panned()


## Stands everything at its spot for the pan now, the arrows as they show, and paints the
## backdrop again.
func _panned() -> void:
	_place_all(false)
	light.place()
	for piece: CampPiece in pieces:
		piece.place()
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


## Words the name under seat [param seat]: its hero's class in its colour, nothing while it is out,
## or what it brought in [code]gold[/code] once back.
func _word_name(seat: int) -> void:
	wordings += 1
	var hero: Hero = hero_at(seat)
	match _trip_state(hero.id):
		Gathering.State.OUT:
			WindowText.set_text(names[seat], "")
		Gathering.State.BACK:
			WindowText.set_text(names[seat], TripTale.haul_text(_simulation, hero.id))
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
			var seconds: float = TripPanel.seconds_left(_simulation, id)
			var left: String = UiFormat.duration(seconds, true)
			return "Gathering in %s. Back in %s." % [area, left]
		Gathering.State.BACK:
			var back: String = "%s. %s." % [AT_CAMP, TripTale.back_text(_simulation, id)]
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
