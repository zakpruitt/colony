class_name CampWorkshop
extends CampPiece
## A workshop in [CampScene] (the kiln, the apothecary), at its spot of [CampSpots], and from
## its keeper's level its keeper. What differs between workshops is a row of [method row_of]:
## its sheet and the parts on it, its keeper, its spot and the words of the keeper's tip.
## Nothing stands while the workshop is not built; built, it shows its level's look
## ([code]<id>_1[/code] to [code]<id>_4[/code]), each drawn on one canvas whose pivot is the
## spot, so the part that works (the kiln's fire door, the apothecary's cauldron) is at one place
## in all four.
##
## While a batch is made the lit part ([member door]) covers the dark one and something rises
## from it ([member smoke], [constant RISE_RATE] frames a second); idle, neither shows. The
## finish use earns ([method Works.finish]) shows as three marks, each kept once earned. The
## keeper ([member keeper], on the heroes' rig) stands at the work facing it, and while a batch
## is made plays its attack at it every [constant WORK_EVERY] seconds.
##
## Its boxes' tips word the workshop's state. [method refresh] changes what shows only when the
## level, the work or the finish changed. What moves is what rises, the keeper at
## [constant CampScene.CALM], a swell when a level is bought ([method hear]) and a puff when a
## batch is done.

## The workshop or its keeper was clicked.
signal picked

## Seconds between the keeper's strokes at the work while a batch is made.
const WORK_EVERY: float = 2.5
## The keeper's stroke's wind-up in seconds.
const WORK_WINDUP: float = 0.35
## The rising frames a second.
const RISE_RATE: float = 4.0
## A puff: how long it lasts, and its size against the rising frame's as it begins and as it
## ends, across and up.
const PUFF_SECONDS: float = 0.8
const PUFF_FROM: Vector2 = Vector2(1.3, 1.2)
const PUFF_TO: Vector2 = Vector2(1.9, 1.6)
## The keeper's box for the mouse, in sprite pixels.
const KEEPER_BOX: Vector2 = Vector2(14, 28)
## The workshops that stand in the camp.
const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"

## The look of the workshop's level, the lit part over it, and what rises.
var body: Sprite2D
var door: Sprite2D
var smoke: Sprite2D
## The three marks of use, in the order they are earned.
var finish: Array[Sprite2D] = []
## Null below the keeper's level.
var keeper: CharacterSprite
## The boxes that answer the mouse: the workshop's and its keeper's.
var box: Control
var keeper_box: Control
## The larger burst a batch done puffs; hidden at rest.
var puff: Sprite2D
## How many times [method advance] was called, and the look's opaque pixels measured.
var advances: int = 0
var measured: int = 0

var _world: World
var _id: StringName
var _row: Row
var _sheet: PixelSheet
## Holds the workshop's sprites at its spot, at the scene's scale: a swell scales it about its
## foot.
var _holder: Node2D
var _rises: Array[Texture2D] = []
var _rise_frame: int = 0
var _time: float = 0.0
## The look shown (0: none) and whether a batch is being made.
var _level: int = 0
var _working: bool = false
## Seconds until the keeper's next stroke while a batch is made.
var _work_in: float = 0.0
var _swells: CampSwells
## Seconds of the puff gone, or less than 0 while none plays.
var _puff: float = -1.0
var _seen := ShownValues.new()
## The look's ink about the spot, measured as it is set.
var _ink: Rect2 = Rect2()


## What differs between workshops in the camp.
class Row:
	## The workshop's sheet, and its parts: the looks are [code]<looks>_1[/code] to
	## [code]_4[/code], the lit part covers the working one, four frames rise from it, and three
	## marks of use.
	var sheet: StringName
	var looks: String
	var lit: StringName
	var rises: Array[StringName]
	var marks: Array[StringName]
	## Sprite pixels each look's rising frames stand below where the sheet draws them, by look.
	var rise_drop: Array[int]
	## Where the rising frames' first frame stands on the canvas: a puff grows about it.
	var mouth: Vector2i
	## Sprite pixels across the room kept for the workshop, centred on its spot.
	var wide: int
	## The light it gives while a batch is made.
	var light: CampLight.Light
	## The keeper's sheet, the level it comes at, the sprite pixels right of the spot its feet
	## stand, and the words of its tip.
	var keeper_sheet: StringName
	var keeper_from: int
	var keeper_step: float
	var keeper_title: String
	var keeper_line: String
	## The workshop's spot of [CampSpots].
	var spot: StringName


## The row of workshop [param workshop_id]; null for one that does not stand in the camp.
static func row_of(workshop_id: StringName) -> Row:
	var row := Row.new()
	match workshop_id:
		KILN:
			row.sheet = &"res://assets/sprites/props/camp_kiln.png"
			row.looks = "kiln"
			row.lit = &"door_lit"
			row.rises = [&"smoke_0", &"smoke_1", &"smoke_2", &"smoke_3"]
			row.marks = [&"soot", &"lintel", &"trim"]
			# The smoke is drawn on look 4's chimney.
			row.rise_drop = [14, 6, 2, 0]
			row.mouth = Vector2i(20, 10)
			row.wide = 48
			row.light = CampLight.Light.new(KILN, Vector2(0, -5), CampLight.FIRE, 42.0, 0.32, true)
			row.keeper_sheet = &"res://assets/sprites/keepers/potter.png"
			row.keeper_from = 3
			row.keeper_step = 15.0
			row.keeper_title = "The potter"
			row.keeper_line = "Keeps the kiln: a batch takes %s"
		APOTHECARY:
			row.sheet = &"res://assets/sprites/props/camp_apothecary.png"
			row.looks = "apothecary"
			row.lit = &"glow"
			row.rises = [&"bubbles_0", &"bubbles_1", &"bubbles_2", &"bubbles_3"]
			row.marks = [&"stains", &"sign", &"gilt"]
			row.rise_drop = [0, 0, 0, 0]
			row.mouth = Vector2i(24, 30)
			row.wide = 56
			row.light = CampLight.Light.new(
				APOTHECARY, Vector2(0, -12), &"mossy_hollow_light", 36.0, 0.22, true
			)
			row.keeper_sheet = &"res://assets/sprites/keepers/herbalist.png"
			row.keeper_from = 3
			row.keeper_step = 8.0
			row.keeper_title = "The herbalist"
			row.keeper_line = "Keeps the apothecary: a batch takes %s"
		_:
			return null
	row.spot = workshop_id
	return row


## Workshop [param workshop_id], one [method row_of] has a row for. [param world] may be null: then
## every event counts as fresh.
func _init(workshop_id: StringName, world: World) -> void:
	super()
	_id = workshop_id
	_world = world
	_row = row_of(workshop_id)
	name = "Camp" + String(workshop_id).to_pascal_case()


func setup(simulation: Simulation, scene: CampScene) -> void:
	super(simulation, scene)
	var called: String = String(_id).to_pascal_case()
	_sheet = PixelSheet.load_sheet(String(_row.sheet))
	_holder = _holder_of(called)
	_swells = CampSwells.new([_holder] as Array[Node2D])
	body = sprite(_sheet, StringName(_row.looks + "_1"), "Body", _holder)
	scene.light.wear(body)
	for part: StringName in _row.marks:
		finish.append(sprite(_sheet, part, String(part).capitalize(), _holder))
	door = sprite(_sheet, _row.lit, "Door", _holder)
	for part: StringName in _row.rises:
		_rises.append(_sheet.part(part))
	smoke = sprite(_sheet, _row.rises[0], "Smoke", _holder)
	puff = sprite(_sheet, _row.rises[0], "Puff", _holder)
	puff.offset = -Vector2(_row.mouth)
	puff.visible = false
	box = _box(called + "Box", picked.emit)
	keeper_box = _box("KeeperBox", picked.emit)
	visible = false


## Whether a batch is being made in it.
func is_working() -> bool:
	return _level > 0 and _working


## The light it gives while a batch is made.
func light() -> CampLight.Light:
	return _row.light


## Half the room kept for [param workshop_id] in sprite pixels; 0 for one with no row.
static func half_of(workshop_id: StringName) -> float:
	var row: Row = row_of(workshop_id)
	return row.wide / 2.0 if row != null else 0.0


## Gives the keeper's box and the workshop's their tips, the keeper's first: it stands in front.
func add_tips(tips: UiTip) -> void:
	tips.attach(keeper_box, _keeper_line, _row.keeper_title)
	tips.attach(box, _state_line, _title)


func refresh() -> void:
	if _simulation == null:
		return
	var works: Works = _simulation.works
	_seen.begin()
	_seen.see(works.level(_id))
	_seen.see(works.held(_id) > 0)
	_seen.see(works.finish(_id))
	if _seen.changed():
		_show()


func advance(delta: float) -> void:
	advances += 1
	if _level == 0:
		return
	_time += delta
	if _working:
		var frame: int = floori(_time * RISE_RATE) % _rises.size()
		if frame != _rise_frame:
			_rise_frame = frame
			smoke.texture = _rises[frame]
	if keeper != null:
		if _working:
			_work_in -= delta
			if _work_in <= 0.0:
				_work_in += WORK_EVERY
				keeper.play_attack(WORK_WINDUP, false)
		keeper.advance(delta * CampScene.CALM)
	_swells.advance(delta)
	if _puff >= 0.0:
		_puff += delta
		_show_puff()


## Hears an event of this workshop's: a level bought heard fresh swells it in its new look, a
## batch done heard fresh puffs. The Camp calls it only while open.
func hear(event: SimEvent) -> void:
	if Content.workshop_ids().find(_id) != event.source_id:
		return
	if _world != null and not _world.may_animate(event):
		return
	refresh()
	if _level == 0:
		return
	if event.kind == SimEvent.Kind.WORKSHOP_BUILT:
		_swells.begin()
	elif event.kind == SimEvent.Kind.BATCH_FIRED:
		_puff = 0.0
		_show_puff()


func stop() -> void:
	_swells.stop()
	_puff = -1.0
	puff.visible = false


## Shows the level's look, the lit part and what rises while a batch is made, the marks and the
## keeper.
func _show() -> void:
	var works: Works = _simulation.works
	_level = works.level(_id)
	_working = works.held(_id) > 0
	visible = _level > 0
	if _level == 0:
		_free_keeper()
		return
	body.texture = _sheet.part(StringName("%s_%d" % [_row.looks, _level]))
	_ink = ink_of(_sheet, body.texture)
	measured += 1
	door.visible = _working
	smoke.visible = _working
	var drop := Vector2(0.0, _row.rise_drop[_level - 1])
	smoke.position = drop
	puff.position = Vector2(_row.mouth - _sheet.pivot) + drop
	var earned: int = works.finish(_id)
	for i: int in finish.size():
		finish[i].visible = i < earned
	if not _working:
		_work_in = 0.0
	if _level >= _row.keeper_from and keeper == null:
		_make_keeper()
	elif _level < _row.keeper_from:
		_free_keeper()
	if keeper != null and not _working:
		keeper.play_idle()
	place()


func _make_keeper() -> void:
	keeper = WindowFigure.create(String(_row.keeper_sheet))
	if keeper == null:
		return
	keeper.name = "Keeper"
	keeper.set_facing(-1)
	WindowFigure.scale_to(keeper, CampScene.SCALE)
	add_child(keeper)
	move_child(keeper, _holder.get_index() + 1)  # over its workshop, under both boxes
	keeper.play_idle()


func _free_keeper() -> void:
	if keeper != null:
		keeper.free()
		keeper = null


func place() -> void:
	var foot: Vector2 = _scene.place_of(_row.spot)
	_holder.position = foot
	if _level == 0:
		return
	_cover(box, foot, _ink)
	keeper_box.visible = keeper != null
	if keeper == null:
		return
	var feet: Vector2 = foot + Vector2(_row.keeper_step * CampScene.SCALE, 0.0)
	keeper.position = feet
	var room: Vector2 = KEEPER_BOX * CampScene.SCALE
	_cover(keeper_box, feet, Rect2(Vector2(-room.x / 2.0, -room.y), room))


func _show_puff() -> void:
	if _puff >= PUFF_SECONDS or _puff < 0.0:
		_puff = -1.0
		puff.visible = false
		return
	var share: float = _puff / PUFF_SECONDS
	puff.visible = true
	puff.scale = PUFF_FROM.lerp(PUFF_TO, share)
	puff.modulate.a = 1.0 - share


## The workshop's name and its level's, as "Kiln, Woodpile"; the first level is named for the
## workshop itself, and reads "Kiln" alone.
func _title() -> String:
	var def: WorkshopDef = Content.workshop(_id)
	if _simulation == null or def == null or _simulation.works.level(_id) == 0:
		return ""
	var level_name: String = def.level_names[_simulation.works.level(_id) - 1]
	if level_name == def.display_name:
		return def.display_name
	return "%s, %s" % [def.display_name, level_name]


## The workshop's state as the Works tab words it.
func _state_line() -> String:
	if _simulation == null:
		return ""
	var works: Works = _simulation.works
	var def: WorkshopDef = Content.workshop(_id)
	var wanted: bool = MaterialRules.has_use(_simulation.works, def.output)
	return WorkshopPanel.state_text(def, works.held(_id), works.ticks_left(_id), wanted)


func _keeper_line() -> String:
	var def: WorkshopDef = Content.workshop(_id)
	if _simulation == null or def == null:
		return ""
	var level: int = maxi(_simulation.works.level(_id), 1)
	return _row.keeper_line % WorkshopPanel.batch_time(def, level)
