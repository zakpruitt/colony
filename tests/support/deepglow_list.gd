class_name DeepglowList
extends RefCounted
## The Deepglow list ([constant Deepglow.PATH]), every colour a sheet or the game draws in, for
## tests that ask whether what they see or what a script passes is one of it.

## A call that takes a colour's name, and the arguments it is given.
const CALLS: String = "\\b(colour|over|blinking|box|set_colour|label)\\(([^()]*)\\)"

static var _colours: Dictionary[String, bool] = {}
static var _calls: RegEx
static var _literal: RegEx


## True when [param colour], made opaque, is a colour of the list.
static func has(colour: Color) -> bool:
	if _colours.is_empty():
		for line: String in FileAccess.get_file_as_string(Deepglow.PATH).split("\n", false):
			var fields: PackedStringArray = line.strip_edges().split(" ", false)
			if fields.size() == 2:
				_colours[Color.html(fields[0]).to_html(false)] = true
	return _colours.has(Color(colour, 1.0).to_html(false))


## How many opaque pixels of [param image] are no colour of the list.
static func strays(image: Image) -> int:
	var count: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			count += 1 if pixel.a > 0.0 and not has(pixel) else 0
	return count


## The colour names [param code] passes as literals to the calls that take one:
## [code]colour(&"x")[/code], [code]over[/code], [code]blinking[/code], [code]box[/code],
## and the arguments of [code]set_colour[/code] and [code]label[/code] after the first (the label,
## the text).
static func names_passed(code: String) -> PackedStringArray:
	if _calls == null:
		_calls = RegEx.create_from_string(CALLS)
		_literal = RegEx.create_from_string('&"([a-z0-9_]+)"')
	var found: PackedStringArray = []
	for found_call: RegExMatch in _calls.search_all(code):
		var args: String = found_call.get_string(2)
		if found_call.get_string(1) in ["label", "set_colour"]:
			args = args.substr(args.find(",") + 1) if args.contains(",") else ""
		for named: RegExMatch in _literal.search_all(args):
			found.append(named.get_string(1))
	return found
