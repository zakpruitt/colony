extends MainFixture
## Spec 132: every hero trails a ribbon of its class's colour from a point on its head, which lags
## behind it as it stands, runs and turns. Headless Godot draws nothing, so these read the links
## and the pixels the ribbon lays out for its drawing. A lone sprite here processes nothing by
## itself: each frame poses it and moves its ribbon by hand, as the world and the ribbon's own
## _process do in the game.

## The ribbons spec 404 gives: the anchor, the links and their length.
const LATER: Dictionary[StringName, Array] = {
	&"shellback": [Vector2i(12, 14), 11, 2.0],
	&"reaper": [Vector2i(10, 15), 12, 2.0],
	&"enforcer": [Vector2i(8, 16), 11, 2.0],
	&"lamplighter": [Vector2i(11, 14), 10, 1.9],
	&"clockmaker": [Vector2i(10, 14), 9, 1.9],
	&"druid": [Vector2i(9, 15), 8, 1.8],
	&"shepherd": [Vector2i(10, 14), 9, 1.8],
}
const KNIGHT: int = 1
const ROGUE: int = 2
const RECRUIT: int = 5
## Where a lone sprite stands, its feet on this row.
const SPOT: Vector2 = Vector2(200, 160)
## Room for floating-point error, in pixels.
const NEAR: float = 0.001
## Frames for a camp to set up and its heroes to sit.
const SETTLE_FRAMES: int = 40

# --- Helpers -------------------------------------------------------------------


## The ribbon [param sprite] trails, or null.
static func _cloth_of(sprite: CharacterSprite) -> HeroCloth:
	for child: Node in sprite.get_children():
		if child is HeroCloth:
			return child as HeroCloth
	return null


## A hero of [param class_id] standing alone at SPOT, facing right, processing nothing by itself.
func _lone(class_id: StringName) -> CharacterSprite:
	var holder := Node2D.new()
	add_child_autofree(holder)
	var sprite: CharacterSprite = CharacterSprite.for_hero(class_id)
	sprite.set_process(false)
	holder.add_child(sprite)
	sprite.position = SPOT
	var cloth: HeroCloth = _cloth_of(sprite)
	if cloth != null:
		cloth.set_process(false)
	return sprite


## [param seconds] of frames of [param sprite]: posed, moved by [param speed] pixels a second, and
## its ribbon moved.
static func _play_lone(
	sprite: CharacterSprite, seconds: float, speed: Vector2 = Vector2.ZERO
) -> void:
	for i: int in roundi(seconds / STEP):
		sprite.position += speed * STEP
		sprite.advance(STEP)
		_cloth_of(sprite).step(STEP)


## Where the anchor's pixel is drawn now: the table's canvas pixel on the posed head.
static func _anchor_on_head(sprite: CharacterSprite, class_id: StringName) -> Vector2i:
	var head: Sprite2D = sprite.get_node("Mirror/Rig/head") as Sprite2D
	var pixel: Vector2i = HeroCloth.CLOTHS[class_id][0]
	var holder: Node2D = sprite.get_parent() as Node2D
	var posed: Transform2D = holder.get_global_transform().affine_inverse()
	posed *= head.get_global_transform()
	return Vector2i((posed * (head.offset + Vector2(pixel) + Vector2(0.5, 0.5))).floor())


## The hero sprites' ribbons in [param main]'s world.
static func _world_cloths(main: Main) -> Array[HeroCloth]:
	var found: Array[HeroCloth] = []
	for node: Node in main.world.get_node("Characters").find_children(
		"*", "HeroCloth", true, false
	):
		found.append(node as HeroCloth)
	return found


## One frame of [param main] ([param ticks] ticks), then every ribbon in its world moved, as it
## is after the world in the game.
func _cloth_frame(main: Main, ticks: int = 1) -> void:
	_frame(main, ticks)
	for cloth: HeroCloth in _world_cloths(main):
		cloth.step(STEP)


## Fails for each pixel of [param cloth] drawn below row [param floor_row].
func _check_above(cloth: HeroCloth, floor_row: float, what: String) -> int:
	var under: int = 0
	for pixel: Vector2 in cloth.pixels():
		if pixel.y > floor_row:
			under += 1
	assert_eq(under, 0, "%s: no pixel under the floor row %d" % [what, floor_row])
	return under


## A main scene whose party has camped where it stood, every hero sat by the fire.
func _camped() -> Main:
	var camp: Main = _main()
	for i: int in 30:
		_cloth_frame(camp)
	for hero: Hero in camp.simulation.party.heroes:
		hero.health = 1
	camp.simulation.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_cloth_frame(camp)
	assert_eq(camp.simulation.expedition.state, Expedition.State.RESTING, "the party rests")
	var knight: CharacterSprite = camp.world.character(KNIGHT)
	for i: int in 300:
		if knight.seat.shown() == 1.0:
			break
		_cloth_frame(camp, 0)
	assert_eq(knight.seat.shown(), 1.0, "the knight sits")
	return camp


## The z [param item] is drawn at, its parents' added while it is relative.
static func _drawn_z(item: CanvasItem) -> int:
	var z: int = 0
	var at: Node = item
	while at is CanvasItem:
		z += (at as CanvasItem).z_index
		if not (at as CanvasItem).z_as_relative:
			break
		at = at.get_parent()
	return z


## The party down in [param main], each hero lying on its back.
func _all_down(main: Main) -> bool:
	_wipe(main.simulation)
	for i: int in 600:
		_cloth_frame(main)
		var lying: bool = main.simulation.expedition.state == Expedition.State.REVIVING
		for hero: Hero in main.simulation.party.heroes:
			var sprite: CharacterSprite = main.world.character(hero.id)
			lying = lying and is_equal_approx(absf(sprite.rotation), PI / 2.0) and sprite.visible
		if lying:
			return true
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_each_class_has_its_ribbon() -> void:
	for class_id: StringName in LATER:
		assert_eq(HeroCloth.CLOTHS[class_id], LATER[class_id], "%s's row (spec 404)" % class_id)
	assert_null(_cloth_of(_lone(&"charmer")), "the Charmer trails none: its scarf is alive")
	for class_id: StringName in HeroCloth.CLOTHS:
		var row: Array = HeroCloth.CLOTHS[class_id]
		var sprite: CharacterSprite = _lone(class_id)
		var cloth: HeroCloth = _cloth_of(sprite)
		assert_not_null(cloth, "%s trails a ribbon" % class_id)
		if cloth == null:
			continue
		_play_lone(sprite, STEP)
		var count: int = row[1]
		assert_eq(cloth.links().size(), count, "%s: its links" % class_id)
		assert_lte(cloth.links().size(), HeroCloth.MAX_LINKS, "%s: at most 12" % class_id)
		var sheet: PixelSheet = PixelSheet.load_sheet(
			"%s/%s.png" % [CharacterSprite.HEROES_DIR, class_id]
		)
		var head: Sprite2D = sprite.get_node("Mirror/Rig/head") as Sprite2D
		var bob: Vector2 = head.offset + Vector2(sheet.part_pivot(&"head"))
		var pixel: Vector2i = row[0]
		var at_rest := Vector2i(SPOT + Vector2(pixel - sheet.pivot) + bob)
		assert_eq(Vector2i(cloth.links()[0].floor()), at_rest, "%s: at its canvas pixel" % class_id)
		sprite.set_facing(-1)
		_play_lone(sprite, STEP)
		bob = head.offset + Vector2(sheet.part_pivot(&"head"))
		var mirrored := Vector2i(
			roundi(SPOT.x) + sheet.pivot.x - pixel.x,
			roundi(SPOT.y + pixel.y - sheet.pivot.y + bob.y)
		)
		assert_eq(Vector2i(cloth.links()[0].floor()), mirrored, "%s: mirrored" % class_id)
		sprite.set_facing(1)
		sprite.play_walk()
		_play_lone(sprite, 0.4 + STEP)  # ends on a frame its beat moves it in
		var leaning: Vector2i = _anchor_on_head(sprite, class_id)
		assert_eq(Vector2i(cloth.links()[0].floor()), leaning, "%s: rides the lean" % class_id)
		assert_ne(leaning, at_rest, "%s: the lean moves it" % class_id)
	var slime: CharacterSprite = CharacterSprite.for_monster(&"slime")
	assert_null(_cloth_of(slime), "a monster trails none")
	var figure: CharacterSprite = CharacterSprite.create(ShowcaseMoments.GLOW_FIGURE)
	assert_null(_cloth_of(figure), "the glow figure trails none")
	var knight_sheet: PixelSheet = PixelSheet.load_sheet(CharacterSprite.HEROES_DIR + "/knight.png")
	var none: HeroCloth = HeroCloth.make(&"nobody", knight_sheet, null, null, null, null)
	assert_null(none, "a class with no row trails nothing")
	slime.free()
	figure.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_it_trails_and_lags() -> void:
	var sprite: CharacterSprite = _lone(&"knight")
	var cloth: HeroCloth = _cloth_of(sprite)
	var length: float = HeroCloth.CLOTHS[&"knight"][2]
	_play_lone(sprite, 2.0)
	var links: PackedVector2Array = cloth.links()
	var last: int = links.size() - 1
	for index: int in range(1, links.size()):
		assert_lt(links[index].x, links[0].x, "standing, link %d is behind the hero" % index)
		var gap: float = links[index].distance_to(links[index - 1])
		assert_lte(gap, 1.5 * length + NEAR, "standing, link %d within 1.5 lengths" % index)
	var end: Vector2 = links[last]
	var standing: float = links[0].x - end.x
	_play_lone(sprite, STEP)
	assert_ne(cloth.links()[last], end, "a standing hero's ribbon is never still")

	sprite.play_walk()
	_play_lone(sprite, 1.0, Vector2(World.RUN_SPEED, 0))
	var running: float = cloth.links()[0].x - cloth.links()[last].x
	assert_gt(running, standing + 1.0, "running, it streams out further behind")
	for index: int in range(1, cloth.links().size()):
		var gap: float = cloth.links()[index].distance_to(cloth.links()[index - 1])
		assert_lte(gap, 1.5 * length + NEAR, "running, link %d within 1.5 lengths" % index)

	sprite.play_idle()
	_play_lone(sprite, 1.0)
	sprite.set_facing(-1)
	_play_lone(sprite, 1.0)
	assert_gt(cloth.links()[last].x, cloth.links()[0].x, "turned, the end swings over in a second")

	sprite.position += Vector2(100, 0)
	_play_lone(sprite, STEP)
	for index: int in cloth.links().size():
		var reach: float = cloth.links()[index].distance_to(cloth.links()[0])
		assert_lte(reach, length * index + NEAR, "placed anew, link %d is not stretched" % index)

	# Two knights side by side, alike but for their own phase, wave apart.
	var other: CharacterSprite = _lone(&"knight")
	var twin: CharacterSprite = _lone(&"knight")
	twin._phase = other._phase  # the same breath, so only the wave's phase differs
	_play_lone(other, 1.0)
	_play_lone(twin, 1.0)
	assert_ne(_cloth_of(other).links(), _cloth_of(twin).links(), "two of one class wave apart")

	# A hero running on a slow frame is moved, not placed: its ribbon lags.
	var main: Main = _main()
	for i: int in 30:
		_cloth_frame(main)
	var runner: CharacterSprite = main.world.character(KNIGHT)
	var ribbon: HeroCloth = _cloth_of(runner)
	var anchor_was: Vector2 = ribbon.links()[0]
	# A frame slow enough that a run covers more than the plain jump, whatever the pace.
	var slow: float = (HeroCloth.JUMP + 6.0) / (World.RUN_SPEED * GamePace.RATE)
	var stride: float = World.RUN_SPEED * GamePace.RATE * slow
	assert_gt(stride, HeroCloth.JUMP, "(further than the plain jump)")
	runner.position.x += stride * (runner.get_node("Mirror") as Node2D).scale.x
	ribbon.step(slow)
	var anchor_moved: float = ribbon.links()[0].distance_to(anchor_was)
	assert_gt(anchor_moved, HeroCloth.JUMP, "(the anchor went that far)")
	# Laid out anew, every link would be one length from the next; dragged, they stretch out.
	var longest: float = 0.0
	for index: int in range(1, ribbon.links().size()):
		longest = maxf(longest, ribbon.links()[index].distance_to(ribbon.links()[index - 1]))
	assert_gt(longest, 1.2 * length, "on a slow frame the ribbon still lags, stretched")


# --- R3 ------------------------------------------------------------------------


func test_r3_its_colours_and_layer() -> void:
	var tone: DeepglowTone = Deepglow.of_class(&"knight")
	var sprite: CharacterSprite = _lone(&"knight")
	var cloth: HeroCloth = _cloth_of(sprite)
	_play_lone(sprite, 1.0)
	var links: PackedVector2Array = cloth.links()
	var last: int = links.size() - 1
	var first_pixel := Vector2i(links[0].floor())
	assert_eq(cloth.colour_at(first_pixel), tone.hot, "hot at the anchor")
	var middle: int = last / 2
	var along: float = float(middle) / float(last)
	var expected: Color = tone.colour.lerp(tone.colour * 0.45, (along - 0.3) / 0.7)
	expected.a = 1.0
	assert_true(
		cloth.colour_at(Vector2i(links[middle].floor())).is_equal_approx(expected),
		"the class colour darkening along the middle"
	)
	var end: Color = Color(tone.colour.r * 0.45, tone.colour.g * 0.45, tone.colour.b * 0.45)
	assert_true(
		cloth.colour_at(Vector2i(links[last].floor())).is_equal_approx(end),
		"the class colour times 0.45 at the end"
	)
	var under: Color = Color(tone.hot.r * 0.8, tone.hot.g * 0.8, tone.hot.b * 0.8)
	assert_true(
		cloth.colour_at(first_pixel + Vector2i.DOWN).is_equal_approx(under),
		"a second row under it at 0.8"
	)
	assert_eq(
		cloth.colour_at(Vector2i(links[last].floor()) + Vector2i.DOWN),
		Color.TRANSPARENT,
		"none along its last quarter"
	)

	var mage: CharacterSprite = _lone(&"mage")
	_play_lone(mage, 1.0)
	var mage_cloth: HeroCloth = _cloth_of(mage)
	var mage_tone: DeepglowTone = Deepglow.of_class(&"mage")
	var shades: int = 0
	for pixel: Vector2 in mage_cloth.pixels():
		var colour: Color = mage_cloth.colour_at(Vector2i(pixel))
		var hot_under := Color(mage_tone.hot.r * 0.8, mage_tone.hot.g * 0.8, mage_tone.hot.b * 0.8)
		if colour.is_equal_approx(hot_under):
			shades += 1
	assert_eq(shades, 0, "the Mage's has no second row")
	assert_eq(
		mage_cloth.colour_at(Vector2i(mage_cloth.links()[0].floor()) + Vector2i.DOWN),
		Color.TRANSPARENT,
		"nothing under its hat tip"
	)

	assert_true(cloth.visibility_layer & WorldGlow.LAYER != 0, "on the glow layer")
	var z: int = _drawn_z(cloth)
	assert_gt(z, Ambience.DARKNESS_Z, "over the darkness")
	assert_lt(z, AmbienceDarkness.VEIL_Z, "under the veil")
	var head: CanvasItem = sprite.get_node("Mirror/Rig/head") as CanvasItem
	assert_lt(z, _drawn_z(head), "behind its own figure")

	# In the formation, where the knight's ribbon reaches the rogue it passes behind the rogue.
	var main: Main = _main()
	var overlaps: int = 0
	for i: int in 300:
		_cloth_frame(main)
		var rogue: CharacterSprite = main.world.character(ROGUE)
		var body: Rect2 = SpriteBounds.body_rect(rogue)
		for pixel: Vector2 in _cloth_of(main.world.character(KNIGHT)).pixels():
			if body.has_point(pixel + World.FEET_LIFT + Vector2(0.5, 0.5)):
				overlaps += 1
		if overlaps > 0:
			break
	assert_gt(overlaps, 0, "(the knight's ribbon reaches the rogue)")
	var knight_ribbon: int = _drawn_z(_cloth_of(main.world.character(KNIGHT)))
	for part: Sprite2D in SpriteBounds.parts_of(main.world.character(ROGUE)):
		assert_lt(knight_ribbon, _drawn_z(part), "drawn under the rogue's %s" % part.name)


# --- R4 ------------------------------------------------------------------------


func test_r4_never_under_the_floor_never_in_the_bounds() -> void:
	# A lone death, to the end of the collapse.
	var sprite: CharacterSprite = _lone(&"knight")
	_play_lone(sprite, 1.0)
	sprite.play_death()
	for i: int in roundi(CharacterSprite.DEATH_TIME / STEP) - 1:
		_play_lone(sprite, STEP)
		_check_above(_cloth_of(sprite), SPOT.y, "collapsing")

	# The party falling in the world and lying there, then sitting at camp.
	var main: Main = _main()
	for i: int in 30:
		_cloth_frame(main)
	assert_true(_all_down(main), "the party is down, lying")
	var under: int = 0
	for i: int in 60:
		_cloth_frame(main, 0)
		for hero: Hero in main.simulation.party.heroes:
			var cloth: HeroCloth = _cloth_of(main.world.character(hero.id))
			under += _check_above(cloth, main.world.feet_position(hero.id).y, "lying")
	assert_eq(under, 0, "nothing under the floor while they lie")

	var camp: Main = _camped()
	for hero: Hero in camp.simulation.party.heroes:
		_check_above(
			_cloth_of(camp.world.character(hero.id)), camp.world.feet_position(hero.id).y, "sitting"
		)

	# Nothing a hero's size decides is moved by it.
	for class_id: StringName in HeroCloth.CLOTHS:
		var hero_sprite: CharacterSprite = _lone(class_id)
		var sheet: PixelSheet = PixelSheet.load_sheet(
			"%s/%s.png" % [CharacterSprite.HEROES_DIR, class_id]
		)
		assert_eq(
			SpriteBounds.parts_of(hero_sprite).size(),
			sheet.part_names.size(),
			"%s: its parts alone" % class_id
		)
		var with_cloth: Rect2 = SpriteBounds.body_rect(hero_sprite)
		var box: Rect2i = SpriteBounds.box_of(hero_sprite)
		SpriteBounds._bodies.clear()
		var cloth: HeroCloth = _cloth_of(hero_sprite)
		hero_sprite.remove_child(cloth)
		cloth.free()
		assert_eq(SpriteBounds.body_rect(hero_sprite), with_cloth, "%s: its body" % class_id)
		assert_eq(SpriteBounds.box_of(hero_sprite), box, "%s: its box" % class_id)
		var portrait: Image = HeroPortrait.of(class_id).get_image()
		assert_eq(
			portrait.get_data(),
			HeroPortrait._cut(class_id).get_image().get_data(),
			"%s: its picture" % class_id
		)


# --- R5 ------------------------------------------------------------------------


func test_r5_it_does_what_the_hero_does() -> void:
	var sprite: CharacterSprite = _lone(&"knight")
	var cloth: HeroCloth = _cloth_of(sprite)
	_play_lone(sprite, 0.5)
	var flash: ShaderMaterial = (
		(sprite.get_node("Mirror/Rig") as CanvasItem).material as ShaderMaterial
	)
	# Spec 133 gives the ribbon its own copy of the figure's flash, lit from lower down.
	var look: ShaderMaterial = cloth.material as ShaderMaterial
	assert_eq(look.shader, flash.shader, "lit by the figure's own flash")
	sprite.play_hit()
	_play_lone(sprite, STEP)
	var shown: float = look.get_shader_parameter("flash")
	assert_eq(shown, 1.0, "a hit flashes it white")
	_play_lone(sprite, 0.3)
	shown = look.get_shader_parameter("flash")
	assert_eq(shown, 0.0, "and it is itself again")

	var main: Main = _main()
	for i: int in 30:
		_cloth_frame(main)
	assert_true(_all_down(main), "the party is down, lying")
	for i: int in 120:
		_cloth_frame(main, 0)  # two seconds lying, the revival not yet come
	var knight: CharacterSprite = main.world.character(KNIGHT)
	var lying: HeroCloth = _cloth_of(knight)
	var floor_row: float = main.world.feet_position(KNIGHT).y
	var end: Vector2 = lying.links()[lying.links().size() - 1]
	assert_between(
		end.y, floor_row - 3.0, floor_row + 1.0, "a fallen hero's ribbon lies on the floor"
	)
	for i: int in 900:
		_cloth_frame(main)
		if (
			main.simulation.expedition.state != Expedition.State.REVIVING
			and knight.rotation == 0.0
			and not knight.is_dead()
		):
			break
	for i: int in 60:
		_cloth_frame(main)
	var risen: HeroCloth = _cloth_of(main.world.character(KNIGHT))
	assert_lt(
		risen.links()[0].y, main.world.feet_position(KNIGHT).y - 10.0, "it rises with the hero"
	)

	# A hero leaving the party takes its ribbon with it.
	var class_id: StringName = add_recruit_class()
	var with_bench: Main = _main(ROOM_LARGE)
	var sim: Simulation = with_bench.simulation
	sim.party.gold = 100000
	sim.party.set_resource(&"glowcaps", 50)
	ArtifactFinds._find(sim.expedition, class_id, KNIGHT)
	_cloth_frame(with_bench)
	sim.roster.recruit(class_id)
	_cloth_frame(with_bench)
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	sim.expedition._start_rest()
	for i: int in SETTLE_FRAMES:
		_cloth_frame(with_bench)
	var leaving: CharacterSprite = with_bench.world.character(KNIGHT)
	sim.roster.swap(RECRUIT)
	for i: int in roundi(RosterArrivals.FADE_SECONDS * 2.0 / STEP):
		_cloth_frame(with_bench)
	assert_false(is_instance_valid(leaving), "the knight's sprite is gone")
	assert_eq(
		_world_cloths(with_bench).size(),
		sim.party.heroes.size(),
		"a ribbon for each of the four, no more"
	)


# --- R6 ------------------------------------------------------------------------


func test_r6_cheap_and_steady() -> void:
	var long_frame: CharacterSprite = _lone(&"knight")
	var short_frame: CharacterSprite = _lone(&"knight")
	short_frame._phase = long_frame._phase  # breathing in step, so the two pose alike
	_play_lone(long_frame, 1.0)
	_play_lone(short_frame, 1.0)
	_cloth_of(short_frame)._links = _cloth_of(long_frame).links().duplicate()
	var held: PackedVector2Array = _cloth_of(long_frame).links()
	_cloth_of(short_frame)._wave_phase = _cloth_of(long_frame)._wave_phase
	_play_lone(long_frame, STEP)
	_play_lone(short_frame, STEP)
	_cloth_of(long_frame).step(2.0)
	_cloth_of(short_frame).step(0.1)
	assert_eq(
		_cloth_of(long_frame).links(),
		_cloth_of(short_frame).links(),
		"a 2 s frame moves it as a 0.1 s one"
	)
	assert_true(is_same(held, _cloth_of(long_frame).links()), "the same links array across frames")

	# A stall while the party sits at camp: no hero moved, yet each ribbon is laid out straight.
	var main: Main = _camped()
	var anchors: Dictionary[HeroCloth, Vector2] = {}
	for cloth: HeroCloth in _world_cloths(main):
		anchors[cloth] = cloth.links()[0]
	_cloth_frame(main, World.STALL_TICKS + 5)
	assert_true(main.world.catching_up(), "a stalled frame")
	for cloth: HeroCloth in _world_cloths(main):
		var links: PackedVector2Array = cloth.links()
		assert_lt(links[0].distance_to(anchors[cloth]), HeroCloth.JUMP, "(its hero stood still)")
		var along: Vector2 = links[1] - links[0]
		for index: int in links.size():
			var straight: Vector2 = links[0] + along * index
			assert_lt(links[index].distance_to(straight), 0.01, "catching up, laid out straight")
