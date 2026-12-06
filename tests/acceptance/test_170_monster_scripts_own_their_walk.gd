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
