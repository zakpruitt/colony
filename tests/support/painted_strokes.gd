class_name PaintedStrokes
extends RefCounted
## The strokes a piece paints through [UiBar]'s recording: [param item] is drawn again with the
## recording on, and each stroke comes back as [code][rect, colour][/code]. Every canvas drawn in
## those frames records too, so a test reads the strokes it knows by their place.


static func of(item: CanvasItem) -> Array[Array]:
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	UiBar.recording = true
	item.queue_redraw()
	await item.get_tree().process_frame
	await item.get_tree().process_frame
	UiBar.recording = false
	var strokes: Array[Array] = []
	for i: int in UiBar.painted.size():
		strokes.append([UiBar.painted[i], UiBar.painted_colours[i]])
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	return strokes
