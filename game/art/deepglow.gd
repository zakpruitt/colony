class_name Deepglow
extends RefCounted
## The Deepglow colours (docs/style-bible.md), read from assets/style/deepglow.txt, the one source
## the art tool and the game share. Each line of the file is `<hex> <name>`. A class's colours are
## `<id>`, `<id>_hot` and `<id>_dim`, and so are a colourway's (its cosmetic's id) and a pet's;
## an area's light is `<id>_light` (with `_hot` and `_dim`), its cave ramp `<id>_0` to `<id>_7`
## and its glows `<id>_flora` and `<id>_flora_2`.

const PATH: String = "res://assets/style/deepglow.txt"
const RAMP_STEPS: int = 8
## What a missing name returns: loud, so a mistake shows on screen.
const MISSING: Color = Color.MAGENTA

## How many times the file has been read: once a process, however often the game asks.
static var loads: int = 0
static var _by_name: Dictionary[StringName, Color] = {}


## The colour called [param colour_name]. An unknown name is an error that names it, and
## returns magenta.
static func colour(colour_name: StringName) -> Color:
	_load()
	if not _by_name.has(colour_name):
		push_error("Deepglow: no colour is named '%s' in %s" % [colour_name, PATH])
		return MISSING
	return _by_name[colour_name]


## Whether the file names a colour [param colour_name].
static func has_colour(colour_name: StringName) -> bool:
	_load()
	return _by_name.has(colour_name)


## The colour of the hero class [param class_id], with its hot and dim.
static func of_class(class_id: StringName) -> DeepglowTone:
	return _tone(String(class_id))


## The colours of the colourway cosmetic [param cosmetic_id], with its hot and dim: a hero who
## wears it is drawn in them for its class's ([HeroLooks]).
static func of_colourway(cosmetic_id: StringName) -> DeepglowTone:
	return _tone(String(cosmetic_id))


## The colour of the pet [param pet_id], with its hot and dim: a pet's figure and its help are
## drawn in them.
static func of_pet(pet_id: StringName) -> DeepglowTone:
	return _tone(String(pet_id))


## The light of the area [param area_id], with its hot and dim.
static func of_area(area_id: StringName) -> DeepglowTone:
	return _tone("%s_light" % area_id)


## The area's cave colours, darkest first.
static func ramp(area_id: StringName) -> PackedColorArray:
	var names: PackedStringArray = []
	for step: int in RAMP_STEPS:
		names.append("%s_%d" % [area_id, step])
	return _all_or_missing(names)


## The area's two glow colours.
static func flora(area_id: StringName) -> PackedColorArray:
	return _all_or_missing(PackedStringArray(["%s_flora" % area_id, "%s_flora_2" % area_id]))


static func _tone(base: String) -> DeepglowTone:
	var found: PackedColorArray = _all_or_missing(
		PackedStringArray([base, base + "_hot", base + "_dim"])
	)
	var tone: DeepglowTone = DeepglowTone.new()
	tone.colour = found[0]
	tone.hot = found[1]
	tone.dim = found[2]
	return tone


## The colours of [param names], or, if any is missing, one error naming the first missing and
## magenta for every one: a set half found would hide the gap.
static func _all_or_missing(names: PackedStringArray) -> PackedColorArray:
	_load()
	var found: PackedColorArray = []
	for colour_name: String in names:
		var key: StringName = StringName(colour_name)
		if not _by_name.has(key):
			push_error("Deepglow: no colour is named '%s' in %s" % [colour_name, PATH])
			found.clear()
			found.resize(names.size())
			found.fill(MISSING)
			return found
		found.append(_by_name[key])
	return found


static func _load() -> void:
	if loads > 0:
		return
	loads += 1
	var text: String = FileAccess.get_file_as_string(PATH)
	if text.is_empty():
		push_error(
			"Deepglow: cannot read %s (%s)" % [PATH, error_string(FileAccess.get_open_error())]
		)
		return
	for raw: String in text.split("\n", false):
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		var fields: PackedStringArray = line.split(" ", false)
		if fields.size() != 2 or not fields[0].is_valid_html_color():
			push_error("Deepglow: malformed line in %s: '%s'" % [PATH, line])
			continue
		_by_name[StringName(fields[1])] = Color.html(fields[0])
