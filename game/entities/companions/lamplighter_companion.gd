class_name LamplighterCompanion
extends HeroCompanion
## What lives by the Lamplighter's lamp: three moths that circle it, beating their wings, its flame,
## which breathes, and the light it throws on the floor under it, which breathes with it. The moths
## are off and the lamp is out while their hero lies fallen. A drawer takes the moths, and the lamp
## burns on. One that only lets them fly elsewhere ([method let_moths_out]) leaves its hero its own
## strike.

const LAMP: StringName = &"weapon"
## On the part's canvas, the pixel in the middle of the lamp.
const WICK: Vector2 = Vector2(25, 6)
const MOTHS: int = 3
## Strokes of a moth's wings a second, up and then level; it flies on with each.
const STROKES: float = 14.0
## Per moth: radians a second round the lamp, how far out (across and down), and where on its way
## round it starts. They fly round a pixel over the lamp, WEAVE times down and up in a turn.
const TURNS: Array[float] = [1.5, 1.85, 2.2]
const REACHES: Array[Vector2] = [Vector2(7.0, 5.0), Vector2(8.5, 6.0), Vector2(10.0, 7.0)]
const STARTS: Array[float] = [0.0, 2.1, 4.2]
const WEAVE: float = 1.3
## How fast they follow the lamp as it swings: the share of the way left after a second.
const FOLLOW_LEFT: float = 0.002
## The flame's breaths a second, how weak and how strong it burns, and in how many steps.
const BREATHS: float = 3.5
const WEAKEST: float = 0.85
const STRONGEST: float = 1.2
const STRENGTHS: int = 4
## The flame on the part's canvas: its corners, its sides and its heart.
const CORNERS: Array[Vector2] = [Vector2(24, 5), Vector2(26, 5), Vector2(24, 8), Vector2(26, 8)]
const SIDES: Array[Vector2] = [
	Vector2(25, 5), Vector2(24, 6), Vector2(26, 6), Vector2(24, 7), Vector2(26, 7), Vector2(25, 8)
]
const HEART: Array[Vector2] = [Vector2(25, 6), Vector2(25, 7)]
## How far the light on the floor reaches to each side, in pixels, and how bright it is against the
## lamp's colour. It thins out in the world's dither.
const LIGHT_REACH: int = 13
const LIGHT_SHADE: float = 0.55

## The light on the floor's top row at each strength for each place in the dither, by its columns
## from the lamp's: every Lamplighter's.
static var _lights: Array[PixelInk] = []

## The flame as it burns now, on the lamp's canvas, and the light on the floor, by its columns from
## [member under], the lamp's; none while its hero lies fallen.
var flame: PixelInk
var light: PixelInk
var under: float = 0.0

var _glass: Node2D
var _air: Node2D
var _moths := PixelInk.new()
var _flames: Array[PixelInk] = []
## Where the moths' circle is, following the lamp.
var _hover: Vector2
var _stroke: int = -1
var _strength: int = 0
## Whether a drawer has the moths out in this frame.
var _out: bool = false


func head() -> Vector2:
	return _spot_on(LAMP, WICK)


## The pixel moth [param index]'s body is on.
func moth_at(index: int) -> Vector2:
	var turn: float = _stroke / STROKES * TURNS[index] + STARTS[index]
	var out := Vector2(cos(turn), sin(turn * WEAVE)) * REACHES[index]
	return (_hover + out + Vector2.UP).round()


## A drawer shows the moths flying elsewhere in this frame: asked for in every frame that it does.
## It does not count as lent ([method SpriteLoans.is_lent]), as [method take] does: the hero's own
## strike needs only the lamp.
func let_moths_out() -> void:
	_out = true


## Whether the moths circle the lamp.
func has_moths() -> bool:
	return _air.visible


func advance(delta: float) -> void:
	super(delta)
	_let_see(_air, not (down or _out))
	_out = false


## Whether moth [param index]'s wings are up.
func wings_up(index: int) -> bool:
	return (_stroke + index) % 2 == 1


func dye(worn: DeepglowTone) -> void:
	super(worn)
	_paint_flames()


func sheds() -> bool:
	return not down


func _begin() -> void:
	_glass = _open_canvas(func() -> void: flame.draw_on(_glass), LAMP)
	_air = _open_canvas(func() -> void: _moths.draw_on(_air))
	_hover = head()
	_paint_flames()
	if _lights.is_empty():
		for strength: int in STRENGTHS:
			for column: int in 4:
				_lights.append(_light_at(_burning(strength), column))


func _taken_things() -> Array[Node2D]:
	return [_air]


func _move(delta: float) -> void:
	_stand(self)
	var lamp: Vector2 = head()
	var stroke: int = floori(clock * STROKES)
	if stroke != _stroke:
		_stroke = stroke
		_burn(stroke)
		_lay_moths()
	_shine_under(lamp.x)
	_hover = lamp if down else lamp.lerp(_hover, pow(FOLLOW_LEFT, delta))
	var at: Vector2 = _hover.round()
	if _air.position != at:
		_air.position = at


func _draw() -> void:
	if light != null:
		draw_set_transform(Vector2(under, 0.0))
		light.draw_in(self, tone.colour * Color(LIGHT_SHADE, LIGHT_SHADE, LIGHT_SHADE))


## Burns as the flame does at [param stroke] of the moths' wings, on which it changes.
func _burn(stroke: int) -> void:
	var breath: float = stroke / STROKES * BREATHS
	var one: int = floori(breath)
	var share: float = smoothstep(0.0, 1.0, breath - one)
	_strength = floori(lerpf(_gust(one), _gust(one + 1), share) * STRENGTHS)
	var burning: PixelInk = _flames[0 if down else 1 + _strength * (_flames.size() - 1) / STRENGTHS]
	if not is_same(burning, flame):
		flame = burning
		_glass.queue_redraw()


## Lights the floor under column [param column].
func _shine_under(column: float) -> void:
	var start: int = posmod(int(column) + int(_mirror.scale.x) * _world_column(), 4)
	var shown: PixelInk = null if down else _lights[_strength * 4 + start]
	if is_same(shown, light) and column == under:
		return
	light = shown
	under = column
	queue_redraw()


func _lay_moths() -> void:
	_moths.clear()
	var middle: Vector2 = _hover.round()
	for index: int in MOTHS:
		var body: Vector2 = moth_at(index) - middle
		var wing: float = body.y - 1.0 if wings_up(index) else body.y
		_moths.put(Vector2(body.x - 1.0, wing), tone.colour)
		_moths.put(Vector2(body.x + 1.0, wing), tone.colour)
		_moths.put(body, tone.hot)
	_air.queue_redraw()


## Paints the lamp out, and its flame as the sheet has it, higher, and at its highest, in the
## colours worn.
func _paint_flames() -> void:
	_flames.clear()
	var white: Color = Color.WHITE
	for shades: Array[Color] in [
		[tone.dim, tone.dim, tone.dim] as Array[Color],
		[tone.colour, tone.hot, white] as Array[Color],
		[tone.hot, white, white] as Array[Color],
		[white, white, white] as Array[Color],
	]:
		var ink := PixelInk.new()
		for at: Vector2 in CORNERS:
			ink.put(at, shades[0])
		for at: Vector2 in SIDES:
			ink.put(at, shades[1])
		for at: Vector2 in HEART:
			ink.put(at, shades[2])
		_flames.append(ink)
	flame = _flames[0]


## How strong the flame burns at step [param strength].
static func _burning(strength: int) -> float:
	return lerpf(WEAKEST, STRONGEST, float(strength) / (STRENGTHS - 1))


## The light of a flame burning as strong as [param burning], for a lamp at column [param start] of
## the dither.
static func _light_at(burning: float, start: int) -> PixelInk:
	var ink := PixelInk.new()
	for x: int in range(-LIGHT_REACH, LIGHT_REACH + 1):
		if dither(start + x, 0) < (1.0 - absf(x) / (LIGHT_REACH + 1)) * burning:
			ink.put(Vector2(x, 1.0), Color.WHITE)
	return ink


## How hard it draws at breath [param index]: a steady share from 0 up to 1.
static func _gust(index: int) -> float:
	return (hash(index) & 0xff) / 256.0
