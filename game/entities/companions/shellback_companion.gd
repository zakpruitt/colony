class_name ShellbackCompanion
extends HeroCompanion
## What moves of itself on the Shellback: its eyes, each going its own way on its stalk, drawing in
## to blink and looking about, a wave that runs along its foot, and the trail of slime behind it.
## Its eyes stay in while it lies fallen, and it leaves no trail.
##
## The sheet's `stalks` stay on the figure, posed with the head and unseen: the eyes here are drawn
## in their place, and the figure is as tall as with them. A drawer takes the slime alone, has the
## eyes in ([method draw_in]) and lights the spiral on its shell ([method light_up]), a frame at a
## time.

const STALKS: StringName = &"stalks"
const HEAD: StringName = &"head"
const BODY: StringName = &"body"
const ARM: StringName = &"arm"
## How much nearer to white than the hot of what it wears the light in its spiral is: so near that
## what moves in its shell leaves the light alone, and it is told from the rest at a glance.
const PALER: float = 0.6
## Times a second its eyes are looked at, every other beat: they move by whole pixels, a few a
## second.
const LOOKS: float = 15.0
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
## The columns after which the world's dither begins again.
const DITHERS: int = 4

## Per eye, its stalk and the eye, on the head's canvas; the foot, on the body's; and the slime,
## here: as they are now.
var stalks: Array[PixelInk] = [PixelInk.new(), PixelInk.new()]
var foot: PixelInk
var slime: PixelInk
## What is lit of the spiral on its shell, on the arm's canvas.
var light := PixelInk.new()

## The foot at each pixel its wave may be at; the slime for each place it may begin at in the
## world's dither, and in each of those for each place its glint may be at; and none of it.
var _feet: Array[PixelInk] = []
var _slimes: Array[PixelInk] = []
var _dry := PixelInk.new()
var _on_head: Node2D
var _on_body: Node2D
var _on_arm: Node2D
## The pixels of the spiral, from its shell's rim to the middle; how many of them are lit, and
## whether white; and what a drawer has asked for since they were last looked at.
var _spiral: PackedVector2Array = []
var _lit: int = 0
var _white: bool = false
var _share: float = 0.0
var _whitened: bool = false
## Per eye: the pixel its stalk ends on when it is all the way out, the one it ends on now, how far
## out it is (0 to 1) and whether it looks ahead.
var _ends: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _tips: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _out: Array[float] = [1.0, 1.0]
var _ahead: Array[bool] = [true, true]
var _edge: Color
var _look: int = -1
var _crest: int = -1
var _slid: Vector2i = Vector2i.MIN
## How far its eyes are in, from 0 to 1: for its fall; as a drawer has asked since they were last
## looked at; and as they were then.
var _hidden: float = 0.0
var _asked: float = 0.0
var _tucked: float = 0.0


func head() -> Vector2:
	return _spot_on(HEAD, ROOTS[1])


## The top left pixel of eye [param index] on the head's canvas, where it shows.
func eye_at(index: int) -> Vector2:
	return _tips[index] - Vector2(1.0 if index == 0 else 0.0, 2.0)


## How far out of the head eye [param index] is, from 0 to 1.
func eye_out(index: int) -> float:
	return _out[index]


## Its eyes are [param share] (0 to 1) of the way in, in this frame: whoever has them in asks in
## each one. In the first in which nobody does, they are out.
func draw_in(share: float) -> void:
	_asked = clampf(share, 0.0, 1.0)


## The spiral on its shell is lit in this frame as far as [param share] (0 to 1) of the way from the
## rim to the middle, and is white with [param white]: whoever has it lit asks in each one, and who
## asks for the most has it. In the first in which nobody does, it is dark.
func light_up(share: float, white: bool = false) -> void:
	_share = maxf(_share, minf(share, 1.0))
	_whitened = _whitened or white


func dye(worn: DeepglowTone) -> void:
	super(worn)
	_edge = _rimmed(worn, Color.BLACK)
	_lit = -1
	_look = -1
	_crest = -1
	_slid = Vector2i.MIN
	_paint_feet()
	_paint_slime()


func _begin() -> void:
	_edge = _rimmed(tone, Color.BLACK)
	_paint_feet()
	_paint_slime()
	_parts[STALKS].visible = false
	_on_head = _open_canvas(_draw_stalks, HEAD)
	_on_body = _open_canvas(func() -> void: foot.draw_on(_on_body), BODY)
	_on_arm = _open_canvas(func() -> void: light.draw_on(_on_arm), ARM)
	for row: Dictionary in HeroExtras.ROWS[&"shellback"]:
		if row["part"] == ARM:
			_spiral.append_array(PackedVector2Array(row["points"] as Array))


func _taken_things() -> Array[Node2D]:
	return [self]


func _follow_pose() -> void:
	super()
	var lit: int = ceili(_share * _spiral.size())
	if lit != _lit or _whitened != _white:
		_lit = lit
		_white = _whitened
		_lay_light()
	_share = 0.0
	_whitened = false


func _move(delta: float) -> void:
	_stand(self)
	_hidden = move_toward(_hidden, 1.0 if down else 0.0, delta / HIDE)
	var tucked: float = maxf(_hidden, _asked)
	_asked = 0.0
	var look: int = floori(clock * LOOKS)
	# Once they are in, what shows of the stalks is still.
	if _look < 0 or tucked != _tucked or (look != _look and tucked < 1.0):
		_tucked = tucked
		_look_about(_look < 0)
		_look = look
	var crest: int = floori(clock * WAVE_PACE) % WAVE
	if crest != _crest and not down:
		_crest = crest
		foot = _feet[crest]
		_on_body.queue_redraw()
	var slid := Vector2i(floori(clock * GLINT_PACE), _world_column())
	if down:
		slid = Vector2i.MAX
	if slid != _slid:
		_slid = slid
		_lay_slime()


func _draw() -> void:
	slime.draw_on(self)


func _draw_stalks() -> void:
	for stalk: PixelInk in stalks:
		stalk.draw_on(_on_head)


## Lays what is lit of the spiral.
func _lay_light() -> void:
	var colour: Color = Color.WHITE if _white else tone.hot.lerp(Color.WHITE, PALER)
	light.clear()
	for index: int in _lit:
		light.put(_spiral[index], colour)
	_on_arm.queue_redraw()


## Moves each eye on, and lays one anew when it has moved a pixel, or [param anew].
func _look_about(anew: bool) -> void:
	for index: int in 2:
		var start: float = STARTS[index]
		var sway := Vector2(
			1.1 * sin(1.35 * clock + start) + 0.6 * sin(2.7 * clock + 3.0 * start),
			0.9 * sin(1.8 * clock + 1.7 * start)
		)
		var end: Vector2 = (ENDS[index] + sway).round()
		var into: float = fposmod(clock + BLINK_FROM[index], BLINK_EVERY[index]) / BLINK
		var drawn_in: float = maxf(sin(PI * into) if into < 1.0 else 0.0, _tucked)
		var out: float = 1.0 - DRAWN_IN * drawn_in
		var ahead: bool = sin(0.8 * clock + 2.3 * start) > 0.0
		if anew or end != _ends[index] or out != _out[index] or ahead != _ahead[index]:
			_ends[index] = end
			_out[index] = out
			_ahead[index] = ahead
			_lay_eye(index)
			_on_head.queue_redraw()


## Lays eye [param index]: its stalk in the figure's edge, and the eye, bright where it looks. The
## stalk leaves the head upright and bends out.
func _lay_eye(index: int) -> void:
	var stalk: PixelInk = stalks[index]
	stalk.clear()
	var root: Vector2 = ROOTS[index]
	var end: Vector2 = _ends[index]
	var bend := Vector2(end.x, root.y - 1.0)
	var last := Vector2.INF
	for point: int in STALK_POINTS + 1:
		var share: float = _out[index] * point / STALK_POINTS
		var at: Vector2 = root.lerp(bend, share).lerp(bend.lerp(end, share), share).round()
		if at != last:
			stalk.put(at, _edge)
			last = at
	_tips[index] = last
	if _out[index] <= EYE_FROM:
		return
	var corner: Vector2 = eye_at(index)
	stalk.run(corner, 2, tone.colour)
	stalk.run(corner + Vector2.DOWN, 2, tone.colour)
	stalk.put(corner + Vector2(1.0 if _ahead[index] else 0.0, 1.0), tone.hot)


## Paints the foot in the colours worn, for each pixel a crest of its wave may be at.
func _paint_feet() -> void:
	_feet.clear()
	for crest: int in WAVE:
		var ink := PixelInk.new()
		ink.run(FOOT, FOOT_LENGTH, tone.dim)
		for x: int in range(crest - WAVE, FOOT_LENGTH, WAVE):
			var from: int = maxi(x, 0)
			var length: int = mini(x + CREST, FOOT_LENGTH) - from
			if length > 0:
				ink.run(FOOT + Vector2(from, 0), length, tone.colour)
		_feet.append(ink)
	foot = _feet[0]


## Lays the slime where the world's dither has it, with its glint as far along as it is by now.
func _lay_slime() -> void:
	slime = _dry
	if not down:
		var column: int = int(_mirror.scale.x) * _slid.y
		var glint: int = posmod(column + _slid.x - SLIME_FROM, GLINT_EVERY)
		slime = _slimes[posmod(column, DITHERS) * GLINT_EVERY + glint]
	queue_redraw()


## Paints the slime in the colours worn, for each place in the dither and each of its glint's.
func _paint_slime() -> void:
	_slimes.clear()
	for start: int in DITHERS:
		for glint: int in GLINT_EVERY:
			var ink := PixelInk.new()
			for i: int in SLIME_LENGTH:
				if _has_slime(start, i):
					var shade: float = SLIME_SHADE - SLIME_FADE * i
					var colour: Color = tone.colour * Color(shade, shade, shade)
					colour = tone.hot if i % GLINT_EVERY == glint else colour
					ink.put(Vector2(-SLIME_FROM - i, 0.0), colour)
			_slimes.append(ink)
	slime = _dry


## Whether pixel [param i] of the trail is there, the feet on column [param column].
static func _has_slime(column: int, i: int) -> bool:
	return dither(column - SLIME_FROM - i, 1) >= float(i) / SLIME_LENGTH
