class_name CampTrophies
extends Control
## The trophies at the camp's edge in [CampScene]: for each area, in [method Content.area_ids]
## order, at [code]trophy_0[/code] to [code]trophy_3[/code] of [CampSpots], a post with something
## of its guardian on it, the part of [constant SHEET] named for the area, standing once the
## area's guardian has been beaten ([method AreaTravel.is_beaten]). With none beaten nothing
## stands there.
##
## It covers nothing itself (no size), so it takes no click; each trophy's box answers the
## mouse, and its tip names the guardian beaten and, under it, the area. [method refresh] changes
## what stands only when a guardian was beaten; one beaten while the Camp is open swells as an
## upgrade's thing does ([CampThings]), one beaten while it was closed simply stands. Only
## [method advance] moves anything, and only a swell: a trophy at rest is never touched.

## A name, not words a player reads: the help's check of window names reads every plain string.
const SHEET: StringName = &"res://assets/sprites/props/camp_trophies.png"
## The title of a trophy's tip, with its guardian's name.
const BEATEN: String = "The %s, beaten"

## Each area's trophy, in area order: a holder at its spot, scaled to the scene, that a swell
## scales about its foot; hidden while its guardian stands.
var holders: Array[Node2D] = []
## The box over each trophy shown.
var boxes: Array[Control] = []
## How many times [method advance] was called.
var advances: int = 0

var _simulation: Simulation
var _scene: CampScene
var _areas: Array[StringName] = []
## Whether each area's trophy stands, and the seconds of its swell gone (less than 0 for none).
var _standing: Array[bool] = []
var _swells: PackedFloat32Array = PackedFloat32Array()
var _swelling: int = 0
## Each part's opaque pixels about the pivot, in UI pixels, measured once.
var _ink: Array[Rect2] = []
var _seen := ShownValues.new()
## True until the first refresh after the Camp opens: what was beaten meanwhile stands still.
var _fresh_open: bool = true


func _init() -> void:
	name = "CampTrophies"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once, with [param scene] the scene it stands in.
func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	var sheet: PixelSheet = PixelSheet.load_sheet(String(SHEET))
	for id: StringName in Content.area_ids():
		if not sheet.has_part(id) or not CampSpots.SPOTS.has(_spot(_areas.size())):
			push_error("CampTrophies: no part or spot for %s" % id)
			continue
		var index: int = _areas.size()
		_areas.append(id)
		_standing.append(false)
		var holder := Node2D.new()
		holder.name = "Trophy_%s" % id
		holder.scale = Vector2.ONE * CampScene.SCALE
		holder.visible = false
		var made := Sprite2D.new()
		made.name = "Body"
		made.texture = sheet.part(id)
		made.centered = false
		made.offset = -Vector2(sheet.pivot)
		made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		scene.light.wear(made)
		holder.add_child(made)
		add_child(holder)
		holders.append(holder)
		var used: Rect2i = made.texture.get_image().get_used_rect()
		_ink.append(
			Rect2(
				Vector2(used.position - sheet.pivot) * CampScene.SCALE,
				Vector2(used.size) * CampScene.SCALE
			)
		)
		var box := Control.new()
		box.name = "TrophyBox_%s" % id
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.visible = false
		box.gui_input.connect(_on_box_input.bind(index))
		boxes.append(box)
		add_child(box)
	_swells.resize(_areas.size())
	_swells.fill(-1.0)
	scene.resized.connect(place)


## Gives each trophy's box its tip: the guardian beaten, and its area under it.
func add_tips(tips: UiTip) -> void:
	for i: int in boxes.size():
		var area: AreaDef = Content.area(_areas[i])
		var guardian: MonsterDef = Content.monster(area.guardian)
		tips.attach(boxes[i], area.display_name, BEATEN % guardian.display_name)


## The Camp opens: what was beaten while it was closed stands at once, and any swell ends.
func opened() -> void:
	_fresh_open = true
	stop()


## Stands a trophy for each guardian beaten; cheap when none was beaten since.
func refresh() -> void:
	if _simulation == null:
		return
	var travel: AreaTravel = _simulation.expedition.travel
	_seen.begin()
	for id: StringName in _areas:
		_seen.see(travel.is_beaten(id))
	var changed: bool = _seen.changed()
	var swell: bool = not _fresh_open
	_fresh_open = false
	if not changed:
		return
	for i: int in _areas.size():
		var beaten: bool = travel.is_beaten(_areas[i])
		if beaten and not _standing[i] and swell:
			if _swells[i] < 0.0:
				_swelling += 1
			_swells[i] = 0.0
		_standing[i] = beaten
		holders[i].visible = beaten
		boxes[i].visible = beaten
	place()


## Runs the swells on by [param delta] seconds.
func advance(delta: float) -> void:
	advances += 1
	if _swelling == 0:
		return
	for i: int in _swells.size():
		if _swells[i] < 0.0:
			continue
		var gone: float = _swells[i] + delta
		var grown: float = 1.0
		if gone >= CampThings.SWELL_SECONDS:
			gone = -1.0
			_swelling -= 1
		else:
			grown += (CampThings.SWELL - 1.0) * sin(PI * gone / CampThings.SWELL_SECONDS)
		_swells[i] = gone
		holders[i].scale = Vector2.ONE * CampScene.SCALE * grown


## Ends every swell at once, each trophy at rest.
func stop() -> void:
	_swelling = 0
	for i: int in _swells.size():
		_swells[i] = -1.0
		holders[i].scale = Vector2.ONE * CampScene.SCALE


## Stands each trophy at its spot at the pan now, its box over its ink.
func place() -> void:
	if _scene == null:
		return
	for i: int in holders.size():
		var foot: Vector2 = _scene.place_of(_spot(i))
		holders[i].position = foot
		boxes[i].position = foot + _ink[i].position
		boxes[i].size = _ink[i].size


## The areas whose trophies stand, in area order.
func standing() -> Array[StringName]:
	var ids: Array[StringName] = []
	for i: int in _areas.size():
		if _standing[i]:
			ids.append(_areas[i])
	return ids


## How much larger than at rest the trophy of the area at [param index] is: 1 at rest.
func swell_of(index: int) -> float:
	return holders[index].scale.x / CampScene.SCALE


static func _spot(index: int) -> StringName:
	return StringName("trophy_%d" % index)


## The scene's [CampPan] hears a press on a box first, so a drag begun on a trophy pans.
func _on_box_input(event: InputEvent, index: int) -> void:
	if _scene.looking.hear(event, boxes[index], Callable()):
		accept_event()
