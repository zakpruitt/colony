class_name PetRow
extends MarginContainer
## One pet's card on the Camp's Pets tab ([PetsTab]). The pet stands at the left, beside
## its name and a line about it, with the button at the right.
##
## A pet found shows its picture, its name in its colour, what it does with its numbers read
## from its data ([method does_text]) and [code]Take along[/code]. While it goes down with the
## party the row is washed in its colour with a stripe at its left, a heart and
## [code]With the party[/code] follow its name, and the button says [code]Send back[/code]: the
## button always says what a click does. One not found shows its figure as a plain silhouette
## ([method UiIcon.silhouette]), [code]???[/code] and where to look or how it is found
## ([method PetsTab.hint_text]), and no button. [method show_pet] changes what it shows; it builds
## nothing.

const HIDDEN_NAME: String = "???"
const TAKE_WORDS: String = "Take along"
const SEND_WORDS: String = "Send back"
const WITH_WORDS: String = "With the party"
## UI pixels between the name's line and the line under it, and from the heart to the words after
## it.
const LINE_GAP: int = 3
const HEART_ROOM: int = 14

## The pet the row is.
var pet_id: StringName
## The area it drops in ([method PetsTab.area_of]), kept as the tab asks after it every frame.
var area: StringName
## Its picture, or its silhouette.
var icon: UiIcon
var name_label: Label
## [constant WITH_WORDS] after the heart, while it goes down with the party.
var with_label: Label
var line_label: Label
## Takes it along, or sends it back; hidden while it is not found.
var button: UiButton

## What the row shows: -1 nothing yet, 0 not found, 1 found and at camp, 2 with the party, 3 not
## found with its area open.
var _shown: int = -1


func _init(id: StringName) -> void:
	pet_id = id
	area = PetsTab.area_of(id)
	name = "Pet_%s" % id
	mouse_filter = Control.MOUSE_FILTER_PASS
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		add_theme_constant_override(side, RosterCard.PAD)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", RosterCard.GAP)
	add_child(row)
	custom_minimum_size.y = ShopRow.HEIGHT
	var slot := Control.new()
	slot.name = "Slot"
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.custom_minimum_size = RosterCard.BOX
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slot)
	icon = UiIcon.new(id, true, UiIcon.Shape.CUT, 2)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.mouse_default_cursor_shape = Control.CURSOR_ARROW
	slot.add_child(icon)
	icon.position = ((slot.custom_minimum_size - icon.size) / 2.0).floor()
	var words := VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override(&"separation", LINE_GAP)
	row.add_child(words)
	var top := HBoxContainer.new()
	top.name = "Top"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", HEART_ROOM + 6)
	words.add_child(top)
	name_label = WindowText.label("Name", HIDDEN_NAME, UiColours.BONE, true)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(name_label)
	name_label.draw.connect(_heart)
	with_label = WindowText.label("With", WITH_WORDS, UiColours.SOFT)
	with_label.visible = false
	with_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(with_label)
	line_label = WindowText.label("Line", "", UiColours.SOFT)
	words.add_child(line_label)
	button = UiButton.new(TAKE_WORDS)
	button.name = "Take"
	# A button sizes itself to its words as it readies: the room is given after that.
	button.ready.connect(func() -> void: button.custom_minimum_size.x = ShopRow.BUTTON_WIDE)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ButtonRoom.tighten(button, RosterCard.SWAP_PAD_Y)
	row.add_child(button)


## Shows the pet [param found] or not, [param fielded] (going down with the party) or not, and
## the area it drops in [param open] to the party or not.
func show_pet(found: bool, fielded: bool, open: bool) -> void:
	var shown: int = (2 if fielded else 1) if found else (3 if open else 0)
	if shown == _shown:
		return
	_shown = shown
	var def: PetDef = Content.pet(pet_id)
	icon.picture_rect.texture = UiIcon.picture(pet_id) if found else UiIcon.silhouette(pet_id)
	WindowText.set_text(name_label, def.display_name if found else HIDDEN_NAME)
	WindowText.set_text(line_label, does_text(def) if found else PetsTab.hint_text(pet_id, open))
	button.visible = found
	button.text = SEND_WORDS if fielded else TAKE_WORDS
	with_label.visible = fielded
	icon.tint = pet_id if found else UiColours.EDGE
	WindowText.set_colour(name_label, pet_id if found else UiColours.SOFT)
	name_label.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if _shown != 2:
		return
	var ink: Color = UiColours.colour(pet_id)
	draw_rect(Rect2(Vector2.ZERO, size), UiColours.over(pet_id, 0.08))
	draw_rect(Rect2(0, 0, 2, size.y), ink)


func _heart() -> void:
	if _shown != 2:
		return
	var ink: Color = UiColours.colour(pet_id)
	var at := Vector2(WindowText.ink(name_label) + 6, 2)
	for j: int in 4:
		name_label.draw_rect(Rect2(at.x + j, at.y + 2 + j * 2, 10 - j * 2, 2), ink)
	name_label.draw_rect(Rect2(at.x, at.y, 4, 2), ink)
	name_label.draw_rect(Rect2(at.x + 6, at.y, 4, 2), ink)


## What pet [param def] does, in one line, its numbers read from its data and its times in real
## seconds: [code]Slows a monster 50% for 2.7 s, every 5.3 s[/code]. Whom it picks is in its
## description.
static func does_text(def: PetDef) -> String:
	var effect: AbilityEffect = def.effect
	var whom: String = "a hero" if effect.is_helpful() else "a monster"
	var does: String = ""
	match effect.does:
		AbilityEffect.Does.DAMAGE:
			does = "Hits %s for %s damage" % [whom, _percent(effect.multiplier)]
		AbilityEffect.Does.HEAL:
			does = "Heals %s %s of %s" % [whom, _percent(effect.multiplier), _of(effect.scale)]
		AbilityEffect.Does.STATUS:
			does = _status_text(effect, whom)
		_:
			does = "Helps %s" % whom
	return "%s, every %s" % [does, _seconds(def.every)]


## A status [param effect] left on [param whom], with its numbers. One that pays each second of
## game time ([BattleStatuses]) is said as all it pays: a part of a second pays nothing.
static func _status_text(effect: AbilityEffect, whom: String) -> String:
	var lasting: String = _seconds(effect.seconds)
	var whole: String = _percent(effect.amount * floorf(effect.seconds))
	match effect.status:
		AbilityEffect.Status.SLOWED:
			return "Slows %s %s for %s" % [whom, _percent(effect.amount - 1.0), lasting]
		AbilityEffect.Status.HASTED:
			return "Hastens %s %s for %s" % [whom, _percent(1.0 - effect.amount), lasting]
		AbilityEffect.Status.BURNING:
			return "Burns for %s of %s over %s" % [whole, _of(effect.scale), lasting]
		AbilityEffect.Status.MENDING:
			return "Mends for %s of %s over %s" % [whole, _of(effect.scale), lasting]
	var key: String = AbilityEffect.Status.keys()[effect.status]
	var status: String = key.to_lower()
	return "Leaves %s %s for %s" % [whom, status, lasting]


## What a [enum AbilityEffect.Scale] is of, in a sentence. A pet's damage is the heroes' mean as
## the fight began ([BattlePet]), so the fighter's damage is a hero's.
static func _of(measure: AbilityEffect.Scale) -> String:
	match measure:
		AbilityEffect.Scale.RECEIVER_MAX_HEALTH:
			return "its health"
		AbilityEffect.Scale.FIGHTER_HEALING:
			return "healing"
	return "a hero's damage"


## [param share] as a whole percentage: [code]25%[/code].
static func _percent(share: float) -> String:
	return "%d%%" % roundi(share * 100.0)


## [param game_seconds] as the real time they last, a whole number without its point:
## [code]4 s[/code], [code]5.3 s[/code].
static func _seconds(game_seconds: float) -> String:
	return "%s s" % HeroWindow.tiles(snappedf(GamePace.real(game_seconds), 0.1))
