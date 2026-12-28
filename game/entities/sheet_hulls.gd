class_name SheetHulls
extends RefCounted
## The hulls of a Deepglow sheet's parts, read once a sheet ([method of]), and for one sprite the
## floor under them: how far a pose would sink its lowest pixel below it ([method tip_lift]).

## How far above the floor at rest, in pixels, a part that never turns on its own (a head, a hat)
## may stand and still be brought below it by the body's lean: higher, it is never the lowest.
const REACH: float = 12.0

## Per sheet path, per part: the corners of its opaque pixels' convex hull, in the part's canvas.
static var _read: Dictionary[String, Dictionary] = {}

## How many poses had their hulls turned to find the lowest pixel; one standing still has none.
var reads: int = 0

var _parts: Dictionary[StringName, Sprite2D] = {}
## Per part that can be the lowest, the corners of its opaque pixels' hull: whichever goes lowest
## in a pose is one of them.
var _hull: Dictionary = {}
## How far below the pivot the lowest pixel's bottom edge is at rest: the floor.
var _rest_low: float = 0.0
## Per part, how far its lowest pixel stands above the floor at rest.
var _slack: Dictionary[StringName, float] = {}


## Per part of [param sheet], the corners of its opaque pixels' convex hull, in the part's canvas;
## read once a sheet.
static func of(sheet: PixelSheet, sheet_path: String) -> Dictionary:
	if _read.has(sheet_path):
		return _read[sheet_path]
	var found: Dictionary = {}
	for part_name: String in sheet.part_names:
		var part: AtlasTexture = sheet.part(StringName(part_name))
		var image: Image = SpriteBounds.image_of(part.atlas)
		if image == null:
			continue
		var region := Rect2i(part.region)
		var points: Array[Vector2] = []
		for y: int in region.size.y:
			for x: int in region.size.x:
				if image.get_pixel(region.position.x + x, region.position.y + y).a >= 0.5:
					points.append_array(
						[Vector2(x, y), Vector2(x + 1, y), Vector2(x, y + 1), Vector2(x + 1, y + 1)]
					)
		if not points.is_empty():
			found[StringName(part_name)] = Geometry2D.convex_hull(PackedVector2Array(points))
	_read[sheet_path] = found
	return found


## Reads the floor and each part's slack above it from [param hulls] (of [param sheet]) with
## [param parts] at rest, as the sheet places them whatever pose they have now (a skin is put on
## mid-swing), and keeps the hulls of the parts that can be the lowest: those that turn, and those
## near the floor. A part of the sheet that [param parts] does not hold is left out.
func find_floor(
	parts: Dictionary[StringName, Sprite2D], hulls: Dictionary, sheet: PixelSheet
) -> void:
	_parts = parts
	_slack.clear()
	var lows: Dictionary[StringName, float] = {}
	_rest_low = -INF
	for key: StringName in hulls:
		if not parts.has(key):
			continue  # played beside the figure, not posed with it
		# At rest a part's canvas lies on the sheet's, its pivot pixel under the sprite's feet.
		var low: float = -INF
		var corners: PackedVector2Array = hulls[key]
		for corner: Vector2 in corners:
			low = maxf(low, corner.y - sheet.pivot.y)
		lows[key] = low
		_rest_low = maxf(_rest_low, low)
	var kept: Dictionary = {}
	for key: StringName in lows:
		var corners: PackedVector2Array = hulls[key]
		_slack[key] = _rest_low - lows[key]
		if key in [&"arm", &"weapon"] or _slack[key] <= REACH:
			kept[key] = corners
	_hull = kept


## How far the figure's lowest pixel would sink below the floor in the pose its parts now have
## under a rig turned [param rig_turn] and stretched [param rig_scale] about the pivot (a foot it
## leans toward, a staff swung down), its parts turned [param part_turn] and nudged
## [param part_nudge]: the body rises by it, so it tips on its edge instead of through the floor.
## 0 with no floor found: every other sheet leans about its pivot.
func tip_lift(
	rig_turn: float,
	rig_scale: Vector2,
	part_turn: Dictionary[StringName, float],
	part_nudge: Dictionary[StringName, Vector2]
) -> float:
	if _slack.is_empty():
		return 0.0
	if rig_turn == 0.0 and rig_scale.y <= 1.0 and not _any_turned(part_turn):
		# Nothing turns: a part sinks only by as far as it is nudged down past its slack.
		var sink: float = 0.0
		for key: StringName in part_nudge:
			if _slack.has(key):
				sink = maxf(sink, part_nudge[key].y - _slack[key])
		return sink
	reads += 1
	return maxf(_lowest(Transform2D(rig_turn, rig_scale, 0.0, Vector2.ZERO)) - _rest_low, 0.0)


## True when part [param key] stands on the floor at rest, as a staff does: a pixel down would sink
## it. False with no floor found.
func stands(key: StringName) -> bool:
	var above: float = _slack.get(key, INF)
	return above < 1.0


## True when a part of [param part_turn] is turned; a loop, not a list of its values: it is asked
## every pose of every hero.
static func _any_turned(part_turn: Dictionary[StringName, float]) -> bool:
	for key: StringName in part_turn:
		if part_turn[key] != 0.0:
			return true
	return false


## The lowest point of the parts as they are now posed, under [param rig] about the pivot.
func _lowest(rig: Transform2D) -> float:
	var low: float = -INF
	for key: StringName in _hull:
		var part: Sprite2D = _parts[key]
		var drawn: Transform2D = rig * part.transform
		var corners: PackedVector2Array = _hull[key]
		for corner: Vector2 in corners:
			low = maxf(low, (drawn * (part.offset + corner)).y)
	return low
