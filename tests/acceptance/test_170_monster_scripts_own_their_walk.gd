extends ColonyTest
## Spec 170: a monster's script says how high its walk hops, the helpers the scripts shared word
## for word are [MonsterMoves]' own, and nothing moves differently (spec 161's fingerprints, in
## its own test, are the proof of that).

const SPRITE_SOURCE: String = "res://game/entities/character_sprite.gd"
## The monsters whose walk hopped 3 pixels on `dev`: on the floor, their sheet with no part named
## `head`. Every other monster's script says 1.5.
const HOPPED_THREE: Array[StringName] = [
	&"crystal_beetle", &"deep_maw", &"ogre", &"slime", &"slime_king"
]
const PAINT: Color = Color(0.25, 0.5, 0.75)
const GALLERY: String = "res://game/art/gallery.tscn"

# --- R1 ------------------------------------------------------------------------


func test_r1_the_script_says_its_hop() -> void:
	assert_eq(MonsterMoves.new().hop(), 1.5, "a script that says nothing hops 1.5")
	for id: StringName in Content.monster_ids():
		var expected: float = 3.0 if HOPPED_THREE.has(id) else 1.5
		assert_eq(MonsterMoves.of(id).hop(), expected, "%s's hop" % id)
	for id: StringName in HOPPED_THREE:
		assert_has(Content.monster_ids(), id, "%s is a monster" % id)
		assert_eq(MonsterMoves.of(id).hover(), 0.0, "%s walks on the floor" % id)

	var source: String = FileAccess.get_file_as_string(SPRITE_SOURCE)
	assert_false(source.is_empty(), "the sprite's source is read")
	assert_false(source.contains("HEADLESS_HOP"), "no hop chosen by a missing head")
	assert_false(source.contains('_parts.has(&"head")'), "no part named head is looked for")
	for line: String in source.split("\n"):
		if line.to_lower().contains("hop"):
			assert_false(
				line.contains('"head"'), "a hop line reads no head: %s" % line.strip_edges()
			)
	assert_true(source.contains(".hop()"), "the sprite asks the script for its hop")


func test_r1_a_walking_monster_rises_by_its_scripts_hop() -> void:
	for id: StringName in [&"slime", &"mud_golem"]:
		var sprite: CharacterSprite = CharacterSprite.for_monster(id)
		autofree(sprite)
		var hop: float = sprite.monster.moves.hop()
		var rig: Node2D = rig_of(sprite)
		sprite.play_idle()
		var lowest: float = -INF
		for i: int in 120:
			sprite.advance(1.0 / 60.0)
			lowest = maxf(lowest, rig.position.y)
		sprite.play_walk()
		# A step is 0.3 s; the walk has eased in fully well before the two seconds watched.
		var highest: float = INF
		for i: int in 720:
			sprite.advance(1.0 / 240.0)
			if i >= 240:
				highest = minf(highest, rig.position.y)
		var rise: float = lowest - highest
		assert_almost_eq(rise, hop, 1.0, "%s rises about %.1f px a step" % [id, hop])


# --- R3 ------------------------------------------------------------------------


func test_r3_one_copy_of_each_helper() -> void:
	var read: int = 0
	for file: String in DirAccess.get_files_at(MonsterMoves.DIR):
		if not file.ends_with(".gd") or file == "monster_moves.gd":
			continue
		read += 1
		var source: String = FileAccess.get_file_as_string(MonsterMoves.DIR + file)
		assert_false(source.contains("func _rect("), "%s declares no _rect" % file)
		assert_false(source.contains("func _on_body("), "%s declares no _on_body" % file)
	assert_gt(read, Content.monster_ids().size(), "every monster script was read")

	var moves := MonsterMoves.new()
	moves.rect(null, Vector2(2.6, -3.2), Vector2(3.0, 2.0), PAINT)
	assert_eq(moves.drawn.size(), 0, "nothing is kept while not recording")
	moves.recording = true
	moves.rect(null, Vector2(2.6, -3.2), Vector2(3.0, 2.0), PAINT)
	assert_eq(moves.drawn.size(), 6, "a 3x2 rectangle records six pixels")
	assert_eq(moves.drawn_at.size(), 6, "and a place for each")
	for y: int in 2:
		for x: int in 3:
			assert_has(Array(moves.drawn_at), Vector2(2 + x, -4 + y), "pixel %d,%d" % [x, y])
	for colour: Color in moves.drawn:
		assert_eq(colour, PAINT, "in the colour painted")
	moves.rect(null, Vector2.ZERO, Vector2(0.0, 4.0), PAINT)
	moves.rect(null, Vector2.ZERO, Vector2(4.0, -1.0), PAINT)
	assert_eq(moves.drawn.size(), 6, "an empty rectangle records nothing")


func test_r3_on_body_is_the_bodys_own_pixel() -> void:
	var sheet: PixelSheet = PixelSheet.load_sheet(CharacterSprite.MONSTERS_DIR + "/wraith.png")
	var body := MonsterBody.new(null, sheet, 5.0)
	body.shift = Vector2(3.4, -2.0)
	body.lean = 12.0
	body.squash = Vector2(1.1, 0.9)
	var form: Transform2D = body.figure()
	var pivot := Vector2(sheet.pivot)
	for pixel: Vector2i in [Vector2i(0, 0), Vector2i(7, 11), Vector2i(25, 29), Vector2i(12, 3)]:
		assert_eq(
			MonsterMoves.on_body(form, Vector2(pixel), pivot),
			body.at_pixel(&"body", pixel),
			"sheet pixel %s lands where the body puts it" % pixel
		)


# --- R4 ------------------------------------------------------------------------


func test_r4_portraits_show_what_the_script_draws() -> void:
	for id: StringName in Content.monster_ids():
		var sheet: PixelSheet = _monster_sheet(id)
		var portrait: Image = MonsterPortrait.image(id)
		assert_not_null(portrait, "%s has a portrait" % id)
		if portrait == null:
			continue
		assert_eq(portrait.get_size(), sheet.size, "%s's portrait keeps its sheet's box" % id)
		_check_pieces(id, sheet, portrait)
		_check_parts(id, sheet, portrait)
		assert_same(MonsterPortrait.image(id), portrait, "%s's is painted once" % id)

	assert_gt(_beyond_sheet(&"bone_lord"), 40, "the Bone Lord's hands, which its sheet lacks")
	assert_gt(_beyond_sheet(&"wraith"), 2, "the wraith's lamp, which its sheet lacks")
	assert_eq(_pieces_shown(&"slime"), 7, "the slime's bubbles and beads")
	var spider := MonsterThumb.new(&"spider")
	autofree(spider)
	assert_eq(spider.size.y, float(_monster_sheet(&"spider").size.y), "the spider's thread is cut")


func test_r4_the_three_places_show_the_one_picture() -> void:
	for id: StringName in [&"bone_lord", &"wraith", &"slime"]:
		var thumb := MonsterThumb.new(id)
		autofree(thumb)
		assert_same(thumb._picture, MonsterPortrait.texture(id), "%s's thumb is its portrait" % id)
	var whole: Image = MonsterPortrait.image(&"bone_lord")
	var banner: Image = Milestones.guardian_picture(&"bone_lord").get_image()
	var used: Rect2i = whole.get_used_rect()
	assert_eq(banner.get_size(), used.size, "the banner's picture is the portrait, cut to it")
	assert_eq(banner.get_data(), whole.get_region(used).get_data(), "pixel for pixel")

	var gallery: Gallery = (load(GALLERY) as PackedScene).instantiate()
	add_child_autofree(gallery)
	for id: StringName in [&"bone_lord", &"wraith"]:
		var shown: int = 0
		for layer: Node in gallery.find_children("*", "TextureRect", true, false):
			if (layer as TextureRect).texture == MonsterPortrait.texture(id):
				shown += 1
		assert_eq(shown, 2, "the gallery's composed and 1x pictures of %s are its portrait" % id)


func _monster_sheet(id: StringName) -> PixelSheet:
	return PixelSheet.load_sheet("%s/%s.png" % [CharacterSprite.MONSTERS_DIR, id])


## Where [param id]'s script paints at rest, in the picture's pixels, and the last colour there.
func _pieces_at_rest(id: StringName, sheet: PixelSheet) -> Dictionary[Vector2i, Color]:
	var moves: MonsterMoves = MonsterMoves.of(id)
	var body: MonsterBody = _body_at_rest(id, sheet, moves)
	moves.recording = true
	moves.draw(body, null)
	var found: Dictionary[Vector2i, Color] = {}
	for index: int in moves.drawn.size():
		found[Vector2i(moves.drawn_at[index]) + sheet.pivot] = moves.drawn[index]
	return found


## Every piece painted inside the sheet's box is in the portrait, in its colour.
func _check_pieces(id: StringName, sheet: PixelSheet, portrait: Image) -> void:
	var pieces: Dictionary[Vector2i, Color] = _pieces_at_rest(id, sheet)
	assert_gt(pieces.size(), 0, "%s's script paints something at rest" % id)
	var box := Rect2i(Vector2i.ZERO, sheet.size)
	var wrong: int = 0
	for at: Vector2i in pieces:
		if box.has_point(at) and not portrait.get_pixelv(at).is_equal_approx(pieces[at]):
			wrong += 1
	assert_eq(wrong, 0, "%s's pieces are in its portrait, each in its colour" % id)


## The portrait is the picture worked out here from the sheet and the script alone: each part's
## own colours where [method MonsterBody.at_pixel] puts them, in the sheet's order, the later over
## the earlier, and then the pieces. To the pixel and the colour for a pose of whole-pixel moves;
## where a part is turned, leaned or squashed, a pixel may be its neighbour's, or one of two the
## turn puts on the same place.
func _check_parts(id: StringName, sheet: PixelSheet, portrait: Image) -> void:
	var body: MonsterBody = _body_at_rest(id, sheet, MonsterMoves.of(id))
	var box := Rect2i(Vector2i.ZERO, sheet.size)
	var wanted: Dictionary[Vector2i, Color] = {}
	# Every colour the part on top puts on a place: a turn can put two of its pixels on one.
	var on_top: Dictionary[Vector2i, PackedColorArray] = {}
	var top_part: Dictionary[Vector2i, String] = {}
	var whole: bool = body.lean == 0.0 and body.squash == Vector2.ONE
	for part_name: String in MonsterFrames.shown(sheet.part_names, body.frame):
		var key := StringName(part_name)
		whole = whole and (not body.turns.has(key) or body.turns[key] == 0.0)
		var part: Image = sheet.part(key).get_image()
		for y: int in part.get_height():
			for x: int in part.get_width():
				var colour: Color = part.get_pixel(x, y)
				if colour.a > 0.0:
					var at: Vector2i = Vector2i(body.at_pixel(key, Vector2i(x, y))) + sheet.pivot
					if box.has_point(at):
						wanted[at] = colour
						if top_part.get(at, "") != part_name:
							top_part[at] = part_name
							on_top[at] = PackedColorArray()
						on_top[at].append(colour)
	var pieces: Dictionary[Vector2i, Color] = _pieces_at_rest(id, sheet)
	for at: Vector2i in pieces:
		if box.has_point(at):
			wanted[at] = pieces[at]
			on_top[at] = PackedColorArray([pieces[at]])
	var slack: int = 0 if whole else 1
	var stray: int = 0
	var shown: int = 0
	for y: int in portrait.get_height():
		for x: int in portrait.get_width():
			var got: Color = portrait.get_pixel(x, y)
			if got.a > 0.0:
				shown += 1
				if not _wanted_near(on_top, Vector2i(x, y), got, slack):
					stray += 1
	assert_eq(stray, 0, "%s's portrait paints only its parts' and pieces' colours, in place" % id)
	var missing: int = 0
	for at: Vector2i in wanted:
		if not _shows_near(portrait, at, wanted[at], slack):
			missing += 1
	assert_eq(missing, 0, "%s's portrait holds every colour its parts and pieces put there" % id)
	if whole:
		assert_eq(shown, wanted.size(), "%s: the same pixels, no more and no fewer" % id)


## The body of [param id] as its script poses it at rest, in its own area's light, on the floor.
func _body_at_rest(id: StringName, sheet: PixelSheet, moves: MonsterMoves) -> MonsterBody:
	var body := MonsterBody.new(null, sheet, 0.0)
	body.area = MonsterLife.home_of(id)
	body.light = Deepglow.of_area(body.area)
	moves.pose(body)
	return body


func _wanted_near(
	wanted: Dictionary[Vector2i, PackedColorArray], at: Vector2i, colour: Color, slack: int
) -> bool:
	for dy: int in range(-slack, slack + 1):
		for dx: int in range(-slack, slack + 1):
			var beside: Vector2i = at + Vector2i(dx, dy)
			if not wanted.has(beside):
				continue
			for own: Color in wanted[beside]:
				if own.is_equal_approx(colour):
					return true
	return false


func _shows_near(portrait: Image, at: Vector2i, colour: Color, slack: int) -> bool:
	var box := Rect2i(Vector2i.ZERO, portrait.get_size())
	for dy: int in range(-slack, slack + 1):
		for dx: int in range(-slack, slack + 1):
			var beside: Vector2i = at + Vector2i(dx, dy)
			if box.has_point(beside) and portrait.get_pixelv(beside).is_equal_approx(colour):
				return true
	return false


## How many of the portrait's pixels are painted where no part of [param id]'s sheet is, in any
## frame.
func _beyond_sheet(id: StringName) -> int:
	var sheet: PixelSheet = _monster_sheet(id)
	var portrait: Image = MonsterPortrait.image(id)
	var count: int = 0
	for y: int in portrait.get_height():
		for x: int in portrait.get_width():
			if portrait.get_pixel(x, y).a <= 0.0:
				continue
			var held: bool = false
			for part_name: String in sheet.part_names:
				held = held or sheet.part(StringName(part_name)).get_image().get_pixel(x, y).a > 0.0
			if not held:
				count += 1
	return count


## How many of [param id]'s pieces at rest its portrait shows, each in its colour.
func _pieces_shown(id: StringName) -> int:
	var sheet: PixelSheet = _monster_sheet(id)
	var portrait: Image = MonsterPortrait.image(id)
	var pieces: Dictionary[Vector2i, Color] = _pieces_at_rest(id, sheet)
	var count: int = 0
	for at: Vector2i in pieces:
		if portrait.get_pixelv(at).is_equal_approx(pieces[at]):
			count += 1
	return count
