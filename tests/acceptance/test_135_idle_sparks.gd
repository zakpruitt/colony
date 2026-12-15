extends MainFixture
## Spec 135: each class's idle extras, the small things that tell the eight apart when nothing is
## happening. Headless Godot draws nothing, so these read the pieces the extras start and the
## pixels they lay out for their drawing. A lone sprite here processes nothing by itself: each
## frame poses it and moves its extras by hand, as the world and the extras' own _process do in
## the game.

const HEROES: Array[StringName] = [
	&"knight", &"mage", &"rogue", &"cleric", &"ranger", &"bard", &"tinker", &"witch_doctor"
]
const KNIGHT: int = 1
const RECRUIT: int = 5
## Where a lone sprite stands, its feet on this row.
const SPOT: Vector2 = Vector2(200, 160)
const FIGURE: String = "res://assets/sprites/dev/deepglow_figure.png"
## Frames a climbing hero takes to go 48 pixels up.
const CLIMB_FRAMES: int = 4
## Frames for a camp to set up and its heroes to sit.
const SETTLE_FRAMES: int = 40
## Each class's box at rest, its reach and the MD5 of its picture's pixels, as on `dev` (the
## pictures as spec 233 cuts them, to hold a hat's height over the crown).
const ON_DEV: Dictionary[StringName, Array] = {
	&"knight": [Rect2i(-8, -31, 16, 32), 28.2900, "f8f718404f00c2af9a582016c47dca36"],
	&"mage": [Rect2i(-10, -31, 21, 32), 29.3462, "77786bdfa7e0d5e960604738371d698d"],
	&"rogue": [Rect2i(-11, -29, 19, 30), 18.4157, "2671d5c0f9e1eaa3b44b658f2e9c6d09"],
	&"cleric": [Rect2i(-8, -31, 18, 32), 30.3091, "1b9f3953691d345cae4a162e9b2410b5"],
	&"ranger": [Rect2i(-15, -27, 25, 28), 22.5962, "227fb6348196b77951187b1adf408745"],
	&"bard": [Rect2i(-10, -29, 19, 30), 19.5943, "d2d2bdef82359ec87c9e4ca41e613b10"],
	&"tinker": [Rect2i(-14, -28, 23, 29), 23.4715, "bfbd70b5e3cc0ecbd17025d6e1e180a8"],
	&"witch_doctor": [Rect2i(-8, -30, 19, 31), 30.3304, "b6ad2dab234ce50be0997f0cf65ffb49"],
}

## What each class shows, by kind: ["kept", how many show at once], ["every", seconds between
## starts] or ["rate", pieces started a second].
const SHOWS: Dictionary[StringName, Dictionary] = {
	&"knight": {&"glint": [&"every", 2.6], &"spark": [&"rate", 5.0]},
	&"mage":
	{
		&"hat_star": [&"kept", 2.0],
		&"robe_star": [&"kept", 5.0],
		&"orb_mote": [&"kept", 2.0],
		&"falling_star": [&"rate", 0.45],
	},
	&"rogue": {&"glint": [&"every", 3.1], &"drop": [&"rate", 1.3], &"shard": [&"rate", 4.0]},
	&"cleric":
	{&"sun_spark": [&"kept", 4.0], &"mote": [&"rate", 3.0], &"robe_glint": [&"rate", 1.1]},
	&"ranger": {&"firefly": [&"kept", 3.0], &"leaf": [&"rate", 0.9]},
	&"bard": {&"note": [&"every", 0.55]},
	&"tinker": {&"pack_spark": [&"rate", 3.6]},
	&"witch_doctor": {&"spirit": [&"kept", 3.0], &"smoke": [&"rate", 3.0]},
}

# --- Helpers -------------------------------------------------------------------


## A hero of [param class_id] standing alone at SPOT, facing right, made as the first sprite (the
## same phase and seed whatever ran before), processing nothing by itself
## (its ribbon, life and extras neither: [method _idle_frame] moves the figure and its extras).
func _idle_hero(class_id: StringName) -> CharacterSprite:
	var holder := Node2D.new()
	add_child_autofree(holder)
	# Made as the first sprite of the process, whatever ran before: its phase and its extras' seed
	# are the same in every order the tests run in.
	var make: Callable = func() -> CharacterSprite: return CharacterSprite.for_hero(class_id)
	var sprite: CharacterSprite = as_first_sprite(make) as CharacterSprite
	sprite.set_process(false)
	holder.add_child(sprite)
	sprite.position = SPOT
	for child: Node in sprite.find_children("*", "Node2D", true, false):
		if child is HeroCloth or child is HeroLife or child is HeroSparks:
			child.set_process(false)
	return sprite


## The extras of [param sprite], or null.
static func _sparks_of(sprite: CharacterSprite) -> HeroSparks:
	for child: Node in sprite.get_children():
		if child is HeroSparks:
			return child as HeroSparks
	return null


## One frame of [param sprite], [param seconds] long: posed, and its extras moved on.
static func _idle_frame(sprite: CharacterSprite, seconds: float = STEP) -> void:
	sprite.advance(seconds)
	_sparks_of(sprite).advance(seconds)


## Every piece [param sparks] has started.
static func _all_started(sparks: HeroSparks) -> int:
	var total: int = 0
	for row: HeroSparks.Extra in sparks._rows:
		total += sparks.started(row.kind)
	return total


## The extras of every hero in [param main]'s world.
static func _world_sparks(main: Main) -> Array[HeroSparks]:
	var found: Array[HeroSparks] = []
	for node: Node in main.world.get_node("Characters").find_children(
		"*", "HeroSparks", true, false
	):
		found.append(node as HeroSparks)
	return found


## One frame of [param main] ([param ticks] ticks), then every hero's extras moved on, as they are
## after the world in the game.
func _sparks_frame(main: Main, ticks: int = 1) -> void:
	_frame(main, ticks)
	for sparks: HeroSparks in _world_sparks(main):
		sparks.advance(STEP)


## The z [param item] is drawn at, its parents' added while it is relative to them.
static func _z_drawn_at(item: CanvasItem) -> int:
	var z: int = 0
	var at: Node = item
	while at is CanvasItem:
		z += (at as CanvasItem).z_index
		if not (at as CanvasItem).z_as_relative:
			break
		at = at.get_parent()
	return z


## A piece of [param kind] lying on the floor its hero stood on at SPOT that will still be alive
## and lit (not yet blinking out) [param seconds] from now, or -1.
static func _resting(sparks: HeroSparks, kind: StringName, seconds: float) -> int:
	for piece: int in HeroSparks.MAX_PIECES:
		var row: int = sparks._row_of[piece]
		if row < 0 or sparks._rows[row].kind != kind or sparks._at[piece].y != SPOT.y + 0.5:
			continue
		if sparks._age[piece] + seconds < sparks._life[piece] * HeroSparks.BLINK_FROM:
			return piece
	return -1


## The colours a piece of [param class_id] may be drawn in: the class's three, and white.
static func _allowed(class_id: StringName) -> Array[Color]:
	var tone: DeepglowTone = Deepglow.of_class(class_id)
	return [tone.colour, tone.hot, tone.dim, Color.WHITE]


# --- R1 ------------------------------------------------------------------------


func test_r1_each_class_has_its_extras() -> void:
	for id: StringName in HEROES:
		var sprite: CharacterSprite = _idle_hero(id)
		var sparks: HeroSparks = _sparks_of(sprite)
		assert_not_null(sparks, "%s has its extras" % id)
		if sparks == null:
			continue
		var shown: Dictionary = SHOWS[id]
		var kinds: Array[StringName] = []
		for extra: HeroSparks.Extra in sparks._rows:
			kinds.append(extra.kind)
		assert_eq_deep(kinds, Array(shown.keys(), TYPE_STRING_NAME, "", null))
		var drawn: int = 0
		for i: int in roundi(12.0 / STEP):
			_idle_frame(sprite)
			drawn = maxi(drawn, sparks.pixels().size())
			if i == 2:
				for kind: StringName in shown:
					var kept: Array = shown[kind]
					var showing: float = kept[1]
					if kept[0] == &"kept":
						assert_eq(
							sparks.places(kind).size(), int(showing), "%s: %s showing" % [id, kind]
						)
		assert_gt(drawn, 0, "%s: something is drawn" % id)
		for kind: StringName in shown:
			var how: Array = shown[kind]
			var number: float = how[1]
			var count: int = sparks.started(kind)
			var what: String = "%s %s: %d started in 12 s" % [id, kind, count]
			match how[0]:
				&"kept":
					assert_between(count, int(number), int(number) * 4, what)
				&"every":
					var whole: int = floori(12.0 / number)
					assert_between(count, whole, whole + 1, "%s, one every %.2f s" % [what, number])
				&"rate":
					var expected: float = 12.0 * number
					assert_between(
						float(count),
						expected * 2.0 / 3.0,
						expected * 4.0 / 3.0,
						"%s, about %.1f" % [what, expected]
					)

	# Walking and fighting, they still start.
	var knight: CharacterSprite = _idle_hero(&"knight")
	knight.play_walk()
	for i: int in roundi(3.0 / STEP):
		if i % 60 == 0:
			knight.play_attack(0.3, false)
		_idle_frame(knight)
	assert_gt(_sparks_of(knight).started(&"spark"), 8, "a knight walking and fighting sparks")
	assert_gt(_sparks_of(knight).started(&"glint"), 0, "and its blade glints")

	var slime: CharacterSprite = CharacterSprite.for_monster(&"slime")
	add_child_autofree(slime)
	assert_null(_sparks_of(slime), "a monster has none")
	var figure: CharacterSprite = CharacterSprite.create(FIGURE)
	add_child_autofree(figure)
	assert_true(figure.look.is_deepglow(), "(the glow figure is Deepglow)")
	assert_null(_sparks_of(figure), "nor has the glow figure")
	assert_push_error_count(0)


# --- R2 ------------------------------------------------------------------------


func test_r2_fixed_rides_loose_stays() -> void:
	var knight: CharacterSprite = _idle_hero(&"knight")
	knight.set_facing(-1)
	var sparks: HeroSparks = _sparks_of(knight)
	var weapon: Sprite2D = sprite_part(knight, &"weapon")
	var caught: bool = false
	for i: int in roundi(20.0 / STEP):
		if not knight.is_attacking():
			knight.play_attack(0.6, false)
		_idle_frame(knight)
		if sparks.places(&"glint").size() == 1 and absf(weapon.global_rotation) > 0.2:
			caught = true
			break
	assert_true(caught, "a glint while the arm is turned")
	assert_lt((weapon.get_parent().get_parent() as Node2D).scale.x, 0.0, "and mirrored")
	if caught:
		var glint: Vector2 = sparks.places(&"glint")[0]
		var atlas: AtlasTexture = weapon.texture as AtlasTexture
		var image: Image = SpriteBounds.image_of(atlas.atlas)
		var on_blade: bool = false
		for y: int in range(2, 21):
			var pixel: Vector2 = (
				(weapon.global_transform * (weapon.offset + Vector2(21.5, y + 0.5))).floor()
			)
			var alpha: float = image.get_pixelv(Vector2i(atlas.region.position) + Vector2i(21, y)).a
			on_blade = on_blade or (pixel == glint and alpha > 0.5)
		assert_true(on_blade, "the glint at %s is on a pixel of the blade" % glint)
		assert_has(sparks.pixels(), glint, "and drawn there")

	var bard: CharacterSprite = _idle_hero(&"bard")
	var notes: HeroSparks = _sparks_of(bard)
	for i: int in roundi(2.0 / STEP):
		_idle_frame(bard)
		if notes.started(&"note") > 0:
			break
	assert_eq(notes.places(&"note").size(), 1, "a note has started")
	var before: Vector2 = notes.places(&"note")[0]
	var speed: Vector2 = notes._speed[notes._row_of.find(0)]
	bard.play_walk()
	var frames: int = 18
	for i: int in frames:
		bard.position.x += 40.0 / frames
		_idle_frame(bard)
	var after: Vector2 = notes.places(&"note")[0]
	assert_almost_eq(
		after, before + speed * frames * STEP, Vector2.ONE * 0.01, "the note keeps its place"
	)
	assert_lt(absf(after.x - before.x), 10.0, "it did not walk 40 pixels with the bard")

	# Up a ladder: what lies on the floor stays there, and what falls lands on the floor it left.
	for class_id: StringName in [&"rogue", &"tinker"]:
		var climber: CharacterSprite = _idle_hero(class_id)
		var lying: HeroSparks = _sparks_of(climber)
		var kind: StringName = &"drop" if class_id == &"rogue" else &"pack_spark"
		var piece: int = -1
		for i: int in roundi(12.0 / STEP):
			_idle_frame(climber)
			piece = _resting(lying, kind, CLIMB_FRAMES * STEP)
			if piece >= 0:
				break
		assert_gt(piece, -1, "(%s: a %s lies on the floor)" % [class_id, kind])
		if piece < 0:
			continue
		var rest: Vector2 = lying._at[piece]
		for i: int in CLIMB_FRAMES:
			climber.position.y -= 48.0 / CLIMB_FRAMES
			_idle_frame(climber)
		assert_eq(
			lying._at[piece], rest, "%s: the %s stays as the hero climbs 48 px" % [class_id, kind]
		)
		assert_has(lying.pixels(), rest.floor(), "%s: and is drawn there" % class_id)

	var rogue: CharacterSprite = _idle_hero(&"rogue")
	var falling: HeroSparks = _sparks_of(rogue)
	var drop: int = -1
	for i: int in roundi(8.0 / STEP):
		_idle_frame(rogue)
		for piece: int in HeroSparks.MAX_PIECES:
			var row: int = falling._row_of[piece]
			if row >= 0 and falling._rows[row].kind == &"drop" and falling._age[piece] < 0.05:
				drop = piece
		if drop >= 0:
			break
	assert_gt(drop, -1, "(a drop has just started)")
	rogue.position.y -= 48.0
	for i: int in 30:
		_idle_frame(rogue)
	assert_eq(falling._at[drop].y, SPOT.y + 0.5, "a drop falls to the floor it left")
	assert_push_error_count(0)


# --- R3 ------------------------------------------------------------------------


func test_r3_colours_layer_and_floor() -> void:
	for id: StringName in HEROES:
		var sprite: CharacterSprite = _idle_hero(id)
		var sparks: HeroSparks = _sparks_of(sprite)
		var allowed: Array[Color] = _allowed(id)
		var strange: Array[Color] = []
		var under: int = 0
		for i: int in roundi(12.0 / STEP):
			if i == 240:
				sprite.play_walk()
			if i == 420:
				sprite.play_idle()
				sprite.play_attack(0.5, false)
			if i == 480:
				sprite.sitting = true
			_idle_frame(sprite)
			for colour: Color in sparks.colours():
				if not colour in allowed and not colour in strange:
					strange.append(colour)
			for pixel: Vector2 in sparks.pixels():
				under += 1 if pixel.y > SPOT.y else 0
		assert_eq(strange, [] as Array[Color], "%s: in its colours and white" % id)
		assert_eq(under, 0, "%s: nothing under the floor row" % id)
		assert_eq(sparks.floor_row(), SPOT.y, "%s: the floor is the row it stands on" % id)
		assert_true(sparks.visibility_layer & WorldGlow.LAYER != 0, "%s: it glows" % id)
		var z: int = _z_drawn_at(sparks)
		assert_gt(z, Ambience.DARKNESS_Z, "%s: over the darkness" % id)
		assert_lt(z, AmbienceDarkness.VEIL_Z, "%s: under the veil" % id)
		assert_eq(HeroMaterial.worn(sparks.material), HeroMaterial.of(id), "%s: its material" % id)
		var overlay: bool = (sparks.material as ShaderMaterial).get_shader_parameter(
			HeroMaterial.OVERLAY
		)
		assert_true(overlay, "%s: lit from the ribbon's lower threshold" % id)

	# They take the figure's look: a status's tint, a wind-up's glow and a fade.
	var burning: CharacterSprite = _idle_hero(&"knight")
	var lit: HeroSparks = _sparks_of(burning)
	var look: ShaderMaterial = lit.material as ShaderMaterial
	burning.look.set_status(Color.ORANGE_RED, 0.4, 0.5)
	burning.look.set_glow(Color.YELLOW, 0.3)
	for i: int in 30:
		_idle_frame(burning)
	var tint: Color = look.get_shader_parameter("tint")
	var share: float = look.get_shader_parameter("tint_share")
	var glow: float = look.get_shader_parameter("glow")
	assert_eq(tint, Color.ORANGE_RED, "a burning knight's sparks hold its tint")
	assert_almost_eq(share, 0.4, 0.0001, "as far as the figure")
	assert_almost_eq(glow, 0.3, 0.0001, "and its wind-up's glow")
	assert_almost_eq(lit.modulate.a, 0.5, 0.0001, "a faded hero's extras are faded")
	burning.play_hit()
	_idle_frame(burning)
	var flash: Variant = look.get_shader_parameter("flash")
	var flashed: bool = flash is float and (flash as float) > 0.0
	assert_false(flashed, "a hit's white stays on the figure")
	burning.look.set_status(Color.WHITE, 0.0, 1.0)
	_idle_frame(burning)
	assert_almost_eq(lit.modulate.a, 1.0, 0.0001, "whole again with the figure")

	var rogue: CharacterSprite = _idle_hero(&"rogue")
	var drops: HeroSparks = _sparks_of(rogue)
	var resting: bool = false
	for i: int in roundi(6.0 / STEP):
		_idle_frame(rogue)
		for place: Vector2 in drops.places(&"drop"):
			resting = resting or place.y == SPOT.y + 0.5
		if resting:
			break
	assert_true(resting, "a rogue's drop rests on the floor row")
	assert_push_error_count(0)


# --- R4 ------------------------------------------------------------------------


func test_r4_quiet_when_it_should_be() -> void:
	for way: String in ["fallen", "hidden", "flashing"]:
		var mage: CharacterSprite = _idle_hero(&"mage")
		var sparks: HeroSparks = _sparks_of(mage)
		for i: int in roundi(2.0 / STEP):
			_idle_frame(mage)
		assert_gt(sparks.alive(), 0, "(%s: pieces alive)" % way)
		match way:
			"fallen":
				mage.play_death()
			"hidden":
				mage.visible = false
			"flashing":
				mage.held = true
				mage.play_hit()
		var before: int = _all_started(sparks)
		_idle_frame(mage)
		assert_gt(sparks.alive(), 0, "%s: what is in the air finishes" % way)
		for i: int in roundi(10.0 / STEP):
			if way == "flashing":
				mage.play_hit()
			_idle_frame(mage)
		assert_eq(_all_started(sparks), before, "%s: none start in ten seconds" % way)
		assert_eq(sparks.alive(), 0, "%s: and what was in the air has ended" % way)

	# A hero leaving the party takes its extras with it.
	var class_id: StringName = add_recruit_class()
	var with_bench: Main = _main(ROOM_LARGE)
	var sim: Simulation = with_bench.simulation
	sim.party.gold = 100000
	sim.party.set_resource(&"glowcaps", 50)
	ArtifactFinds._find(sim.expedition, class_id, KNIGHT)
	_sparks_frame(with_bench)
	sim.roster.recruit(class_id)
	_sparks_frame(with_bench)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_sparks_frame(with_bench)
	var leaving: CharacterSprite = with_bench.world.character(KNIGHT)
	sim.roster.swap(RECRUIT, KNIGHT)
	for i: int in roundi(RosterArrivals.FADE_SECONDS * 2.0 / STEP):
		_sparks_frame(with_bench)
	assert_false(is_instance_valid(leaving), "the knight's sprite is gone")
	assert_eq(
		_world_sparks(with_bench).size(), sim.party.heroes.size(), "extras for the four, no more"
	)

	# Catching up after a stall clears them, and starts none.
	var main: Main = _main()
	for i: int in 120:
		_sparks_frame(main)
	var alive_before: int = 0
	for sparks: HeroSparks in _world_sparks(main):
		alive_before += sparks.alive()
	assert_gt(alive_before, 0, "(pieces alive in the world)")
	_frame(main, World.STALL_TICKS + 5)
	assert_true(main.world.catching_up(), "a stalled frame")
	for sparks: HeroSparks in _world_sparks(main):
		var started: int = _all_started(sparks)
		sparks.advance(STEP)
		assert_eq(sparks.alive(), 0, "catching up clears them")
		assert_eq(sparks.pixels().size(), 0, "and draws nothing")
		assert_eq(_all_started(sparks), started, "and starts none")
	assert_push_error_count(0)


# --- R5 ------------------------------------------------------------------------


func test_r5_cheap() -> void:
	var main: Main = _main()
	var most: int = 0
	var held: Dictionary[HeroSparks, Array] = {}
	for sparks: HeroSparks in _world_sparks(main):
		held[sparks] = [sparks._row_of, sparks._at, sparks._pixels, sparks._colours]
	for i: int in roundi(60.0 / STEP):
		_sparks_frame(main, 4)
		for sparks: HeroSparks in _world_sparks(main):
			most = maxi(most, sparks.alive())
	assert_lte(most, HeroSparks.MAX_PIECES, "never more than 24 alive (%d)" % most)
	assert_gt(most, 0, "(pieces were alive)")
	for sparks: HeroSparks in held:
		if not is_instance_valid(sparks):
			continue
		var now: Array = [sparks._row_of, sparks._at, sparks._pixels, sparks._colours]
		for index: int in now.size():
			assert_true(is_same(now[index], held[sparks][index]), "the same arrays a minute on")
	for id: StringName in HEROES:
		var sprite: CharacterSprite = _idle_hero(id)
		var sparks: HeroSparks = _sparks_of(sprite)
		var greatest: int = 0
		for i: int in roundi(60.0 / STEP):
			_idle_frame(sprite)
			greatest = maxi(greatest, sparks.alive())
		assert_lte(greatest, HeroSparks.MAX_PIECES, "%s: at most 24 (%d)" % [id, greatest])

	# A knight held in a flash until nothing is alive: no redraw while nothing changes.
	var knight: CharacterSprite = _idle_hero(&"knight")
	var quiet: HeroSparks = _sparks_of(knight)
	for i: int in roundi(1.0 / STEP):
		_idle_frame(knight)
	knight.held = true
	for i: int in roundi(3.0 / STEP):
		knight.play_hit()
		_idle_frame(knight)
	assert_eq(quiet.alive(), 0, "(nothing alive)")
	await get_tree().process_frame
	await get_tree().process_frame
	var drawn: Array[int] = [0]
	quiet.draw.connect(func() -> void: drawn[0] += 1)
	for i: int in 30:
		knight.play_hit()
		_idle_frame(knight)
		await get_tree().process_frame
	assert_eq(drawn[0], 0, "no redraw with nothing alive and nothing changing")
	knight.held = false
	var lively: int = 0
	for i: int in 60:
		_idle_frame(knight)
		lively += 1 if quiet.alive() > 0 else 0
		await get_tree().process_frame
	assert_gt(lively, 0, "(pieces again)")
	assert_gt(drawn[0], 0, "drawn again as they show")
	assert_push_error_count(0)


# --- R6 ------------------------------------------------------------------------


func test_r6_out_of_the_way() -> void:
	for id: StringName in HEROES:
		var sprite: CharacterSprite = _idle_hero(id)
		for i: int in roundi(5.0 / STEP):
			_idle_frame(sprite)
			if _sparks_of(sprite).alive() > 0 and i > 60:
				break
		assert_gt(_sparks_of(sprite).alive(), 0, "(%s: pieces alive)" % id)
		var on_dev: Array = ON_DEV[id]
		var box: Rect2i = on_dev[0]
		var reach: float = on_dev[1]
		var picture_sum: String = on_dev[2]
		assert_eq(SpriteBounds.box_of(sprite), box, "%s: its box as on dev" % id)
		SpriteBounds._reaches.erase(SpriteBounds._sheet_path(sprite))
		var measure: Callable = func() -> float: return SpriteBounds.reach(sprite)
		var reach_now: float = as_first_sprite(measure, 0)
		assert_almost_eq(reach_now, reach, 0.001, "%s: its reach" % id)
		var picture: PackedByteArray = HeroPortrait.of(id).get_image().get_data()
		assert_eq(picture.hex_encode().md5_text(), picture_sum, "%s: its picture" % id)

	var main: Main = _main()
	for i: int in 30:
		_sparks_frame(main)
	var fx_count: int = main.world.fx.count()
	var children: int = main.world.effects_layer.get_child_count()
	for i: int in roundi(10.0 / STEP):
		for hero: Hero in main.simulation.party.heroes:
			main.world.character(hero.id).advance(STEP)
		for sparks: HeroSparks in _world_sparks(main):
			sparks.advance(STEP)
	var alive: int = 0
	for sparks: HeroSparks in _world_sparks(main):
		alive += sparks.alive()
	assert_gt(alive, 0, "(the heroes' extras play)")
	assert_eq(main.world.fx.count(), fx_count, "nothing taken from the pool's budget")
	assert_eq(main.world.effects_layer.get_child_count(), children, "nothing on the effects layer")
	for child: Node in main.world.effects_layer.get_children():
		assert_false(child is HeroSparks, "no extras among the passing effects")
	assert_push_error_count(0)
