extends Control
## A quick way from a hero's four attacks to the tree. One pip for each augment. Given more
## height than it needs ([method stretch]), its slots grow and each says what its ability does:
## four side by side when short, two rows of two, or in a column wide and tall enough one slot a
## row as wide as the column. It takes the whole height given; what its slots leave is at its foot.

signal inspect(ability: StringName)
## The mouse came over ability [param ability]'s slot; &"" as it leaves one.
signal pointed(ability: StringName)

const ROW: float = 46.0
const TOP: float = 18.0
## The tallest a slot grows, and the heights from which it has room for two lines of what its
## ability does, and for three.
const ROW_MOST: float = 92.0
const ROW_TOLD: float = 68.0
const ROW_TOLD_MORE: float = 82.0
## The height of the four slots side by side, which a hero with two skills has until the page
## has the room for two rows.
const WIDE: float = 55.0
## The least width and slot height for one slot a row, and the most such a slot grows to.
const LIST_WIDTH: float = 480.0
const LIST_ROW: float = 56.0
const LIST_MOST: float = 76.0
## Where a slot's words start, right of its picture, and where its lines stand.
const WORDS_X: float = 50.0
const TALE_Y: float = 40.0
## UI pixels between a caption's words and the rule after them.
const RULE_GAP: float = 8.0

var buttons: Array[UiButton] = []
## The caption over the slots.
var caption: Label
var _icons: Array[UiIcon] = []
var _names: Array[Label] = []
var _times: Array[Label] = []
var _tales: Array[Label] = []
var _ids: Array[StringName] = []
var _counts: Array[int] = []
var _sunk: Array[float] = []
## True for a hero with more than one skill, whose slots start side by side.
var _crowded: bool
## True while the four slots are side by side, and while they stand one a row.
var _compact: bool
var _listed: bool
## UI pixels a slot's picture and words stand lower than their place, centred in a slot with no
## room to say what its ability does.
var _lift: float = 0.0
var _tint: StringName
var _read_at: int = -1


func _init(hero: Hero, width: float, tips: UiTip) -> void:
	name = "Actions"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ids = hero.def().abilities.duplicate()
	_tint = ClassTint.of(hero)
	_crowded = hero.def().microskills.size() > 1
	size.x = width
	caption = WindowText.label("Caption", "Abilities", UiColours.SOFT)
	add_child(caption)
	for i: int in _ids.size():
		var id: StringName = _ids[i]
		var button := UiButton.new()
		button.quiet = true
		button.toggle_mode = false
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.pressed.connect(inspect.emit.bind(id))
		button.mouse_entered.connect(pointed.emit.bind(id))
		button.mouse_exited.connect(pointed.emit.bind(&""))
		button.button_down.connect(_sink.bind(i, 1.0))
		button.button_up.connect(_sink.bind(i, 0.0))
		button.draw.connect(_paint_rank.bind(i))
		buttons.append(button)
		add_child(button)
		var icon := UiIcon.new(id, true, UiIcon.Shape.CUT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)
		_icons.append(icon)
		var named: Label = WindowText.label(
			"Ability", Content.ability(id).display_name, UiColours.BONE, true
		)
		button.add_child(named)
		_names.append(named)
		var time: Label = WindowText.label("Cooldown", "", UiColours.SOFT)
		button.add_child(time)
		_times.append(time)
		var tale: Label = WindowText.label("Does", "", UiColours.SOFT)
		button.add_child(tale)
		_tales.append(tale)
		_counts.append(0)
		_sunk.append(0.0)
		if tips != null:
			tips.attach_card(button, _card.bind(i))
	stretch(0.0)
	refresh(hero)


## The least height the slots need.
func least() -> float:
	return 13 + WIDE if _crowded else TOP + 2 * ROW


## Fits the slots to [param height] UI pixels, taking all of it: the slots no shorter than they
## need, no taller than reads well. With the room for it they stand in rows, each saying what its
## ability does.
func stretch(height: float) -> void:
	var compact: bool = _crowded and height < TOP + 2 * ROW
	var listed: bool = not compact and size.x >= LIST_WIDTH and height >= TOP + 4 * LIST_ROW
	var row: float = clampf(floorf((height - TOP) / 2), ROW, ROW_MOST)
	if listed:
		row = minf(floorf((height - TOP) / 4), LIST_MOST)
	var slots: float = TOP + (4 if listed else 2) * row
	var tall: float = maxf(height, 13 + WIDE if compact else slots)
	if tall == size.y and compact == _compact and listed == _listed:
		return
	_compact = compact
	_listed = listed
	size.y = tall
	var lines: int = 0
	if listed:
		lines = clampi(floori((row - 2 - TALE_Y) / UiText.LINE_HEIGHT), 0, 3)
	elif not compact and row >= ROW_TOLD:
		lines = 3 if row >= ROW_TOLD_MORE else 2
	var column: float = size.x if listed else floorf(size.x / (4 if compact else 2))
	_lift = 0.0
	if not compact and lines == 0:
		_lift = maxf(floorf((row - 2 - UiIcon.PICTURE_SIZE.y * 2 - 4) / 2) - 4, 0.0)
	for i: int in buttons.size():
		var button: UiButton = buttons[i]
		var sunk := Vector2(0, _sunk[i])
		_times[i].visible = not compact
		_tales[i].visible = lines > 0
		if compact:
			button.position = Vector2(column * i, 13)
			button.size = Vector2(column - 2, WIDE)
			_icons[i].position = Vector2(floorf((button.size.x - _icons[i].size.x) / 2), 0) + sunk
			_names[i].position = Vector2(floorf((button.size.x - _names[i].size.x) / 2), 36) + sunk
		else:
			var at: Vector2 = Vector2(0, TOP + row * i)
			if not listed:
				at = Vector2(column * (i % 2), TOP + row * (i / 2))
			button.position = at
			button.size = Vector2(column - 3, row - 2)
			sunk.y += _lift
			_icons[i].position = Vector2(5, 4) + sunk
			_names[i].position = Vector2(WORDS_X, 6) + sunk
			_times[i].position = Vector2(WORDS_X, 23) + sunk
			_tales[i].position = Vector2(WORDS_X, TALE_Y) + sunk
		if lines > 0:
			var said: String = Content.ability(_ids[i]).description
			WindowText.set_text(_tales[i], _told(said, button.size.x - WORDS_X - 6, lines))
		button.queue_redraw()


## [param text] on [param most] lines of [param width] UI pixels at most, cut short with dots if
## longer.
static func _told(text: String, width: float, most: int) -> String:
	var lines: Array[String] = WindowText.wrap(text, width)
	if lines.size() <= most:
		return "\n".join(lines)
	lines.resize(most)
	var last: String = lines[most - 1]
	while not last.is_empty() and UiText.width(last + "...") > width:
		last = last.left(-1)
	lines[most - 1] = last.strip_edges() + "..."
	return "\n".join(lines)


func refresh(hero: Hero) -> void:
	if hero.talents_changed == _read_at:
		return
	_read_at = hero.talents_changed
	var held: Array[StringName] = hero.talents()
	for i: int in _ids.size():
		var id: StringName = _ids[i]
		var known: bool = i == 0 or held.has(id)
		var total: int = 0
		for part: AugmentDef in Content.ability(id).augments:
			if held.has(AbilityTree.node_of(id, part.id)):
				total += 1
		_counts[i] = total
		_icons[i].tint = _tint
		_icons[i].show_state(UiIcon.State.OWNED if known else UiIcon.State.CLOSED)
		WindowText.set_colour(_names[i], UiColours.BONE if known else UiColours.SOFT)
		var ability: AbilityDef = Content.ability(id)
		var pace: String = "Passive"
		if ability.is_action():
			pace = "Every %s s" % HeroWindow.tiles(GamePace.real(ability.cooldown))
		WindowText.set_text(_times[i], pace if known else "Unlearned")
		buttons[i].queue_redraw()


func _sink(i: int, by: float) -> void:
	for item: Control in [_icons[i], _names[i], _times[i], _tales[i]]:
		item.position.y += by - _sunk[i]
	_sunk[i] = by
	buttons[i].queue_redraw()


func _card(i: int) -> UiTip.Card:
	var card := UiTip.Card.new()
	var ability: AbilityDef = Content.ability(_ids[i])
	card.picture_id = ability.id
	card.title = ability.display_name
	card.kind = HeroAbilitiesTab.kind_text(ability.id)
	card.body = ability.description
	card.stand = "%d of %d augments" % [_counts[i], ability.augments.size()]
	card.stand_colour = _tint
	card.note = "Click to view talents"
	return card


func _paint_rank(i: int) -> void:
	var button: UiButton = buttons[i]
	var start: float = floorf((button.size.x - 48) / 2) if _compact else button.size.x - 55
	for j: int in Content.ability(_ids[i]).augments.size():
		var colour: StringName = _tint if j < _counts[i] else UiColours.EDGE
		button.draw_rect(
			Rect2(start + 10 * j, (51.0 if _compact else 28.0 + _lift) + _sunk[i], 8, 4),
			UiColours.colour(colour)
		)


func _draw() -> void:
	var start: float = WindowText.ink(caption) + RULE_GAP
	draw_rect(Rect2(start, 6, size.x - start, 1), UiColours.colour(UiColours.EDGE))
