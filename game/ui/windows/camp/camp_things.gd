class_name CampThings
extends CampPiece
## The things the colony's upgrades stand as in [CampScene]: one for each upgrade, each a part
## of [constant SHEET] at its spot of [CampSpots] ([code]thing_<upgrade id>[/code]), at the
## scene's scale. A thing shows while its upgrade's rank is 1 or more, in one of three looks
## ([method CampRank.look_of]); [method refresh] changes a thing only when a rank changed.
##
## The scene adds it before anything else it shows: every thing stands behind the tents, the fire
## and the figures, and the palisade ([constant BEHIND]) behind every other thing. Pointing at a
## thing tips its upgrade's name and rank; clicking it says [signal thing_picked]. Only a swell
## ([method swell]) moves one: a thing at rest is never redrawn.

## A thing was clicked.
signal thing_picked(upgrade_id: StringName)

## A name, not words a player reads: the help's check of window names reads every plain string.
const SHEET: StringName = &"res://assets/sprites/props/camp_things.png"
## A tent's door about the tent's spot, in sprite pixels: no thing stands over it.
const DOOR: Rect2i = Rect2i(-4, -14, 8, 14)
## The thing along the horizon, behind every other.
const BEHIND: StringName = &"colony_rampart"
## The words under a thing's tip.
const RANK_LINE: String = "Rank %d of %d"

## Each upgrade's thing, by id; hidden at rank 0.
var things: Dictionary[StringName, Sprite2D] = {}
## Over each thing shown, the box that answers the mouse.
var boxes: Dictionary[StringName, Control] = {}
## How many times [method advance] was called, and how many times a thing was given a texture.
var advances: int = 0
var textured: int = 0

var _sheet: PixelSheet
## Each thing's look shown (0 for none), its spot's name, and each part's ink about its spot.
var _looks: Dictionary[StringName, int] = {}
var _spots: Dictionary[StringName, StringName] = {}
var _inks: Dictionary[StringName, Rect2] = {}
## The things in their order, as [member _swells] has them.
var _order: Array[StringName] = []
var _swells: CampSwells
var _ranks_seen := ShownValues.new()
## The ink of each shown thing's look, kept as it is set: a pan places them every frame.
var _shown_ink: Dictionary[StringName, Rect2] = {}


func _init() -> void:
	super()
	name = "CampThings"


func setup(simulation: Simulation, scene: CampScene) -> void:
	super(simulation, scene)
	_sheet = PixelSheet.load_sheet(String(SHEET))
	var ids: Array[StringName] = [BEHIND]
	for id: StringName in Content.upgrade_ids():
		if id != BEHIND:
			ids.append(id)
	for id: StringName in ids:
		if not _drawn(id):
			push_error("CampThings: %s has no part %s_1 to _3" % [SHEET, id])
			continue
		_spots[id] = StringName("thing_%s" % id)
		_looks[id] = 0
		for look: int in [1, 2, 3]:
			var part: StringName = _part(id, look)
			_inks[part] = ink_of(_sheet, _sheet.part(part))
		var made: Sprite2D = sprite(_sheet, _part(id, 1), "Thing_%s" % id, self)
		made.scale = Vector2(CampScene.SCALE, CampScene.SCALE)
		made.visible = false
		scene.light.wear(made)
		things[id] = made
		_order.append(id)
	var swelling: Array[Node2D] = []
	for id: StringName in _order:
		swelling.append(things[id])
		boxes[id] = _box("Box_%s" % id, thing_picked.emit.bind(id))
		boxes[id].visible = false
	_swells = CampSwells.new(swelling)


## Gives each thing's box its tip: the upgrade's name and its rank. The palisade's is given
## last, as a tip answers the first box given that holds the point.
func add_tips(tips: UiTip) -> void:
	var ids: Array[StringName] = boxes.keys()
	ids.reverse()
	for id: StringName in ids:
		tips.attach(boxes[id], _rank_line.bind(id), Content.upgrade(id).display_name)


func refresh() -> void:
	if _simulation == null:
		return
	_ranks_seen.begin()
	for id: StringName in things:
		_ranks_seen.see(_simulation.upgrades.rank(id))
	if not _ranks_seen.changed():
		return
	for id: StringName in things:
		_show(id)


func advance(delta: float) -> void:
	advances += 1
	_swells.advance(delta)


func stop() -> void:
	_swells.stop()


## The swell a purchase starts. The thing shows its rank's look at once.
func swell(upgrade_id: StringName) -> void:
	if not things.has(upgrade_id):
		return
	_show(upgrade_id)
	_swells.begin(_order.find(upgrade_id))


## Where the thing of [param upgrade_id] covers in the scene, in its UI pixels, at rest: its
## look's opaque pixels; empty while it is hidden.
func rect_of(upgrade_id: StringName) -> Rect2:
	var look: int = _looks[upgrade_id] if _looks.has(upgrade_id) else 0
	if look == 0:
		return Rect2()
	var ink: Rect2 = _shown_ink[upgrade_id]
	return Rect2(things[upgrade_id].position + ink.position, ink.size)


## Shows the thing of [param id] in its rank's look; a texture is set only for a new look.
func _show(id: StringName) -> void:
	var def: UpgradeDef = Content.upgrade(id)
	var look: int = CampRank.look_of(_simulation.upgrades.rank(id), def.max_rank)
	if look == _looks[id]:
		return
	_looks[id] = look
	var thing: Sprite2D = things[id]
	thing.visible = look > 0
	boxes[id].visible = look > 0
	if look > 0:
		var part: StringName = _part(id, look)
		thing.texture = _sheet.part(part)
		textured += 1
		_shown_ink[id] = _inks[part]
	_place_one(id)


func place() -> void:
	for id: StringName in things:
		_place_one(id)


func _place_one(id: StringName) -> void:
	things[id].position = _scene.place_of(_spots[id])
	var rect: Rect2 = rect_of(id)
	boxes[id].position = rect.position
	boxes[id].size = rect.size


## True when the sheet has all three looks of [param id].
func _drawn(id: StringName) -> bool:
	for look: int in [1, 2, 3]:
		if not _sheet.has_part(_part(id, look)):
			return false
	return true


static func _part(id: StringName, look: int) -> StringName:
	return StringName("%s_%d" % [id, look])


func _rank_line(id: StringName) -> String:
	if _simulation == null:
		return ""
	return RANK_LINE % [_simulation.upgrades.rank(id), Content.upgrade(id).max_rank]
