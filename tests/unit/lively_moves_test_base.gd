extends "res://tests/unit/abilities_on_screen_test_base.gd"
## Spec 057's helpers for its acceptance tests (tests/acceptance/test_057_lively_moves.gd), on top
## of spec 056's rig: reading a move from a sprite's Rig node and its drawn pixels, the spell
## visuals, an ordinary swing, a hop, and fights with every class's full tree.

var _part_pixels: Dictionary[String, Array] = {}


func _rig(sprite: CharacterSprite) -> Node2D:
	return sprite.get_node("Mirror/Rig") as Node2D


func _hero_sprite(class_id: StringName) -> CharacterSprite:
	var sprite: CharacterSprite = CharacterSprite.for_hero(class_id)
	add_child_autofree(sprite)
	sprite.set_process(false)
	sprite.position = Vector2(200, 200)
	return sprite


## The biggest turn of any part of [param sprite] from its rest, in radians.
func _part_turn(sprite: CharacterSprite) -> float:
	var most: float = 0.0
	for node: Node in _rig(sprite).get_children():
		most = maxf(most, absf((node as Node2D).rotation))
	return most


## The move's own share of [param sprite]'s pose is nothing.
func _move_at_rest(sprite: CharacterSprite) -> bool:
	return sprite.moves.at_rest()


func _spells() -> SpellEffects:
	return _fx.spell_effects


func _opaque_pixels(atlas: AtlasTexture) -> Array:
	var key: String = "%s %s" % [atlas.atlas.resource_path, atlas.region]
	if _part_pixels.has(key):
		return _part_pixels[key]
	var image: Image = atlas.atlas.get_image()
	if image == null or image.is_empty():
		image = Image.load_from_file(ProjectSettings.globalize_path(atlas.atlas.resource_path))
	if image.is_compressed():
		image.decompress()
	var region := Rect2i(atlas.region)
	var found: Array = []
	for y: int in region.size.y:
		for x: int in region.size.x:
			if image.get_pixel(region.position.x + x, region.position.y + y).a >= 0.5:
				found.append(Vector2(x, y))
	_part_pixels[key] = found
	return found


## The world pixels [param sprite] covers as drawn now; its weapon left out if [param body_only].
func _drawn(sprite: CharacterSprite, body_only: bool) -> Dictionary[Vector2i, bool]:
	var covered: Dictionary[Vector2i, bool] = {}
	if not sprite.visible:
		return covered
	var to_world: Transform2D = _world.global_transform.affine_inverse()
	for node: Node in sprite.find_children("*", "Sprite2D", true, false):
		var part: Sprite2D = node as Sprite2D
		var atlas: AtlasTexture = part.texture as AtlasTexture
		if not part.is_visible_in_tree() or atlas == null or atlas.atlas == null:
			continue
		if body_only and part.name == "weapon":
			continue
		var drawn: Transform2D = to_world * part.global_transform
		for pixel: Vector2 in _opaque_pixels(atlas):
			var at: Vector2 = drawn * (part.offset + pixel + Vector2(0.5, 0.5))
			covered[Vector2i(floori(at.x), floori(at.y))] = true
	return covered


func _shares(a: Dictionary[Vector2i, bool], b: Dictionary[Vector2i, bool]) -> bool:
	for pixel: Vector2i in a:
		if b.has(pixel):
			return true
	return false


## The box around [param sprite]'s pixels as drawn now, in world pixels.
func _drawn_rect(sprite: CharacterSprite) -> Rect2:
	var pixels: Dictionary[Vector2i, bool] = _drawn(sprite, false)
	if pixels.is_empty():
		return Rect2()
	var low := Vector2i(1 << 30, 1 << 30)
	var high := Vector2i(-(1 << 30), -(1 << 30))
	for pixel: Vector2i in pixels:
		low = Vector2i(mini(low.x, pixel.x), mini(low.y, pixel.y))
		high = Vector2i(maxi(high.x, pixel.x), maxi(high.y, pixel.y))
	return Rect2(Vector2(low), Vector2(high - low + Vector2i.ONE))


func _only_on(kind: StringName, on: int, others: Array[int], label: String) -> void:
	var shown: Array[FxParticle] = _spells().particles(kind)
	assert_gt(shown.size(), 0, "%s shows" % label)
	var x: float = _world.character(on).position.x
	for particle: FxParticle in shown:
		assert_almost_eq(particle.position.x, x, 12.0, "%s shows on whom it reached" % label)
	for other: int in others:
		var at: float = _world.character(other).position.x
		if absf(at - x) < 24.0:
			continue  # a neighbour within 24 px is held by the first loop's 12 px
		for particle: FxParticle in shown:
			assert_gt(absf(particle.position.x - at), 12.0, "%s leaves %d out" % [label, other])


func _swing(sprite: CharacterSprite, ranged: bool) -> Vector2:
	sprite.play_attack(0.3, ranged)
	var span := Vector2.ZERO
	for i: int in 60:
		sprite.advance(FRAME)
		var x: float = _rig(sprite).position.x
		span = Vector2(minf(span.x, x), maxf(span.y, x))
	return span


## How high hero [param id] hops in the next half second, from its moves' share of the pose.
func _hop(id: int) -> float:
	var sprite: CharacterSprite = _world.character(id)
	var rise: float = -sprite.moves.shift.y
	for i: int in 30:
		_frame()
		rise = maxf(rise, -sprite.moves.shift.y)
	return rise


## Every hero of [param simulation] at [constant TREE_LEVEL] holding every node of its class.
func _full_trees_of(simulation: Simulation) -> void:
	for hero: Hero in simulation.party.heroes:
		hero.gain_xp(Hero.xp_for_level(TREE_LEVEL) - hero.xp)
		hero.set_talents(AbilityTree.nodes(hero.def()))
		hero.health = hero.max_health()


## Steps [param simulation] (with a frame after each tick if [param watched]) to the end of its
## first fight from now: the tick it ended on, or -1.
func _first_fight_end(simulation: Simulation, watched: bool) -> int:
	var fought: bool = false
	for i: int in FIGHT_LIMIT_TICKS:
		simulation.step()
		if watched:
			for f: int in 6:
				_frame()
		fought = fought or simulation.expedition.state == Expedition.State.FIGHTING
		if fought and simulation.expedition.state != Expedition.State.FIGHTING:
			return simulation.tick
	return -1


## How far ahead of monster [param id], facing [param facing], each hot pixel its script draws
## [param after] seconds after its blow lies, in world pixels: positive on the side it faces.
func _hot_ahead_after_blow(id: StringName, facing: int, after: float) -> PackedFloat32Array:
	var sprite: CharacterSprite = CharacterSprite.for_monster(id)
	add_child_autofree(sprite)
	sprite.set_process(false)
	sprite.position = Vector2(200, 200)
	sprite.set_facing(facing)
	sprite.advance(FRAME)
	var struck: Array[bool] = [false]
	sprite.struck.connect(func() -> void: struck[0] = true)
	sprite.play_attack(0.3, false)
	while not struck[0]:
		sprite.advance(FRAME)
	for i: int in roundi(after / FRAME):
		sprite.advance(FRAME)
	var life: MonsterLife = sprite.monster
	life.moves.recording = true
	life.moves.drawn.clear()
	life.moves.drawn_at.clear()
	life.moves.draw(life.body, null)
	var ahead: PackedFloat32Array = []
	var hot: Color = life.body.light.hot
	# The script draws through the mirror, as MonsterLife._draw sets it.
	var mirror: Node2D = sprite.get_node("Mirror") as Node2D
	var place: Transform2D = life.get_global_transform() * mirror.transform
	for i: int in life.moves.drawn_at.size():
		if life.moves.drawn[i] == hot:
			var at: Vector2 = place * (life.moves.drawn_at[i] + Vector2(0.5, 0.5))
			ahead.append((at.x - sprite.global_position.x) * facing)
	return ahead


## A drawer for the Cleric that takes none of its abilities: their spells show as before.
class TakingNothing:
	extends ClassDrawer

	func class_id() -> StringName:
		return &"cleric"

	func abilities() -> Array[StringName]:
		return []


## What the Cleric's drawer draws now that reaches furthest, in world pixels, by act: each column
## (Judgment's and Second Column's), Sunburst's rays still showing, each strip.
func _cleric_boxes() -> Dictionary[Object, Rect2]:
	var boxes: Dictionary[Object, Rect2] = {}
	var drawer: ClericDrawer = _world.class_drawers.drawer(&"cleric") as ClericDrawer
	if drawer == null:
		return boxes
	for act: ClassDrawer.Act in drawer.acts():
		var light: ClericJudgment.Light = drawer.shape_of(act) as ClericJudgment.Light
		var sun: ClericSunburst.Sun = drawer.shape_of(act) as ClericSunburst.Sun
		var strip: ClericConsecrate.Strip = drawer.shape_of(act) as ClericConsecrate.Strip
		if light != null and act.look != &"judge" and act.age < ClericJudgment.COLUMN_LIFE:
			var wide: float = light.half * 2.0 + 1.0
			boxes[act] = Rect2(act.at.x - light.half, light.top, wide, act.at.y - light.top)
		elif sun != null:
			var box := Rect2(act.at, Vector2.ZERO)
			for k: int in sun.throws:
				if act.age - sun.thrown[k] < ClericSunburst.RAY_LIFE:
					for j: int in ClericSunburst.RAYS:
						box = box.expand(sun.to[k * ClericSunburst.RAYS + j])
			if box.has_area():
				boxes[act] = box
		elif strip != null:
			boxes[act] = Rect2(act.at.x - strip.left, act.at.y - 3.0, strip.left + strip.right, 3.0)
	return boxes
