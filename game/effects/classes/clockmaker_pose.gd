class_name ClockmakerPose
extends RefCounted
## How a fighter's figure stood in one moment: each part of it that showed, by its picture, where it
## was from the fighter's feet and the offset it is drawn at. Taken again and again, its lists only
## grow.

var pictures: Array[Texture2D] = []
var places: Array[Transform2D] = []
var offsets := PackedVector2Array()
## How many parts it has: the first so many of each list.
var count: int = 0


## Stands as the figure made of [param parts] stands now, its feet at [param feet] in the world.
func take(parts: Array[Sprite2D], feet: Vector2) -> void:
	count = 0
	for part: Sprite2D in parts:
		if part.texture == null or not part.visible:
			continue
		var place: Transform2D = part.global_transform
		place.origin -= feet
		_put(part.texture, place, part.offset)


## Stands as [param other] does.
func like(other: ClockmakerPose) -> void:
	count = 0
	for i: int in other.count:
		_put(other.pictures[i], other.places[i], other.offsets[i])


func _put(picture: Texture2D, place: Transform2D, offset: Vector2) -> void:
	if count == pictures.size():
		pictures.append(null)
		places.append(Transform2D.IDENTITY)
		offsets.append(Vector2.ZERO)
	pictures[count] = picture
	places[count] = place
	offsets[count] = offset
	count += 1
