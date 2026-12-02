extends "res://tests/support/hud_fixture.gd"
## Spec 155: a wind-up's glow and a hit's flash keep a Deepglow figure dark, as a status's tint
## does (spec 152). The glow is the figure's own colour, its lit pixels take the glow and the
## flash as ever, and its dark ones keep their brightness under the glow and grey under the flash.
##
## Each test builds a World on a seeded simulation (the starting four in Mossy Hollow) with the
## CombatEffects on it, both their _process off. Headless Godot draws nothing, so each test reads
## a figure's shader parameters and applies the shader's steps ([method _shaded], the lines
## [method _check_shader] finds in its source) to the pixels its parts draw.

const SEED: int = 1
const FRAME: float = 1.0 / 60.0
const KNIGHT: int = 1
const MAGE: int = 3
const AREA: StringName = &"mossy_hollow"
## Ids for monsters a test puts in the world itself.
const PUT_ID: int = 900
## An action to wind up, and its wind-up in ticks.
const ACTION: StringName = &"cinder_cleave"
const WIND_UP: int = 30
## The shader's lit tests ([code]ACTOR_LIT[/code], [code]OVERLAY_LIT[/code]).
const ACTOR_LIT: float = 0.5
const OVERLAY_LIT: float = 0.2
## The most a `fill` pixel may move under the glow (R2), and the share of a flash a dark pixel
## takes (R3).
const DARK_MOVE: float = 0.08
const DARK_FLASH: float = 0.08
## The glow's least and most, as on dev.
const GLOW_LOW: float = 0.25
const GLOW_HIGH: float = 0.6
## A burn's tint and its share, as on dev (palette `orange`).
const BURN: Color = Color("f77622")
const BURN_SHARE: float = 0.4
## R3: frames of a sixtieth of a second a hit's flash lasts on dev.
const FLASH_FRAMES: int = 5
## R5: the shaders written over the seeded fight of [method _fight_looks] on dev.
const DEV_LOOKS: int = 593
## R5: the frames of that fight, a tick each sixth.
const FIGHT_FRAMES: int = 3600
const FRAMES_PER_TICK: int = 6


func before_each() -> void:
	_sim = Simulation.new(SEED)
	_build_world()


# --- Helpers -------------------------------------------------------------------


## Monster [param monster_id] put in the world as fighter [param id], on the heroes' floor.
func _put_monster(monster_id: StringName, id: int) -> CharacterSprite:
	var def: MonsterDef = Content.monster(monster_id)
	var fighter: Combatant = Combatant.from_monster(def, 1, id)
	fighter.x = _sim.party.heroes[0].combatant().x + 3.0
	_world._add_monster(fighter, _world.feet_position(KNIGHT).y)
	return _world.character(id)


static func _look(sprite: CharacterSprite) -> ShaderMaterial:
	return rig_of(sprite).material as ShaderMaterial


## Fighter [param id] starts winding up [constant ACTION].
func _wind_up(id: int) -> void:
	var event := SimEvent.new(SimEvent.Kind.ABILITY_STARTED, _sim.tick, id, -1, WIND_UP, false)
	event.ability_id = ACTION
	_world.sim_event.emit(event)


## Fighter [param id] burning, its look handed to its shaders.
func _burn(id: int) -> void:
	var burn := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, _sim.tick, MAGE, id, 30, false)
	burn.status = AbilityEffect.Status.BURNING
	_world.sim_event.emit(burn)
	_fx.advance(FRAME)


## A number [param look] holds, 0 for one never set (an extra's flash).
static func _number(look: ShaderMaterial, parameter: StringName) -> float:
	var value: Variant = look.get_shader_parameter(parameter)
	if value == null:
		return 0.0
	var number: float = value
	return number


static func _flag(look: ShaderMaterial, parameter: StringName) -> bool:
	return look.get_shader_parameter(parameter) == true


static func _colour_of(look: ShaderMaterial, parameter: StringName) -> Color:
	return look.get_shader_parameter(parameter)


static func _brightest(colour: Color) -> float:
	return maxf(colour.r, maxf(colour.g, colour.b))


## tone() of the shader: toward [param to] at the pixel's own brightness.
static func _toned(colour: Color, to: Color, share: float) -> Color:
	var bright: float = _brightest(colour)
	return colour.lerp(Color(to.r * bright, to.g * bright, to.b * bright), share)


## The colour [param look]'s shader draws the sheet's [param colour] in: the tint, the glow and
## the flash of flash.gdshader's fragment, a hero's moving material left out.
static func _shaded(colour: Color, look: ShaderMaterial) -> Color:
	var overlay: bool = look.get_shader_parameter("material_overlay") == true
	var lit: bool = _brightest(colour) > (OVERLAY_LIT if overlay else ACTOR_LIT)
	var dark: bool = look.get_shader_parameter("keep_dark") == true and not lit
	var tint: Color = look.get_shader_parameter("tint")
	var tint_share: float = _number(look, "tint_share")
	var glow_colour: Color = look.get_shader_parameter("glow_color")
	var glow: float = _number(look, "glow")
	var white: float = _number(look, "flash")
	var shade: Color = Color(colour, 1.0)
	if dark:
		shade = _toned(shade, tint, tint_share)
		shade = _toned(shade, glow_colour, glow)
		white *= DARK_FLASH
	else:
		shade = shade.lerp(Color(tint, 1.0), tint_share)
		shade = shade.lerp(Color(glow_colour, 1.0), glow)
	return shade.lerp(Color.WHITE, white)


static func _move(from: Color, to: Color) -> float:
	return maxf(absf(to.r - from.r), maxf(absf(to.g - from.g), absf(to.b - from.b)))


## Every opaque pixel [param sprite]'s parts draw, as its sheet has it.
static func _sheet_pixels(sprite: CharacterSprite) -> Array[Color]:
	var found: Array[Color] = []
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		var atlas: AtlasTexture = part.texture as AtlasTexture
		if atlas == null:
			continue
		var image: Image = SpriteBounds.image_of(atlas.atlas).get_region(Rect2i(atlas.region))
		for y: int in image.get_height():
			for x: int in image.get_width():
				var colour: Color = image.get_pixel(x, y)
				if colour.a >= 0.5:
					found.append(Color(colour, 1.0))
	return found


func _check_shader() -> void:
	var source: String = CharacterSprite.FLASH_SHADER.code
	var lines: PackedStringArray = [
		"bool lit = is_lit(shade);",
		"worn(shade",
		"float white = flash;",
		"if (keep_dark && !lit) {",
		"shade = tone(shade, tint.rgb, tint_share);",
		"shade = tone(shade, glow_color.rgb, glow);",
		"white *= DARK_FLASH;",
		"} else {",
		"shade = mix(shade, tint.rgb, tint_share);",
		"shade = mix(shade, glow_color.rgb, glow);",
		"COLOR = vec4(mix(shade, vec3(1.0), white), COLOR.a);",
	]
	assert_true(source.contains("const float DARK_FLASH = 0.08;"), "0.08 of the flash")
	assert_true(source.contains("const float ACTOR_LIT = 0.5;"), "lit above half")
	assert_true(source.contains("material_overlay ? OVERLAY_LIT : ACTOR_LIT"), "the one lit test")
	var at: int = 0
	for line: String in lines:
		var found: int = source.find(line, at)
		assert_gt(found, -1, "the shader has '%s' after the line before it" % line)
		at = maxi(found, at)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_wind_up_glows_in_its_own_colour() -> void:
	assert_eq(_sim.expedition.place, AREA, "the fight is in Mossy Hollow")
	var slime: int = -1
	for id: int in _world._monsters:
		if _world._monsters[id].def_id == &"slime" and _world.character(id) != null:
			slime = id
	if slime == -1:
		_put_monster(&"slime", PUT_ID + 2)
		slime = PUT_ID + 2
	_put_monster(&"skeleton", PUT_ID + 1)
	var rows: Array = [
		[KNIGHT, Deepglow.of_class(&"knight").hot, "a Knight"],
		[MAGE, Deepglow.of_class(&"mage").hot, "a Mage"],
		[slime, Deepglow.of_area(AREA).hot, "a slime in Mossy Hollow"],
		[PUT_ID + 1, Palette.color(&"yellow"), "a skeleton, on an old sheet"],
	]
	for row: Array in rows:
		var id: int = row[0]
		var label: String = row[2]
		var sprite: CharacterSprite = _world.character(id)
		assert_not_null(sprite, label)
		if sprite == null:
			continue
		_wind_up(id)
		assert_true(_fx.ability_effects.is_glowing(id), "%s winds up" % label)
		var look: ShaderMaterial = _look(sprite)
		var colour: Color = look.get_shader_parameter("glow_color")
		assert_eq(colour.to_html(false), (row[1] as Color).to_html(false), "%s's glow" % label)
		var least: float = 1.0
		var most: float = 0.0
		var others: int = 0
		for frame: int in 20:
			_fx.advance(FRAME)
			least = minf(least, _number(look, "glow"))
			most = maxf(most, _number(look, "glow"))
			others += 0 if _colour_of(look, "glow_color") == row[1] else 1
		assert_gte(least, GLOW_LOW - 0.001, "%s: no less than today's least" % label)
		assert_lte(most, GLOW_HIGH + 0.001, "%s: no more than today's most" % label)
		assert_gt(most, least, "%s: it pulses" % label)
		assert_eq(others, 0, "%s: in that colour while it lasts" % label)


# --- R2 ------------------------------------------------------------------------


func test_r2_the_glow_keeps_a_figure_dark() -> void:
	_check_shader()
	var king: CharacterSprite = _put_monster(&"slime_king", PUT_ID)
	var skeleton: CharacterSprite = _put_monster(&"skeleton", PUT_ID + 1)
	var rows: Array = [
		[KNIGHT, true, "the Knight"],
		[PUT_ID, true, "the Slime King"],
		[PUT_ID + 1, false, "the skeleton"]
	]
	assert_true(king.is_deepglow() and not skeleton.is_deepglow(), "the sheets as expected")
	var fill: Color = Deepglow.colour(&"fill")
	for row: Array in rows:
		var id: int = row[0]
		var dark: bool = row[1]
		var label: String = row[2]
		var sprite: CharacterSprite = _world.character(id)
		_wind_up(id)
		var look: ShaderMaterial = _look(sprite)
		var glow_colour: Color = look.get_shader_parameter("glow_color")
		sprite.set_glow(glow_colour, GLOW_HIGH)
		assert_eq(_flag(look, "keep_dark"), dark, "%s keeps dark" % label)
		var fills: int = 0
		var lit: int = 0
		var off: int = 0
		var far: float = 0.0
		for colour: Color in _sheet_pixels(sprite):
			var shown: Color = _shaded(colour, look)
			if _brightest(colour) > ACTOR_LIT or not dark:
				lit += 1
				if not shown.is_equal_approx(colour.lerp(glow_colour, GLOW_HIGH)):
					off += 1
				if not dark:
					far = maxf(far, _move(colour, shown))
			elif colour.to_html(false) == fill.to_html(false):
				fills += 1
				far = maxf(far, _move(colour, shown))
		assert_gt(lit, 0, "%s has pixels the glow lights" % label)
		assert_eq(off, 0, "%s: a lit pixel moves toward the glow by its amount" % label)
		if dark:
			assert_gt(fills, 0, "%s has fill pixels" % label)
			assert_lte(far, DARK_MOVE, "%s: fill stays within %s of fill" % [label, DARK_MOVE])
		else:
			assert_gt(far, DARK_MOVE, "%s: an old sheet glows as today" % label)


# --- R3 ------------------------------------------------------------------------


## The rim's pixels of [param sprite]: those its rimmed parts draw that its sheet does not.
static func _rim_pixels(sprite: CharacterSprite) -> Array[Color]:
	var found: Array[Color] = []
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		var rimmed: AtlasTexture = part.texture as AtlasTexture
		var drawn: AtlasTexture = sprite._sheet.part(StringName(part.name)) as AtlasTexture
		if rimmed == null or drawn == null or rimmed.atlas == drawn.atlas:
			continue
		var image: Image = SpriteBounds.image_of(rimmed.atlas).get_region(Rect2i(rimmed.region))
		var sheet: Image = SpriteBounds.image_of(drawn.atlas).get_region(Rect2i(drawn.region))
		for y: int in image.get_height():
			for x: int in image.get_width():
				var colour: Color = image.get_pixel(x, y)
				if colour.a >= 0.5 and not colour.is_equal_approx(sheet.get_pixel(x, y)):
					found.append(Color(colour, 1.0))
	return found


## Checks that a rim pixel and a `mid` pixel of [param sprite] are dark and move 0.08 of the flash
## [param look] holds toward white, as `fill` does.
func _check_rim_and_mid(sprite: CharacterSprite, look: ShaderMaterial) -> void:
	var rims: Array[Color] = _rim_pixels(sprite)
	var mid: Color = Deepglow.colour(&"mid")
	var mids: Array[Color] = []
	for colour: Color in _sheet_pixels(sprite):
		if colour.to_html(false) == mid.to_html(false):
			mids.append(colour)
	assert_gt(rims.size(), 0, "the Knight has rim pixels")
	assert_gt(mids.size(), 0, "the Knight has mid pixels")
	var off: int = 0
	for colour: Color in rims + mids:
		assert_lte(_brightest(colour), ACTOR_LIT, "%s is dark" % colour)
		if not _shaded(colour, look).is_equal_approx(colour.lerp(Color.WHITE, DARK_FLASH)):
			off += 1
	assert_eq(off, 0, "the rim and mid move 0.08 of the flash, as fill does")


func test_r3_a_flash_keeps_a_figure_dark() -> void:
	_check_shader()
	var skeleton: CharacterSprite = _put_monster(&"skeleton", PUT_ID + 1)
	var fill: Color = Deepglow.colour(&"fill")
	for sprite: CharacterSprite in [_world.character(KNIGHT), skeleton]:
		var dark: bool = sprite.is_deepglow()
		var label: String = "the Knight" if dark else "the skeleton"
		var look: ShaderMaterial = _look(sprite)
		sprite.play_hit()
		assert_eq(_number(look, "flash"), 1.0, "%s flashes" % label)
		var whites: int = 0
		var fills: int = 0
		var off: int = 0
		for colour: Color in _sheet_pixels(sprite):
			var shown: Color = _shaded(colour, look)
			if _brightest(colour) > ACTOR_LIT or not dark:
				whites += 1
				if not shown.is_equal_approx(Color.WHITE):
					off += 1
			elif colour.to_html(false) == fill.to_html(false):
				fills += 1
				if not shown.is_equal_approx(fill.lerp(Color.WHITE, DARK_FLASH)):
					off += 1
		assert_gt(whites, 0, "%s has pixels that turn white" % label)
		assert_true(fills > 0 or not dark, "%s has fill pixels" % label)
		assert_eq(off, 0, "%s: lit white, fill 0.08 of the way" % label)
		if dark:
			_check_rim_and_mid(sprite, look)
		var frames: int = 0
		while _number(look, "flash") == 1.0 and frames < 60:
			sprite.advance(FRAME)
			frames += 1
		assert_eq(frames, FLASH_FRAMES, "%s's flash ends when it does on dev" % label)
		assert_eq(_number(look, "flash"), 0.0, "%s: and is gone" % label)


# --- R4 ------------------------------------------------------------------------


func test_r4_ribbon_and_extras_follow() -> void:
	var knight: CharacterSprite = _world.character(KNIGHT)
	var cloth: ShaderMaterial = knight._cloth_look
	assert_not_null(cloth, "the Knight trails a ribbon")
	var extras: Array[ShaderMaterial] = []
	var drawn: PackedColorArray = [Deepglow.colour(&"fill"), Deepglow.colour(&"mid")]
	for child: Node in knight.get_children():
		if child is HeroSparks:
			extras.append((child as HeroSparks).material as ShaderMaterial)
		if child is HeroCloth:
			drawn.append_array((child as HeroCloth)._colours)
			drawn.append_array((child as HeroCloth)._under)
	assert_gt(extras.size(), 0, "the Knight has extras")
	var tone: DeepglowTone = Deepglow.of_class(&"knight")
	drawn.append_array(PackedColorArray([tone.colour, tone.hot, tone.dim]))
	_burn(KNIGHT)
	_wind_up(KNIGHT)
	var glow_colour: Color = _look(knight).get_shader_parameter("glow_color")
	knight.set_glow(glow_colour, GLOW_HIGH)
	knight.play_hit()
	var looks: Array[ShaderMaterial] = [_look(knight), cloth]
	looks.append_array(extras)
	var darks: int = 0
	for look: ShaderMaterial in looks:
		assert_true(_flag(look, "keep_dark"), "it has the keep-dark flag")
		assert_eq(_colour_of(look, "tint"), BURN, "it burns with the figure")
		assert_almost_eq(_number(look, "tint_share"), BURN_SHARE, 0.001, "as far")
		assert_eq(_number(look, "glow"), GLOW_HIGH, "it glows with the figure")
		var overlay: bool = look.get_shader_parameter("material_overlay") == true
		var white: float = _number(look, "flash")
		for colour: Color in drawn:
			if colour.a <= 0.0 or _brightest(colour) > (OVERLAY_LIT if overlay else ACTOR_LIT):
				continue
			darks += 1
			var shown: Color = _shaded(colour, look)
			var grey: float = lerpf(_brightest(colour), 1.0, white * DARK_FLASH)
			assert_lte(_brightest(shown), grey + 0.001, "a dark %s is not washed" % colour)
	assert_gt(darks, 0, "dark pixels were checked")
	assert_eq(_number(cloth, "flash"), 1.0, "the ribbon flashes with the figure")


# --- R5 ------------------------------------------------------------------------


## The shaders written over a seeded fight of FIGHT_FRAMES frames, every figure's counted.
func _fight_looks() -> int:
	var seen: Dictionary[int, int] = {}
	for frame: int in FIGHT_FRAMES:
		_frame(1 if frame % FRAMES_PER_TICK == 0 else 0, FRAME)
		_fx.advance(FRAME)
		var ids: Array[int] = [1, 2, 3, 4]
		ids.append_array(_world._monsters.keys())
		for id: int in ids:
			var sprite: CharacterSprite = _world.character(id)
			if sprite != null:
				seen[sprite.get_instance_id()] = sprite.looks_set
	var total: int = 0
	for count: int in seen.values():
		total += count
	return total


## The body of the function [param function] in [param source], up to the next function.
static func _body(source: String, function: String) -> String:
	var at: int = source.find("\nfunc %s(" % function)
	if at == -1:
		return ""
	var end: int = source.find("\nfunc ", at + 1)
	return source.substr(at, (end if end != -1 else source.length()) - at)


func test_r5_nothing_set_while_quiet() -> void:
	var looks: int = _fight_looks()
	gut.p("R5: %d shaders written" % looks)
	assert_gt(looks, 0, "the fight wrote looks")
	assert_lte(looks, DEV_LOOKS, "no more than on dev")
	var path: String = (AbilityEffects as Script).resource_path
	var source: String = FileAccess.get_file_as_string(path)
	for function: String in ["_light", "_advance_glows", "_stop_glow"]:
		var body: String = _body(source, function)
		assert_ne(body, "", "%s is in %s" % [function, path])
		assert_false(body.contains("Palette.color"), "%s looks no colour up by name" % function)
		assert_false(body.contains("Deepglow.of_"), "%s looks no tone up" % function)
		assert_false(body.contains("hit_colours"), "%s fetches no kit" % function)
