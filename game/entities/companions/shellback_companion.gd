class_name ShellbackCompanion
extends HeroCompanion
## What moves of itself on the Shellback: its eyes, each going its own way on its stalk, drawing in
## to blink and looking about, a wave that runs along its foot, and the trail of slime behind it.
## Its eyes stay in while it lies fallen, and it leaves no trail.
##
## The sheet's `stalks` stay on the figure, posed with the head and unseen: the eyes here are drawn
## in their place, and the figure is as tall as with them. A drawer takes the slime alone.

const STALKS: StringName = &"stalks"
const HEAD: StringName = &"head"
const BODY: StringName = &"body"
## Times a second its eyes are looked at: they move by whole pixels, a few a second.
const LOOKS: float = 20.0
## Per eye, on the head's canvas: where its stalk begins, where it ends at rest, where on its sway
## it starts, the seconds from blink to blink, and how far into that it starts.
const ROOTS: Array[Vector2] = [Vector2(15, 6), Vector2(20, 6)]
const ENDS: Array[Vector2] = [Vector2(13.4, 1.6), Vector2(21.6, 2.8)]
const STARTS: Array[float] = [0.0, 2.2]
const BLINK_EVERY: Array[float] = [4.7, 5.9]
const BLINK_FROM: Array[float] = [0.6, 3.1]
## Seconds a blink takes, and how far in an eye is drawn in the middle of it.
const BLINK: float = 0.5
const DRAWN_IN: float = 0.8
## The points of a stalk, and how far out it has to be for its eye to show.
const STALK_POINTS: int = 8
const EYE_FROM: float = 0.34
## Seconds its eyes take to draw in as it falls, and to come out again.
const HIDE: float = 0.25
## The body's lowest row, along which its foot's wave runs: its length, the pixels from one crest to
## the next, how many of them are lit, and how many it runs a second.
const FOOT: Vector2 = Vector2(0, 30)
const FOOT_LENGTH: int = 25
const WAVE: int = 6
const CREST: int = 2
const WAVE_PACE: float = 7.0
## The slime: where it begins behind the feet, its length, how bright it is there and how much that
## falls each pixel; a glint runs back along it, GLINT_EVERY pixels apart, at GLINT_PACE a second.
const SLIME_FROM: int = 15
const SLIME_LENGTH: int = 13
const SLIME_SHADE: float = 0.6
const SLIME_FADE: float = 0.03
const GLINT_EVERY: int = 9
const GLINT_PACE: float = 5.0

## The stalks and eyes, on the head's canvas; the foot, on the body's; and the slime, here, without
## the glint on it.
var stalks := PixelInk.new()
var foot := PixelInk.new()
var slime := PixelInk.new()

## The slime for each place it may begin at in the world's dither, and none of it.
var _slimes: Array[PixelInk] = []
var _dry := PixelInk.new()
var _glint := PixelInk.new()
var _on_head: Node2D
var _on_body: Node2D
## Per eye: the pixel its stalk ends on, how far out it is (0 to 1) and whether it looks ahead.
var _ends: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _out: Array[float] = [1.0, 1.0]
var _ahead: Array[bool] = [true, true]
var _edge: Color
var _look: int = -1
var _crest: int = -1
var _slid: Vector2i = Vector2i.MIN
## How far its eyes are in for its fall, from 0 to 1.
var _hidden: float = 0.0


func head() -> Vector2:
	return _spot_on(HEAD, ROOTS[1])


## The top left pixel of eye [param index] on the head's canvas, where it shows.
func eye_at(index: int) -> Vector2:
	return _stalk_point(index, _out[index]) - Vector2(1.0 if index == 0 else 0.0, 2.0)


## How far out of the head eye [param index] is, from 0 to 1.
func eye_out(index: int) -> float:
	return _out[index]


func dye(worn: DeepglowTone) -> void:
	super(worn)
	_edge = _rimmed(worn, Color.BLACK)
	_look = -1
	_crest = -1
	_slid = Vector2i.MIN
	_paint_slime()


func _begin() -> void:
	_edge = _rimmed(tone, Color.BLACK)
	_paint_slime()
	_parts[STALKS].visible = false
	_on_head = _open_canvas(func() -> void: stalks.draw_on(_on_head), HEAD)
	_on_body = _open_canvas(func() -> void: foot.draw_on(_on_body), BODY)


func _taken_things() -> Array[Node2D]:
	return [self]


func _move(delta: float) -> void:
	_stand(self)
	var tucked: float = move_toward(_hidden, 1.0 if down else 0.0, delta / HIDE)
	var look: int = floori(clock * LOOKS)
	# Once they are in, what shows of the stalks is still.
	if _look < 0 or tucked != _hidden or (look != _look and tucked < 1.0):
		_hidden = tucked
		_look_about(_look < 0)
		_look = look
	var crest: int = floori(clock * WAVE_PACE) % WAVE
	if crest != _crest and not down:
		_crest = crest
		_lay_foot()
	var slid := Vector2i(floori(clock * GLINT_PACE), _world_column())
	if down:
		slid = Vector2i.MAX
	if slid != _slid:
		_slid = slid
		_lay_slime()


func _draw() -> void:
	slime.draw_on(self)
	_glint.draw_on(self)


## Moves each eye on, and lays them anew when one has moved a pixel, or [param anew].
func _look_about(anew: bool) -> void:
	var moved: bool = anew
	for index: int in 2:
		var start: float = STARTS[index]
		var sway := Vector2(
			1.1 * sin(1.35 * clock + start) + 0.6 * sin(2.7 * clock + 3.0 * start),
			0.9 * sin(1.8 * clock + 1.7 * start)
		)
		var end: Vector2 = (ENDS[index] + sway).round()
		var into: float = fposmod(clock + BLINK_FROM[index], BLINK_EVERY[index]) / BLINK
		var drawn_in: float = maxf(sin(PI * into) if into < 1.0 else 0.0, _hidden)
		var out: float = 1.0 - DRAWN_IN * drawn_in
		var ahead: bool = sin(0.8 * clock + 2.3 * start) > 0.0
		if end != _ends[index] or out != _out[index] or ahead != _ahead[index]:
			moved = true
			_ends[index] = end
			_out[index] = out
			_ahead[index] = ahead
	if not moved:
		return
	stalks.clear()
	for index: int in 2:
		_lay_eye(index)
	_on_head.queue_redraw()


## Lays eye [param index]: its stalk in the figure's edge, and the eye, bright where it looks.
func _lay_eye(index: int) -> void:
	var last := Vector2.INF
	for point: int in STALK_POINTS + 1:
		var at: Vector2 = _stalk_point(index, _out[index] * point / STALK_POINTS)
		if at != last:
			stalks.put(at, _edge)
			last = at
	if _out[index] <= EYE_FROM:
		return
	var corner: Vector2 = eye_at(index)
	stalks.run(corner, 2, tone.colour)
	stalks.run(corner + Vector2.DOWN, 2, tone.colour)
	stalks.put(corner + Vector2(1.0 if _ahead[index] else 0.0, 1.0), tone.hot)


## The pixel [param share] of the way along eye [param index]'s stalk, which leaves the head upright
## and bends out.
func _stalk_point(index: int, share: float) -> Vector2:
	var root: Vector2 = ROOTS[index]
	var end: Vector2 = _ends[index]
	var bend := Vector2(end.x, root.y - 1.0)
	return root.lerp(bend, share).lerp(bend.lerp(end, share), share).round()


func _lay_foot() -> void:
	foot.clear()
	foot.run(FOOT, FOOT_LENGTH, tone.dim)
	for x: int in range(_crest - WAVE, FOOT_LENGTH, WAVE):
		var from: int = maxi(x, 0)
		var length: int = mini(x + CREST, FOOT_LENGTH) - from
		if length > 0:
			foot.run(FOOT + Vector2(from, 0), length, tone.colour)
	_on_body.queue_redraw()


## Lays the slime where the world's dither has it, with its glint as far along as it is by now.
func _lay_slime() -> void:
	slime = _dry
	_glint.clear()
	if not down:
		var column: int = int(_mirror.scale.x) * _slid.y
		slime = _slimes[posmod(column, _slimes.size())]
		var from: int = posmod(column + _slid.x - SLIME_FROM, GLINT_EVERY)
		for i: int in range(from, SLIME_LENGTH, GLINT_EVERY):
			if _has_slime(column, i):
				_glint.put(Vector2(-SLIME_FROM - i, 0.0), tone.hot)
	queue_redraw()


## Paints the slime in the colours worn, for each place in the dither.
func _paint_slime() -> void:
	_slimes.clear()
	for start: int in 4:
		var ink := PixelInk.new()
		for i: int in SLIME_LENGTH:
			if _has_slime(start, i):
				var shade: float = SLIME_SHADE - SLIME_FADE * i
				ink.put(Vector2(-SLIME_FROM - i, 0.0), tone.colour * Color(shade, shade, shade))
		_slimes.append(ink)


## Whether pixel [param i] of the trail is there, the feet on column [param column].
static func _has_slime(column: int, i: int) -> bool:
	return dither(column - SLIME_FROM - i, 1) >= float(i) / SLIME_LENGTH
