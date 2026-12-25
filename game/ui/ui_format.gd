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


## [param seconds] of real time in minutes and hours, each with its unit: "50 min", "1 h 24 min",
## "2 h". What is left of a wait ([param is_countdown]) rounds up to the minute, so its last one
## reads "1 min"; a length rounds down, and one shorter than a minute is "under a minute".
static func duration(seconds: float, is_countdown: bool) -> String:
	var minutes: int = minutes_up(seconds) if is_countdown else floori(seconds / 60.0)
	if minutes < 1:
		return "under a minute"
	if minutes < 60:
		return "%d min" % minutes
	if minutes % 60 == 0:
		return "%d h" % (minutes / 60)
	return "%d h %d min" % [minutes / 60, minutes % 60]


## The time of play [param seconds] in, as a line is stamped with it: "m:ss", or "h:mm:ss" from an
## hour on, rounded down.
static func stamp(seconds: float) -> String:
	var whole: int = floori(seconds)
	if whole >= 3600:
		return "%d:%02d:%02d" % [whole / 3600, (whole / 60) % 60, whole % 60]
	return "%d:%02d" % [whole / 60, whole % 60]


## The minutes a countdown of [param seconds] reads ([method duration]): 1 or more.
static func minutes_up(seconds: float) -> int:
	return maxi(ceili(seconds / 60.0), 1)


## [param text] with its first letter in lower case, to go inside a sentence ("Opens locks" is
## "opens locks"); a first word written in capitals ("XP on the bench") stays as it is.
static func lower_first(text: String) -> String:
	var word: String = text.get_slice(" ", 0)
	if word.length() > 1 and word == word.to_upper():
		return text
	return text.left(1).to_lower() + text.substr(1)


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
