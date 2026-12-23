class_name AwayWindow
extends UiWindow
## The report after time away: a window that opens by itself in the middle of the room, in front of
## every other. It tells [AwayStory]'s story from the top down: the party in its area's light with
## how long it was away and where it went ([AwayBanner]); a plate for the gold and each resource
## gained, its count rolling up from zero over [constant ROLL_SECONDS] as the window opens (at once
## when windows do not ease); the counts, each label [code]soft[/code] and its value
## [code]bone[/code], beside the heroes and their levels, with what else happened, a sentence a
## line, under them; and under [constant AT_CAMP] what waits there in [code]gold[/code], each with a
## button that closes the report and asks for it ([signal asked]). Counts and sentences too tall for
## the room scroll; the plates over them and what waits under them stay in view. [kbd]Esc[/kbd]
## closes it as it closes any front window; it also goes by itself after [constant SHOW_SECONDS],
## but never while the mouse is on it. It is not one of the windows kept in the settings and has no
## button on the bar.

## Emitted as the player asks to be shown [param thing], which waits at the camp
## ([member AwayStory.Row.thing]).
signal asked(thing: StringName)

## The window's id.
const ID: StringName = &"away"
## Seconds the report stays up if nobody closes it, counted only while the mouse is off it.
const SHOW_SECONDS: float = 12.0
## Seconds the gains take to count up from zero as the report opens.
const ROLL_SECONDS: float = 0.6
## The closing button's text.
const CLOSE_TEXT: String = "Back to the game"
const SHOW_TEXT: String = "Show"
const AT_CAMP: String = "At the Camp"
## UI pixels: across the report, between its parts, between the counts and the heroes, across the
## counts, between a label and its value, between an icon and what it is of, between two plates and
## round what one holds.
const WIDE: int = 480
const PART_GAP: int = 8
const SIDE_GAP: int = 28
const COUNTS_WIDE: int = 180
const COLUMN_GAP: int = 16
const ICON_GAP: int = 4
const GAIN_GAP: int = 6
const PLATE_PAD: Vector2i = Vector2i(10, 4)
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
## The plate each stands on.
var gain_plates: Array[PanelContainer] = []
## The picture over it all.
var banner: AwayBanner
## The portrait beside each hero's row, in the rows' order.
var portraits: Array[TextureRect] = []
## The heading over what waits, null with nothing waiting, and each waiting row's button.
var waits_heading: Label
var show_buttons: Array[UiButton] = []
## What scrolls: the counts, the heroes and the sentences.
var scroll: ScrollContainer

var _left: float = SHOW_SECONDS
## Where the mouse is, in the viewport's coordinates (where input events are).
var _mouse: Vector2 = UiTip.NOWHERE
## Each gain's id and full count, and the count on show.
var _gain_ids: Array[StringName] = []
var _gains: Array[int] = []
var _shown: Array[int] = []
## Seconds the gains have been counting up; at [constant ROLL_SECONDS] or more they rest.
var _rolled: float = ROLL_SECONDS
var _story: HBoxContainer
var _waits: VBoxContainer
var _counts: GridContainer
var _heroes: VBoxContainer
var _looks: HeroLooks


## A report telling of [param report]; [param party] names the heroes, in what [param looks] has
## them wear.
func _init(report: AwayReport, party: Party, looks: HeroLooks = null) -> void:
	_looks = looks
	var body := VBoxContainer.new()
	body.name = "Report"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.custom_minimum_size.x = WIDE
	body.add_theme_constant_override(&"separation", PART_GAP)
	var rows: Array[AwayStory.Row] = AwayStory.rows(report, party)
	banner = AwayBanner.new(report.area_after, party, looks)
	body.add_child(banner)
	headline = UiText.label(rows[0].text(), UiColours.BONE, true)
	headline.name = "Headline"
	banner.write(headline, 0)
	body.add_child(_gain_line(report))
	body.add_child(_make_story())
	_waits = VBoxContainer.new()
	_waits.name = "Waits"
	_waits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_waits.add_theme_constant_override(&"separation", 1)
	body.add_child(_waits)
	for i: int in range(1, rows.size()):
		_add_row(rows[i], party)
	_waits.visible = waits_heading != null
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


## Puts the report in the middle of a room of [param room] UI pixels, its story as tall as it is or,
## where that leaves no room for the bands over and under the report, as tall as they leave.
func centre_in(room: Vector2) -> void:
	var whole: float = _story.get_combined_minimum_size().y
	scroll.custom_minimum_size.y = whole
	fit_size()
	var band: float = HudFrame.FRAME_TOP + PlacePanel.HEIGHT
	var under: float = room.y - HudFrame.frames_line(Vector2i(room))
	var over: float = size.y - (room.y - 2.0 * maxf(band, under))
	if over > 0.0:
		scroll.custom_minimum_size.y = maxf(whole - over, UiText.LINE_HEIGHT)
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


## The holder of the counts and, beside them, the heroes with the sentences under them; it scrolls.
func _make_story() -> ScrollContainer:
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_story = HBoxContainer.new()
	_story.name = "Story"
	_story.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story.add_theme_constant_override(&"separation", SIDE_GAP)
	scroll.add_child(_story)
	_counts = GridContainer.new()
	_counts.name = "Rows"
	_counts.columns = 2
	_counts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counts.custom_minimum_size.x = COUNTS_WIDE
	_counts.add_theme_constant_override(&"h_separation", COLUMN_GAP)
	_counts.add_theme_constant_override(&"v_separation", 1)
	_story.add_child(_counts)
	_heroes = VBoxContainer.new()
	_heroes.name = "Heroes"
	_heroes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heroes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heroes.add_theme_constant_override(&"separation", 1)
	_story.add_child(_heroes)
	return scroll


## Puts [param row] in its part of the report.
func _add_row(row: AwayStory.Row, party: Party) -> void:
	var label: Label = UiText.label(row.label, UiColours.SOFT if row.tone.is_empty() else row.tone)
	var value: Label = UiText.label(row.value, UiColours.BONE)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.append(label)
	values.append(value)
	match row.part:
		AwayStory.Part.WHERE:
			banner.write(label, 1)
			label.add_child(value)
		AwayStory.Part.COUNT:
			_counts.add_child(label)
			_counts.add_child(value)
		AwayStory.Part.HERO:
			var line: HBoxContainer = _line(_heroes)
			var portrait: TextureRect = _picture(null)
			HeroPortrait.dress(portrait, party.hero(row.hero_id), _looks)
			portraits.append(portrait)
			line.add_child(portrait)
			line.add_child(label)
			line.add_child(value)
		AwayStory.Part.NEWS:
			_heroes.add_child(label)
			label.add_child(value)
		AwayStory.Part.WAITS:
			if waits_heading == null:
				waits_heading = UiText.label(AT_CAMP, UiColours.BONE, true)
				waits_heading.name = "AtCamp"
				_waits.add_child(waits_heading)
			var line: HBoxContainer = _line(_waits)
			line.add_child(label)
			line.add_child(value)
			var button := UiButton.new(SHOW_TEXT)
			button.name = "Show_%s" % row.thing
			button.pressed.connect(_on_show.bind(row.thing))
			show_buttons.append(button)
			line.add_child(button)


func _on_show(thing: StringName) -> void:
	close()
	asked.emit(thing)


## The line of plates: on each a gain's icon and its count, which [method _show_gains] words.
func _gain_line(report: AwayReport) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = "Gains"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", GAIN_GAP)
	var coin: Texture2D = null
	var sheet: PixelSheet = PixelSheet.load_sheet(HudFrame.ICONS_PATH)
	if sheet != null and sheet.has_part(&"coin"):
		coin = sheet.part(&"coin")
	for gain: AwayStory.Gain in AwayStory.gains(report):
		var plate := PanelContainer.new()
		plate.name = "Plate_%s" % gain.id
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		plate.add_theme_stylebox_override(
			&"panel", UiTheme.box(UiColours.MID, UiColours.EDGE, PLATE_PAD.x, PLATE_PAD.y)
		)
		line.add_child(plate)
		gain_plates.append(plate)
		var held: HBoxContainer = _line(plate)
		held.alignment = BoxContainer.ALIGNMENT_CENTER
		var picture: TextureRect = _picture(
			coin if gain.id == AwayStory.GOLD else ResourceIcon.texture(gain.id)
		)
		picture.name = "Icon_%s" % gain.id
		held.add_child(picture)
		gain_icons.append(picture)
		var count: Label = UiText.label(
			_counted(gain.count), UiColours.GOLD, gain.id == AwayStory.GOLD
		)
		count.name = "Count_%s" % gain.id
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# As wide as the count in full, so the line does not grow as it counts up.
		count.custom_minimum_size.x = UiText.width(count.text, gain.id == AwayStory.GOLD)
		held.add_child(count)
		gain_labels.append(count)
		_gain_ids.append(gain.id)
		_gains.append(gain.count)
		_shown.append(gain.count)
	return line


## A line of things side by side, added to [param holder].
static func _line(holder: Container) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", ICON_GAP)
	holder.add_child(line)
	return line


## A picture of [param texture], [constant ICON] big.
static func _picture(texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.texture = texture
	picture.custom_minimum_size = ICON
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return picture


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
