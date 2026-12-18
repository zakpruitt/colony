extends Control
## A quick way from a hero's four attacks to the tree. One pip for each augment.

signal inspect(ability: StringName)

const ROW: float = 46.0
const TOP: float = 18.0
var buttons: Array[UiButton] = []
var _icons: Array[UiIcon] = []
var _names: Array[Label] = []
var _times: Array[Label] = []
var _ids: Array[StringName] = []
var _counts: Array[int] = []
var _sunk: Array[float] = []
var _compact: bool
var _tint: StringName
var _read_at: int = -1


func _init(hero: Hero, width: float, tips: UiTip) -> void:
	name = "Actions"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ids = hero.def().abilities.duplicate()
	_tint = ClassTint.of(hero)
	_compact = hero.def().microskills.size() > 1
	size = Vector2(width, 68.0 if _compact else TOP + 2 * ROW)
	add_child(WindowText.label("Caption", "Abilities", UiColours.SOFT))
	var column: float = floorf(width / (4 if _compact else 2))
	for i: int in _ids.size():
		var id: StringName = _ids[i]
		var button := UiButton.new()
		button.quiet = true
		button.toggle_mode = false
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.position = Vector2(column * (i % 2), TOP + ROW * (i / 2))
		button.size = Vector2(column - 3, ROW - 2)
		if _compact:
			button.position = Vector2(column * i, 13)
			button.size = Vector2(column - 2, 55)
		button.pressed.connect(inspect.emit.bind(id))
		button.button_down.connect(_sink.bind(i, 1.0))
		button.button_up.connect(_sink.bind(i, 0.0))
		button.draw.connect(_paint_rank.bind(i))
		buttons.append(button)
		add_child(button)
		var icon := UiIcon.new(id, true, UiIcon.Shape.CUT)
		icon.position = Vector2(5, 4)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)
		_icons.append(icon)
		var named: Label = WindowText.label(
			"Ability", Content.ability(id).display_name, UiColours.BONE, true
		)
		named.position = Vector2(50, 6)
		if _compact:
			icon.position = Vector2(floorf((button.size.x - icon.size.x) / 2), 0)
			named.position = Vector2(floorf((button.size.x - named.size.x) / 2), 36)
		button.add_child(named)
		_names.append(named)
		var time: Label = WindowText.label("Cooldown", "", UiColours.SOFT)
		time.position = Vector2(50, 23)
		time.visible = not _compact
		button.add_child(time)
		_times.append(time)
		_counts.append(0)
		_sunk.append(0.0)
		if tips != null:
			tips.attach_card(button, _card.bind(i))
	refresh(hero)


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
	for item: Control in [_icons[i], _names[i], _times[i]]:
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
			Rect2(start + 10 * j, (51 if _compact else 28) + _sunk[i], 8, 4),
			UiColours.colour(colour)
		)


func _draw() -> void:
	draw_rect(Rect2(60, 6, size.x - 60, 1), UiColours.colour(UiColours.EDGE))
