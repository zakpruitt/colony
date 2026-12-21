class_name CampThings
extends Control
## The things the colony's upgrades stand as in [CampScene]: one for each upgrade, each a part
## of [constant SHEET] at its spot of [CampSpots] ([code]thing_<upgrade id>[/code]), at the
## scene's scale. A thing shows while its upgrade's rank is 1 or more, in one of three looks
## ([method look_of]); [method refresh] changes a thing only when a rank changed.
##
## It holds the things and their boxes for the mouse; it covers nothing itself (no size), so it
## takes no click. The scene adds it before anything else it shows: every thing stands behind
## the tents, the fire and the figures, and the palisade ([constant BEHIND]) behind every other
## thing. Pointing at a thing tips its upgrade's name and rank; clicking it says
## [signal thing_picked]. Only [method advance] moves anything, and only a swell
## ([method swell]): a thing at rest is never redrawn.

## A thing was clicked.
signal thing_picked(upgrade_id: StringName)

## A name, not words a player reads: the help's check of window names reads every plain string.
const SHEET: StringName = &"res://assets/sprites/props/camp_things.png"
## How long a swell lasts, and how large it grows at its height.
const SWELL_SECONDS: float = 0.3
const SWELL: float = 1.2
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

var _simulation: Simulation
var _scene: CampScene
var _sheet: PixelSheet
## Each thing's look shown (0 for none), its spot's name, and each part's opaque pixels in its
## canvas.
var _looks: Dictionary[StringName, int] = {}
var _spots: Dictionary[StringName, StringName] = {}
var _inked: Dictionary[StringName, Rect2i] = {}
## The things in their order, and for each the seconds of its swell gone, or less than 0 while
## it is not swelling: made once, so a swell allocates nothing a frame.
var _order: Array[StringName] = []
var _swells: PackedFloat32Array = PackedFloat32Array()
## How many things are swelling.
var _swelling: int = 0
var _ranks_seen := ShownValues.new()
## Each shown thing's opaque pixels about its spot, in UI pixels, kept as its look is set, and
## what a click on each does: made once, as a pan places and a box hears every frame.
var _ink_of: Dictionary[StringName, Rect2] = {}
var _picks: Dictionary[StringName, Callable] = {}


func _init() -> void:
	name = "CampThings"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once, with [param scene] the scene it stands in, before the scene adds anything else.
func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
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
			var whole: Image = _sheet.part(part).get_image()
			_inked[part] = whole.get_used_rect()
		var made := Sprite2D.new()
		made.name = "Thing_%s" % id
		made.centered = false
		made.offset = -Vector2(_sheet.pivot)
		made.scale = Vector2(CampScene.SCALE, CampScene.SCALE)
		made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		made.visible = false
		things[id] = made
		_order.append(id)
		add_child(made)
	_swells.resize(_order.size())
	_swells.fill(-1.0)
	for id: StringName in _order:
		var box := Control.new()
		box.name = "Box_%s" % id
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.visible = false
		box.gui_input.connect(_on_box_input.bind(id))
		_picks[id] = thing_picked.emit.bind(id)
		boxes[id] = box
		add_child(box)
	scene.resized.connect(place)


## Gives each thing's box its tip: the upgrade's name and its rank. The palisade's is given
## last, as a tip answers the first box given that holds the point.
func add_tips(tips: UiTip) -> void:
	var ids: Array[StringName] = boxes.keys()
	ids.reverse()
	for id: StringName in ids:
		tips.attach(boxes[id], _rank_line.bind(id), Content.upgrade(id).display_name)


## Shows each thing as its upgrade's rank is now; cheap when no rank changed.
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


## Runs the swells on by [param delta] seconds. The scene calls it only while the Camp is open.
func advance(delta: float) -> void:
	advances += 1
	if _swelling == 0:
		return
	for i: int in _order.size():
		if _swells[i] < 0.0:
			continue
		var gone: float = _swells[i] + delta
		var grown: float = 1.0
		if gone >= SWELL_SECONDS:
			gone = -1.0
			_swelling -= 1
		else:
			grown += (SWELL - 1.0) * sin(PI * gone / SWELL_SECONDS)
		_swells[i] = gone
		things[_order[i]].scale = Vector2.ONE * CampScene.SCALE * grown


## Ends every swell at once, each thing at rest: the Camp calls it as it closes, so a swell cut
## off then does not play its rest at the next opening.
func stop_swells() -> void:
	if _swelling == 0:
		return
	_swelling = 0
	for i: int in _order.size():
		if _swells[i] >= 0.0:
			_swells[i] = -1.0
			things[_order[i]].scale = Vector2.ONE * CampScene.SCALE


## 0 for rank 0, else 1 to 3.
static func look_of(rank: int, max_rank: int) -> int:
	if rank <= 0:
		return 0
	if rank >= max_rank:
		return 3
	if rank * 2 >= max_rank:
		return 2
	return 1


## The swell a purchase starts. The thing shows its rank's look at once.
func swell(upgrade_id: StringName) -> void:
	if not things.has(upgrade_id):
		return
	_show(upgrade_id)
	var i: int = _order.find(upgrade_id)
	if _swells[i] < 0.0:
		_swelling += 1
	_swells[i] = 0.0


## Where the thing of [param upgrade_id] covers in the scene, in its UI pixels, at rest: its
## look's opaque pixels; empty while it is hidden.
func rect_of(upgrade_id: StringName) -> Rect2:
	var look: int = _looks[upgrade_id] if _looks.has(upgrade_id) else 0
	if look == 0 or _scene == null:
		return Rect2()
	var inked: Rect2 = _ink_of[upgrade_id]
	return Rect2(things[upgrade_id].position + inked.position, inked.size)


## Shows the thing of [param id] in its rank's look; a texture is set only for a new look.
func _show(id: StringName) -> void:
	var def: UpgradeDef = Content.upgrade(id)
	var look: int = look_of(_simulation.upgrades.rank(id), def.max_rank)
	if look == _looks[id]:
		return
	_looks[id] = look
	var sprite: Sprite2D = things[id]
	sprite.visible = look > 0
	boxes[id].visible = look > 0
	if look > 0:
		var part: StringName = _part(id, look)
		sprite.texture = _sheet.part(part)
		textured += 1
		var inked: Rect2i = _inked[part]
		_ink_of[id] = Rect2(
			Vector2(inked.position - _sheet.pivot) * CampScene.SCALE,
			Vector2(inked.size) * CampScene.SCALE
		)
	_place_one(id)


## Stands every thing at its spot, each box over it.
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


## A click on a thing's box picks it; the scene's [CampPan] hears it first, as a drag begun
## there pans.
func _on_box_input(event: InputEvent, id: StringName) -> void:
	if _scene.looking.hear(event, boxes[id], _picks[id]):
		accept_event()
