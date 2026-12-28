class_name CharmerStrike
extends HeroStrike
## The Charmer's strike: its snake draws its head back over the hood like a spring, shoots out over
## its hero's head and bites the one it strikes, its jaws open and its body stretched behind it, and
## is back on the hood at once, with nobody bitten when that one falls first. Its tail hangs where
## it hung all the while.

const HEAD: StringName = &"head"
## How far from its place it draws its head back.
const DRAWN: Vector2 = Vector2(-7, 1)
## The ticks it takes to draw back, and those in which it shoots out.
const DRAWS: float = 3.0
const SHOOTS: float = 1.5
## The ticks it has bitten in, at the most this share of its way back; and how long after them its
## jaws are open still.
const BITTEN: float = 2.0
const MOST_BITTEN: float = 0.3
const SHUTS: float = 0.7
## How far its fangs are ahead of its head's own pixel, and how far into the body they go.
const FANGS: float = 3.0
const INTO: float = 5.0
## The points of its body between the hood and its head, and how far it bends there coming home.
const BENDS: int = 6
const SLACK: float = 3.0

## Its neck and its head, on a canvas of their own in its hero's material. The body is the one its
## hero's companion keeps painted for this.
var snake: Node2D
var body: PixelTube
var face := PixelInk.new()
## Whether its jaws are open.
var bites: bool = false

## The points its body is laid through, from where its tail hangs: laid anew only when one moves.
var _line: PackedVector2Array = []
## Which way its head was laid looking, and with its jaws open or not. It is laid about its own
## pixel, and drawn at the line's end.
var _faced: Vector2i = Vector2i.ZERO


func _init() -> void:
	_most_back = 7.5
	_swing = {
		&"arm": Vector2(-0.12, 0.9), &"lean": Vector2(-0.09, 0.12), &"shift": Vector2(-2.0, 5.0)
	}
	_line.resize(CharmerCompanion.OVER.size() + BENDS + 1)


func class_id() -> StringName:
	return &"charmer"


func setup(stage_of: World) -> void:
	super(stage_of)
	snake = Node2D.new()
	snake.name = "Snake"
	snake.visibility_layer = visibility_layer
	snake.visible = false
	snake.draw.connect(_draw_snake)
	add_child(snake)


func _falls_on() -> float:
	return _shoots_on()


## The tick its head shoots out on.
func _shoots_on() -> float:
	return maxf(lands - SHOOTS, leaves)


func _began() -> void:
	var sprite: CharacterSprite = _world.character(hero)
	snake.material = sprite.look.figure
	body = (sprite.companion as CharmerCompanion).stretched
	_line[-1] = Vector2.INF
	_faced = Vector2i.ZERO


func _is_out() -> bool:
	return true


func _strikes_at() -> Vector2:
	return _near_side(INTO)


func _borrow(sprite: CharacterSprite) -> void:
	(sprite.companion as CharmerCompanion).take_head()


func _place() -> void:
	var rests: Vector2 = _companion_pixel()
	var fangs := Vector2(way * FANGS, 0.0)
	var drawn: float = smoothstep(0.0, 1.0, gone_by(began, minf(began + DRAWS, _shoots_on())))
	var spot: Vector2 = rests + DRAWN * Vector2(way, 1.0) * drawn
	if late.is_finite():
		spot = (late - fangs).lerp(spot, drawn)
	var slack: float = 0.0
	var looks: float = way
	if now >= lands:
		var bitten: float = 0.0 if turned else minf(BITTEN, (home - lands) * MOST_BITTEN)
		var gone: float = smoothstep(0.0, 1.0, gone_by(lands + bitten, home))
		spot = (there - fangs).lerp(rests, gone)
		slack = SLACK * sin(gone * PI)
		bites = now < lands + bitten + SHUTS and (bites or not turned)
		if gone > 0.5:
			looks = _faces()
	else:
		bites = now >= _shoots_on()
		if bites:
			spot = spot.lerp(there - fangs, DrawerMath.ease_out(gone_by(_shoots_on(), lands)))
	spot = spot.round()
	at = spot + fangs
	_lay(spot, slack, looks)


## Lays its body from the hood to its head's own pixel [param spot], bent [param slack] pixels up
## and down on the way there; its head looks right for a [param looks] of 1, left for -1.
func _lay(spot: Vector2, slack: float, looks: float) -> void:
	var over: int = CharmerCompanion.OVER.size()
	var head: Transform2D = _part_seen(HEAD)
	var moved: bool = spot != _line[-1]
	for i: int in over:
		var bend: Vector2 = (head * CharmerCompanion.OVER[i]).round()
		moved = moved or bend != _line[i]
		_line[i] = bend
	var hood: Vector2 = _line[over - 1]
	var nape: Vector2 = CharmerCompanion.NAPE * Vector2(looks, 1.0)
	nape *= clampf(1.0 - hood.distance_to(spot) / 30.0, 0.0, 1.0)
	for i: int in BENDS:
		var share: float = float(i + 1) / BENDS
		var bent := Vector2(0.0, slack * sin(share * TAU))
		var bend: Vector2 = (hood.lerp(spot + nape, share) + bent).round()
		moved = moved or bend != _line[over + i]
		_line[over + i] = bend
	_line[-1] = spot
	var companion := _world.character(hero).companion as CharmerCompanion
	snake.visible = true
	var faces := Vector2i(int(looks), 1 if bites else 0)
	if not moved and faces == _faced and body.step == companion.neck.step:
		return
	if moved:
		body.lay(_line)
	if faces != _faced:
		_faced = faces
		face.clear()
		companion.lay_head(face, Vector2.ZERO, looks < 0.0, bites)
	body.step = companion.neck.step
	snake.queue_redraw()


func _draw_snake() -> void:
	body.draw_on(snake)
	snake.draw_set_transform(_line[-1])
	face.draw_on(snake)


func _end() -> void:
	super()
	snake.visible = false
