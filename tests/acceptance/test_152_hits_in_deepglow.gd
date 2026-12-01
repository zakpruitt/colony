extends "res://tests/support/hud_fixture.gd"
## Spec 152: what a hit does in Deepglow. A status keeps a dark figure dark, a hit's sparks and a
## heal's sparkles are the striker's colours, a heavy blow does not cover an ability a class's
## drawer draws, and a Deepglow monster bursts in its own colours and the area's.
##
## Each test builds a World on a seeded simulation (the starting four in Mossy Hollow) with the
## CombatEffects on it, both their _process off, feeds events through World.sim_event and steps
## the effects with advance, reading each effect's own fields. Headless Godot draws nothing, so
## R1 applies the figure's shader's tint step (the lines it asserts in the shader's source) to
## every pixel the figure's parts draw.

const SEED: int = 1
const FRAME: float = 1.0 / 60.0
const KNIGHT: int = 1
const ROGUE: int = 2
const MAGE: int = 3
const CLERIC: int = 4
const AREA: StringName = &"mossy_hollow"
## Ids for monsters a test puts in the world itself.
const PUT_ID: int = 900
## The shader's lit test ([code]ACTOR_LIT[/code]) and the most a dark pixel may move (R1).
const ACTOR_LIT: float = 0.5
const DARK_MOVE: float = 0.08
## A burn's tint and its share on a lit pixel, as the game has them on dev (palette `orange`).
const BURN: Color = Color("f77622")
const BURN_SHARE: float = 0.4
## R6: the combat and ability particles the seeded fight of [method _fight_particles] made on
## dev before this spec.
const DEV_PARTICLES: int = 1429
## R6: the frames of that fight, a tick each sixth.
const FIGHT_FRAMES: int = 3600
const FRAMES_PER_TICK: int = 6


func before_each() -> void:
	_sim = Simulation.new(SEED)
	_build_world()


# --- Helpers -------------------------------------------------------------------


## A fresh event of [param kind], as the simulation would report it now.
func _tell_event(
	kind: SimEvent.Kind,
	source: int = -1,
	target: int = -1,
	amount: int = 0,
	flag: bool = false,
	ability: StringName = &""
) -> SimEvent:
	var event := SimEvent.new(kind, _sim.tick, source, target, amount, flag)
	event.ability_id = ability
	_world.sim_event.emit(event)
	return event


func _step_effects(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		_fx.advance(minf(FRAME, left))
		left -= FRAME


func _particles(kind: StringName) -> Array[FxParticle]:
	var found: Array[FxParticle] = []
	for particle: FxParticle in _fx.particles():
		if particle.kind == kind:
			found.append(particle)
	return found


func _heavies() -> Array[FxParticle]:
	var found: Array[FxParticle] = []
	for particle: FxParticle in _fx.ability_effects.all_particles():
		if particle.kind == &"heavy":
			found.append(particle)
	return found


func _rings() -> Array[FxRing]:
	var found: Array[FxRing] = []
	found.assign(_world.fx.nodes(CombatEffects.RING_BUDGET))
	return found


## Monster [param monster_id] put in the world as fighter [param id], on the heroes' floor.
func _put(monster_id: StringName, id: int) -> CharacterSprite:
	var def: MonsterDef = Content.monster(monster_id)
	var fighter: Combatant = Combatant.from_monster(def, 1, id)
	fighter.x = _sim.party.heroes[0].combatant().x + 3.0
	_world._add_monster(fighter, _world.feet_position(KNIGHT).y)
	return _world.character(id)


## A shown monster drawn from [param monster_id]'s sheet, or one put in the world.
func _shown_monster(monster_id: StringName) -> int:
	for id: int in _world._monsters:
		if _world._monsters[id].def_id == monster_id and _world.character(id) != null:
			return id
	_put(monster_id, PUT_ID + 50)
	return PUT_ID + 50


## The colours of [param colours] as html, to test a colour against.
static func _html(colours: Array[Color]) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for colour: Color in colours:
		found[colour.to_html(false)] = true
	return found


static func _tone_colours(tone: DeepglowTone) -> Array[Color]:
	return [tone.colour, tone.hot, tone.dim]


## Every opaque colour of the sheet [param sprite] is drawn from, read from its PNG.
func _sheet_colours(sprite: CharacterSprite) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for colour: Color in CombatEffects.sheet_colors(SpriteBounds.sheet_of(sprite)):
		found[colour.to_html(false)] = true
	return found


## The colour the figure's shader draws [param colour] in under a status's [param tint] at
## [param share], on a figure that keeps dark ([param dark]) or not: the tint step of
## flash.gdshader's fragment, whose lines [method _check_shader] finds in its source.
static func _tinted(colour: Color, tint: Color, share: float, dark: bool) -> Color:
	var bright: float = maxf(colour.r, maxf(colour.g, colour.b))
	var to: Color = tint
	if dark and bright <= ACTOR_LIT:
		to = Color(tint.r * bright, tint.g * bright, tint.b * bright)  # tone()
	return Color(
		lerpf(colour.r, to.r, share), lerpf(colour.g, to.g, share), lerpf(colour.b, to.b, share)
	)


func _check_shader() -> void:
	var source: String = CharacterSprite.FLASH_SHADER.code
	assert_string_contains(source, "uniform bool keep_dark", "the shader is told a figure is dark")
	assert_string_contains(source, "const float ACTOR_LIT = 0.5;", "lit above half")
	assert_string_contains(source, "bool lit = is_lit(shade);", "the sheet's pixel, lit or not")
	assert_string_contains(source, "if (keep_dark && !lit) {", "a dark one on a dark figure")
	assert_string_contains(source, "shade = tone(shade, tint.rgb, tint_share);", "keeps its light")
	assert_string_contains(source, "shade = mix(shade, tint.rgb, tint_share);", "a lit one as ever")
	assert_string_contains(source, "material_overlay ? OVERLAY_LIT : ACTOR_LIT", "the one test")
	assert_string_contains(
		source,
		"return mix(colour, to * max(colour.r, max(colour.g, colour.b)), share);",
		"tone() keeps a pixel's brightest channel"
	)
	var lit_at: int = source.find("bool lit = is_lit(shade);")
	var worn_at: int = source.find("worn(shade")
	assert_gt(worn_at, -1, "the material is worn")
	assert_lt(lit_at, worn_at, "lit is read on the sheet's pixel, before the material")


## Fighter [param id] burning, its look handed to its shader; that shader.
func _burning(id: int) -> ShaderMaterial:
	var burn := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, _sim.tick, MAGE, id, 30, false)
	burn.status = AbilityEffect.Status.BURNING
	_world.sim_event.emit(burn)
	_step_effects(FRAME)
	return rig_of(_world.character(id)).material as ShaderMaterial


## Checks every pixel [param sprite]'s parts draw under its burning [param look]: on a figure
## that keeps dark, each `fill` pixel within DARK_MOVE of `fill` and each lit one moved toward
## the tint by the status's share; on one that does not, every pixel washed by that share, its
## dark ones further than DARK_MOVE.
func _check_burn(sprite: CharacterSprite, look: ShaderMaterial, dark: bool, label: String) -> void:
	var tint: Color = look.get_shader_parameter("tint")
	var share: float = look.get_shader_parameter("tint_share")
	assert_eq(tint.to_html(false), BURN.to_html(false), "%s: a burn's colour" % label)
	assert_almost_eq(share, BURN_SHARE, 0.001, "%s: a burn's share" % label)
	var keeps: bool = look.get_shader_parameter("keep_dark") == true
	assert_eq(keeps, dark, "%s keeps dark" % label)
	var fill: Color = Deepglow.colour(&"fill")
	var fills: int = 0
	var lit: int = 0
	var far: float = 0.0
	var off: int = 0
	var darks: int = 0
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		var atlas: AtlasTexture = part.texture as AtlasTexture
		if atlas == null:
			continue
		var image: Image = SpriteBounds.image_of(atlas.atlas).get_region(Rect2i(atlas.region))
		for y: int in image.get_height():
			for x: int in image.get_width():
				var colour: Color = image.get_pixel(x, y)
				if colour.a < 0.5:
					continue
				var shown: Color = _tinted(colour, tint, share, dark)
				var washed: Color = colour.lerp(BURN, BURN_SHARE)
				if maxf(colour.r, maxf(colour.g, colour.b)) > ACTOR_LIT:
					lit += 1
					if not shown.is_equal_approx(Color(washed, 1.0)):
						off += 1
					continue
				darks += 1
				var move: float = maxf(
					absf(shown.r - colour.r),
					maxf(absf(shown.g - colour.g), absf(shown.b - colour.b))
				)
				if not dark:
					far = maxf(far, move)
					if not shown.is_equal_approx(Color(washed, 1.0)):
						off += 1
				elif colour.to_html(false) == fill.to_html(false):
					fills += 1
					far = maxf(far, move)
	assert_true(fills > 0 or not dark, "%s has fill pixels" % label)
	assert_gt(darks, 0, "%s has dark pixels" % label)
	assert_gt(lit, 0, "%s has lit pixels" % label)
	assert_eq(off, 0, "%s: a lit pixel moves by today's share" % label)
	if dark:
		assert_lte(far, DARK_MOVE, "%s: fill stays within %s of fill" % [label, DARK_MOVE])
	else:
		assert_gt(far, DARK_MOVE, "%s: an old sheet is washed as today" % label)


## Every combat and ability particle a seeded fight of FIGHT_FRAMES frames makes, and how many
## monsters died in it.
func _fight_particles() -> Vector2i:
	var seen: Dictionary[int, bool] = {}
	var deaths: Array[int] = [0]
	_world.sim_event.connect(
		func(event: SimEvent) -> void:
			if event.kind == SimEvent.Kind.DIED and event.source_id >= Expedition.FIRST_MONSTER_ID:
				deaths[0] += 1
	)
	for frame: int in FIGHT_FRAMES:
		_frame(1 if frame % FRAMES_PER_TICK == 0 else 0, FRAME)
		_fx.advance(FRAME)
		for budget: StringName in [&"combat", &"ability"]:
			for node: Node2D in _world.fx.nodes(budget):
				seen[node.get_instance_id()] = true
	return Vector2i(seen.size(), deaths[0])


# --- R1 ------------------------------------------------------------------------


func test_r1_a_status_keeps_a_figure_dark() -> void:
	_check_shader()
	var knight: CharacterSprite = _world.character(KNIGHT)
	assert_true(knight.is_deepglow(), "the Knight is on a Deepglow sheet")
	_check_burn(knight, _burning(KNIGHT), true, "the Knight")
	var king: CharacterSprite = _put(&"slime_king", PUT_ID)
	assert_true(king.is_deepglow(), "the Slime King is on a Deepglow sheet")
	_check_burn(king, _burning(PUT_ID), true, "the Slime King")
	var skeleton: CharacterSprite = _put(&"skeleton", PUT_ID + 1)
	assert_false(skeleton.is_deepglow(), "the skeleton is on an old sheet")
	_check_burn(skeleton, _burning(PUT_ID + 1), false, "the skeleton")


# --- R2 ------------------------------------------------------------------------


func test_r2_sparks_are_the_strikers() -> void:
	assert_eq(_sim.expedition.place, AREA, "the fight is in Mossy Hollow")
	var monster: int = _monster()
	assert_ne(monster, -1, "the world shows a monster")
	var white: Color = Deepglow.colour(&"white")
	var rows: Array = [
		[KNIGHT, false, _tone_colours(Deepglow.of_class(&"knight")), "a Knight's hit"],
		[ROGUE, false, _tone_colours(Deepglow.of_class(&"rogue")), "a Rogue's hit"],
		[KNIGHT, true, [Deepglow.of_class(&"knight").hot, white] as Array[Color], "a crit"],
	]
	var area: DeepglowTone = Deepglow.of_area(AREA)
	for row: Array in rows:
		var from: int = row[0]
		var crit: bool = row[1]
		var allowed: Dictionary[String, bool] = _html(row[2] as Array[Color])
		var label: String = row[3]
		_hit_and_check(from, monster, crit, allowed, label)
	var on_hero: Array[Color] = [area.colour, area.hot]
	_hit_and_check(monster, KNIGHT, false, _html(on_hero), "a slime's hit on a hero")


func _hit_and_check(
	from: int, target: int, crit: bool, allowed: Dictionary[String, bool], label: String
) -> void:
	_step_effects(1.0)
	_tell_event(SimEvent.Kind.HIT, from, target, 6, crit)
	var sparks: Array[FxParticle] = _particles(&"spark")
	if crit:
		assert_between(
			sparks.size(), CombatEffects.CRIT_SPARKS_MIN, CombatEffects.CRIT_SPARKS_MAX, label
		)
	else:
		assert_between(sparks.size(), CombatEffects.SPARKS_MIN, CombatEffects.SPARKS_MAX, label)
	var kinds: Dictionary[String, bool] = {}
	for spark: FxParticle in sparks:
		var html: String = spark.color.to_html(false)
		assert_true(allowed.has(html), "%s: spark %s is the striker's" % [label, html])
		kinds[html] = true
	assert_eq(kinds.size(), allowed.size(), "%s: in each of its colours" % label)
	var flashes: Array[FxParticle] = _particles(&"flash")
	assert_eq(flashes.size(), 1, "%s: one flash at the impact" % label)
	if flashes.size() == 1:
		var html: String = flashes[0].color.to_html(false)
		assert_true(allowed.has(html), "%s: its flash %s is the striker's" % [label, html])


# --- R3 ------------------------------------------------------------------------


func test_r3_no_white_square_on_a_drawn_ability() -> void:
	var monster: int = _monster()
	assert_true(_world.class_drawers.takes(KnightDrawer.CLEAVE), "the Knight's drawer draws it")
	_tell_event(SimEvent.Kind.ABILITY_USED, KNIGHT, monster, 0, false, KnightDrawer.CLEAVE)
	_tell_event(SimEvent.Kind.HIT, KNIGHT, monster, 40)
	assert_eq(_heavies().size(), 0, "Cinder Cleave's blow makes no heavy particle")
	_step_effects(1.0)
	assert_true(AbilityEffects.is_heavy(Content.ability(KnightDrawer.SKYFALL)), "a heavy blow")
	_tell_event(SimEvent.Kind.ABILITY_USED, KNIGHT, monster, 0, false, KnightDrawer.SKYFALL)
	_tell_event(SimEvent.Kind.HIT, KNIGHT, monster, 40)
	assert_eq(_heavies().size(), 0, "nor does Skyfall's, the Knight's drawer's too")
	_step_effects(1.0)
	const COMET: StringName = &"comet_fall"
	assert_false(_world.class_drawers.takes(COMET), "no drawer takes the Mage's Comet Fall")
	assert_true(AbilityEffects.is_heavy(Content.ability(COMET)), "a heavy blow")
	_tell_event(SimEvent.Kind.ABILITY_USED, MAGE, monster, 0, false, COMET)
	_tell_event(SimEvent.Kind.HIT, MAGE, monster, 40)
	var heavies: Array[FxParticle] = _heavies()
	assert_eq(heavies.size(), AbilityEffects.HEAVY_SHARDS + 1, "a flash and its shards")
	var mage: DeepglowTone = Deepglow.of_class(&"mage")
	var white: String = Deepglow.colour(&"white").to_html(false)
	var allowed: Dictionary[String, bool] = _html(_tone_colours(mage))
	allowed[white] = true
	var whites: int = 0
	var flash: FxParticle = null
	for particle: FxParticle in heavies:
		if particle.size == AbilityEffects.HEAVY_FLASH:
			flash = particle
			continue
		var html: String = particle.color.to_html(false)
		assert_true(allowed.has(html), "a shard in the Mage's colours or white, not %s" % html)
		whites += 1 if html == white else 0
	assert_not_null(flash, "the flash")
	if flash != null:
		assert_eq(flash.color, mage.hot, "the flash in the Mage's hot")
	assert_gt(whites, 0, "white among the shards")
	assert_lte(whites, ceili(AbilityEffects.HEAVY_SHARDS / 4.0), "a quarter of them at most")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_heals_sparkles_are_the_healers() -> void:
	var white: Color = Deepglow.colour(&"white")
	var green: String = Palette.color(&"green").to_html(false)
	var cleric: Array[Color] = [Deepglow.of_class(&"cleric").colour, white]
	var area: Array[Color] = [Deepglow.of_area(AREA).colour, white]
	var rows: Array = [[CLERIC, cleric, "a Cleric's heal"], [-1, area, "a rest's heal"]]
	for row: Array in rows:
		_step_effects(1.0)
		var allowed: Dictionary[String, bool] = _html(row[1] as Array[Color])
		var label: String = row[2]
		_tell_event(SimEvent.Kind.HEALED, row[0] as int, KNIGHT, 9)
		var sparkles: Array[FxParticle] = _particles(&"sparkle")
		assert_eq(sparkles.size(), 6, "%s: six sparkles, as today" % label)
		var kinds: Dictionary[String, bool] = {}
		for sparkle: FxParticle in sparkles:
			var html: String = sparkle.color.to_html(false)
			assert_ne(html, green, "%s: no green" % label)
			assert_true(allowed.has(html), "%s: %s is the healer's or white" % [label, html])
			kinds[html] = true
		assert_eq(kinds.size(), 2, "%s: its colour and white" % label)


# --- R5 ------------------------------------------------------------------------


func test_r5_a_burst_in_the_areas_colours() -> void:
	var area: DeepglowTone = Deepglow.of_area(AREA)
	var light: Dictionary[String, bool] = _html([area.colour, area.hot] as Array[Color])
	var slime: int = _shown_monster(&"slime")
	var sprite: CharacterSprite = _world.character(slime)
	assert_true(sprite.is_deepglow(), "the slime is on a Deepglow sheet")
	var sheet: Dictionary[String, bool] = _sheet_colours(sprite)
	var feet: Vector2 = sprite.position
	var width: float = SpriteBounds.half_width(sprite)
	_tell_event(SimEvent.Kind.DIED, slime)
	var bits: Array[FxParticle] = _particles(&"burst")
	assert_between(bits.size(), CombatEffects.BURST_MIN, CombatEffects.BURST_MAX, "as many")
	var lit: int = 0
	for bit: FxParticle in bits:
		var html: String = bit.color.to_html(false)
		if light.has(html):
			lit += 1
		else:
			assert_true(sheet.has(html), "%s is the slime's own" % html)
	assert_gte(lit * 3, bits.size(), "a third of the pieces in the area's light or hot")
	var puffs: Array[FxParticle] = _particles(&"puff")
	assert_eq(puffs.size(), 1, "a puff")
	if puffs.size() == 1:
		assert_eq(puffs[0].color, area.dim, "in the area's dim")
	var rings: Array[FxRing] = _rings()
	assert_eq(rings.size(), 1, "one ring")
	if rings.size() == 1:
		var ring: FxRing = rings[0]
		assert_eq(ring.color, area.colour, "in the area's light")
		assert_lt(ring.position.y, feet.y - 1.0, "from its middle")
		assert_almost_eq(ring.position.x, feet.x, 1.0, "over it")
		assert_almost_eq(ring.reach, width, 0.5, "to its own width")
		_step_effects(0.24)
		assert_true(_rings().has(ring), "opening")
		assert_almost_eq(ring.radius(), width, 0.5, "to its width")
		_step_effects(0.03)
		assert_false(_rings().has(ring), "and gone by 0.25 s")
	assert_eq(_fx.ability_effects.rings().size(), 0, "no ability's ring: a budget of its own")

	_step_effects(2.0)
	var king: CharacterSprite = _put(&"slime_king", PUT_ID)
	assert_true(king.is_deepglow(), "the Slime King is on a Deepglow sheet")
	var king_sheet: Dictionary[String, bool] = _sheet_colours(king)
	var king_middle: float = (
		king.position.y - roundf(SpriteBounds.canvas_height(king) * 0.45 + SpriteBounds.hover(king))
	)
	_fx._guardian_death(king, _fx.hit_colours.body(&"slime_king", king))
	var seen_rings: Dictionary[int, Vector2] = {}
	var seen_bits: Dictionary[int, String] = {}
	for i: int in 90:
		for ring: FxRing in _rings():
			seen_rings[ring.get_instance_id()] = ring.position
		for bit: FxParticle in _particles(&"guardian"):
			seen_bits[bit.get_instance_id()] = bit.color.to_html(false)
		_step_effects(FRAME)
	assert_eq(seen_rings.size(), 3, "a ring a wave")
	for at: Vector2 in seen_rings.values():
		assert_almost_eq(at.x, king.position.x, 1.0, "each wave's ring from its middle")
		assert_almost_eq(at.y, king_middle, 1.0, "each wave's ring from its middle")
	assert_eq(_fx.ability_effects.rings().size(), 0, "none of them an ability's")
	var king_lit: int = 0
	for html: String in seen_bits.values():
		if light.has(html):
			king_lit += 1
		else:
			assert_true(king_sheet.has(html), "%s is the Slime King's own" % html)
	assert_gte(king_lit * 3, seen_bits.size(), "a third of its pieces in the area's light")

	_step_effects(2.0)
	var skeleton: CharacterSprite = _put(&"skeleton", PUT_ID + 1)
	var bones: Dictionary[String, bool] = _sheet_colours(skeleton)
	_tell_event(SimEvent.Kind.DIED, PUT_ID + 1)
	for bit: FxParticle in _particles(&"burst"):
		assert_true(bones.has(bit.color.to_html(false)), "a skeleton bursts in its own colours")
	var puff: Array[FxParticle] = _particles(&"puff")
	assert_eq(puff.size(), 1, "a puff")
	if puff.size() == 1:
		assert_eq(puff[0].color, Palette.color(&"silver"), "in silver, as on dev")
	assert_eq(_rings().size(), 0, "and no ring")


# --- R6 ------------------------------------------------------------------------


func test_r6_no_more_particles_and_nothing_left() -> void:
	var fight: Vector2i = _fight_particles()
	gut.p("R6: %d particles, %d deaths" % [fight.x, fight.y])
	assert_gt(fight.y, 0, "monsters died in the fight")
	assert_gt(fight.x, 0, "it made particles")
	assert_lte(fight.x, DEV_PARTICLES, "no more than on dev")
	for frame: int in 180:
		_frame(0, FRAME)
		_fx.advance(FRAME)
	assert_eq(_world.effects_layer.get_child_count(), 0, "the effects layer is empty")
