extends MainFixture
## Spec 133: each class's colour moves as its own material (molten, starlight, blood, gilt, leaf,
## sound, data, spirit smoke) on a hero's lit pixels and its ribbon. Headless Godot draws nothing,
## so these prove the wiring: the kind each sprite's shader holds, the shader's thresholds and its
## world position, and that nothing is set for it while the game runs. The shots prove the look.

const HEROES: Array[StringName] = [
	&"knight", &"mage", &"rogue", &"cleric", &"ranger", &"bard", &"tinker", &"witch_doctor"
]
const KNIGHT: int = 1

# --- Helpers -------------------------------------------------------------------


## The material [param sprite]'s parts draw with.
static func _look(sprite: CharacterSprite) -> ShaderMaterial:
	return (sprite.get_node("Mirror/Rig") as CanvasItem).material as ShaderMaterial


## The ribbon [param sprite] trails, or null.
static func _cloth_of(sprite: CharacterSprite) -> HeroCloth:
	for child: Node in sprite.get_children():
		if child is HeroCloth:
			return child as HeroCloth
	return null


## A sprite made by [param make], freed with the test.
func _made(sprite: CharacterSprite) -> CharacterSprite:
	add_child_autofree(sprite)
	return sprite


## The body of the shader function [param function] in [param source], from its opening brace to
## the one that closes it; empty when there is none.
static func _function(source: String, function: String) -> String:
	var start: int = source.find("void %s()" % function)
	if start < 0:
		return ""
	var open: int = source.find("{", start)
	var depth: int = 0
	for at: int in range(open, source.length()):
		if source[at] == "{":
			depth += 1
		elif source[at] == "}":
			depth -= 1
			if depth == 0:
				return source.substr(open, at - open + 1)
	return ""


# --- R1 ------------------------------------------------------------------------


func test_r1_each_class_has_its_material() -> void:
	var kinds: Dictionary[HeroMaterial.Kind, StringName] = {}
	for class_id: StringName in HEROES:
		var kind: HeroMaterial.Kind = HeroMaterial.of(class_id)
		assert_ne(kind, HeroMaterial.Kind.NONE, "%s has a material" % class_id)
		assert_false(kinds.has(kind), "%s's is its own" % class_id)
		kinds[kind] = class_id
	assert_eq(kinds.size(), 8, "eight different kinds")
	assert_eq(HeroMaterial.of(&"no_such_class"), HeroMaterial.Kind.NONE, "an unknown id has none")
	assert_eq(HeroMaterial.of(&"knight"), HeroMaterial.Kind.MOLTEN, "the knight is molten")
	assert_eq(HeroMaterial.of(&"witch_doctor"), HeroMaterial.Kind.SPIRIT, "spirit smoke")
	for class_id: StringName in HEROES:
		var sprite: CharacterSprite = _made(CharacterSprite.for_hero(class_id))
		assert_eq(
			HeroMaterial.worn(_look(sprite)),
			HeroMaterial.of(class_id),
			"%s's sprite holds its kind" % class_id
		)
	assert_push_error_count(0)


# --- R2, R3 --------------------------------------------------------------------


func test_r2_r3_the_shader_says_so() -> void:
	var source: String = CharacterSprite.FLASH_SHADER.code
	assert_string_contains(source, "const float ACTOR_LIT = 0.5;", "lit above half")
	assert_string_contains(source, "const float NEAR_WHITE = 0.86;", "near white is spared")
	assert_string_contains(source, "uniform int %s" % HeroMaterial.KIND, "the kind it wears")
	var vertex: String = _function(source, "vertex")
	assert_string_contains(vertex, "MODEL_MATRIX", "the vertex step finds the world position")
	var passed: RegExMatch = RegEx.create_from_string("varying\\s+vec2\\s+(\\w+)").search(source)
	assert_not_null(passed, "and passes it on")
	if passed == null:
		return
	var spot: String = passed.get_string(1)
	assert_string_contains(vertex, spot, "the vertex step writes it")
	var fragment: String = _function(source, "fragment")
	assert_string_contains(fragment, "floor(%s" % spot, "in whole world pixels")
	var on_sprite: RegExMatch = RegEx.create_from_string("\\bUV\\b").search(source)
	assert_null(on_sprite, "nowhere from where the pixel is on the sprite")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_ribbon_wears_it() -> void:
	var sprite: CharacterSprite = _made(CharacterSprite.for_hero(&"knight"))
	var cloth: HeroCloth = _cloth_of(sprite)
	assert_not_null(cloth, "the knight trails a ribbon")
	if cloth == null:
		return
	var look: ShaderMaterial = cloth.material as ShaderMaterial
	assert_not_null(look, "drawn with a shader")
	assert_eq(HeroMaterial.worn(look), HeroMaterial.Kind.MOLTEN, "of the knight's material")
	assert_eq(look.shader, CharacterSprite.FLASH_SHADER, "the figure's shader")
	var overlay: bool = look.get_shader_parameter(HeroMaterial.OVERLAY) == true
	assert_true(overlay, "lit from lower down")
	overlay = _look(sprite).get_shader_parameter(HeroMaterial.OVERLAY) == true
	assert_false(overlay, "the figure is not")
	assert_string_contains(
		CharacterSprite.FLASH_SHADER.code, "const float OVERLAY_LIT = 0.2;", "a fifth"
	)


# --- R5 ------------------------------------------------------------------------


func test_r5_flash_tint_and_glow_still_work() -> void:
	var main: Main = _main()
	_frame(main)
	var knight: CharacterSprite = main.world.character(KNIGHT)
	var look: ShaderMaterial = _look(knight)
	var cloth: ShaderMaterial = _cloth_of(knight).material as ShaderMaterial
	assert_eq(HeroMaterial.worn(look), HeroMaterial.Kind.MOLTEN, "a hero with a material")
	knight.play_hit()
	knight.advance(0.01)
	for shown: ShaderMaterial in [look, cloth]:
		var flashed: float = shown.get_shader_parameter("flash")
		assert_eq(flashed, 1.0, "a hit flashes it white")
	knight.advance(0.5)
	for shown: ShaderMaterial in [look, cloth]:
		var flashed: float = shown.get_shader_parameter("flash")
		assert_eq(flashed, 0.0, "and the flash ends")

	var marks: StatusMarks = main.effects.ability_effects.marks
	var burn := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, main.simulation.tick)
	burn.target_id = KNIGHT
	burn.source_id = KNIGHT
	burn.status = AbilityEffect.Status.BURNING
	burn.amount = 100
	marks.book.observe(burn)
	marks.advance(0.0)
	assert_gt(knight.look.shown_tint(), 0.0, "burning washes it")
	for shown: ShaderMaterial in [look, cloth]:
		var tinted: float = shown.get_shader_parameter("tint_share")
		assert_gt(tinted, 0.0, "in the shader it draws with")

	knight.look.set_glow(Color.WHITE, 0.6)
	for shown: ShaderMaterial in [look, cloth]:
		var glowing: float = shown.get_shader_parameter("glow")
		assert_eq(glowing, 0.6, "a wind-up lights it")
	knight.look.set_glow(Color.WHITE, 0.0)

	var drawn: Array[CanvasItem] = [knight]
	for node: Node in knight.find_children("*", "Node2D", true, false):
		drawn.append(node as CanvasItem)
	for item: CanvasItem in drawn:
		assert_ne(item.visibility_layer & WorldGlow.LAYER, 0, "%s glows" % item.name)
	assert_push_error_count(0)


# --- R6 ------------------------------------------------------------------------


func test_r6_others_have_none() -> void:
	var others: Dictionary[String, CharacterSprite] = {
		"a slime": _made(CharacterSprite.for_monster(&"slime")),
		"the glow figure": _made(CharacterSprite.create(ShowcaseMoments.GLOW_FIGURE)),
	}
	for what: String in others:
		var sprite: CharacterSprite = others[what]
		assert_not_null(sprite, "%s is made" % what)
		if sprite != null:
			assert_eq(HeroMaterial.worn(_look(sprite)), HeroMaterial.Kind.NONE, "%s: none" % what)
	assert_true(others["the glow figure"].look.is_deepglow(), "the figure is a Deepglow sheet")
	# A class's picture is a still image in a window: drawn with no shader, so no material.
	var main: Main = _main()
	_frame(main)
	for place: int in 4:
		var portrait: TextureRect = main.hud.tally.portraits[place]
		var hero: Hero = main.simulation.party.heroes[place]
		assert_same(
			portrait.texture, HeroPortrait.of(hero.class_id), "%s's picture" % hero.class_id
		)
		assert_null(portrait.material, "%s's picture has no shader" % hero.class_id)
		assert_false(portrait.use_parent_material, "nor takes one from above")
	assert_push_error_count(0)


# --- R7 ------------------------------------------------------------------------


func test_r7_nothing_is_set_while_it_runs() -> void:
	var main: Main = _main()
	_frame(main)
	assert_eq(
		HeroMaterial.worn(_look(main.world.character(KNIGHT))),
		HeroMaterial.Kind.MOLTEN,
		"the sprites are made, wearing their materials"
	)
	# The first move of each hero measures its sheet once a process, on a sprite made for that
	# (SpriteBounds.reach), which wears its material: let a first fight pass before counting.
	for frame: int in 600:
		_frame(main, 1 if frame % 6 == 0 else 0)
	var made: int = HeroMaterial.parameters_set
	var fought: int = 0
	for frame: int in 600:  # ten seconds at 60 frames a second, a tick every sixth
		_frame(main, 1 if frame % 6 == 0 else 0)
		if main.simulation.expedition.state == Expedition.State.FIGHTING:
			fought += 1
	assert_gt(fought, 0, "with a fight in them")
	assert_eq(HeroMaterial.parameters_set, made, "nothing more is set for the materials")
	var source: String = CharacterSprite.FLASH_SHADER.code
	assert_string_contains(_function(source, "fragment"), "TIME", "the engine's own time")
	assert_push_error_count(0)


func test_r7_a_status_look_is_written_once() -> void:
	# The figure's and the ribbon's shaders are written when a status's look changes, not each
	# frame it lasts.
	var main: Main = _main()
	_frame(main)
	var knight: CharacterSprite = main.world.character(KNIGHT)
	var marks: StatusMarks = main.effects.ability_effects.marks
	var burn := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, main.simulation.tick)
	burn.target_id = KNIGHT
	burn.source_id = KNIGHT
	burn.status = AbilityEffect.Status.BURNING
	burn.amount = 100
	marks.book.observe(burn)
	var before: int = knight.look.writes
	for frame: int in 60:
		marks.advance(STEP)
	assert_gt(knight.look.shown_tint(), 0.0, "it burns")
	assert_eq(knight.look.writes, before + 1, "its look is written once in sixty frames")
	knight.look.set_glow(Color.WHITE, 0.0)
	assert_eq(knight.look.writes, before + 1, "an unchanged glow writes nothing")
	assert_push_error_count(0)
