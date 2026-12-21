class_name CampPets
extends Control
## The pets the colony has found and left at camp, lazing by the fire in [CampScene]: each pet
## found that is not going down with the party ([member Pets.fielded]), in the pets' order, at
## [constant SPOTS], as its own figure ([PetFigure]) at the scene's scale, facing the fire. The
## one going down is not there. [method refresh] makes the figures again only when which pets
## are at camp changed.
##
## It covers nothing itself (no size), so it takes no click; each figure's box does. Pointing at
## one tips the pet's name and [constant CampScene.AT_CAMP]; clicking it says [signal picked].
## Only [method advance] moves the figures, at [constant CampScene.CALM] of its pace, and the
## scene calls it only while the Camp is open: the figures take no time of their own.

## A pet at camp was clicked.
signal picked

## Where the pets at camp stand, in order.
const SPOTS: Array[StringName] = [&"pet_0", &"pet_1", &"pet_2"]
## Sprite pixels below the ground line a pet stands: in front of what stands by the right tent,
## clear of the heroes' boxes and over no name.
const FRONT: float = 6.0
## A pet's box for the mouse, in sprite pixels about its feet: about its ink.
const BOX: Rect2 = Rect2(-5, -10, 10, 11)

## The figures standing, in spot order.
var figures: Array[PetFigure] = []
## The box over each spot, shown while a figure stands there.
var boxes: Array[Control] = []
## How many times [method advance] was called, and how many times the figures were made.
var advances: int = 0
var made: int = 0

var _simulation: Simulation
var _scene: CampScene
var _seen := ShownValues.new()
var _pick: Callable = Callable()


func _init() -> void:
	name = "CampPets"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once, with [param scene] the scene it stands in.
func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	_pick = picked.emit
	for i: int in SPOTS.size():
		var box := Control.new()
		box.name = "PetBox%d" % i
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.visible = false
		box.gui_input.connect(_on_box_input.bind(i))
		boxes.append(box)
		add_child(box)
	scene.resized.connect(place)


## Gives each box its tip: the pet's name, and that it is at camp.
func add_tips(tips: UiTip) -> void:
	for i: int in boxes.size():
		tips.attach(boxes[i], CampScene.AT_CAMP, _name_at.bind(i))


## Stands the pets at camp as the simulation has them now; cheap when none came or went.
func refresh() -> void:
	if _simulation == null:
		return
	var pets: Pets = _simulation.pets
	_seen.begin()
	_seen.see(pets.fielded)
	for id: StringName in Content.pet_ids():
		_seen.see(pets.has(id))
	if not _seen.changed():
		return
	var found: Array[StringName] = pets.found()
	for figure: PetFigure in figures:
		figure.free()
	figures.clear()
	made += 1
	for id: StringName in found:
		if id == _simulation.pets.fielded or figures.size() >= SPOTS.size():
			continue
		var figure: PetFigure = PetFigure.create(id, figures.size())
		if figure == null:
			continue
		figure.name = "Pet_%s" % id
		figure.scale = Vector2.ONE * CampScene.SCALE
		# The world draws a Deepglow figure above its darkness; here it keeps the scene's order.
		figure.z_index = 0
		figure.z_as_relative = true
		figure.face(-1)
		add_child(figure)
		move_child(figure, figures.size())
		figures.append(figure)
	place()


## Moves the figures on by [param delta] seconds of the Camp.
func advance(delta: float) -> void:
	advances += 1
	var calm: float = delta * CampScene.CALM
	for figure: PetFigure in figures:
		figure.advance(calm, false)


## Stands each figure at its spot at the pan now, its box over it.
func place() -> void:
	if _scene == null:
		return
	for i: int in boxes.size():
		var shown: bool = i < figures.size()
		boxes[i].visible = shown
		if not shown:
			continue
		var feet: Vector2 = _scene.place_of(SPOTS[i]) + Vector2(0.0, FRONT * CampScene.SCALE)
		figures[i].position = feet
		boxes[i].position = feet + BOX.position * CampScene.SCALE
		boxes[i].size = BOX.size * CampScene.SCALE


func _name_at(i: int) -> String:
	if i >= figures.size():
		return ""
	return Content.pet(figures[i].pet_id).display_name


## A click on a pet's box picks it; the scene's [CampPan] hears it first, as a drag begun there
## pans.
func _on_box_input(event: InputEvent, i: int) -> void:
	if _scene.looking.hear(event, boxes[i], _pick):
		accept_event()
