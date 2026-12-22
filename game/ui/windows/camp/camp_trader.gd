class_name CampTrader
extends Control
## The trader in [CampScene], at [code]trader[/code] of [CampSpots]: his figure on the heroes' rig
## while he is here, nobody while he is not. Coming while the Camp is open he walks in from the
## right ([method hear]); only [method advance] moves him.
##
## It covers nothing itself; his box takes the mouse: a click says [signal picked], and its tip
## says how long he stays.

signal picked

## A name, not words a player reads.
const SHEET: StringName = &"res://assets/sprites/keepers/trader.png"
const SPOT: StringName = &"trader"
## The colour of his lantern, for the bars of his stay.
const LIGHT: StringName = &"mossy_hollow_flora_2"
const TITLE: String = "The trader"
## The box over him, in sprite pixels: his pack makes him wider than a hero.
const BOX: Vector2 = Vector2(24, 30)
## Seconds of his walk in, and the sprite pixels it covers.
const WALK_SECONDS: float = 2.4
const WALK_FROM: float = 56.0

## Null while he is not here.
var figure: CharacterSprite
var box: Control

var _simulation: Simulation
var _scene: CampScene
var _pick: Callable = Callable()
## Seconds of the walk left.
var _walk: float = 0.0


func _init() -> void:
	name = "CampTrader"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	_pick = picked.emit
	box = Control.new()
	box.name = "TraderBox"
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.size = BOX * CampScene.SCALE
	box.gui_input.connect(_on_box_input)
	add_child(box)
	visible = false
	scene.resized.connect(place)


func add_tips(tips: UiTip) -> void:
	tips.attach(box, func() -> String: return TradeWords.time_line(_simulation.trader), TITLE)


func refresh() -> void:
	var here: bool = _simulation.trader.is_here()
	if here == (figure != null):
		return
	visible = here
	if here:
		_make()
		place()
	else:
		figure.free()
		figure = null
		_walk = 0.0


## Hears him come while the Camp is open: he walks in.
func hear(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.TRADER_CAME:
		return
	refresh()
	if figure != null:
		_walk = WALK_SECONDS
		figure.play_walk()
		place()


func is_walking() -> bool:
	return _walk > 0.0


## The Camp opens: a walk cut off as it closed is over.
func opened() -> void:
	_arrive()


func advance(delta: float) -> void:
	if figure == null:
		return
	if _walk > 0.0:
		_walk -= delta
		if _walk <= 0.0:
			_arrive()
		else:
			place()
		figure.advance(delta)
	else:
		figure.advance(delta * CampScene.CALM)


## Stands him at his spot, or as far along his walk as he is, for the pan now.
func place() -> void:
	if figure == null:
		return
	var along: float = WALK_FROM * maxf(_walk, 0.0) / WALK_SECONDS
	var feet: Vector2 = _scene.place_of(SPOT) + Vector2(roundf(along) * CampScene.SCALE, 0.0)
	figure.position = feet
	box.position = feet - Vector2(BOX.x / 2.0, BOX.y) * CampScene.SCALE


func _arrive() -> void:
	if _walk != 0.0:
		_walk = 0.0
		if figure != null:
			figure.play_idle()
			place()


func _make() -> void:
	figure = CharacterSprite.create(String(SHEET))
	figure.name = "Trader"
	figure.scale = Vector2.ONE * CampScene.SCALE
	figure.set_facing(-1)
	# The scene's order, not the world's.
	figure.z_index = 0
	figure.z_as_relative = true
	HeroMaterial.scale_to(figure, CampScene.SCALE)
	# Only advance moves him, so a closed Camp costs nothing.
	figure.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(figure)
	move_child(figure, 0)
	figure.play_idle()


func _on_box_input(event: InputEvent) -> void:
	if _scene.looking.hear(event, box, _pick):
		accept_event()
