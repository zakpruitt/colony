extends ColonyTest
## Spec 184: the pictures and icons are Deepglow sheets, a dark shape lit by one colour.

const FOLDER: String = "res://assets/sprites/ui/"
## Every sheet the spec redraws, with the parts it holds, in order.
const SHEETS: Dictionary[String, Array] = {
	"pictures_knight": ["cinder_cleave", "skyfall", "ember_guard", "whirl_of_coals"],
	"pictures_rogue": ["crossed_fangs", "fan_of_knives", "shadowstep", "red_thread"],
	"pictures_mage": ["star_lance", "comet_fall", "orbit_darts", "eventide_rift"],
	"pictures_cleric": ["judgment", "mend", "consecrate", "sunburst"],
	"pictures_ranger": ["longshot", "skyward_volley", "pounce", "thornsnare"],
	"pictures_bard": ["ballad", "crescendo", "earworm", "bassline"],
	"pictures_tinker": ["gadget_lob", "sentry", "scan_beam", "arc_welder"],
	"pictures_witch_doctor": ["hex_swarm", "pinprick", "soul_siphon", "big_juju"],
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
		"drill_yard",
		"provisions",
	],
	"pictures_paragon": ["power", "toughness", "quickness"],
	"pictures_skills": ["lockpicker", "mender", "runereader", "strongarm", "trapspotter"],
	"pictures_artifacts":
	["artifact", "rangers_whistle", "bards_lute", "tinkers_wrench", "witch_doctors_mask"],
	"hud_icons": ["skull", "coin"],
	"status_icons":
	[
		"stunned",
		"taunting",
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
		"chilled",
	],
	"window_icons": ["help", "journal", "orders", "reset", "shop", "map", "tally", "settings"],
}
## A status icon is 7x7; every other part is 16x16.
const STATUS_SIZE: Vector2i = Vector2i(7, 7)
const PICTURE_SIZE: Vector2i = Vector2i(16, 16)
## The colour each sheet of pictures is lit in.
const LIGHT: Dictionary[String, StringName] = {
	"pictures_knight": &"knight",
	"pictures_rogue": &"rogue",
	"pictures_mage": &"mage",
	"pictures_cleric": &"cleric",
	"pictures_ranger": &"ranger",
	"pictures_bard": &"bard",
	"pictures_tinker": &"tinker",
	"pictures_witch_doctor": &"witch_doctor",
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
	"chilled": &"mage",
}
## The old outline colour, which no picture keeps.
const INK: String = "181425"


func test_r1_every_sheet_is_a_deepglow_sheet() -> void:
	assert_eq(SHEETS.size(), 15, "the fifteen sheets")
	for sheet_name: String in SHEETS:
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
		parts.assign(SHEETS[sheet_name])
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
	for sheet_name: String in LIGHT:
		for part: String in SHEETS[sheet_name]:
			var what: String = "%s/%s" % [sheet_name, part]
			var counts: Dictionary[String, int] = _colour_counts(
				_sheet_part_image(sheet_name, part)
			)
			var allowed: Dictionary[String, bool] = _picture_colours(sheet_name, part)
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
			for step: StringName in _light_steps(LIGHT[sheet_name]):
				lit += _pixel_count_184(counts, _glow_hex(step))
			assert_gt(lit, 0, "%s: lit, so it reads on a panel of fill" % what)


func test_r3_whose_colour() -> void:
	for sheet_name: String in LIGHT:
		var light: StringName = LIGHT[sheet_name]
		var seen: Dictionary[String, String] = {}
		for part: String in SHEETS[sheet_name]:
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
	for class_id: StringName in Content.hero_class_ids():
		var own: String = "pictures_%s" % class_id
		assert_true(LIGHT.has(own) and LIGHT[own] == class_id, "%s: its own sheet" % class_id)
		if not SHEETS.has(own):
			continue
		for ability: StringName in Content.hero_class(class_id).abilities:
			assert_true(
				SHEETS[own].has(String(ability)), "%s is drawn on its class's sheet" % ability
			)


func test_r4_icons() -> void:
	var bone: String = _glow_hex(&"bone")
	var soft: String = _glow_hex(&"soft")
	for part: String in SHEETS["window_icons"]:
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
	for part: String in SHEETS["status_icons"]:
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
	assert_eq(shapes.size(), 14, "fourteen statuses, fourteen shapes")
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


## The colours (as hex) a picture may hold.
func _picture_colours(sheet_name: String, part: String) -> Dictionary[String, bool]:
	var allowed: Dictionary[String, bool] = {
		_glow_hex(&"fill"): true, _glow_hex(&"mid"): true, _glow_hex(&"white"): true
	}
	for step: StringName in _light_steps(LIGHT[sheet_name]):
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
