class_name LamplighterSpots
extends RefCounted
## Places on one part of a figure, as pixels of the part's canvas, read from its sheet. What is
## drawn at them lies on the figure in any pose, wherever it stands and whichever way it faces
## ([method to_world], [method spot]).

## From a pixel's corner to its middle, which is what a pose turns.
const CENTRE: Vector2 = Vector2(0.5, 0.5)

## The part they are on, in a figure.
var part: NodePath


## What takes the part's canvas to the world as [param sprite] holds the part now.
func to_world(sprite: CharacterSprite) -> Transform2D:
	var held := sprite.get_node(part) as Sprite2D
	var here: Transform2D = held.global_transform.translated(
		sprite.position - sprite.global_position
	)
	return here.translated_local(held.offset)


## The pixel of the world that [param pixel] of the part comes to ([param placed]:
## [method to_world]).
static func spot(placed: Transform2D, pixel: Vector2) -> Vector2:
	return (placed * (pixel + CENTRE)).floor()


## The opaque pixels of [param cut] whose brightest channel is [param least] at least, row by row
## from the top.
static func pixels_of(cut: AtlasTexture, least: float = 0.0) -> PackedVector2Array:
	var found := PackedVector2Array()
	var image: Image = SpriteBounds.image_of(cut.atlas)
	if image == null:
		return found
	var region := Rect2i(cut.region)
	for y: int in region.size.y:
		for x: int in region.size.x:
			var pixel: Color = image.get_pixelv(region.position + Vector2i(x, y))
			if pixel.a >= 0.5 and maxf(pixel.r, maxf(pixel.g, pixel.b)) >= least:
				found.append(Vector2(x, y))
	return found
