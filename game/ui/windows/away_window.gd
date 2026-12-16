class_name AwayWindow
extends UiWindow
## The report after time away: a window that opens by itself in the middle of the room, in front of
## every other. It tells [AwayStory]'s story: how long the party was away as its headline in bold
## [code]bone[/code]; what happened as a short list, each label [code]soft[/code] (a pet found
## [code]gold[/code]) and its value [code]bone[/code], right-aligned; then what was gained as one
## line of an icon and a count for the gold and each resource gathered, the counts rolling up from
## zero over [constant ROLL_SECONDS] as the window opens (at once when windows do not ease), over a
## button that closes it and offers, as the gains are being taken. [kbd]Esc[/kbd] closes it as it
## closes any front window; it also goes by itself after [constant SHOW_SECONDS], but never while
## the mouse is on it. It is not one of the windows kept in the settings and has no button on the
## bar.

## The window's id.
const ID: StringName = &"away"
## Seconds the report stays up if nobody closes it, counted only while the mouse is off it.
const SHOW_SECONDS: float = 12.0
## Seconds the gains take to count up from zero as the report opens.
const ROLL_SECONDS: float = 0.6
## The closing button's text.
const CLOSE_TEXT: String = "Back to the game"
## UI pixels between the label column and the value column, between an icon and its count, and
## between two gains.
const COLUMN_GAP: int = 24
const ICON_GAP: int = 3
const GAIN_GAP: int = 10
## A gain's icon on the sharp layer: its pixel art at twice its size, as the purse shows it.
const ICON: Vector2 = Vector2(16, 16)
## What the gold is called in [method text].
const GOLD_NAME: String = "Gold"

## The list's labels and values, a pair per row.
var labels: Array[Label] = []
var values: Array[Label] = []
## Closes the report.
var close_button_bottom: UiButton
## How long the party was away.
var headline: Label
## Each thing gained's icon and count, in [method AwayStory.gains]' order.
var gain_icons: Array[TextureRect] = []
var gain_labels: Array[Label] = []

var _left: float = SHOW_SECONDS
## Where the mouse is, in the viewport's coordinates (where input events are).
var _mouse: Vector2 = UiTip.NOWHERE
## Each gain's id and full count, and the count on show.
var _gain_ids: Array[StringName] = []
var _gains: Array[int] = []
var _shown: Array[int] = []
## Seconds the gains have been counting up; at [constant ROLL_SECONDS] or more they rest.
var _rolled: float = ROLL_SECONDS


## A report telling of [param report]; [param party] names the heroes.
func _init(report: AwayReport, party: Party) -> void:
	var body := VBoxContainer.new()
	body.name = "Report"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", 6)
	var rows: Array[AwayStory.Row] = AwayStory.rows(report, party)
	headline = UiText.label(rows[0].text(), UiColours.BONE, true)
	headline.name = "Headline"
	body.add_child(headline)
	var grid := GridContainer.new()
	grid.name = "Rows"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override(&"h_separation", COLUMN_GAP)
	grid.add_theme_constant_override(&"v_separation", 1)
	body.add_child(grid)
	for i: int in range(1, rows.size()):
		var tone: StringName = UiColours.SOFT if rows[i].tone.is_empty() else rows[i].tone
		var label: Label = UiText.label(rows[i].label, tone)
		grid.add_child(label)
		labels.append(label)
		var value: Label = UiText.label(rows[i].value, UiColours.BONE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(value)
		values.append(value)
	body.add_child(_gain_line(report))
	close_button_bottom = UiButton.new(CLOSE_TEXT)
	close_button_bottom.name = "Done"
	close_button_bottom.offers = true
	close_button_bottom.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(close_button_bottom)
	super(ID, AwayStory.TITLE, body)
	name = "AwayWindow"
	on_bar = false
	close_button_bottom.pressed.connect(close)
	open_changed.connect(_on_open_changed)
	visibility_changed.connect(_on_visibility_changed)


func _process(delta: float) -> void:
	advance(delta)


func _input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_mouse = motion.position


## Opens the report as any window opens; its gains count up from zero while it eases in, or show
## in full at once when it does not.
func open() -> void:
	var opening: bool = not is_open()
	super()
	if not opening:
		return
	if _eases_now():
		_rolled = 0.0
		_show_gains(0.0)
	else:
		_rest_gains()


## Counts the gains up, and counts down the time left while the mouse is off the report; closes
## it when it runs out. Tests call it.
func advance(delta: float) -> void:
	if not is_open() or is_queued_for_deletion():
		return
	if _rolled < ROLL_SECONDS:
		_rolled = minf(_rolled + delta, ROLL_SECONDS)
		_show_gains(_rolled / ROLL_SECONDS)
	if is_under(_mouse):
		return
	_left -= delta
	if _left <= 0.0:
		close()


## True when [param at], a point in the viewport's coordinates, is on the report.
func is_under(at: Vector2) -> bool:
	if not is_inside_tree():
		return false
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * at
	return Rect2(Vector2.ZERO, size).has_point(local)


## Every line the report shows, one per row: the title, the headline, each row's label and value,
## the gains (each named, then its count in full) and the closing button.
func text() -> String:
	var lines: PackedStringArray = [AwayStory.TITLE, headline.text]
	for i: int in labels.size():
		var value: String = values[i].text
		lines.append(labels[i].text if value.is_empty() else "%s %s" % [labels[i].text, value])
	var gained: PackedStringArray = []
	for i: int in _gains.size():
		var named: String = GOLD_NAME if i == 0 else ResourceIcon.title(_gain_ids[i])
		gained.append("%s %s" % [named, _counted(_gains[i])])
	lines.append("  ".join(gained))
	lines.append(CLOSE_TEXT)
	return "\n".join(lines)


## Puts the report in the middle of a room of [param room] UI pixels.
func centre_in(room: Vector2) -> void:
	fit_size()
	position = ((room - size) / 2.0).floor()


## Closes every report among [param windows]' windows (a window opened by the player closes it),
## unless the windows are opening those left open last session, which open under it.
static func close_in(windows: UiWindows) -> void:
	if windows == null or windows.is_opening_waiting():
		return
	for child: Node in windows.get_children():
		if child is AwayWindow:
			(child as AwayWindow).close()


## The line of gains: for each, its icon and its count, which [method _show_gains] words.
func _gain_line(report: AwayReport) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = "Gains"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 0)
	var coin: Texture2D = null
	var sheet: PixelSheet = PixelSheet.load_sheet(HudFrame.ICONS_PATH)
	if sheet != null and sheet.has_part(&"coin"):
		coin = sheet.part(&"coin")
	for gain: AwayStory.Gain in AwayStory.gains(report):
		if not _gains.is_empty():
			line.add_child(_spacer(GAIN_GAP))
		var picture := TextureRect.new()
		picture.name = "Icon_%s" % gain.id
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.texture = coin if gain.id == AwayStory.GOLD else ResourceIcon.texture(gain.id)
		picture.custom_minimum_size = ICON
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(picture)
		gain_icons.append(picture)
		line.add_child(_spacer(ICON_GAP))
		var count: Label = UiText.label(_counted(gain.count), UiColours.GOLD)
		count.name = "Count_%s" % gain.id
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# As wide as the count in full, so the line does not grow as it counts up.
		count.custom_minimum_size.x = UiText.width(count.text)
		line.add_child(count)
		gain_labels.append(count)
		_gain_ids.append(gain.id)
		_gains.append(gain.count)
		_shown.append(gain.count)
	return line


## Shows each gain's count [param share] of the way up from zero, easing out; words a count only
## when the number on show changes.
func _show_gains(share: float) -> void:
	var eased: float = 1.0 - (1.0 - share) * (1.0 - share)
	for i: int in _gains.size():
		var count: int = roundi(_gains[i] * eased)
		if count == _shown[i]:
			continue
		_shown[i] = count
		gain_labels[i].text = _counted(count)


## Ends the count up: every gain in full.
func _rest_gains() -> void:
	_rolled = ROLL_SECONDS
	_show_gains(1.0)


## [param count] as a gain is worded: [code]+1,234[/code].
static func _counted(count: int) -> String:
	return "+" + UiFormat.group_thousands(count)


static func _spacer(wide: int) -> Control:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.x = wide
	return gap


## Once closed, the report counts down no more; it is gone for good once hidden, at the end of its
## close ease, its gains at rest.
func _on_open_changed(_window: UiWindow) -> void:
	if not is_open():
		set_process(false)
		set_process_input(false)


func _on_visibility_changed() -> void:
	if not visible and not is_queued_for_deletion():
		_rest_gains()
		queue_free()
