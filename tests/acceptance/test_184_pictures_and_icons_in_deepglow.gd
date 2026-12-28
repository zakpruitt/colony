extends ColonyTest
## Spec 184: the pictures and icons are Deepglow sheets, a dark shape lit by one colour.

const FOLDER: String = "res://assets/sprites/ui/"
## The sheet of the artifacts' pictures: the shared one, then one for each class that has its own.
const ARTIFACTS: String = "pictures_artifacts"
## Every sheet the spec redraws that is no class's, with the parts it holds, in order; the classes'
## are in [method _sheet_parts].
const SHARED: Dictionary[String, Array] = {
	"pictures_upgrades":
	[
		"fat_purse",
		"field_medicine",
		"quick_march",
		"sharp_blades",
		"stout_armor",
		"colony_banner",
		"colony_rampart",
		"trade_post",
		"deep_lore",
		"foragers",
		"provisions",
	],
	"pictures_paragon": ["power", "toughness", "quickness"],
	"pictures_skills": ["lockpicker", "mender", "runereader", "strongarm", "trapspotter"],
	"hud_icons": ["skull", "coin"],
	"status_icons":
	[
		"stunned",
		"shielded",
		"burning",
		"bleeding",
		"mending",
		"hasted",
		"slowed",
		"mighty",
		"weakened",
		"marked",
		"nimble",
		"untouchable",
		"keen",
		"blinded",
		"stopped",
	],
	"window_icons": ["help", "journal", "orders", "reset", "shop", "map", "tally", "settings"],
}
## A status icon is 7x7; every other part is 16x16.
const STATUS_SIZE: Vector2i = Vector2i(7, 7)
const PICTURE_SIZE: Vector2i = Vector2i(16, 16)
## The colour each sheet of pictures that is no class's is lit in; a class's is lit in its own.
const SHARED_LIGHT: Dictionary[String, StringName] = {
	"pictures_upgrades": &"bone",
	"pictures_paragon": &"gold",
	"pictures_skills": &"bone",
	"pictures_artifacts": &"gold",
}
## The pictures that hold something gold in a sheet lit in another colour.
const GOLD_THINGS: Array[String] = ["fat_purse"]
## The most pixels of white a picture's hottest point takes.
const MOST_WHITE: int = 3
## The fewest pixels of its light's own colour a picture shows.
const LEAST_LIT: int = 8
## The fewest pixels of its light's own colour a status icon shows.
const LEAST_STATUS_LIT: int = 3
## The statuses the world gives a colour; every other icon is bone.
const STATUS_LIGHT: Dictionary[String, StringName] = {
	"burning": &"ember",
	"bleeding": &"rogue",
}
## The old outline colour, which no picture keeps.
const INK: String = "181425"


## Every sheet with the parts it holds, in order: each finished class's, a picture for each of its
## abilities, the artifacts' and [constant SHARED].
static func _sheet_parts() -> Dictionary[String, Array]:
	var sheets: Dictionary[String, Array] = {ARTIFACTS: _artifacts()}
	for class_id: StringName in finished_classes():
		var parts: Array[String] = []
		parts.assign(ClassTable.of(class_id).abilities().keys())
		sheets["pictures_%s" % class_id] = parts
	sheets.merge(SHARED)
	return sheets


## The colour each sheet of pictures is lit in.
static func _sheet_lights() -> Dictionary[String, StringName]:
	var light: Dictionary[String, StringName] = SHARED_LIGHT.duplicate()
	for class_id: StringName in finished_classes():
		light["pictures_%s" % class_id] = class_id
	return light


## The pictures of artifacts there are to be: the shared one, then those of the classes that have
## one of their own, in the sheet's order. A finished class has, one that is not may not yet.
static func _artifacts() -> Array[String]:
	var sheet: PixelSheet = PixelSheet.load_sheet(FOLDER + ARTIFACTS + ".png")
	var drawn: Array = Array(sheet.part_names)
	var due: Array[String] = []
	for class_id: StringName in Content.hero_class_ids():
		var picture := String(ClassTable.of(class_id).value_of("artifact_picture") as StringName)
		if not picture.is_empty() and (drawn.has(picture) or finished_classes().has(class_id)):
			due.append(picture)
	due.sort_custom(func(a: String, b: String) -> bool: return drawn.find(a) < drawn.find(b))
	due.push_front("artifact")
	return due


func test_r1_every_sheet_is_a_deepglow_sheet() -> void:
	var sheets: Dictionary[String, Array] = _sheet_parts()
	for sheet_name: String in sheets:
		var source: String = FileAccess.get_file_as_string(FOLDER + sheet_name + ".px")
		assert_true(
			_px_header(source).has("palette = deepglow"), "%s: says palette = deepglow" % sheet_name
		)
		var sheet: PixelSheet = PixelSheet.load_sheet(FOLDER + sheet_name + ".png")
		assert_not_null(sheet, "%s: baked" % sheet_name)
		if sheet == null:
			continue
		assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: baked as a Deepglow sheet" % sheet_name)
		var parts: Array[String] = []
		parts.assign(sheets[sheet_name])
		assert_eq(
			Array(sheet.part_names), parts, "%s: the same parts in the same order" % sheet_name
		)
		var size: Vector2i = STATUS_SIZE if sheet_name == "status_icons" else PICTURE_SIZE
		assert_eq(sheet.size, size, "%s: the same size" % sheet_name)
		for part: String in parts:
			for colour: String in _colour_counts(_sheet_part_image(sheet_name, part)):
				assert_true(
					_deepglow_hexes().has(colour),
					"%s/%s: #%s is a Deepglow colour" % [sheet_name, part, colour]
				)


func test_r2_a_picture_is_a_dark_shape_lit_by_one_colour() -> void:
	var sheets: Dictionary[String, Array] = _sheet_parts()
	var lights: Dictionary[String, StringName] = _sheet_lights()
	for sheet_name: String in lights:
		for part: String in sheets[sheet_name]:
			var what: String = "%s/%s" % [sheet_name, part]
			var counts: Dictionary[String, int] = _colour_counts(
				_sheet_part_image(sheet_name, part)
			)
			var allowed: Dictionary[String, bool] = _picture_colours(lights[sheet_name], part)
			for colour: String in counts:
				assert_ne(colour, INK, "%s: no ink" % what)
				assert_true(
					allowed.has(colour),
					"%s: #%s is its body, white or a step of its light" % [what, colour]
				)
			assert_lte(
				_pixel_count_184(counts, _glow_hex(&"white")),
				MOST_WHITE,
				"%s: white only at the hottest point" % what
			)
			var lit: int = 0
			for step: StringName in _light_steps(lights[sheet_name]):
				lit += _pixel_count_184(counts, _glow_hex(step))
			assert_gt(lit, 0, "%s: lit, so it reads on a panel of fill" % what)


func test_r3_whose_colour() -> void:
	var sheets: Dictionary[String, Array] = _sheet_parts()
	var lights: Dictionary[String, StringName] = _sheet_lights()
	for sheet_name: String in lights:
		var light: StringName = lights[sheet_name]
		var seen: Dictionary[String, String] = {}
		for part: String in sheets[sheet_name]:
			var what: String = "%s/%s" % [sheet_name, part]
			var image: Image = _sheet_part_image(sheet_name, part)
			var counts: Dictionary[String, int] = _colour_counts(image)
			assert_gte(
				_pixel_count_184(counts, _glow_hex(light)),
				LEAST_LIT,
				"%s: lit in %s" % [what, light]
			)
			if light != &"gold":
				var gold: int = 0
				for step: StringName in _light_steps(&"gold"):
					gold += _pixel_count_184(counts, _glow_hex(step))
				if GOLD_THINGS.has(part):
					assert_gt(gold, 0, "%s: its coin is gold" % what)
				else:
					assert_eq(gold, 0, "%s: nothing gold in it" % what)
			var key: String = Marshalls.raw_to_base64(image.get_data())
			var twin: String = seen[key] if seen.has(key) else ""
			assert_false(seen.has(key), "%s is not the same pixels as %s" % [what, twin])
			seen[key] = part
	for class_id: StringName in finished_classes():
		var own: Array = sheets["pictures_%s" % class_id]
		for ability: StringName in Content.hero_class(class_id).abilities:
			assert_true(own.has(String(ability)), "%s is drawn on its class's sheet" % ability)


func test_r4_icons() -> void:
	var bone: String = _glow_hex(&"bone")
	var soft: String = _glow_hex(&"soft")
	for part: String in SHARED["window_icons"]:
		var counts: Dictionary[String, int] = _colour_counts(
			_sheet_part_image("window_icons", part)
		)
		for colour: String in counts:
			assert_true(
				colour == bone or colour == soft, "window icon %s: bone and soft only" % part
			)
		assert_gt(
			_pixel_count_184(counts, bone),
			_pixel_count_184(counts, soft),
			"window icon %s: mostly bone" % part
		)
	var skull: Dictionary[String, int] = _colour_counts(_sheet_part_image("hud_icons", "skull"))
	for colour: String in skull:
		assert_true(
			colour == bone or colour == soft or colour == _glow_hex(&"fill"),
			"the skull: bone on fill"
		)
	assert_gt(_pixel_count_184(skull, bone), 40, "the skull is bone")
	assert_gt(_pixel_count_184(skull, _glow_hex(&"fill")), 0, "with sockets of fill")
	var coin: Dictionary[String, int] = _colour_counts(_sheet_part_image("hud_icons", "coin"))
	var gold: Array[String] = []
	for step: StringName in _light_steps(&"gold"):
		gold.append(_glow_hex(step))
	for colour: String in coin:
		assert_true(gold.has(colour), "the coin: gold")
	assert_gt(_pixel_count_184(coin, _glow_hex(&"gold")), 20, "the coin is gold")
	var shapes: Dictionary[String, String] = {}
	for part: String in SHARED["status_icons"]:
		var image: Image = _sheet_part_image("status_icons", part)
		var light: StringName = STATUS_LIGHT.get(part, &"bone")
		var allowed: Dictionary[String, bool] = {_glow_hex(&"white"): true}
		for step: StringName in _light_steps(light):
			allowed[_glow_hex(step)] = true
		var counts: Dictionary[String, int] = _colour_counts(image)
		for colour: String in counts:
			assert_true(allowed.has(colour), "status %s: #%s is %s" % [part, colour, light])
		assert_lte(
			_pixel_count_184(counts, _glow_hex(&"white")),
			MOST_WHITE,
			"status %s: little white" % part
		)
		assert_gte(
			_pixel_count_184(counts, _glow_hex(light)),
			LEAST_STATUS_LIT,
			"status %s: lit in %s itself, not only a step of it" % [part, light]
		)
		var shape: String = _drawn_mask(image)
		var twin: String = shapes[shape] if shapes.has(shape) else ""
		assert_false(shapes.has(shape), "status %s is not the shape of %s" % [part, twin])
		shapes[shape] = part
	assert_eq(shapes.size(), 15, "fifteen statuses, fifteen shapes")
	for status: int in AbilityEffect.Status.size():
		assert_not_null(StatusMarks.icon(status), "status %d has its mark" % status)


## The lines of a source before its first part.
func _px_header(source: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	for line: String in source.split("\n"):
		if line.begins_with("["):
			break
		lines.append(line.strip_edges())
	return lines


func _sheet_part_image(sheet_name: String, part: String) -> Image:
	return PixelSheet.load_sheet(FOLDER + sheet_name + ".png").part(StringName(part)).get_image()


## How many pixels of each colour (as hex) [param image] holds; a pixel neither clear nor
## solid counts under "half".
func _colour_counts(image: Image) -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a == 0.0:
				continue
			var key: String = pixel.to_html(false) if pixel.a == 1.0 else "half"
			counts[key] = _pixel_count_184(counts, key) + 1
	return counts


func _pixel_count_184(counts: Dictionary[String, int], colour: String) -> int:
	return counts[colour] if counts.has(colour) else 0


## Which pixels of [param image] are drawn, as a string of 0 and 1.
func _drawn_mask(image: Image) -> String:
	var shape: String = ""
	for y: int in image.get_height():
		for x: int in image.get_width():
			shape += "1" if image.get_pixel(x, y).a > 0.0 else "0"
	return shape


## The steps of the light [param light]: its dim, itself and its hot (bone's dim is soft, and
## white is its hot, counted apart).
func _light_steps(light: StringName) -> Array[StringName]:
	if light == &"bone":
		return [&"soft", &"bone"]
	return [StringName("%s_dim" % light), light, StringName("%s_hot" % light)]


## The colours (as hex) picture [param part], lit in [param light], may hold.
func _picture_colours(light: StringName, part: String) -> Dictionary[String, bool]:
	var allowed: Dictionary[String, bool] = {
		_glow_hex(&"fill"): true, _glow_hex(&"mid"): true, _glow_hex(&"white"): true
	}
	for step: StringName in _light_steps(light):
		allowed[_glow_hex(step)] = true
	if GOLD_THINGS.has(part):
		for step: StringName in _light_steps(&"gold"):
			allowed[_glow_hex(step)] = true
	return allowed


func _glow_hex(colour_name: StringName) -> String:
	assert_true(Deepglow.has_colour(colour_name), "%s is a Deepglow colour" % colour_name)
	return Deepglow.colour(colour_name).to_html(false)


## Every colour of assets/style/deepglow.txt, as hex.
func _deepglow_hexes() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for line: String in FileAccess.get_file_as_string(Deepglow.PATH).split("\n", false):
		var fields: PackedStringArray = line.strip_edges().split(" ", false)
		if fields.size() == 2:
			found[fields[0]] = true
	return found
