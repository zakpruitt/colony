extends MainFixture
## Spec 130: the eight hero figures of the class sheet come into the game as drawn, each class as
## itself, on Deepglow sheets; spec 404's eight come in after them by the same rules. Headless Godot
## draws nothing, so these read the sheets, the rig's transforms and the views' textures; how they
## look is Zak's.

const SPEC_SHEETS: String = "res://specs/130-the-eight-heroes-in-deepglow/sheets"
## Spec 404's sheets, a class's poses (`<id>_poses.px`) among them.
const LATER_SHEETS: String = "res://specs/404-the-eight-new-figures/sheets"
const HEROES_DIR: String = "res://assets/sprites/heroes"
const KNIGHT: int = 1
## The parts the rig has not met: they ride the body and never turn on their own. The Tinker's
## drone hovers on its own instead (spec 134).
const EXTRAS: Dictionary[StringName, Array] = {
	&"rogue": [&"cape"],
	&"shepherd": [&"pet"],
}
## The Deepglow colours a figure's black is drawn in (`assets/style/deepglow.txt`).
const DARK: Array[StringName] = [&"fill", &"mid"]

## Per watched sprite, its opaque pixels, and the lowest row any of them was drawn in.
var _drawn_pixels: Dictionary[CharacterSprite, Array] = {}
var _sunk: Dictionary[CharacterSprite, int] = {}

# --- Helpers -------------------------------------------------------------------


## Every class with a figure of its own, in the content's order.
static func _classes() -> Array[StringName]:
	return classes_drawn()


## A hero of [param class_id] standing still in the test's tree, its own processing off.
func _standing(class_id: StringName) -> CharacterSprite:
	var sprite: CharacterSprite = CharacterSprite.for_hero(class_id)
	add_child_autofree(sprite)
	sprite.set_process(false)
	sprite.position = Vector2(200, 200)
	return sprite


static func _class_sheet(class_id: StringName) -> PixelSheet:
	return PixelSheet.load_sheet("%s/%s.png" % [HEROES_DIR, class_id])


## [param sprite]'s parts as they stand: offset, position and turn of each.
static func _posed(sprite: CharacterSprite) -> Dictionary[StringName, Transform2D]:
	var pose: Dictionary[StringName, Transform2D] = {}
	for node: Node in rig_of(sprite).get_children():
		var part: Sprite2D = node as Sprite2D
		pose[StringName(part.name)] = Transform2D(part.rotation, part.position + part.offset)
	return pose


## Fails unless each part of [param sprite] is within a pixel of [param rest] and unturned.
func _check_at_rest(
	sprite: CharacterSprite, rest: Dictionary[StringName, Transform2D], what: String
) -> void:
	var now: Dictionary[StringName, Transform2D] = _posed(sprite)
	for key: StringName in rest:
		var moved: float = now[key].origin.distance_to(rest[key].origin)
		assert_lte(moved, 1.0, "%s: %s back within a pixel (%.2f)" % [what, key, moved])
		assert_almost_eq(now[key].get_rotation(), 0.0, 0.001, "%s: %s not turned" % [what, key])
	var rig: Node2D = rig_of(sprite)
	assert_lte(rig.position.length(), 1.0, "%s: the body back in place" % what)
	assert_almost_eq(rig.rotation, 0.0, 0.001, "%s: the body upright" % what)
	assert_almost_eq(rig.scale, Vector2.ONE, Vector2.ONE * 0.001, "%s: the body its size" % what)


func _play_for(sprite: CharacterSprite, seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		sprite.advance(STEP)
		if _drawn_pixels.has(sprite):
			var sunk: int = _sunk.get(sprite, -1)
			_sunk[sprite] = maxi(sunk, _lowest_pixel(sprite))


## Every opaque pixel of [param sprite]'s parts (feet, a staff's foot, a cape's hem), each a part
## and the pixel's centre in that part's drawing.
static func _pixels_of(sprite: CharacterSprite) -> Array[Array]:
	var found: Array[Array] = []
	for node: Node in rig_of(sprite).get_children():
		var part: Sprite2D = node as Sprite2D
		if Pictures.is_played(sprite, part.name):
			continue
		var atlas: AtlasTexture = part.texture as AtlasTexture
		var image: Image = SpriteBounds.image_of(atlas.atlas)
		var region := Rect2i(atlas.region)
		for y: int in region.size.y:
			for x: int in region.size.x:
				if image.get_pixel(region.position.x + x, region.position.y + y).a >= 0.5:
					found.append([part, Vector2(x, y) + Vector2(0.5, 0.5)])
	return found


## The lowest row, from the pivot's, that any pixel of [param sprite] is drawn in now.
func _lowest_pixel(sprite: CharacterSprite) -> int:
	var lowest: int = -(1 << 30)
	var to_sprite: Transform2D = sprite.global_transform.affine_inverse()
	for foot: Array in _drawn_pixels[sprite]:
		var part: Sprite2D = foot[0]
		var centre: Vector2 = foot[1]
		var at: Vector2 = to_sprite * part.global_transform * (part.offset + centre)
		lowest = maxi(lowest, floori(at.y))
	return lowest


## The box, within [param region] of [param image], around its pixels in a class's colours.
static func _coloured(image: Image, region: Rect2i) -> Rect2i:
	var dark: Array[Color] = []
	for colour_name: StringName in DARK:
		dark.append(Deepglow.colour(colour_name))
	var box := Rect2i()
	for y: int in region.size.y:
		for x: int in region.size.x:
			var colour: Color = image.get_pixel(region.position.x + x, region.position.y + y)
			var black: bool = dark.any(
				func(each: Color) -> bool: return Color(colour, 1.0).to_rgba32() == each.to_rgba32()
			)
			if colour.a >= 0.5 and not black:
				var pixel := Rect2i(x, y, 1, 1)
				box = pixel if box.size == Vector2i.ZERO else box.merge(pixel)
	return box


## [param sheet]'s parts laid over one another in its order, on one canvas, each with the edge rim
## of [param class_id]'s colour that spec 131 draws on a picture.
static func _figure(sheet: PixelSheet, class_id: StringName) -> Image:
	var edge: Color = Deepglow.of_class(class_id).colour
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.parts(sheet, edge, Color.BLACK)
	var first: AtlasTexture = rimmed[StringName(sheet.part_names[0])] as AtlasTexture
	var source: Image = Pictures.shown(first.atlas)
	var figure: Image = Image.create_empty(sheet.size.x, sheet.size.y, false, Image.FORMAT_RGBA8)
	for part: String in sheet.part_names:
		figure.blend_rect(source, Rect2i(sheet.part(StringName(part)).region), Vector2i.ZERO)
	return figure


## A world of its own over a party of [param classes], synced once: the sprites it makes.
func _world_of(classes: Array[StringName]) -> World:
	var sim := Simulation.new(Main.SIMULATION_SEED)
	for place: int in classes.size():
		ColonyTest.stand_in(sim.party, classes[place], place)
	var world := World.new()
	world.simulation = sim
	add_child_autofree(world)
	world.set_process(false)
	world.sync(0.0)
	return world


# --- R1 ------------------------------------------------------------------------


func test_r1_the_sheets_are_the_approved_ones() -> void:
	# Spec 404's are the approved ones whole, those of the poses too.
	var later: PackedStringArray = DirAccess.get_files_at(LATER_SHEETS)
	assert_eq(later.size(), 12, "setup: eight figures and four sheets of poses")
	for file: String in later:
		assert_eq(
			FileAccess.get_file_as_bytes("%s/%s" % [HEROES_DIR, file]),
			FileAccess.get_file_as_bytes("%s/%s" % [LATER_SHEETS, file]),
			"%s: the approved one, byte for byte" % file
		)
	var compared: int = 0
	# Spec 233 adds a crown to the header: a sheet is the approved one but for that line.
	var crown := RegEx.create_from_string("\ncrown = \\d+,\\d+\n")
	for id: StringName in _classes():
		var approved: String = "%s/%s.px" % [SPEC_SHEETS, id]
		if FileAccess.file_exists(approved):  # a hero who came later has none there
			var used: String = FileAccess.get_file_as_string("%s/%s.px" % [HEROES_DIR, id])
			assert_eq(
				crown.sub(used, "\n").to_utf8_buffer(),
				FileAccess.get_file_as_bytes(approved),
				"%s: the sheet is the approved one, byte for byte" % id
			)
			compared += 1
		var json: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("%s/%s.json" % [HEROES_DIR, id])
		)
		assert_true(json is Dictionary, "%s: baked" % id)
		if json is Dictionary:
			var palette: String = (json as Dictionary).get("palette", "")
			assert_eq(palette, "deepglow", "%s: Deepglow" % id)
		var sheet: PixelSheet = _class_sheet(id)
		assert_not_null(sheet, "%s: the baked sheet loads" % id)
		if sheet != null:
			assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "%s: read as Deepglow" % id)
	assert_gt(compared, 0, "the spec holds sheets of heroes there are")
	assert_push_error_count(0)


# --- R2 ------------------------------------------------------------------------


func test_r2_every_class_is_drawn_as_itself() -> void:
	var classes: Array[StringName] = _classes()
	for id: StringName in classes:
		var def: HeroClassDef = Content.hero_class(id)
		assert_eq(def.looks_like, &"", "%s names no other class" % id)
		assert_eq(def.look(), id, "%s is drawn as itself" % id)
	for four: Array[StringName] in class_parties():
		var world: World = _world_of(four)
		var heroes: Array[Hero] = world.simulation.party.heroes
		for place: int in four.size():
			var sprite: CharacterSprite = world.character(heroes[place].id)
			assert_not_null(sprite, "%s has a sprite" % four[place])
			if sprite == null:
				continue
			var path: String = SpriteBounds.sheet_of(sprite).resource_path
			assert_eq(path, "%s/%s.png" % [HEROES_DIR, four[place]], "%s's own sheet" % four[place])
		world.queue_free()
	assert_push_error_count(0)


# --- R3 ------------------------------------------------------------------------


func test_r3_parts_in_file_order_and_extras_ride_the_body() -> void:
	for id: StringName in _classes():
		var sprite: CharacterSprite = _standing(id)
		var names: PackedStringArray = []
		for part: Sprite2D in SpriteBounds.parts_of(sprite):
			names.append(part.name)
		assert_eq(names, _class_sheet(id).part_names, "%s: parts drawn in the file's order" % id)
	var knight: CharacterSprite = _standing(&"knight")
	var arm: Sprite2D = sprite_part(knight, &"arm")
	var weapon: Sprite2D = sprite_part(knight, &"weapon")
	assert_gt(arm.get_index(), weapon.get_index(), "the knight's arm draws over its weapon")
	var sheet: PixelSheet = _class_sheet(&"knight")
	var grip := Vector2(sheet.part_pivot(&"weapon") - sheet.part_pivot(&"arm"))
	knight.play_attack(0.4, false)
	_play_for(knight, 0.2)
	assert_gt(absf(arm.rotation), 0.1, "the arm is turned in the wind-up")
	assert_almost_eq(weapon.position, arm.transform * grip, Vector2.ONE * 0.01, "grip on the arm")
	_play_for(knight, 0.25)
	assert_almost_eq(weapon.position, arm.transform * grip, Vector2.ONE * 0.01, "and struck")

	for id: StringName in EXTRAS:
		var sprite: CharacterSprite = _standing(id)
		var rest: Dictionary[StringName, Transform2D] = _posed(sprite)
		sprite.play_walk()
		sprite.set_facing(-1)
		var leaned: bool = false
		for i: int in 40:
			sprite.advance(STEP)
			leaned = leaned or absf(rig_of(sprite).rotation) > 0.01
			for extra: StringName in EXTRAS[id]:
				var part: Sprite2D = sprite_part(sprite, extra)
				assert_eq(part.get_parent(), rig_of(sprite), "%s's %s rides the body" % [id, extra])
				var now: Transform2D = _posed(sprite)[extra]
				assert_eq(now, rest[extra], "%s's %s keeps its place on the body" % [id, extra])
		assert_true(leaned, "%s leans as it walks" % id)
		var mirror: Node2D = rig_of(sprite).get_parent() as Node2D
		assert_eq(mirror.scale, Vector2(-1, 1), "%s is mirrored" % id)
		sprite.play_hit()
		_play_for(sprite, 0.1)
		sprite.play_move(&"spin", 0.2)
		for i: int in 30:
			sprite.advance(STEP)
			for extra: StringName in EXTRAS[id]:
				assert_eq(
					sprite_part(sprite, extra).rotation, 0.0, "%s's %s never turns" % [id, extra]
				)
	assert_push_error_count(0)


# --- R4 ------------------------------------------------------------------------


func test_r4_every_move_on_every_class() -> void:
	var states: Array[StringName] = [
		&"walk", &"melee", &"ranged", &"cancel", &"hit", &"death", &"sit", &"all_at_once"
	]
	states.append_array(AbilityDef.MOVES)
	states.append_array([CharacterMoves.HOP, CharacterMoves.CHEER])
	for id: StringName in _classes():
		var sprite: CharacterSprite = _standing(id)
		var rest: Dictionary[StringName, Transform2D] = _posed(sprite)
		_drawn_pixels[sprite] = _pixels_of(sprite)
		for state: StringName in states:
			match state:
				&"walk":
					sprite.play_walk()
					_play_for(sprite, 1.0)
					sprite.play_idle()
				&"melee", &"ranged":
					sprite.play_attack(0.4, state == &"ranged")
				&"cancel":
					sprite.play_attack(0.4, false)
					_play_for(sprite, 0.2)
					sprite.cancel_attack()
				&"hit":
					sprite.play_hit()
				&"death":
					sprite.play_death()
					_play_for(sprite, 1.0)
					sprite.revive()
				&"sit":
					sprite.sitting = true
					_play_for(sprite, 1.0)
					sprite.sitting = false
				&"all_at_once":
					# A big swing leaning in, over a strike, while walking, hit as it lands.
					sprite.play_walk()
					sprite.play_attack(0.3, false)
					sprite.play_move(&"heavy_swing", 0.3)
					_play_for(sprite, 0.28)
					sprite.play_hit()
					_play_for(sprite, 0.3)
					sprite.play_idle()
				_:
					sprite.play_move(state, 0.3)
			_play_for(sprite, 1.5)
			_check_at_rest(sprite, rest, "%s after %s" % [id, state])
			if state == &"sit":
				_sunk[sprite] = -1  # sitting sinks a pixel on purpose (CharacterSprite.SIT_DROP)
		for work: StringName in CharacterMoves.LOOPS:
			sprite.play_move(work, 0.0)
			_play_for(sprite, 1.0)
			sprite.play_move(&"", 0.0)
			_check_at_rest(sprite, rest, "%s after %s" % [id, work])
		assert_lte(_sunk[sprite], 0, "%s: no pixel sinks under the floor row in any move" % id)
		# The feet stand on the pivot's row, as the old sheets' did.
		var box: Rect2i = SpriteBounds.box_of(sprite)
		assert_eq(box.end.y, 1, "%s: its lowest pixels are on the floor pixel" % id)
		assert_eq(_class_sheet(id).pivot, Vector2i(15, 31), "%s: the canvas pivot is 15,31" % id)

	# A monster's sheet is not a Deepglow one: it leans about its pivot as it always has.
	for id: StringName in Content.monster_ids():
		var monster: CharacterSprite = CharacterSprite.for_monster(id)
		add_child_autofree(monster)
		monster.set_process(false)
		monster.play_walk()
		monster.play_attack(0.3, false)
		var lifted: float = 0.0
		for i: int in 60:
			monster.advance(STEP)
			lifted = maxf(lifted, _lift(monster))
		assert_eq(lifted, 0.0, "%s leans about its pivot, unlifted" % id)

	var main: Main = _main()
	for i: int in 30:
		_frame(main)
	var heroes: Array[Hero] = main.simulation.party.heroes
	var e: Expedition = main.simulation.expedition
	var lead: CharacterSprite = main.world.character(heroes[0].id)
	var lead_feet: Vector2 = WorldPlaces.feet(e.hero_position(heroes[0].id))
	for hero: Hero in heroes:
		var apart: Vector2 = WorldPlaces.feet(e.hero_position(hero.id)) - lead_feet
		var shown: Vector2 = main.world.character(hero.id).position - lead.position
		assert_almost_eq(shown, apart, Vector2.ONE * 0.5, "%d keeps its spacing" % hero.id)
	assert_push_error_count(0)


## The lift is worked out every frame for every hero: standing still it turns no hulls, and in a
## heavy swing, a walk or a breath it is what turning every part's whole hull gives.
func test_r4_a_lift_costs_nothing_standing_still() -> void:
	for id: StringName in _classes():
		var sprite: CharacterSprite = _standing(id)
		sprite.advance(STEP)
		sprite.hulls.reads = 0
		var worst: float = 0.0
		for i: int in roundi(3.0 / STEP):
			sprite.advance(STEP)
			worst = maxf(worst, absf(_lift(sprite) - _full_lift(sprite, id)))
		assert_eq(sprite.hulls.reads, 0, "%s standing still turns no hulls" % id)
		var swung: float = 0.0
		for state: StringName in [&"heavy_swing", &"walk"]:
			if state == &"walk":
				sprite.play_walk()
			else:
				sprite.play_move(state, 0.3)
			for i: int in roundi(1.0 / STEP):
				sprite.advance(STEP)
				var full: float = _full_lift(sprite, id)
				swung = maxf(swung, full)
				worst = maxf(worst, absf(_lift(sprite) - full))
			sprite.play_idle()
		assert_gt(sprite.hulls.reads, 0, "%s turns its hulls in a swing" % id)
		assert_gt(swung, 0.0, "%s is lifted in a heavy swing" % id)
		assert_almost_eq(worst, 0.0, 0.001, "%s: the shortcut lifts it as the whole hulls do" % id)


## How far [param sprite]'s hulls lift it in the pose it was last given.
static func _lift(sprite: CharacterSprite) -> float:
	return sprite.hulls.tip_lift(
		sprite._rig_turn, sprite._rig_scale, sprite._part_turn, sprite._part_nudge
	)


## How far [param sprite]'s lowest pixel sinks below the floor (1 below its pivot) as it is posed
## now, turning every corner of every part's hull, none left out.
static func _full_lift(sprite: CharacterSprite, class_id: StringName) -> float:
	var path: String = "%s/%s.png" % [HEROES_DIR, class_id]
	var hulls: Dictionary = SheetHulls.of(_class_sheet(class_id), path)
	var rig := Transform2D(sprite._rig_turn, sprite._rig_scale, 0.0, Vector2.ZERO)
	var low: float = -INF
	for key: StringName in hulls:
		if Pictures.is_played(sprite, key):
			continue
		var part: Sprite2D = sprite_part(sprite, key)
		var corners: PackedVector2Array = hulls[key]
		for corner: Vector2 in corners:
			low = maxf(low, (rig * part.transform * (part.offset + corner)).y)
	return maxf(low - 1.0, 0.0)


# --- R5 ------------------------------------------------------------------------


func test_r5_bubbles_clear_the_tallest_hat() -> void:
	var sheet: PixelSheet = _class_sheet(&"mage")
	var hat: int = SpriteBounds.opaque(sheet.part(&"head")).position.y
	var highest: int = 32
	for id: StringName in _classes():
		var other: PixelSheet = _class_sheet(id)
		var top: int = 32
		for part: String in other.part_names:
			top = mini(top, SpriteBounds.opaque(other.part(StringName(part))).position.y)
		# A bar, a mark and a bubble stand over the top of its bounds.
		var bounds: Rect2i = SpriteBounds.box_of(_standing(id))
		assert_eq(bounds.position.y, top - other.pivot.y, "%s: they clear its head" % id)
		highest = mini(highest, top)
	assert_eq(hat, highest, "no figure stands higher than the Mage's hat")

	var sim := Simulation.new(Main.SIMULATION_SEED)
	var wearer: int = ColonyTest.stand_in(sim.party, &"mage").id
	var main: Main = _main_of(sim, ROOM_LARGE)
	_frame(main)
	var mage: CharacterSprite = main.world.character(wearer)
	assert_eq(SpriteBounds.sheet_of(mage).resource_path, "%s/mage.png" % HEROES_DIR, "the mage")
	assert_eq(SpriteBounds.box_of(mage).position.y, hat - sheet.pivot.y, "bounds top: the hat")
	var body: Rect2 = SpriteBounds.body_rect(mage)
	var hat_top: float = mage.position.y + World.FEET_LIFT.y + hat - sheet.pivot.y
	assert_eq(body.position.y, hat_top, "the body's top is the hat's top row")
	var mark_row: float = body.position.y - StatusMarks.MARK_GAP - StatusMarks.MARK
	assert_lt(mark_row + StatusMarks.MARK, hat_top + 0.5, "a mark's row clears the hat")

	main.world.say(wearer, "Mind the hat.")
	_frame(main, 0)
	var bubble: SpeechBubble = main.ui.bubbles.bubble_of(wearer)
	assert_not_null(bubble, "the mage says it")
	if bubble != null:
		assert_eq(
			bubble.head.y, float(hat - sheet.pivot.y) + World.FEET_LIFT.y, "it sits on the hat"
		)
		var head: Vector2 = mage.global_position + Vector2(0, SpriteBounds.box_of(mage).position.y)
		var head_ui: Vector2 = main.ui.world_to_ui(
			main.world_viewport.get_canvas_transform() * head
		)
		assert_lt(bubble.reach().position.y + bubble.size.y, head_ui.y, "the panel over the hat")
	# A damage number starts where it did: a share of the canvas, still 32 pixels tall.
	assert_eq(SpriteBounds.canvas_height(mage), 32.0, "the canvas is 32 tall")
	assert_push_error_count(0)


# --- R6 ------------------------------------------------------------------------


func test_r6_pictures_come_from_the_hero_sheet() -> void:
	for id: StringName in _classes():
		var picture: Texture2D = HeroPortrait.of(id)
		assert_not_null(picture, "%s has a picture" % id)
		if picture == null:
			continue
		assert_eq(picture.get_size(), Vector2(16, 16), "%s: 16x16" % id)
		assert_same(HeroPortrait.of(id), picture, "%s: made once" % id)
		var sheet: PixelSheet = _class_sheet(id)
		var head: AtlasTexture = sheet.part(&"head")
		var lit: Rect2i = _coloured(Pictures.shown(head.atlas), Rect2i(head.region))
		assert_ne(lit.size, Vector2i.ZERO, "%s's head has its colours" % id)
		var cut: Vector2i = Pictures.place_in(_figure(sheet, id), Pictures.shown(picture))
		assert_ne(cut, -Vector2i.ONE, "%s: the picture is cut from the figure at rest" % id)
		var named_by: Rect2i = HeroPortrait.NAMED_BY.get(id, Rect2i())
		for axis: int in 2:
			var spare: int = 16 - lit.size[axis]
			if axis == 0 and named_by.has_area():
				# The Lamplighter's lamp stands to its side: held whole, at the picture's edge.
				assert_eq(cut.x + 16, named_by.end.x, "%s: as far as what names it" % id)
				continue
			if spare < 0:
				# Wider than the square (the Druid's antlers): as much of one end cut as the other.
				assert_between(
					cut[axis] - lit.position[axis] + spare / 2, 0, 1, "%s: on their middle" % id
				)
				continue
			assert_between(
				lit.position[axis] - cut[axis], 0, spare, "%s: it holds the head's colours" % id
			)
		var card: RosterCard = RosterCard.for_hero(Hero.new(90, Content.hero_class(id)), true, 200)
		add_child_autofree(card)
		assert_same(card.picture.texture_normal, picture, "%s: the roster card shows it" % id)
		var tallied: TextureRect = autofree(TextureRect.new())
		HeroPortrait.dress(tallied, Hero.new(91, Content.hero_class(id)), null)
		assert_same(tallied.texture, picture, "the tally's portrait, dressed as it dresses them")

	# A head whose colours span more than the square is centred on them across that side.
	assert_eq(HeroPortrait._hold(0, 3, 20), 5, "a span of 20 from 3: centred")
	assert_eq(HeroPortrait._hold(5, 3, 10), 3, "a span of 10 from 3: moved to hold its start")
	assert_eq(HeroPortrait._hold(-8, 3, 10), -3, "and to hold its end")
	assert_eq(HeroPortrait._hold(0, 3, 10), 0, "left where it holds the span")

	assert_eq(HeroFrameView.ICON_BOX, Rect2(6, 6, 28, 28), "the frame's box (spec 208)")
	assert_eq(HeroFrameView.ICON_SIZE, Vector2(16, 16), "its picture's size as it was")
	assert_eq(HeroWindow.PORTRAIT_BOX, Rect2(0, 0, 28, 28), "the hero window's box, the frame's")
	assert_eq(RosterCard.BOX, Vector2(46, 36), "the roster card's landscape")
	assert_eq(RosterCard.PICTURE, Vector2(32, 32), "twice the source size at Camp")
	assert_eq(TallyWindow.PORTRAIT, Vector2(16, 16), "the tally's (spec 213)")

	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		for four: Array[StringName] in class_parties():
			var main: Main = _main(room)
			var heroes: Array[Hero] = main.simulation.party.heroes
			for place: int in 4:
				var hero: Hero = ColonyTest.stand_in(main.simulation.party, four[place], place)
				main.hud.frames[place].show_hero(hero)
			_frame(main)
			for place: int in 4:
				var hero: Hero = heroes[place]
				var picture: Texture2D = HeroPortrait.of(hero.class_id)
				var frame: HeroFrameView = main.hud.frames[place]
				assert_same(frame.icon.texture, picture, "%s: the frame shows it" % hero.class_id)
				assert_eq(frame.icon.size, HeroFrameView.ICON_SIZE, "in the frame's box")
				main.hud.hero_windows.open(hero.id)
				_frame(main)
				var window: HeroWindow = main.hud.hero_windows.window_of(hero.id)
				assert_same(
					window.portrait.texture, picture, "%s: the window shows it" % hero.class_id
				)
				assert_eq(window.portrait.size, Vector2(16, 16), "at its own size, as on the frame")
			main.queue_free()
	var played: Main = _main()
	_frame(played)
	for place: int in 4:
		var hero: Hero = played.simulation.party.heroes[place]
		var picture: Texture2D = HeroPortrait.of(hero.class_id)
		assert_same(played.hud.tally.portraits[place].texture, picture, "the tally shows it")
	assert_push_error_count(0)


# --- R7 ------------------------------------------------------------------------


func test_r7_they_glow_flash_and_tint() -> void:
	var main: Main = _main()
	_frame(main)
	var knight: CharacterSprite = main.world.character(KNIGHT)
	assert_true(knight.look.is_deepglow(), "the knight is on a Deepglow sheet")
	assert_eq(knight.z_index, World.DEEPGLOW_Z, "over the darkness")
	assert_false(knight.z_as_relative, "at that z whatever stands over it")
	var drawn: Array[CanvasItem] = [knight]
	for node: Node in knight.find_children("*", "Node2D", true, false):
		drawn.append(node as CanvasItem)
	for item: CanvasItem in drawn:
		assert_ne(item.visibility_layer & WorldGlow.LAYER, 0, "%s glows" % item.name)
	var node: Node = knight.get_parent()
	while node is CanvasItem:
		assert_ne((node as CanvasItem).visibility_layer & WorldGlow.LAYER, 0, "%s" % node.name)
		node = node.get_parent()

	var flash: ShaderMaterial = rig_of(knight).material as ShaderMaterial
	knight.play_hit()
	knight.advance(0.01)
	var flashed: float = flash.get_shader_parameter("flash")
	assert_eq(flashed, 1.0, "a hit flashes it white")
	knight.advance(0.5)
	flashed = flash.get_shader_parameter("flash")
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
	var tinted: float = flash.get_shader_parameter("tint_share")
	assert_gt(tinted, 0.0, "in the shader it draws with")
	assert_push_error_count(0)
