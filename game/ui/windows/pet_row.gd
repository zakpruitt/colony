class_name PetRow
extends HBoxContainer
## One pet's row on the Camp's Pets tab ([PetsTab]): its picture in a slot and beside it its name
## in bold [code]bone[/code] with a button at the right, over a line in [code]soft[/code] as wide
## as the row leaves.
##
## A pet found shows its picture, its name, what it does with its numbers read from its data
## ([method does_text]) and [code]Take along[/code], or, while it goes down with the party, a lit
## [code]With the party[/code] that sends it back. One not found shows its figure as a plain
## silhouette ([method UiIcon.silhouette]), [code]???[/code] and the area to look in
## ([method PetsTab.hint_text]), and no button. [method show_pet] changes what it shows; it builds
## nothing.

const HIDDEN_NAME: String = "???"
const TAKE_WORDS: String = "Take along"
const WITH_WORDS: String = "With the party"
## UI pixels between the picture and the words, and between the name and the line.
const PICTURE_GAP: int = 12
const LINE_GAP: int = 5

## The pet the row is.
var pet_id: StringName
## Its picture, or its silhouette.
var icon: UiIcon
var name_label: Label
var line_label: Label
## Takes it along, or sends it back; hidden while it is not found.
var button: UiButton

## What the row shows: -1 nothing yet, 0 not found, 1 found and at camp, 2 with the party.
var _shown: int = -1


func _init(id: StringName) -> void:
	pet_id = id
	name = "Pet_%s" % id
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override(&"separation", PICTURE_GAP)
	custom_minimum_size.y = 68
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(space)
	icon = UiIcon.new(id, true, UiIcon.Shape.CUT, 3)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.mouse_default_cursor_shape = Control.CURSOR_ARROW
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(icon)
	var words := VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override(&"separation", LINE_GAP)
	add_child(words)
	var top := HBoxContainer.new()
	top.name = "Top"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(top)
	name_label = WindowText.label("Name", HIDDEN_NAME, UiColours.BONE, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(name_label)
	name_label.draw.connect(_heart)
	button = UiButton.new(TAKE_WORDS)
	button.name = "Take"
	button.custom_minimum_size.x = 100
	top.add_child(button)
	line_label = WindowText.label("Line", "", UiColours.SOFT)
	words.add_child(line_label)


## Shows the pet [param found] or not, and [param fielded] (going down with the party) or not.
func show_pet(found: bool, fielded: bool) -> void:
	var shown: int = (2 if fielded else 1) if found else 0
	if shown == _shown:
		return
	_shown = shown
	var def: PetDef = Content.pet(pet_id)
	icon.picture_rect.texture = UiIcon.picture(pet_id) if found else UiIcon.silhouette(pet_id)
	WindowText.set_text(name_label, def.display_name if found else HIDDEN_NAME)
	WindowText.set_text(line_label, does_text(def) if found else PetsTab.hint_text(pet_id))
	button.visible = found
	button.text = WITH_WORDS if fielded else TAKE_WORDS
	button.lit = fielded
	icon.tint = pet_id if found else UiColours.EDGE
	WindowText.set_colour(name_label, pet_id if found else UiColours.SOFT)
	name_label.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if _shown != 2:
		return
	var ink: Color = UiColours.colour(pet_id)
	draw_rect(Rect2(0, 3, size.x, size.y - 6), UiColours.over(pet_id, 0.08))
	draw_rect(Rect2(0, 3, 2, size.y - 6), ink)


func _heart() -> void:
	if _shown != 2:
		return
	var ink: Color = UiColours.colour(pet_id)
	var at := Vector2(WindowText.ink(name_label) + 8, 2)
	for j: int in 4:
		name_label.draw_rect(Rect2(at.x + j, at.y + 2 + j * 2, 10 - j * 2, 2), ink)
	name_label.draw_rect(Rect2(at.x, at.y, 4, 2), ink)
	name_label.draw_rect(Rect2(at.x + 6, at.y, 4, 2), ink)


## What pet [param def] does, in one line, its numbers read from its data: [code]Slows a
## monster 50% for 4 s, every 8 s[/code]. Whom it picks is in its description.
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


## A status [param effect] left on [param whom], with its numbers.
static func _status_text(effect: AbilityEffect, whom: String) -> String:
	var lasting: String = _seconds(effect.seconds)
	match effect.status:
		AbilityEffect.Status.SLOWED:
			return "Slows %s %s for %s" % [whom, _percent(effect.amount - 1.0), lasting]
		AbilityEffect.Status.HASTED:
			return "Hastens %s %s for %s" % [whom, _percent(1.0 - effect.amount), lasting]
		AbilityEffect.Status.BURNING:
			return (
				"Burns for %s of %s a second, %s"
				% [_percent(effect.amount), _of(effect.scale), lasting]
			)
		AbilityEffect.Status.MENDING:
			return (
				"Mends for %s of %s a second, %s"
				% [_percent(effect.amount), _of(effect.scale), lasting]
			)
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


## [param seconds] as a short time, a whole number without its point: [code]8 s[/code],
## [code]2.5 s[/code].
static func _seconds(seconds: float) -> String:
	if is_equal_approx(seconds, roundf(seconds)):
		return "%d s" % roundi(seconds)
	return "%s s" % snappedf(seconds, 0.1)
