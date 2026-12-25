class_name UiFormat
extends RefCounted
## How the UI writes a number, a time or a sentence's piece, and where a control is on the screen:
## the one place each is worked out, for every piece of the frame, every window and the effects.


## [param value] with a comma between each group of three digits: 1234567 is "1,234,567".
static func group_thousands(value: int) -> String:
	var digits: String = str(absi(value))
	var grouped: String = ""
	while digits.length() > 3:
		grouped = "," + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + grouped


## [param value] short enough for the top bar: as [method group_thousands] below
## [param shortened_from], then rounded to three figures with k or M ("12.3k", "123k", "9.9M",
## "123M"; "1.5k" shortened from 1,000): down, so a count never shows more than it is, or with
## [param rounded_up] up, so a count of what is missing never shows less ("12.4k" for 12,345).
static func short_count(
	value: int, rounded_up: bool = false, shortened_from: int = 10_000
) -> String:
	if absi(value) < shortened_from:
		return group_thousands(value)
	var minus: String = "-" if value < 0 else ""
	var whole_value: int = absi(value)
	var unit: int = 1000 if whole_value < 1_000_000 else 1_000_000
	var tenths: int = _in_units(whole_value * 10, unit, rounded_up)
	if unit == 1000 and tenths >= 10_000:
		unit = 1_000_000
		tenths = _in_units(whole_value * 10, unit, rounded_up)
	var suffix: String = "k" if unit == 1000 else "M"
	if tenths >= 1000:
		var whole: int = _in_units(whole_value, unit, rounded_up)
		return "%s%s%s" % [minus, group_thousands(whole), suffix]
	return "%s%d.%d%s" % [minus, tenths / 10, tenths % 10, suffix]


## [param value] in [param unit]s, rounded down, or up with [param rounded_up].
static func _in_units(value: int, unit: int, rounded_up: bool) -> int:
	return (value + unit - 1) / unit if rounded_up else value / unit


## [param seconds] as a countdown, "m:ss", rounded up to the whole second.
static func clock(seconds: float) -> String:
	var whole: int = ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


## [param seconds] of real time as hours and minutes, "h:mm", the minutes rounded down: "1:12"
## for an hour and twelve minutes, "0:05" for five minutes, and "under a minute" below one.
static func hours_minutes(seconds: float) -> String:
	var minutes: int = floori(seconds / 60.0)
	if minutes < 1:
		return "under a minute"
	return "%d:%02d" % [minutes / 60, minutes % 60]


## [param seconds] of real time left as hours and minutes, "h:mm", rounded up to the minute, so a
## wait still running never reads as nothing: "0:49" for 48 minutes and a second, "0:01" at the
## last.
static func countdown(seconds: float) -> String:
	var minutes: int = minutes_up(seconds)
	return "%d:%02d" % [minutes / 60, minutes % 60]


## The minute a [method countdown] of [param seconds] reads: 1 or more.
static func minutes_up(seconds: float) -> int:
	return maxi(ceili(seconds / 60.0), 1)


## [param text] with its first letter in lower case, to go inside a sentence ("Opens locks" is
## "opens locks").
static func lower_first(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1) if not text.is_empty() else ""


## [param text] with its first letter a capital, to begin a sentence.
static func capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## [param name] after the article it takes, by the sound it starts with as a vowel's letter
## shows it: [code]a Ghoul[/code], [code]an Ogre[/code], [code]an Imp Cinder[/code].
static func with_article(name: String) -> String:
	var vowel: bool = not name.is_empty() and "aeiou".contains(name.left(1).to_lower())
	return ("an %s" if vowel else "a %s") % name


## Where [param control] is, as a rectangle in the window's own coordinates (world pixels from its
## top left corner, where input events are), wherever it is drawn: through its canvas layer's
## transform, never a camera's (a [Hud] built alone in a test sits on no layer, beside a world's
## camera). A point of the world's view may start further in: [method UiRoot.ui_to_view].
static func on_screen(control: Control) -> Rect2:
	var xform: Transform2D = _screen_transform(control)
	return Rect2(xform.origin, control.size * xform.get_scale())


## From [param item]'s own pixels to the screen's: its canvas layer's transform, if any, times its
## global transform.
static func _screen_transform(item: CanvasItem) -> Transform2D:
	var layer: CanvasLayer = item.get_canvas_layer_node()
	var xform: Transform2D = item.get_global_transform()
	return layer.get_final_transform() * xform if layer != null else xform
