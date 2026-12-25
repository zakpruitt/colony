class_name SheetColours
extends RefCounted
## The colours a baked sheet is drawn in, counted in one pass over its pixels, once a sheet, and
## kept: what a burst, a guardian's burst and a monster's name are drawn from. A monster's sheet
## is read as its first sprite is made ([method MonsterLife.make]), so no frame of a fight reads
## one.

## How many parts a sheet's pixels are shared out into in [member weighted].
const SHARES: float = 24.0
## The least a colour's value is to be [member vivid], and what value counts beside saturation.
const VIVID_VALUE: float = 0.5
const VALUE_COUNTS: float = 0.3
## A pixel less opaque than this, of 255, is not drawn.
const OPAQUE: int = 128

## How many sheets have been read, ever: a test sees one kept by this.
static var passes: int = 0
## Per sheet path, its colours.
static var _kept: Dictionary[String, SheetColours] = {}

## Its distinct opaque colours, in the order they are met row by row.
var distinct: PackedColorArray = []
## The same, most used first, each as many times as its share of the pixels, at least once.
var weighted: PackedColorArray = []
## The most vivid of them; white with none bright enough.
var vivid: Color = UiColours.colour(UiColours.WHITE)


## The colours of [param sheet], read the first time it is asked for. The arrays are kept: not the
## caller's to change.
static func of(sheet: Texture2D) -> SheetColours:
	var path: String = sheet.resource_path
	if _kept.has(path):
		return _kept[path]
	var made := SheetColours.new()
	made._read(sheet)
	if not path.is_empty():
		_kept[path] = made
	return made


func _read(sheet: Texture2D) -> void:
	passes += 1
	var image: Image = SpriteBounds.image_of(sheet)
	if image == null:
		return
	if image.get_format() != Image.FORMAT_RGBA8:
		image = image.duplicate() as Image
		image.convert(Image.FORMAT_RGBA8)
	# Whole pixels as numbers (alpha the high byte, red the low one): a call a pixel is too slow.
	var counts: Dictionary[int, int] = {}
	var total: int = 0
	for pixel: int in image.get_data().to_int32_array():
		if (pixel >> 24) & 0xFF < OPAQUE:
			continue
		var rgb: int = pixel & 0xFFFFFF
		counts[rgb] = counts.get(rgb, 0) + 1
		total += 1
	for rgb: int in counts:
		distinct.append(_colour(rgb))
	var order: Array[int] = counts.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return counts[a] > counts[b])
	for rgb: int in order:
		for i: int in maxi(roundi(SHARES * counts[rgb] / total), 1):
			weighted.append(_colour(rgb))
	var best: float = -1.0
	for colour: Color in distinct:
		var score: float = colour.s * colour.v + VALUE_COUNTS * colour.v
		if colour.v >= VIVID_VALUE and score > best:
			vivid = colour
			best = score


static func _colour(rgb: int) -> Color:
	return Color8(rgb & 0xFF, (rgb >> 8) & 0xFF, (rgb >> 16) & 0xFF)
