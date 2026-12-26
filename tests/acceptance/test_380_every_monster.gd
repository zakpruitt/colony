extends ScriptedMonsterFixture
## Spec 380, R1: what every monster holds, whatever its own script does: its sheet, the light it
## draws in, and how it is hit, cancelled, stalled, unseen and dead (R1, R2 and R7 of specs 144,
## 148, 150, 154 and 157). A monster added to [code]data/monsters/[/code] is held to all of it with
## no test of its own; the moves only it makes are its area's test.

const APPROVED: String = "res://specs/144-monsters-that-move-by-their-own-script/sheets/"
## How far apart a blow's marks may lie on the two sides it can face: the canvas has no middle
## pixel, and a mark is drawn in whole ones.
const TURNED: float = 4.0
## Shares of a figure's height at which something lands on it.
const SHARES: Array[float] = [CombatEffects.NUMBER_HEIGHT, CombatEffects.IMPACT_HEIGHT, 0.4]

# --- Helpers -------------------------------------------------------------------


## The area [param id] is met in, as one of its monsters or its guardian.
static func _home_of(id: StringName) -> StringName:
	for area_id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(area_id)
		if area.monsters.has(id) or area.guardian == id:
			return area_id
	return &""


## The world shown with the party in it, and where its first hero stands.
func _beside_the_party() -> Vector2:
	_watch_rooms(_arrived(SEED, STAGE, STAGE + 1))
	_play_frame(false)
	return _world.character(_sim.party.heroes[0].id).position


## [param id] standing among the world's figures at [param at].
func _put_in(id: StringName, at: Vector2) -> CharacterSprite:
	var sprite: CharacterSprite = CharacterSprite.for_monster(id)
	_world.cast.add_child(sprite)
	sprite.position = at
	return sprite


## Sheds a mote that lasts from [param sprite]'s body.
static func _shed(sprite: CharacterSprite) -> void:
	sprite.monster.body.shed(MonsterMoves.Bit.MOTE, Vector2.ZERO, Vector2.ZERO, 5.0)


func _check_hit(id: StringName, sprite: CharacterSprite) -> void:
	sprite.advance(STEP)
	sprite.play_hit()
	sprite.advance(0.02)
	var material: ShaderMaterial = rig_of(sprite).material as ShaderMaterial
	var flash: float = material.get_shader_parameter("flash")
	assert_eq(flash, 1.0, "%s: a hit flashes it" % id)
	advance_for(sprite, 0.4)


func _check_stall(id: StringName, sprite: CharacterSprite) -> void:
	_shed(sprite)
	assert_gt(sprite.monster.bits.count(), 0, "%s sheds while all is well" % id)
	_world._catching_up = true
	sprite.advance(STEP)
	assert_eq(sprite.monster.bits.count(), 0, "%s: a stall clears its bits" % id)
	_world._catching_up = false


func _check_cancel(id: StringName, sprite: CharacterSprite) -> void:
	var lead: float = sprite.monster.moves.lead()
	sprite.play_attack(lead, false)
	advance_for(sprite, lead / 2.0)
	var wound: MonsterBody = sprite.monster.body.copy()
	sprite.cancel_attack()
	advance_for(sprite, CharacterSprite.SETTLE_TIME / 2.0)
	var easing: MonsterBody = sprite.monster.body
	var rest: MonsterBody = posed_monster(MonsterMoves.of(id), id, easing.t, 0.0)
	var from: float = _pose_apart(wound, rest)
	if from > 0.0:  # the Bone Lord's body stands still: its wind-up is its hands', drawn by its script
		var off: float = _pose_apart(easing, rest)
		assert_gt(off, 0.0, "%s: soon after a cancel it is not yet at rest" % id)
		assert_lt(off, from, "%s: and nearer rest than its wind-up" % id)
	advance_for(sprite, 1.0)
	assert_eq(sprite.monster.body.struck, INF, "%s: a cancelled wind-up lands nothing" % id)


func _check_unseen_and_dead(id: StringName, sprite: CharacterSprite) -> void:
	sprite.visible = false
	var asked: int = sprite.monster.poses
	advance_for(sprite, 0.2)
	assert_eq(sprite.monster.poses, asked, "%s: unseen, its script is not run" % id)
	assert_false(sprite.monster.is_visible_in_tree(), "%s: and nothing of it shows" % id)
	sprite.visible = true
	watch_signals(sprite)
	var upright: float = rig_of(sprite).rotation
	sprite.play_death()
	advance_for(sprite, CharacterSprite.DEATH_TIME * 0.95)
	assert_lt(rig_of(sprite).rotation, upright - 0.1, "%s: death topples it" % id)
	assert_eq(sprite.monster.poses, asked, "%s: and stops its script" % id)
	advance_for(sprite, CharacterSprite.DEATH_TIME * 0.1)
	assert_signal_emitted(sprite, "died", "%s: a death plays out" % id)


# --- Its sheet and its script --------------------------------------------------


func test_r1_the_approved_sheets_are_the_games() -> void:
	var read: int = 0
	for file: String in DirAccess.get_files_at(APPROVED):
		var ours: PackedByteArray = FileAccess.get_file_as_bytes("%s/%s" % [MONSTERS, file])
		assert_eq(ours, FileAccess.get_file_as_bytes(APPROVED + file), "%s, byte for byte" % file)
		read += 1
	assert_eq(read, 17, "the sheets Zak approved")


func test_r1_its_sheet_is_in_its_areas_light() -> void:
	for id: StringName in Content.monster_ids():
		var sheet: PixelSheet = MonsterMoves.sheet_of(id)
		assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: baked in the Deepglow palette" % id)
		var light: DeepglowTone = Deepglow.of_area(_home_of(id))
		var lights: Array[Color] = [light.colour, light.hot, light.dim]
		var dark: Array[Color] = [Deepglow.colour(&"fill"), Deepglow.colour(&"mid")]
		var counts: Array[int] = [0, 0, 0]  # dark, lit, any other
		for part_name: String in sheet.part_names:
			var image: Image = Pictures.shown(sheet.part(StringName(part_name)))
			for y: int in image.get_height():
				for x: int in image.get_width():
					var pixel: Color = image.get_pixel(x, y)
					if pixel.a > 0.0:
						counts[0 if dark.has(pixel) else (1 if lights.has(pixel) else 2)] += 1
		assert_gt(counts[0], 50, "%s: a dark figure" % id)
		assert_gt(counts[1], 0, "%s: lit" % id)
		assert_eq(counts[2], 0, "%s: in its area's light and nothing else" % id)


func test_r1_it_moves_by_a_script_of_its_own() -> void:
	for id: StringName in Content.monster_ids():
		var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
		assert_not_null(sprite.monster, "%s moves by a script" % id)
		var script: Script = sprite.monster.moves.get_script() as Script
		assert_eq(script.resource_path, "%s%s_moves.gd" % [MonsterMoves.DIR, id], "its own")


func test_r1_one_with_no_script_is_an_error() -> void:
	var sprite: CharacterSprite = CharacterSprite.for_monster(&"no_such_monster")
	assert_null(sprite, "no sprite for it")
	assert_push_error("no_such_monster has no script")
	assert_push_error_count(1)


func test_r1_what_it_draws_is_in_its_areas_light() -> void:
	for id: StringName in Content.monster_ids():
		var area: StringName = _home_of(id)
		var light: DeepglowTone = Deepglow.of_area(area)
		var allowed: Array[Color] = [light.colour, light.hot, light.dim, Deepglow.colour(&"fill")]
		allowed.append_array(Deepglow.ramp(area))
		var moves: MonsterMoves = MonsterMoves.of(id)
		moves.recording = true
		var since: float = INF
		# An idle of two seconds, then the attack's clock from its wind-up to well after its blow.
		for step: int in 300:
			var u: float = 0.0 if step < 100 else 1.0 + (step - 100) * 0.01
			var body: MonsterBody = posed_monster(moves, id, step * 0.02, u, area)
			body.ceiling = 60.0
			since += 0.02
			body.struck = since
			if absf(u - 2.0) < 0.005:
				since = 0.0
				body.struck = 0.0
				moves.landed(body)
			moves.draw(body, null)
		assert_gt(moves.drawn.size(), 50, "%s draws pieces" % id)
		var wrong: int = 0
		for colour: Color in moves.drawn:
			wrong += 0 if allowed.has(colour) and colour.a == 1.0 else 1
		assert_eq(wrong, 0, "%s: each in the area's light, its cave or fill, opaque" % id)


# --- Its life ------------------------------------------------------------------


func test_r1_hit_stalled_cancelled_unseen_and_dead() -> void:
	var at: Vector2 = _beside_the_party()
	for id: StringName in Content.monster_ids():
		var sprite: CharacterSprite = _put_in(id, at)
		_check_hit(id, sprite)
		_check_stall(id, sprite)
		_check_cancel(id, sprite)
		_check_unseen_and_dead(id, sprite)
		sprite.queue_free()


## The rig, not each script, keeps a dead monster's pieces (a thread, a strand, a bubble) from
## being drawn or shed while it topples. Headless Godot still draws, so a frame shows it; each
## idles for three seconds first, as a beetle at rest only twinkles now and then.
func test_r1_dead_it_draws_and_sheds_nothing() -> void:
	var at: Vector2 = _beside_the_party()
	var sprites: Dictionary[StringName, CharacterSprite] = {}
	for id: StringName in Content.monster_ids():
		sprites[id] = _put_in(id, at)
		sprites[id].set_process(false)
		sprites[id].monster.moves.recording = true
	await _drawn_as_they_play(sprites.values(), 30, 0.1)
	for id: StringName in sprites:
		assert_gt(sprites[id].monster.moves.drawn.size(), 0, "%s draws while it lives" % id)
		sprites[id].play_death()
		sprites[id].advance(STEP)
		sprites[id].monster.moves.drawn.clear()
	await _drawn_as_they_play(sprites.values(), 4, STEP)
	for id: StringName in sprites:
		var life: MonsterLife = sprites[id].monster
		assert_eq(life.moves.drawn.size(), 0, "%s: dead, nothing as it topples" % id)
		var had: int = life.bits.count()
		_shed(sprites[id])
		assert_eq(life.bits.count(), had, "%s: nor sheds" % id)
		sprites[id].queue_free()


## [param frames] frames drawn, each of [param sprites] moved on by [param seconds] before it.
func _drawn_as_they_play(sprites: Array[CharacterSprite], frames: int, seconds: float) -> void:
	for i: int in frames:
		for sprite: CharacterSprite in sprites:
			sprite.advance(seconds)
		await wait_process_frames(1)


func test_r1_what_lands_on_it_is_as_high_as_it_floats() -> void:
	for id: StringName in Content.monster_ids():
		var sprite: CharacterSprite = autofree(CharacterSprite.for_monster(id))
		var tall: float = SpriteBounds.canvas_height(sprite)
		for share: float in SHARES:
			assert_almost_eq(
				SpriteBounds.height_on(sprite, share) - tall * share,
				sprite.monster.moves.hover(),
				0.001,
				"%s at %.2f of its height" % [id, share]
			)


## Those with the time to come home between two attacks: a quicker one (the bat, the hound) winds
## up again on its way back.
func test_r1_three_attacks_in_a_row_with_no_jump() -> void:
	var checked: int = 0
	for id: StringName in Content.monster_ids():
		var def: MonsterDef = Content.monster(id)
		if def.attack_interval >= def.windup + MonsterMoves.of(id).tail():
			_check_three_attacks(id, def.windup, def.attack_interval)
			checked += 1
	assert_gte(checked, 15, "all but the two quickest")


func test_r1_its_blows_marks_turn_round_with_it() -> void:
	for id: StringName in Content.monster_ids():
		var means: Array[float] = []
		for facing: int in [1, -1]:
			var ahead: PackedFloat32Array = _lit_ahead_after_blow(id, facing, 0.1)
			assert_gt(ahead.size(), 5, "%s draws after its blow (facing %d)" % [id, facing])
			means.append(_mean(ahead))
		assert_almost_eq(means[1], means[0], TURNED, "%s: the same on either side" % id)
