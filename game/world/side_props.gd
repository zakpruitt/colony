class_name SideProps
extends Node2D
## The gates and caches of the side paths of every built stage. Each side path
## ([member LabyrinthLevel.side_paths]) shows its gate on the floor where it stands
## ([member SidePath.gate_at] along the path's course), by the gate's kind, and a strongbox at
## the middle of its cache room's floor. Each sheet has a [code]closed[/code] and an
## [code]open[/code] part: a gate is closed while its cache is full and open from the moment the
## party opens it until the cache refills; a cache is closed while full and open while empty.
## What is shown is read from the simulation's state, so it is true after a stall or time away.
##
## A child of [World], beside [QuestProps] and drawn under the darkness like it. The world calls
## [method scan] whenever it looks for waiting monsters and [method animate] once a frame.
## Each is shown in its area's light ([method PropLight.material]). A full cache out of the
## party's light carries a glint in its gold ([PropGlints]); a closed hidden crack
## breathes a few motes; a closed gate under the mouse shows its [GateTip], unless it stands
## where the world is drawn black ([method Ambience.hides]).
## From the Beacon's lamp room on ([method BeaconLight.shows_side_paths]) each gate of the stage
## shown standing in the black glints too, in the most saturated colour of its baked sheet
## ([member gate_glints]).
## A gate or a cache answers for itself ([method gate_at], [method cache_at], [SideProp]); the gate
## being worked does too ([member worked]), which [QuestProps] asks to stand the worker by it.

## Where the sheets are, each named for its gate's id; and the cache's.
const DIR: String = "res://assets/sprites/props/"
const CACHE: StringName = &"cache"
## The two parts of every sheet.
const CLOSED: StringName = &"closed"
const OPEN: StringName = &"open"
## The gate whose closed part breathes motes, how many, and how many times a second they move.
const DRAUGHTY: StringName = &"hidden_crack"
const MOTES: int = 4
const MOTE_STEPS: float = 8.0
## No side path.
const NONE: Vector2i = Vector2i(0, -1)
## How far past its gate, in tiles of the path's course, a party must be for the gate to have
## been opened.
const PAST: float = 0.01
## How far toward white the heart of a gate's glint is from its colour.
const HEART_WHITE: float = 0.6

## Each gate sheet's glint colours, read from its source once; null for none.
static var _gate_tones: Dictionary[String, DeepglowTone] = {}

## The tip of the gate under the mouse.
var tip: GateTip
## The folder the sheets are looked for in. A gate whose id has no sheet there is drawn as
## nothing; everything else about it goes on.
var sheets: String = DIR
## Whether the tip follows the real mouse; a test turns it off and calls [method point_at].
var follows_mouse: bool = true
## Where the last draw of the draughts put each mote, in world pixels. Tests read it.
var motes_drawn: PackedVector2Array = []
## The gate the party is working at ([GateWork]), made once.
var worked: GateWork
## The glints of the gates standing in the black, lit by the Beacon.
var gate_glints: PropGlints
## How many times the gates in the black have been looked over, for tests.
var gate_lists: int = 0

var _world: World
var _simulation: Simulation
## Each side path's gate and cache, by Vector2i(stage, place in the level's side paths).
var _gates: Dictionary[Vector2i, SideProp] = {}
var _caches: Dictionary[Vector2i, SideProp] = {}
## The two props, a gate and a cache, that answer for every place with none, kept out of the
## tree and freed with the side props.
var _empty_gate: SideProp
var _empty_cache: SideProp
## The full caches: those that may glint.
var _full: Dictionary[Vector2i, Sprite2D] = {}
var _glints: PropGlints
## The gates of the stage shown standing in the black, while the Beacon has them glint; made again
## each frame into the same table.
var _dark_gates: Dictionary[Vector2i, Sprite2D] = {}
## What the dark gates were last listed for: the seen map's changes, the stage shown, the gates'
## changes and the Beacon's stage.
var _dark_for: Vector4i = Vector4i(-1, -1, -1, -1)
## Goes up each time gates are made or taken away.
var _gates_made: int = 0
## The colours of a full cache's glint: its gold.
var _gold := DeepglowTone.new()
## The side path whose gate was heard to open on the trip the party is on: its gate stands open
## ([method SideProp.is_open]).
var _passed: Vector2i = NONE
## The tick of the last cache heard to open, and where that cache stands.
var _paid_tick: int = -1
var _paid_at: Vector2 = Vector2.ZERO
## The closed gate under the mouse; the gate the tip's words are for, and whether the party
## may have changed since they were written.
var _hovered: Vector2i = NONE
var _worded: Vector2i = NONE
var _words_stale: bool = false
## The motes of the draughty gates, drawn over the props; their clock and the step last drawn.
var _draught: Node2D
## The area whose light the draughts are drawn in, and that light.
var _draught_of: StringName = &"-"
var _draught_tone: Color
var _time: float = 0.0
var _mote_step: int = -1


## Call once, before the first scan.
func setup(world: World, simulation: Simulation) -> void:
	_world = world
	_simulation = simulation
	_draught = Node2D.new()
	_draught.name = "Draught"
	_draught.draw.connect(_draw_draught)
	add_child(_draught)
	_glints = PropGlints.new()
	add_child(_glints)
	_glints.setup(world)
	gate_glints = PropGlints.new()
	add_child(gate_glints)
	gate_glints.setup(world)
	gate_glints.name = "GateGlints"
	_gold.colour = Deepglow.colour(&"gold")
	_gold.hot = Deepglow.colour(&"gold_hot")
	_gold.dim = Deepglow.colour(&"gold_dim")
	tip = GateTip.new()
	add_child(tip)
	worked = GateWork.new(simulation, self)
	_empty_gate = SideProp.new(self, NONE, false, false)
	_empty_cache = SideProp.new(self, NONE, true, false)
	world.listeners.hear(
		_on_sim_event,
		[
			SimEvent.Kind.LEVEL_UP,
			SimEvent.Kind.MICROSKILL_LEARNED,
			SimEvent.Kind.SKILL_CHOSEN,
			SimEvent.Kind.ORDER_CHANGED,
			SimEvent.Kind.GATE_OPENED,
			SimEvent.Kind.CACHE_OPENED
		]
	)


## The gate of side path [param index] on [param stage]: the one shown, or while that stage is
## not shown the prop the side props share for a place with none, its [member SideProp.sprite]
## null. Never null after [method setup]; builds nothing.
func gate_at(stage: int, index: int) -> SideProp:
	var shown: SideProp = _gates.get(Vector2i(stage, index), null)
	if shown == null:
		shown = _empty_gate
		shown._key = Vector2i(stage, index)
	return shown


## The cache of side path [param index] on [param stage], as [method gate_at] answers a gate.
func cache_at(stage: int, index: int) -> SideProp:
	var shown: SideProp = _caches.get(Vector2i(stage, index), null)
	if shown == null:
		shown = _empty_cache
		shown._key = Vector2i(stage, index)
	return shown


## The part [param shown] (a gate or a cache) shows: [constant CLOSED], [constant OPEN], or
## [code]&""[/code] for null.
static func part_of(shown: Sprite2D) -> StringName:
	if shown == null:
		return &""
	var part: StringName = shown.get_meta(&"part", &"")
	return part


## Where the gate of side path [param index] on [param stage] of [param labyrinth] stands, in
## world pixels: on the floor of the room it leaves, at the head or foot of its ladder or the
## mouth of its tunnel.
static func gate_spot_in(labyrinth: Labyrinth, stage: int, index: int) -> Vector2:
	var path: SidePath = labyrinth.level(stage).side_paths[index]
	return WorldPlaces.feet(path.course.point_at(path.gate_at))


## Where the cache of side path [param index] on [param stage] of [param labyrinth] stands: the
## middle of its room's floor.
static func cache_spot_in(labyrinth: Labyrinth, stage: int, index: int) -> Vector2:
	var room: LabyrinthChamber = labyrinth.level(stage).side_paths[index].room
	var middle: float = floorf((room.rect.position.x + room.rect.end.x) / 2.0)
	return Vector2(middle * World.TILE, WorldPlaces.floor_line(room))


## How tall [param shown] is, in pixels; 0 for none, or for a gate with no sheet.
static func height_of(shown: Sprite2D) -> float:
	if shown == null or shown.texture == null:
		return 0.0
	return float(shown.texture.get_height())


## Where the gains of [param event] leave from when a cache paid them (they come on the tick it
## opened): that cache's place on its floor. [constant Vector2.INF] for any other gain.
func gains_from(event: SimEvent) -> Vector2:
	return _paid_at if event.tick == _paid_tick else Vector2.INF


## [method gains_from] of [param world]'s side props; [constant Vector2.INF] when it has none.
static func origin(world: World, event: SimEvent) -> Vector2:
	return world.side_props.gains_from(event) if world.side_props != null else Vector2.INF


## The side path of the party's stage with the gate at [param gate_index] in
## [method Content.gate_ids] that leaves nearest the party, or -1: the one a GATE_SEALED tells
## of.
func nearest(gate_index: int) -> int:
	var ids: Array[StringName] = Content.gate_ids()
	if gate_index < 0 or gate_index >= ids.size():
		return -1
	var run: Expedition = _simulation.expedition
	var paths: Array[SidePath] = _simulation.labyrinth.level(run.depth).side_paths
	var found: int = -1
	for index: int in paths.size():
		if paths[index].gate != ids[gate_index]:
			continue
		if found < 0 or absf(paths[index].at - run.x) < absf(paths[found].at - run.x):
			found = index
	return found


## The sheet of the gate [param id], or of the [constant CACHE]; null when there is none.
static func sheet_of(id: StringName, dir: String = DIR) -> PixelSheet:
	var path: String = dir + String(id) + ".png"
	return PixelSheet.load_sheet(path) if ResourceLoader.exists(path) else null


## Takes every gate and cache away when the party arrives in another area; [method scan] gives
## the new area's stages theirs.
func clear() -> void:
	for shown: Sprite2D in _gates.values() + _caches.values():
		shown.free()
	for key: Vector2i in _gates:
		_glints.forget(key)
		gate_glints.forget(key)
	_gates.clear()
	_dark_gates.clear()
	_gates_made += 1
	_caches.clear()
	_full.clear()
	_passed = NONE
	_hovered = NONE
	tip.hide_tip()
	_draught.queue_redraw()


## Gives every side path of the stages in [param built] its gate and cache, takes away those of
## stages no longer built, and shows each as the simulation has it now.
func scan(built: Array[int]) -> void:
	if _simulation.expedition.side_path < 0:
		_passed = NONE
	_words_stale = true
	for key: Vector2i in _gates.keys():
		if not built.has(key.x):
			_gates[key].free()
			_caches[key].free()
			_gates.erase(key)
			_gates_made += 1
			_caches.erase(key)
			_full.erase(key)
			_dark_gates.erase(key)
			_glints.forget(key)
			gate_glints.forget(key)
	for stage: int in built:
		var paths: Array[SidePath] = _simulation.labyrinth.level(stage).side_paths
		for index: int in paths.size():
			var key := Vector2i(stage, index)
			if not _gates.has(key):
				_gates[key] = _add(paths[index].gate, key, false)
				_gates_made += 1
				_caches[key] = _add(CACHE, key, true)
				_glints.set_tone(key, _gold)
				var tone: DeepglowTone = _gate_tone(paths[index].gate, sheets)
				if tone != null:
					gate_glints.set_tone(key, tone)
			_refresh(key)


## Pulses the glints, moves the motes and brings the tip up to date.
func animate(delta: float) -> void:
	_glints.pulse(delta, _full)
	_find_dark_gates()
	gate_glints.pulse(delta, _dark_gates)
	if _gates.is_empty():
		return
	_time = fposmod(_time + delta, 4096.0)
	var step: int = int(_time * MOTE_STEPS)
	if step != _mote_step:
		_mote_step = step
		_draught.queue_redraw()
	if follows_mouse:
		# Beside the world's picture the mouse is on nothing of the world.
		var on_view: bool = get_viewport_rect().has_point(get_viewport().get_mouse_position())
		point_at(get_global_mouse_position() if on_view else UiTip.NOWHERE)
	elif _hovered != NONE:
		_show_tip()


## Puts the mouse at [param at], in world pixels: a closed gate standing there shows its tip,
## and anywhere else hides it. A gate the party has not seen shows none.
func point_at(at: Vector2) -> void:
	_hovered = NONE
	for key: Vector2i in _gates:
		var shown: Sprite2D = _gates[key]
		if part_of(shown) == CLOSED and _rect_of(shown).has_point(at) and not _unseen(shown):
			_hovered = key
			break
	_show_tip()


## Lists the gates of the stage shown standing in the black, while the Beacon has them glint:
## again only when the seen map, the stage shown, the gates or the Beacon's stage have moved, and
## none, with nothing looked at, while the Beacon lights everything.
func _find_dark_gates() -> void:
	var ambience: Ambience = _world.ambience
	if ambience == null:
		return
	var beacon: BeaconLight = ambience.beacon
	var stage: int = _world.shown_stage()
	var looked: Vector4i = Vector4i(ambience.seen.changes, stage, _gates_made, beacon.stage)
	if looked == _dark_for:
		return
	_dark_for = looked
	_dark_gates.clear()
	if not beacon.shows_side_paths() or beacon.lights_all():
		return
	gate_lists += 1
	for key: Vector2i in _gates:
		var shown: SideProp = _gates[key]
		if key.x != stage or shown.texture == null:
			continue
		if ambience.seen.nearness_at(_rect_of(shown).get_center()) <= 0.0:
			_dark_gates[key] = shown


## The glint colours of the gate [param id], from its baked sheet in [param dir]: the most
## saturated opaque colour on it (the brighter of two as saturated), with a heart nearer white
## and a dimmer shade. Found once a sheet; null when it has no sheet.
static func _gate_tone(id: StringName, dir: String) -> DeepglowTone:
	var path: String = dir + String(id) + ".png"
	if _gate_tones.has(path):
		return _gate_tones[path]
	var sheet: PixelSheet = sheet_of(id, dir)
	var image: Image = null
	if sheet != null and sheet.part_names.size() > 0:
		image = SpriteBounds.image_of(sheet.part(StringName(sheet.part_names[0])).atlas)
	var tone: DeepglowTone = null
	if image != null:
		var best: Color = Color.TRANSPARENT
		for y: int in image.get_height():
			for x: int in image.get_width():
				var colour: Color = image.get_pixel(x, y)
				if colour.a < 1.0:
					continue
				if best.a < 1.0 or colour.s > best.s or (colour.s == best.s and colour.v > best.v):
					best = colour
		if best.a >= 1.0:
			tone = DeepglowTone.new()
			tone.colour = best
			tone.hot = best.lerp(Color.WHITE, HEART_WHITE)
			tone.dim = best.darkened(0.5)
	_gate_tones[path] = tone
	return tone


## True if [param shown] stands where the world is drawn black.
func _unseen(shown: Sprite2D) -> bool:
	var ambience: Ambience = _world.ambience
	return ambience != null and ambience.hides(_rect_of(shown).get_center())


func _show_tip() -> void:
	var shown: Sprite2D = _gates.get(_hovered, null)
	if shown == null or part_of(shown) != CLOSED or _unseen(shown):
		_hovered = NONE
		tip.hide_tip()
		return
	var screen: Rect2 = (
		get_viewport().get_canvas_transform().affine_inverse()
		* Rect2(Vector2.ZERO, get_viewport_rect().size)
	)
	if _worded != _hovered or _words_stale or not tip.visible:
		if not tip.write(_simulation, _hovered.x, _hovered.y):
			tip.hide_tip()
			return
		_worded = _hovered
		_words_stale = false
	tip.place(_rect_of(shown), screen)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _empty_gate != null:
		_empty_gate.free()
		_empty_cache.free()


## The id of the sheet [param shown] was made from.
static func _sheet_id(shown: Sprite2D) -> StringName:
	var id: StringName = shown.get_meta(&"sheet", &"")
	return id


static func _rect_of(shown: Sprite2D) -> Rect2:
	if shown.texture == null:
		return Rect2(shown.position, Vector2.ZERO)
	return Rect2(shown.position + shown.offset, shown.texture.get_size())


func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.LEVEL_UP, SimEvent.Kind.MICROSKILL_LEARNED, SimEvent.Kind.ORDER_CHANGED:
			_words_stale = true
		SimEvent.Kind.SKILL_CHOSEN:
			_words_stale = true
		SimEvent.Kind.GATE_OPENED, SimEvent.Kind.CACHE_OPENED:
			# An old event may be of a stage the party has left: only what the simulation says
			# now is shown, and nothing is kept from it.
			var stage: int = _simulation.expedition.depth
			var key := Vector2i(stage, event.amount)
			if not _world.may_animate(event) or not _gates.has(key):
				for shown: Vector2i in _gates:
					_refresh(shown)
			elif event.kind == SimEvent.Kind.GATE_OPENED:
				_passed = key
				_refresh(key)
			else:
				_paid_tick = event.tick
				_paid_at = cache_spot_in(_simulation.labyrinth, stage, event.amount)
				_refresh(key)


## Shows the gate and the cache of side path [param key] as the simulation has them now.
func _refresh(key: Vector2i) -> void:
	if not _gates.has(key):
		return
	var full: bool = SidePathRules.is_full(_simulation.expedition, key.x, key.y)
	if _show(_gates[key], OPEN if _gates[key].is_open() else CLOSED):
		_draught.queue_redraw()
	_show(_caches[key], CLOSED if full else OPEN)
	if full:
		_full[key] = _caches[key]
	else:
		_full.erase(key)


## The gate or, if [param cache], the cache of side path [param key], of the sheet [param id] and
## standing on its spot, no part shown yet.
func _add(id: StringName, key: Vector2i, cache: bool) -> SideProp:
	var made := SideProp.new(self, key, cache, true)
	made.set_meta(&"sheet", id)
	made.centered = false
	made.position = made.spot()
	var view: LabyrinthView = _world.labyrinth_view
	made.material = PropLight.material(view.area if view != null else &"")
	add_child(made)
	# Under the motes and the glints, which were added first.
	move_child(made, 0)
	return made


## Shows [param part] of [param shown]'s sheet. True if that changed what it shows.
func _show(shown: Sprite2D, part: StringName) -> bool:
	if part_of(shown) == part:
		return false
	var sheet: PixelSheet = sheet_of(_sheet_id(shown), sheets)
	if sheet == null or not sheet.has_part(part):
		return false
	shown.texture = sheet.part(part)
	# The pivot pixel (the bottom centre) sits just above the floor line, as a character's feet do.
	shown.offset = -Vector2(sheet.part_pivot(part)) - Vector2(0, 1)
	shown.set_meta(&"part", part)
	return true


## The colour of a crack's draught: the light of the area the party is in.
func _draught_light() -> Color:
	var place: StringName = _simulation.expedition.place
	if place != _draught_of:
		_draught_of = place
		_draught_tone = Deepglow.of_area(place).colour
	return _draught_tone


## A few pale motes drifting out of each closed crack, toward the room it is in.
func _draw_draught() -> void:
	motes_drawn.clear()
	var pale: Color = _draught_light()
	for key: Vector2i in _gates:
		var shown: SideProp = _gates[key]
		if not shown.has_draught():
			continue
		var height: float = height_of(shown)
		for i: int in MOTES:
			var along: float = fposmod(_mote_step / (MOTE_STEPS * 2.5) + float(i) / MOTES, 1.0)
			if along > 0.85:
				continue
			var side: float = -1.0 if (i + key.y) % 2 == 0 else 1.0
			var at := Vector2(
				side * (2.0 + along * 14.0),
				-height * (0.25 + 0.17 * i) - sin(along * TAU + i) * 2.0 - along * 4.0
			)
			var mote: Vector2 = (shown.position + at).round()
			motes_drawn.append(mote)
			_draught.draw_rect(Rect2(mote, Vector2.ONE), pale)
