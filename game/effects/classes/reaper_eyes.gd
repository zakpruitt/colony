class_name ReaperEyes
extends RefCounted
## Where the eyes of those the Reaper fights are on their figures, for the looks that paint in them:
## as each one's sheet names them, pixels side by side being one eye. It is worked out once for a
## sheet, as a fight with one of its kind begins ([method learn]), and asked for in every frame.


## The eyes on one sheet: the part of the figure each is on, and its pixels there.
class Face:
	extends RefCounted
	var parts: Array[NodePath] = []
	var boxes: Array[Rect2i] = []


## What is known, by the sheet's path.
var _faces: Dictionary[String, Face] = {}


## The eyes of [param sprite]; none for a sheet that names none.
func of(sprite: CharacterSprite) -> Face:
	var path: String = sprite.look.sheet_path
	return _faces[path] if _faces.has(path) else learn(sprite)


## Works out where the eyes of [param sprite]'s sheet are, unless that is known.
func learn(sprite: CharacterSprite) -> Face:
	var path: String = sprite.look.sheet_path
	if _faces.has(path):
		return _faces[path]
	var face := Face.new()
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	for part: String in sheet.part_names:
		var pixels: Array[Vector2i] = sheet.eyes(StringName(part))
		if pixels.is_empty() or part.contains("_f"):
			continue
		pixels.sort()
		var last: int = pixels[0].x - 2
		for pixel: Vector2i in pixels:
			if pixel.x - last > 1:
				face.parts.append(NodePath("Mirror/Rig/" + part))
				face.boxes.append(Rect2i(pixel, Vector2i.ONE))
			face.boxes[-1] = face.boxes[-1].merge(Rect2i(pixel, Vector2i.ONE))
			last = pixel.x
	_faces[path] = face
	return face
