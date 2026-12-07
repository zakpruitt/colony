extends "res://tests/unit/abilities_on_screen_test_base.gd"
## Spec 185: the last old art in the world. The ladder, the surface, the XP mote and the spark are
## Deepglow sheets; a stun's stars are `bone` with a `white` centre; mending motes rise in the
## colour of whoever put the mending on; and no sheet under assets/sprites/ outside ui/ is left
## in the master palette.
##
## R5 and R6 build a World with its CombatEffects (spec 056's rig) and read the pixels
## [StatusMarks] recorded painting: headless Godot draws nothing, but still calls _draw.

const SPRITES: String = "res://assets/sprites/"
const LADDER: String = "res://assets/sprites/tiles/ladder"
const SURFACE: String = "res://assets/sprites/tiles/surface"
const MOTE: String = "res://assets/sprites/fx/mote"
const SPARK: String = "res://assets/sprites/fx/spark"
const TILE_SIZE: Vector2i = Vector2i(16, 16)
## R1: an area that is not the one the ladder is drawn in.
const ELSEWHERE: StringName = &"claypits"
## R6: the class that stands in for the Mage.
const RANGER_CLASS: StringName = &"ranger"
## R5, R6: the ability a status is put on with; any one the game knows.
const STATUS_ABILITY: StringName = &"shield_bash"

# --- Helpers -------------------------------------------------------------------


## Checks the sheet at [param base] (no extension) is a Deepglow one with [param parts] of
## [param size], and returns it.
func _deepglow_sheet(base: String, parts: PackedStringArray, size: Vector2i) -> PixelSheet:
	var what: String = base.get_file()
	var source: String = FileAccess.get_file_as_string(base + ".px")
	assert_true(source.contains("palette = deepglow"), "%s: its source is Deepglow" % what)
	var sheet: PixelSheet = PixelSheet.load_sheet(base + ".png")
	assert_not_null(sheet, "%s: baked" % what)
	if sheet == null:
		return null
	assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: a Deepglow sheet" % what)
	assert_eq(sheet.part_names, parts, "%s: its parts as before" % what)
	assert_eq(sheet.size, size, "%s: its size as before" % what)
	return sheet


## How many opaque pixels of each colour (as html) [param sheet] holds, over all its parts.
func _pixels_of(sheet: PixelSheet) -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	for part_name: String in sheet.part_names:
		var atlas: AtlasTexture = sheet.part(StringName(part_name))
		var image: Image = SpriteBounds.image_of(atlas.atlas).get_region(Rect2i(atlas.region))
		for y: int in image.get_height():
			for x: int in image.get_width():
				var colour: Color = image.get_pixel(x, y)
				if colour.a >= 0.5:
					var key: String = colour.to_html(false)
					found[key] = found.get(key, 0) + 1
	return found


static func _html(colour_name: StringName) -> String:
	return Deepglow.colour(colour_name).to_html(false)


## Every `.px` under [param folder] and the folders in it but `ui`, into [param into].
func _sources_in(folder: String, into: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".px"):
			into.append(folder + file)
	for inner: String in DirAccess.get_directories_at(folder):
		if inner != "ui":
			_sources_in(folder + inner + "/", into)


## Moves the effects on a frame, lets the marks draw, and returns how many pixels of each colour
## (as html) they painted.
func _marks_painted() -> Dictionary[String, int]:
	_fx.advance(FRAME)
	await get_tree().process_frame
	var painted: Dictionary[String, int] = {}
	for at: Vector2i in _marks().recorded:
		var key: String = _marks().recorded[at].to_html(false)
		painted[key] = painted.get(key, 0) + 1
	return painted


# --- R1 ------------------------------------------------------------------------


func test_r1_the_ladder() -> void:
	var parts := PackedStringArray(["left", "right", "top_left", "top_right"])
	var sheet: PixelSheet = _deepglow_sheet(LADDER, parts, TILE_SIZE)
	if sheet == null:
		return
	# Drawn in the home area's names: whatever is not fill or mid is a colour the swap carries.
	var home: PackedColorArray = AmbienceSwap.colours(PropLight.HOME)
	var carried: Dictionary[String, bool] = {_html(&"fill"): true, _html(&"mid"): true}
	for colour: Color in home:
		carried[colour.to_html(false)] = true
	var painted: Dictionary[String, int] = _pixels_of(sheet)
	for key: String in painted:
		assert_true(
			carried.has(key), "a ladder pixel of %s is fill, mid or one the swap moves" % key
		)
	var light: DeepglowTone = Deepglow.of_area(PropLight.HOME)
	var lit: int = painted.get(light.colour.to_html(false), 0)
	lit += painted.get(light.dim.to_html(false), 0) + painted.get(light.hot.to_html(false), 0)
	assert_gt(lit, 0, "the ladder is caught by the light")

	var labyrinth: Labyrinth = winding_labyrinth()
	for area: StringName in [PropLight.HOME, ELSEWHERE]:
		var wanted: ShaderMaterial = AmbienceSwap.material(area)
		var view: LabyrinthView = zoned_view(labyrinth, 1, area)
		var layers: Array[Node] = view.find_children("Ladder", "TileMapLayer", true, false)
		assert_gt(layers.size(), 0, "%s: the stage has its ladder layer" % area)
		for layer: Node in layers:
			var shown: TileMapLayer = layer as TileMapLayer
			assert_gt(shown.get_used_cells().size(), 0, "%s: with ladders on it" % area)
			assert_eq(shown.material, wanted, "%s: shown in its own colours" % area)
		for other: Node in view.find_children("Ground", "TileMapLayer", true, false):
			assert_null((other as TileMapLayer).material, "%s: the earth is left as drawn" % area)
	var swap: ShaderMaterial = AmbienceSwap.material(ELSEWHERE)
	assert_not_null(swap, "%s has a swap" % ELSEWHERE)
	if swap == null:
		return
	var to: PackedColorArray = swap.get_shader_parameter(&"to_colors")
	var there: DeepglowTone = Deepglow.of_area(ELSEWHERE)
	assert_eq(to[0].to_html(false), there.colour.to_html(false), "its light is that area's")
	assert_eq(to[2].to_html(false), there.dim.to_html(false), "and its dim")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_surface() -> void:
	var sheet: PixelSheet = _deepglow_sheet(
		SURFACE, PackedStringArray(["sky", "ground"]), TILE_SIZE
	)
	if sheet == null:
		return
	var atlas: AtlasTexture = sheet.part(&"sky")
	var image: Image = SpriteBounds.image_of(atlas.atlas).get_region(Rect2i(atlas.region))
	var fill: Color = Deepglow.colour(&"fill")
	var far: float = 0.0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var colour: Color = image.get_pixel(x, y)
			far = maxf(far, maxf(absf(colour.r - fill.r), absf(colour.g - fill.g)))
			far = maxf(far, absf(colour.b - fill.b))
	assert_lt(far, 0.1, "the sky is a night one, near fill")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_xp_mote() -> void:
	var sheet: PixelSheet = _deepglow_sheet(MOTE, PackedStringArray(["mote"]), Vector2i(5, 5))
	if sheet == null:
		return
	var painted: Dictionary[String, int] = _pixels_of(sheet)
	for key: String in painted:
		assert_true(key in [_html(&"bone"), _html(&"white")], "a mote pixel of %s" % key)
	var bone: int = painted.get(_html(&"bone"), 0)
	var white: int = painted.get(_html(&"white"), 0)
	assert_gt(bone, 0, "it is bone")
	assert_gt(white, 0, "with a white core")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_spark() -> void:
	var sheet: PixelSheet = _deepglow_sheet(SPARK, PackedStringArray(["spark"]), Vector2i(3, 3))
	if sheet == null:
		return
	var painted: Dictionary[String, int] = _pixels_of(sheet)
	var white: int = painted.get(_html(&"white"), 0)
	assert_eq(painted.size(), 1, "every pixel white: %s" % [painted.keys()])
	assert_eq(white, 5, "the same five pixels")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_stuns_stars() -> void:
	var monster: int = _monster()
	assert_ne(monster, -1, "the world shows a monster")
	var battle: Battle = _battle(monster)
	_sim.expedition.battle = null
	var foe: Combatant = battle.combatant(monster)
	_marks().recording = true
	var effect: AbilityEffect = _status(AbilityEffect.Status.STUNNED)
	BattleStatuses.apply(battle, battle.combatant(KNIGHT), foe, effect, STATUS_ABILITY)
	_deliver(battle)
	var painted: Dictionary[String, int] = await _marks_painted()
	var stars: int = _marks().drawn(monster).count("star")
	assert_eq(stars, StatusMarks.STARS, "three stars circle its head")
	var bone: int = painted.get(_html(&"bone"), 0)
	var white: int = painted.get(_html(&"white"), 0)
	assert_gt(bone, white, "the stars are bone")
	assert_gt(white, 0, "each with a white centre")
	assert_eq(painted.size(), 2, "and nothing else, no outline: %s" % [painted.keys()])
	BattleStatuses.end(battle, foe, AbilityEffect.Status.STUNNED)
	_deliver(battle)
	painted = await _marks_painted()
	assert_eq(painted.size(), 0, "gone with the stun")


# --- R6 ------------------------------------------------------------------------


func test_r6_mending_motes() -> void:
	var ranger: Hero = stand_in(_sim.party, RANGER_CLASS, MAGE_PLACE)
	var monster: int = _monster()
	assert_ne(monster, -1, "the world shows a monster")
	var battle: Battle = _battle(monster)
	_sim.expedition.battle = null
	var bearer: Combatant = battle.combatant(KNIGHT)
	_marks().recording = true
	var effect: AbilityEffect = _status(AbilityEffect.Status.MENDING)
	for row: Array in [[CLERIC, &"cleric"], [ranger.id, RANGER_CLASS]]:
		var mender: int = row[0]
		var look: StringName = row[1]
		BattleStatuses.apply(battle, battle.combatant(mender), bearer, effect, STATUS_ABILITY)
		_deliver(battle)
		var painted: Dictionary[String, int] = await _marks_painted()
		assert_has(_marks().drawn(KNIGHT), "mote:mending", "%s: motes rise" % look)
		var own: int = painted.get(_html(look), 0)
		var white: int = painted.get(_html(&"white"), 0)
		assert_gt(own, 0, "%s: in its own colour" % look)
		assert_gt(white, 0, "%s: with white" % look)
		assert_eq(painted.size(), 2, "%s: and no other: %s" % [look, painted.keys()])
		BattleStatuses.end(battle, bearer, AbilityEffect.Status.MENDING)
		_deliver(battle)
		painted = await _marks_painted()
		assert_eq(painted.size(), 0, "%s: gone with the mending" % look)


# --- R7 ------------------------------------------------------------------------


func test_r7_nothing_else_is_left() -> void:
	var sources: PackedStringArray = []
	_sources_in(SPRITES, sources)
	assert_gt(sources.size(), 20, "setup: the sprite sources are found")
	for path: String in sources:
		var text: String = FileAccess.get_file_as_string(path)
		assert_true(text.contains("palette = deepglow"), "%s is a Deepglow sheet" % path)
