extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/196-room-in-the-props/spec.md, one per requirement: a question
## about one prop is asked of the prop, which [QuestProps] and [SideProps] hand out, and nothing
## the world shows changes.

## The fingerprint of [method test_r1_the_props_show_what_they_did]'s stretch, as on `dev`.
const ON_DEV: int = 3608740177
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
		_play_quest(quest)
	_play_gate()
	for quest: StringName in QUESTS:
		for moment: String in ["waiting", "worked", "done"]:
			assert_true(_seen.has("%s %s" % [moment, quest]), "%s %s seen" % [quest, moment])
	for moment: String in ["walking off", "gate worked", "gate opened", "cache opened", "pointed"]:
		assert_true(_seen.has(moment), "%s seen" % moment)
	var found: int = "\n".join(_lines).hash()
	assert_eq(found, ON_DEV, "the props show what they did on dev (%d lines)" % _lines.size())
	if found != ON_DEV:
		gut.p("Fingerprint now: %d" % found)


# --- Helpers -------------------------------------------------------------------


## The world over a flat party short of [param quest], played until the quest is done and a
## little on (a wanderer until it has walked off), each frame noted.
func _play_quest(quest: StringName) -> void:
	var sim: Simulation = _party_short_of(quest)
	if sim == null:
		return
	# A few steps further back, so the prop is seen waiting before the party reaches it.
	sim.expedition.x -= WAIT_TILES
	sim.expedition._reset_trail()
	_show(sim)
	_frame_parts.append(_world.ambience.advance)
	_world.ambience.set_process(false)
	var key: Vector2i = _quest_room(sim, quest)
	_lines.append("quest %s at %s" % [quest, key])
	var after: int = -1
	for i: int in QUEST_FRAMES:
		var events: Array[SimEvent] = _play_frame()
		_note()
		_note_quest_moments(quest, key)
		if after < 0 and _has(events, SimEvent.Kind.QUEST_DONE):
			after = 0
		elif after >= 0:
			after += 1
		var gone: bool = after > 0 and not _world.quest_props.is_done(key.x, key.y)
		if after >= AFTER_DONE and (quest != QuestProps.WANDERER or gone):
			break
	_world.free()


## The room of the party's stage holding [param quest] that the party stands short of.
func _quest_room(sim: Simulation, quest: StringName) -> Vector2i:
	var e: Expedition = sim.expedition
	for room: LabyrinthChamber in sim.labyrinth.level(e.depth).chambers:
		if e.chambers.quest_in(e.depth, room.index) == quest and room.rect.position.x > e.x:
			return Vector2i(e.depth, room.index)
	fail_test("no room of %s ahead" % quest)
	return Vector2i(0, -1)


func _note_quest_moments(quest: StringName, key: Vector2i) -> void:
	var props: QuestProps = _world.quest_props
	if props.prop(key.x, key.y) != null and props.bar_fraction() < 0.0:
		_seen["waiting %s" % quest] = true
	if props.prop(key.x, key.y) != null and props.bar_fraction() >= 0.0:
		_seen["worked %s" % quest] = true
	if props.is_done(key.x, key.y):
		_seen["done %s" % quest] = true
		if String(props.part_of(key.x, key.y)).begins_with("walk"):
			_seen["walking off"] = true


## The world over a winding party before a gate it can open: the mouse rests on the gate, then
## the party opens it and its cache pays, each frame noted.
func _play_gate() -> void:
	var found: Vector2i = _find(2, false)
	_sim = winding_simulation(found.x)
	_sim.set_auto_push(false)
	set_party_level(_sim, QUEST_LEVEL)
	_stand_before(_sim, 2, found.y, 1)
	_show(_sim, 1, true)
	_world.side_props.follows_mouse = false
	_frame_parts.append(_world.ambience.advance)
	_world.ambience.set_process(false)
	_lines.append("gate at %s" % found)
	var sides: SideProps = _world.side_props
	var was_open: bool = true
	var after: int = -1
	for i: int in GATE_FRAMES:
		if i == 2:
			var gate: Sprite2D = sides.gate(2, found.y)
			if gate != null and gate.texture != null:
				sides.point_at(
					Rect2(gate.position + gate.offset, gate.texture.get_size()).get_center()
				)
				_seen["pointed"] = sides.tip.visible
		if i == 4:
			sides.point_at(Vector2(-1000, -1000))
		var events: Array[SimEvent] = _play_frame()
		_note()
		var open: bool = sides.is_open(2, found.y)
		if open and not was_open:
			_seen["gate opened"] = true
		was_open = open
		if sides.worked_spot().is_finite():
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


## Writes into [member _lines] what both scripts answer this frame: each question of the table
## for every prop standing on the stages about the party's, the work on show, and every sprite
## each script shows.
func _note() -> void:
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
					quests.bar_fraction(),
					quests.worker_label(),
					quests._bar_at,
					quests._name_at,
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
					sides.worked_spot(),
					sides.worked_side(),
					sides.worked_height(),
					sides.worked_name(),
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


func _note_quest(quests: QuestProps, stage: int, chamber: int) -> void:
	var waiting: Sprite2D = quests.prop(stage, chamber)
	if waiting == null and not quests.is_done(stage, chamber):
		return
	var looks: QuestLooks = quests.looks_of(stage, chamber)
	var pieces: PackedStringArray = []
	for piece: Sprite2D in quests.dressing_of(stage, chamber):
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
					quests.part_of(stage, chamber),
					quests.is_done(stage, chamber),
					looks.quest if looks != null else &"-",
					looks.mirrored if looks != null else false,
					quests.overlay_of(stage, chamber),
					quests.glint_part(stage, chamber),
					quests.is_glinting(stage, chamber),
					quests.head_of(stage, chamber),
					quests.spot(stage, chamber),
					" ".join(pieces),
				]
			)
		)
	)


func _note_side(sides: SideProps, stage: int, index: int) -> void:
	var gate: Sprite2D = sides.gate(stage, index)
	var cache: Sprite2D = sides.cache(stage, index)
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
					sides.gate_spot(stage, index),
					sides.cache_spot(stage, index),
					sides.is_open(stage, index),
					sides.glint_part(stage, index),
					sides.is_glinting(stage, index),
					sides.has_draught(stage, index),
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
			_lines.append("node %s %s" % [_named(child), (child as Node2D).visible])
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
			_named(sprite),
			region,
			sprite.position,
			sprite.offset,
			sprite.visible,
			sprite.modulate,
			sprite.flip_h,
		]
	)


## A node's own name, or "-" for one Godot named (those carry a count of the nodes made).
static func _named(node: Node) -> String:
	var own: String = node.name
	return "-" if own.begins_with("@") else own
