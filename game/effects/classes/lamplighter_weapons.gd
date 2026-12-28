class_name LamplighterWeapons
extends RefCounted
## Where light lies on what a hero holds: the lit pixels of its sheet's weapon, or of its arm where
## the weapon has next to none (a shell, a flute), from the top down. Read from a sheet once
## ([method learn]), so whoever is lit, in any skin and any pose, is lit on what it holds then.

const WEAPON: StringName = &"weapon"
const ARM: StringName = &"arm"
## Fewer lit pixels than these are next to none.
const FEWEST: int = 4
## The brightest channel of a lit pixel is this at least: a sheet's black and its grey are under it.
const LIT: float = 0.3
## How many flames stand on it, and how far from each other at least, in pixels.
const FLAMES: int = 4
const FLAMES_APART: float = 4.5
## From a pixel's corner to its middle, which is what a pose turns.
const CENTRE: Vector2 = Vector2(0.5, 0.5)

## What has been read, by the sheet.
static var _known: Dictionary[PixelSheet, LamplighterWeapons] = {}

## The part it is on, in a figure; its lit pixels on the part's canvas; and where on them flames
## stand, the first the highest.
var part: NodePath
var lit := PackedVector2Array()
var flames := PackedVector2Array()


## Reads what the hero of [param sprite] holds in each of its poses, but what is known already.
static func learn(sprite: CharacterSprite) -> void:
	if sprite == null or sprite.look.drawn_sheet == null:
		return
	of(sprite.look.drawn_sheet)
	if sprite.look.pose.is_empty():
		var poses: Dictionary[StringName, PixelSheet] = HeroPoses.of(
			sprite.look.hero_class, sprite.look.drawn_sheet
		)
		for pose: StringName in poses:
			of(poses[pose])


## What is held in [param sheet], read now if it is not known.
static func of(sheet: PixelSheet) -> LamplighterWeapons:
	if _known.has(sheet):
		return _known[sheet]
	var read := LamplighterWeapons.new()
	for key: StringName in [WEAPON, ARM]:
		if sheet.has_part(key) and read.lit.size() < FEWEST:
			read.part = NodePath("Mirror/Rig/%s" % key)
			read.lit = _lit_on(sheet.part(key))
	for spot: Vector2 in read.lit:
		var apart: bool = read.flames.size() < FLAMES
		for other: Vector2 in read.flames:
			apart = apart and spot.distance_to(other) >= FLAMES_APART
		if apart:
			read.flames.append(spot)
	_known[sheet] = read
	return read


## The lit pixels of [param cut], row by row from the top.
static func _lit_on(cut: AtlasTexture) -> PackedVector2Array:
	var found := PackedVector2Array()
	var image: Image = SpriteBounds.image_of(cut.atlas)
	if image == null:
		return found
	var region := Rect2i(cut.region)
	for y: int in region.size.y:
		for x: int in region.size.x:
			var pixel: Color = image.get_pixelv(region.position + Vector2i(x, y))
			if pixel.a >= 0.5 and maxf(pixel.r, maxf(pixel.g, pixel.b)) >= LIT:
				found.append(Vector2(x, y))
	return found


## What takes a pixel of it to the world as [param sprite] holds it now; add [constant CENTRE] to
## the pixel and take the floor of where it comes out.
func to_world(sprite: CharacterSprite) -> Transform2D:
	var held := sprite.get_node(part) as Sprite2D
	var here: Transform2D = held.global_transform.translated(
		sprite.position - sprite.global_position
	)
	return here.translated_local(held.offset)
