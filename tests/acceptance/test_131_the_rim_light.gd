extends MainFixture
## Spec 131: a Deepglow hero is drawn with a rim light, its outline lifted in its class's colour and
## its top edges catching the cave's light, worked out once per class and area. Headless Godot
## draws nothing, so these read the textures each part is drawn with.

const HEROES_DIR: String = "res://assets/sprites/heroes"
const AREA: StringName = &"mossy_hollow"
const OTHER_AREA: StringName = &"ember_deep"
const KNIGHT: int = 1
const ROGUE: int = 2
## Half a step of a colour channel stored in eight bits.
const NEAR: float = 0.5 / 255.0

# --- Helpers -------------------------------------------------------------------


static func _hero_sheet(class_id: StringName) -> PixelSheet:
	return PixelSheet.load_sheet("%s/%s.png" % [HEROES_DIR, class_id])


static func _body_of(sprite: CharacterSprite) -> Node2D:
	return sprite.get_node("Mirror/Rig") as Node2D


## The part [param part_name] of [param sprite], on the body or (the Tinker's drone) beside it.
static func _drawn_part(sprite: CharacterSprite, part_name: StringName) -> Sprite2D:
	return sprite.find_child(String(part_name), true, false) as Sprite2D


static func _image(texture: Texture2D) -> Image:
	var image: Image = SpriteBounds.image_of(texture)
	image.convert(Image.FORMAT_RGBA8)
	return image


## The figure drawn by [param textures] (one per part, in [param sheet]'s order) at rest.
static func _composed(sheet: PixelSheet, textures: Array[Texture2D]) -> Image:
	var figure: Image = Image.create_empty(sheet.size.x, sheet.size.y, false, Image.FORMAT_RGBA8)
	for texture: Texture2D in textures:
		var atlas: AtlasTexture = texture as AtlasTexture
		figure.blend_rect(_image(atlas.atlas), Rect2i(atlas.region), Vector2i.ZERO)
	return figure


## The figure [param sheet] draws by itself at rest.
static func _own_figure(sheet: PixelSheet) -> Image:
	var textures: Array[Texture2D] = []
	for part_name: String in sheet.part_names:
		textures.append(sheet.part(StringName(part_name)))
	return _composed(sheet, textures)


## The figure [param sprite] draws at rest, from the textures its parts are drawn with.
static func _drawn_figure(sprite: CharacterSprite, sheet: PixelSheet) -> Image:
	var textures: Array[Texture2D] = []
	for part_name: String in sheet.part_names:
		textures.append(_drawn_part(sprite, StringName(part_name)).texture)
	return _composed(sheet, textures)


static func _empty(figure: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= figure.get_width() or y >= figure.get_height():
		return true
	return figure.get_pixel(x, y).a < 0.5


static func _on_edge(figure: Image, x: int, y: int) -> bool:
	return (
		_empty(figure, x - 1, y)
		or _empty(figure, x + 1, y)
		or _empty(figure, x, y - 1)
		or _empty(figure, x, y + 1)
	)


static func _dark(colour: Color) -> bool:
	return maxf(colour.r, maxf(colour.g, colour.b)) <= 0.5


static func _at_least(colour: Color, floor_colour: Color) -> bool:
	return (
		colour.r >= floor_colour.r - NEAR
		and colour.g >= floor_colour.g - NEAR
		and colour.b >= floor_colour.b - NEAR
	)


func _hero_in(class_id: StringName, area: StringName = AREA) -> CharacterSprite:
	var sprite: CharacterSprite = CharacterSprite.for_hero(class_id)
	add_child_autofree(sprite)
	sprite.set_process(false)
	sprite.area = area
	return sprite


static func _top_light(area: StringName) -> Color:
	return Deepglow.ramp(area)[4] * DeepglowRim.TOP


static func _edge_light(class_id: StringName) -> Color:
	return Deepglow.of_class(class_id).colour * DeepglowRim.EDGE


## Each opaque pixel of [param sprite] as drawn now, by whole world pixel: its colour, and whether
## it is a dark pixel on the edge of the figure at rest. A later part's pixel covers an earlier's.
static func _in_world(sprite: CharacterSprite, sheet: PixelSheet) -> Dictionary[Vector2i, Array]:
	var own: Image = _own_figure(sheet)
	var found: Dictionary[Vector2i, Array] = {}
	for part_name: String in sheet.part_names:
		var part: Sprite2D = _drawn_part(sprite, StringName(part_name))
		if not part.visible:
			continue
		var atlas: AtlasTexture = part.texture as AtlasTexture
		var image: Image = _image(atlas.atlas)
		var region := Rect2i(atlas.region)
		for y: int in region.size.y:
			for x: int in region.size.x:
				var colour: Color = image.get_pixel(region.position.x + x, region.position.y + y)
				if colour.a < 0.5:
					continue
				var centre: Vector2 = part.offset + Vector2(x, y) + Vector2(0.5, 0.5)
				var at := Vector2i((part.global_transform * centre).floor())
				var rim: bool = _dark(own.get_pixel(x, y)) and _on_edge(own, x, y)
				found[at] = [colour, rim]
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_the_outline_is_lifted() -> void:
	var top: Color = _top_light(AREA)
	for id: StringName in Content.hero_class_ids():
		var sheet: PixelSheet = _hero_sheet(id)
		var own: Image = _own_figure(sheet)
		var drawn: Image = _drawn_figure(_hero_in(id), sheet)
		var edge: Color = _edge_light(id)
		var counts: Dictionary[String, int] = {"edge": 0, "top": 0, "lit": 0, "inside": 0}
		var wrong: Array[String] = []
		for y: int in own.get_height():
			for x: int in own.get_width():
				var was: Color = own.get_pixel(x, y)
				if was.a < 0.5:
					continue
				var now: Color = drawn.get_pixel(x, y)
				if not _dark(was) or not _on_edge(own, x, y):
					counts["lit" if not _dark(was) else "inside"] += 1
					if now != was:
						wrong.append("(%d,%d) changed" % [x, y])
					continue
				counts["edge"] += 1
				if not _at_least(now, edge):
					wrong.append("(%d,%d) %s under the edge light" % [x, y, now.to_html(false)])
				if _empty(own, x, y - 1):
					counts["top"] += 1
					if not _at_least(now, top):
						wrong.append("(%d,%d) %s under the top light" % [x, y, now.to_html(false)])
		assert_eq(wrong, [] as Array[String], "%s: %s" % [id, ", ".join(wrong.slice(0, 5))])
		for kind: String in counts:
			assert_gt(counts[kind], 0, "%s has %s pixels" % [id, kind])
	assert_push_error_count(0)


# --- R2 ------------------------------------------------------------------------


func test_r2_two_heroes_can_be_told_apart() -> void:
	var main: Main = _main()
	var knight_sheet: PixelSheet = _hero_sheet(&"knight")
	var rogue_sheet: PixelSheet = _hero_sheet(&"rogue")
	var overlaps: int = 0
	var same: Array[String] = []
	for i: int in ticks_in(60.0):
		_frame(main, 1, 1.0 / Simulation.TICKS_PER_SECOND)
		var knight: CharacterSprite = main.world.character(KNIGHT)
		var rogue: CharacterSprite = main.world.character(ROGUE)
		if knight == null or rogue == null or not knight.visible or not rogue.visible:
			continue
		assert_gt(knight.get_index(), rogue.get_index(), "the Knight is drawn over the Rogue")
		var front: Dictionary[Vector2i, Array] = _in_world(knight, knight_sheet)
		var behind: Dictionary[Vector2i, Array] = _in_world(rogue, rogue_sheet)
		for at: Vector2i in front:
			if not behind.has(at) or not front[at][1]:
				continue
			overlaps += 1
			var colour: Color = front[at][0]
			if colour == behind[at][0]:
				same.append("tick %d at %s: %s" % [main.simulation.tick, at, colour.to_html(false)])
	assert_gt(overlaps, 0, "the Knight's outline overlaps the Rogue")
	assert_eq(same, [] as Array[String], "its outline differs from the Rogue behind it")
	assert_push_error_count(0)


# --- R3 ------------------------------------------------------------------------


func test_r3_made_once_and_rides_the_part() -> void:
	var sheet: PixelSheet = _hero_sheet(&"knight")
	var edge: Color = Deepglow.of_class(&"knight").colour
	var top: Color = Deepglow.ramp(AREA)[4]
	var first: Dictionary[StringName, Texture2D] = DeepglowRim.parts(sheet, edge, top)
	var made: int = DeepglowRim.made
	var again: Dictionary[StringName, Texture2D] = DeepglowRim.parts(sheet, edge, top)
	assert_eq(DeepglowRim.made, made, "a second ask makes none")
	for key: StringName in first:
		assert_same(again[key], first[key], "the same %s" % key)

	var main: Main = _main()
	_frame(main)
	var knight: CharacterSprite = main.world.character(KNIGHT)
	made = DeepglowRim.made
	var monsters_seen: bool = false
	for i: int in ticks_in(10.0):
		_frame(main, 1, 1.0 / Simulation.TICKS_PER_SECOND, [&"hud", &"effects"])
		var state: Expedition.State = main.simulation.expedition.state
		monsters_seen = monsters_seen or state == Expedition.State.FIGHTING
	assert_true(monsters_seen, "the party fought")
	assert_eq(DeepglowRim.made, made, "ten seconds of play make no rim")

	var other: Dictionary[StringName, Texture2D] = DeepglowRim.parts(
		sheet, edge, Deepglow.ramp(OTHER_AREA)[4]
	)
	for key: StringName in other:
		assert_ne(other[key], first[key], "another area's %s is another texture" % key)

	var sprite: CharacterSprite = _hero_in(&"knight")
	var arm: Sprite2D = _drawn_part(sprite, &"arm")
	assert_same(arm.texture, first[&"arm"], "the arm is drawn rimmed for its area")
	sprite.area = OTHER_AREA
	assert_same(arm.texture, other[&"arm"], "and for another when the area changes")
	sprite.area = AREA
	sprite.play_attack(0.4, false)
	sprite.advance(0.3)
	assert_ne(arm.rotation, 0.0, "the arm turns")
	assert_same(arm.texture, first[&"arm"], "and draws its rimmed texture as it does")
	sprite.set_facing(-1)
	assert_lt((sprite.get_node("Mirror") as Node2D).scale.x, 0.0, "mirrored")
	assert_same(arm.texture, first[&"arm"], "still rimmed")
	assert_true(arm.use_parent_material, "the arm draws with the body's flash and tint")
	var flash: ShaderMaterial = _body_of(sprite).material as ShaderMaterial
	sprite.play_hit()
	sprite.advance(0.01)
	var flashed: float = flash.get_shader_parameter("flash")
	assert_eq(flashed, 1.0, "a hit still flashes it white")
	sprite.set_status_look(Color.RED, 0.5, 1.0)
	var tinted: float = flash.get_shader_parameter("tint_share")
	assert_eq(tinted, 0.5, "and a status still tints it")
	assert_same(_drawn_part(knight, &"arm").texture, first[&"arm"], "in the game too")
	assert_push_error_count(0)


# --- R4 ------------------------------------------------------------------------


func test_r4_the_shape_is_untouched() -> void:
	for id: StringName in Content.hero_class_ids():
		var sheet: PixelSheet = _hero_sheet(id)
		var sprite: CharacterSprite = _hero_in(id)
		for part_name: String in sheet.part_names:
			var own: AtlasTexture = sheet.part(StringName(part_name))
			var drawn: AtlasTexture = (
				_drawn_part(sprite, StringName(part_name)).texture as AtlasTexture
			)
			assert_ne(drawn, own, "%s %s is drawn rimmed" % [id, part_name])
			assert_eq(drawn.region, own.region, "%s %s: the same region" % [id, part_name])
			var own_image: Image = _image(own.atlas).get_region(Rect2i(own.region))
			var drawn_image: Image = _image(drawn.atlas).get_region(Rect2i(drawn.region))
			var differ: int = 0
			for y: int in own_image.get_height():
				for x: int in own_image.get_width():
					if own_image.get_pixel(x, y).a != drawn_image.get_pixel(x, y).a:
						differ += 1
			assert_eq(differ, 0, "%s %s: every alpha as the sheet's" % [id, part_name])

		var plain: CharacterSprite = _hero_in(id)
		for part_name: String in sheet.part_names:
			_drawn_part(plain, StringName(part_name)).texture = sheet.part(StringName(part_name))
		_forget_bounds()
		var box: Rect2i = SpriteBounds.box_of(plain)
		var body: Rect2 = SpriteBounds.body_rect(plain)
		_forget_bounds()
		assert_eq(SpriteBounds.box_of(sprite), box, "%s: its box as the sheet's" % id)
		assert_eq(SpriteBounds.body_rect(sprite), body, "%s: its body as the sheet's" % id)
		assert_gt(SpriteBounds.reach(sprite), 0.0, "%s: its reach is read" % id)
		plain.play_attack(0.4, false)
		sprite.play_attack(0.4, false)
		for i: int in 40:
			plain.advance(1.0 / 60.0)
			sprite.advance(1.0 / 60.0)
			assert_eq(_body_of(sprite).position, _body_of(plain).position, "%s: the same lift" % id)
	assert_push_error_count(0)


func _forget_bounds() -> void:
	SpriteBounds._bodies.clear()
	SpriteBounds._regions.clear()
	SpriteBounds._reaches.clear()


# --- R5 ------------------------------------------------------------------------


func test_r5_the_picture_has_its_outline() -> void:
	var picture: Image = _image(HeroPortrait.of(&"knight"))
	var edge: Color = _edge_light(&"knight")
	var outline: int = 0
	var topped: Array[String] = []
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var colour: Color = picture.get_pixel(x, y)
			if colour.a < 0.5:
				continue
			for dark: StringName in [&"fill", &"mid"]:
				var rimmed: Color = _raised(Deepglow.colour(dark), edge)
				if _within_a_byte(colour, rimmed):
					outline += 1
				for area: StringName in Content.area_ids():
					var top: Color = _raised(rimmed, _top_light(area))
					if _within_a_byte(colour, top) and not _within_a_byte(top, rimmed):
						topped.append("(%d,%d) %s" % [x, y, area])
	assert_gt(outline, 0, "the head shows its outline in the Knight's colour")
	assert_eq(topped, [] as Array[String], "and no area's top light")
	assert_push_error_count(0)


static func _raised(colour: Color, floor_colour: Color) -> Color:
	return Color(
		maxf(colour.r, floor_colour.r),
		maxf(colour.g, floor_colour.g),
		maxf(colour.b, floor_colour.b)
	)


static func _within_a_byte(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) <= NEAR and absf(a.g - b.g) <= NEAR and absf(a.b - b.b) <= NEAR


# --- R6 ------------------------------------------------------------------------


func test_r6_others_get_none() -> void:
	var others: Array[CharacterSprite] = [
		CharacterSprite.for_monster(&"slime"),
		CharacterSprite.for_summon(&"no_such_summon"),
		CharacterSprite.create(ShowcaseMoments.GLOW_FIGURE),
	]
	var paths: Array[String] = [
		"%s/slime.png" % CharacterSprite.MONSTERS_DIR,
		"%s/%s.png" % [CharacterSprite.SUMMONS_DIR, CharacterSprite.PLACEHOLDER],
		ShowcaseMoments.GLOW_FIGURE,
	]
	for index: int in others.size():
		var sprite: CharacterSprite = others[index]
		add_child_autofree(sprite)
		sprite.area = AREA
		var sheet: PixelSheet = PixelSheet.load_sheet(paths[index])
		for part_name: String in sheet.part_names:
			assert_same(
				_drawn_part(sprite, StringName(part_name)).texture,
				sheet.part(StringName(part_name)),
				"%s %s: the sheet's own" % [paths[index], part_name]
			)
	assert_true(others[2].is_deepglow(), "the glow moment's figure is a Deepglow sheet")
	assert_push_error_count(0)
