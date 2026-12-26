class_name CampTrophies
extends CampPiece
## The trophies at the camp's edge in [CampScene]: for each area, in [method Content.area_ids]
## order, at [code]trophy_0[/code] to [code]trophy_3[/code] of [CampSpots], a post with something
## of its guardian on it, the part of [constant SHEET] named for the area, standing once the
## area's guardian has been beaten ([method AreaTravel.is_beaten]). With none beaten nothing
## stands there.
##
## Each trophy's box answers the mouse: its tip names the guardian beaten and, under it, the area.
## [method refresh] changes what stands only when a guardian was beaten; one beaten while the Camp
## is open swells ([CampSwells]), one beaten while it was closed simply stands. Only a swell moves
## one: a trophy at rest is never touched.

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

var _areas: Array[StringName] = []
## Whether each area's trophy stands.
var _standing: Array[bool] = []
var _swells: CampSwells
## Each trophy's ink about its spot, measured once.
var _ink: Array[Rect2] = []
var _seen := ShownValues.new()
## True until the first refresh after the Camp opens: what was beaten meanwhile stands still.
var _fresh_open: bool = true


func _init() -> void:
	super()
	name = "CampTrophies"


func setup(simulation: Simulation, scene: CampScene) -> void:
	super(simulation, scene)
	var sheet: PixelSheet = PixelSheet.load_sheet(String(SHEET))
	for id: StringName in Content.area_ids():
		if not sheet.has_part(id) or not CampSpots.SPOTS.has(_spot(_areas.size())):
			push_error("CampTrophies: no part or spot for %s" % id)
			continue
		_areas.append(id)
		_standing.append(false)
		var holder: Node2D = _holder_of("Trophy_%s" % id)
		holder.visible = false
		holders.append(holder)
		var trophy: Sprite2D = sprite(sheet, id, "Body", holder)
		scene.light.wear(trophy)
		_ink.append(ink_of(sheet, trophy.texture))
		boxes.append(_box("TrophyBox_%s" % id))
		boxes[-1].visible = false
	_swells = CampSwells.new(holders)


func add_tips(tips: UiTip) -> void:
	for i: int in boxes.size():
		var area: AreaDef = Content.area(_areas[i])
		var guardian: MonsterDef = Content.monster(area.guardian)
		tips.attach(boxes[i], area.display_name, BEATEN % guardian.display_name)


## What was beaten while the Camp was closed stands at once.
func opened() -> void:
	_fresh_open = true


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
			_swells.begin(i)
		_standing[i] = beaten
		holders[i].visible = beaten
		boxes[i].visible = beaten
	place()


func advance(delta: float) -> void:
	advances += 1
	_swells.advance(delta)


func stop() -> void:
	_swells.stop()


func place() -> void:
	for i: int in holders.size():
		holders[i].position = _scene.place_of(_spot(i))
		_cover(boxes[i], holders[i].position, _ink[i])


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
