class_name ShepherdDrawer
extends ClassDrawer
## The looks of the Shepherd's abilities: wool, a bottle of milk, and sheep. Each ability's look is
## a [ShepherdLook] of its own, which this hands the ability's events and acts to; here is what the
## four share: the canvas behind the figures ([ShepherdBehind]), the faces that look out of the wool
## ([ShepherdFace]), and what of the fight the looks hear of.

## What of the fight each look hears, whoever's it is: a blow, one that a shield took, and a heal.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.HIT, SimEvent.Kind.MISSED, SimEvent.Kind.HEALED]
## How many can be in thick wool at once: a second one only where the ability is used again before
## the last wool is gone.
const FACES: int = 2

var _behind := ShepherdBehind.new()
var _faces: Array[ShepherdFace] = []


func _init() -> void:
	ShepherdPictures.make_ready()
	ShepherdWool.make_ready()
	_book_asks_middles = true
	add_look(ShepherdFleece.ID, ShepherdFleece.new(self))
	add_look(ShepherdWarmMilk.ID, ShepherdWarmMilk.new(self))
	add_look(ShepherdCountingSheep.ID, ShepherdCountingSheep.new(self))
	add_look(ShepherdWholeFlock.ID, ShepherdWholeFlock.new(self))


func class_id() -> StringName:
	return &"shepherd"


func setup(stage: World) -> void:
	super(stage)
	_behind.stand_behind(self)
	add_child(_behind)
	for i: int in FACES:
		_faces.append(ShepherdFace.new())
		_faces[i].stand_over(self)


## Shows the head of fighter [param id] over what is drawn here in this frame, or only the pixels of
## its sheet in [param part].
func show_face(id: int, part: Rect2 = Rect2()) -> void:
	for face: ShepherdFace in _faces:
		if not face._asked or face.of == id:
			face.show_of(id, part)
			return


func advance(delta: float, catching_up: bool) -> void:
	super(delta, catching_up)
	for face: ShepherdFace in _faces:
		face.end_frame()


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind in HEARD and not _acts.is_empty() and _world.may_animate(event):
		for look: AbilityLook in _looks.values():
			(look as ShepherdLook).heard(event)


func _draw() -> void:
	super()
	_behind.queue_redraw()
