extends "res://tests/support/dark_stage_fixture.gd"
## Acceptance tests for specs/142-caves-in-their-areas-colours/spec.md, one per requirement:
## each area's earth, floor and back wall drawn in its own cave colours, and its lamps in its
## own light.

## The earth sheets, in LabyrinthTiles.STRATA order, and the area each one wears.
const SHEETS: Array[StringName] = [&"loam", &"clay", &"stone", &"deep"]
const AREAS: Array[StringName] = [&"mossy_hollow", &"claypits", &"old_crypt", &"ember_deep"]
## The MD5 of each sheet's opaque mask (one character a pixel, row by row over the whole PNG),
## recorded from the sheets as they were before this spec. Loam's differs: its ceilings have no
## pixel of shadow above the boundary.
const MASKS: Dictionary[StringName, String] = {
	&"loam": "c268ce1dd3aad10901238e43eb62f5f8",
	&"clay": "9ffa7ea81b6612cd3abd068e668be735",
	&"stone": "9ffa7ea81b6612cd3abd068e668be735",
	&"deep": "9ffa7ea81b6612cd3abd068e668be735",
}
## How many cave colours a sheet draws with: `_0` to `_4`.
const CAVE_STEPS: int = 5


static func _earth_sheet(sheet_name: StringName) -> PixelSheet:
	return PixelSheet.load_sheet("res://assets/sprites/tiles/%s.png" % sheet_name)


## The part names every earth sheet holds, in order.
static func _part_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for variant: int in 13:
		names.append("buried_%d" % variant)
	for variant: int in 6:
		names.append("back_%d" % variant)
	for sides: int in range(1, 16):
		for variant: int in 3:
			names.append("edge_%d_%d" % [sides, variant])
	for diagonals: int in range(1, 16):
		names.append("corner_%d" % diagonals)
	for sides: int in range(1, 16):
		names.append("shade_%d" % sides)
	return names


## The cave colours `_0` to `_4` of [param area], as 32-bit RGBA.
static func _cave(area: StringName) -> Array[int]:
	var found: Array[int] = []
	var ramp: PackedColorArray = Deepglow.ramp(area)
	for step: int in CAVE_STEPS:
		found.append(ramp[step].to_rgba32())
	return found


## Every opaque colour of [param image] in [param region], as 32-bit RGBA, with its count.
static func _colours(image: Image, region: Rect2i) -> Dictionary[int, int]:
	var counts: Dictionary[int, int] = {}
	for y: int in range(region.position.y, region.end.y):
		for x: int in range(region.position.x, region.end.x):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a > 0.0:
				var key: int = pixel.to_rgba32()
				counts[key] = counts.get(key, 0) + 1
	return counts


## [param light] at [param share] of its strength.
static func _kept(light: Color, share: float) -> Color:
	return Color(light.r * share, light.g * share, light.b * share)


static func _part_image(sheet: PixelSheet, part_name: StringName) -> Image:
	return sheet.part(part_name).get_image()


# --- R1 ------------------------------------------------------------------------


func test_r1_each_sheet_is_in_its_areas_cave_colours() -> void:
	for index: int in SHEETS.size():
		var sheet: PixelSheet = _earth_sheet(SHEETS[index])
		var area: StringName = AREAS[index]
		var what: String = "%s (%s)" % [SHEETS[index], area]
		assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: a Deepglow sheet" % what)
		var json: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://assets/sprites/tiles/%s.json" % SHEETS[index])
		)
		var named: String = str((json as Dictionary).get("palette", ""))
		assert_eq(named, "deepglow", "%s: its json says so" % what)
		var own: Array[int] = _cave(area)
		var others: Array[int] = []
		for other: StringName in AREAS:
			if other != area:
				for step: int in Deepglow.RAMP_STEPS:
					others.append(Deepglow.ramp(other)[step].to_rgba32())
		var image: Image = sheet.part(sheet.part_names[0]).atlas.get_image()
		var used: Dictionary[int, int] = _colours(image, Rect2i(Vector2i.ZERO, image.get_size()))
		var strays: Array[String] = []
		for colour: int in used:
			if not own.has(colour):
				strays.append("%08x" % colour)
			assert_false(others.has(colour), "%s: %08x is another area's" % [what, colour])
		assert_eq(strays, [] as Array[String], "%s: only its own _0 to _4" % what)


func test_r1_no_shape_moved() -> void:
	for sheet_name: StringName in SHEETS:
		var sheet: PixelSheet = _earth_sheet(sheet_name)
		assert_eq(sheet.part_names, _part_names(), "%s: every part in its place" % sheet_name)
		var image: Image = sheet.part(sheet.part_names[0]).atlas.get_image()
		var mask: PackedByteArray = []
		for y: int in image.get_height():
			for x: int in image.get_width():
				mask.append(1 if image.get_pixel(x, y).a > 0.0 else 0)
		var sum: String = mask.hex_encode().md5_text()
		assert_eq(sum, MASKS[sheet_name], "%s: opaque exactly where it was" % sheet_name)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_room_is_lighter_than_the_rock() -> void:
	for index: int in SHEETS.size():
		var sheet: PixelSheet = _earth_sheet(SHEETS[index])
		var cave: Array[int] = _cave(AREAS[index])
		var what: String = String(SHEETS[index])
		var whole := Rect2i(0, 0, 16, 16)
		var back: Dictionary[int, int] = _colours(_part_image(sheet, &"back_0"), whole)
		assert_eq(back.keys(), [cave[4]], "%s: the back wall is all _4" % what)
		var earth: Dictionary[int, int] = _colours(_part_image(sheet, &"buried_0"), whole)
		assert_eq(earth.keys(), [cave[1]], "%s: the earth is all _1" % what)
		var floor_top: Dictionary[int, int] = _colours(
			_part_image(sheet, &"edge_1_0"), Rect2i(0, 0, 16, 1)
		)
		assert_eq(floor_top.keys(), [cave[3]], "%s: the floor's top row is _3" % what)
		var along: int = floor_top.get(cave[3], 0)
		assert_eq(along, 16, "%s: all along it" % what)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_dark_is_the_same_everywhere() -> void:
	var dark := Color(0.34, 0.34, 0.37)
	for index: int in SHEETS.size():
		assert_true(
			AmbienceMood.band_ambient(index).is_equal_approx(dark),
			"band %d: %s" % [index, AmbienceMood.band_ambient(index)]
		)
		assert_eq(AmbienceMood.EARTH_LIFT[index], 0.0, "band %d: earth is not lifted" % index)
	var none: Array[AmbienceLight] = []
	for area: StringName in Content.area_ids():
		var first: Color = ZoneLook.of(area, 1).ambient()
		assert_true(first.is_equal_approx(dark), "%s stage 1: %s" % [area, first])
		var sixth: Color = ZoneLook.of(area, 6).ambient()
		assert_true(
			sixth.is_equal_approx(_kept(dark, 0.9)), "%s stage 6 keeps 90%%: %s" % [area, sixth]
		)
		var far: Color = ZoneLook.of(area, 30).ambient()
		assert_true(
			far.is_equal_approx(_kept(dark, 0.8)), "%s stage 30 keeps 80%%: %s" % [area, far]
		)
		var look: ZoneLook = ZoneLook.of(area, 1)
		var rock: Color = AmbienceMood.light_at(
			Vector2(40, 40), none, AmbienceMood.EARTH_EXPOSURE, look
		)
		var open: Color = AmbienceMood.light_at(Vector2(40, 40), none, 1.0, look)
		assert_eq(rock, open, "%s: earth with no lamp is as dark as open space" % area)
	var unzoned_rock: Color = AmbienceMood.light_at(
		Vector2(100, 3 * AmbienceMood.LEVEL_PIXELS + 100), none, AmbienceMood.EARTH_EXPOSURE
	)
	assert_true(unzoned_rock.is_equal_approx(dark), "the un-zoned view's earth: %s" % unzoned_rock)


# --- R4 ------------------------------------------------------------------------


func test_r4_lamplight_is_the_areas_light() -> void:
	for index: int in AREAS.size():
		var area: StringName = AREAS[index]
		assert_eq(AmbienceMood.AREA_OF_BAND[index], area, "band %d wears %s" % [index, area])
		var light: Color = Deepglow.of_area(area).colour
		assert_eq(AmbienceMood.band_tint(index), light, "%s: torchlight" % area)
		assert_eq(AmbienceMood.band_glow(index), Deepglow.flora(area)[0], "%s: glow" % area)
		var labyrinth: Labyrinth = winding_labyrinth(1, AreaTravel.label(area))
		var view: LabyrinthView = zoned_view(labyrinth, 1, area)
		var ambience := Ambience.new()
		add_child_autofree(ambience)
		ambience.set_process(false)
		ambience.setup(view)
		var dressed: AmbienceLevel = ambience.level(1)
		assert_gt(dressed.torches.size(), 0, "%s: a torch on stage 1" % area)
		var others: Array[Color] = []
		for torch: AmbienceProp in dressed.torches:
			if torch.light.color != light:
				others.append(torch.light.color)
		assert_eq(others, [] as Array[Color], "%s: every torch burns in its light" % area)


# --- R5 ------------------------------------------------------------------------


func test_r5_the_party_is_still_lit_white() -> void:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	_play_frame(false)
	var party: AmbienceLight = null
	for light: AmbienceLight in _ambience.lights():
		if light.kind == &"party":
			party = light
	assert_not_null(party, "the party carries a light")
	if party == null:
		return
	assert_eq(party.color, Color.WHITE, "the party's light is white")
	assert_eq(_ambience.light_at(party.position), Color.WHITE, "its core is unlit")
	var level: LabyrinthLevel = _shown_level()
	var far: LabyrinthChamber = level.chambers[level.chambers.size() - 1]
	assert_false(_ambience.rooms.is_lit(far.index), "the last room is not yet seen")
	var middle: Vector2 = (Vector2(far.rect.position) + Vector2(far.rect.size) / 2.0) * TILE
	assert_eq(_ambience.brightness_at(middle), 0.0, "the unseen stage is still black")
