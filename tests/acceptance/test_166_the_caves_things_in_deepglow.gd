extends "res://tests/support/cave_fixture.gd"
## Acceptance tests for specs/166-the-caves-things-in-deepglow/spec.md, one per requirement with
## a test: the ambience sheets redrawn as Deepglow sheets, shown in each area's colours, and
## every light and mote of the caves coloured from Deepglow. The sheets are read as text, so a
## colour is checked by its name.

## The quest props' test, whose readers of a `.px` source are used here as they are.
const QUEST_PROPS_TEST := preload("res://tests/acceptance/test_164_quest_props_in_deepglow.gd")
const DIR: String = "res://assets/sprites/ambience"
const HOME: StringName = &"mossy_hollow"
## Every sheet, its canvas and its parts, as they are on `dev` before this spec.
const SHEETS: Dictionary[String, Array] = {
	"bedroll": [Vector2i(24, 8), ["red", "green"]],
	"bones": [Vector2i(16, 8), ["pile", "skull"]],
	"buried":
	[
		Vector2i(16, 16),
		[
			"stone_0",
			"stone_1",
			"root_0",
			"root_1",
			"worm",
			"bone",
			"skull",
			"shell",
			"fish",
			"ore_copper",
			"ore_iron",
			"ore_gold",
			"crystal_ore",
			"gem",
		]
	],
	"campfire": [Vector2i(24, 24), ["logs", "flame_0", "flame_1", "flame_2", "flame_3"]],
	"chest": [Vector2i(16, 16), ["closed"]],
	"coins": [Vector2i(16, 8), ["big", "small"]],
	"column":
	[
		Vector2i(16, 41),
		[
			"loam_4_top",
			"loam_4_foot",
			"loam_5_top",
			"loam_5_foot",
			"clay_4_top",
			"clay_4_foot",
			"clay_5_top",
			"clay_5_foot",
			"stone_4_top",
			"stone_4_foot",
			"stone_5_top",
			"stone_5_foot",
			"deep_4_top",
			"deep_4_foot",
			"deep_5_top",
			"deep_5_foot",
		]
	],
	"crate": [Vector2i(16, 16), ["broken"]],
	"critters": [Vector2i(8, 8), ["beetle_0", "beetle_1", "moth_0", "moth_1"]],
	"crypt":
	[
		Vector2i(16, 16),
		["pillar_top", "pillar_shaft", "pillar_foot", "alcove_skull", "alcove_candle"]
	],
	"crystal": [Vector2i(16, 16), ["cyan", "orchid"]],
	"eyes": [Vector2i(10, 5), ["small", "large"]],
	"mushroom": [Vector2i(16, 16), ["brown", "red", "glow_cyan", "glow_green"]],
	"nest": [Vector2i(16, 8), ["eggs"]],
	"puddle": [Vector2i(16, 4), ["water"]],
	"roots": [Vector2i(16, 24), ["long", "short", "fork"]],
	"sparkle": [Vector2i(7, 7), ["small", "big"]],
	"stalactite":
	[
		Vector2i(8, 16),
		[
			"loam",
			"clay",
			"stone",
			"deep",
			"loam_mid",
			"loam_short",
			"clay_mid",
			"clay_short",
			"stone_mid",
			"stone_short",
			"deep_mid",
			"deep_short",
		]
	],
	"stalagmite":
	[
		Vector2i(12, 22),
		[
			"loam_small",
			"loam_mid",
			"loam_tall",
			"clay_small",
			"clay_mid",
			"clay_tall",
			"stone_small",
			"stone_mid",
			"stone_tall",
			"deep_small",
			"deep_mid",
			"deep_tall",
		]
	],
	"torch":
	[
		Vector2i(16, 16),
		[
			"bracket",
			"flame_0",
			"flame_1",
			"flame_2",
			"flame_3",
			"teal_0",
			"teal_1",
			"teal_2",
			"teal_3",
			"unlit",
		]
	],
	"far": [Vector2i(64, 64), ["loam", "clay", "stone", "deep"]],
	"hollow":
	[
		Vector2i(48, 40),
		[
			"loam_big",
			"loam_big_hole",
			"loam_small",
			"loam_small_hole",
			"clay_big",
			"clay_big_hole",
			"clay_small",
			"clay_small_hole",
			"stone_big",
			"stone_big_hole",
			"stone_small",
			"stone_small_hole",
			"deep_big",
			"deep_big_hole",
			"deep_small",
			"deep_small_hole"
		]
	],
	"wall":
	[
		Vector2i(48, 32),
		[
			"loam_0",
			"loam_1",
			"loam_2",
			"clay_0",
			"clay_1",
			"clay_2",
			"stone_0",
			"stone_1",
			"stone_2",
			"deep_0",
			"deep_1",
			"deep_2"
		]
	],
	"urn": [Vector2i(16, 16), ["urn", "pot"]],
	"web": [Vector2i(16, 16), ["left", "right", "strand"]],
}
## Sheets shown in one area only, and the area whose names they are drawn in.
const ONE_AREA: Dictionary[String, StringName] = {
	"roots": MOSSY,
	"urn": CLAY,
	"crate": CLAY,
	"crypt": CRYPT,
	"crystal": EMBER,
}
## Sheets whose parts each belong to the earth stratum their name begins with.
const BY_STRATUM: Array[String] = ["stalactite", "stalagmite", "column", "far", "hollow", "wall"]
## Sheets of the back wall itself, which may use every cave colour of the area.
const BACK_WALL: Array[String] = ["far", "hollow", "wall"]
## The only sheets with gold on them, and with white, and with ember.
const GOLDEN: Array[String] = ["chest", "coins", "sparkle"]
const WHITE: Array[String] = ["torch", "sparkle"]
const EMBER_NAMES: Array[String] = ["ember", "ember_hot", "ember_dim"]
## How many seeds of dressed stages the lights are looked for in.
const SEEDS: int = 8

# --- Helpers -------------------------------------------------------------------


static func _px(sheet: String) -> Dictionary:
	return QUEST_PROPS_TEST._read_px("%s/%s.px" % [DIR, sheet])


static func _named(px: Dictionary, part: String) -> Dictionary[Vector2i, String]:
	return QUEST_PROPS_TEST._named_pixels(px, part)


## The colour names of [param part] of [param px], each once.
static func _names(px: Dictionary, part: String) -> Array[String]:
	var found: Array[String] = []
	var pixels: Dictionary[Vector2i, String] = _named(px, part)
	for at: Vector2i in pixels:
		if not found.has(pixels[at]):
			found.append(pixels[at])
	return found


## The area whose names [param part] of [param sheet] is drawn in.
static func _area_of(sheet: String, part: String) -> StringName:
	if ONE_AREA.has(sheet):
		return ONE_AREA[sheet]
	if BY_STRATUM.has(sheet):
		var stratum: StringName = StringName(part.get_slice("_", 0))
		return AmbienceMood.AREA_OF_BAND[LabyrinthTiles.STRATA.find(stratum)]
	if sheet == "mushroom":
		return EMBER if part.begins_with("glow") else MOSSY
	if sheet == "torch" and part.begins_with("teal"):
		return EMBER
	return HOME


## The names a shared sheet may be drawn in: Mossy Hollow's that the ambience's swap carries.
static func _shared_names() -> Array[String]:
	var found: Array[String] = _light_names(HOME)
	for step: int in AmbienceSwap.CAVE:
		found.append("%s_%d" % [HOME, step])
	return found


## The names an area's own things may be drawn in: its cave colours, its light and its glows.
static func _area_names(area: StringName) -> Array[String]:
	var found: Array[String] = []
	for step: int in 4:
		found.append("%s_%d" % [area, step])
	for suffix: String in ["_light", "_light_hot", "_light_dim", "_flora", "_flora_2"]:
		found.append(String(area) + suffix)
	return found


static func _light_names(area: StringName) -> Array[String]:
	var found: Array[String] = []
	for suffix: String in ["_light", "_light_hot", "_light_dim"]:
		found.append(String(area) + suffix)
	return found


## A world over a winding simulation, not processing by itself.
func _bare_world() -> World:
	var world := World.new()
	world.simulation = winding_simulation(1)
	add_child_autofree(world)
	world.set_process(false)
	return world


## Checks [param level] is shown in [param area]'s colours: no swap at home, the area's own
## swap elsewhere, on the level and on what it draws over the darkness.
func _check_swap(level: AmbienceLevel, area: StringName, what: String) -> void:
	var glow: CanvasItem = level.get_node("Glow") as CanvasItem
	if area == HOME:
		assert_null(level.material, "%s: no swap at home" % what)
		assert_null(glow.material, "%s: nor on its glow" % what)
		return
	var swap: ShaderMaterial = level.material as ShaderMaterial
	assert_not_null(swap, "%s: a swap" % what)
	assert_same(glow.material, swap, "%s: its glow too" % what)
	if swap == null:
		return
	var from: PackedColorArray = swap.get_shader_parameter(&"from_colors")
	var to: PackedColorArray = swap.get_shader_parameter(&"to_colors")
	var home: DeepglowTone = Deepglow.of_area(HOME)
	var there: DeepglowTone = Deepglow.of_area(area)
	for pair: PackedColorArray in [
		PackedColorArray([home.colour, there.colour]), PackedColorArray([home.hot, there.hot])
	]:
		var at: int = from.find(pair[0])
		assert_true(at >= 0 and to[at] == pair[1], "%s: home's light into its own" % what)


# --- R1 ------------------------------------------------------------------------


func test_r1_every_sheet_is_deepglow_with_the_same_parts() -> void:
	var files: Array[String] = []
	for path: String in DirAccess.get_files_at(DIR):
		if path.ends_with(".px"):
			files.append(path.get_basename())
	files.sort()
	var listed: Array[String] = []
	listed.assign(SHEETS.keys())
	listed.sort()
	assert_eq(files, listed, "the 25 sheets, and no other")
	for sheet: String in SHEETS:
		var px: Dictionary = _px(sheet)
		var palette: String = px["palette"]
		assert_eq(palette, PixelSheet.DEEPGLOW, "%s: a Deepglow source" % sheet)
		var baked: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [DIR, sheet])
		assert_eq(baked.palette, PixelSheet.DEEPGLOW, "%s: baked from it" % sheet)
		var wanted: Array = SHEETS[sheet]
		var canvas: Vector2i = wanted[0]
		var parts: Array = wanted[1]
		assert_eq(baked.size, canvas, "%s: its canvas" % sheet)
		assert_eq(Array(px["order"] as PackedStringArray), parts, "%s: its parts" % sheet)
		for part: String in px["order"]:
			var what: String = "%s %s" % [sheet, part]
			var allowed: Array[String] = ["fill", "mid"]
			var own: StringName = _area_of(sheet, part)
			var shared: bool = own == HOME and not ONE_AREA.has(sheet) and sheet != "mushroom"
			shared = shared and not BY_STRATUM.has(sheet)
			allowed.append_array(_shared_names() if shared else _area_names(own))
			if BACK_WALL.has(sheet):
				for step: int in 8:
					allowed.append("%s_%d" % [own, step])
			if GOLDEN.has(sheet):
				allowed.append_array(["gold", "gold_hot", "gold_dim"])
			if WHITE.has(sheet):
				allowed.append("white")
			if sheet == "campfire":
				allowed.append_array(EMBER_NAMES)
			var names: Array[String] = _names(px, part)
			assert_gt(names.size(), 0, "%s: drawn" % what)
			var others: Array[String] = []
			for colour: String in names:
				if not allowed.has(colour):
					others.append(colour)
			assert_eq(others, [] as Array[String], "%s: only the rule's names" % what)


# --- R4 ------------------------------------------------------------------------


func test_r4_fire() -> void:
	var torch: Dictionary = _px("torch")
	for frame: int in 4:
		for flame: Array in [["flame_%d" % frame, HOME], ["teal_%d" % frame, EMBER]]:
			var part: String = flame[0]
			var area: StringName = flame[1]
			var names: Array[String] = _names(torch, part)
			var allowed: Array[String] = _light_names(area)
			allowed.append("white")
			for colour: String in names:
				assert_has(allowed, colour, "torch %s: the area's light and white" % part)
			assert_has(names, String(area) + "_light", "torch %s: a body of light" % part)
			assert_has(names, String(area) + "_light_hot", "torch %s: a hot core" % part)
			var white: int = 0
			var pixels: Dictionary[Vector2i, String] = _named(torch, part)
			for at: Vector2i in pixels:
				white += 1 if pixels[at] == "white" else 0
			assert_eq(white, 1, "torch %s: a pixel of white at its heart" % part)
	var campfire: Dictionary = _px("campfire")
	for frame: int in 4:
		var part: String = "flame_%d" % frame
		var names: Array[String] = _names(campfire, part)
		for colour: String in names:
			assert_has(EMBER_NAMES, colour, "campfire %s: ember" % part)
		assert_has(names, "ember", "campfire %s: ember" % part)
		assert_has(names, "ember_hot", "campfire %s: ember_hot" % part)
	var torches: Dictionary[StringName, int] = {}
	var campfires: Array[int] = [0]
	each_dressed_stage(
		SEEDS,
		func(
			what: String,
			area: StringName,
			_level: LabyrinthLevel,
			_view: LabyrinthView,
			dressed: AmbienceLevel
		) -> void:
			_check_swap(dressed, area, what)
			var tint: Color = Deepglow.of_area(area).colour
			for lit: AmbienceProp in dressed.torches + dressed.cache_torches:
				assert_eq(lit.light.color, tint, "%s: a torch in its area's light" % what)
				torches[area] = torches.get(area, 0) + 1
			for prop: AmbienceProp in dressed.props:
				if prop.name == &"campfire":
					campfires[0] += 1
					var leaning: Color = tint.lerp(Deepglow.colour(&"ember"), 0.3)
					assert_eq(prop.light.color, leaning, "%s: the campfire leans to ember" % what)
	)
	for area: StringName in AREAS:
		var lit: int = torches.get(area, 0)
		assert_gt(lit, 0, "torches lit in %s" % area)
	assert_gt(campfires[0], 0, "a START chamber's campfire looked at")
	# A rest's camp, out of the START chamber, takes the area's swap as well.
	var world: World = _bare_world()
	for area: StringName in AREAS + [HOME]:
		world.labyrinth_view.area = area
		world.camp.animate(0.0)
		for piece: String in ["Logs", "Flame", "BedrollRed", "BedrollGreen"]:
			var shown: CanvasItem = world.camp.get_node(piece) as CanvasItem
			var what: String = "%s: the camp's %s" % [area, piece]
			if area == HOME:
				assert_null(shown.material, what + ", no swap at home")
			else:
				assert_same(shown.material, PropLight.material(area), what)


# --- R5 ------------------------------------------------------------------------


func test_r5_gold_and_glow() -> void:
	for sheet: String in SHEETS:
		var px: Dictionary = _px(sheet)
		var gold: int = 0
		for part: String in px["order"]:
			for colour: String in _names(px, part):
				gold += 1 if colour.begins_with("gold") else 0
		if GOLDEN.has(sheet):
			assert_gt(gold, 0, "%s: carries gold" % sheet)
		else:
			assert_eq(gold, 0, "%s: no gold" % sheet)
	for band: int in AmbienceDecor.TABLE.size():
		var flora: PackedColorArray = Deepglow.flora(AmbienceMood.AREA_OF_BAND[band])
		for row: Array in AmbienceDecor.rows(AmbienceDecor.TABLE, band):
			var more: Dictionary = AmbienceDecor.more(row)
			for tint: StringName in more.get(AmbienceDecor.GLOW, []):
				assert_true(flora.has(Deepglow.colour(tint)), "%s glows in flora" % row[0])
	var gleams: Array[int] = [0]
	var glows: Array[int] = [0]
	each_dressed_stage(
		SEEDS,
		func(
			what: String,
			area: StringName,
			_level: LabyrinthLevel,
			_view: LabyrinthView,
			dressed: AmbienceLevel
		) -> void:
			var flora: PackedColorArray = Deepglow.flora(area)
			for prop: AmbienceProp in dressed.props + dressed.cache_props:
				if prop.light == null:
					continue
				if prop.light.kind == &"gleam":
					gleams[0] += 1
					assert_eq(prop.light.color, Deepglow.colour(&"gold"), "%s: gold gleam" % what)
				elif prop.light.kind == &"glow":
					glows[0] += 1
					assert_true(flora.has(prop.light.color), "%s: %s glows" % [what, prop.name])
					if prop.name == &"crystal":
						var second: Color = Deepglow.colour(StringName(String(area) + "_flora_2"))
						assert_eq(prop.light.color, second, "%s: a crystal's flora_2" % what)
	)
	assert_gt(gleams[0], 0, "a vault's gleam looked at")
	assert_gt(glows[0], 0, "a glowing prop's light looked at")


# --- R6 ------------------------------------------------------------------------


func test_r6_eyes_in_the_dark() -> void:
	var eyes: Dictionary = _px("eyes")
	for part: String in ["small", "large"]:
		var pixels: Dictionary[Vector2i, String] = _named(eyes, part)
		assert_eq(pixels.size(), 4, "%s: two pixels each" % part)
		for at: Vector2i in pixels:
			assert_eq(pixels[at], "mossy_hollow_light_hot", "%s: Mossy Hollow's hot light" % part)
			var paired: bool = pixels.has(at + Vector2i.LEFT) or pixels.has(at + Vector2i.RIGHT)
			assert_true(paired, "%s %s: one of an eye's two pixels" % [part, at])
	var home_hot: Color = Deepglow.of_area(HOME).hot
	var world: World = _bare_world()
	for area: StringName in AREAS:
		world.labyrinth_view.area = area
		world.eyes.watch({} as Dictionary[int, bool], 0.0)
		if area == HOME:
			assert_null(world.eyes.material, "at home the eyes need no swap")
			continue
		var swap: ShaderMaterial = world.eyes.material as ShaderMaterial
		assert_same(swap, PropLight.material(area), "%s: the eyes take the area's swap" % area)
		if swap == null:
			continue
		var from: PackedColorArray = swap.get_shader_parameter(&"from_colors")
		var to: PackedColorArray = swap.get_shader_parameter(&"to_colors")
		var at: int = from.find(home_hot)
		assert_true(at >= 0, "%s: the swap reads the eyes' colour" % area)
		if at >= 0:
			assert_eq(to[at], Deepglow.of_area(area).hot, "%s: eyes in its _light_hot" % area)
	world.labyrinth_view.area = HOME
	world.eyes.watch({} as Dictionary[int, bool], 0.0)
	assert_null(world.eyes.material, "back home, no swap again")


# --- R7 ------------------------------------------------------------------------


func test_r7_no_master_palette_in_the_caves() -> void:
	var sources: Dictionary[String, String] = {}
	scripts_in("res://game/ambience", sources)
	assert_gt(sources.size(), 10, "the ambience's scripts read")
	for path: String in sources:
		assert_eq(sources[path].find("Palette.color("), -1, "%s: asks no Palette" % path)
