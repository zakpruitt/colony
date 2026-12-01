class_name ClayColossusMoves
extends MonsterMoves
## The Clay Colossus (docs/style-bible.md, "Monsters in Deepglow") stands still. Its kiln burns,
## eleven flames reshuffled eight times a second; one eye slides along its slit; the kiln runs
## over in a dashed trickle with two beads, drops falling at the foot, and a strand hangs from the
## other lip; sparks rise from the kiln and the shoulders. Its attack is a stomp: both arms go
## overhead, the body rises and drops, the flames grow, and at the blow a full wave along the
## floor, sixteen shards and sixteen sparks.

## The blow on the mock-up's clock: its wind-up is stretched to land here, so the stomp is lowest
## as the game's blow lands.
const LANDS: float = 2.05
## The kiln: how many flames, the first one's foot (the rest step back from it), and how many
## times a second they are reshuffled.
const FLAMES: int = 11
const KILN: Vector2i = Vector2i(32, 28)
const RESHUFFLE: float = 8.0
## The eye: its row on the head, the slit's first column (where the bar's left end is at the
## far end of its slide) and how far the bar slides.
const EYE_ROW: int = 6
const EYE_FROM: int = 22
const EYE_SLIDE: float = 7.0
const EYE_WIDE: int = 3
## The trickle down the leg: its column, first and last row; its dashes shift so many pixels a
## second; the two beads' runs a second and their starts.
const RUN_X: int = 33
const RUN: Vector2i = Vector2i(29, 47)
const DASH_SPEED: float = 6.0
const BEAD_RATE: float = 0.45
const BEAD_SEEDS: Array[float] = [0.0, 0.5]
## Where each bead's drop falls, beside the foot.
const DROP_BESIDE: Array[float] = [1.0, -1.0]
## The strand from the other lip: where it hangs, the most pixels it stretches, its run.
const LIP: Vector2i = Vector2i(21, 29)
const LIP_MOST: int = 5
const LIP_RATE: float = 0.35
const LIP_SEED: float = 0.3
## The arms: the front one's shoulder and a fist pixel; the back one's fist is the mirror's column.
const SHOULDER: Vector2i = Vector2i(44, 15)
const FIST: Vector2i = Vector2i(44, 36)
const FIST_BACK_X: int = 10
## Sparks rising: so many a second from the kiln, and from the shoulders, from where.
const KILN_SPARKS: float = 5.0
const KILN_SPARK_AT: Vector2 = Vector2(0.0, -34.0)
const SHOULDER_SPARKS: float = 3.0
const SHOULDER_SPARK_AT: Vector2 = Vector2(15.0, -41.0)
## The stomp: shards either side of its feet, how far out and how many each side; the sparks
## from the kiln; the wave's seconds and reach either way.
const SHARDS_OUT: float = 14.0
const SHARDS_A_SIDE: int = 8
const SPARKS: int = 16
const SPARKS_AT: Vector2 = Vector2(0.0, -30.0)
const WAVE_LIFE: float = 0.5
const WAVE_REACH: float = 40.0
## The two sides the stomp throws shards to.
const SIDES: Array[float] = [-1.0, 1.0]
## How many reshuffles the flames' heights are worked out for before they repeat.
const SHUFFLES: int = 64

## Each flame's own height, 0 to 3, for each reshuffle, worked out once.
static var _heights: PackedByteArray = []
## The sheet's pivot, read once: a pixel of the body (which has no pivot of its own) stands where
## the figure's transform puts it from here.
static var _pivot: Vector2 = -Vector2.ONE

var _rng: RandomNumberGenerator
## The game's clock when its last blow landed, and where along the floor; none before the first.
var _struck_at: float = -INF
var _wave_x: float = 0.0
var _beads_were: PackedFloat32Array = [0.0, 0.0]
var _lip_was: float = 0.0
## How much the stomp makes the flames grow, as last posed.
var _flare: float = 0.0


func lead() -> float:
	return 1.0


func tail() -> float:
	return 2.9 - LANDS


func pose(body: MonsterBody) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = hash(body.t)
	var u: float = _mock(body.u)
	var up: float = bump(u, 1.0, 1.8, 1.95)
	var down: float = bump(u, 1.92, 2.05, 2.9)
	var raise: float = 150.0 * up - 14.0 * down
	body.part(&"arm_l", -raise)
	body.part(&"arm_r", raise)
	body.part(&"head", 0.0, Vector2(0.0, roundf(-2.0 * up + (1.0 if down > 0.5 else 0.0))))
	body.shift = Vector2(0.0, -roundf(3.0 * up))
	body.squash = Vector2(1.0, 1.0 - 0.05 * down)
	_flare = up + down
	var feet: Vector2 = body.shift.round()
	if _rng.randf() < body.delta * KILN_SPARKS:
		var at: Vector2 = feet + KILN_SPARK_AT + Vector2(_rng.randf_range(-4.0, 4.0), 0.0)
		var velocity := Vector2(_rng.randf_range(-7.0, 7.0), -16.0 - _rng.randf() * 20.0)
		body.shed(MonsterMoves.Bit.MOTE, at.round(), velocity, 0.7 + _rng.randf() * 0.5)
	if _rng.randf() < body.delta * SHOULDER_SPARKS:
		var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var at: Vector2 = feet + Vector2(side * SHOULDER_SPARK_AT.x, SHOULDER_SPARK_AT.y)
		var velocity := Vector2(_rng.randf_range(-4.0, 4.0), -12.0 - _rng.randf() * 14.0)
		body.shed(MonsterMoves.Bit.MOTE, at, velocity, 0.7)
	for i: int in BEAD_SEEDS.size():
		var run: float = fposmod(body.t * BEAD_RATE + BEAD_SEEDS[i], 1.0)
		if run < _beads_were[i]:
			var foot: Vector2 = body.at_pixel(&"body", Vector2i(RUN_X, RUN.y))
			var at: Vector2 = foot + Vector2(DROP_BESIDE[i], 0.0)
			body.shed(MonsterMoves.Bit.GOO, at, Vector2(0.0, 10.0), 1.6)
		_beads_were[i] = run
	var lip: float = fposmod(body.t * LIP_RATE + LIP_SEED, 1.0)
	if lip < _lip_was:
		var end: Vector2 = body.at_pixel(&"body", LIP) + Vector2(0.0, _length(_lip_was))
		body.shed(MonsterMoves.Bit.GOO, end, Vector2(0.0, 10.0), 1.6)
	_lip_was = lip


func landed(body: MonsterBody) -> void:
	_struck_at = body.t
	_wave_x = roundf(body.shift.x)
	var feet: Vector2 = body.shift.round()
	for side: float in SIDES:
		for i: int in SHARDS_A_SIDE:
			var at := Vector2(
				feet.x + side * SHARDS_OUT + _rng.randf_range(-5.0, 5.0),
				feet.y - 2.0 - _rng.randf() * 6.0
			)
			var velocity := Vector2(_rng.randf_range(-55.0, 55.0), -30.0 - _rng.randf() * 60.0)
			body.shed(MonsterMoves.Bit.SHARD, at.round(), velocity, 0.5 + _rng.randf() * 0.4)
	for i: int in SPARKS:
		var at: Vector2 = feet + SPARKS_AT + Vector2(_rng.randf_range(-4.0, 4.0), 0.0)
		var velocity := Vector2(_rng.randf_range(-60.0, 60.0), -40.0 - _rng.randf() * 90.0)
		body.shed(MonsterMoves.Bit.SPARK, at.round(), velocity, 0.6 + _rng.randf() * 0.5)


func draw(body: MonsterBody, canvas: CanvasItem) -> void:
	var light: DeepglowTone = body.light
	if _pivot.x < 0.0:
		_pivot = Vector2(
			PixelSheet.load_sheet(CharacterSprite.MONSTERS_DIR + "/clay_colossus.png").pivot
		)
	var form: Transform2D = body.figure()
	_draw_flames(body, canvas, form)
	var slide: int = roundi(EYE_SLIDE / 2.0 + EYE_SLIDE / 2.0 * sin(body.t * 0.9))
	var eye: Vector2 = body.at_pixel(
		&"head", Vector2i(EYE_FROM + roundi(EYE_SLIDE) - slide, EYE_ROW)
	)
	_block(canvas, eye, Vector2i(EYE_WIDE, 1), light.hot)
	_draw_trickle(body, canvas, form)
	_draw_lip(body, canvas, form)
	var age: float = body.t - _struck_at
	if age >= 0.0 and age < WAVE_LIFE:
		_draw_wave(canvas, age / WAVE_LIFE, light)


## The kiln's flames, each standing on its foot: three wide below, one above, swaying at the top,
## hot in their lower part, the top pixel flickering out every third ninth of a second. The feet
## stand in a row one pixel apart, as the figure never leans and is squashed only upright.
func _draw_flames(body: MonsterBody, canvas: CanvasItem, form: Transform2D) -> void:
	if _heights.is_empty():
		_work_out_heights()
	var shuffle: int = posmod(floori(body.t * RESHUFFLE), SHUFFLES)
	var grow: int = roundi(2.0 * _flare)
	var first: Vector2 = _on_body(form, KILN)
	var hot: Color = body.light.hot
	var pale: Color = body.light.colour
	for i: int in FLAMES:
		var foot: Vector2 = first - Vector2(i, 0.0)
		var high: int = 2 + _heights[shuffle * FLAMES + i] + grow
		var phase: float = i * 1.7
		var flicker: bool = posmod(floori(body.t * 9.0 + phase), 3) == 0
		var hot_rows: int = ceili(high * 0.4)
		var wide_rows: int = ceili(high * 0.45)
		_block(canvas, foot + Vector2(-1.0, 1 - hot_rows), Vector2i(3, hot_rows), hot)
		if wide_rows > hot_rows:
			var rows: int = wide_rows - hot_rows
			_block(canvas, foot + Vector2(-1.0, 1 - wide_rows), Vector2i(3, rows), pale)
		var top: int = high - 1 if flicker else high
		for j: int in range(wide_rows, top):
			var sway: float = (
				roundf(sin(body.t * 11.0 + phase + j * 0.6)) if j > high * 0.5 else 0.0
			)
			_block(canvas, foot + Vector2(-sway, -j), Vector2i.ONE, pale)


## The kiln's run down the leg: two pixels in three, the dashes shifting down, and two beads
## running down it. Its column stands where the figure's transform puts it, worked out once.
func _draw_trickle(body: MonsterBody, canvas: CanvasItem, form: Transform2D) -> void:
	var count: int = RUN.y - RUN.x + 1
	var shift: int = floori(body.t * DASH_SPEED)
	var top: Vector2 = _on_body(form, Vector2i(RUN_X, RUN.x))
	var i: int = 0
	while i < count:
		var place: int = posmod(i + shift, 3)
		if place == 0:
			i += 1
			continue
		var last: int = mini(i + (2 - place), count - 1)
		var from: Vector2 = _on_body(form, Vector2i(RUN_X, RUN.x + i))
		var to: Vector2 = _on_body(form, Vector2i(RUN_X, RUN.x + last)) if last > i else from
		_block(canvas, Vector2(top.x, from.y), Vector2i(1, int(to.y - from.y) + 1), body.light.dim)
		i = last + 1
	for start: float in BEAD_SEEDS:
		var run: float = fposmod(body.t * BEAD_RATE + start, 1.0)
		var at: int = mini(count - 1, floori(run * count))
		for j: int in range(maxi(0, at - 1), at + 1):
			var colour: Color = body.light.hot if j == at else body.light.colour
			dot(canvas, _on_body(form, Vector2i(RUN_X, RUN.x + j)), colour)


## A block of [param size] pixels from [param at] in [param colour], drawn as one.
func _block(canvas: CanvasItem, at: Vector2, size: Vector2i, colour: Color) -> void:
	if canvas != null:
		canvas.draw_rect(Rect2(at.floor(), Vector2(size)), colour)
	if recording:
		for y: int in size.y:
			for x: int in size.x:
				drawn.append(colour)
				drawn_at.append(at.floor() + Vector2(x, y))


## The strand from the kiln's other lip: it stretches, thins past seven tenths of its run, and
## lets go.
func _draw_lip(body: MonsterBody, canvas: CanvasItem, form: Transform2D) -> void:
	var run: float = fposmod(body.t * LIP_RATE + LIP_SEED, 1.0)
	var length: int = _length(run)
	var top: Vector2 = _on_body(form, LIP)
	for j: int in length:
		if run > 0.7 and j > 0 and j < length - 2 and j % 2 == 1:
			continue
		dot(canvas, top + Vector2(0.0, j), body.light.hot if j == length - 1 else body.light.colour)


## Body pixel [param pixel] where the figure's transform [param form] puts it: what
## [method MonsterBody.at_pixel] gives for the body, worked out with the transform taken once.
static func _on_body(form: Transform2D, pixel: Vector2i) -> Vector2:
	return (form * (Vector2(pixel) + Vector2(0.5, 0.5) - _pivot)).floor()


## A wave running both ways along the floor from its feet, [param share] of its run.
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
		_block(canvas, Vector2(middle - last, y), Vector2i(last * 2 + 1, 1), colour)
		return
	_block(canvas, Vector2(middle - last, y), Vector2i(last - first + 1, 1), colour)
	_block(canvas, Vector2(middle + first, y), Vector2i(last - first + 1, 1), colour)


## The mock-up's [code]u[/code] for the game's [param u]: the wind-up from [code]2.0 - lead()[/code]
## to 2.0 stretched over the way to [constant LANDS], what follows [constant LANDS] less 2.0 later.
func _mock(u: float) -> float:
	if u <= 0.0:
		return u
	if u >= 2.0:
		return u + LANDS - 2.0
	var start: float = 2.0 - lead()
	return start + (u - start) * (LANDS - start) / (2.0 - start)


## The flames' heights for every reshuffle, from a fixed seed so every Colossus burns alike.
static func _work_out_heights() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1956
	_heights.resize(SHUFFLES * FLAMES)
	for i: int in _heights.size():
		_heights[i] = rng.randi_range(0, 3)


static func _length(run: float) -> int:
	return 1 + floori(run * LIP_MOST)
