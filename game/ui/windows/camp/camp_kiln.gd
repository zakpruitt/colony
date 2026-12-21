class_name CampKiln
extends Control
## The kiln in [CampScene], at its spot of [CampSpots] ([code]kiln[/code]), and from its third
## level its keeper, the potter. Nothing stands while the kiln is not built; built, it shows its
## level's look ([code]kiln_1[/code] to [code]kiln_4[/code] of [constant SHEET]), each drawn on
## one canvas whose pivot is the spot, so the fire door is at one place in all four.
##
## While a batch fires the lit door ([member door]) covers the dark one and smoke rises from the
## chimney ([member smoke], [constant SMOKE_RATE] frames a second); idle, neither shows. The
## finish use earns ([method Works.finish]) shows as soot, a lintel and gold trim, each kept once
## earned. The potter ([member potter], on the heroes' rig) stands by the door facing it, and
## while a batch fires plays his attack at it every [constant WORK_EVERY] seconds.
##
## It covers nothing itself (no size), so it takes no click; its boxes do, and their tips word
## the kiln's state. [method refresh] changes what shows only when the level, the firing or the
## finish changed. Only [method advance] moves anything, and the scene calls it only while the
## Camp is open: the smoke, the potter at [constant CampScene.CALM], a swell when a level is
## bought ([method hear]) and a puff when a batch is fired.

## The kiln or the potter was clicked.
signal picked

const SHEET: StringName = &"res://assets/sprites/props/camp_kiln.png"
const POTTER_SHEET: StringName = &"res://assets/sprites/keepers/potter.png"
## Seconds between the potter's strokes at the door while a batch fires.
const WORK_EVERY: float = 2.5
## The workshop this is.
const KILN: StringName = &"kiln"
## The level from which the potter keeps the kiln.
const POTTER_FROM: int = 3
## Sprite pixels right of the spot the potter's feet stand, and his stroke's wind-up in seconds.
const POTTER_STEP: float = 15.0
const WORK_WINDUP: float = 0.35
## The smoke's frames a second, and sprite pixels it stands below look 4's chimney, by look.
const SMOKE_RATE: float = 4.0
const SMOKE_DROP: Array[int] = [14, 6, 2, 0]
const SMOKES: Array[StringName] = [&"smoke_0", &"smoke_1", &"smoke_2", &"smoke_3"]
const FINISH: Array[StringName] = [&"soot", &"lintel", &"trim"]
## The mouth of look 4's chimney on the sheet's canvas, where the smoke's first frame stands: a
## puff grows about it, moved down by [constant SMOKE_DROP] as the smoke is.
const MOUTH: Vector2i = Vector2i(20, 10)
## A puff: how long it lasts, and its size against the smoke's as it begins and as it ends,
## across and up. Look 4's chimney leaves 15 sprite pixels under the scene's least height, and
## the smoke's first frame is 9 tall: a puff grows no taller than 1.6 times it.
const PUFF_SECONDS: float = 0.8
const PUFF_FROM: Vector2 = Vector2(1.3, 1.2)
const PUFF_TO: Vector2 = Vector2(1.9, 1.6)
## The potter's box for the mouse, in sprite pixels.
const POTTER_BOX: Vector2 = Vector2(14, 28)
## The words of the potter's tip.
const POTTER_TITLE: String = "The potter"
const POTTER_LINE: String = "Keeps the kiln: a batch takes %s"

## The look of the kiln's level, the lit door over it, and the smoke.
var body: Sprite2D
var door: Sprite2D
var smoke: Sprite2D
## Soot, the lintel and the trim, in that order.
var finish: Array[Sprite2D] = []
## Null below level 3.
var potter: CharacterSprite
## The boxes that answer the mouse: the kiln's and the potter's.
var box: Control
var potter_box: Control
## The larger burst of smoke a fired batch puffs; hidden at rest.
var puff: Sprite2D
## How many times [method advance] was called, and the look's opaque pixels measured.
var advances: int = 0
var measured: int = 0

var _simulation: Simulation
var _world: World
var _scene: CampScene
var _sheet: PixelSheet
## Holds the kiln's sprites at its spot, at the scene's scale: a swell scales it about its foot.
var _holder: Node2D
var _smokes: Array[Texture2D] = []
var _smoke_frame: int = 0
var _time: float = 0.0
## The look shown (0: none) and whether a batch fires.
var _level: int = 0
var _firing: bool = false
## Seconds until the potter's next stroke while a batch fires.
var _work_in: float = 0.0
## Seconds of the swell and of the puff gone, or less than 0 while none plays.
var _swell: float = -1.0
var _puff: float = -1.0
var _seen := ShownValues.new()
## The look's opaque pixels on the sheet's canvas, measured as it is set, and what a click does.
var _inked: Rect2i = Rect2i()
var _pick: Callable = Callable()


func _init() -> void:
	name = "CampKiln"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once, with [param scene] the scene it stands in. [param world] may be null: then every
## event counts as fresh.
func setup(simulation: Simulation, world: World, scene: CampScene) -> void:
	_simulation = simulation
	_world = world
	_scene = scene
	_sheet = PixelSheet.load_sheet(String(SHEET))
	_pick = picked.emit
	_holder = Node2D.new()
	_holder.name = "Kiln"
	_holder.scale = Vector2.ONE * CampScene.SCALE
	add_child(_holder)
	body = _sprite(&"kiln_1", "Body")
	for part: StringName in FINISH:
		finish.append(_sprite(part, String(part).capitalize()))
	door = _sprite(&"door_lit", "Door")
	for part: StringName in SMOKES:
		_smokes.append(_sheet.part(part))
	smoke = _sprite(SMOKES[0], "Smoke")
	puff = _sprite(SMOKES[0], "Puff")
	puff.offset = -Vector2(MOUTH)
	puff.visible = false
	box = _box("KilnBox")
	potter_box = _box("PotterBox")
	visible = false
	scene.resized.connect(place)


## Gives the potter's box and the kiln's their tips, the potter's first: he stands in front.
func add_tips(tips: UiTip) -> void:
	tips.attach(potter_box, _potter_line, POTTER_TITLE)
	tips.attach(box, _state_line, _title)


## Shows the kiln as the simulation has it now; cheap when nothing it shows changed.
func refresh() -> void:
	if _simulation == null:
		return
	var works: Works = _simulation.works
	_seen.begin()
	_seen.see(works.level(KILN))
	_seen.see(works.held(KILN) > 0)
	_seen.see(works.finish(KILN))
	if _seen.changed():
		_show()


## Runs the smoke, the potter, a swell and a puff on by [param delta] seconds. The scene calls it
## only while the Camp is open.
func advance(delta: float) -> void:
	advances += 1
	if _level == 0:
		return
	_time += delta
	if _firing:
		var frame: int = floori(_time * SMOKE_RATE) % _smokes.size()
		if frame != _smoke_frame:
			_smoke_frame = frame
			smoke.texture = _smokes[frame]
	if potter != null:
		if _firing:
			_work_in -= delta
			if _work_in <= 0.0:
				_work_in += WORK_EVERY
				potter.play_attack(WORK_WINDUP, false)
		potter.advance(delta * CampScene.CALM)
	if _swell >= 0.0:
		_swell += delta
		var grown: float = 1.0
		if _swell >= CampThings.SWELL_SECONDS:
			_swell = -1.0
		else:
			grown += (CampThings.SWELL - 1.0) * sin(PI * _swell / CampThings.SWELL_SECONDS)
		_holder.scale = Vector2.ONE * CampScene.SCALE * grown
	if _puff >= 0.0:
		_puff += delta
		_show_puff()


## Hears an event of the kiln's: a level bought heard fresh swells it in its new look, a batch
## fired heard fresh puffs. The Camp calls it only while open.
func hear(event: SimEvent) -> void:
	if Content.workshop_ids().find(KILN) != event.source_id:
		return
	if _world != null and not _world.may_animate(event):
		return
	refresh()
	if _level == 0:
		return
	if event.kind == SimEvent.Kind.WORKSHOP_BUILT:
		_swell = 0.0
	elif event.kind == SimEvent.Kind.BATCH_FIRED:
		_puff = 0.0
		_show_puff()


## Ends a swell and a puff at once: what is cut off as the Camp closes does not play its rest
## when it opens again.
func stop() -> void:
	_swell = -1.0
	_puff = -1.0
	if _holder != null:
		_holder.scale = Vector2.ONE * CampScene.SCALE
		puff.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		stop()


## Shows the level's look, the door and smoke for a batch firing, the finish and the potter.
func _show() -> void:
	var works: Works = _simulation.works
	_level = works.level(KILN)
	_firing = works.held(KILN) > 0
	visible = _level > 0
	if _level == 0:
		_free_potter()
		return
	body.texture = _sheet.part(StringName("kiln_%d" % _level))
	_inked = body.texture.get_image().get_used_rect()
	measured += 1
	door.visible = _firing
	smoke.visible = _firing
	var drop := Vector2(0.0, SMOKE_DROP[_level - 1])
	smoke.position = drop
	puff.position = Vector2(MOUTH - _sheet.pivot) + drop
	var earned: int = works.finish(KILN)
	for i: int in finish.size():
		finish[i].visible = i < earned
	if not _firing:
		_work_in = 0.0
	if _level >= POTTER_FROM and potter == null:
		_make_potter()
	elif _level < POTTER_FROM:
		_free_potter()
	if potter != null and not _firing:
		potter.play_idle()
	place()


func _make_potter() -> void:
	potter = CharacterSprite.create(String(POTTER_SHEET))
	if potter == null:
		return
	potter.name = "Potter"
	potter.scale = Vector2(CampScene.SCALE, CampScene.SCALE)
	potter.set_facing(-1)
	# The scene's order, not the world's: he stands over the kiln, under the tents and the fire.
	potter.z_index = 0
	potter.z_as_relative = true
	HeroMaterial.scale_to(potter, CampScene.SCALE)
	# Only advance moves him, so a closed Camp costs nothing.
	potter.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(potter)
	move_child(potter, _holder.get_index() + 1)
	potter.play_idle()


func _free_potter() -> void:
	if potter != null:
		potter.free()
		potter = null


## Stands the kiln and the potter at the spot, each box over what it answers for.
func place() -> void:
	if _scene == null:
		return
	var foot: Vector2 = _scene.place_of(KILN)
	_holder.position = foot
	if _level == 0:
		return
	box.position = foot + Vector2(_inked.position - _sheet.pivot) * CampScene.SCALE
	box.size = Vector2(_inked.size) * CampScene.SCALE
	potter_box.visible = potter != null
	if potter == null:
		return
	var feet: Vector2 = foot + Vector2(POTTER_STEP * CampScene.SCALE, 0.0)
	potter.position = feet
	potter_box.position = feet - Vector2(POTTER_BOX.x / 2.0, POTTER_BOX.y) * CampScene.SCALE
	potter_box.size = POTTER_BOX * CampScene.SCALE


func _show_puff() -> void:
	if _puff >= PUFF_SECONDS or _puff < 0.0:
		_puff = -1.0
		puff.visible = false
		return
	var share: float = _puff / PUFF_SECONDS
	puff.visible = true
	puff.scale = PUFF_FROM.lerp(PUFF_TO, share)
	puff.modulate.a = 1.0 - share


## A sprite of the sheet's [param part], its pivot at the kiln's spot, in the holder.
func _sprite(part: StringName, node_name: String) -> Sprite2D:
	var made := Sprite2D.new()
	made.name = node_name
	made.texture = _sheet.part(part)
	made.centered = false
	made.offset = -Vector2(_sheet.pivot)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder.add_child(made)
	return made


func _box(node_name: String) -> Control:
	var made := Control.new()
	made.name = node_name
	made.mouse_filter = Control.MOUSE_FILTER_STOP
	made.gui_input.connect(_on_box_input.bind(made))
	add_child(made)
	return made


## A click on [param from], either box, picks the kiln; the scene's [CampPan] hears it first,
## as a drag begun there pans.
func _on_box_input(event: InputEvent, from: Control) -> void:
	if _scene.looking.hear(event, from, _pick):
		accept_event()


## The kiln's name and its level's, as "Kiln, Woodpile"; the first level is named for the kiln
## itself, and reads "Kiln" alone.
func _title() -> String:
	var def: WorkshopDef = Content.workshop(KILN)
	if _simulation == null or def == null or _simulation.works.level(KILN) == 0:
		return ""
	var level_name: String = def.level_names[_simulation.works.level(KILN) - 1]
	if level_name == def.display_name:
		return def.display_name
	return "%s, %s" % [def.display_name, level_name]


## The kiln's state as the Works tab words it.
func _state_line() -> String:
	if _simulation == null:
		return ""
	var works: Works = _simulation.works
	return WorkshopPanel.state_text(
		Content.workshop(KILN), works.held(KILN), works.ticks_left(KILN)
	)


func _potter_line() -> String:
	var def: WorkshopDef = Content.workshop(KILN)
	if _simulation == null or def == null:
		return ""
	var level: int = maxi(_simulation.works.level(KILN), 1)
	return POTTER_LINE % WorkshopPanel.batch_time(def, level)
