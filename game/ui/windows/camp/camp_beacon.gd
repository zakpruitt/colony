class_name CampBeacon
extends Control
## The Beacon in [CampScene], at its spot of [CampSpots] ([code]beacon[/code]). Nothing stands
## while the kiln is not built; built, a plot marked out ([code]plot[/code] of [constant SHEET]),
## then the look of the stages raised ([code]stage_1[/code] to [code]stage_4[/code]), each drawn
## on one canvas whose pivot is the spot.
##
## At the last stage the beam ([member beam], [code]beam_0[/code] to [code]beam_3[/code],
## [constant BEAM_RATE] frames a second) turns about the lamp behind the tower, carrying the
## lamp's glow, which swells and eases with it. The scene stands this before its tents, fire and
## figures, so the beam is over the sky and under them.
##
## It covers nothing itself (no size), so it takes no click; its box does, and its tip words the
## stage and what the next costs. [method refresh] changes what shows only when the kiln's being
## built or the stage changed. Only [method advance] moves anything, and the scene calls it only
## while the Camp is open: the beam, and a swell ([method swell]) when a stage is raised.

## The Beacon or its plot was clicked.
signal picked

const SHEET: StringName = &"res://assets/sprites/props/camp_beacon.png"
## The great work this is, and the workshop whose being built marks its plot out.
const BEACON: StringName = &"beacon"
const KILN: StringName = &"kiln"
## The beam's frames a second.
const BEAM_RATE: float = 2.0
const BEAMS: Array[StringName] = [&"beam_0", &"beam_1", &"beam_2", &"beam_3"]
## The words of its tip.
const TITLE: String = "The Beacon"

## The look of the stage built, and the beam turning over it (shown at the last stage only).
var body: Sprite2D
var beam: Sprite2D
## The box that answers the mouse, over the look's ink.
var box: Control
## How many times [method advance] was called, and how many times what shows was set anew.
var advances: int = 0
var shown: int = 0
## How many times the look's opaque pixels were measured.
var measured: int = 0

var _simulation: Simulation
var _scene: CampScene
var _sheet: PixelSheet
## Holds the sprites at the spot, at the scene's scale: a swell scales it about its foot.
var _holder: Node2D
var _beams: Array[Texture2D] = []
var _beam_frame: int = 0
var _time: float = 0.0
## The stage shown: -1 while nothing stands, 0 for the plot.
var _stage: int = -1
## Seconds of the swell gone, or less than 0 while none plays.
var _swell: float = -1.0
var _seen := ShownValues.new()
## The look's opaque pixels on the sheet's canvas, measured as it is set, and what a click does.
var _inked: Rect2i = Rect2i()
var _pick: Callable = Callable()


func _init() -> void:
	name = "CampBeacon"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once, with [param scene] the scene it stands in. [param world] is not read: the window
## that hears the events decides which are fresh.
func setup(simulation: Simulation, _world: World, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	_sheet = PixelSheet.load_sheet(String(SHEET))
	_pick = picked.emit
	_holder = Node2D.new()
	_holder.name = "Beacon"
	_holder.scale = Vector2.ONE * CampScene.SCALE
	add_child(_holder)
	for part: StringName in BEAMS:
		_beams.append(_sheet.part(part))
	beam = _sprite(BEAMS[0], "Beam")
	beam.visible = false
	body = _sprite(&"plot", "Body")
	box = Control.new()
	box.name = "BeaconBox"
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(_on_box_input)
	add_child(box)
	visible = false
	scene.resized.connect(place)


## Gives the box its tip.
func add_tips(tips: UiTip) -> void:
	tips.attach(box, _tip_line, TITLE)


## Shows the Beacon as the simulation has it now; cheap when nothing it shows changed.
func refresh() -> void:
	if _simulation == null:
		return
	_seen.begin()
	_seen.see(_simulation.works.level(KILN) > 0)
	_seen.see(_simulation.works.stage(BEACON))
	if _seen.changed():
		_show()


## Turns the beam and runs a swell on by [param delta] seconds. The scene calls it only while
## the Camp is open.
func advance(delta: float) -> void:
	advances += 1
	if _stage < 0:
		return
	if beam.visible:
		_time += delta
		var frame: int = floori(_time * BEAM_RATE) % _beams.size()
		if frame != _beam_frame:
			_beam_frame = frame
			beam.texture = _beams[frame]
	if _swell >= 0.0:
		_swell += delta
		var grown: float = 1.0
		if _swell >= CampThings.SWELL_SECONDS:
			_swell = -1.0
		else:
			grown += (CampThings.SWELL - 1.0) * sin(PI * _swell / CampThings.SWELL_SECONDS)
		_holder.scale = Vector2.ONE * CampScene.SCALE * grown
		shown += 1


## Swells the Beacon in its look as the simulation has it now, for
## [constant CampThings.SWELL_SECONDS]. Called for a stage raised and heard fresh, while open.
func swell() -> void:
	refresh()
	if _stage >= 0:
		_swell = 0.0


## Ends a swell at once: one cut off as the Camp closes does not play its rest when it opens.
func stop() -> void:
	_swell = -1.0
	if _holder != null:
		_holder.scale = Vector2.ONE * CampScene.SCALE


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		stop()


## The look of the stage built, or the plot, and the beam at the last stage.
func _show() -> void:
	shown += 1
	var def: GreatWorkDef = Content.great_work(BEACON)
	_stage = _simulation.works.stage(BEACON) if _simulation.works.level(KILN) > 0 else -1
	visible = _stage >= 0
	if _stage < 0:
		return
	body.texture = _sheet.part(&"plot" if _stage == 0 else StringName("stage_%d" % _stage))
	_inked = body.texture.get_image().get_used_rect()
	measured += 1
	beam.visible = def != null and _stage >= def.stages()
	place()


## Stands the Beacon at its spot, its box over the look's ink.
func place() -> void:
	if _scene == null:
		return
	var foot: Vector2 = _scene.place_of(BEACON)
	_holder.position = foot
	if _stage < 0:
		return
	box.position = foot + Vector2(_inked.position - _sheet.pivot) * CampScene.SCALE
	box.size = Vector2(_inked.size) * CampScene.SCALE


## A sprite of the sheet's [param part], its pivot at the spot, in the holder.
func _sprite(part: StringName, node_name: String) -> Sprite2D:
	var made := Sprite2D.new()
	made.name = node_name
	made.texture = _sheet.part(part)
	made.centered = false
	made.offset = -Vector2(_sheet.pivot)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder.add_child(made)
	return made


## A click on the box picks the Beacon; the scene's [CampPan] hears it first, as a drag begun
## there pans.
func _on_box_input(event: InputEvent) -> void:
	if _scene.looking.hear(event, box, _pick):
		accept_event()


## The stage built and what the next costs: [code]Stage 2 of 4: Tower. Next: Lamp room for 60
## firebrick.[/code]
func _tip_line() -> String:
	var def: GreatWorkDef = Content.great_work(BEACON)
	if _simulation == null or def == null:
		return ""
	var stage: int = _simulation.works.stage(BEACON)
	var said: String = "Stage %d of %d" % [stage, def.stages()]
	if stage > 0:
		said += ": %s" % def.stage_names[stage - 1]
	if stage >= def.stages():
		return said + "."
	return (
		"%s. Next: %s for %s."
		% [said, def.stage_names[stage], GreatWorkPanel.stage_price(def, stage)]
	)
