extends ColonyTest
## Acceptance tests for specs/145-soft-light/spec.md, one per requirement: a light's pool
## thins out into the dark along a smooth curve, drawn in dithered levels, with no rim.

const LIGHT_SHADER: String = "res://game/ambience/light.gdshaderinc"
const STEP: float = 1.0 / 60.0
const TILE: int = LabyrinthView.TILE
## A dim colour, so a pool never saturates and the sums stay readable.
const DIM := Color(0.3, 0.2, 0.1)


func _close(a: Color, b: Color, within: float = 0.002) -> bool:
	return absf(a.r - b.r) < within and absf(a.g - b.g) < within and absf(a.b - b.b) < within


## The channel by channel larger of two colours.
static func _larger(a: Color, b: Color) -> Color:
	return Color(maxf(a.r, b.r), maxf(a.g, b.g), maxf(a.b, b.b), 0.0)


## The 16 numbers of the DITHER array in shader [param source], in order.
static func _shader_dither(source: String) -> PackedInt32Array:
	var numbers: PackedInt32Array = []
	var start: int = source.find("DITHER[16] = {")
	if start < 0:
		return numbers
	var body: String = source.substr(start).get_slice("{", 1).get_slice("}", 0)
	for part: String in body.split(","):
		numbers.append(roundi(part.strip_edges().to_float()))
	return numbers


# --- R1 ------------------------------------------------------------------------


func test_r1_no_ring_and_no_rim() -> void:
	var radius: float = 60.0
	var last: float = AmbienceMood.falloff(0.0, radius)
	var biggest_step: float = 0.0
	for distance: int in range(1, 71):
		var value: float = AmbienceMood.falloff(distance, radius)
		assert_true(value <= last, "it never gets brighter further out (%d px)" % distance)
		biggest_step = maxf(biggest_step, last - value)
		last = value
	assert_lt(biggest_step, 0.05, "no two neighbouring pixels differ by a ring's step")
	assert_eq(AmbienceMood.falloff(0.0, radius), 1.0, "full at the centre")
	assert_almost_eq(AmbienceMood.falloff(radius / 2.0, radius), 0.5, 0.0001, "half way, half")
	assert_eq(AmbienceMood.falloff(radius, radius), 0.0, "nothing at the reach")
	for share: float in [0.1, 0.25, 0.6, 0.9]:
		var a: float = 1.0 - share
		assert_almost_eq(
			AmbienceMood.falloff(share * radius, radius),
			a * a * (3.0 - 2.0 * a),
			0.0001,
			"the curve at %.2f of the way out" % share
		)
	# A core is full to its edge, and the curve runs from there to the reach.
	assert_eq(AmbienceMood.falloff(20.0, 100.0, 20.0), 1.0, "full at the core's edge")
	assert_almost_eq(AmbienceMood.falloff(60.0, 100.0, 20.0), 0.5, 0.0001, "half way past it")
	assert_eq(AmbienceMood.falloff(5.0, 0.0), 0.0, "a light with no reach lights nothing")


# --- R2 ------------------------------------------------------------------------


func test_r2_sixteen_levels_dithered_on_the_world() -> void:
	assert_eq(AmbienceMood.LEVELS, 16, "sixteen levels")
	var levels: float = AmbienceMood.LEVELS
	var corners: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 2), Vector2i(-7, 13), Vector2i(1003, -45), Vector2i(-2, -2)
	]
	for strength: float in [0.0, 0.03, 0.2, 0.37, 0.5, 0.71, 0.94, 0.99, 1.0]:
		for corner: Vector2i in corners:
			var sum: float = 0.0
			var off_grid: int = 0
			var far: int = 0
			for y: int in 4:
				for x: int in 4:
					var pixel: Vector2i = corner + Vector2i(x, y)
					var level: float = AmbienceMood.dithered(strength, pixel)
					off_grid += int(absf(level * levels - roundf(level * levels)) > 0.0001)
					far += int(absf(level - strength) > 1.0 / levels + 0.0001)
					assert_eq(
						AmbienceMood.dithered(strength, pixel),
						level,
						"the same pixel, the same level"
					)
					sum += level
			var what: String = "%.2f at %s" % [strength, corner]
			assert_eq(off_grid, 0, "%s: only multiples of 1/16" % what)
			assert_eq(far, 0, "%s: each pixel one of the two nearest levels" % what)
			assert_almost_eq(sum / 16.0, strength, 1.0 / 32.0, "%s: the block's mean" % what)
	# A strength between two levels shows both: it is dithered, not rounded.
	var shown: Dictionary[float, bool] = {}
	for y: int in 4:
		for x: int in 4:
			shown[AmbienceMood.dithered(0.4, Vector2i(x, y))] = true
	assert_eq(shown.size(), 2, "a strength between levels shows its two nearest: %s" % [shown])


# --- R3 ------------------------------------------------------------------------


func test_r3_the_shader_says_the_same() -> void:
	var source: String = FileAccess.get_file_as_string(LIGHT_SHADER)
	assert_string_contains(source, "uniform float levels")
	assert_string_contains(source, "3.0 - 2.0 *")
	assert_false(source.contains("ceil("), "no rings left in the shader")
	assert_false(source.contains("steps"), "the shader's light takes levels, not steps")
	for word: String in ["dither(", "lamps("]:
		assert_string_contains(source, word)
	assert_eq(_shader_dither(source), AmbienceMood.DITHER, "the shader's dither is AmbienceMood's")
	var darkness := AmbienceDarkness.new()
	autofree(darkness)
	var dark: ShaderMaterial = darkness.material
	var glow_node: Node2D = darkness.get_node(^"LampGlow")
	var glow: ShaderMaterial = glow_node.material
	var veil_node: Node2D = darkness.get_node(^"Veil")
	var veil: ShaderMaterial = veil_node.material
	for material: ShaderMaterial in [dark, glow, veil]:
		var levels: float = material.get_shader_parameter(&"levels")
		assert_eq(
			levels,
			float(AmbienceMood.LEVELS),
			"%s takes AmbienceMood.LEVELS" % material.shader.resource_path
		)
	# light_at reads the curve undithered: ambient plus the curve times the colour.
	var at := Vector2(100.5, 200.5)
	var torch := AmbienceLight.new(&"torch", at, 60.0, 1.0, DIM)
	var lights: Array[AmbienceLight] = [torch]
	var none: Array[AmbienceLight] = []
	var ambient: Color = AmbienceMood.light_at(at, none)
	for out: float in [0.0, 30.0, 45.0, 60.0]:
		var point: Vector2 = at + Vector2(out, 0.0)
		var want: Color = ambient + DIM * AmbienceMood.falloff(out, 60.0)
		var got: Color = AmbienceMood.light_at(point, lights)
		assert_true(_close(got, want), "%.0f px out: %s, not %s" % [out, got, want])
	assert_true(_close(AmbienceMood.light_at(at, lights), ambient + DIM), "full at the centre")
	var half: Color = AmbienceMood.light_at(at + Vector2(30, 0), lights)
	assert_true(_close(half, ambient + DIM * 0.5), "half way, half the colour: %s" % half)
	assert_true(_close(AmbienceMood.light_at(at + Vector2(60, 0), lights), ambient), "the edge")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_strongest_wins_and_the_core_is_full() -> void:
	var a := AmbienceLight.new(&"torch", Vector2(0, 0), 60.0, 1.0, Color(0.6, 0.3, 0.0))
	var b := AmbienceLight.new(&"torch", Vector2(40, 0), 60.0, 1.0, Color(0.1, 0.5, 0.2))
	var both: Array[AmbienceLight] = [a, b]
	var only_a: Array[AmbienceLight] = [a]
	var only_b: Array[AmbienceLight] = [b]
	for x: int in range(-70, 110, 3):
		var point := Vector2(x, 5)
		var want: Color = _larger(
			AmbienceMood.lamps_at(point, only_a), AmbienceMood.lamps_at(point, only_b)
		)
		assert_eq(
			AmbienceMood.lamps_at(point, both), want, "the larger, channel by channel, %d" % x
		)
	var party := AmbienceLight.new(&"party", Vector2(0, 0), 100.0, 1.0, Color.WHITE)
	party.core = 30.0
	var carried: Array[AmbienceLight] = [party]
	for distance: float in [0.0, 15.0, 30.0]:
		var point := Vector2(distance, 0)
		assert_eq(
			AmbienceMood.lamps_at(point, carried), Color(1, 1, 1, 0), "full at %.0f" % distance
		)
		assert_eq(
			AmbienceMood.lamps_at(point, carried, AmbienceMood.EDGE_EXPOSURE),
			Color(0, 0, 0, 0),
			"none on a wall's face"
		)
		assert_eq(
			AmbienceMood.lamps_at(point, carried, AmbienceMood.EARTH_EXPOSURE),
			Color(0, 0, 0, 0),
			"none in the earth"
		)
	assert_lt(AmbienceMood.lamps_at(Vector2(40, 0), carried).r, 1.0, "less past its core")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_floor_takes_half() -> void:
	assert_eq(AmbienceMood.EDGE_EXPOSURE, 0.5, "a tile touching open space takes half")
	var view := LabyrinthView.new()
	view.labyrinth = Labyrinth.new(4)
	add_child_autofree(view)
	var ambience := Ambience.new()
	add_child_autofree(ambience)
	ambience.setup(view)
	view.set_focus(Vector2(60.5, view.labyrinth.level(2).floor_y + 1))
	ambience.party_light_position = Vector2(-1000, -1000)
	ambience.advance(STEP)
	var none: Array[AmbienceLight] = []
	var checked: int = 0
	for torch: AmbienceProp in ambience.level(2).torches:
		var column: int = floori(torch.light.position.x / TILE)
		var row: int = floori(torch.light.position.y / TILE)
		while ambience._exposure_at(Vector2((column + 0.5) * TILE, (row + 0.5) * TILE)) >= 1.0:
			row += 1
		var crust := Vector2((column + 0.5) * TILE, (row + 0.5) * TILE)
		var lamps: Color = AmbienceMood.lamps_at(crust, ambience.lights())
		if lamps.r + lamps.g + lamps.b <= 0.0:
			continue
		checked += 1
		var what: String = "the floor under torch at %s" % torch.light.position
		# The exposure map keeps 8 bits a tile.
		assert_almost_eq(ambience._exposure_at(crust), 0.5, 0.005, "%s: its crust" % what)
		var ambient: Color = AmbienceMood.light_at(crust, none)
		var sum: Color = ambient + lamps * 0.5
		var want := Color(minf(sum.r, 1.0), minf(sum.g, 1.0), minf(sum.b, 1.0))
		var got: Color = ambience.light_at(crust)
		assert_true(_close(got, want, 0.005), "%s: %s, not %s" % [what, got, want])
		var deep := Vector2(crust.x, crust.y + 2 * TILE)
		assert_eq(ambience._exposure_at(deep), AmbienceMood.EARTH_EXPOSURE, "%s: deeper" % what)
		assert_eq(ambience.light_at(deep), AmbienceMood.light_at(deep, none), "%s: dark" % what)
	assert_gt(checked, 0, "some torch lights its floor")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_veil_is_as_it_was() -> void:
	var shown: Dictionary[float, bool] = {}
	for i: int in 101:
		shown[snappedf(AmbienceMood.unveiled(i / 100.0, 0.0), 0.0001)] = true
	assert_eq(shown.size(), AmbienceMood.STEPS + 1, "three steps out of the black: %s" % [shown])
	assert_eq(AmbienceMood.STEPS, 3, "three steps")
	assert_eq(AmbienceMood.unveiled(0.0, 1.0), 1.0, "the party's own light is not covered")
	assert_eq(AmbienceMood.unveiled(1.0, 0.0), 1.0, "what is seen shows")
	assert_eq(AmbienceMood.unveiled(0.0, 0.0), 0.0, "what is not is black")
