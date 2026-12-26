class_name CampGreatWork
extends CampPiece
## A great work ([GreatWorkDef]) standing in [CampScene], at the spot of [CampSpots] named for its
## id. Nothing stands while the workshop that makes its material is not built; built, a plot
## marked out ([code]plot[/code] of its sheet in [constant SHEETS]), then the look of the stages
## raised ([code]stage_1[/code] and on), each drawn on one canvas whose pivot is the spot.
##
## A click on its box says [signal picked], and its tip words the stage and what the next costs.
## [method refresh] changes what shows only when the workshop's being built or the stage changed.
## What moves is a swell ([method swell]) when a stage is raised, and what a great work moves of
## its own ([method _live]).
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

var _sheet: PixelSheet
var _def: GreatWorkDef
## Holds the sprites at the spot, at the scene's scale: a swell scales it about its foot.
var _holder: Node2D
var _time: float = 0.0
## The stage shown: -1 while nothing stands, 0 for the plot.
var _stage: int = -1
var _swells: CampSwells
var _seen := ShownValues.new()
## The look's ink about the spot, measured as it is set.
var _ink: Rect2 = Rect2()


func _init(great_work_id: StringName) -> void:
	super()
	id = great_work_id


func setup(simulation: Simulation, scene: CampScene) -> void:
	super(simulation, scene)
	_def = Content.great_work(id)
	_sheet = PixelSheet.load_sheet(SHEETS[id])
	_holder = _holder_of("Holder")
	_swells = CampSwells.new([_holder] as Array[Node2D])
	_make_under()
	body = sprite(_sheet, &"plot", "Body", _holder)
	scene.light.wear(body)
	_make_over()
	box = _box("%sBox" % String(id).to_pascal_case(), picked.emit)
	visible = false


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
	_ink = ink_of(_sheet, body.texture)
	measured += 1
	_staged()
	place()


func advance(delta: float) -> void:
	advances += 1
	if _stage < 0:
		return
	_time += delta
	_live()
	if _swells.advance(delta):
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


## Swells the great work in its look as the simulation has it now. Called for a stage raised and
## heard fresh, while open.
func swell() -> void:
	refresh()
	if _stage >= 0:
		_swells.begin()


## Swells for [param event], a stage raised, and announces the stage on [param moment] (null for
## no banner) with its picture, its name and its line.
func announce(event: SimEvent, moment: UiMoment) -> void:
	swell()
	var index: int = event.amount - 1
	if moment != null and index >= 0 and index < _def.stages():
		moment.announce_picture(
			body.texture, _def.stage_names[index], _def.stage_lines[index], event
		)


func stop() -> void:
	_swells.stop()


func place() -> void:
	_holder.position = _scene.place_of(id)
	if _stage >= 0:
		_cover(box, _holder.position, _ink)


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
