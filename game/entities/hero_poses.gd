class_name HeroPoses
extends RefCounted
## The poses a hero's figure can be drawn in (docs/style-bible.md, "Poses"). A class may have a
## second sheet beside its figure's ([method HeroLooks.poses_for]), on the same canvas: its part
## [code]<pose>_<part>[/code] stands in for the figure's own [code]<part>[/code], turning about a
## pivot of its own, while that pose is held ([method CharacterSprite.hold_pose]).
##
## A pose is a whole sheet here ([PosedSheet]): the figure's parts in the figure's order, with the
## pose's in place of those it names. So whatever dyes, rims, blinks or measures the sheet a hero is
## drawn from does so for a pose, and its outline is lit round the figure as it then is. Each is
## composed once for each sheet a class is drawn from, its hulls read with it, as the first hero
## drawn from that sheet is made.

## What parts a figure's sheet's path from the pose, in the path a pose's texture is known by: what
## keeps a sheet's copies, hulls or boxes by its path tells the poses apart by it.
const MARK: String = "?"

## How many poses have been composed in this process.
static var made: int = 0
## Per path of a figure's sheet, its poses by name.
static var _kept: Dictionary[String, Dictionary] = {}


## The poses of a hero of class [param class_id] drawn from [param figure] (its own sheet, or a
## skin's), by name: &"" is the figure itself, all there is for a class with no sheet of them.
static func of(class_id: StringName, figure: PixelSheet) -> Dictionary[StringName, PixelSheet]:
	var path: String = path_of(figure)
	if _kept.has(path):
		return _kept[path]
	var found: Dictionary[StringName, PixelSheet] = {&"": figure}
	var second: StringName = HeroLooks.poses_for(class_id)
	var drawn: PixelSheet = PixelSheet.load_sheet(second) if not second.is_empty() else null
	if drawn != null:
		for part_name: String in drawn.part_names:
			var pose := StringName(part_name.trim_suffix("_" + _stood_in_for(part_name, figure)))
			if found.has(pose):
				continue
			var named: String = path + MARK + pose
			found[pose] = PosedSheet.new(figure, drawn, pose, named)
			SheetHulls.of(found[pose], named)
			made += 1
	_kept[path] = found
	return found


## True when [param drawn], the sheet a figure is drawn from now, is a pose with a [param part] of
## its own: what lives on the figure's own part has no place on that one.
static func drawn_anew(drawn: PixelSheet, part: StringName) -> bool:
	var posed: PosedSheet = drawn as PosedSheet
	return posed != null and posed.anew.has(part)


## The path [param sheet]'s texture is known by: a baked sheet's own, or a pose's.
static func path_of(sheet: PixelSheet) -> String:
	return sheet.part(StringName(sheet.part_names[0])).atlas.resource_path


## The part of [param figure] that [param part_name], of its sheet of poses, stands in for.
static func _stood_in_for(part_name: String, figure: PixelSheet) -> String:
	for own: String in figure.part_names:
		if part_name.ends_with("_" + own):
			return own
	return ""


## A figure's sheet in one of its poses.
class PosedSheet:
	extends PixelSheet

	## The figure's parts that the pose has in place of the figure's own.
	var anew: Array[StringName] = []

	func _init(figure: PixelSheet, poses: PixelSheet, pose: StringName, named: String) -> void:
		_path = named
		category = figure.category
		size = figure.size
		pivot = figure.pivot
		part_names = figure.part_names
		palette = figure.palette
		var strip: Image = Image.create_empty(
			size.x * part_names.size(), size.y, false, Image.FORMAT_RGBA8
		)
		for index: int in part_names.size():
			var key := StringName(part_names[index])
			var there := StringName("%s_%s" % [pose, key])
			var source: PixelSheet = poses if poses.has_part(there) else figure
			var drawn: StringName = there if source == poses else key
			if source == poses:
				anew.append(key)
			var cut: AtlasTexture = source.part(drawn)
			var image: Image = SpriteBounds.image_of(cut.atlas).get_region(Rect2i(cut.region))
			image.convert(Image.FORMAT_RGBA8)
			strip.blit_rect(image, Rect2i(Vector2i.ZERO, size), Vector2i(index * size.x, 0))
			_part_pivots[key] = source.part_pivot(drawn)
			_eyes[key] = source.eyes(drawn)
		_texture = ImageTexture.create_from_image(strip)
		_texture.set_path_cache(named)
		for index: int in part_names.size():
			var region := AtlasTexture.new()
			region.atlas = _texture
			region.region = Rect2(index * size.x, 0, size.x, size.y)
			_parts[StringName(part_names[index])] = region
