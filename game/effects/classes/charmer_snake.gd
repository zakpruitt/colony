class_name CharmerSnake
extends RefCounted
## The Charmer's snake for as long as an ability shows it: stretched out, grown, or with a lump of
## something in it. Its body is laid along a line of points from its head back ([method lay]), as
## thick as [member thick] and [member lumps] say, black between bands that run along it; its head
## is one of two pictures ([method lay_head]). What is laid is painted over the figures
## ([member over]) or behind them ([member behind]).
##
## It is laid anew only when it moves, in lists that keep their room.

## The most ribs a body has: one a pixel of its line's longer way.
const MOST: int = 640
## How far it is from one band to the next, as pixels for a body one pixel thick each way and for
## each pixel more; and how much of that is lit.
const APART: Vector2 = Vector2(4.8, 2.2)
const LIT: float = 0.3
## How far from its middle a lump makes it thicker.
const LUMP: float = 5.5
## Its two heads, looking right: a pixel a letter ([constant INKS]). The first rows are its upper
## jaw's, the rest its lower's; it opens between them.
const SMALL: Array[String] = [".mmmm.", "m#w##m", "m###mo", ".mmmm."]
const SMALL_OPEN: Array[String] = [".mmmm.", "m#w##m", ".###ow", "m##m..", ".###ow", ".mmmm."]
const BIG: Array[String] = [
	"....mmmmmmm.....",
	"..mm########m...",
	".m##w########mm.",
	"m##www########mm",
	"m##############m",
	"m##############o",
	"m#############oo",
	"m############oo.",
	".m##########m...",
	"...mmmmmmmmm....",
]
## Which pixel of each lies on the end of its body, and how many rows of the big one are its upper
## jaw's.
const SMALL_NAPE: Vector2 = Vector2(2, 2)
const SMALL_OPEN_NAPE: Vector2 = Vector2(2, 3)
const BIG_NAPE: Vector2 = Vector2(5, 6)
const BIG_UPPER: int = 7
## How far the big one's jaws go up and down at the snout as it opens, and how far down the lower
## one is moved.
const GAPES: Vector2 = Vector2(5.0, 4.0)
const DROPS: float = 2.0
## Its fangs, open: how far from the nape each is, and how long.
const FANGS: Array[int] = [2, 9]
const FANG: int = 4
const INKS: String = "#mocw"

var over := CharmerInk.new()
var behind := CharmerInk.new()
## How many pixels thick it is each way from its middle, at its head and at its other end.
var thick: Vector2 = Vector2.ONE
## The lumps in it: how far from its head each is, along its line, and how much thicker it is there.
var lumps: PackedVector2Array = []
## How far its bands have run toward its head, in pixels.
var run: float = 0.0
## How long the line laid last is.
var long: float = 0.0

## The colours it is painted in: black, dim, the colour, its shade under a band, hot, white.
var _fill: Color
var _edge: Color
var _band: Color
var _shade: Color
var _colours: Dictionary[String, Color] = {}
## Of each rib of the body being laid: its first pixel, how many it has, below 0 for one that lies
## level across an upright stretch, and whether it is in a band.
var _corners: PackedVector2Array = []
var _counts: PackedInt32Array = []
var _bands: PackedByteArray = []
var _ribs: int = 0


func _init() -> void:
	_corners.resize(MOST)
	_counts.resize(MOST)
	_bands.resize(MOST)


## Has it painted in [param worn]'s colours, its black [param dark].
func dress(worn: DeepglowTone, dark: Color) -> void:
	_fill = dark
	_edge = worn.dim
	_band = worn.colour
	_shade = shade_of(worn)
	_colours = {"#": dark, "m": worn.dim, "o": worn.colour, "c": worn.hot, "w": Color.WHITE}


## The colour of the under side of a band.
static func shade_of(worn: DeepglowTone) -> Color:
	return worn.dim.lerp(worn.colour, 0.5)


## Takes away what has been laid.
func clear() -> void:
	over.clear()
	behind.clear()


## Lays its body through the first [param count] of [param line], its head's end first: over the
## figures as far as point [param hidden], and behind them from there on.
func lay(line: PackedVector2Array, count: int, hidden: int = MOST) -> void:
	long = 0.0
	for i: int in range(1, count):
		long += line[i - 1].distance_to(line[i])
	var gone: float = 0.0
	_ribs = 0
	for i: int in range(1, count):
		if i - 1 == hidden:
			_close(over)
		gone = _lay_stretch(line[i - 1], line[i], gone)
	_close(over if hidden >= count - 1 else behind)


## Lays the stretch from [param from] to [param to], [param gone] pixels from its head; how far the
## end of it is.
func _lay_stretch(from: Vector2, to: Vector2, gone: float) -> float:
	var way: Vector2 = to - from
	var stretch: float = way.length()
	var level: bool = absf(way.x) >= absf(way.y)
	var main: float = way.x if level else way.y
	var first: int = roundi(from.x if level else from.y)
	var last: int = roundi(to.x if level else to.y)
	if first == last:
		return gone + stretch
	var slope: float = (way.y if level else way.x) / main
	var wider: float = sqrt(1.0 + slope * slope)
	var side: float = from.y if level else from.x
	var start: float = from.x if level else from.y
	var apart: float = APART.x + APART.y * maxf(thick.x, thick.y)
	var each: float = stretch / absi(last - first)
	var step: int = signi(last - first)
	for along: int in range(first, last, step):
		if _ribs == MOST:
			break
		var middle: float = side + slope * (along - start)
		var half: float = lerpf(thick.x, thick.y, gone / long)
		for lump: Vector2 in lumps:
			var off: float = (gone - lump.x) / LUMP
			if absf(off) < 2.5:
				half += lump.y * exp(-off * off)
		var pixels: int = maxi(roundi((2.0 * half + 1.0) * wider), 1)
		var corner: float = roundf(middle - (pixels - 1) / 2.0)
		_corners[_ribs] = Vector2(along, corner) if level else Vector2(corner, along)
		_counts[_ribs] = pixels if level else -pixels
		_bands[_ribs] = 1 if fposmod(gone + run, apart) < apart * LIT else 0
		_ribs += 1
		gone += each
	return gone


## Puts the ribs laid into [param ink], the edges of all of them under the inside of all of them.
func _close(ink: CharmerInk) -> void:
	for i: int in _ribs:
		var pixels: int = _counts[i]
		var colour: Color = _band if _bands[i] == 1 and absi(pixels) <= 3 else _edge
		if pixels > 0:
			ink.column(_corners[i], pixels, colour)
		else:
			ink.run(_corners[i], -pixels, colour)
	for i: int in _ribs:
		var inside: int = absi(_counts[i]) - 2
		var lit: bool = _bands[i] == 1
		if inside <= 0 or (lit and inside == 1):
			continue
		var level: bool = _counts[i] > 0
		var at: Vector2 = _corners[i] + (Vector2.DOWN if level else Vector2.RIGHT)
		var upper: int = ceili(inside * 0.5) if lit else inside
		var under: Vector2 = at + (Vector2.DOWN if level else Vector2.RIGHT) * upper
		if level:
			ink.column(at, upper, _band if lit else _fill)
			if inside > upper:
				ink.column(under, inside - upper, _shade)
		else:
			ink.run(at, upper, _band if lit else _fill)
			if inside > upper:
				ink.run(under, inside - upper, _shade)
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
## [param open] of the way open, from 0 to 1.
func lay_big_head(ink: CharmerInk, at: Vector2, way: float, open: float) -> void:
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
			ink.put(at.round() + spot, _colours[row[x]])
	if open < 0.3:
		return
	for fang: int in FANGS:
		var root: float = roundf(-GAPES.x * open * (fang + BIG_NAPE.x) / BIG[0].length())
		ink.column(at.round() + Vector2(fang * way, root + 1.0), FANG, Color.WHITE)
