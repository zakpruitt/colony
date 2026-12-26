class_name PxSource
extends RefCounted
## A `.px` source as it is written, for a test that asks which colour of the list, by its name, a
## pixel is drawn in: the baked sheet holds only what the colour comes to.

## The colours a prop's sheet may use, which is drawn once, in Mossy Hollow's light, and shown in its
## area's.
const PROP_COLOURS: Array[String] = [
	"fill",
	"mid",
	"mossy_hollow_light",
	"mossy_hollow_light_hot",
	"mossy_hollow_light_dim",
	"gold",
	"gold_hot",
	"gold_dim",
]

var palette: String = ""
## The parts' names, in the order they are written.
var parts: PackedStringArray = []

## Each symbol's colour.
var _colours: Dictionary[String, String] = {}
var _rows: Dictionary[String, PackedStringArray] = {}


func _init(path: String) -> void:
	for raw: String in FileAccess.get_file_as_string(path).split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("["):
			parts.append(line.substr(1, line.find("]") - 1))
			_rows[parts[-1]] = PackedStringArray()
		elif not parts.is_empty() and not line.is_empty():
			_rows[parts[-1]].append(line)
		elif line.begins_with("palette"):
			palette = line.get_slice("=", 1).strip_edges()
		elif line.begins_with("colour "):
			var sides: PackedStringArray = line.trim_prefix("colour ").split("=")
			_colours[sides[0].strip_edges()] = sides[1].strip_edges()


## The symbol of each opaque pixel of [param part].
func symbols(part: String) -> Dictionary[Vector2i, String]:
	var found: Dictionary[Vector2i, String] = {}
	var rows: PackedStringArray = _rows[part]
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] != ".":
				found[Vector2i(x, y)] = rows[y][x]
	return found


## The name of the colour of each opaque pixel of [param part].
func pixels(part: String) -> Dictionary[Vector2i, String]:
	var found: Dictionary[Vector2i, String] = symbols(part)
	for at: Vector2i in found:
		found[at] = _colours.get(found[at], "?")
	return found


## Whether [param small] lies somewhere in [param big] whole: every pixel of it opaque there too
## and, when [param by_colour], in the same colour (a black pixel of [param small] may carry a gold
## seam in [param big]).
static func holds(
	big: Dictionary[Vector2i, String], small: Dictionary[Vector2i, String], by_colour: bool
) -> bool:
	for dy: int in range(-40, 41):
		for dx: int in range(-40, 41):
			if _lies_at(big, small, Vector2i(dx, dy), by_colour):
				return true
	return false


static func _lies_at(
	big: Dictionary[Vector2i, String],
	small: Dictionary[Vector2i, String],
	shift: Vector2i,
	by_colour: bool
) -> bool:
	for at: Vector2i in small:
		var ours: String = big.get(at + shift, "")
		var same: bool = ours == small[at] or (small[at] == "fill" and ours.begins_with("gold"))
		if ours == "" or (by_colour and not same):
			return false
	return true
