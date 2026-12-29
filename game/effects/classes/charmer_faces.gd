class_name CharmerFaces
extends RefCounted
## Where the eyes of the enemies in a fight are, and their bodies without head, arms and what they
## hold, as each figure is drawn now: whatever hangs on one goes with it. A figure is looked over
## once: as the fight begins ([method learn]), or when it is first asked for.


## One figure: its sprite's instance, per part that has eyes the part and the box round them in its
## canvas, and the same of its body.
class Face:
	extends RefCounted
	var sprite_id: int = 0
	var parts: Array[Sprite2D] = []
	var boxes: Array[Rect2] = []
	var body: Sprite2D
	var body_box: Rect2


const BODY: StringName = &"body"
## The box of a face whose figure has no eyes drawn on it: how wide, and how far down from the top
## of the figure its middle is, as a share of its height.
const WIDE: float = 5.0
const DOWN: float = 0.3

var _drawer: DrawerFighters
var _faces: Dictionary[int, Face] = {}


func _init(drawer: DrawerFighters) -> void:
	_drawer = drawer


## Whether there is somebody for things to hang on: fighter [param id] stands, and is not in the
## snake, where its figure isn't drawn.
func is_there(id: int) -> bool:
	return _drawer.standing(id) and not is_inside(id)


## Whether fighter [param id] is in the snake.
func is_inside(id: int) -> bool:
	var sprite: CharacterSprite = _drawer.world().character(id)
	return sprite != null and sprite.loans.is_away()


## The box round the eyes of fighter [param id], in the world's pixels; an empty one when it is not
## shown.
func eyes_of(id: int) -> Rect2:
	var face: Face = _face_of(id)
	if face == null:
		return Rect2()
	for i: int in face.parts.size():
		if face.parts[i].visible:
			return _seen(id, face.parts[i], face.boxes[i])
	var middle: Vector2 = _drawer.head_of(id)
	middle.y += roundf(_drawer.height_of(id) * DOWN)
	return Rect2(middle - Vector2(WIDE / 2.0, 1.0), Vector2(WIDE, 2.0))


## The box round the body of fighter [param id], in the world's pixels; an empty one when it is not
## shown.
func body_of(id: int) -> Rect2:
	var face: Face = _face_of(id)
	if face == null or face.body == null:
		return Rect2()
	return _seen(id, face.body, face.body_box)


## Looks over the enemies of the fight that begins, and forgets those of the one before it. How
## large each is all over is read from its sheet here too: one that is thrown turns about that
## ([CharmerThrown]).
func learn() -> void:
	_faces.clear()
	var battle: Battle = _drawer.world().simulation.expedition.battle
	if battle == null:
		return
	for enemy: Combatant in battle.monsters:
		if _face_of(enemy.id) != null:
			SpriteBounds.box_of(_drawer.world().character(enemy.id))


func _face_of(id: int) -> Face:
	var sprite: CharacterSprite = _drawer.world().character(id)
	if sprite == null:
		return null
	var face: Face = _faces.get(id, null)
	if face == null or face.sprite_id != sprite.get_instance_id():
		face = _found_on(sprite)
		_faces[id] = face
	return face


## Where [param box] of [param part]'s canvas is drawn now, of the figure of fighter [param id].
func _seen(id: int, part: Sprite2D, box: Rect2) -> Rect2:
	var sprite: CharacterSprite = _drawer.world().character(id)
	box.position += part.offset
	var there: Rect2 = part.global_transform * box
	there.position += sprite.position - sprite.global_position
	return there


func _found_on(sprite: CharacterSprite) -> Face:
	var face := Face.new()
	face.sprite_id = sprite.get_instance_id()
	var sheet: PixelSheet = sprite.look.drawn_sheet
	if sheet == null:
		return face
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		if part.name == BODY:
			face.body = part
			face.body_box = Rect2(SpriteBounds.opaque(part.texture as AtlasTexture))
		var box := Rect2()
		for eye: Vector2i in sheet.eyes(part.name):
			var pixel := Rect2(Vector2(eye), Vector2.ONE)
			box = pixel if not box.has_area() else box.merge(pixel)
		if box.has_area():
			face.parts.append(part)
			face.boxes.append(box)
	return face
