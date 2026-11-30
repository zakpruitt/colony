extends ColonyTest
## Spec 122, Deepglow colours the game can ask for: one place, read from deepglow.txt.


func test_r2_a_colour_by_name() -> void:
	assert_eq(Deepglow.colour(&"knight"), Color("#ff7a2c"))
	assert_eq(Deepglow.colour(&"fill"), Color("#0b0a14"))
	assert_eq(Deepglow.colour(&"no_such_glow"), Color.MAGENTA)
	var named: int = 0
	for error: GutTrackedError in get_errors():
		if error.contains_text("no_such_glow"):
			named += 1
	assert_eq(named, 1, "one error names the unknown colour")
	assert_push_error("no_such_glow")


func test_r3_every_class_has_its_three_colours() -> void:
	var ids: Array[StringName] = Content.hero_class_ids()
	assert_gt(ids.size(), 0, "there are hero classes to check")
	for id: StringName in ids:
		var tone: DeepglowTone = Deepglow.of_class(id)
		_assert_tone(tone, String(id))
	assert_push_error_count(0)


func test_r4_every_area_has_its_light_ramp_and_flora() -> void:
	var ids: Array[StringName] = Content.area_ids()
	assert_gt(ids.size(), 0, "there are areas to check")
	for id: StringName in ids:
		_assert_tone(Deepglow.of_area(id), "%s light" % id)
		var steps: PackedColorArray = Deepglow.ramp(id)
		assert_eq(steps.size(), Deepglow.RAMP_STEPS, "%s ramp steps" % id)
		for index: int in steps.size():
			assert_ne(steps[index], Color.MAGENTA, "%s_%d" % [id, index])
			if index > 0:
				assert_true(
					steps[index].get_luminance() >= steps[index - 1].get_luminance(),
					"%s_%d is no darker than the step before" % [id, index]
				)
		var glows: PackedColorArray = Deepglow.flora(id)
		assert_eq(glows.size(), 2, "%s flora" % id)
		for glow: Color in glows:
			assert_ne(glow, Color.MAGENTA, "%s flora" % id)
	assert_push_error_count(0)


func test_r5_a_class_without_colours_is_loud() -> void:
	var tone: DeepglowTone = Deepglow.of_class(&"nobody")
	assert_eq(tone.colour, Color.MAGENTA)
	assert_eq(tone.hot, Color.MAGENTA)
	assert_eq(tone.dim, Color.MAGENTA)
	assert_push_error("nobody")


func test_r6_the_file_is_read_once() -> void:
	Deepglow.colour(&"knight")
	assert_eq(Deepglow.loads, 1)
	for index: int in 100:
		Deepglow.of_class(&"mage")
		Deepglow.ramp(&"claypits")
	assert_eq(Deepglow.loads, 1)


func _assert_tone(tone: DeepglowTone, label: String) -> void:
	assert_ne(tone.colour, Color.MAGENTA, label)
	assert_ne(tone.hot, Color.MAGENTA, "%s hot" % label)
	assert_ne(tone.dim, Color.MAGENTA, "%s dim" % label)
	assert_gt(tone.hot.get_luminance(), tone.colour.get_luminance(), "%s hot is lighter" % label)
	assert_lt(tone.dim.get_luminance(), tone.colour.get_luminance(), "%s dim is darker" % label)
