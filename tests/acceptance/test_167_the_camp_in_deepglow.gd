extends "res://tests/support/play_fixture.gd"
## Spec 167: the camp in Deepglow: a dark tent behind the fire with a gold pennant, an ember fire
## throwing sparks, and the puffs of setting up and packing in Deepglow colours.

const FRAME: float = 1.0 / 60.0
const CAMPFIRE: String = "res://assets/sprites/ambience/campfire.png"


## The party, hurt, starts to rest where it stands; the next frame hears it.
func _begin_rest() -> void:
	for hero: Hero in _sim.party.heroes:
		hero.health = maxi(1, hero.max_health() / 2)
	_sim.expedition._start_rest()
	_sim.step()


## Every hero is whole: the rest ends on the next tick.
func _end_rest() -> void:
	for hero: Hero in _sim.party.heroes:
		hero.health = hero.max_health()
	assert_true(_play_until(SimEvent.Kind.REST_ENDED, 20), "the rest ends")


func _camp() -> CampView:
	return _world.camp


func _tent() -> Sprite2D:
	return _camp().get_node("Tent") as Sprite2D


## How many rows of the tent are shown: 0 when it is hidden.
func _tent_rows() -> int:
	var tent: Sprite2D = _tent()
	if not tent.visible:
		return 0
	return roundi(tent.get_rect().size.y)


## The rectangle the tent covers, in world pixels.
func _tent_rect() -> Rect2:
	var tent: Sprite2D = _tent()
	var local: Rect2 = tent.get_rect()
	return Rect2(tent.global_position + local.position, local.size)


## The tent's full height in pixels.
func _tent_height() -> int:
	return _tent().texture.get_height()


## The sparks of the camp's fire the pool holds now.
func _sparks() -> Array[FxParticle]:
	var found: Array[FxParticle] = []
	for node: Node2D in _world.fx.nodes(&"combat"):
		var bit: FxParticle = node as FxParticle
		if bit != null and bit.kind == &"camp_spark":
			found.append(bit)
	return found


## The puffs of setting up and packing the pool holds now.
func _puffs() -> Array[FxParticle]:
	var found: Array[FxParticle] = []
	for node: Node2D in _world.fx.nodes(&"combat"):
		var bit: FxParticle = node as FxParticle
		if bit != null and bit.kind == &"camp_puff":
			found.append(bit)
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_a_tent_goes_up_and_comes_down() -> void:
	_show(ColonyTest.winding_simulation())
	for f: int in 30:
		_play_frame()
	assert_eq(_tent_rows(), 0, "no tent before a rest")
	_begin_rest()
	var rows: Array[int] = []
	for i: int in ceili(CampView.CAMP_SETUP / FRAME) + 1:
		_play_frame()
		rows.append(_tent_rows())
	var full: int = _tent_height()
	assert_between(rows[0], 1, full - 1, "a rest heard as it starts: the tent starts to rise")
	var half: int = ceili(CampView.CAMP_SETUP / 2.0 / FRAME)
	assert_eq(rows[half], full, "whole by half the setting up")
	for i: int in range(1, rows.size()):
		assert_gte(rows[i], rows[i - 1], "frame %d: it only rises" % i)
	assert_eq(rows[-1], full, "whole once set up")

	# Where it stands.
	var fire: Vector2 = _camp().fire_feet()
	var rect: Rect2 = _tent_rect()
	assert_eq(rect.end.y, fire.y, "on the floor line")
	var here: LabyrinthChamber = _sim.expedition.chamber()
	assert_not_null(here, "(the party rests in a room)")
	if here != null:
		var span: Vector2 = QuestProps.floor_span(
			_world.labyrinth_view, _sim.expedition.depth, here.index
		)
		var right_nearer: bool = span.y - fire.x < fire.x - span.x
		if right_nearer:
			assert_lte(rect.end.x, fire.x, "away from the nearer, right wall")
		else:
			assert_gte(rect.position.x, fire.x, "away from the nearer, left wall")
	for hero: Hero in _sim.party.heroes:
		var feet: float = _camp().goal_for(hero.id, _world.character(hero.id).position).x
		assert_false(
			feet > rect.position.x and feet < rect.end.x, "hero %d not in front of it" % hero.id
		)
	var logs: CanvasItem = _camp().get_node("Logs")
	assert_true(
		_tent().show_behind_parent or _tent().get_index() < logs.get_index(), "behind the fire"
	)
	assert_lt(_camp().z_index + _tent().z_index, World.DEEPGLOW_Z, "under the heroes")

	# Packing.
	_end_rest()
	var packing: Array[int] = [_tent_rows()]
	for i: int in ceili(CampView.CAMP_PACK / FRAME) + 1:
		_play_frame(false)
		packing.append(_tent_rows())
	assert_lt(packing[-2], full, "it comes down while packed")
	for i: int in range(1, packing.size()):
		assert_lte(packing[i], packing[i - 1], "frame %d: it only comes down" % i)
	assert_eq(packing[-1], 0, "gone after CAMP_PACK")
	assert_false(_tent().visible, "hidden")

	# A rest seen late.
	_begin_rest()
	for i: int in World.STALL_TICKS + 2:
		_sim.step()
	_world.sync(FRAME)
	assert_eq(_tent_rows(), full, "a rest seen late: whole at once")
	_pack_away()

	# A rest by either end of a room: each wall nearer in turn, the tent inside the floor.
	var sides: Dictionary[int, bool] = {}
	var level: LabyrinthLevel = _sim.labyrinth.level(1)
	for room: LabyrinthChamber in level.chambers:
		var walls: Vector2 = QuestProps.floor_span(_world.labyrinth_view, 1, room.index)
		for column: float in [walls.x / TILE + 2.0, walls.y / TILE - 2.0]:
			_sim.expedition._place(level.course.distance_in(room.index, column))
			if _sim.expedition.chamber() != room:
				continue
			_begin_rest()
			for f: int in 40:
				_play_frame()
			if _sim.expedition.state == Expedition.State.RESTING:
				var at: Vector2 = _camp().fire_feet()
				var tent: Rect2 = _tent_rect()
				var what: String = "room %d, fire at %d" % [room.index, roundi(at.x)]
				assert_between(tent.position.x, walls.x, walls.y - tent.size.x, what + ": inside")
				var right: bool = tent.position.x >= at.x
				assert_eq(right, at.x - walls.x <= walls.y - at.x, what + ": from the nearer wall")
				sides[1 if right else -1] = true
			_pack_away()
		if sides.size() == 2:
			break
	assert_eq(sides.size(), 2, "(rests seen with either wall the nearer)")


## The party is whole: the rest ends, and the camp is packed away.
func _pack_away() -> void:
	for hero: Hero in _sim.party.heroes:
		hero.health = hero.max_health()
	for f: int in 90:
		_play_frame(_sim.expedition.state == Expedition.State.RESTING)


# --- R2 ------------------------------------------------------------------------


## The gold pixels the camp drew, world pixel to colour.
func _gold_drawn() -> Dictionary[Vector2i, Color]:
	var gold: Dictionary[Vector2i, Color] = {}
	var ok: Array[Color] = [Deepglow.colour(&"gold"), Deepglow.colour(&"gold_hot")]
	var drawn: Dictionary[Vector2i, Color] = _camp().pennant_pixels()
	for at: Vector2i in drawn:
		var colour: Color = drawn[at]
		if ok.has(colour):
			gold[at] = colour
	return gold


func test_r2_a_gold_pennant() -> void:
	_show(ColonyTest.winding_simulation())
	for f: int in 30:
		_play_frame()
	_begin_rest()
	for f: int in 60:
		_play_frame()
	await get_tree().process_frame
	var rect: Rect2 = _tent_rect()
	var first: Dictionary[Vector2i, Color] = _gold_drawn()
	assert_gt(first.size(), 10, "gold drawn while resting")
	var pole: Array[Vector2i] = []
	var drawn: Dictionary[Vector2i, Color] = _camp().pennant_pixels()
	for at: Vector2i in drawn:
		if drawn[at] == Deepglow.colour(&"fill"):
			pole.append(at)
	assert_eq(pole.size(), 6, "a pole six pixels high")
	var pole_top: int = int(rect.position.y) - 6
	var peak_x: float = rect.position.x + rect.size.x / 2.0
	for at: Vector2i in pole:
		assert_between(float(at.x), peak_x - 1.0, peak_x, "the pole on the tent's peak")
		assert_between(at.y, pole_top, int(rect.position.y) - 1, "over the tent")
	var hot: int = 0
	for at: Vector2i in first:
		assert_between(at.y, pole_top - 1, pole_top + 3, "the flag at the pole's top")
		assert_between(absf(at.x - peak_x), 1.0, 9.0, "seven pixels long beside the pole")
		hot += 1 if first[at] == Deepglow.colour(&"gold_hot") else 0
	assert_between(hot, 1, first.size() - 1, "gold with a gold_hot edge")
	var columns: Dictionary[int, bool] = {}
	for at: Vector2i in first:
		columns[at.x] = true
	assert_eq(columns.size(), 7, "seven columns")
	var moved: bool = false
	for i: int in 20:
		for f: int in 3:
			_play_frame()
		await get_tree().process_frame
		if _gold_drawn().keys() != first.keys():
			moved = true
			break
	assert_true(moved, "it waves: in different rows a moment later")


# --- R3 ------------------------------------------------------------------------


func test_r3_ember_fire_and_sparks() -> void:
	# The fire's frames are the ember ones.
	var sheet: PixelSheet = PixelSheet.load_sheet(CAMPFIRE)
	var embers: Array[Color] = [
		Deepglow.colour(&"ember"), Deepglow.colour(&"ember_hot"), Deepglow.colour(&"ember_dim")
	]
	var frames: Array[Texture2D] = []
	for frame: int in 4:
		frames.append(sheet.part(StringName("flame_%d" % frame)))
	_show(ColonyTest.winding_simulation(), 1, true)
	for f: int in 30:
		_play_frame()
	_begin_rest()
	for f: int in 60:
		_play_frame()
	var seen: Dictionary[Texture2D, bool] = {}
	var started: Array[FxParticle] = []
	var known: Dictionary[int, bool] = {}
	var turned: int = 0
	for spark: FxParticle in _sparks():
		known[spark.get_instance_id()] = true
	for i: int in roundi(2.0 / FRAME):
		_play_frame()
		var flame: Sprite2D = _camp().get_node("Flame") as Sprite2D
		seen[flame.texture] = true
		for spark: FxParticle in _sparks():
			if not known.has(spark.get_instance_id()):
				known[spark.get_instance_id()] = true
				started.append(spark)
				assert_eq(spark.color, Deepglow.colour(&"ember"), "a spark starts ember")
				assert_eq(spark.size, 1, "a pixel")
				assert_lt(spark.velocity.y, 0.0, "rising")
				assert_lte(absf(spark.position.x - _camp().fire_feet().x), 4.0, "from the fire")
				assert_between(spark.life, 0.7, 1.5, "for about a second")
			elif spark.age > spark.life * 0.75:
				assert_eq(spark.color, Deepglow.colour(&"ember_hot"), "going to ember_hot")
				turned += 1
	for texture: Texture2D in seen:
		assert_has(frames, texture, "a campfire flame frame")
		var image: Image = texture.get_image()
		for y: int in image.get_height():
			for x: int in image.get_width():
				var pixel: Color = image.get_pixel(x, y)
				if pixel.a > 0.0 and not embers.has(pixel):
					fail_test("flame pixel %s not ember" % pixel)
					return
	assert_eq(seen.size(), 4, "every frame shown")
	assert_between(started.size(), 10, 30, "about nine sparks a second")
	assert_gt(turned, 0, "(a spark looked at late in its life)")

	# None while catching up, and those in flight taken away.
	var before: int = _sparks().size()
	assert_gt(before, 0, "(sparks in flight before the stall)")
	for i: int in World.STALL_TICKS + 2:
		_sim.step()
	_world.sync(0.5)
	assert_true(_world.catching_up(), "(that frame caught up)")
	assert_eq(_sparks().size(), 0, "no spark while catching up, none left in flight")
	_world.sync(0.5)
	assert_false(_world.catching_up(), "(the next frame does not)")
	var fresh: int = 0
	for spark: FxParticle in _sparks():
		if not known.has(spark.get_instance_id()):
			fresh += 1
	assert_gt(fresh, 0, "allowed again, it sparks: %d before" % before)

	# None after the fire is out: no spark starts from the frame its flames are gone.
	for spark: FxParticle in _sparks():
		known[spark.get_instance_id()] = true
	for hero: Hero in _sim.party.heroes:
		hero.health = hero.max_health()
	var flame_out: Sprite2D = _camp().get_node("Flame") as Sprite2D
	var out_frames: int = 0
	var after_out: int = 0
	var ended: bool = false
	for f: int in roundi(3.0 / FRAME):
		ended = ended or _sim.expedition.state != Expedition.State.RESTING
		_play_frame(not ended)
		for spark: FxParticle in _sparks():
			if not known.has(spark.get_instance_id()):
				known[spark.get_instance_id()] = true
				after_out += 0 if flame_out.visible else 1
		out_frames += 0 if flame_out.visible else 1
	assert_true(ended, "(the rest ended)")
	assert_gt(out_frames, 0, "(the fire went out)")
	assert_eq(after_out, 0, "no spark starts once the fire is out")
	assert_eq(_sparks().size(), 0, "and those in flight are gone")


# --- R4 ------------------------------------------------------------------------


func test_r4_deepglow_puffs() -> void:
	_show(ColonyTest.winding_simulation())
	for f: int in 30:
		_play_frame()
	var area: StringName = _world.labyrinth_view.area
	var allowed: Array[Color] = [Deepglow.of_area(area).dim, Deepglow.colour(&"mid")]
	var dust: Array[Color] = [Deepglow.of_area(area).dim]
	var known: Dictionary[int, bool] = {}
	_begin_rest()
	var setting: int = 0
	for i: int in roundi(1.0 / FRAME):
		_play_frame()
		for puff: FxParticle in _puffs():
			if not known.has(puff.get_instance_id()):
				known[puff.get_instance_id()] = true
				setting += 1
				assert_has(dust, puff.color, "the dust: the area's light dim")
	assert_gt(setting, 0, "(dust as the logs land)")
	_end_rest()
	var packing: int = 0
	var colours: Dictionary[Color, bool] = {}
	for i: int in roundi(1.0 / FRAME):
		_play_frame(false)
		for puff: FxParticle in _puffs():
			if not known.has(puff.get_instance_id()):
				known[puff.get_instance_id()] = true
				packing += 1
				assert_has(allowed, puff.color, "the smoke: mid and the area's light dim")
				colours[puff.color] = true
	assert_gt(packing, 0, "(smoke as the fire goes out)")
	assert_eq(colours.size(), 2, "the smoke is both")
