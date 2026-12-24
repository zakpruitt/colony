class_name WordBand
extends RefCounted
## The band of the screen between the HUD's top and bottom, where words and numbers stay so that
## they cover no health bar, as the part of the world it shows.


## The band as [param camera] has it now, in world pixels, [constant AbilityEffects.BAND_MARGIN]
## in from its edges. [param steady] leaves a shake out. An empty box with no camera.
static func of(camera: WorldCamera, steady: bool = false) -> Rect2:
	if camera == null:
		return Rect2()
	var view: Vector2 = (
		camera.get_viewport_rect().size if camera.is_inside_tree() else WorldCamera.FALLBACK_VIEW
	)
	var margin: float = AbilityEffects.BAND_MARGIN
	var from := Vector2(margin, HudFrame.TOP_BAND + margin)
	var to := Vector2(view.x - margin, view.y - HudFrame.BOTTOM_BAND - margin)
	var middle: Vector2 = camera.position + (Vector2.ZERO if steady else camera.offset)
	return Rect2(middle + (from - view / 2.0) / camera.zoom, (to - from) / camera.zoom)


## The move that keeps [param box] inside [param band], in whole pixels: none for an empty band.
static func shift(box: Rect2, band: Rect2) -> Vector2:
	var by := Vector2.ZERO
	if not band.has_area():
		return by
	if box.position.x < band.position.x:
		by.x = band.position.x - box.position.x
	elif box.end.x > band.end.x:
		by.x = band.end.x - box.end.x
	if box.position.y < band.position.y:
		by.y = band.position.y - box.position.y
	elif box.end.y > band.end.y:
		by.y = band.end.y - box.end.y
	return by.round()
