class_name CharmerSnake
extends RefCounted
## The Charmer's snake for as long as an ability shows it: stretched out, grown, or with a lump of
## something in it. Its body is laid along a line of points, as thick as it is there, black between
## bands that run along it: whole ([method lay]) or a part at a time, each part over those before it
## ([method lay_part]). Its head is one of two pictures ([method lay_head], [method lay_big_head]).
## What is laid is painted over the figures ([member over]) or behind them ([member behind]).
##
## It is laid anew only when it moves, in lists that keep their room.

## The most ribs a part of a body has: one a pixel of its line's longer way.
const MOST: int = 640
## How far it is from one band to the next, as pixels for a body one pixel thick each way and for
## each pixel more; and how much of that is lit.
const APART: Vector2 = Vector2(4.8, 2.2)
const LIT: float = 0.3
## How far from its middle a lump makes it thicker.
const LUMP: float = 5.5
## Its two heads, looking right, a letter a pixel: `#` black, `m` dim, `o` the colour, `w` white.
## The first rows are its upper jaw's, the rest its lower's; it opens between them.
const SMALL: Array[String] = [".mmmm.", "m#w##m", "m###mo", ".mmmm."]
const SMALL_OPEN: Array[String] = [".mmmm.", "m#w##m", ".###ow", "m##m..", ".###ow", ".mmmm."]
const BIG: Array[String] = [
	"....mmmmmmm.....",
	"..mm########m...",
	".m###w#######mm.",
	"m###w#w#######mm",
	"m##############m",
	"m##############o",
	"m#############oo",
	"m############oo.",
	".m##########m...",
	"...mmmmmmmmm....",
]
## Which pixel of each lies on the end of its body, how many rows of the big one are its upper
## jaw's, and the lines it has asleep, its shut eye and its mouth: from where, in which row and
## how long.
const SMALL_NAPE: Vector2 = Vector2(2, 2)
const SMALL_OPEN_NAPE: Vector2 = Vector2(2, 3)
const BIG_NAPE: Vector2 = Vector2(5, 6)
const BIG_UPPER: int = 7
const LID: Vector3i = Vector3i(3, 3, 4)
const MOUTH: Vector3i = Vector3i(8, 7, 6)
## How far the big one's jaws go up and down at the snout as it opens, and how far down the lower
## one is moved.
const GAPES: Vector2 = Vector2(5.0, 4.0)
const DROPS: float = 2.0
## Its fangs, open: how far from the nape each is, and how long.
const FANGS: Array[int] = [2, 9]
const FANG: int = 4
## Its tongue, from the big head's nape: where it comes out, how long it is, and how long its fork.
const TONGUE := Vector2(11, 0)
const TONGUE_LONG: int = 5
const FORK: int = 2

var over := CharmerInk.new()
var behind := CharmerInk.new()
## How many pixels thick it is each way from its middle, at its head and at its other end.
var thick: Vector2 = Vector2.ONE:
	set(value):
		thick = value
		apart = APART.x + APART.y * maxf(value.x, value.y)
## The lumps in it: how far from its head each is, along its line, and how much thicker it is there.
var lumps: PackedVector2Array = []
## How far its bands have run toward its head, in pixels, and how far it is from one to the next.
var run: float = 0.0
var apart: float = APART.x + APART.y
## How long the line laid last is.
var long: float = 0.0
## The lowest row it is painted in.
var floor_at: float = INF
## Whether its scales are pale.
var pale: bool = false
## How often it has been laid anew.
var laid: int = 0

var _worn: DeepglowTone
var _fill: Color
## A band's colour and that of its under side, as it is, and pale.
var _bands: Array[Color] = []
var _shades: Array[Color] = []
var _colours: Dictionary[String, Color] = {}
## Of each rib of the part being laid: its first pixel, how many it has, below 0 for one that lies
## level across an upright stretch, and whether it is in a band.
var _corners: PackedVector2Array = []
var _counts: PackedInt32Array = []
var _lit: PackedByteArray = []
var _ribs: int = 0


func _init() -> void:
	_corners.resize(MOST)
	_counts.resize(MOST)
	_lit.resize(MOST)


## Has it painted in [param worn]'s colours, its black [param dark].
func dress(worn: DeepglowTone, dark: Color) -> void:
	_worn = worn
	_fill = dark
	_bands = [worn.colour, pale_of(worn)]
	_shades = [shade_of(worn), pale_shade_of(worn)]
	_colours = {"#": dark, "m": worn.dim, "o": worn.colour, "w": Color.WHITE}


## The colour of the under side of a band.
static func shade_of(worn: DeepglowTone) -> Color:
	return worn.dim.lerp(worn.colour, 0.5)


## The colour of a band as its scales are pale.
static func pale_of(worn: DeepglowTone) -> Color:
	return worn.dim.lerp(worn.hot, 0.9)


## And of its under side.
static func pale_shade_of(worn: DeepglowTone) -> Color:
	return worn.dim.lerp(worn.hot, 0.55)


## Takes away what has been laid.
func clear() -> void:
	laid += 1
	over.clear()
	behind.clear()


## Lays its body through the first [param count] of [param line], its head's end first, as thick as
## [member thick] has it and with its [member lumps]: over the figures as far as point
## [param hidden], and behind them from there on.
func lay(line: PackedVector2Array, count: int, hidden: int = MOST) -> void:
	long = 0.0
	for i: int in range(1, count):
		long += line[i - 1].distance_to(line[i])
	var gone: float = 0.0
	for i: int in range(1, count):
		if i - 1 == hidden:
			_close(over)
		var next: float = gone + line[i - 1].distance_to(line[i])
		var from: float = lerpf(thick.x, thick.y, gone / long)
		_lay_stretch(line[i - 1], line[i], from, lerpf(thick.x, thick.y, next / long), gone)
		gone = next
	_close(over if hidden >= count - 1 else behind)


## Lays a part of its body in [param ink] through the first [param count] of [param line], at each
## as thick each way as [param radii] has it. Its bands are counted on from [param gone] pixels;
## how many there are at its end.
func lay_part(
	line: PackedVector2Array, radii: PackedFloat32Array, count: int, gone: float, ink: CharmerInk
) -> float:
	for i: int in range(1, count):
		_lay_stretch(line[i - 1], line[i], radii[i - 1], radii[i], gone)
		gone += line[i - 1].distance_to(line[i])
	_close(ink)
	return gone


## Lays the ribs of the stretch from [param from] to [param to], [param thick_from] and
## [param thick_to] pixels thick each way at its ends, its first [param gone] pixels along.
func _lay_stretch(
	from: Vector2, to: Vector2, thick_from: float, thick_to: float, gone: float
) -> void:
	var way: Vector2 = to - from
	var level: bool = absf(way.x) >= absf(way.y)
	var main: float = way.x if level else way.y
	var first: int = roundi(from.x if level else from.y)
	var last: int = roundi(to.x if level else to.y)
	if first == last:
		return
	var slope: float = (way.y if level else way.x) / main
	var wider: float = sqrt(1.0 + slope * slope)
	var side: float = from.y if level else from.x
	var start: float = from.x if level else from.y
	var ribs: int = absi(last - first)
	var each: float = way.length() / ribs
	var step: int = signi(last - first)
	for rib: int in mini(ribs, MOST - _ribs):
		var along: int = first + rib * step
		var half: float = lerpf(thick_from, thick_to, float(rib) / ribs)
		for lump: Vector2 in lumps:
			var off: float = (gone - lump.x) / LUMP
			if absf(off) < 2.5:
				half += lump.y * exp(-off * off)
		var pixels: int = maxi(roundi((2.0 * half + 1.0) * wider), 1)
		var corner: float = roundf(side + slope * (along - start) - (pixels - 1) / 2.0)
		if level:
			pixels = mini(pixels, int(minf(floor_at - corner + 1.0, 1000.0)))
		elif along > floor_at:
			pixels = 0
		_corners[_ribs] = Vector2(along, corner) if level else Vector2(corner, along)
		_counts[_ribs] = maxi(pixels, 0) if level else -pixels
		_lit[_ribs] = 1 if fposmod(gone + run, apart) < apart * LIT else 0
		_ribs += 1
		gone += each


## Puts the ribs laid into [param ink], the edges of all of them under the inside of all of them.
func _close(ink: CharmerInk) -> void:
	var band: Color = _bands[1 if pale else 0]
	var shade: Color = _shades[1 if pale else 0]
	for i: int in _ribs:
		var pixels: int = _counts[i]
		var colour: Color = band if _lit[i] == 1 and absi(pixels) <= 3 else _worn.dim
		if pixels > 0:
			ink.column(_corners[i], pixels, colour)
		elif pixels < 0:
			ink.run(_corners[i], -pixels, colour)
	for i: int in _ribs:
		var inside: int = absi(_counts[i]) - 2
		var lit: bool = _lit[i] == 1
		if inside <= 0 or (lit and inside == 1):
			continue
		var level: bool = _counts[i] > 0
		var at: Vector2 = _corners[i] + (Vector2.DOWN if level else Vector2.RIGHT)
		var upper: int = ceili(inside * 0.5) if lit else inside
		var under: Vector2 = at + (Vector2.DOWN if level else Vector2.RIGHT) * upper
		if level:
			ink.column(at, upper, band if lit else _fill)
			if inside > upper:
				ink.column(under, inside - upper, shade)
		else:
			ink.run(at, upper, band if lit else _fill)
			if inside > upper:
				ink.run(under, inside - upper, shade)
	_ribs = 0


## Lays its head as it is on the hood, its nape at [param at], looking right for a [param way] of 1
## and left for -1, its jaws open when it [param bites].
func lay_head(at: Vector2, way: float, bites: bool) -> void:
	var rows: Array[String] = SMALL_OPEN if bites else SMALL
	var nape: Vector2 = SMALL_OPEN_NAPE if bites else SMALL_NAPE
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				var spot := Vector2((x - nape.x) * way, y - nape.y)
				over.put(at.round() + spot, _colours[row[x]])


## Lays its head as big as a barrel in [param ink], its nape at [param at], looking [param way] and
## [param open] of the way open, from 0 to 1. [param asleep], on its own loops, it has its eye shut
## and a bright edge.
func lay_big_head(
	ink: CharmerInk, at: Vector2, way: float, open: float, asleep: bool = false
) -> void:
	for y: int in BIG.size():
		var row: String = BIG[y]
		var upper: bool = y < BIG_UPPER
		var down: float = 0.0 if upper else DROPS * open
		var gape: float = -GAPES.x * open if upper else GAPES.y * open
		for x: int in row.length():
			if row[x] == ".":
				continue
			var spot := Vector2((x - BIG_NAPE.x) * way, y - BIG_NAPE.y + down)
			spot.y = roundf(spot.y + gape * x / row.length())
			var colour: Color = _colours[row[x]]
			if asleep and row[x] != "#":
				colour = _fill if row[x] == "w" else _worn.colour
			ink.put(at.round() + spot, colour)
	if asleep:
		_lay_line_on(ink, at, way, LID, Color.WHITE)
		_lay_line_on(ink, at, way, MOUTH, _worn.colour)
	if open < 0.3:
		return
	for fang: int in FANGS:
		var root: float = roundf(-GAPES.x * open * (fang + BIG_NAPE.x) / BIG[0].length())
		ink.column(at.round() + Vector2(fang * way, root + 1.0), FANG, Color.WHITE)


## Lays [param line] of its big head ([constant LID]) in [param colour].
func _lay_line_on(ink: CharmerInk, at: Vector2, way: float, line: Vector3i, colour: Color) -> void:
	var from: float = line.x - BIG_NAPE.x if way > 0.0 else BIG_NAPE.x - line.x - line.z + 1.0
	ink.run(at.round() + Vector2(from, line.y - BIG_NAPE.y), line.z, colour)


## Lays the tongue of its big head, whose nape is at [param at], looking [param way]: its fork up
## or, for a [param fork] of 1, down.
func lay_tongue(ink: CharmerInk, at: Vector2, way: float, fork: float) -> void:
	var root: Vector2 = at.round() + Vector2(TONGUE.x * way, TONGUE.y)
	for x: int in TONGUE_LONG:
		var bent: float = maxf(x - (TONGUE_LONG - FORK - 1), 0.0) * fork
		ink.put(root + Vector2(x * way, bent), _worn.hot)
