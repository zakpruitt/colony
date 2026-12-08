extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/196-room-in-the-props/spec.md, one per requirement: a question
## about one prop is asked of the prop, which [QuestProps] and [SideProps] hand out, and nothing
## the world shows changes.

## The fingerprint of [method test_r1_the_props_show_what_they_did]'s stretch, as on `dev`.
const ON_DEV: int = 1310270305
## The quests, each played from waiting to done.
const QUESTS: Array[StringName] = [
	&"locked_chest", &"stuck_door", &"hurt_wanderer", &"rune_stone", &"tripwire"
]
## Frames a quest's stretch may take before it is given up, and frames played on once it is done.
const QUEST_FRAMES: int = 3600
const AFTER_DONE: int = 30
## Tiles short of the quest's room the party starts.
const WAIT_TILES: float = 2.0
## Frames the gate's stretch may take, and frames played on once its cache has paid.
const GATE_FRAMES: int = 3600
const AFTER_PAID: int = 30
## Every this many frames the engine draws, so what the bar and the draughts painted is noted.
const DRAW_EVERY: int = 6

## What each frame's answers were, a line a question; and each moment seen.
var _lines: PackedStringArray = []
var _seen: Dictionary[String, bool] = {}


func before_each() -> void:
	super()
	CharacterSprite._created = 0
	_lines = []
	_seen = {}


# --- R1 ------------------------------------------------------------------------


func test_r1_the_props_show_what_they_did() -> void:
	for quest: StringName in QUESTS:
		await _watch_quest(quest)
	await _watch_gate()
	for quest: StringName in QUESTS:
		for moment: String in ["waiting", "worked", "done"]:
			assert_true(_seen.has("%s %s" % [moment, quest]), "%s %s seen" % [quest, moment])
	var others: Array[String] = [
		"walking off", "gate worked", "gate opened", "cache opened", "pointed", "bar", "motes"
	]
	for moment: String in others:
		assert_true(_seen.has(moment), "%s seen" % moment)
	var found: int = "\n".join(_lines).hash()
	assert_eq(found, ON_DEV, "the props show what they did on dev (%d lines)" % _lines.size())
	if found != ON_DEV:
		gut.p("Fingerprint now: %d" % found)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_quest_prop_answers() -> void:
	var key: Vector2i = _waiting_ahead(QuestProps.STONE)
	if key.y < 0:
		return
	var props: QuestProps = _world.quest_props
	_play_frame()
	var prop: QuestProp = props.at(key.x, key.y)
	var shown: Sprite2D = prop.sprite
	assert_not_null(shown, "a waiting stone has its sprite")
	if shown == null:
		return
	assert_eq(shown.get_parent(), props, "the sprite the props show")
	assert_eq(shown.name, String(QuestProps.STONE), "the stone's")
	assert_eq(prop.spot(), shown.position, "it stands on its spot")
	assert_eq(prop.spot(), QuestProps.spot_in(_world.labyrinth_view, key.x, key.y), "worked out")
	assert_eq(prop.part, &"dim", "a dim stone while it waits")
	assert_false(prop.is_done(), "not done")
	assert_eq(prop.looks.quest, QuestProps.STONE, "it looks a stone")
	assert_eq(prop.overlay(), &"", "no rune lit")
	var holder: Node = prop.dressing()[0].get_parent() if not prop.dressing().is_empty() else null
	if holder != null:
		assert_eq(holder.get_child_count(), prop.dressing().size(), "every piece of its dressing")
		assert_eq(holder.get_parent(), props, "lying with the props")
	assert_eq(prop.glint_part(), props._glints.part(key), "its glint")
	assert_eq(prop.is_glinting(), props._glints.in_the_dark(shown), "in the dark or not")
	assert_eq(prop.head().x, shown.position.x, "its top over its feet")
	assert_eq(prop.head().y, shown.position.y - prop.top, "a sheet's height up")
	# Worked: the same record, a rune lit for each quarter.
	var lit: Dictionary[StringName, bool] = {}
	var kept: bool = true
	for i: int in QUEST_FRAMES:
		if _has(_play_frame(), SimEvent.Kind.QUEST_DONE):
			break
		kept = kept and props.at(key.x, key.y) == prop
		if prop.overlay() != &"":
			lit[prop.overlay()] = prop.runes.visible
	assert_true(kept, "the record kept, asked again each frame")
	# The last quarter's rune is lit as the work ends, and the stone shows lit at once.
	var runes: int = QuestProps.RUNES.size()
	assert_gte(lit.size(), runes - 1, "each rune lit in turn: %s" % [lit.keys()])
	assert_false(lit.values().has(false), "each drawn over the stone")
	# Done.
	_play_frame()
	assert_same(props.at(key.x, key.y), prop, "the done stone is the same prop")
	assert_true(prop.is_done(), "done")
	assert_null(prop.sprite, "no longer a waiting one")
	assert_eq(prop.part, &"lit", "lit")
	assert_eq(prop.overlay(), &"", "no overlay over the lit stone")
	assert_false(prop.is_glinting(), "a done prop does not glint")
	assert_eq(prop.figure.get_parent(), props, "still shown")
	# A place with no prop.
	var level: LabyrinthLevel = _sim.labyrinth.level(key.x)
	var empty_rooms: Array[int] = []
	for room: LabyrinthChamber in level.chambers:
		if _sim.expedition.chambers.quest_in(key.x, room.index) == &"" and room.index != key.y:
			empty_rooms.append(room.index)
	assert_gt(empty_rooms.size(), 1, "rooms with no quest")
	var none: QuestProp = props.at(key.x, empty_rooms[0])
	assert_same(props.at(key.x, empty_rooms[1]), none, "the same empty prop for every place")
	none = props.at(key.x, empty_rooms[0])
	assert_null(none.sprite, "no sprite")
	assert_null(none.figure, "nothing shown")
	assert_eq(none.part, &"", "no part")
	assert_false(none.is_done(), "not done")
	assert_null(none.looks, "no look")
	assert_eq(none.overlay(), &"", "no overlay")
	assert_eq(none.dressing().size(), 0, "no dressing")
	assert_eq(none.glint_part(), &"", "no glint")
	assert_false(none.is_glinting(), "nothing glinting")
	assert_eq(none.head(), Vector2.INF, "no top")
	var spot: Vector2 = QuestProps.spot_in(_world.labyrinth_view, key.x, empty_rooms[0])
	assert_eq(none.spot(), spot, "the spot the static works out for the gate")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_work_on_show_answers() -> void:
	var key: Vector2i = _waiting_ahead(&"locked_chest")
	if key.y < 0:
		return
	var work: QuestWorkBar = _world.quest_props.work
	var worked: GateWork = _world.side_props.worked
	_play_frame()
	assert_not_null(work, "the quest props' work")
	assert_not_null(worked, "the side props' gate worked")
	assert_eq(work.bar_fraction(), -1.0, "travelling: no bar")
	assert_eq(work.worker_label(), "", "nor a name")
	assert_eq(worked.spot(), Vector2.INF, "no gate worked")
	assert_eq(worked.height(), 0.0, "of no height")
	assert_eq(worked.name(), "", "opened by nobody")
	assert_true(_play_until(SimEvent.Kind.QUEST_STARTED, 120), "the chest is worked")
	for i: int in 30:
		_play_frame()
	assert_same(_world.quest_props.work, work, "made once")
	assert_almost_eq(work.bar_fraction(), _sim.expedition.work.progress(), 0.001, "the share")
	assert_gt(work.bar_fraction(), 0.0, "some of it done")
	assert_eq(work.worker_label(), "", "a quest's workers are named by its story")
	_world.free()
	# A gate worked.
	var found: Vector2i = _find(2, false)
	_before_the_gate(found.x, 2, found.y)
	work = _world.quest_props.work
	worked = _world.side_props.worked
	assert_true(_play_until(SimEvent.Kind.GATE_STARTED, 300), "the gate is worked")
	for i: int in 45:
		_play_frame()
	var gate: Sprite2D = _world.side_props.gate_at(2, found.y).sprite
	var opener: CharacterSprite = _world.character(_sim.expedition.work.worker_id())
	var path: SidePath = _sim.labyrinth.level(2).side_paths[found.y]
	assert_same(_world.side_props.worked, worked, "made once")
	assert_eq(worked.spot(), gate.position, "where the gate stands")
	assert_eq(worked.side(), int(signf(gate.position.x - opener.position.x)), "the opener's side")
	assert_eq(worked.height(), float(gate.texture.get_height()), "the gate's height")
	var skill: MicroskillDef = Content.microskill(GATES[path.gate])
	assert_eq(worked.name(), skill.display_name, "the microskill that opens it")
	assert_eq(work.worker_label(), skill.display_name, "named over the bar")
	assert_eq(work.bar_fraction(), _sim.expedition.work.progress(), "the bar is the work")
	_fx.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_side_prop_answers() -> void:
	var crack: Vector3i = _first_of_gate(&"hidden_crack")
	_before_the_gate(crack.x, crack.y, crack.z)
	var sides: SideProps = _world.side_props
	_play_frame()
	var gate: SideProp = sides.gate_at(crack.y, crack.z)
	var cache: SideProp = sides.cache_at(crack.y, crack.z)
	assert_not_null(gate.sprite, "a shut gate is shown")
	assert_eq(gate.sprite.get_parent(), sides, "by the side props")
	assert_eq(SideProps.part_of(gate.sprite), SideProps.CLOSED, "shut")
	assert_eq(gate.spot(), gate.sprite.position, "it stands on its spot")
	assert_false(gate.is_open(), "not open")
	assert_true(gate.has_draught(), "a shut crack breathes motes")
	assert_eq(gate.glint_part(), &"", "a gate does not glint")
	assert_false(gate.is_glinting(), "never")
	assert_not_null(cache.sprite, "a full cache is shown")
	assert_eq(SideProps.part_of(cache.sprite), SideProps.CLOSED, "full")
	assert_eq(cache.spot(), cache.sprite.position, "on the middle of its floor")
	assert_false(cache.is_open(), "shut while full")
	assert_false(cache.has_draught(), "a cache has no draught")
	assert_eq(cache.glint_part(), sides._glints.part(Vector2i(crack.y, crack.z)), "its glint")
	assert_eq(cache.is_glinting(), sides._glints.in_the_dark(cache.sprite), "in the dark or not")
	assert_true(_play_until(SimEvent.Kind.GATE_OPENED, 600), "the crack is opened")
	_play_frame()
	assert_same(sides.gate_at(crack.y, crack.z), gate, "the same gate, asked again")
	assert_true(gate.is_open(), "open")
	assert_eq(SideProps.part_of(gate.sprite), SideProps.OPEN, "shown open")
	assert_false(gate.has_draught(), "no motes once open")
	assert_true(_play_until(SimEvent.Kind.CACHE_OPENED, 600), "the cache pays")
	_play_frame()
	assert_true(cache.is_open(), "the cache open")
	assert_eq(SideProps.part_of(cache.sprite), SideProps.OPEN, "shown open")
	assert_false(cache.is_glinting(), "empty: no glint")
	_world.free()
	_fx.free()
	# A gate with no draught.
	var locked: Vector3i = _first_of_gate(&"locked_gate")
	_before_the_gate(locked.x, locked.y, locked.z)
	_play_frame()
	sides = _world.side_props
	assert_not_null(sides.gate_at(locked.y, locked.z).sprite, "a locked gate")
	assert_false(sides.gate_at(locked.y, locked.z).has_draught(), "breathes nothing")
	# A place with none: a stage well past those built.
	var far: Vector2i = _far_side_path(locked.y)
	var none: SideProp = sides.gate_at(far.x, far.y)
	assert_same(sides.gate_at(far.x - 1, far.y), none, "one gate for every place with none")
	var no_cache: SideProp = sides.cache_at(far.x, far.y)
	assert_same(sides.cache_at(far.x - 1, far.y), no_cache, "and one cache")
	assert_ne(no_cache, none, "a gate and a cache apart")
	# The gate, held while the cache is asked, still answers as the gate.
	none = sides.gate_at(far.x, far.y)
	sides.cache_at(far.x, far.y)
	assert_null(none.sprite, "no gate")
	assert_false(none.is_inside_tree(), "nothing shown")
	assert_false(none.is_open(), "a full cache's gate is shut")
	assert_false(none.has_draught(), "no draught")
	assert_false(none.is_glinting(), "no glint")
	var spot: Vector2 = SideProps.gate_spot_in(_sim.labyrinth, far.x, far.y)
	assert_eq(none.spot(), spot, "the spot the static works out for the gate")
	none = sides.cache_at(far.x, far.y)
	assert_null(none.sprite, "no cache")
	assert_eq(none.glint_part(), &"", "no glint")
	assert_false(none.is_glinting(), "nothing glinting")
	spot = SideProps.cache_spot_in(_sim.labyrinth, far.x, far.y)
	assert_eq(none.spot(), spot, "the cache's spot")
	_world.free()
	_fx.free()


## The first side path of a stage at least four past [param stage], as Vector2i(stage, place).
func _far_side_path(stage: int) -> Vector2i:
	for far: int in range(stage + 4, stage + 20):
		if not _sim.labyrinth.level(far).side_paths.is_empty():
			return Vector2i(far, 0)
	fail_test("no side path past stage %d" % stage)
	return Vector2i(stage + 4, 0)


# --- R6 ------------------------------------------------------------------------


func test_r6_asking_builds_nothing() -> void:
	var key: Vector2i = _waiting_ahead(&"locked_chest")
	if key.y < 0:
		return
	_play_frame()
	var quests: QuestProps = _world.quest_props
	var sides: SideProps = _world.side_props
	assert_not_null(quests.at(key.x, key.y).sprite, "a prop to ask for")
	var asks: Dictionary[String, Callable] = {
		"at": func() -> void: quests.at(key.x, key.y),
		"at, none": func() -> void: quests.at(key.x, -5),
		"gate_at": func() -> void: sides.gate_at(key.x, 0),
		"cache_at": func() -> void: sides.cache_at(key.x, 0),
		"gate_at, none": func() -> void: sides.gate_at(key.x, -5),
		"cache_at, none": func() -> void: sides.cache_at(key.x, -5),
	}
	for what: String in asks:
		var ask: Callable = asks[what]
		ask.call()
		var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
		for i: int in 1000:
			ask.call()
		var after: float = Performance.get_monitor(Performance.OBJECT_COUNT)
		assert_eq(after, before, "a thousand asks of %s build nothing" % what)


# --- Helpers -------------------------------------------------------------------


## The world over a flat party short of [param quest], played until the quest is done and a
## little on (a wanderer until it has walked off), each frame noted.
func _watch_quest(quest: StringName) -> void:
	var key: Vector2i = _waiting_ahead(quest)
	if key.y < 0:
		return
	_lines.append("quest %s at %s" % [quest, key])
	var after: int = -1
	for i: int in QUEST_FRAMES:
		var events: Array[SimEvent] = _play_frame()
		if i % DRAW_EVERY == 0:
			await _frames()
		_note_frame()
		_note_quest_moments(quest, key)
		if after < 0 and _has(events, SimEvent.Kind.QUEST_DONE):
			after = 0
		elif after >= 0:
			after += 1
		var gone: bool = after > 0 and not _world.quest_props.at(key.x, key.y).is_done()
		if after >= AFTER_DONE and (quest != QuestProps.WANDERER or gone):
			break
	_world.free()


## The world (its ambience moved on with each frame) over a flat party a few steps short of a
## room holding [param quest], so its prop is seen waiting before the party reaches it; the
## room, as Vector2i(stage, chamber index), or index -1 with none.
func _waiting_ahead(quest: StringName) -> Vector2i:
	var sim: Simulation = _party_short_of(quest)
	if sim == null:
		return Vector2i(0, -1)
	sim.expedition.x -= WAIT_TILES
	sim.expedition._reset_trail()
	_show(sim)
	_frame_parts.append(_world.ambience.advance)
	_world.ambience.set_process(false)
	var e: Expedition = sim.expedition
	for room: LabyrinthChamber in sim.labyrinth.level(e.depth).chambers:
		if e.chambers.quest_in(e.depth, room.index) == quest and room.rect.position.x > e.x:
			return Vector2i(e.depth, room.index)
	fail_test("no room of %s ahead" % quest)
	return Vector2i(0, -1)


func _note_quest_moments(quest: StringName, key: Vector2i) -> void:
	var props: QuestProps = _world.quest_props
	if props.at(key.x, key.y).sprite != null and props.work.bar_fraction() < 0.0:
		_seen["waiting %s" % quest] = true
	if props.at(key.x, key.y).sprite != null and props.work.bar_fraction() >= 0.0:
		_seen["worked %s" % quest] = true
	if props.at(key.x, key.y).is_done():
		_seen["done %s" % quest] = true
		if String(props.at(key.x, key.y).part).begins_with("walk"):
			_seen["walking off"] = true


## The world over a winding party before a hidden crack it can open, breathing motes: the mouse
## rests on the gate, then the party opens it and its cache pays, each frame noted.
func _watch_gate() -> void:
	var crack: Vector3i = _first_of_gate(SideProps.DRAUGHTY)
	var stage: int = crack.y
	var index: int = crack.z
	_before_the_gate(crack.x, stage, index)
	_lines.append("gate at %s" % crack)
	var sides: SideProps = _world.side_props
	var was_open: bool = true
	var after: int = -1
	for i: int in GATE_FRAMES:
		if i == 2:
			var gate: Sprite2D = sides.gate_at(stage, index).sprite
			if gate != null and gate.texture != null:
				sides.point_at(
					Rect2(gate.position + gate.offset, gate.texture.get_size()).get_center()
				)
				_seen["pointed"] = sides.tip.visible
		if i == 4:
			sides.point_at(Vector2(-1000, -1000))
		var events: Array[SimEvent] = _play_frame()
		if i % DRAW_EVERY == 0:
			await _frames()
		_note_frame()
		var open: bool = sides.gate_at(stage, index).is_open()
		if open and not was_open:
			_seen["gate opened"] = true
		was_open = open
		if sides.worked.spot().is_finite():
			_seen["gate worked"] = true
		if after < 0 and _has(events, SimEvent.Kind.CACHE_OPENED):
			_seen["cache opened"] = true
			after = 0
		elif after >= 0:
			after += 1
		if after >= AFTER_PAID:
			break
	_world.free()
	_fx.free()


## The world and its effects (the ambience moved on with each frame, the gate tip not following
## the real mouse) over a winding party of [param seed_value] able to open every gate, standing
## before side path [param index] of [param stage].
func _before_the_gate(seed_value: int, stage: int, index: int) -> void:
	_sim = winding_simulation(seed_value)
	_sim.set_auto_push(false)
	set_party_level(_sim, QUEST_LEVEL)
	_stand_before(_sim, stage, index, 1)
	_show(_sim, 1, true)
	_world.side_props.follows_mouse = false
	_frame_parts.append(_world.ambience.advance)
	_world.ambience.set_process(false)


## Writes into [member _lines] what both scripts answer this frame: each question of the table
## for every prop standing on the stages about the party's, the work on show, and every sprite
## each script shows.
func _note_frame() -> void:
	var quests: QuestProps = _world.quest_props
	var sides: SideProps = _world.side_props
	var depth: int = _sim.expedition.depth
	(
		_lines
		. append(
			(
				"frame %d bar %s %s %s %s"
				% [
					_frames_played,
					quests.work.bar_fraction(),
					quests.work.worker_label(),
					quests.work.bar_at,
					quests.work.name_at,
				]
			)
		)
	)
	(
		_lines
		. append(
			(
				"worked %s %d %s %s tip %s"
				% [
					sides.worked.spot(),
					sides.worked.side(),
					sides.worked.height(),
					sides.worked.name(),
					sides.tip.visible,
				]
			)
		)
	)
	for stage: int in range(maxi(depth - 1, 1), depth + 2):
		var level: LabyrinthLevel = _sim.labyrinth.level(stage)
		for chamber: int in level.chambers.size():
			_note_quest(quests, stage, chamber)
		for index: int in level.side_paths.size():
			_note_side(sides, stage, index)
	_note_sprites(quests)
	_note_sprites(sides)
	if not quests.work.bar_drawn.is_empty():
		_seen["bar"] = true
	if not sides.motes_drawn.is_empty():
		_seen["motes"] = true
	_lines.append("drawn %s motes %s" % [quests.work.bar_drawn, sides.motes_drawn])


func _note_quest(quests: QuestProps, stage: int, chamber: int) -> void:
	var prop: QuestProp = quests.at(stage, chamber)
	var waiting: Sprite2D = prop.sprite
	if waiting == null and not prop.is_done():
		return
	var looks: QuestLooks = prop.looks
	var pieces: PackedStringArray = []
	for piece: Sprite2D in prop.dressing():
		pieces.append(_sprite_line(piece))
	(
		_lines
		. append(
			(
				"quest %d %d %s %s %s %s %s %s %s %s %s %s [%s]"
				% [
					stage,
					chamber,
					waiting != null,
					prop.part,
					prop.is_done(),
					looks.quest if looks != null else &"-",
					looks.mirrored if looks != null else false,
					prop.overlay(),
					prop.glint_part(),
					prop.is_glinting(),
					prop.head(),
					prop.spot(),
					" ".join(pieces),
				]
			)
		)
	)


func _note_side(sides: SideProps, stage: int, index: int) -> void:
	var gate: Sprite2D = sides.gate_at(stage, index).sprite
	var cache: Sprite2D = sides.cache_at(stage, index).sprite
	if gate == null and cache == null:
		return
	(
		_lines
		. append(
			(
				"side %d %d %s %s %s %s %s %s %s %s"
				% [
					stage,
					index,
					_sprite_line(gate),
					_sprite_line(cache),
					sides.gate_at(stage, index).spot(),
					sides.cache_at(stage, index).spot(),
					sides.gate_at(stage, index).is_open(),
					sides.cache_at(stage, index).glint_part(),
					sides.cache_at(stage, index).is_glinting(),
					sides.gate_at(stage, index).has_draught(),
				]
			)
		)
	)


## A line for every sprite under [param holder], in the order they are drawn.
func _note_sprites(holder: Node) -> void:
	for child: Node in holder.get_children():
		if child is Sprite2D:
			_lines.append(_sprite_line(child as Sprite2D))
		elif child is Node2D:
			_lines.append("node %s %s" % [_own_name(child), (child as Node2D).visible])
		if child is Node2D and child.get_child_count() > 0:
			_note_sprites(child)


## [param sprite]'s name, the region of its sheet it shows, where it stands, whether it shows,
## its tint and its facing.
func _sprite_line(sprite: Sprite2D) -> String:
	if sprite == null:
		return "none"
	var region: String = "-"
	var atlas := sprite.texture as AtlasTexture
	if atlas != null:
		region = "%s %s" % [atlas.atlas.resource_path, atlas.region]
	elif sprite.texture != null:
		region = "%s" % sprite.texture.get_size()
	return (
		"%s %s %s %s %s %s %s"
		% [
			_own_name(sprite),
			region,
			sprite.position,
			sprite.offset,
			sprite.visible,
			sprite.modulate,
			sprite.flip_h,
		]
	)


## A node's own name, or "-" for one Godot named (those carry a count of the nodes made).
static func _own_name(node: Node) -> String:
	var own: String = node.name
	return "-" if own.begins_with("@") else own
