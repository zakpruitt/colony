class_name EnforcerHead
extends RefCounted
## Where the head of a monster is, for what the Enforcer's moves put on it and pull over it: a club
## or a blade that it holds up is far over that, and a hound's is before its feet. Read off its
## sheet once ([method learn]). Static functions only.

## What a head's part is called on a sheet; each of two has more to its name.
const PART: String = "head"

## By sheet: the box round all its heads, and the foremost of them.
static var _all: Dictionary[String, Rect2i] = {}
static var _foremost: Dictionary[String, Rect2i] = {}


## Reads the sheet of [param sprite], a monster's, unless that is known.
static func learn(sprite: CharacterSprite) -> void:
	var path: String = sprite.look.sheet_path
	if _all.has(path):
		return
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	var all := Rect2i()
	var foremost := Rect2i()
	for part: String in sheet.part_names if sheet != null else PackedStringArray():
		if not part.begins_with(PART) or MonsterFrames.is_twin(part):
			continue
		var box: Rect2i = SpriteBounds.opaque(sheet.part(StringName(part)))
		box.position -= sheet.pivot
		all = all.merge(box) if all.has_area() else box
		if not foremost.has_area() or box.end.x > foremost.end.x:
			foremost = box
	if not all.has_area():
		all = SpriteBounds.box_of(sprite)
		all = Rect2i(0, all.position.y, 1, all.size.y)
		foremost = all
	_all[path] = all
	_foremost[path] = foremost


## The box round the head of [param sprite], or both of them, in pixels from its feet, as its sheet
## has it: looking right. One with no head of its own has a pixel's width over its feet, as high as
## all of it.
static func box_of(sprite: CharacterSprite) -> Rect2i:
	learn(sprite)
	return _all[sprite.look.sheet_path]


## The top of the head of [param sprite], the foremost of two, as it stands there in the world: the
## middle of its upper row.
static func top_of(sprite: CharacterSprite) -> Vector2:
	learn(sprite)
	var box: Rect2i = _foremost[sprite.look.sheet_path]
	var ahead: int = box.position.x + (box.size.x - 1) / 2
	return Vector2(
		sprite.position.x + ahead * sprite.seat.facing,
		SpriteBounds.top_of(sprite, box, sprite.position.y)
	)


## The box of [param sprite] in the world ([method SpriteBounds.body_rect]), no higher than its
## head.
static func body_of(sprite: CharacterSprite) -> Rect2:
	var body: Rect2 = SpriteBounds.body_rect(sprite)
	var top: float = SpriteBounds.top_of(sprite, box_of(sprite), sprite.position.y)
	return body.grow_side(SIDE_TOP, body.position.y - top)
