extends "res://tests/support/play_fixture.gd"
## Acceptance tests for specs/164-quest-props-in-deepglow/spec.md, one per requirement: the five
## quest props and their dressing redrawn as Deepglow sheets, shown in the light of their area.
## Most read the `.px` sources as text, so a colour is checked by its name.

const PROPS: String = "res://assets/sprites/props"
const MOCK: String = "res://specs/164-quest-props-in-deepglow/sheet"
## Each quest's sheet, by file name.
const FILES: Dictionary[StringName, String] = {
	&"locked_chest": "chest",
	&"stuck_door": "door",
	&"rune_stone": "stone",
	&"tripwire": "wire",
	&"hurt_wanderer": "wanderer",
}
const DRESSING_FILE: String = "quest_dressing"
const CHEST: StringName = &"locked_chest"
const DOOR: StringName = &"stuck_door"
const STONE: StringName = &"rune_stone"
const WANDERER: StringName = &"hurt_wanderer"
## The sheets drawn in Mossy Hollow's light; and the colours they may use.
const HOME: StringName = &"mossy_hollow"
const ALLOWED: Array[String] = [
	"fill",
	"mid",
	"mossy_hollow_light",
	"mossy_hollow_light_hot",
	"mossy_hollow_light_dim",
	"gold",
	"gold_hot",
	"gold_dim",
]
## The only pieces of dressing with gold on them.
const GOLDEN_PIECES: Array[String] = ["coins", "key"]

## Where [method _quest_room] found its quest: Vector2i(depth, chamber index).
var _found_at: Vector2i = Vector2i(0, -1)

# --- Helpers -------------------------------------------------------------------


## A `.px` source read as text: "palette" (String), "colours" (symbol to name), "parts" (each
## part's rows, by name) and "order" (the part names as written).
static func _read_px(path: String) -> Dictionary:
	var colours: Dictionary[String, String] = {}
	var parts: Dictionary[String, PackedStringArray] = {}
	var order: PackedStringArray = []
	var palette: String = ""
	var current: String = ""
	for raw: String in FileAccess.get_file_as_string(path).split("\n"):
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("["):
			current = line.substr(1, line.find("]") - 1)
			order.append(current)
			parts[current] = PackedStringArray()
		elif current != "":
			parts[current].append(line)
		elif line.begins_with("palette"):
			palette = line.get_slice("=", 1).strip_edges()
		elif line.begins_with("colour "):
			var sides: PackedStringArray = line.substr(7).split("=")
			colours[sides[0].strip_edges()] = sides[1].strip_edges()
	return {"palette": palette, "colours": colours, "parts": parts, "order": order}


## The opaque pixels of [param part] of [param px], each by its colour's name.
static func _named_pixels(px: Dictionary, part: String) -> Dictionary[Vector2i, String]:
	var found: Dictionary[Vector2i, String] = {}
	var colours: Dictionary[String, String] = px["colours"]
	var rows: PackedStringArray = (px["parts"] as Dictionary)[part]
	for y: int in rows.size():
		for x: int in rows[y].length():
			var symbol: String = rows[y][x]
			if symbol != ".":
				found[Vector2i(x, y)] = colours.get(symbol, "?")
	return found


## Whether [param small] lies somewhere in [param big] whole: every pixel of it opaque there too
## and, when [param by_colour], in the same colour (a black pixel of the mock-up may carry a gold
## seam in ours).
static func _holds_rows(
	big: Dictionary[Vector2i, String], small: Dictionary[Vector2i, String], by_colour: bool
) -> bool:
	for dy: int in range(-40, 41):
		for dx: int in range(-40, 41):
			var shift := Vector2i(dx, dy)
			var whole: bool = true
			for at: Vector2i in small:
				var ours: String = big.get(at + shift, "")
				var theirs: String = small[at]
				var same: bool = ours == theirs or (theirs == "fill" and ours.begins_with("gold"))
				if ours == "" or (by_colour and not same):
					whole = false
					break
			if whole:
				return true
	return false


static func _top_named_row(pixels: Dictionary[Vector2i, String]) -> int:
	var top: int = 1 << 20
	for at: Vector2i in pixels:
		top = mini(top, at.y)
	return top


static func _count_named(pixels: Dictionary[Vector2i, String], colour: String) -> int:
	var found: int = 0
	for at: Vector2i in pixels:
		found += 1 if pixels[at] == colour else 0
	return found


## The parts [param quest]'s sheet must hold: every look's waiting and done part, a stone's
## rune overlays, and a wanderer's steps and wave.
static func _wanted_parts(quest: StringName) -> Array[String]:
	var extra: Array[StringName] = [QuestLooks.WAITING[quest], QuestLooks.DONE[quest]]
	if quest == STONE:
		extra.append_array(QuestProps.RUNES)
	if quest == WANDERER:
		extra.append_array(QuestProps.STEPS)
		for state: StringName in QuestReveal.WAVE:
			if not extra.has(state):
				extra.append(state)
	var wanted: Array[String] = []
	for look: StringName in QuestLooks.LOOKS[quest]:
		for state: StringName in extra:
			wanted.append("%s_%s" % [look, state])
	return wanted


## A flat simulation whose party stands a step outside a room holding [param quest], its place
## left in [member _found_at].
func _quest_room(quest: StringName) -> Simulation:
	for seed_value: int in range(1, 1000):
		var sim := Simulation.new(seed_value)
		var e: Expedition = sim.expedition
		for room: LabyrinthChamber in sim.labyrinth.level(2).chambers:
			if e.chambers.quest_in(2, room.index) != quest:
				continue
			sim.set_auto_push(false)
			e.depth = 2
			e.target_depth = 2
			e.deepest_depth = 2
			e.x = room.rect.position.x - 0.1
			_found_at = Vector2i(2, room.index)
			return sim
	fail_test("no seed has a %s on stage 2" % quest)
	return null


## Shows the world's quest props again as if it stood in [param area].
func _props_in(area: StringName) -> QuestProps:
	_world.labyrinth_view.area = area
	_world.quest_props.clear()
	_world.quest_props.scan([_found_at.x])
	return _world.quest_props


## Checks [param material] swaps each of Mossy Hollow's light names to [param area]'s.
func _check_swap(material: Material, area: StringName, what: String) -> void:
	var swap: ShaderMaterial = material as ShaderMaterial
	assert_not_null(swap, "%s: a palette swap" % what)
	if swap == null:
		return
	var from: PackedColorArray = swap.get_shader_parameter(&"from_colors")
	var to: PackedColorArray = swap.get_shader_parameter(&"to_colors")
	var count: int = swap.get_shader_parameter(&"count")
	var pairs: Dictionary[String, String] = {}
	for i: int in count:
		pairs[from[i].to_html(false)] = to[i].to_html(false)
	var home: DeepglowTone = Deepglow.of_area(HOME)
	var there: DeepglowTone = Deepglow.of_area(area)
	assert_eq(count, 3, "%s: three swaps" % what)
	var homes: Array[Color] = [home.colour, home.hot, home.dim]
	var theirs: Array[Color] = [there.colour, there.hot, there.dim]
	for i: int in homes.size():
		var into: String = pairs.get(homes[i].to_html(false), "")
		assert_eq(into, theirs[i].to_html(false), "%s: %s" % [what, homes[i].to_html(false)])


# --- R1 ------------------------------------------------------------------------


func test_r1_deepglow_sheets_with_the_same_parts() -> void:
	var sheets: Dictionary[String, Array] = {}
	for quest: StringName in FILES:
		sheets[FILES[quest]] = _wanted_parts(quest)
	var pieces: Array[String] = []
	for quest: StringName in QuestLooks.DRESSING:
		for piece: StringName in QuestLooks.DRESSING[quest]:
			pieces.append(String(piece))
	sheets[DRESSING_FILE] = pieces
	for file: String in sheets:
		var px: Dictionary = _read_px("%s/%s.px" % [PROPS, file])
		var palette: String = px["palette"]
		assert_eq(palette, PixelSheet.DEEPGLOW, "%s: a Deepglow source" % file)
		var baked: PixelSheet = PixelSheet.load_sheet("%s/%s.png" % [PROPS, file])
		assert_eq(baked.palette, PixelSheet.DEEPGLOW, "%s: baked from it" % file)
		var order: PackedStringArray = px["order"]
		var wanted: Array = sheets[file].duplicate()
		var have: Array = Array(order)
		wanted.sort()
		have.sort()
		assert_eq(have, wanted, "%s: exactly the parts asked for" % file)
		for part: String in order:
			var pixels: Dictionary[Vector2i, String] = _named_pixels(px, part)
			var gold: int = 0
			var others: Dictionary[String, bool] = {}
			for at: Vector2i in pixels:
				var colour: String = pixels[at]
				if not ALLOWED.has(colour):
					others[colour] = true
				gold += 1 if colour.begins_with("gold") else 0
			assert_eq(others.keys(), [], "%s %s: only the allowed colours" % [file, part])
			var golden: bool = (
				file == FILES[CHEST] or file == FILES[WANDERER] or GOLDEN_PIECES.has(part)
			)
			if golden:
				assert_gt(gold, 0, "%s %s: carries gold" % [file, part])
			else:
				assert_eq(gold, 0, "%s %s: no gold" % [file, part])


# --- R2 ------------------------------------------------------------------------


func test_r2_the_approved_designs() -> void:
	# The chest: the mock-up's body and lid, shut over it.
	var chest: Dictionary = _read_px("%s/chest.px" % PROPS)
	var mock_chest: Dictionary = _read_px("%s/chest.px" % MOCK)
	var shut: Dictionary[Vector2i, String] = _named_pixels(mock_chest, "body")
	shut.merge(_named_pixels(mock_chest, "lid"), true)
	var locked: Dictionary[Vector2i, String] = _named_pixels(chest, "plain_locked")
	var opened: Dictionary[Vector2i, String] = _named_pixels(chest, "plain_open")
	assert_true(_holds_rows(locked, shut, true), "plain_locked is the mock-up's chest")
	assert_true(
		_holds_rows(opened, _named_pixels(mock_chest, "body"), true), "plain_open keeps its body"
	)
	assert_lt(_top_named_row(opened), _top_named_row(locked), "the open lid stands higher")
	assert_gt(
		_count_named(opened, "gold_hot"),
		_count_named(locked, "gold_hot"),
		"the seam brighter once open"
	)

	# The wanderer: the mock-up's figure and its lamp.
	var wanderer: Dictionary = _read_px("%s/wanderer.px" % PROPS)
	var mock_wanderer: Dictionary = _read_px("%s/wanderer.px" % MOCK)
	var hurt: Dictionary[Vector2i, String] = _named_pixels(wanderer, "hooded_hurt")
	assert_true(
		_holds_rows(hurt, _named_pixels(mock_wanderer, "body"), true), "hooded_hurt: its figure"
	)
	assert_true(
		_holds_rows(hurt, _named_pixels(mock_wanderer, "lamp"), true), "hooded_hurt: its lamp"
	)

	# The stone: the rune seal's look (a ring cut near its edge in the light's dim shade, over a
	# base narrower than it), its runes lit one more at a time.
	var stone: Dictionary = _read_px("%s/stone.px" % PROPS)
	var tall: Dictionary[Vector2i, String] = _named_pixels(stone, "tall_dim")
	assert_gt(_count_named(tall, "mossy_hollow_light_dim"), 20, "tall_dim: its ring")
	var widths: Dictionary[int, int] = {}
	for at: Vector2i in tall:
		widths[at.y] = widths.get(at.y, 0) + 1
	var bottom: int = widths.keys().max()
	var widest: int = widths.values().max()
	assert_lt(widths[bottom], widest, "tall_dim: on a short base")
	for look: StringName in QuestLooks.LOOKS[STONE]:
		var before: int = 0
		for rune: StringName in QuestProps.RUNES:
			var lit: Dictionary[Vector2i, String] = _named_pixels(stone, "%s_%s" % [look, rune])
			assert_gt(lit.size(), before, "%s_%s lights more than the last" % [look, rune])
			assert_eq(
				_count_named(lit, "mossy_hollow_light_hot"),
				lit.size(),
				"%s_%s: hot runes" % [look, rune]
			)
			before = lit.size()
		var all_lit: Dictionary[Vector2i, String] = _named_pixels(stone, "%s_lit" % look)
		assert_gte(
			_count_named(all_lit, "mossy_hollow_light_hot"), before, "%s_lit: every rune lit" % look
		)


# --- R4 ------------------------------------------------------------------------


func test_r4_in_the_areas_light() -> void:
	for quest: StringName in [CHEST, DOOR, STONE]:
		var sim: Simulation = _quest_room(quest)
		if sim == null:
			return
		_show(sim)
		_play_frame(false)
		for area: StringName in Content.area_ids():
			var props: QuestProps = _props_in(area)
			var prop: Sprite2D = props.at(_found_at.x, _found_at.y).sprite
			var what: String = "%s in %s" % [quest, area]
			assert_not_null(prop, "%s: shown" % what)
			if prop == null:
				continue
			var pieces: Array[Sprite2D] = props.at(_found_at.x, _found_at.y).dressing()
			assert_gt(pieces.size(), 0, "%s: its dressing" % what)
			if area == HOME:
				assert_null(prop.material, "%s: no swap" % what)
				for piece: Sprite2D in pieces:
					assert_null(piece.material, "%s: its dressing, no swap" % what)
			else:
				_check_swap(prop.material, area, what)
				for piece: Sprite2D in pieces:
					_check_swap(piece.material, area, "%s's %s" % [what, piece.name])
			if quest == STONE:
				var runes: Sprite2D = prop.get_node("Runes")
				assert_true(
					runes.use_parent_material or runes.material == prop.material,
					"%s: its runes in the same light" % what
				)
			# The glint: the chest's gold; a prop with none, the area's light hot shade.
			var tone: DeepglowTone = Deepglow.of_area(area)
			var glints: PropGlints = props.get_node("Glints") as PropGlints
			var glint: Color = glints.colour_of(_found_at)
			var wanted: Color = Deepglow.colour(&"gold_hot") if quest == CHEST else tone.hot
			assert_eq(glint, wanted, "%s: its glint" % what)

	# Two rooms still show a quest differently.
	for area: StringName in Content.area_ids():
		for quest: StringName in QuestLooks.LOOKS:
			var kinds: Dictionary[String, bool] = {}
			for chamber: int in 12:
				var looks: QuestLooks = QuestLooks.choose(
					area, 1 + chamber / 6, chamber % 6, quest, Vector2(400, 160), Vector2(160, 640)
				)
				kinds["%s %s" % [looks.look, looks.mirrored]] = true
			assert_gt(kinds.size(), 1, "%s in %s: rooms differ" % [quest, area])
