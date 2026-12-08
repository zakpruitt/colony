extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/165-side-paths-in-deepglow/spec.md, one per requirement: the side
## paths' gates, their caches and the doorway redrawn as Deepglow sheets, shown in the light of
## their area. The sheets are read as text, so a colour is checked by its name.

## The quest props' test, whose readers of a `.px` source are used here as they are.
const QUEST_PROPS_TEST := preload("res://tests/acceptance/test_164_quest_props_in_deepglow.gd")
const PROPS: String = "res://assets/sprites/props"
const MOCK: String = "res://specs/164-quest-props-in-deepglow/sheet"
## Each sheet and the parts it must hold.
const SHEETS: Dictionary[String, Array] = {
	"locked_gate": ["closed", "open"],
	"rubble": ["closed", "open"],
	"rune_seal": ["closed", "open"],
	"hidden_crack": ["closed", "open"],
	"cache": ["closed", "open"],
	"doorway": ["doorway"],
}
## The only parts with gold on them: something to gain.
const GOLDEN: Array[String] = ["locked_gate closed", "cache closed"]
## The areas the mock-up drew its props in, whose light names stand for Mossy Hollow's here.
const MOCK_AREAS: Array[String] = ["claypits", "old_crypt"]
const HOME: StringName = &"mossy_hollow"
## How far from the seal's middle its runes lie: inside the ring cut near its edge.
const RUNE_REACH: float = 10.5

# --- Helpers -------------------------------------------------------------------


static func _px_of(path: String) -> Dictionary:
	return QUEST_PROPS_TEST._read_px(path)


static func _named(px: Dictionary, part: String) -> Dictionary[Vector2i, String]:
	return QUEST_PROPS_TEST._named_pixels(px, part)


static func _holds_named(
	big: Dictionary[Vector2i, String], small: Dictionary[Vector2i, String], by_colour: bool
) -> bool:
	return QUEST_PROPS_TEST._holds_rows(big, small, by_colour)


## [param pixels] with the light of the areas the mock-up drew in named as Mossy Hollow's.
static func _at_home(pixels: Dictionary[Vector2i, String]) -> Dictionary[Vector2i, String]:
	var moved: Dictionary[Vector2i, String] = {}
	for at: Vector2i in pixels:
		var colour: String = pixels[at]
		for area: String in MOCK_AREAS:
			if colour.begins_with(area + "_light"):
				colour = String(HOME) + colour.substr(area.length())
		moved[at] = colour
	return moved


static func _is_light(colour: String) -> bool:
	return colour.begins_with(String(HOME) + "_light")


## The groups of light pixels (touching, corners too) within [constant RUNE_REACH] of the
## middle of every light pixel of [param pixels].
static func _rune_groups(pixels: Dictionary[Vector2i, String]) -> int:
	var lit: Array[Vector2i] = []
	var middle := Vector2.ZERO
	for at: Vector2i in pixels:
		if _is_light(pixels[at]):
			lit.append(at)
			middle += Vector2(at)
	if lit.is_empty():
		return 0
	middle /= float(lit.size())
	var near: Dictionary[Vector2i, bool] = {}
	for at: Vector2i in lit:
		if Vector2(at).distance_to(middle) <= RUNE_REACH:
			near[at] = true
	var groups: int = 0
	var steps: Array[Vector2i] = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if dx != 0 or dy != 0:
				steps.append(Vector2i(dx, dy))
	while not near.is_empty():
		groups += 1
		var open: Array[Vector2i] = [near.keys()[0]]
		near.erase(open[0])
		while not open.is_empty():
			var at: Vector2i = open.pop_back()
			for step: Vector2i in steps:
				if near.has(at + step):
					near.erase(at + step)
					open.append(at + step)
	return groups


## A world over a winding simulation whose party stands before a side path on stage 1, its
## gate and cache shown; Vector2i(stage, place in the level's side paths).
func _side_path_shown() -> Vector2i:
	var found: Vector2i = _find(1, true)
	var sim: Simulation = winding_simulation(found.x)
	_keep_unskilled(sim)
	_stand_before(sim, 1, found.y, 1)
	_show(sim)
	_play_frame(false)
	return Vector2i(1, found.y)


## Shows the world's side props again as if they stood in [param area].
func _side_props_in(area: StringName, stage: int) -> SideProps:
	_world.side_props.clear()
	_world.labyrinth_view.area = area
	_world.side_props.scan([stage])
	return _world.side_props


## The material the quest props use in [param area].
static func _quest_material(area: StringName) -> Material:
	var looks: QuestLooks = QuestLooks.choose(
		area, 1, 0, &"locked_chest", Vector2(400, 160), Vector2(160, 640)
	)
	return looks.material()


func _check_light(shown: Sprite2D, area: StringName, what: String) -> void:
	assert_not_null(shown, "%s: shown" % what)
	if shown == null:
		return
	if area == HOME:
		assert_null(shown.material, "%s: no swap at home" % what)
		return
	assert_not_null(shown.material, "%s: a swap" % what)
	assert_same(shown.material, _quest_material(area), "%s: the quest props' swap" % what)
	var swap: ShaderMaterial = shown.material as ShaderMaterial
	if swap == null:
		return
	var to: PackedColorArray = swap.get_shader_parameter(&"to_colors")
	assert_true(to.has(Deepglow.of_area(area).hot), "%s: into the area's light" % what)


# --- R1 ------------------------------------------------------------------------


func test_r1_deepglow_sheets_with_the_same_parts() -> void:
	var allowed: Array[String] = QUEST_PROPS_TEST.ALLOWED
	for file: String in SHEETS:
		var px: Dictionary = _px_of("%s/%s.px" % [PROPS, file])
		var palette: String = px["palette"]
		assert_eq(palette, PixelSheet.DEEPGLOW, "%s: a Deepglow source" % file)
		var baked: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [PROPS, file])
		assert_eq(baked.palette, PixelSheet.DEEPGLOW, "%s: baked from it" % file)
		var have: Array = Array(px["order"] as PackedStringArray)
		var wanted: Array = SHEETS[file].duplicate()
		have.sort()
		wanted.sort()
		assert_eq(have, wanted, "%s: exactly its parts" % file)
		for part: String in have:
			var pixels: Dictionary[Vector2i, String] = _named(px, part)
			assert_gt(pixels.size(), 0, "%s %s: drawn" % [file, part])
			var gold: int = 0
			var others: Dictionary[String, bool] = {}
			for at: Vector2i in pixels:
				var colour: String = pixels[at]
				if not allowed.has(colour):
					others[colour] = true
				gold += 1 if colour.begins_with("gold") else 0
			assert_eq(others.keys(), [], "%s %s: only the allowed colours" % [file, part])
			if GOLDEN.has("%s %s" % [file, part]):
				assert_gt(gold, 0, "%s %s: carries gold" % [file, part])
			else:
				assert_eq(gold, 0, "%s %s: no gold" % [file, part])


# --- R2 ------------------------------------------------------------------------


func test_r2_the_approved_designs() -> void:
	# The locked gate: the mock-up's rows, its lock gold.
	var gate: Dictionary = _px_of("%s/locked_gate.px" % PROPS)
	var mock_gate: Dictionary = _px_of("%s/locked_gate.px" % MOCK)
	assert_true(
		_holds_named(_named(gate, "closed"), _named(mock_gate, "body"), true),
		"the locked gate's closed is the mock-up's gate"
	)
	assert_false(
		_holds_named(_named(gate, "open"), _named(mock_gate, "body"), false), "open, it stands ajar"
	)

	# The rubble: the mock-up's heap with its glowcaps.
	var rubble: Dictionary = _px_of("%s/rubble.px" % PROPS)
	var heap: Dictionary[Vector2i, String] = _at_home(_named(_px_of("%s/rubble.px" % MOCK), "body"))
	assert_true(
		_holds_named(_named(rubble, "closed"), heap, true),
		"the rubble's closed is the mock-up's heap"
	)
	var cleared: Dictionary[Vector2i, String] = _named(rubble, "open")
	var caps: int = 0
	for at: Vector2i in cleared:
		caps += 1 if _is_light(cleared[at]) else 0
	assert_gt(caps, 0, "the rubble's caps still on the stones cleared aside")

	# The rune seal: the mock-up's round stone with six runes round its middle; open, none lit.
	var seal: Dictionary = _px_of("%s/rune_seal.px" % PROPS)
	var stone: Dictionary[Vector2i, String] = _named(_px_of("%s/rune_seal.px" % MOCK), "body")
	var closed: Dictionary[Vector2i, String] = _named(seal, "closed")
	assert_true(_holds_named(closed, stone, false), "the rune seal's closed is the mock-up's stone")
	assert_eq(_rune_groups(closed), 6, "six runes round its middle")
	var split: Dictionary[Vector2i, String] = _named(seal, "open")
	var lit: int = 0
	for at: Vector2i in split:
		lit += 1 if _is_light(split[at]) else 0
	assert_eq(lit, 0, "open, the seal is dark")


# --- R4 ------------------------------------------------------------------------


func test_r4_in_the_areas_light() -> void:
	var at: Vector2i = _side_path_shown()
	for area: StringName in Content.area_ids():
		var props: SideProps = _side_props_in(area, at.x)
		_check_light(props.gate_at(at.x, at.y).sprite, area, "a gate in %s" % area)
		_check_light(props.cache_at(at.x, at.y).sprite, area, "a cache in %s" % area)
		# The cache's glint takes its gold.
		var glints: PropGlints = props.get_node("Glints") as PropGlints
		assert_eq(
			glints.colour_of(at), Deepglow.colour(&"gold_hot"), "a cache's glint in %s: gold" % area
		)
		var view: LabyrinthView = zoned_view(_sim.labyrinth, 1, area)
		var doors: Array[Node] = view.find_children("Doorway*", "Sprite2D", true, false)
		assert_gt(doors.size(), 0, "a doorway in %s" % area)
		for door: Node in doors:
			_check_light(door as Sprite2D, area, "a doorway in %s" % area)
