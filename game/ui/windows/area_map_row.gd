class_name AreaMapRow
extends PanelContainer
## A stop on the route. The monsters stand in their landscape, above the area's mastery.
## All stage tracks use the same scale, set by the furthest visit anywhere.
##
## The row is a button: an open area's row is [code]mid[/code] under the mouse, its content sinks
## a pixel while the left button is held on it, and a press emits [signal clicked]; a shut area's
## row takes the click and does nothing. The chosen row stays [code]mid[/code] with a 2-pixel
## [code]bone[/code] line down its left; the row of the area the party is in carries that line in
## the area's light instead (being here is not a gain, so no gold). The tag at the right of its
## name says what the row is: [constant HERE] under a flag for the party's area, [constant TRAVEL]
## after an arrow for another open area (a click chooses it, then Go sends the party), what a
## journey there waits for ([constant LEAVING]) after the same arrow, the journey's seconds left
## for the area it is bound for, a lock for a shut one, whose line under its name says what opens
## it. It is drawn again only when one of those changes.

## A left click on an open area's row.
signal clicked

## UI pixels: the space inside the row's edge, between the text and the sprites, and between two
## sprites; the width of the line down its left, inside the space.
const PAD: int = 4
const LINE: int = 2
const GAP: int = 10
const THUMB_GAP: int = 2
const HERE: String = "Party is here"
const TRAVEL: String = "Travel"
const MASTERY_WIDE: int = 156
const ON_THE_WAY: String = "On the way, %d s"
## The tag while a journey there waits for the party to be free, and what it can wait for.
const LEAVING: String = "Leaving "
const AFTER_FIGHT: String = "after this fight"
const AFTER_QUEST: String = "after this quest"
const AFTER_GATE: String = "after this gate"
const WHEN_STANDING: String = "when the party stands"
const SOON: String = "soon"
## The room the mark before a tag takes.
const MARK_WIDE: int = 11

## The area shown.
var area_id: StringName
## The area's name, the tag at the right of its line, and the two lines under it.
var name_label: Label
var tag_label: Label
var level_label: Label
var stages_label: Label
var stage_track: Control
## The area's resource: its icon and the count held, or what opening the area gives.
var resource_icon: TextureRect
var resource_label: Label
## The monsters that live there, in the area's order, and its guardian.
var thumbs: Array[MonsterThumb] = []
var guardian_thumb: MonsterThumb
## The party's mastery of the area: its rank and what it adds, and the bar to the next rank.
var mastery_label: Label
var mastery_bar: MasteryBar
## True while the area is open, and while it is the one chosen.
var is_open: bool = false
var chosen: bool = false:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()
## What the last draw painted, in the row's pixels: the line down its left (no area for none) and
## its colour, and every rectangle with its colour; and how many times it has been drawn. Tests
## read them.
var line_drawn: Rect2 = Rect2()
var line_colour: Color = Color.TRANSPARENT
var drawn_rects: Array[Rect2] = []
var drawn_colours: PackedColorArray = []
var draws: int = 0

var _sprites: HBoxContainer
var _scene: Landscape
var _route: Control
var _view: VBoxContainer
var _progress: Vector2i
var _limit: int
var _details: VBoxContainer
var _whole: VBoxContainer
var _hovered: bool = false
var _held: bool = false
## True while the party is in this area: the row carries the line in its light.
var _here: bool = false
## The name of the area's light among the UI's colours, made once.
var _light: StringName
## The row's two paddings, at rest and sunk, made once.
var _rest: StyleBoxEmpty = _padding(0)
var _sunk: StyleBoxEmpty = _padding(1)


func _init(id: StringName) -> void:
	area_id = id
	_light = StringName("%s_light" % id)
	name = "Row_%s" % id
	mouse_filter = Control.MOUSE_FILTER_STOP
	var def: AreaDef = Content.area(id)
	_whole = _column(self, 3)
	var head: HBoxContainer = _row(_whole, 4)
	name_label = _add(head, "Name", PlaceText.area_name(id), UiColours.BONE, true)
	_route = Control.new()
	_route.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_route.draw.connect(_draw_route)
	head.add_child(_route)
	tag_label = _add(head, "Tag", "", UiColours.SOFT)
	level_label = _add(_whole, "Level", "", UiColours.BONE)
	var body: HBoxContainer = _row(_whole, GAP)
	_details = _column(body, 3)
	_details.custom_minimum_size.x = text_width()
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.alignment = BoxContainer.ALIGNMENT_CENTER
	stages_label = _add(_details, "Stages", "", UiColours.SOFT)
	stage_track = Control.new()
	stage_track.name = "StagesTrack"
	stage_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_track.custom_minimum_size.y = 7
	stage_track.draw.connect(_draw_stages)
	_details.add_child(stage_track)
	var held: HBoxContainer = _row(_details, 3)
	resource_icon = ResourceIcon.rect(def.resource if def != null else &"")
	resource_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	held.add_child(resource_icon)
	resource_label = _add(held, "Resource", "", UiColours.BONE)
	_view = _column(body, 2)
	_view.custom_minimum_size.x = maxi(thumbs_width(), MASTERY_WIDE)
	_scene = Landscape.new(id, _light)
	_view.add_child(_scene)
	_sprites = _row(_scene, THUMB_GAP)
	_sprites.name = "Sprites"
	_sprites.alignment = BoxContainer.ALIGNMENT_CENTER
	_sprites.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sprites.offset_top = -MonsterThumb.MOST - 4
	_sprites.offset_bottom = -4
	mastery_label = _add(_view, "Mastery", "", UiColours.BONE)
	mastery_label.mouse_filter = Control.MOUSE_FILTER_PASS
	mastery_bar = MasteryBar.new(MASTERY_WIDE, _light)
	_view.add_child(mastery_bar)
	if def == null:
		return
	for monster: StringName in def.monsters:
		var thumb := MonsterThumb.new(monster)
		_hold(thumb)
		_sprites.add_child(thumb)
		thumbs.append(thumb)
	var line := ColorRect.new()
	line.color = UiColours.colour(UiColours.EDGE)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size = Vector2(1, 0)
	_sprites.add_child(line)
	guardian_thumb = MonsterThumb.new(def.guardian)
	_hold(guardian_thumb)
	_sprites.add_child(guardian_thumb)
	_whole.custom_minimum_size.x = line_width()
	add_theme_stylebox_override(&"panel", _rest)


## Reclaim the gaps around the same words and sprites in a short room.
func fit_room(compact: bool) -> void:
	_whole.add_theme_constant_override(&"separation", 1 if compact else 3)
	_details.add_theme_constant_override(&"separation", 1 if compact else 3)
	_view.add_theme_constant_override(&"separation", 1 if compact else 2)
	_scene.custom_minimum_size.y = 36 if compact else 40
	var padding: int = 2 if compact else PAD
	_rest = _padding(0, padding)
	_sunk = _padding(1, padding)
	add_theme_stylebox_override(&"panel", _sunk if _held else _rest)


func _column(parent: Control, gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", gap)
	parent.add_child(column)
	return column


func _row(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", gap)
	parent.add_child(row)
	return row


static func text_width() -> int:
	var widest: int = UiText.width("Safe 999, furthest 999")
	for id: StringName in Content.area_ids():
		var def: AreaDef = Content.area(id)
		widest = maxi(widest, UiText.width(level_text(def)))
		var plural: String = ResourceIcon.plural(def.resource)
		var held: int = maxi(UiText.width("99,999 " + plural), UiText.width("Gives " + plural))
		widest = maxi(widest, int(ResourceIcon.SIZE.x) + 3 + held)
	return widest


## The whole real seconds a journey between areas lasts.
static func journey_seconds() -> int:
	return ceili(GamePace.real(AreaTravel.JOURNEY_SECONDS))


## The row's inner width at least: room for the longest name with the longest tag, and the
## longest line saying how a closed area opens.
static func line_width() -> int:
	var widest: int = 0
	var tag: int = UiText.width(ON_THE_WAY % journey_seconds())
	for wait: String in [AFTER_FIGHT, AFTER_QUEST, AFTER_GATE, WHEN_STANDING, SOON]:
		tag = maxi(tag, MARK_WIDE + UiText.width(LEAVING + wait))
	for id: StringName in Content.area_ids():
		var def: AreaDef = Content.area(id)
		widest = maxi(widest, UiText.width(PlaceText.area_name(id), true) + 8 + tag)
		var opener: AreaDef = Content.area(def.opened_by)
		if opener != null:
			var guardian: MonsterDef = Content.monster(opener.guardian)
			if guardian != null:
				widest = maxi(widest, UiText.width(opens_by(guardian, opener)))
	return widest


## How a closed area opens, as a goal to reach: "Beat the Clay Colossus in The Claypits". Its
## length sets the map's width, so it says no more than that.
static func opens_by(guardian: MonsterDef, opener: AreaDef) -> String:
	return "Beat the %s in %s" % [guardian.display_name, opener.display_name]


## The sprites' column width: room for the most crowded area's monsters and guardian.
static func thumbs_width() -> int:
	var widest: float = 0.0
	for id: StringName in Content.area_ids():
		var def: AreaDef = Content.area(id)
		var width: float = 0.0
		for monster: StringName in def.monsters + [def.guardian]:
			var thumb := MonsterThumb.new(monster)
			width += thumb.size.x + THUMB_GAP
			thumb.free()
		widest = maxf(widest, width + 1.0 + THUMB_GAP)
	return ceili(widest)


## Shows the area: [param open] or not, the tag ("" for none, in [param tag_colour]), the level
## line and the stages line; [param beaten] ticks the guardian.
func show_area(
	open: bool, tag: String, tag_colour: StringName, level: String, stages: String, beaten: bool
) -> void:
	if is_open != open:
		is_open = open
		level_label.reparent(_details if open else _whole, false)
		if open:
			_details.move_child(level_label, 0)
		else:
			_whole.move_child(level_label, 1)
		_scene.open = open
		_scene.queue_redraw()
		_route.queue_redraw()
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if open else Control.CURSOR_ARROW
		queue_redraw()
	_show_text(name_label, name_label.text, light() if open else UiColours.FAINT)
	if tag_label.text != tag:
		_route.queue_redraw()
	_show_text(tag_label, tag, tag_colour)
	stage_track.visible = open
	_show_text(level_label, level, UiColours.BONE)
	_show_text(stages_label, stages, UiColours.SOFT if open else UiColours.FAINT)
	if _here != (tag == HERE):
		_here = tag == HERE
		queue_redraw()
	resource_icon.modulate = Color.WHITE if open else MonsterThumb.DIM
	for thumb: MonsterThumb in thumbs:
		thumb.dim = not open
	if guardian_thumb != null:
		guardian_thumb.dim = not open
		guardian_thumb.beaten = beaten


func show_stages(progress: Vector2i, limit: int) -> void:
	if _progress == progress and _limit == limit:
		return
	_progress = progress
	_limit = limit
	stage_track.queue_redraw()


func _draw_stages() -> void:
	if _limit <= 0:
		return
	var width: int = int(stage_track.size.x)
	var reached: int = maxi(int(_progress.y > 0), roundi(width * float(_progress.y) / _limit))
	var safe: int = mini(reached, roundi(width * float(_progress.x) / _limit))
	var ink: Color = UiColours.colour(_light)
	stage_track.draw_rect(Rect2(0, 1, width, 4), UiColours.colour(UiColours.EDGE))
	stage_track.draw_rect(Rect2(0, 1, reached, 4), UiColours.over(_light, 0.45))
	stage_track.draw_rect(Rect2(0, 1, safe, 4), ink)
	var step: int = maxi(1, ceili(_limit / 25.0))
	for stage: int in range(step, _limit, step):
		var x: int = roundi(width * float(stage) / _limit)
		stage_track.draw_rect(Rect2(x - 1, 1, 1, 4), UiColours.colour(UiColours.FILL))
	if reached > 0:
		var mark := Rect2(maxi(0, reached - 2), 0, 2, 6)
		stage_track.draw_rect(mark, UiColours.colour(UiColours.BONE))


func _draw_route() -> void:
	var end: int = int(_route.size.x) - MARK_WIDE
	var ink: Color = UiColours.colour(_light if is_open else UiColours.FAINT)
	for x: int in range(3, end - 3, 5):
		_route.draw_rect(Rect2(x, 6, 1, 1), UiColours.colour(UiColours.EDGE))
	if not is_open:
		_route.draw_rect(Rect2(end, 5, 9, 6), ink)
		_route.draw_rect(Rect2(end + 2, 1, 5, 5), ink, false, 1)
		_route.draw_rect(Rect2(end + 4, 7, 1, 2), UiColours.colour(UiColours.FILL))
	elif tag_label.text == TRAVEL or tag_label.text.begins_with(LEAVING):
		_route.draw_rect(Rect2(end + 1, 6, 6, 2), ink)
		for i: int in 3:
			_route.draw_rect(Rect2(end + 4 + i, 3 + i, 1, 8 - 2 * i), ink)
	elif tag_label.text != "":
		_route.draw_rect(Rect2(end, 1, 2, 11), ink)
		_route.draw_rect(Rect2(end + 2, 1, 7, 5), ink)
		_route.draw_rect(Rect2(end + 9, 2, 1, 3), ink)
	else:
		for i: int in 3:
			_route.draw_rect(Rect2(end + 3 + i * 2, 2 + i * 2, 2, 2), ink)
			_route.draw_rect(Rect2(end + 3 + i * 2, 10 - i * 2, 2, 2), ink)


## Shows the area's resource: [param held] of it while the area is open, what
## opening it gives while it is closed.
func show_resource(held: int) -> void:
	var resource: StringName = Content.area(area_id).resource
	var text: String = (
		"%s %s" % [UiFormat.group_thousands(held), ResourceIcon.named(resource, held)]
	)
	if not is_open:
		text = "Gives " + ResourceIcon.plural(resource)
	_show_text(resource_label, text, UiColours.BONE if is_open else UiColours.FAINT)


## Shows the party's mastery of the area while it is open: [param rank], and [param filled]
## pixels of the bar to the next rank. A shut area shows nothing of it.
func show_mastery(rank: int, filled: int) -> void:
	mastery_label.visible = is_open
	mastery_bar.visible = is_open
	if not is_open:
		return
	_show_text(mastery_label, mastery_text(rank), UiColours.BONE)
	mastery_bar.show_filled(filled)


## The level its monsters start at: [code]Monsters from level 6[/code].
static func level_text(def: AreaDef) -> String:
	return "Monsters from level %d" % def.level_at(1)


## What a rank of mastery says on the row, in plain words, of the gold and the resource alike:
## [code]Mastery 3: +12% found here[/code], and before the first rank what the first will give.
static func mastery_text(rank: int) -> String:
	var share: int = roundi(AreaMastery.SHARE * 100.0)
	if rank <= 0:
		return "Mastery 0: next +%d%% found" % share
	return "Mastery %d: +%d%% found here" % [rank, share * rank]


## The name of the colour of the area's light, its name's colour while it is open.
func light() -> StringName:
	return _light


## The row's plate while it is lit or chosen, and the line down its left: [code]bone[/code]
## while chosen, else the area's light while the party is here.
func _draw() -> void:
	draws += 1
	drawn_rects.clear()
	drawn_colours.clear()
	line_drawn = Rect2()
	line_colour = Color.TRANSPARENT
	if is_highlighted() or (chosen and is_open):
		_paint(Rect2(Vector2.ZERO, size), UiColours.colour(UiColours.MID))
	var line: StringName = &""
	if chosen and is_open:
		line = UiColours.BONE
	elif _here:
		line = _light
	if line != &"":
		line_drawn = Rect2(0, 0, LINE, size.y)
		line_colour = UiColours.colour(line)
		_paint(line_drawn, line_colour)


func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	drawn_rects.append(rect)
	drawn_colours.append(colour)


## True while the row is lit under the mouse: an open area's, shown.
func is_highlighted() -> bool:
	return _hovered and is_open and is_visible_in_tree()


## True while the left button is held on an open area's row: its content is sunk a pixel.
func is_held() -> bool:
	return _held


## The monsters' ids shown, in order, then the guardian's.
func monster_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for thumb: MonsterThumb in thumbs:
		ids.append(thumb.monster_id)
	if guardian_thumb != null:
		ids.append(guardian_thumb.monster_id)
	return ids


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	_sink(button.pressed and is_open)
	if button.pressed and is_open:
		clicked.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT:
		_hovered = what == NOTIFICATION_MOUSE_ENTER
		_lift()
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_hovered = false
		_lift()
		_sink(false)


## Sinks the row's content a pixel while [param on], as a held button's.
func _sink(on: bool) -> void:
	if _held == on:
		return
	_held = on
	_lift()
	add_theme_stylebox_override(&"panel", _sunk if on else _rest)


func _lift() -> void:
	_sprites.offset_bottom = -4 - int(_hovered and is_open and not _held)


## The row's padding, its content [param by] pixels lower: room for the line at its left.
static func _padding(by: int, padding: int = PAD) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_left = PAD + LINE + 2
	box.content_margin_right = PAD
	box.content_margin_top = padding + by
	box.content_margin_bottom = padding - by
	return box


## A thumb keeps its own size inside the row, standing on the bottom.
func _hold(thumb: MonsterThumb) -> void:
	thumb.custom_minimum_size = thumb.size
	thumb.size_flags_vertical = Control.SIZE_SHRINK_END


func _add(
	parent: Control, label_name: String, text: String, colour: StringName, bold: bool = false
) -> Label:
	var made: Label = UiText.label(text, colour, bold)
	made.name = label_name
	parent.add_child(made)
	return made


func _show_text(label: Label, text: String, colour: StringName) -> void:
	if label.text != text:
		label.text = text
	WindowText.set_colour(label, colour)


## A two-pixel diorama. Keep the brightest band behind the monsters' dark silhouettes.
class Landscape:
	extends Control

	var open: bool = false
	var _id: StringName
	var _light: Color
	var _night: Color
	var _sky: Color
	var _stone: Color
	var _glow: Color

	func _init(id: StringName, tint: StringName) -> void:
		name = "Landscape"
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.y = 40
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		_id = id
		_light = UiColours.colour(tint)
		_night = UiColours.colour(UiColours.FILL)

	func _draw() -> void:
		var w: int = floori(size.x / 2)
		var h: int = floori(size.y / 2)
		if w < 1 or h <= 5:  # not laid out yet: the stars below divide by its width and height
			return
		_glow = _light if open else _night.lerp(_light, 0.43)
		_sky = _night.lerp(_glow, 0.38)
		_stone = _night.lerp(_glow, 0.12)
		draw_set_transform(Vector2.ZERO, 0, Vector2(2, 2))
		for y: int in h:
			var strength: float = floorf(6.0 * y / h) / 5.0
			draw_rect(Rect2(0, y, w, 1), _stone.lerp(_sky, strength))
		match _id:
			&"mossy_hollow":
				_hollow(w, h)
			&"claypits":
				_pits(w, h)
			&"old_crypt":
				_crypt(w, h)
			&"ember_deep":
				_vents(w, h)
		for i: int in 13:
			var point := Vector2i((i * 23 + 5) % w, (i * i * 5 + 3) % (h - 5))
			draw_rect(Rect2(point, Vector2.ONE), _sky if i % 3 else _glow)
		draw_rect(Rect2(0, h - 2, w, 2), _night)
		for x: int in range(0, w - 3, 5):
			draw_rect(Rect2(x, h - 2, 3, 1), _stone)

	func _hollow(w: int, h: int) -> void:
		for x: int in range(0, w, 3):
			var length: int = (x * 7 % 11) / 2 + 1
			draw_rect(Rect2(x, 0, 3, length), _stone)
			if x % 4 == 0:
				draw_rect(Rect2(x, 0, 1, length + 3), _stone)
		for x: int in [6, 27, w - 11]:
			var top: int = 4 if x == 27 else 7
			draw_rect(Rect2(x - 1, top, 3, h - top), _stone)
			for j: int in 4:
				draw_rect(Rect2(x - 2 - j, top + j, 5 + j * 2, 1), _sky)
			draw_rect(Rect2(x - 5, top + 4, 11, 1), _glow)
			draw_rect(Rect2(x - 2, top + 1, 2, 1), _glow)

	func _pits(w: int, h: int) -> void:
		for side: int in [0, 1]:
			for i: int in 5:
				var width: int = 7 + 6 * i + 3 * side
				var y: int = 2 + 3 * i + side
				var x: int = 0 if side == 0 else w - width
				draw_rect(Rect2(x, y, width, h - y), _stone)
				draw_rect(Rect2(x, y, width, 1), _sky)
		draw_rect(Rect2(18, 2, 2, 12), _stone)
		draw_rect(Rect2(15, 2, 20, 2), _stone)
		draw_rect(Rect2(32, 4, 1, 4), _stone)
		draw_rect(Rect2(31, 8, 3, 2), _glow)
		for i: int in 5:
			draw_rect(Rect2(20 + i * 2, 7 - i, 2, 1), _stone)

	func _crypt(w: int, h: int) -> void:
		for x: int in range(5, w, 16):
			draw_rect(Rect2(x - 2, 4, 5, h - 4), _stone)
			draw_rect(Rect2(x - 4, 4, 9, 2), _stone)
			for i: int in 5:
				draw_rect(Rect2(x - 7 + i, i, 15 - i * 2, 1), _stone)
			draw_rect(Rect2(x - 1, 6, 1, h - 6), _sky)
			draw_rect(Rect2(x + 1, 7, 1, 3), _glow)

	func _vents(w: int, h: int) -> void:
		for x: int in range(0, w, 2):
			var depth: int = 2 + absi((x + 3) % 16 - 8)
			draw_rect(Rect2(x, 0, 2, depth), _stone)
			if x % 16 == 12:
				draw_rect(Rect2(x, depth, 1, 3), _glow)
			var rise: int = (x * 7 % 9) + 2
			draw_rect(Rect2(x, h - rise, 2, rise), _stone)
		for i: int in 3:
			draw_rect(Rect2(0, h - 3 - i, w, 1), _sky.lerp(_glow, 0.8 - 0.3 * i))
