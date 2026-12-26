class_name CampTrader
extends CampPiece
## The trader in [CampScene], at [code]trader[/code] of [CampSpots]: his figure on the heroes' rig
## while he is here, nobody while he is not. Coming while the Camp is open he walks in from the
## right ([method hear]). A click on his box says [signal picked], and its tip says how long he
## stays.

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

## Seconds of the walk left.
var _walk: float = 0.0


func _init() -> void:
	super()
	name = "CampTrader"


func setup(simulation: Simulation, scene: CampScene) -> void:
	super(simulation, scene)
	box = _box("TraderBox", picked.emit)
	box.size = BOX * CampScene.SCALE
	visible = false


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


func stop() -> void:
	if _walk > 0.0:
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
	_walk = 0.0
	figure.play_idle()
	place()


func _make() -> void:
	figure = WindowFigure.create(String(SHEET))
	figure.name = "Trader"
	figure.set_facing(-1)
	WindowFigure.scale_to(figure, CampScene.SCALE)
	add_child(figure)
	move_child(figure, 0)
	figure.play_idle()
