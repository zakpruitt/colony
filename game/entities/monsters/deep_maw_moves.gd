class_name DeepMawMoves
extends MonsterMoves
## The Deep Maw (docs/style-bible.md, "Monsters in Deepglow") stands 3 pixels into the floor and
## breathes, its jaws moving between its frames, its tail swaying. Its lure, a dark stalk arcing up
## and over to a hot pulsing disc in front of it, sways, drips and sheds motes; strands with a
## running bead hang between its teeth while its mouth is open, its lower lip drips and sparks
## drift from its throat. Its attack is a snap: the jaws open wide and the lure brightens, then
## they shut as it lunges 9 forward, and at the blow a full wave ahead of it and fourteen sparks.

## The blow on the mock-up's clock: its wind-up is stretched to land here, so the jaws are shut
## and it is furthest forward as the game's blow lands.
const LANDS: float = 2.02
## How far into the floor it stands, and how far it bobs about that.
const SINK: float = 3.0
const SINK_BOB: float = 1.5
## How open its jaws are at rest, and how far that breathes either way: under 0.2 it shows frame
## 0, over 0.95 frame 2, frame 1 between.
const JAWS_REST: float = 0.45
const JAWS_BREATH: float = 0.3
## The lure: the body pixel its stalk grows from, how far ahead and below its tip hangs, how high
## the stalk arcs, how many steps it is drawn in; the disc under the tip, its radius.
const LURE_ROOT: Vector2i = Vector2i(29, 7)
const LURE_REACH: Vector2 = Vector2(24.0, 5.0)
const LURE_ARC: float = 9.0
const STALK: int = 14
const DISC_BELOW: float = 2.0
const DISC_RADIUS: float = 2.2
## Motes falling off the lure each second; its drip, the most pixels, its run and start, from how
## far under the tip.
const LURE_MOTES: float = 5.0
const LURE_DRIP_BELOW: float = 5.0
const LURE_MOST: int = 4
const LURE_RATE: float = 0.45
const LURE_SEED: float = 0.1
## The strands between the teeth: the mouth's corner column and row, how far behind the corner
## each strand hangs, and each frame's slope of the jaws (frame 0's has none).
const CORNER_X: int = 19
const MOUTH_ROW: float = 27.0
const STRAND_DEPTHS: PackedInt32Array = [22, 16, 10]
const SLOPES: PackedFloat32Array = [0.26, 0.42, 0.6]
## The lower lip's drip: where, the most pixels, its run and start.
const LIP: Vector2i = Vector2i(47, 32)
const LIP_MOST: int = 5
const LIP_RATE: float = 0.35
const LIP_SEED: float = 0.6
## Sparks drifting up from its throat each second, from where.
const THROAT_SPARKS: float = 4.0
const THROAT: Vector2 = Vector2(2.0, -22.0)
## The snap: the wave's middle ahead of its feet, its life and reach either way; the sparks
## thrown forward, how many, from where.
const WAVE_AHEAD: float = 18.0
const WAVE_LIFE: float = 0.5
const WAVE_REACH: float = 40.0
const SPARKS: int = 14
const SPARKS_FROM: Vector2 = Vector2(22.0, -24.0)

## The stalk's arc at each of its steps, and the lure's disc: worked out once. Per frame and
## strand, its first and last row (none where it is too short to hang).
static var _arc: PackedFloat32Array = []
static var _disc: PackedVector2Array = []
static var _strand_rows: PackedVector2Array = []
## The sheet's pivot: a pixel of the body (which has no pivot or turn of its own) stands where the
## figure's transform puts it from here.
static var _pivot: Vector2 = -Vector2.ONE
static var _fill: Color = Color.BLACK

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and where its wave runs from; none before the first.
var _struck_at: float = -INF
var _wave_x: float = 0.0
var _lure_was: float = 0.0
var _lip_was: float = 0.0
## The wind-up and the snap, and the lure's tip, as last posed.
var _wide: float = 0.0
var _snap: float = 0.0
var _tip: Vector2 = Vector2.ZERO
var _posed: bool = false


func _init() -> void:
	if _arc.is_empty():
		_work_out_shapes()
		_fill = Deepglow.colour(&"fill")
	if _pivot.x < 0.0:
		_pivot = Vector2(
			PixelSheet.load_sheet(CharacterSprite.MONSTERS_DIR + "/deep_maw.png").pivot
		)


func lead() -> float:
	return 0.8


func tail() -> float:
	return 2.4 - LANDS


func pose(body: MonsterBody) -> void:
	_posed = true
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var t: float = body.t
	_snap = bump(u, 1.92, 2.02, 2.4)
	_wide = bump(u, 1.2, 1.85, 1.95)
	var jaws: float = JAWS_REST + JAWS_BREATH * sin(t * 1.6) + _wide - 2.0 * _snap
	body.frame = 2 if jaws > 0.95 else (1 if jaws > 0.2 else 0)
	body.part(&"tail", -sin(t * 2.4) * 10.0)
	body.shift = Vector2(-(3.0 * _wide - 9.0 * _snap), SINK + sin(t * 1.3) * SINK_BOB)
	body.lean = 3.0 * _wide - 5.0 * _snap
	var root: Vector2 = body.at_pixel(&"body", LURE_ROOT)
	_tip = root + Vector2(LURE_REACH.x - sin(t * 1.9) * 3.0, LURE_REACH.y + sin(t * 2.7) * 2.0)
	if _rng.randf() < body.delta * LURE_MOTES:
		var at: Vector2 = _tip + Vector2(_rng.randf_range(-3.0, 3.0), DISC_BELOW)
		var velocity := Vector2(_rng.randf_range(-3.0, 3.0), 6.0 + _rng.randf() * 6.0)
		body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.7)
	if _rng.randf() < body.delta * THROAT_SPARKS:
		var at: Vector2 = body.shift.round() + THROAT
		var velocity := Vector2(20.0 + _rng.randf() * 20.0, -6.0 - _rng.randf() * 14.0)
		body.shed(MonsterMoves.Bit.MOTE, at, velocity, 0.6)
	var lure: float = fposmod(t * LURE_RATE + LURE_SEED, 1.0)
	if lure < _lure_was:
		var end: Vector2 = (
			_tip.round() + Vector2(0.0, LURE_DRIP_BELOW + _length(_lure_was, LURE_MOST))
		)
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_lure_was = lure
	var lip: float = fposmod(t * LIP_RATE + LIP_SEED, 1.0)
	if lip < _lip_was and _snap < 0.1:
		var end: Vector2 = body.at_pixel(&"body", LIP) + Vector2(0.0, _length(_lip_was, LIP_MOST))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_lip_was = lip


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	var feet: Vector2 = body.shift.round()
	_wave_x = feet.x + WAVE_AHEAD
	for i: int in SPARKS:
		var at: Vector2 = feet + SPARKS_FROM + Vector2(_rng.randf_range(-5.0, 5.0), 0.0)
		var velocity := Vector2(30.0 + _rng.randf() * 110.0, -70.0 + _rng.randf() * 110.0)
		body.shed(MonsterMoves.Bit.SPARK, at.round(), velocity, 0.4 + _rng.randf() * 0.4)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	# Its lure's tip is placed as it is posed: before that there is no stalk to draw.
	if not _posed:
		return
	var light: DeepglowTone = body.light
	var t: float = body.t
	_draw_lure(body, canvas)
	var drip_top: Vector2 = _tip.round() + Vector2(0.0, LURE_DRIP_BELOW)
	_draw_strand(canvas, drip_top, t, LURE_RATE, LURE_SEED, LURE_MOST, light)
	if _snap < 0.1:
		if body.frame >= 1:
			_draw_teeth_strands(body, canvas)
		var lip: Vector2 = body.at_pixel(&"body", LIP)
		_draw_strand(canvas, lip, t, LIP_RATE, LIP_SEED, LIP_MOST, light)
	var age: float = t - _struck_at
	if age >= 0.0 and age < WAVE_LIFE:
		_draw_wave(canvas, age / WAVE_LIFE, light)


## The lure: a black stalk arcing from its brow to the tip, and a hot disc under the tip whose rim
## goes hot as it pulses and stays hot in the wind-up.
func _draw_lure(body: MonsterBody, canvas: CanvasItem) -> void:
	var root: Vector2 = body.at_pixel(&"body", LURE_ROOT)
	for i: int in STALK + 1:
		var share: float = float(i) / STALK
		dot(canvas, root.lerp(_tip, share) - Vector2(0.0, _arc[i]), _fill)
	var pulse: float = 0.75 + 0.25 * sin(body.t * 4.0)
	var rim: Color = body.light.hot if pulse + _wide > 0.9 else body.light.colour
	var middle: Vector2 = (_tip + Vector2(0.0, DISC_BELOW)).floor()
	for offset: Vector2 in _disc:
		dot(canvas, middle + offset, body.light.hot if offset == Vector2.ZERO else rim)


## Between the teeth of the frame showing: a dim dotted strand from the upper fangs to the
## lower at each depth, with a pale bead running down it.
func _draw_teeth_strands(body: MonsterBody, canvas: CanvasItem) -> void:
	var form: Transform2D = body.figure()
	for i: int in STRAND_DEPTHS.size():
		var rows: Vector2 = _strand_rows[body.frame * STRAND_DEPTHS.size() + i]
		if rows.x > rows.y:
			continue
		var column: int = CORNER_X + STRAND_DEPTHS[i]
		for y: int in range(int(rows.x), int(rows.y) + 1):
			if (y + i) % 2 == 0:
				dot(canvas, _on_body(form, Vector2i(column, y)), body.light.dim)
		var bead: int = roundi(lerpf(rows.x, rows.y, fposmod(body.t * 0.5 + i * 0.37, 1.0)))
		dot(canvas, _on_body(form, Vector2i(column, bead)), body.light.colour)


## Body pixel [param pixel] where the figure's transform [param form] puts it: what
## [method MonsterBody.at_pixel] gives for the body, with the transform taken once.
static func _on_body(form: Transform2D, pixel: Vector2i) -> Vector2:
	return (form * (Vector2(pixel) + Vector2(0.5, 0.5) - _pivot)).floor()


## A strand hanging from [param top]: it stretches, thins past seven tenths of its run, and lets go.
func _draw_strand(
	canvas: CanvasItem,
	top: Vector2,
	t: float,
	rate: float,
	start: float,
	most: int,
	light: DeepglowTone
) -> void:
	var run: float = fposmod(t * rate + start, 1.0)
	var length: int = _length(run, most)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		dot(canvas, top + Vector2(0.0, j), light.hot if j == length - 1 else light.colour)


## A wave running both ways along the floor from ahead of it, [param share] of its run.
func _draw_wave(canvas: CanvasItem, share: float, light: DeepglowTone) -> void:
	var reach: float = WAVE_REACH * (1.0 - (1.0 - share) * (1.0 - share))
	var inner: float = reach - 12.0 * (1.0 - share) - 2.0
	var most: int = floori(reach)
	var gap: int = floori(inner) + 1 if inner >= 0.0 else 0
	var edge: int = floori(reach - 4.0) + 1 if reach >= 4.0 else 0
	_wave_runs(canvas, _wave_x, gap, most, 0.0, light.hot)
	_wave_runs(canvas, _wave_x, maxi(gap, edge), most, -1.0, light.colour)


## The columns [param first] to [param last] pixels either side of [param middle] on row
## [param y]: one run when they meet in the middle.
func _wave_runs(
	canvas: CanvasItem, middle: float, first: int, last: int, y: float, colour: Color
) -> void:
	if first > last:
		return
	if first == 0:
		_row(canvas, Vector2(middle - last, y), last * 2 + 1, colour)
		return
	_row(canvas, Vector2(middle - last, y), last - first + 1, colour)
	_row(canvas, Vector2(middle + first, y), last - first + 1, colour)


## A row of [param wide] pixels from [param at] in [param colour], drawn as one.
func _row(canvas: CanvasItem, at: Vector2, wide: int, colour: Color) -> void:
	if wide <= 0:
		return
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), Vector2(wide, 1)), colour)
	if recording:
		for x: int in wide:
			drawn.append(colour)
			drawn_at.append(at.floor() + Vector2(x, 0.0))


## The mock-up's [code]u[/code] for the game's [param u]: the wind-up from [code]2.0 - lead()[/code]
## to 2.0 stretched over the way to [constant LANDS], what follows [constant LANDS] less 2.0 later.
func _mock(u: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + LANDS - 2.0
	var start: float = 2.0 - lead()
	return start + (u - start) * (LANDS - start) / (2.0 - start)


## The stalk's arc, the lure's disc and the strands' rows for [method draw].
static func _work_out_shapes() -> void:
	for i: int in STALK + 1:
		_arc.append(sin(float(i) / STALK * PI) * LURE_ARC)
	var reach: int = ceili(DISC_RADIUS)
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			if x * x + y * y <= DISC_RADIUS * DISC_RADIUS + 0.3:
				_disc.append(Vector2(x, y))
	for frame: int in SLOPES.size():
		for depth: int in STRAND_DEPTHS:
			var open: float = depth * SLOPES[frame] + 0.5
			var first: float = roundf(MOUTH_ROW - open + 4.0)
			var last: float = roundf(MOUTH_ROW + open - 4.0)
			_strand_rows.append(Vector2(first, last) if last - first >= 4.0 else Vector2(1, 0))


static func _length(run: float, most: int) -> int:
	return 1 + floori(run * most)
