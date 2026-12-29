class_name DruidStamp
extends RefCounted
## A small picture that the Druid's looks lay down: rows of letters ([constant INKS]), any other a
## gap, kept as runs of one ink and painted by one of its pixels. One with many runs is drawn as a
## texture, made once for each set of inks ([method dress]).

## The letters: black, the ability's dim, its colour as lines are painted in it, its hot and white
## ([member DruidLook.inks]).
const INKS: String = "#moOW"
## With no more runs than this it is painted run by run.
const FEW: int = 4
## Where it may be painted unless a caller says otherwise: any place there is.
const ANYWHERE := Rect2i(-1_000_000, -1_000_000, 2_000_000, 2_000_000)

static var _letters: PackedByteArray = INKS.to_ascii_buffer()
## Every picture, and the sets of inks that those of many runs have a texture for.
static var _made: Array[DruidStamp] = []
static var _dressed: Dictionary[PackedColorArray, bool] = {}

## Each run as its column and row from the picture's own pixel, its length and its ink.
var _runs: Array[Vector4i] = []
## The box they fill.
var _box := Rect2i()
## That box as a texture, by the inks it is painted in.
var _textures: Dictionary[PackedColorArray, ImageTexture] = {}


## The picture of [param rows], held by its pixel [param by].
func _init(rows: PackedStringArray, by: Vector2i) -> void:
	for y: int in rows.size():
		var row: PackedByteArray = rows[y].to_ascii_buffer()
		var x: int = 0
		while x < row.size():
			var from: int = x
			while x < row.size() and row[x] == row[from]:
				x += 1
			_add_run(Vector2i(from, y) - by, x - from, row[from])
	_made.append(self)


## The picture of [param inked], the letter of each of its pixels, held by the one at (0, 0).
static func of(inked: Dictionary[Vector2i, String]) -> DruidStamp:
	var stamp := DruidStamp.new(PackedStringArray(), Vector2i.ZERO)
	for place: Vector2i in inked:
		var letter: String = inked[place]
		if inked.get(place + Vector2i.LEFT) == letter:
			continue
		var long: int = 1
		while inked.get(place + Vector2i(long, 0)) == letter:
			long += 1
		stamp._add_run(place, long, letter.unicode_at(0))
	return stamp


func _add_run(from: Vector2i, long: int, letter: int) -> void:
	var ink: int = _letters.find(letter)
	if ink >= 0:
		var run := Rect2i(from, Vector2i(long, 1))
		_box = run if _runs.is_empty() else _box.merge(run)
		_runs.append(Vector4i(from.x, from.y, long, ink))


## Makes the textures of the pictures for each of [param sets] of inks. Call as a drawer is set up
## or its class changes what it wears.
static func dress(sets: Array[PackedColorArray]) -> void:
	for inks: PackedColorArray in sets:
		if _dressed.has(inks):
			continue
		_dressed[inks] = true
		for stamp: DruidStamp in _made:
			if stamp._runs.size() > FEW:
				stamp._texture_in(inks)


## Paints it on [param canvas] in [param inks], its own pixel at [param at], turned round with
## [param left], as far down as the floor; [param there] of it (0 to 1), the rest left out by the
## world's dither, and nothing of it outside [param within]. An ink of no colour
## ([constant DrawerCanvas.NONE]) leaves its runs out.
func paint(
	canvas: DrawerCanvas,
	inks: PackedColorArray,
	at: Vector2,
	left: bool = false,
	there: float = 1.0,
	within: Rect2i = ANYWHERE
) -> void:
	var place := Vector2i(at.round())
	var box: Rect2i = _box
	if left:
		box.position.x = 1 - _box.end.x
	box.position += place
	var seen: Rect2i = box.intersection(within)
	seen.size.y = mini(seen.end.y, roundi(canvas.floor_row())) - seen.position.y
	if seen.size.x <= 0 or seen.size.y <= 0:
		return
	if there >= 1.0 and _runs.size() > FEW and not canvas.recording:
		_lay(canvas, inks, place, seen, left)
		return
	for run: Vector4i in _runs:
		var from := Vector2i(1 - run.x - run.z if left else run.x, run.y) + place
		var part: Rect2i = Rect2i(from, Vector2i(run.z, 1)).intersection(seen)
		if not part.has_area() or inks[run.w].a == 0.0:
			continue
		if there >= 1.0:
			canvas.px_rect(part, inks[run.w])
			continue
		for x: int in range(part.position.x, part.end.x):
			if HeroCompanion.dither(x, from.y) < there:
				canvas.px_rect(Rect2i(x, from.y, 1, 1), inks[run.w])


## Lays its texture so that its own pixel is at [param place], and only [param seen] of it.
func _lay(
	canvas: DrawerCanvas, inks: PackedColorArray, place: Vector2i, seen: Rect2i, left: bool
) -> void:
	var texture: ImageTexture = _texture_in(inks)
	var part: Rect2i = seen
	part.position -= place
	if not left:
		var from: Vector2i = part.position - _box.position
		canvas.draw_texture_rect_region(texture, Rect2(seen), Rect2(from, seen.size))
		return
	part.position.x = 1 - part.end.x
	canvas.draw_set_transform(Vector2(place.x + 1, place.y), 0.0, Vector2(-1.0, 1.0))
	canvas.draw_texture_rect_region(
		texture, Rect2(part), Rect2(part.position - _box.position, part.size)
	)
	canvas.draw_set_transform(Vector2.ZERO)


func _texture_in(inks: PackedColorArray) -> ImageTexture:
	if not _textures.has(inks):
		var picture := Image.create_empty(_box.size.x, _box.size.y, false, Image.FORMAT_RGBA8)
		for run: Vector4i in _runs:
			var from := Vector2i(run.x, run.y) - _box.position
			picture.fill_rect(Rect2i(from, Vector2i(run.z, 1)), inks[run.w])
		_textures[inks] = ImageTexture.create_from_image(picture)
	return _textures[inks]
