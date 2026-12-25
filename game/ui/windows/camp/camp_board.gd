class_name CampBoard
extends Control
## The notice board in [CampScene], at [code]board[/code] of [CampSpots]: nothing while the
## board ([Requests]) is shut; open, the board of [constant SHEET] with a paper for each place
## that holds a request, pale ([code]paper_0[/code] to [code]paper_2[/code]), or gold once it is
## done ([code]done_0[/code] to [code]done_2[/code]); an empty place shows none.
##
## It covers nothing itself (no size), so it takes no click; its box does, saying
## [signal picked], and its tip is a card: [constant TITLE], a line a request in
## [code]soft[/code] with how far it is, and the done ones under them in [code]gold[/code].
## [method refresh] changes what shows only when a place's request or its being done changed.
## A request posted heard while the Camp is open flutters its paper ([method hear]); only
## [method advance] moves it.

## The board was clicked.
signal picked

## A name, not words a player reads: the help's check of window names reads every plain string.
const SHEET: StringName = &"res://assets/sprites/props/camp_board.png"
const SPOT: StringName = &"board"
## The title of its tip.
const TITLE: String = "The notice board"
## Seconds a paper flutters, and how many sprite pixels it sways each way.
const FLUTTER_SECONDS: float = 0.6
const FLUTTER_SWAY: float = 1.0

## The board, and each place's paper (hidden while the place is empty).
var body: Sprite2D
var papers: Array[Sprite2D] = []
## The box that answers the mouse, over the board's ink.
var box: Control
## How many times what shows was set anew.
var shown: int = 0

var _simulation: Simulation
var _scene: CampScene
var _sheet: PixelSheet
var _holder: Node2D
var _seen := ShownValues.new()
## Seconds each paper has fluttered, or less than 0 while it does not.
var _flutters: PackedFloat32Array = PackedFloat32Array()
var _fluttering: int = 0
var _ink: Rect2 = Rect2()
var _pick: Callable = Callable()
var _tip: UiTip


func _init() -> void:
	name = "CampBoard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once, with [param scene] the scene it stands in.
func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	_sheet = PixelSheet.load_sheet(String(SHEET))
	_pick = picked.emit
	_holder = Node2D.new()
	_holder.name = "Board"
	_holder.scale = Vector2.ONE * CampScene.SCALE
	add_child(_holder)
	body = _sprite(&"board", "Body")
	scene.light.wear(body)
	for at: int in Requests.PLACES:
		var paper: Sprite2D = _sprite(StringName("paper_%d" % at), "Paper%d" % at)
		paper.visible = false
		papers.append(paper)
	_flutters.resize(Requests.PLACES)
	_flutters.fill(-1.0)
	var used: Rect2i = body.texture.get_image().get_used_rect()
	_ink = Rect2(
		Vector2(used.position - _sheet.pivot) * CampScene.SCALE,
		Vector2(used.size) * CampScene.SCALE
	)
	box = Control.new()
	box.name = "BoardBox"
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(_on_box_input)
	add_child(box)
	visible = false
	scene.resized.connect(place)


## Gives the box its tip, a card.
func add_tips(tips: UiTip) -> void:
	_tip = tips
	tips.attach_card(box, _card)


## Shows the board as the simulation has it now; cheap when nothing it shows changed.
func refresh() -> void:
	if _simulation == null:
		return
	var requests: Requests = _simulation.requests
	_seen.begin()
	_seen.see(requests.is_open())
	for at: int in Requests.PLACES:
		_seen.see(requests.request_at(at))
		_seen.see(requests.done_at(at))
	if not _seen.changed():
		return
	shown += 1
	visible = requests.is_open()
	for at: int in Requests.PLACES:
		var paper: Sprite2D = papers[at]
		paper.visible = requests.request_at(at) != &""
		var part: String = "done_%d" if requests.done_at(at) else "paper_%d"
		paper.texture = _sheet.part(StringName(part % at))
	place()


## Hears a request posted while the Camp is open: its paper flutters once.
func hear(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.REQUEST_POSTED:
		return
	if event.source_id < 0 or event.source_id >= Requests.PLACES:
		return
	if _flutters[event.source_id] < 0.0:
		_fluttering += 1
	_flutters[event.source_id] = 0.0


## True while the paper of place [param at] flutters.
func is_fluttering(at: int) -> bool:
	return _flutters[at] >= 0.0


## Runs the flutters on by [param delta] seconds.
func advance(delta: float) -> void:
	if _fluttering == 0:
		return
	for at: int in _flutters.size():
		if _flutters[at] < 0.0:
			continue
		var gone: float = _flutters[at] + delta
		var sway: float = 0.0
		if gone >= FLUTTER_SECONDS:
			gone = -1.0
			_fluttering -= 1
		else:
			sway = roundf(FLUTTER_SWAY * sin(TAU * 2.0 * gone / FLUTTER_SECONDS))
		_flutters[at] = gone
		papers[at].position.x = sway


## The Camp opens: any flutter ends.
func opened() -> void:
	_fluttering = 0
	_flutters.fill(-1.0)
	for paper: Sprite2D in papers:
		paper.position.x = 0.0


## Stands the board at its spot at the pan now, its box over its ink.
func place() -> void:
	if _scene == null:
		return
	var foot: Vector2 = _scene.place_of(SPOT)
	_holder.position = foot
	box.position = foot + _ink.position
	box.size = _ink.size


## The tip's card: a line a request, the done ones in gold under the rest.
func _card() -> UiTip.Card:
	CardTint.show(_tip, UiColours.BONE)
	var card := UiTip.Card.new()
	card.title = TITLE
	var going: PackedStringArray = []
	var done: PackedStringArray = []
	var requests: Requests = _simulation.requests
	for at: int in Requests.PLACES:
		var id: StringName = requests.request_at(at)
		if id == &"":
			continue
		var asks: String = RequestWords.asks(Content.request(id), requests.area_at(at))
		if requests.done_at(at):
			done.append("%s: done" % asks)
		else:
			going.append("%s: %d" % [asks, requests.progress_at(at)])
	card.kind = "\n".join(going)
	card.stand = "\n".join(done)
	card.stand_colour = UiColours.GOLD
	return card


func _sprite(part: StringName, node_name: String) -> Sprite2D:
	var made := Sprite2D.new()
	made.name = node_name
	made.texture = _sheet.part(part)
	made.centered = false
	made.offset = -Vector2(_sheet.pivot)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder.add_child(made)
	return made


## The scene's [CampPan] hears a press on the box first, so a drag begun on the board pans.
func _on_box_input(event: InputEvent) -> void:
	if _scene.looking.hear(event, box, _pick):
		accept_event()
