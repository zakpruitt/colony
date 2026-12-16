extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 233: a hat is a small sheet pinned to the crown of a hero's head, moving with it, lit in
## the wearer's own colours, worn by any class, shown wherever the figure is and listed on the
## Looks page.

const KNIGHT: StringName = &"knight"
const VERDIGRIS: StringName = &"knight_verdigris"
const WIDE_BRIM: StringName = &"wide_brim"
const LITTLE_CROWN: StringName = &"crown"
## The four hats: id, name.
const HATS: Array[Array] = [
	[&"wide_brim", "Wide Brim"],
	[&"crown", "Little Crown"],
	[&"horned_helm", "Horned Helm"],
	[&"mushroom_cap", "Mushroom Cap"],
]
const HAT_PRICE: int = 360_000
## The most a hat may be.
const HAT_MOST: Vector2i = Vector2i(16, 12)
## The brightest channel, as a byte, at or under which a pixel is dark: not lit.
const DARK_BYTE: int = 127
## The four of a new game, and a hat for each.
## The rows over a sheet's canvas a test's figure is drawn with: more than a hat may rise.
const OVER: int = 16
## The spec 130 tests, whose search for where a picture was cut from a figure this one shares.
const DEEPGLOW_130: GDScript = preload(
	"res://tests/acceptance/test_130_the_eight_heroes_in_deepglow.gd"
)
## The spec 134 tests, whose pictures' MD5s are the ones every class had before hats.
const BLINKS_134: GDScript = preload("res://tests/acceptance/test_134_blinks_and_the_drone.gd")
const FOUR: Dictionary[StringName, StringName] = {
	&"knight": &"wide_brim",
	&"mage": &"crown",
	&"rogue": &"horned_helm",
	&"cleric": &"mushroom_cap",
}

## The reaches measured, and those still to be counted, as the test found them.
var _reaches_kept: Dictionary[String, float] = {}
var _uncounted_kept: Dictionary[String, bool] = {}


func before_each() -> void:
	super()
	_reaches_kept = SpriteBounds._reaches.duplicate()
	_uncounted_kept = SpriteBounds._uncounted.duplicate()


func after_each() -> void:
	SpriteBounds.drop_unfinished()
	SpriteBounds._reaches.assign(_reaches_kept)
	SpriteBounds._uncounted.assign(_uncounted_kept)
	super()


# --- Helpers -------------------------------------------------------------------


## Every class's sheet path.
static func _hero_sheet(class_id: StringName) -> String:
	return "%s/%s.png" % [CharacterSprite.HEROES_DIR, class_id]


## The pixels of [param texture] (an atlas region or a whole picture), readable.
static func _readable(texture: Texture2D) -> Image:
	var atlas: AtlasTexture = texture as AtlasTexture
	var image: Image = SpriteBounds.image_of(atlas.atlas if atlas != null else texture)
	image = image.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	if atlas != null:
		image = image.get_region(Rect2i(atlas.region))
	return image


## The colours of [param texture]'s lit pixels (any channel over a dark byte), as html.
static func _lit_in(texture: Texture2D) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var image: Image = _readable(texture)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a > 0.5 and maxi(maxi(pixel.r8, pixel.g8), pixel.b8) > DARK_BYTE:
				found[pixel.to_html(false)] = true
	return found


## Asserts every lit pixel of [param texture] is one of [param tone]'s three, its colour among
## them, and none the stand-in's.
func _assert_lit_in(texture: Texture2D, tone: DeepglowTone, what: String) -> void:
	assert_not_null(texture, "%s: a picture" % what)
	if texture == null:
		return
	var lit: Dictionary[String, bool] = _lit_in(texture)
	var allowed: Array[String] = [
		tone.colour.to_html(false), tone.hot.to_html(false), tone.dim.to_html(false)
	]
	assert_true(lit.has(allowed[0]), "%s: lit in the wearer's colour (%s)" % [what, lit.keys()])
	for colour: String in lit:
		assert_true(colour in allowed, "%s: %s is one of the wearer's three" % [what, colour])
	var stood_in: DeepglowTone = Deepglow.of_colourway(HeroHat.STAND_IN)
	for colour: Color in [stood_in.colour, stood_in.hot, stood_in.dim]:
		assert_false(lit.has(colour.to_html(false)), "%s: no stand-in left" % what)


## Every node under [param node], itself first.
static func _nodes_under(node: Node) -> Array[Node]:
	var found: Array[Node] = [node]
	found.append_array(node.find_children("*", "", true, false))
	return found


## Where [param sprite]'s head draws its crown pixel's corner, and where its hat draws its pivot
## pixel's corner, in the sprite's parent's pixels.
static func _crown_and_hat(sprite: CharacterSprite) -> Array[Vector2]:
	var head: Sprite2D = sprite.get_node("Mirror/Rig/head") as Sprite2D
	var crown := Vector2(HeroHat.crown_of(_hero_sheet(KNIGHT)))
	var hat: Sprite2D = sprite.look.crowned.node
	var hat_sheet: PixelSheet = HeroHat.sheet_of(sprite.look.hat)
	var mirror: Node2D = sprite.get_node("Mirror") as Node2D
	var to_parent: Transform2D = sprite.transform * mirror.transform
	to_parent = to_parent * (sprite.get_node("Mirror/Rig") as Node2D).transform * head.transform
	var crown_at: Vector2 = to_parent * (head.offset + crown)
	var hat_at: Vector2 = to_parent * hat.transform * (hat.offset + Vector2(hat_sheet.pivot))
	return [crown_at, hat_at]


## The hat of the four with the most rows of pixels.
static func _tallest_hat() -> StringName:
	var tallest: StringName = &""
	var rows: int = 0
	for hat: StringName in HeroHat.ids():
		var sheet: PixelSheet = HeroHat.sheet_of(hat)
		var opaque: Rect2i = SpriteBounds.opaque(sheet.part(StringName(sheet.part_names[0])))
		if opaque.size.y > rows:
			rows = opaque.size.y
			tallest = hat
	return tallest


## The lowest row of [param sheet]'s eyes on its head part: those its .json lists, or, with none
## listed (the Tinker's goggles), the lowest row of the head's pixels in its class's colours.
static func _eye_rows(sheet: PixelSheet) -> Vector2i:
	var eyes: Array[Vector2i] = sheet.eyes(HeroHat.HEAD)
	var high: int = -1
	var low: int = 99
	for eye: Vector2i in eyes:
		high = maxi(high, eye.y)
		low = mini(low, eye.y)
	if high >= 0:
		return Vector2i(low, high)
	var image: Image = _readable(sheet.part(HeroHat.HEAD))
	var dark: Array[String] = []
	for colour_name: StringName in HeroPortrait.DARK_COLOURS:
		dark.append(Deepglow.colour(colour_name).to_html(false))
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a > 0.5 and not pixel.to_html(false) in dark:
				high = maxi(high, y)
				low = mini(low, y)
	return Vector2i(low, high)


## The columns of [param sheet]'s listed eyes on its head part; the head's opaque columns with
## none listed.
static func _eye_columns(sheet: PixelSheet) -> Vector2i:
	var eyes: Array[Vector2i] = sheet.eyes(HeroHat.HEAD)
	if eyes.is_empty():
		var opaque: Rect2i = SpriteBounds.opaque(sheet.part(HeroHat.HEAD))
		return Vector2i(opaque.get_center().x, opaque.get_center().x)
	var span := Vector2i(99, -1)
	for eye: Vector2i in eyes:
		span = Vector2i(mini(span.x, eye.x), maxi(span.y, eye.x))
	return span


## Class [param class_id]'s figure at rest in its own colours with its edge rim, [constant OVER]
## rows down a canvas that tall over the sheet's, and hat [param hat] (&"" for none) on its crown.
static func _figure_in_hat(class_id: StringName, hat: StringName) -> Image:
	var sheet: PixelSheet = PixelSheet.load_sheet(_hero_sheet(class_id))
	var tone: DeepglowTone = HeroLooks.class_tone(class_id)
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.parts(
		sheet, tone.colour, Color.BLACK
	)
	var source: Image = _readable((rimmed[StringName(sheet.part_names[0])] as AtlasTexture).atlas)
	var figure: Image = Image.create_empty(
		sheet.size.x, sheet.size.y + OVER, false, Image.FORMAT_RGBA8
	)
	for part: String in sheet.part_names:
		var region := Rect2i(sheet.part(StringName(part)).region)
		figure.blend_rect(source, region, Vector2i(0, OVER))
	if hat.is_empty():
		return figure
	var hat_sheet: PixelSheet = HeroHat.sheet_of(hat)
	var drawn: Texture2D = HeroHat.picture(hat, tone, tone.colour, Color.BLACK)
	var image: Image = _readable(drawn)
	var crown: Vector2i = HeroHat.crown_of(_hero_sheet(class_id))
	figure.blend_rect(
		image, Rect2i(Vector2i.ZERO, image.get_size()), crown - hat_sheet.pivot + Vector2i(0, OVER)
	)
	return figure


## Asserts class [param class_id]'s picture in hat [param hat] is its figure in the hat, cut to
## hold the hat's top row and the head down to two rows under its eyes, the eyes winning.
func _assert_cut_holds(class_id: StringName, hat: StringName) -> void:
	var sheet: PixelSheet = PixelSheet.load_sheet(_hero_sheet(class_id))
	var picture: Texture2D = HeroPortrait.of(class_id, StringName(HeroPortrait.HAT_MARK + hat))
	assert_not_null(picture, "%s: a picture in the hat" % class_id)
	if picture == null:
		return
	var figure: Image = _figure_in_hat(class_id, hat)
	var at: Vector2i = DEEPGLOW_130.call(&"_cut_from", figure, _readable(picture))
	assert_ne(at, -Vector2i.ONE, "%s: cut from its figure in the hat" % class_id)
	if at == -Vector2i.ONE:
		return
	var cut := Rect2i(at - Vector2i(0, OVER), Vector2i(HeroPortrait.SIZE, HeroPortrait.SIZE))
	var hat_sheet: PixelSheet = HeroHat.sheet_of(hat)
	var hat_box: Rect2i = SpriteBounds.opaque(hat_sheet.part(StringName(hat_sheet.part_names[0])))
	var crown: Vector2i = HeroHat.crown_of(_hero_sheet(class_id))
	var hat_top: int = crown.y - hat_sheet.pivot.y + hat_box.position.y
	var eyes: Vector2i = _eye_rows(sheet)
	var lowest: int = eyes.y + 2
	var columns: Vector2i = _eye_columns(sheet)
	assert_true(
		cut.position.x <= columns.x and columns.y < cut.end.x, "%s: the eyes' columns" % class_id
	)
	assert_true(cut.position.y <= eyes.x, "%s: the eyes' top row in it" % class_id)
	if lowest - hat_top < HeroPortrait.SIZE:
		assert_true(cut.position.y <= hat_top, "%s: the hat's top row in it %s" % [class_id, cut])
		assert_true(lowest < cut.end.y, "%s: two rows under the eyes in it %s" % [class_id, cut])
	else:
		assert_eq(cut.end.y - 1, lowest, "%s: too tall for both, the eyes win" % class_id)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_crown_on_every_head() -> void:
	var classes: Array[StringName] = Content.hero_class_ids()
	assert_eq(classes.size(), 8, "eight classes")
	for class_id: StringName in classes:
		var path: String = _hero_sheet(class_id)
		var crown: Vector2i = HeroHat.crown_of(path)
		assert_ne(crown, -Vector2i.ONE, "%s's sheet names its crown" % class_id)
		var sheet: PixelSheet = PixelSheet.load_sheet(path)
		var head: Image = _readable(sheet.part(HeroHat.HEAD))
		var column: int = 0
		for y: int in head.get_height():
			column += int(head.get_pixel(crown.x, y).a > 0.5)
		assert_gt(column, 0, "%s: over a column of its head part's pixels" % class_id)
		var described: Variant = JSON.parse_string(
			FileAccess.get_file_as_string(path.get_basename() + ".json")
		)
		var baked: Array = (described as Dictionary).get("crown", [])
		assert_eq(baked, [float(crown.x), float(crown.y)], "%s: the crown baked" % class_id)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_hat_is_a_sheet() -> void:
	var stood_in: DeepglowTone = Deepglow.of_colourway(HeroHat.STAND_IN)
	var allowed: Array[String] = [
		Deepglow.colour(&"fill").to_html(false),
		Deepglow.colour(&"mid").to_html(false),
		stood_in.colour.to_html(false),
		stood_in.hot.to_html(false),
		stood_in.dim.to_html(false),
	]
	var hats: int = 0
	for id: StringName in Content.cosmetic_ids():
		var def: CosmeticDef = Content.cosmetic(id)
		if def.kind != CosmeticDef.Kind.HAT:
			assert_eq(def.sheet(), "", "%s: no hat, no hat's sheet" % id)
			continue
		hats += 1
		assert_eq(def.sheet(), "%s/%s.png" % [CosmeticDef.HATS_DIR, id], "named by its id")
		assert_eq(def.hero_class, &"", "%s fits any class" % id)
		for class_id: StringName in Content.hero_class_ids():
			assert_true(def.fits(class_id), "%s fits the %s" % [id, class_id])
		assert_eq(def.validate(), PackedStringArray(), "%s is sound" % id)
		var sheet: PixelSheet = HeroHat.sheet_of(id)
		assert_not_null(sheet, "%s's sheet loads" % id)
		if sheet == null:
			continue
		assert_eq(sheet.part_names.size(), 1, "%s: one part" % id)
		assert_true(sheet.size.x <= HAT_MOST.x and sheet.size.y <= HAT_MOST.y, "%s: small" % id)
		assert_eq(sheet.pivot, Vector2i(sheet.size.x / 2, sheet.size.y - 1), "middle of base")
		var image: Image = _readable(sheet.part(StringName(sheet.part_names[0])))
		for y: int in image.get_height():
			for x: int in image.get_width():
				var pixel: Color = image.get_pixel(x, y)
				if pixel.a > 0.5:
					assert_true(pixel.to_html(false) in allowed, "%s (%d,%d)'s colour" % [id, x, y])
	assert_eq(hats, HATS.size(), "the hats")
	var missing: CosmeticDef = Content.cosmetic(WIDE_BRIM).duplicate(true)
	missing.id = &"tall_hat"
	assert_eq(
		missing.validate(),
		PackedStringArray(
			["sheet: no hat sheet at %s/tall_hat.png; draw and bake it" % [CosmeticDef.HATS_DIR]]
		),
		"refused: a hat with no sheet"
	)
	var classed: CosmeticDef = Content.cosmetic(WIDE_BRIM).duplicate(true)
	classed.hero_class = KNIGHT
	assert_eq(
		classed.validate(),
		PackedStringArray(["hero_class: a hat fits any class, not only knight"]),
		"refused: a hat for one class"
	)


# --- R3 ------------------------------------------------------------------------


func test_r3_four_hats() -> void:
	var ids: Array[StringName] = Content.cosmetic_ids()
	var hats: Array[StringName] = []
	var last_colourway: int = -1
	for i: int in ids.size():
		var kind: CosmeticDef.Kind = Content.cosmetic(ids[i]).kind
		if kind == CosmeticDef.Kind.HAT:
			hats.append(ids[i])
		elif kind == CosmeticDef.Kind.COLOURWAY:
			last_colourway = i
	var expected: Array[StringName] = []
	for row: Array in HATS:
		expected.append(row[0] as StringName)
	assert_eq(hats, expected, "the four hats, in order")
	assert_gt(ids.find(hats[0]), last_colourway, "after the colourways")
	for row: Array in HATS:
		var def: CosmeticDef = Content.cosmetic(row[0] as StringName)
		assert_eq(def.display_name, row[1] as String, "%s's name" % row[0])
		assert_eq(def.price, HAT_PRICE, "%s's price" % row[0])
		assert_eq(def.ability, &"", "%s dresses no ability" % row[0])
		assert_false(def.description.is_empty() or def.description.contains("\n"), "one line")


# --- R4 ------------------------------------------------------------------------


func test_r4_worn_on_the_head() -> void:
	# The hat's reach is asked for below as not yet measured: whatever ran before in this process
	# may have measured it, so the reaches are cleared ([method after_each] gives them back).
	SpriteBounds._reaches.clear()
	SpriteBounds.drop_unfinished()
	var main: Main = _main()
	_frame(main)
	var knight: Hero = _hero(main, KNIGHT)
	var sprite: CharacterSprite = main.world.character(knight.id)
	var head: Sprite2D = sprite.get_node("Mirror/Rig/head") as Sprite2D
	var nodes_before: Array[Node] = _nodes_under(sprite)
	var bare_box: Rect2i = SpriteBounds.box_of(sprite)
	assert_null(sprite.look.crowned.node, "no hat at first")

	MainFixture.wear_colourway(main.simulation, KNIGHT, WIDE_BRIM)
	_frame(main)
	assert_same(main.world.character(knight.id), sprite, "the same sprite")
	assert_eq(sprite.look.hat, WIDE_BRIM, "the world's knight wears it")
	var hat: Sprite2D = sprite.look.crowned.node
	assert_not_null(hat, "a hat's node")
	if hat == null:
		return
	assert_same(hat.get_parent(), head, "under the head part")
	var nodes_worn: Array[Node] = _nodes_under(sprite)
	assert_eq(nodes_worn.size(), nodes_before.size() + 1, "one node made: the hat's")
	for node: Node in nodes_before:
		assert_true(node in nodes_worn, "%s kept" % node.name)
	assert_true(hat.use_parent_material, "drawn in the figure's material: its flash and glow")
	assert_eq(hat.visibility_layer, head.visibility_layer, "in the glow's picture as the head is")
	_assert_lit_in(hat.texture, HeroLooks.class_tone(KNIGHT), "in the knight's own colours")

	# On the crown at rest, breathing, mid-swing and flinching, facing either way.
	sprite.set_process(false)
	sprite.play_idle()
	sprite.advance(CharacterSprite.WALK_BLEND)
	for facing: int in [1, -1]:
		sprite.set_facing(facing)
		sprite.advance(0.0)
		var placed: Array[Vector2] = _crown_and_hat(sprite)
		assert_almost_eq(placed[1], placed[0], Vector2.ONE * 0.01, "at rest, facing %d" % facing)
		var nudged: bool = false
		for i: int in 120:
			sprite.advance(1.0 / 60.0)
			nudged = nudged or head.offset != -Vector2(Vector2i(15, 14))
			placed = _crown_and_hat(sprite)
			assert_almost_eq(placed[1], placed[0], Vector2.ONE * 0.01, "breathing")
		assert_true(nudged, "setup: the head bobbed with its breath")
		sprite.play_attack(0.3, false)
		sprite.advance(0.25)
		assert_ne(head.rotation, 0.0, "setup: the head turns in a wind-up")
		placed = _crown_and_hat(sprite)
		assert_almost_eq(placed[1], placed[0], Vector2.ONE * 0.01, "wound up, facing %d" % facing)
		sprite.advance(0.5)
		sprite.play_hit()
		sprite.advance(0.05)
		placed = _crown_and_hat(sprite)
		assert_almost_eq(placed[1], placed[0], Vector2.ONE * 0.01, "flinching, facing %d" % facing)
		sprite.advance(1.0)

	# The box over the head clears it: marks and words over a head stand over the hat.
	var worn_box: Rect2i = SpriteBounds.box_of(sprite)
	assert_lt(worn_box.position.y, bare_box.position.y, "the hat rises over the head")
	assert_eq(worn_box.position.y, sprite.look.crowned.box.position.y, "to the hat's top")
	var hat_image: Image = _readable(hat.texture)
	var hat_sheet: PixelSheet = HeroHat.sheet_of(WIDE_BRIM)
	var crown: Vector2i = HeroHat.crown_of(_hero_sheet(KNIGHT))
	var top: int = hat_image.get_used_rect().position.y
	assert_eq(sprite.look.crowned.box.position.y, crown.y - hat_sheet.pivot.y + top - 31, "its top")
	var reach_key: String = SpriteBounds.reach_due(sprite)
	assert_true(reach_key.contains(String(WIDE_BRIM)), "its reach is kept with the hat")
	assert_gt(SpriteBounds.reach(sprite), 0.0, "and measured")
	var measure := SpriteBounds.ReachMeasure.new(reach_key)
	var measured_hat: Sprite2D = measure._posed.look.crowned.node
	assert_not_null(measured_hat, "the copy measured wears the hat")
	assert_true(measure._parts.has(measured_hat), "and its hat's pixels are measured")
	var bare_measure := SpriteBounds.ReachMeasure.new(SpriteBounds._sheet_path(sprite))
	assert_null(bare_measure._posed.look.crowned.node, "a bare sheet's copy wears none")

	# In a colourway: the hat is dyed with the figure.
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	assert_same(sprite.look.crowned.node, hat, "the same hat's node")
	_assert_lit_in(hat.texture, Deepglow.of_colourway(VERDIGRIS), "in Verdigris")
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS, false)
	_frame(main)
	_assert_lit_in(hat.texture, HeroLooks.class_tone(KNIGHT), "the knight's own again")

	# Another hat: the same node, another picture.
	MainFixture.wear_colourway(main.simulation, KNIGHT, LITTLE_CROWN)
	_frame(main)
	assert_same(sprite.look.crowned.node, hat, "swapped, not rebuilt")
	assert_eq(sprite.look.hat, LITTLE_CROWN, "the little crown")
	assert_eq(_nodes_under(sprite).size(), nodes_before.size() + 1, "still one node more")

	# A fallen hero keeps its hat, and rises with it.
	sprite.play_death()
	sprite.advance(CharacterSprite.DEATH_TIME / 2.0)
	assert_ne(head.rotation, 0.0, "setup: the head falls with it")
	var placed_falling: Array[Vector2] = _crown_and_hat(sprite)
	assert_almost_eq(placed_falling[1], placed_falling[0], Vector2.ONE * 0.01, "falling")
	sprite.advance(CharacterSprite.DEATH_TIME)
	assert_true(sprite.is_dead(), "setup: fallen")
	assert_same(sprite.look.crowned.node, hat, "fallen, it keeps its hat")
	assert_same(hat.get_parent(), head, "on its head")
	sprite.revive()
	sprite.advance(0.0)
	assert_same(sprite.look.crowned.node, hat, "risen, still on")
	assert_almost_eq(_crown_and_hat(sprite)[1], _crown_and_hat(sprite)[0], Vector2.ONE * 0.01)

	# Taken off at once: no node left but those it had.
	MainFixture.wear_colourway(main.simulation, KNIGHT, LITTLE_CROWN, false)
	_frame(main)
	assert_null(sprite.look.crowned.node, "taken off")
	assert_false(is_instance_valid(hat), "its node freed")
	assert_eq(_nodes_under(sprite), nodes_before, "the nodes it had, and only those")
	assert_eq(SpriteBounds.box_of(sprite), bare_box, "the box as it was")


# --- R5 ------------------------------------------------------------------------


func test_r5_one_hat_a_hero_with_a_colourway() -> void:
	var sim := Simulation.new(Main.SIMULATION_SEED)
	sim.party.gold = 2 * HAT_PRICE + Content.cosmetic(VERDIGRIS).price
	for id: StringName in [WIDE_BRIM, LITTLE_CROWN, VERDIGRIS]:
		sim.wardrobe.buy(id)
	sim.step()
	assert_eq(sim.party.gold, 0, "setup: all three bought")
	var looks := HeroLooks.new(sim.wardrobe)
	var heard: Array[StringName] = []
	looks.changed.connect(func(class_id: StringName) -> void: heard.append(class_id))
	var hear: Callable = func() -> void:
		sim.step()
		for event: SimEvent in sim.drain_events():
			looks.hear(event)
	sim.wardrobe.wear(KNIGHT, WIDE_BRIM)
	sim.wardrobe.wear(KNIGHT, VERDIGRIS)
	hear.call()
	assert_eq(sim.wardrobe.worn(KNIGHT, CosmeticDef.Kind.HAT), WIDE_BRIM, "a hat")
	assert_eq(sim.wardrobe.worn(KNIGHT, CosmeticDef.Kind.COLOURWAY), VERDIGRIS, "and a colourway")
	assert_eq(looks.hat_of(KNIGHT), WIDE_BRIM, "the looks have the hat")
	assert_eq(looks.colourway_of(KNIGHT), VERDIGRIS, "and the colourway")
	assert_eq(heard, [KNIGHT, KNIGHT] as Array[StringName], "told of each")
	sim.wardrobe.wear(KNIGHT, LITTLE_CROWN)
	sim.wardrobe.wear(&"mage", LITTLE_CROWN)
	sim.wardrobe.wear(&"rogue", WIDE_BRIM)
	hear.call()
	assert_eq(sim.wardrobe.worn(KNIGHT, CosmeticDef.Kind.HAT), LITTLE_CROWN, "one hat: the last")
	assert_eq(looks.hat_of(KNIGHT), LITTLE_CROWN, "in the looks too")
	assert_eq(sim.wardrobe.worn_by(KNIGHT).size(), 2, "a hat and a colourway, no more")
	assert_eq(looks.hat_of(&"mage"), LITTLE_CROWN, "the mage wears the same crown at once")
	assert_eq(looks.hat_of(&"rogue"), WIDE_BRIM, "the rogue the brim the knight took off")
	assert_eq(looks.colourway_of(KNIGHT), VERDIGRIS, "the colourway stays on")
	sim.wardrobe.take_off(KNIGHT, LITTLE_CROWN)
	hear.call()
	assert_eq(looks.hat_of(KNIGHT), &"", "taken off")
	assert_eq(looks.hat_of(&"mage"), LITTLE_CROWN, "the mage's still on")
	assert_eq(HeroLooks.new(sim.wardrobe).hat_of(&"mage"), LITTLE_CROWN, "read from the wardrobe")


# --- R6 ------------------------------------------------------------------------


func test_r6_everywhere_the_figure_is() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, KNIGHT)
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.LOOKS)
	main.hud.advance(STEP)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a Looks page")
	if page == null or page.figure == null:
		fail_test("no figure")
		return
	assert_null(page.figure.look.crowned.node, "bare at first")
	page.try_on(WIDE_BRIM)
	assert_eq(page.figure.look.hat, WIDE_BRIM, "pointing tries a hat on the large figure")
	assert_not_null(page.figure.look.crowned.node, "on its head")
	assert_eq(main.world.character(knight.id).look.hat, &"", "the world's knight as it was")
	page.try_on(&"")
	assert_eq(page.figure.look.hat, &"", "off again")
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	main.hud.advance(STEP)
	page.try_on(WIDE_BRIM)
	assert_eq(page.figure.look.colourway, VERDIGRIS, "with the colourway worn")
	_assert_lit_in(page.figure.look.crowned.node.texture, Deepglow.of_colourway(VERDIGRIS), "dyed")
	MainFixture.wear_colourway(main.simulation, KNIGHT, LITTLE_CROWN)
	_frame(main)
	main.hud.advance(STEP)
	page.try_on(&"knight_frostforged")
	assert_eq(page.figure.look.hat, LITTLE_CROWN, "a colourway tried under the hat worn")
	assert_eq(page.figure.look.colourway, &"knight_frostforged", "the colourway tried")
	page.try_on(&"")
	assert_eq(page.figure.look.hat, LITTLE_CROWN, "the hat worn shows")

	# The portraits: the hero's frame, window and tally cut with the hat on.
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS, false)
	_frame(main)
	shown.advance(0.0)
	var row: int = main.simulation.party.heroes.find(knight)
	var frame: HeroFrameView = main.hud.frames[row]
	main.hud.advance(STEP)
	var worn: StringName = HeroPortrait.worn_by(knight, main.world.looks)
	var hatted: Texture2D = HeroPortrait.of(KNIGHT, worn)
	var bare: Texture2D = HeroPortrait.of(KNIGHT)
	assert_same(frame.icon.texture, hatted, "the frame's picture wears the hat")
	assert_same(shown.portrait.texture, hatted, "the window's")
	assert_same(main.hud.tally.portraits[row].texture, hatted, "the tally's")
	var card: RosterCard = null
	for made: RosterCard in main.hud.shop.heroes.field_cards:
		card = made if made.hero_id == knight.id else card
	assert_not_null(card, "the Camp's card for the knight")
	if card != null:
		assert_same(card.picture.texture_normal, hatted, "the Camp card's")

	# Every class in the tallest hat holds the hat's top row and its eyes, the eyes winning; a
	# class in none is cut as it was before hats.
	var tallest: StringName = _tallest_hat()
	assert_eq(tallest, &"horned_helm", "setup: the tallest hat")
	var before: Dictionary = BLINKS_134.BEFORE
	for class_id: StringName in Content.hero_class_ids():
		_assert_cut_holds(class_id, tallest)
		var bare_sum: String = (
			HeroPortrait.of(class_id).get_image().get_data().hex_encode().md5_text()
		)
		var old: Array = before[class_id]
		var old_sum: String = old[2]
		assert_eq(bare_sum, old_sum, "%s: with no hat, its picture as before hats" % class_id)
	MainFixture.wear_colourway(main.simulation, KNIGHT, LITTLE_CROWN, false)
	_frame(main)
	shown.advance(0.0)
	main.hud.advance(STEP)
	assert_same(frame.icon.texture, bare, "taken off: the bare picture")
	assert_same(shown.portrait.texture, bare, "in the window too")
	if card != null:
		assert_same(card.picture.texture_normal, bare, "and on the Camp card")


# --- R7 ------------------------------------------------------------------------


func test_r7_the_looks_page_lists_them() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, KNIGHT)
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.LOOKS)
	main.hud.advance(STEP)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a Looks page")
	if page == null:
		return
	var headings: Array[String] = []
	for heading: Label in page.headings:
		if heading.is_visible_in_tree():
			headings.append(heading.text)
	# Spec 234 lists the effects after the hats, and spec 235 the ability skins after those.
	var after: Array[String] = ["Skins", "Colourways", "Hats", "Effects", "Abilities"]
	assert_eq(headings, after, "a Hats heading after")
	var ids: Array[StringName] = []
	for row: HeroLooksPage.Row in page.rows:
		ids.append(row.id)
	var hats: Array[StringName] = []
	for hat: Array in HATS:
		hats.append(hat[0] as StringName)
	assert_eq(ids.slice(3, 7), hats, "the four hats' rows, next")
	assert_eq(ids.size(), 10, "after a skin and two colourways, before two effects and a skin")
	var hats_heading: Label = page.headings[2]
	var colourway_row: HeroLooksPage.Row = page.row_of(VERDIGRIS)
	for id: StringName in hats:
		var row: HeroLooksPage.Row = page.row_of(id)
		assert_gt(row.position.y, hats_heading.position.y, "%s under its heading" % id)
		assert_eq(row.name_label.text, Content.cosmetic(id).display_name, "its name")
		assert_eq(row.state.text, UiFormat.group_thousands(HAT_PRICE), "its price")
		assert_eq(row.swatch, [] as Array[Color], "no colours' squares")
		assert_eq(row.name_label.position.x, colourway_row.name_label.position.x, "names in line")
		_assert_lit_in(row.hat_swatch, HeroLooks.class_tone(KNIGHT), "%s's swatch" % id)
		assert_eq(row.hat_swatch.get_size(), Vector2(HeroHat.sheet_of(id).size), "%s's sheet" % id)
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	main.hud.advance(STEP)
	_assert_lit_in(
		page.row_of(WIDE_BRIM).hat_swatch, Deepglow.of_colourway(VERDIGRIS), "the swatch dyed"
	)
	# Bought, worn and taken off as 232 has it.
	main.simulation.party.gold = HAT_PRICE
	page.press(WIDE_BRIM)
	page.press(WIDE_BRIM)
	_frame(main)
	main.hud.advance(STEP)
	assert_eq(
		main.simulation.wardrobe.worn(KNIGHT, CosmeticDef.Kind.HAT), WIDE_BRIM, "bought, worn"
	)
	assert_eq(page.row_of(WIDE_BRIM).state.text, "Worn", "says so")
	assert_eq(main.world.character(knight.id).look.hat, WIDE_BRIM, "the world's knight wears it")


# --- R8 ------------------------------------------------------------------------


func test_r8_still_costs_nothing() -> void:
	var main: Main = _main()
	_frame(main)
	var images_before: int = SpriteLook.dyed_made + DeepglowRim.made
	for class_id: StringName in FOUR:
		MainFixture.wear_colourway(main.simulation, class_id, FOUR[class_id])
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	assert_gt(SpriteLook.dyed_made + DeepglowRim.made, images_before, "setup: hats were dressed")
	for i: int in 400:
		_frame(main, 0)
		if main.world.cast.reach_due.is_empty():
			break
	assert_eq(main.world.cast.reach_due, [] as Array[String], "every reach measured")
	await get_tree().process_frame
	var set_before: int = HeroMaterial.parameters_set
	var made_before: int = SpriteLook.dyed_made + DeepglowRim.made + HeroLife.made
	var dressed_before: int = HeroHat.dressed
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(HeroMaterial.parameters_set, set_before, "no shader parameter set on a still frame")
	assert_eq(SpriteLook.dyed_made + DeepglowRim.made + HeroLife.made, made_before, "no image")
	assert_eq(HeroHat.dressed, dressed_before, "no hat dressed or its picture asked for")
	for class_id: StringName in FOUR:
		var sprite: CharacterSprite = main.world.character(_hero(main, class_id).id)
		assert_eq(sprite.look.hat, FOUR[class_id], "%s wears it" % class_id)
		assert_not_null(sprite.look.crowned.node, "on its head")
