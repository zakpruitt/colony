class_name CampGreatWork
extends Control
## A great work ([GreatWorkDef]) standing in [CampScene], at the spot of [CampSpots] named for its
## id. Nothing stands while the workshop that makes its material is not built; built, a plot
## marked out ([code]plot[/code] of its sheet in [constant SHEETS]), then the look of the stages
## raised ([code]stage_1[/code] and on), each drawn on one canvas whose pivot is the spot.
##
## It covers nothing itself (no size), so it takes no click; its box does, and its tip words the
## stage and what the next costs. [method refresh] changes what shows only when the workshop's
## being built or the stage changed. Only [method advance] moves anything, and the scene calls it
## only while the Camp is open: a swell ([method swell]) when a stage is raised, and what a great
## work moves of its own ([method _live]).
##
## Extended by each great work of the camp ([CampBeacon], [CampTree]).

## The great work or its plot was clicked.
signal picked

## Each great work's sheet: a plot and a look a stage.
const SHEETS: Dictionary[StringName, String] = {
	&"beacon": "res://assets/sprites/props/camp_beacon.png",
	&"elder_tree": "res://assets/sprites/props/camp_tree.png",
}

## The great work's id, which is its spot's name.
var id: StringName
## The look of the stage built.
var body: Sprite2D
## The box that answers the mouse, over the look's ink.
var box: Control
## The colour of its bar in the camp.
var light: StringName = UiColours.GOLD
## How many times [method advance] was called, and how many times what shows was set anew.
var advances: int = 0
var shown: int = 0
## How many times the look's opaque pixels were measured.
var measured: int = 0

var _simulation: Simulation
var _scene: CampScene
var _sheet: PixelSheet
var _def: GreatWorkDef
## Holds the sprites at the spot, at the scene's scale: a swell scales it about its foot.
var _holder: Node2D
var _time: float = 0.0
## The stage shown: -1 while nothing stands, 0 for the plot.
var _stage: int = -1
## Seconds of the swell gone, or less than 0 while none plays.
var _swell: float = -1.0
var _seen := ShownValues.new()
## The look's opaque pixels on the sheet's canvas, measured as it is set, and what a click does.
var _inked: Rect2i = Rect2i()
var _pick: Callable = Callable()


func _init(great_work_id: StringName) -> void:
	id = great_work_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once, with [param scene] the scene it stands in.
func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	_def = Content.great_work(id)
	_sheet = PixelSheet.load_sheet(SHEETS[id])
	_pick = picked.emit
	_holder = Node2D.new()
	_holder.name = "Holder"
	_holder.scale = Vector2.ONE * CampScene.SCALE
	add_child(_holder)
	_make_under()
	body = _sprite(&"plot", "Body")
	scene.light.wear(body)
	_make_over()
	box = Control.new()
	box.name = "%sBox" % String(id).to_pascal_case()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(_on_box_input)
	add_child(box)
	visible = false
	scene.resized.connect(place)


## Gives the box its tip.
func add_tips(tips: UiTip) -> void:
	tips.attach(box, _tip_line, _def.display_name)


## Shows the great work as the simulation has it now; cheap when nothing it shows changed.
func refresh() -> void:
	if _simulation == null:
		return
	var stands: bool = GreatWorkPanel.seen(_def, _simulation.works)
	var stage: int = _simulation.works.stage(id)
	_seen.begin()
	_seen.see(stands)
	_seen.see(stage)
	if not _seen.changed():
		return
	shown += 1
	_stage = stage if stands else -1
	visible = stands
	if not stands:
		return
	body.texture = _sheet.part(&"plot" if stage == 0 else StringName("stage_%d" % stage))
	_inked = body.texture.get_image().get_used_rect()
	measured += 1
	_staged()
	place()


## Moves what it moves of its own and runs a swell on by [param delta] seconds. The scene calls
## it only while the Camp is open.
func advance(delta: float) -> void:
	advances += 1
	if _stage < 0:
		return
	_time += delta
	_live()
	if _swell >= 0.0:
		_swell += delta
		var grown: float = 1.0
		if _swell >= CampThings.SWELL_SECONDS:
			_swell = -1.0
		else:
			grown += (CampThings.SWELL - 1.0) * sin(PI * _swell / CampThings.SWELL_SECONDS)
		_holder.scale = Vector2.ONE * CampScene.SCALE * grown
		shown += 1


## The stage shown: -1 while nothing stands, 0 for the plot.
func stage_shown() -> int:
	return _stage


## The light it gives at the stage shown; null for none.
func lamp() -> CampLight.Light:
	return lamp_of(id, _stage)


## The light great work [param work_id] gives at [param stage]; null for none.
static func lamp_of(work_id: StringName, stage: int) -> CampLight.Light:
	match work_id:
		CampBeacon.BEACON:
			return CampBeacon.lamp_at(stage)
		CampTree.TREE:
			return CampTree.lamp_at(stage)
	return null


## Swells the great work in its look as the simulation has it now, for
## [constant CampThings.SWELL_SECONDS]. Called for a stage raised and heard fresh, while open.
func swell() -> void:
	refresh()
	if _stage >= 0:
		_swell = 0.0


## Swells for [param event], a stage raised, and announces the stage on [param moment] (null for
## no banner) with its picture, its name and its line.
func announce(event: SimEvent, moment: UiMoment) -> void:
	swell()
	var index: int = event.amount - 1
	if moment != null and index >= 0 and index < _def.stages():
		moment.announce_picture(
			body.texture, _def.stage_names[index], _def.stage_lines[index], event
		)


## Ends a swell at once: one cut off as the Camp closes does not play its rest when it opens.
func stop() -> void:
	_swell = -1.0
	if _holder != null:
		_holder.scale = Vector2.ONE * CampScene.SCALE


## Stands the great work at its spot, its box over the look's ink.
func place() -> void:
	if _scene == null:
		return
	var foot: Vector2 = _scene.place_of(id)
	_holder.position = foot
	if _stage < 0:
		return
	box.position = foot + Vector2(_inked.position - _sheet.pivot) * CampScene.SCALE
	box.size = Vector2(_inked.size) * CampScene.SCALE


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		stop()


## Makes what is drawn under the look; for a great work that has some.
func _make_under() -> void:
	pass


## Makes what is drawn over the look; for a great work that has some.
func _make_over() -> void:
	pass


## Called as another stage's look is set.
func _staged() -> void:
	pass


## Moves what the great work moves of its own to [member _time], a frame of the open Camp.
func _live() -> void:
	pass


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


## A click on the box picks the great work; the scene's [CampPan] hears it first, as a drag begun
## there pans.
func _on_box_input(event: InputEvent) -> void:
	if _scene.looking.hear(event, box, _pick):
		accept_event()


## The stage built and what the next costs: [code]Stage 2 of 4: Tower. Next: Lamp room for 60
## firebrick.[/code]
func _tip_line() -> String:
	if _simulation == null:
		return ""
	var stage: int = _simulation.works.stage(id)
	var said: String = "Stage %d of %d" % [stage, _def.stages()]
	if stage > 0:
		said += ": %s" % _def.stage_names[stage - 1]
	if stage >= _def.stages():
		return said + "."
	return (
		"%s. Next: %s for %s."
		% [said, _def.stage_names[stage], GreatWorkPanel.stage_price(_def, stage)]
	)
