extends MainFixture
## Spec 133: each class's colour moves as its own material (molten, starlight, blood, gilt,
## sound, data, spirit smoke) on a hero's lit pixels and its ribbon. Spec 405 R1 gives the eight of
## the roster page theirs. Headless Godot draws nothing, so these prove the wiring: the kind each
## sprite's shader holds, the shader's thresholds and its world position, the formulas of the
## eight, and that nothing is set for it while the game runs. The shots prove the look.

const KNIGHT: int = 1

## Spec 405's eight materials, as its materials.md writes them: the shader's function, the numbers
## it works out ([name, formula]) and what it paints in order ([when, tone, how far]; a tone of ""
## leaves the colour as it is, and a when of "" is every pixel left). As the shader says them with
## its constants put in and its spaces taken out.
const EIGHT: Dictionary[StringName, Dictionary] = {
	&"shellback":
	{
		"draws": "horn",
		"works": [["s", "mod(p.x*0.8+p.y*0.5-t*6.0,19.0)"]],
		"paints":
		[
			["s<1.8", "1.0,1.0,0.86", 0.85],
			["s<5.0", "1.0,0.86,0.4", 0.6],
			["s>13.0", "1.0,0.4,0.06", 0.6]
		],
	},
	&"charmer":
	{
		"draws": "scales",
		"works":
		[["s", "mod(p.x*0.6+p.y-t*9.0,23.0)"], ["e", "mod(p.x+2.0*mod(floor(p.y/2.0),2.0),4.0)"]],
		"paints": [["s<2.0", "1.0,1.0,0.78", 0.8], ["e<1.0", "0.42,0.6,0.04", 0.65]],
	},
	&"reaper":
	{
		"draws": "moonlight",
		"works": [["n", "vnoise(vec2(p.x*0.09+t*0.35,p.y*0.16+7.0))"]],
		"paints":
		[
			["n>0.68&&max(c.r,max(c.g,c.b))>0.66", "0.95,0.97,1.0", 0.85],
			["n>0.55", "0.72,0.78,1.0", 0.6],
			["n<0.34", "0.3,0.34,1.0", 0.7],
		],
	},
	&"enforcer":
	{
		"draws": "ice",
		"works":
		[["s", "mod(p.x*0.7+p.y-t*11.0,31.0)"], ["n", "vnoise(vec2(p.x*0.16,p.y*0.2+3.0))"]],
		"paints":
		[["s<2.2", "1.0", 0.95], ["s<5.0", "0.8,0.95,1.0", 0.7], ["n<0.36", "0.42,0.74,1.0", 0.6]],
	},
	&"lamplighter":
	{
		"draws": "wisp_fire",
		"works": [["g", "vnoise(vec2(t*7.0,3.0))*0.5+vnoise(vec2(p.x*0.3+9.0,p.y*0.34+t*4.2))"]],
		"paints":
		[
			["g>0.92", "0.94,1.0,1.0", 0.85],
			["g>0.72", "", 0.0],
			["g<0.5", "0.04,0.5,0.78", 0.75],
			["", "0.5,1.0,0.84", 0.55],
		],
	},
	&"clockmaker":
	{
		"draws": "clockwork",
		"works": [["s", "mod(p.x+p.y-floor(t*3.0)*4.0,23.0)"]],
		"paints":
		[
			["s<2.0", "1.0", 0.9],
			["s<6.0", "1.0,0.86,0.94", 0.6],
			["s>16.0", "0.98,0.42,0.74", 0.55]
		],
	},
	&"druid":
	{
		"draws": "leaf",
		"works": [["n", "vnoise(vec2(p.x-t*3.0,p.y+sin(t*0.8+p.x*0.2))*0.34)"]],
		"paints": [["n>0.6", "0.9,1.0,0.3", 0.8], ["n<0.4", "0.1,0.72,0.36", 0.75]],
	},
	&"shepherd":
	{
		"draws": "wool",
		"works": [["n", "vnoise(vec2(p.x*0.42+sin(t*0.8)*0.4,p.y*0.42+t*0.22))"]],
		"paints":
		[
			["n>0.7", "1.0,0.98,1.0", 0.85],
			["n>0.52", "0.9,0.82,1.0", 0.6],
			["n<0.32", "0.56,0.4,1.0", 0.6],
		],
	},
}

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


## The body of the shader function [param function], of type [param returns], in [param source],
## from its opening brace to the one that closes it; empty when there is none.
static func _function(source: String, function: String, returns: String = "void") -> String:
	var start: int = source.find("%s %s(" % [returns, function])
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


## [param code], shader code, with the constants of [param source] put in for their names, and
## without its spaces.
static func _spelled_out(code: String, source: String) -> String:
	var spelled: String = code
	var constant: RegEx = RegEx.create_from_string("const (?:float|vec\\d) (\\w+) = ([^;]+);")
	for found: RegExMatch in constant.search_all(source):
		var name_alone: RegEx = RegEx.create_from_string("\\b%s\\b" % found.get_string(1))
		spelled = name_alone.sub(spelled, found.get_string(2), true)
	return RegEx.create_from_string("\\s+").sub(spelled, "", true)


## How near white [param colour] is: its darkest channel as a share of its brightest.
static func _whiteness(colour: Color) -> float:
	return minf(colour.r, minf(colour.g, colour.b)) / maxf(colour.r, maxf(colour.g, colour.b))


## What a material of EIGHT paints where: its if's, in order, as the shader says them.
static func _spelled_tones(paints: Array) -> String:
	var said: String = ""
	for paint: Array in paints:
		var when: String = paint[0]
		var tone: String = paint[1]
		var share: float = paint[2]
		var does: String = "returnc;"
		if not tone.is_empty():
			does = "returntone(c,vec3(%s),%s);" % [tone, share]
		if when.is_empty():
			return said + does + "}"
		said += ("if(%s){%s}" if said.is_empty() else "elseif(%s){%s}") % [when, does]
	return said + "returnc;}"


# --- R1 ------------------------------------------------------------------------


func test_r1_each_class_has_its_material() -> void:
	var kinds: Dictionary[HeroMaterial.Kind, StringName] = {}
	for class_id: StringName in HeroMaterial.KINDS:
		var kind: HeroMaterial.Kind = HeroMaterial.of(class_id)
		assert_ne(kind, HeroMaterial.Kind.NONE, "%s has a material" % class_id)
		assert_false(kinds.has(kind), "%s's is its own" % class_id)
		kinds[kind] = class_id
	assert_eq(HeroMaterial.of(&"no_such_class"), HeroMaterial.Kind.NONE, "an unknown id has none")
	assert_eq(HeroMaterial.of(&"knight"), HeroMaterial.Kind.MOLTEN, "the knight is molten")
	assert_eq(HeroMaterial.of(&"witch_doctor"), HeroMaterial.Kind.SPIRIT, "spirit smoke")
	for class_id: StringName in HeroMaterial.KINDS:
		var sprite: CharacterSprite = _made(CharacterSprite.for_hero(class_id))
		assert_eq(
			HeroMaterial.worn(_look(sprite)),
			HeroMaterial.of(class_id),
			"%s's sprite holds its kind" % class_id
		)
	assert_push_error_count(0)


func test_405_r1_the_eight_have_materials_of_their_own() -> void:
	var source: String = CharacterSprite.FLASH_SHADER.code
	var worn: String = _function(source, "worn", "vec3")
	var kinds: Dictionary[HeroMaterial.Kind, StringName] = {}
	for class_id: StringName in HeroMaterial.KINDS:
		var kind: HeroMaterial.Kind = HeroMaterial.of(class_id)
		assert_false(kinds.has(kind), "%s's is its own" % class_id)
		kinds[kind] = class_id
	for class_id: StringName in EIGHT:
		var row: Dictionary = EIGHT[class_id]
		var draws: String = row["draws"]
		var kind: HeroMaterial.Kind = HeroMaterial.of(class_id)
		assert_ne(kind, HeroMaterial.Kind.NONE, "%s has a material" % class_id)
		assert_string_contains(
			worn, "case %d:\n\t\t\treturn %s(c, p, t);" % [kind, draws], "%s's" % class_id
		)
		var body: String = _spelled_out(_function(source, draws, "vec3"), source)
		for formula: Array in row["works"]:
			var number: String = "float%s=%s;" % formula
			assert_string_contains(body, number, "%s: %s" % [class_id, formula[0]])
		var paints: Array = row["paints"]
		assert_string_ends_with(body, _spelled_tones(paints), "%s: its tones" % class_id)
		# Its figure wears it, and so does what it trails: its ribbon, lit from lower down, or the
		# Charmer's snake, which is drawn as the figure is.
		var sprite: CharacterSprite = _made(CharacterSprite.for_hero(class_id))
		assert_eq(HeroMaterial.worn(_look(sprite)), kind, "%s's figure wears it" % class_id)
		var cloth: HeroCloth = _cloth_of(sprite)
		assert_eq(cloth != null, ClassTable.of(class_id).has_ribbon(), "%s's ribbon" % class_id)
		if cloth != null:
			var look: ShaderMaterial = cloth.material as ShaderMaterial
			assert_eq(HeroMaterial.worn(look), kind, "%s's ribbon wears it" % class_id)
			var overlay: bool = look.get_shader_parameter(HeroMaterial.OVERLAY) == true
			assert_true(overlay, "lit from lower down")
		else:
			for canvas: Node2D in sprite.companion._canvases:
				assert_same(canvas.material, _look(sprite), "%s's snake wears it" % class_id)
	# Ice is near white itself, and wears its material all the same; bone and its own hot do not.
	var spares: float = _spelled_out("NEAR_WHITE", source).to_float()
	var ice_spares: float = _spelled_out("ICE_NEAR_WHITE", source).to_float()
	assert_string_contains(
		worn,
		"hero_material == %d ? ICE_NEAR_WHITE : NEAR_WHITE" % HeroMaterial.of(&"enforcer"),
		"for this kind alone"
	)
	var tone: DeepglowTone = Deepglow.of_class(&"enforcer")
	assert_between(_whiteness(tone.colour), spares, ice_spares, "its colour wears the ice")
	assert_gt(_whiteness(tone.hot), ice_spares, "its hot is left alone")
	assert_gt(_whiteness(Deepglow.colour(&"bone")), ice_spares, "and so is bone")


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
