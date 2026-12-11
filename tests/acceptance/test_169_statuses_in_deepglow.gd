extends "res://tests/unit/abilities_on_screen_test_base.gd"
## Spec 169: statuses in Deepglow, and a shield that follows its wearer. One [HitColours] answers
## for the marks, the hits and the abilities; a status's wash and motes are Deepglow colours; the
## wash keeps a dark figure dark; and a ward is drawn where its wearer's body is drawn.
##
## Each test builds a World on a seeded simulation with the CombatEffects on it, every _process
## off (spec 056's rig). Headless Godot draws nothing, but still calls _draw: R2 and R4 read the
## pixels [StatusMarks] recorded painting, and R3 applies the figure's shader's tint step to the
## pixels its parts draw, as spec 155's test reads a flash.

## A monster on a Deepglow sheet the tests put in the world, and its id there.
const DEEP_MONSTER: StringName = &"slime_king"
const PUT_ID: int = 990_000
## The shader's lit test ([code]ACTOR_LIT[/code]) and the most a dark pixel may move under a
## status's wash (spec 152's).
const ACTOR_LIT: float = 0.5
const DARK_MOVE: float = 0.08
## R2: the wash of each status, and the colours of its motes, by Deepglow name.
const WASHES: Dictionary[int, StringName] = {
	AbilityEffect.Status.BURNING: &"ember",
	AbilityEffect.Status.BLEEDING: &"rogue",
	AbilityEffect.Status.CHILLED: &"mage_hot",
}
const MOTES: Dictionary[int, Array] = {
	AbilityEffect.Status.BURNING: [&"ember", &"ember_hot", &"white"],
	AbilityEffect.Status.BLEEDING: [&"rogue", &"rogue_dim", &"rogue"],
	AbilityEffect.Status.CHILLED: [&"mage", &"white", &"mage_hot"],
	AbilityEffect.Status.MENDING: [&"knight", &"white", &"knight"],
}
## R4: seconds into a lunge (struck through and held) and into a knockback (knocked out).
const LUNGED: float = 0.1
const KNOCKED: float = 0.04

# --- Helpers -------------------------------------------------------------------


## Monster [param monster_id] put in the world as fighter [param id], on the heroes' floor.
func _put_monster(monster_id: StringName, id: int) -> CharacterSprite:
	var def: MonsterDef = Content.monster(monster_id)
	var fighter: Combatant = Combatant.from_monster(def, 1, id)
	fighter.x = _sim.party.heroes[0].combatant().x + 4.0
	_world.cast._add_monster(fighter, _world.feet_position(KNIGHT).y)
	return _world.character(id)


static func _brightest(colour: Color) -> float:
	return maxf(colour.r, maxf(colour.g, colour.b))


## The tint step of flash.gdshader's fragment, for a sheet's [param colour] under [param look]: a
## dark pixel of a figure that keeps dark toned at its own brightness, any other mixed.
static func _washed(colour: Color, look: ShaderMaterial) -> Color:
	var tint: Color = look.get_shader_parameter("tint")
	var share: float = look.get_shader_parameter("tint_share")
	var to: Color = Color(tint, 1.0)
	if look.get_shader_parameter("keep_dark") == true and _brightest(colour) <= ACTOR_LIT:
		var bright: float = _brightest(colour)
		to = Color(tint.r * bright, tint.g * bright, tint.b * bright)
	return Color(colour, 1.0).lerp(to, share)


## Every opaque pixel [param sprite]'s parts draw, as the textures they draw hold it.
static func _drawn_pixels(sprite: CharacterSprite) -> Array[Color]:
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


## The places the marks painted on the last draw.
func _painted() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	found.assign(_marks().recorded.keys())
	found.sort()
	return found


## Moves the effects on a frame and lets the marks draw.
func _let_draw() -> void:
	_fx.advance(FRAME)
	await get_tree().process_frame


# --- R1 ------------------------------------------------------------------------


func test_r1_one_hit_colours() -> void:
	var main: Main = make_main()
	add_child_autofree(main)
	var effects: CombatEffects = main.effects
	assert_not_null(effects, "the main scene has its effects")
	if effects == null:
		return
	assert_not_null(effects.hit_colours, "the effects have their colours")
	assert_same(
		effects.ability_effects.hit_colours, effects.hit_colours, "the abilities' are those"
	)
	assert_same(
		effects.ability_effects.marks.hit_colours, effects.hit_colours, "the marks' are those too"
	)
	var lone := StatusMarks.new()
	add_child_autofree(lone)
	lone.setup(_world, StatusBook.new())
	assert_not_null(lone.hit_colours, "a lone StatusMarks makes its own")
	assert_not_same(lone.hit_colours, _fx.hit_colours, "its own, not another's")


# --- R2 ------------------------------------------------------------------------


func test_r2_deepglow_status_colours() -> void:
	var monster: int = _monster()
	assert_ne(monster, -1, "the world shows a monster")
	var battle: Battle = _battle(monster)
	end_fight(_sim)
	var knight: Combatant = battle.combatant(KNIGHT)
	var foe: Combatant = battle.combatant(monster)
	foe.max_health = 100000
	foe.health = 100000
	_marks().recording = true
	for kind: int in MOTES:
		var label: String = ShownStatus.status_name(kind)
		var effect: AbilityEffect = _status(kind)
		var bearer: Combatant = knight if effect.is_helpful() else foe
		var sprite: CharacterSprite = _world.character(bearer.id)
		BattleStatuses.apply(battle, knight, bearer, effect, &"shield_bash")
		_deliver(battle)
		await _let_draw()
		assert_has(_marks().drawn(bearer.id), "mote:%s" % label.to_lower(), "%s: motes" % label)
		var allowed: Dictionary[String, bool] = {}
		for colour_name: StringName in MOTES[kind]:
			allowed[Deepglow.colour(colour_name).to_html(false)] = true
		var painted: Dictionary[String, int] = {}
		for at: Vector2i in _marks().recorded:
			var key: String = _marks().recorded[at].to_html(false)
			painted[key] = painted.get(key, 0) + 1
		assert_gt(painted.size(), 0, "%s: motes are painted" % label)
		for key: String in painted:
			assert_true(allowed.has(key), "%s: a mote of %s is one of its colours" % [label, key])
		var first_name: StringName = MOTES[kind][0]
		var first: String = Deepglow.colour(first_name).to_html(false)
		assert_true(painted.has(first), "%s: its first colour among them" % label)
		var look: ShaderMaterial = sprite.look.figure
		if WASHES.has(kind):
			var tint: Color = look.get_shader_parameter("tint")
			var wash: Color = Deepglow.colour(WASHES[kind])
			assert_eq(
				tint.to_html(false), wash.to_html(false), "%s: washed %s" % [label, WASHES[kind]]
			)
			assert_eq(_tint_of(sprite), StatusMarks.TINT_SHARE, "%s: as far as on dev" % label)
		else:
			assert_eq(_tint_of(sprite), 0.0, "%s: no wash" % label)
		BattleStatuses.end(battle, bearer, kind)
		_deliver(battle)
		await _let_draw()
		assert_eq(_marks().recorded.size(), 0, "%s: gone with its status" % label)


# --- R3 ------------------------------------------------------------------------


## Fighter [param id] burning, its look handed to its shader; that shader. The world is not
## synced, so a monster a test put in it stays.
func _burning(id: int) -> ShaderMaterial:
	var burn := _event(SimEvent.Kind.STATUS_BEGAN, MAGE, id, 30)
	burn.status = AbilityEffect.Status.BURNING
	_world.sim_event.emit(burn)
	_fx.advance(FRAME)
	return _world.character(id).look.figure


func test_r3_a_dark_figure_stays_dark() -> void:
	_put_monster(DEEP_MONSTER, PUT_ID)
	var ember: Color = Deepglow.colour(&"ember")
	var darks: PackedColorArray = [Deepglow.colour(&"fill"), Deepglow.colour(&"mid")]
	for row: Array in [[KNIGHT, "the Knight"], [PUT_ID, "the Slime King"]]:
		var id: int = row[0]
		var label: String = row[1]
		var sprite: CharacterSprite = _world.character(id)
		assert_true(sprite.look.is_deepglow(), "%s is on a Deepglow sheet" % label)
		var look: ShaderMaterial = _burning(id)
		var keeps: bool = look.get_shader_parameter("keep_dark") == true
		assert_true(keeps, "%s keeps dark" % label)
		var lit: int = 0
		var off: int = 0
		var kept: int = 0
		var far: float = 0.0
		for colour: Color in _drawn_pixels(sprite):
			var shown: Color = _washed(colour, look)
			if _brightest(colour) > ACTOR_LIT:
				lit += 1
				if not shown.is_equal_approx(colour.lerp(ember, StatusMarks.TINT_SHARE)):
					off += 1
				continue
			var dark: bool = false
			for dark_colour: Color in darks:
				dark = dark or colour.to_html(false) == dark_colour.to_html(false)
			if not dark:
				continue
			kept += 1
			assert_lte(_brightest(shown), _brightest(colour) + 0.001, "%s: no lighter" % label)
			far = maxf(
				far,
				maxf(
					absf(shown.r - colour.r),
					maxf(absf(shown.g - colour.g), absf(shown.b - colour.b))
				)
			)
		assert_gt(lit, 0, "%s has lit pixels" % label)
		assert_eq(off, 0, "%s: each lit pixel moved toward ember by the wash's share" % label)
		assert_gt(kept, 0, "%s has fill or mid pixels" % label)
		assert_lte(far, DARK_MOVE, "%s: fill and mid keep their colour" % label)


# --- R4 ------------------------------------------------------------------------


func test_r4_the_dome_follows_its_wearer() -> void:
	var knight: CharacterSprite = _world.character(KNIGHT)
	knight.set_process(false)
	_marks().recording = true
	var shield := _event(SimEvent.Kind.STATUS_BEGAN, KNIGHT, KNIGHT, 6000, &"ember_guard")
	shield.status = AbilityEffect.Status.SHIELDED
	_tell([shield])
	# Stood still: the world walks a party on its way, and a walk's hop moves the body.
	knight.play_idle()
	advance_for(knight, 1.0)
	await _let_draw()
	# Standing: the dome where dev draws it, 3 left of and over the body's corner.
	assert_eq(knight.seat.rig_shift(), Vector2.ZERO, "standing, the rig does not move the body")
	var body: Rect2 = SpriteBounds.body_rect(knight)
	var corner := Vector2i(body.position.round()) - Vector2i(WardArc.SIDE, WardArc.OVER)
	var wanted: Array[Vector2i] = []
	for run: Rect2 in WardArc.of(Vector2i(body.size.round())).runs(WardArc.Step.WHOLE):
		for y: int in range(int(run.position.y), int(run.end.y)):
			for x: int in range(int(run.position.x), int(run.end.x)):
				wanted.append(corner + Vector2i(x, y))
	wanted.sort()
	var standing: Array[Vector2i] = _painted()
	assert_eq(standing, wanted, "standing: the dome's pixels are dev's")
	# Lunging, then knocked back: every pixel moved by the rig's shift.
	knight.play_attack(0.0, false)
	knight.advance(LUNGED)
	await _check_moved(knight, standing, "lunging")
	assert_gt(knight.seat.rig_shift().x, 0.0, "lunging: it lunges forward")
	advance_for(knight, 1.0)
	knight.play_hit()
	knight.advance(KNOCKED)
	await _check_moved(knight, standing, "knocked back")
	assert_lt(knight.seat.rig_shift().x, 0.0, "knocked back: it is pushed back")
	advance_for(knight, 1.0)
	await _let_draw()
	assert_eq(knight.seat.rig_shift(), Vector2.ZERO, "still again")
	assert_eq(_painted(), standing, "still again: back where it was")
	# Facing left, a lunge goes left and a knockback right, and the dome goes with them.
	knight.set_facing(-1)
	advance_for(knight, 1.0)
	await _let_draw()
	assert_eq(knight.seat.rig_shift(), Vector2.ZERO, "facing left, still")
	var left_standing: Array[Vector2i] = _painted()
	assert_gt(left_standing.size(), 0, "facing left: the dome is drawn")
	knight.play_attack(0.0, false)
	knight.advance(LUNGED)
	await _check_moved(knight, left_standing, "facing left, lunging")
	assert_lt(knight.seat.rig_shift().x, 0.0, "facing left, lunging: it lunges left")
	advance_for(knight, 1.0)
	knight.play_hit()
	knight.advance(KNOCKED)
	await _check_moved(knight, left_standing, "facing left, knocked back")
	assert_gt(knight.seat.rig_shift().x, 0.0, "facing left, knocked back: pushed right")


## Checks the dome is drawn as [param standing] moved by [param sprite]'s rig shift.
func _check_moved(sprite: CharacterSprite, standing: Array[Vector2i], label: String) -> void:
	await _let_draw()
	var shift: Vector2 = sprite.seat.rig_shift()
	assert_ne(shift, Vector2.ZERO, "%s: the rig moves the body" % label)
	assert_eq(shift, shift.round(), "%s: by whole pixels" % label)
	var moved: Array[Vector2i] = []
	for at: Vector2i in standing:
		moved.append(at + Vector2i(shift))
	moved.sort()
	assert_eq(_painted(), moved, "%s: every pixel moved by %s" % [label, shift])
