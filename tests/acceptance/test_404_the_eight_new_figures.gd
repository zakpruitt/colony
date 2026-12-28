extends LooksFixture
## Spec 404: the eight new heroes stand in the game as Zak picked them, each in its own colour, with
## its own figure, picture and artifact, and four of them can hold other poses than their figure's.
## Headless Godot draws nothing, so these read the sheets, the textures the parts are drawn with and
## the rig's transforms; how they look is Zak's. That the sheets are the approved ones is
## test_130's, and the ribbons are test_132's.

const SPEC_SHEETS: String = "res://specs/404-the-eight-new-figures/sheets"
## What a class's sheet of poses is called after its id.
const POSES: String = "_poses"
## The colour of each of the eight.
const COLOURS: Dictionary[StringName, String] = {
	&"shellback": "ffae10",
	&"charmer": "b8d020",
	&"reaper": "8494ff",
	&"enforcer": "dcf1ff",
	&"lamplighter": "35e4ff",
	&"clockmaker": "ffaebe",
	&"druid": "7dff5a",
	&"shepherd": "ccb0ff",
}
## How far apart the colours of two who may stand together are, in OKLab times 100, at the least.
const TOLD_APART: float = 10.0
## The one pair nearer than that: the Witch Doctor leaves the game as the new cast comes into it, so
## it is not to stand beside the Reaper.
const LET_BE: Array[StringName] = [&"reaper", &"witch_doctor"]
## What names a hero on its picture besides its eyes, on its sheet's canvas: the Shellback's stalks,
## the Druid's mask, the brim of the Clockmaker's hat, the Lamplighter's lamp and the whole curl of
## the Shepherd's crook.
const NAMED_BY: Dictionary[StringName, Rect2i] = {
	&"shellback": Rect2i(13, 0, 10, 6),
	&"druid": Rect2i(12, 9, 8, 5),
	&"clockmaker": Rect2i(10, 5, 11, 1),
	&"lamplighter": Rect2i(23, 3, 5, 8),
	&"shepherd": Rect2i(19, 0, 9, 6),
}
## Each of the eight's artifact, by its picture's name.
const ARTIFACTS: Dictionary[StringName, StringName] = {
	&"shellback": &"shellbacks_old_shell",
	&"charmer": &"charmers_flute",
	&"reaper": &"reapers_hourglass",
	&"enforcer": &"enforcers_puck",
	&"lamplighter": &"lamplighters_matchbox",
	&"clockmaker": &"clockmakers_key",
	&"druid": &"druids_acorn",
	&"shepherd": &"shepherds_bell",
}
const ARTIFACT_SHEET: String = "res://assets/sprites/ui/pictures_artifacts.png"
## How many of a picture's 256 pixels are inked in one of two artifacts and not in the other, at the
## least, for the two to be told apart by their shapes alone.
const SHAPES_APART: int = 40
const VERDIGRIS: StringName = &"knight_verdigris"
const AREA: StringName = &"mossy_hollow"
## Room for floating-point error, in pixels.
const NEAR: float = 0.001

# --- Helpers -------------------------------------------------------------------


## The eight, as the spec's folder of sheets names them; with [param posed], those of them with a
## sheet of poses.
static func _the_eight(posed: bool = false) -> Array[StringName]:
	var found: Array[StringName] = []
	for file: String in DirAccess.get_files_at(SPEC_SHEETS):
		var id: String = file.get_basename()
		if file.get_extension() == "px" and id.ends_with(POSES) == posed:
			found.append(StringName(id.trim_suffix(POSES)))
	return found


## A hero of [param class_id] standing in the test's tree as it is first seen, moved on by
## [method _live] alone.
func _hero_of(class_id: StringName) -> CharacterSprite:
	var sprite: CharacterSprite = CharacterSprite.for_hero(class_id)
	add_child_autofree(sprite)
	sprite.set_process(false)
	_life_of(sprite).set_process(false)
	sprite.advance(0.0)
	return sprite


## Two heroes of [param class_id] made as if at one moment, so they breathe and blink as one.
func _twins(class_id: StringName) -> Array[CharacterSprite]:
	var count: int = CharacterSprite._created
	var one: CharacterSprite = _hero_of(class_id)
	CharacterSprite._created = count
	return [one, _hero_of(class_id)]


static func _life_of(sprite: CharacterSprite) -> HeroLife:
	return sprite.get_node("Mirror/Life") as HeroLife


## [param seconds] of frames of [param sprite], in each of which it is asked for [param pose], if
## any is given: posed, and its life moved on, as the world and the life's own _process do in the
## game.
static func _live(sprite: CharacterSprite, seconds: float = STEP, pose: StringName = &"") -> void:
	for i: int in maxi(roundi(seconds / STEP), 1):
		if not pose.is_empty():
			sprite.hold_pose(pose)
		sprite.advance(STEP)
		_life_of(sprite).advance(STEP)


## Moves [param sprite] on by [param seconds], and past the blink it is in then, if any, in
## [param pose].
static func _live_awake(sprite: CharacterSprite, seconds: float, pose: StringName = &"") -> void:
	_live(sprite, seconds, pose)
	while _life_of(sprite).blinking():
		_live(sprite, STEP, pose)


## Moves [param sprite] on to the first frame of its next blink, in [param pose]; fails if none
## comes in 5 s.
func _to_a_blink(sprite: CharacterSprite, what: String, pose: StringName = &"") -> void:
	for i: int in 300:
		if _life_of(sprite).blinking():
			return
		_live(sprite, STEP, pose)
	fail_test("%s: never blinks" % what)


static func _sheet_of(class_id: StringName) -> PixelSheet:
	return PixelSheet.load_sheet(_hero_sheet(class_id))


## [param class_id]'s poses as its second sheet names them: by pose, by the part of the figure each
## of its parts stands in for, that part's name on the sheet.
static func _poses_of(class_id: StringName) -> Dictionary[StringName, Dictionary]:
	var found: Dictionary[StringName, Dictionary] = {}
	for name_there: String in _sheet_of(class_id + POSES).part_names:
		for part: String in _sheet_of(class_id).part_names:
			if name_there.ends_with("_" + part):
				var pose := StringName(name_there.trim_suffix("_" + part))
				if not found.has(pose):
					found[pose] = {}
				found[pose][StringName(part)] = StringName(name_there)
	return found


## The texture each part of [param sprite] is drawn with now, in the order they are drawn.
static func _textures(sprite: CharacterSprite) -> Dictionary[StringName, Texture2D]:
	var found: Dictionary[StringName, Texture2D] = {}
	for node: Node in rig_of(sprite).get_children():
		found[StringName(node.name)] = (node as Sprite2D).texture
	return found


## Where each part of [param sprite] stands now: its offset, position and turn, as text.
static func _stood_at(sprite: CharacterSprite) -> Dictionary[StringName, String]:
	var found: Dictionary[StringName, String] = {}
	for node: Node in rig_of(sprite).get_children():
		var part: Sprite2D = node as Sprite2D
		found[StringName(part.name)] = "%s from %s" % [part.offset, part.transform]
	return found


## Fails unless [param sprite] draws each part with the very texture [param own] has for it.
func _assert_drawn_with(
	sprite: CharacterSprite, own: Dictionary[StringName, Texture2D], what: String
) -> void:
	var now: Dictionary[StringName, Texture2D] = _textures(sprite)
	for part: StringName in own:
		assert_same(now[part], own[part], "%s: its %s" % [what, part])


## The pixels [param texture] draws: each opaque one, and its colour if it is lit (the dark ones
## take the rim, so theirs is left out).
static func _drawing(texture: Texture2D) -> Dictionary[Vector2i, String]:
	var found: Dictionary[Vector2i, String] = {}
	var image: Image = Pictures.shown(texture)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a >= 0.5:
				var lit: bool = maxi(pixel.r8, maxi(pixel.g8, pixel.b8)) > DARK_BYTE
				found[Vector2i(x, y)] = pixel.to_html(false) if lit else "dark"
	return found


## [param sprite]'s parts as drawn now, laid over one another at rest on one canvas.
static func _laid_together(sprite: CharacterSprite) -> Image:
	var canvas: Image = null
	for node: Node in rig_of(sprite).get_children():
		var picture: Image = Pictures.shown((node as Sprite2D).texture)
		if canvas == null:
			canvas = Image.create_empty(
				picture.get_width(), picture.get_height(), false, Image.FORMAT_RGBA8
			)
		canvas.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i.ZERO)
	return canvas


## How many images and sheets have been made in this process to draw a hero from.
static func _made_so_far() -> Array[int]:
	return [
		HeroPoses.made,
		SpriteLook.dyed_made,
		DeepglowRim.made,
		HeroLife.made,
		SheetHulls._read.size(),
		PixelSheet._cache.size(),
	]


## [param colour] in OKLab, times 100: the distance between two is how unlike they look.
static func _as_seen(colour: Color) -> Vector3:
	var c: Color = colour.srgb_to_linear()
	var l: float = pow(0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b, 1.0 / 3.0)
	var m: float = pow(0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b, 1.0 / 3.0)
	var s: float = pow(0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b, 1.0 / 3.0)
	var seen := Vector3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
	)
	return seen * 100.0


static func _colours_apart(one: StringName, other: StringName) -> float:
	var a: Vector3 = _as_seen(Deepglow.of_class(one).colour)
	return a.distance_to(_as_seen(Deepglow.of_class(other).colour))


# --- R1 ------------------------------------------------------------------------


func test_r1_none_looks_like_another() -> void:
	assert_eq(_the_eight().size(), 8, "setup: the spec holds eight figures")
	for id: StringName in _the_eight():
		assert_not_null(Content.hero_class(id), "%s is in the game" % id)
	var drawn: Dictionary[int, StringName] = {}
	for id: StringName in Content.hero_class_ids():
		assert_eq(Content.hero_class(id).looks_like, &"", "%s looks like no other" % id)
		assert_eq(
			HeroLooks.sheet_for(id, &""), StringName(_hero_sheet(id)), "%s: from its sheet" % id
		)
		var figure: CharacterSprite = CharacterSprite.for_hero(id)
		var shape: int = _laid_together(figure).get_data().hex_encode().hash()
		assert_false(drawn.has(shape), "%s is drawn as %s is" % [id, drawn.get(shape, &"none")])
		drawn[shape] = id
		figure.free()
	assert_push_error_count(0)


# --- R2 ------------------------------------------------------------------------


func test_r2_two_who_stand_together_are_told_apart() -> void:
	for id: StringName in _the_eight():
		var tone: DeepglowTone = Deepglow.of_class(id)
		assert_eq(tone.colour.to_html(false), COLOURS[id], "%s's colour" % id)
		for channel: int in 3:
			var own: float = tone.colour[channel]
			var hot: float = tone.hot[channel]
			var dim: float = tone.dim[channel]
			assert_almost_eq(hot, lerpf(own, 1.0, 0.72), 1.0 / 255.0, "%s_hot" % id)
			assert_almost_eq(dim, own * 0.42, 1.0 / 255.0, "%s_dim" % id)
	var ids: Array[StringName] = Content.hero_class_ids()
	for i: int in ids.size():
		for j: int in i:
			var pair: Array[StringName] = [ids[i], ids[j]]
			var alike: bool = Content.hero_class(ids[i]).role == Content.hero_class(ids[j]).role
			# Two of one role never stand together: a party has one hero of each.
			if alike or (LET_BE.has(ids[i]) and LET_BE.has(ids[j])):
				continue
			assert_gte(_colours_apart(ids[i], ids[j]), TOLD_APART, "%s and %s" % pair)
	assert_push_error_count(0)


# --- R3, R4 --------------------------------------------------------------------


func test_r3_the_eyes_ride_the_head() -> void:
	var snail: CharacterSprite = _hero_of(&"shellback")
	var head: Sprite2D = sprite_part(snail, &"head")
	var stalks: Sprite2D = sprite_part(snail, &"stalks")
	var eyes: Array[Vector2i] = _sheet_of(&"shellback").eyes(&"stalks")
	assert_false(eyes.is_empty(), "the Shellback's eyes are on its stalks")
	var acts: Dictionary[String, Callable] = {
		"breathing": snail.play_idle,
		"walking": snail.play_walk,
		"striking": snail.play_attack.bind(0.3, false),
		"hit": snail.play_hit,
		"swinging": snail.play_move.bind(&"heavy_swing", 0.3),
		"sitting": snail.set.bind(&"sitting", true),
		"falling": snail.play_death,
	}
	for act: String in acts:
		acts[act].call()
		var off: float = 0.0
		var turned: float = 0.0
		var heights: Dictionary[float, bool] = {}
		for i: int in 120:
			snail.advance(STEP)
			turned = maxf(turned, absf(head.rotation))
			heights[head.offset.y] = true
			for eye: Vector2i in eyes:
				var on_head: Vector2 = head.transform * (head.offset + Vector2(eye))
				var drawn: Vector2 = stalks.transform * (stalks.offset + Vector2(eye))
				off = maxf(off, drawn.distance_to(on_head))
		assert_almost_eq(off, 0.0, NEAR, "%s, its eyes stay where they are on its head" % act)
		if act == "breathing":
			assert_eq(heights.size(), 2, "(its head bobs as it breathes)")
		elif act != "walking":
			assert_gt(turned, 0.05, "(%s turns its head)" % act)

	var fill: Color = Deepglow.colour(&"fill")
	for id: StringName in _the_eight():
		var sheet: PixelSheet = _sheet_of(id)
		var hero: CharacterSprite = _hero_of(id)
		_to_a_blink(hero, id)
		var on_figure: Dictionary[Vector2i, bool] = {}
		for part: String in sheet.part_names:
			var picture: Image = Pictures.shown(sprite_part(hero, part).texture)
			for eye: Vector2i in sheet.eyes(StringName(part)):
				assert_eq(picture.get_pixelv(eye), fill, "%s: its eye shut at %s" % [id, eye])
				# The lamb has eyes of its own, by the floor.
				if part != "pet":
					on_figure[eye] = true
		assert_false(on_figure.is_empty(), "%s has eyes" % id)

		var box: Rect2i = SpriteBounds.box_of(hero)
		# The Shepherd's lamb is in its picture whether or not its box counts it.
		if sheet.has_part(&"pet"):
			var lamb: Rect2i = SpriteBounds.opaque(sheet.part(&"pet"))
			box = box.merge(Rect2i(lamb.position - sheet.pivot, lamb.size))
		var whole: Image = HeroPortrait.full_picture(id, &"").get_image()
		assert_eq(whole.get_size(), box.size, "(the whole figure is its box)")
		var at: Vector2i = Pictures.place_in(_on_canvas(whole, box, sheet), _picture_of(id))
		assert_ne(at, -Vector2i.ONE, "%s: its picture is cut from its figure" % id)
		var cut := Rect2i(at, Vector2i.ONE * HeroPortrait.SIZE)
		for eye: Vector2i in on_figure:
			assert_true(cut.has_point(eye), "%s: its eye at %s in %s" % [id, eye, cut])
		var named_by: Rect2i = NAMED_BY.get(id, cut)
		assert_true(cut.encloses(named_by), "%s: what names it, %s, in %s" % [id, named_by, cut])
	assert_push_error_count(0)


static func _picture_of(class_id: StringName) -> Image:
	return Pictures.shown(HeroPortrait.of(class_id))


## [param whole], a figure cut to its pixels, back where [param box] (from the pivot) has it on
## [param sheet]'s canvas.
static func _on_canvas(whole: Image, box: Rect2i, sheet: PixelSheet) -> Image:
	var canvas: Image = Image.create_empty(sheet.size.x, sheet.size.y, false, Image.FORMAT_RGBA8)
	var picture: Image = whole.duplicate() as Image
	picture.convert(Image.FORMAT_RGBA8)
	canvas.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), box.position + sheet.pivot)
	return canvas


# --- R6 ------------------------------------------------------------------------


func test_r6_a_pose_is_held() -> void:
	assert_eq(_the_eight(true).size(), 4, "setup: the spec holds four sheets of poses")
	for id: StringName in _the_eight(true):
		var hero: CharacterSprite = _hero_of(id)
		var own: Dictionary[StringName, Texture2D] = _textures(hero)
		var poses: Dictionary[StringName, Dictionary] = _poses_of(id)
		for pose: StringName in poses:
			var what: String = "%s %s" % [id, pose]
			var places: Dictionary[StringName, String] = _stood_at(hero)
			hero.hold_pose(pose)
			_assert_stands_in(hero, id, poses[pose], own, places)
			_assert_rimmed_as_one(hero, what)
			var held: Dictionary[StringName, Texture2D] = _textures(hero)
			assert_ne(held, own, "%s: another picture than the figure" % what)
			_live_awake(hero, 0.5, pose)
			_assert_drawn_with(hero, held, "%s, half a second on" % what)
			hero.hold_pose(&"")
			_assert_drawn_with(hero, own, "%s let go" % what)
			_assert_turns_about_its_own(hero, id, pose, poses[pose])
			_assert_let_go(id, pose)
	assert_push_error_count(0)


## Asserts that [param hero] draws [param named] (a pose's parts by the figure's) as its sheet of
## poses does, each at its own pivot, and every other part with the picture and in the place that
## [param own] and [param places] have for it.
func _assert_stands_in(
	hero: CharacterSprite,
	class_id: StringName,
	named: Dictionary,
	own: Dictionary[StringName, Texture2D],
	places: Dictionary[StringName, String]
) -> void:
	var figure: PixelSheet = _sheet_of(class_id)
	var poses: PixelSheet = _sheet_of(class_id + POSES)
	var now: Dictionary[StringName, Texture2D] = _textures(hero)
	assert_eq(now.keys(), own.keys(), "%s: the figure's parts, in its order" % class_id)
	for part: StringName in own:
		var there: StringName = named.get(part, &"")
		if there.is_empty():
			assert_eq(
				_drawing(now[part]), _drawing(own[part]), "%s: %s as it is" % [class_id, part]
			)
			assert_eq(_stood_at(hero)[part], places[part], "%s: %s in place" % [class_id, part])
			continue
		assert_eq(_drawing(now[part]), _drawing(poses.part(there)), "%s: %s" % [class_id, there])
		var sprite: Sprite2D = sprite_part(hero, part)
		var pivot: Vector2i = poses.part_pivot(there)
		assert_eq(sprite.position, Vector2(pivot - figure.pivot), "%s: at its pivot" % there)
		# The same breath moves it, a pixel down at most.
		var breath: Vector2 = sprite.offset + Vector2(pivot)
		assert_eq(
			places[part].get_slice(" from ", 0),
			str(breath - Vector2(figure.part_pivot(part))),
			"%s: turned about it, breathing as its %s does" % [there, part]
		)


## Asserts that no opaque pixel on the edge of [param hero], its parts laid together, is darker than
## the rim of its class.
func _assert_rimmed_as_one(hero: CharacterSprite, what: String) -> void:
	var canvas: Image = _laid_together(hero)
	var least: Color = hero.look.rim * DeepglowRim.EDGE
	var bounds := Rect2i(Vector2i.ZERO, canvas.get_size())
	var edges: int = 0
	var bare: int = 0
	for y: int in bounds.size.y:
		for x: int in bounds.size.x:
			var pixel: Color = canvas.get_pixel(x, y)
			if pixel.a < 0.5:
				continue
			for beside: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next: Vector2i = Vector2i(x, y) + beside
				if not bounds.has_point(next) or canvas.get_pixelv(next).a < 0.5:
					edges += 1
					var dark: bool = (
						pixel.r8 < least.r8 or pixel.g8 < least.g8 or pixel.b8 < least.b8
					)
					bare += 1 if dark else 0
					break
	assert_gt(edges, 50, "(%s has an edge)" % what)
	assert_eq(bare, 0, "%s: rimmed all round, as a figure is" % what)


## Asserts that in [param pose] a blow turns [param hero]'s arm about the pose's pivot, its weapon
## at the grip on it.
func _assert_turns_about_its_own(
	hero: CharacterSprite, class_id: StringName, pose: StringName, named: Dictionary
) -> void:
	var figure: PixelSheet = _sheet_of(class_id)
	var poses: PixelSheet = _sheet_of(class_id + POSES)
	var pivots: Dictionary[StringName, Vector2] = {}
	for part: StringName in [&"arm", &"weapon"]:
		var there: StringName = named.get(part, &"")
		pivots[part] = Vector2(
			figure.part_pivot(part) if there.is_empty() else poses.part_pivot(there)
		)
	var arm: Sprite2D = sprite_part(hero, &"arm")
	var weapon: Sprite2D = sprite_part(hero, &"weapon")
	hero.play_attack(0.3, false)
	_live(hero, 0.25, pose)
	assert_gt(absf(arm.rotation), 0.1, "(%s: its arm is turned)" % class_id)
	assert_eq(
		arm.position, pivots[&"arm"] - Vector2(figure.pivot), "%s %s: the arm" % [class_id, pose]
	)
	assert_almost_eq(
		weapon.position,
		arm.transform * (pivots[&"weapon"] - pivots[&"arm"]),
		Vector2.ONE * NEAR,
		"%s %s: the grip on the arm" % [class_id, pose]
	)
	hero.hold_pose(&"")
	_live_awake(hero, 1.5)


## Asserts that whatever ends [param pose] leaves a hero of [param class_id] as its twin, which did
## the same and held none: drawn with the same pictures, each part standing where the twin's does.
func _assert_let_go(class_id: StringName, pose: StringName) -> void:
	var twins: Array[CharacterSprite] = _twins(class_id)
	var hero: CharacterSprite = twins[0]
	var what: String = "%s %s" % [class_id, pose]
	hero.hold_pose(pose)
	assert_ne(_textures(hero), _textures(twins[1]), "(%s is held)" % what)
	hero.hold_pose(&"a_pose_nobody_drew")
	_assert_as_its_twin(twins, "%s, then a pose nobody drew" % what)

	hero.hold_pose(pose)
	for one: CharacterSprite in twins:
		one.play_death()
	_assert_as_its_twin(twins, "%s, struck down" % what)
	var turned: float = 0.0
	while twins[1].visible:
		for one: CharacterSprite in twins:
			one.advance(4.0 * STEP)
		turned = maxf(turned, absf(sprite_part(hero, &"arm").rotation))
		hero.hold_pose(pose)
		_assert_as_its_twin(twins, "%s, asked for one as it falls" % what)
	assert_gt(turned, 0.5, "(%s: its arm turns as it falls)" % what)
	for one: CharacterSprite in twins:
		one.revive()
	_assert_as_its_twin(twins, "%s, risen" % what)
	assert_eq(hero.look.pose, &"", "%s, risen: it holds none" % what)

	hero.hold_pose(pose)
	hero.visible = false
	hero.visible = true
	twins[1]._apply_pose()
	_assert_as_its_twin(twins, "%s, hidden and shown" % what)
	hero.hold_pose(pose)
	var parent: Node = hero.get_parent()
	parent.remove_child(hero)
	parent.add_child(hero)
	_assert_as_its_twin(twins, "%s, taken out of the world" % what)


func _assert_as_its_twin(twins: Array[CharacterSprite], what: String) -> void:
	_assert_drawn_with(twins[0], _textures(twins[1]), what)
	assert_eq(_stood_at(twins[0]), _stood_at(twins[1]), "%s: each part in its place" % what)


func test_r6_a_pose_wears_what_the_hero_wears() -> void:
	var worn: DeepglowTone = Deepglow.of_colourway(VERDIGRIS)
	var fill: Color = Deepglow.colour(&"fill")
	for id: StringName in _the_eight(true):
		var hero: CharacterSprite = _hero_of(id)
		var sheet: PixelSheet = _sheet_of(id)
		var nodes: Array[Node] = _nodes_under(hero)
		var own: Dictionary[StringName, Texture2D] = _textures(hero)
		for pose: StringName in _poses_of(id):
			hero.hold_pose(pose)
			var plain: Dictionary[StringName, Texture2D] = _textures(hero)
			assert_ne(plain, own, "(%s holds %s)" % [id, pose])
			hero.look.colourway = VERDIGRIS
			_assert_in_tone(hero, worn, "%s %s, put on while held" % [id, pose])
			hero.hold_pose(&"")
			_assert_in_tone(hero, worn, "%s let go" % id)
			hero.hold_pose(pose)
			_assert_in_tone(hero, worn, "%s %s, held in it" % [id, pose])
			hero.look.colourway = &""
			_assert_drawn_with(hero, plain, "%s %s, in its own colours" % [id, pose])

			_to_a_blink(hero, "%s %s" % [id, pose], pose)
			for other: StringName in [pose, &""]:
				hero.hold_pose(other)
				for part: String in sheet.part_names:
					var picture: Image = Pictures.shown(sprite_part(hero, part).texture)
					for eye: Vector2i in sheet.eyes(StringName(part)):
						assert_eq(picture.get_pixelv(eye), fill, "%s %s: shut" % [id, other])
			_live(hero, HeroLife.BLINK + 2.0 * STEP, pose)
			_assert_drawn_with(hero, plain, "%s %s, its eyes open" % [id, pose])

			hero.look.set_status(Color.RED, 0.5, 1.0)
			hero.play_hit()
			hero.hold_pose(pose)
			hero.advance(0.01)
			var skin: ShaderMaterial = rig_of(hero).material as ShaderMaterial
			var tinted: float = skin.get_shader_parameter(&"tint_share")
			var flashed: float = skin.get_shader_parameter(&"flash")
			assert_eq(tinted, 0.5, "%s %s: tinted" % [id, pose])
			assert_eq(flashed, 1.0, "%s %s: flashes" % [id, pose])
			for part: StringName in plain:
				assert_true(sprite_part(hero, part).use_parent_material, "%s: in it" % part)
			hero.look.set_status(Color.WHITE, 0.0, 1.0)
			_live(hero, 0.5)
		assert_eq(_nodes_under(hero), nodes, "%s: not a node made or freed" % id)
	assert_push_error_count(0)


## Asserts that every lit pixel of [param hero] is one of [param tone]'s, or a flame's white.
func _assert_in_tone(hero: CharacterSprite, tone: DeepglowTone, what: String) -> void:
	var allowed: Array[String] = [
		tone.colour.to_html(false), tone.hot.to_html(false), tone.dim.to_html(false), "ffffff"
	]
	var seen: Dictionary[String, bool] = {}
	for node: Node in rig_of(hero).get_children():
		for colour: String in _drawing((node as Sprite2D).texture).values():
			seen[colour] = true
	seen.erase("dark")
	assert_true(seen.has(allowed[0]), "%s: in the colourway's colour (%s)" % [what, seen.keys()])
	for colour: String in seen:
		assert_true(allowed.has(colour), "%s: %s is one of the colourway's" % [what, colour])


## A hero without poses is left as it stands, whatever it is asked to hold; so is a monster.
func test_r6_a_class_without_poses_holds_none() -> void:
	for id: StringName in Content.hero_class_ids():
		if ResourceLoader.exists(_hero_sheet(id + POSES)):
			continue
		var hero: CharacterSprite = _hero_of(id)
		var own: Dictionary[StringName, Texture2D] = _textures(hero)
		var posed: int = hero.posed
		for pose: StringName in [&"bare", &"play", &""]:
			hero.hold_pose(pose)
		_assert_drawn_with(hero, own, "%s, which has no pose" % id)
		assert_eq(hero.posed, posed, "%s: and is not posed anew for it" % id)
	var slime: CharacterSprite = autofree(CharacterSprite.for_monster(&"slime"))
	slime.hold_pose(&"bare")
	assert_push_error_count(0)


func test_r6_holding_one_makes_nothing() -> void:
	for id: StringName in _the_eight(true):
		var poses: Array[StringName] = _poses_of(id).keys()
		poses.append(&"")
		# As if this were the first of its class in the process.
		HeroPoses._kept.clear()
		PixelSheet._cache.erase(_hero_sheet(id + POSES))
		var hero: CharacterSprite = _hero_of(id)
		assert_true(PixelSheet._cache.has(_hero_sheet(id + POSES)), "%s: loaded with it" % id)
		hero.area = AREA
		hero.look.colourway = VERDIGRIS
		_live(hero)
		var made: Array[int] = _made_so_far()
		for pose: StringName in poses:
			hero.hold_pose(pose)
			hero.play_attack(0.3, false)
			_to_a_blink(hero, "%s %s" % [id, pose], pose)
			_live(hero, 0.5, pose)
		assert_eq(_made_so_far(), made, "%s: every pose was ready as it was dressed" % id)
	assert_push_error_count(0)


func test_r6_no_pose_sinks_under_the_floor() -> void:
	for id: StringName in _the_eight(true):
		var hero: CharacterSprite = _hero_of(id)
		var own_box: Rect2i = SpriteBounds.box_of(hero)
		var own: Dictionary[StringName, Texture2D] = _textures(hero)
		for pose: StringName in _poses_of(id):
			hero.hold_pose(pose)
			assert_ne(_textures(hero), own, "(%s holds %s)" % [id, pose])
			assert_eq(SpriteBounds.box_of(hero), own_box, "%s %s: its bars stay put" % [id, pose])
			var lowest: int = -100
			for move: StringName in [&"strike", &"shot", &"heavy_swing", &"spin", &"walk"]:
				match move:
					&"strike", &"shot":
						hero.play_attack(0.3, move == &"shot")
					&"walk":
						hero.play_walk()
					_:
						hero.play_move(move, 0.3)
				for i: int in 40:
					_live(hero, 2.0 * STEP, pose)
					for pixel: Vector2i in Pictures.covered_by(hero, hero):
						lowest = maxi(lowest, pixel.y)
				hero.play_idle()
			assert_eq(lowest, 0, "%s %s: on the floor, never under it" % [id, pose])
			hero.hold_pose(&"")
			_live(hero, 1.0)
	assert_push_error_count(0)


# --- R7 ------------------------------------------------------------------------


func test_r7_each_artifact_has_its_picture() -> void:
	var sheet: PixelSheet = PixelSheet.load_sheet(ARTIFACT_SHEET)
	var dark: Array[String] = []
	for named: StringName in [&"fill", &"mid", &"gold_dim"]:
		dark.append(Deepglow.colour(named).to_html(false))
	var bright: Array[String] = []
	for named: StringName in [&"gold", &"gold_hot", &"white"]:
		bright.append(Deepglow.colour(named).to_html(false))
	for id: StringName in ARTIFACTS:
		var named: StringName = ARTIFACTS[id]
		assert_true(sheet.has_part(named), "%s is drawn" % named)
		if not sheet.has_part(named):
			continue
		assert_eq(UiIcon.picture(named), sheet.part(named), "%s: shown by its name" % named)
		assert_eq(sheet.part(named).get_size(), Vector2(16, 16), "%s: 16x16" % named)
		var inked: Dictionary[String, int] = Pictures.colours(sheet.part(named))
		var lit: int = 0
		for colour: String in inked:
			assert_true(
				colour in dark or colour in bright, "%s: %s is black or gold" % [named, colour]
			)
			lit += inked[colour] if colour in bright else 0
		assert_true(inked.has(bright[0]), "%s: lit in gold" % named)
		assert_lt(2 * lit, Pictures.inked(sheet.part(named)), "%s: a dark shape" % named)
		var def: HeroClassDef = Content.hero_class(id)
		assert_not_null(def, "%s is in the game" % id)
		if def != null:
			assert_eq(def.artifact_picture, named, "%s's artifact is its own" % id)
	for i: int in sheet.part_names.size():
		for j: int in i:
			var one: Dictionary[Vector2i, String] = _drawing(sheet.part(sheet.part_names[i]))
			var other: Dictionary[Vector2i, String] = _drawing(sheet.part(sheet.part_names[j]))
			var both: int = one.keys().filter(func(at: Vector2i) -> bool: return at in other).size()
			assert_gte(
				one.size() + other.size() - 2 * both,
				SHAPES_APART,
				"%s and %s are told apart" % [sheet.part_names[i], sheet.part_names[j]]
			)
	assert_push_error_count(0)


# --- R8 ------------------------------------------------------------------------


## A staff may stand on the floor (the Reaper's scythe, the Shepherd's crook): it stays there as the
## hand on it breathes, and does not lift the hero off its feet.
func test_r8_feet_stay_on_the_floor_in_a_breath() -> void:
	for id: StringName in Content.hero_class_ids():
		var hero: CharacterSprite = _hero_of(id)
		var hands: Dictionary[float, bool] = {}
		var off: int = 0
		var frames: int = roundi(2.0 * CharacterSprite.BREATH_PERIOD / STEP)
		for i: int in frames:
			hero.advance(STEP)
			hands[sprite_part(hero, &"arm").offset.y] = true
			off += int(rig_of(hero).position != Vector2.ZERO)
		assert_eq(hands.size(), 2, "(%s breathes)" % id)
		assert_eq(off, 0, "%s: off its feet in this many of %d frames" % [id, frames])
	assert_push_error_count(0)
