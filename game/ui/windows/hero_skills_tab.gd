class_name HeroSkillsTab
extends Control
## The Hero page's right column ([HeroPage]): a [HeroSkillsTab.Card] for the microskill the hero
## holds. Learned, it shows its picture owned in a 28x28 box, its name in bold and what it does in
## plain [code]bone[/code] and which quests it answers in [code]soft[/code]; still to come, it is
## [code]faint[/code], its picture locked with its level under it. Read from the simulation at
## each [method refresh]: a hero given another skill shows it on the same card.

## UI pixels between the card's picture and its words.
const PICTURE_GAP: float = 8.0
## The box the card's picture stands in, the picture at its own size in its middle.
const SLOT: Vector2 = Vector2(28, 28)
## The colour of a skill the hero lacks: readable, but plainly not in play.
const DIM: StringName = UiColours.FAINT

## The card of the skill held; empty for a hero the colony does not have.
var cards: Array[Card] = []

var _simulation: Simulation
var _hero_id: int = -1


## The column of hero [param hero_id], [param width] UI pixels wide.
func _init(simulation: Simulation, hero_id: int, width: float) -> void:
	name = "Skills"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simulation = simulation
	_hero_id = hero_id
	size = Vector2(width, 0)
	var hero: Hero = simulation.party.hero(hero_id)
	var skill: MicroskillDef = Content.microskill(hero.skill) if hero != null else null
	if skill != null:
		var card := Card.new(skill, hero.def().skill_level(), width)
		add_child(card)
		cards.append(card)
		size.y = card.size.y
	custom_minimum_size = size


## Brings the card up to date with the skill the hero holds and its level.
func refresh() -> void:
	var hero: Hero = _simulation.party.hero(_hero_id) if _simulation != null else null
	if hero == null or cards.is_empty():
		return
	var card: Card = cards[0]
	if card.skill.id != hero.skill:
		card.show_skill(Content.microskill(hero.skill))
	card.show_learned(hero.level >= card.level)
	if size.y != card.size.y:
		custom_minimum_size.y = card.size.y
		size.y = card.size.y


## The card's line: [code]Lockpicker: Opens locks[/code] once learned,
## [code]Lockpicker, level 2[/code] while still to come.
func lines() -> Array[String]:
	var made: Array[String] = []
	for card: Card in cards:
		var skill: MicroskillDef = card.skill
		if card.learned:
			made.append("%s: %s" % [skill.display_name, skill.description])
		else:
			made.append("%s, level %d" % [skill.display_name, card.level])
	return made


## One microskill's card: its picture in a [UiIcon] the size of [constant SLOT], owned when the
## hero has it and locked, its level under it ([code]Level 8[/code]), when not; beside it its
## name, what it does (or the level it comes at), and the quests it answers, wrapped to its width.
class Card:
	extends Control

	## The microskill shown, and the level the hero learns it at.
	var skill: MicroskillDef
	var level: int = 0
	## True when the hero has it.
	var learned: bool = false
	var name_label: Label
	var text_label: Label
	var answers_label: Label
	## The microskill's slot at the card's left, and its picture.
	var slot: UiIcon
	var picture: TextureRect
	## [code]Level 8[/code], under the slot while the microskill is still to come.
	var level_label: Label

	var _width: float = 0.0
	## Where the words start, right of the picture.
	var _words_x: float = 0.0

	func _init(shown: MicroskillDef, at_level: int, width: float) -> void:
		level = at_level
		name = "Card"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot = UiIcon.new(shown.id, false)
		slot.name = "Slot"
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.size = SLOT
		slot.custom_minimum_size = SLOT
		slot.pivot_offset = SLOT / 2.0
		slot.picture_rect.position = ((SLOT - UiIcon.PICTURE_SIZE) / 2.0).floor()
		add_child(slot)
		picture = slot.picture_rect
		level_label = WindowText.label("Level", "Level %d" % at_level, DIM)
		add_child(level_label)
		# The slot and its level centred in one column, as wide as the wider of them.
		var column: float = maxf(slot.size.x, level_label.size.x)
		slot.position.x = floorf((column - slot.size.x) / 2.0)
		level_label.position = Vector2(
			floorf((column - level_label.size.x) / 2.0), slot.size.y + 1.0
		)
		_words_x = column + PICTURE_GAP
		_width = width - _words_x
		name_label = WindowText.label("Name", "", UiColours.BONE, true)
		name_label.position = Vector2(_words_x, 0)
		add_child(name_label)
		text_label = WindowText.label("Text", "", UiColours.BONE)
		text_label.position = Vector2(_words_x, UiText.LINE_HEIGHT)
		add_child(text_label)
		answers_label = WindowText.label("Answers", "", UiColours.SOFT)
		add_child(answers_label)
		show_skill(shown)

	## Makes this the card of [param shown], and leaves whether it is learned alone.
	func show_skill(shown: MicroskillDef) -> void:
		skill = shown
		picture.texture = UiIcon.picture(shown.id)
		WindowText.set_text(name_label, shown.display_name)
		var quests: Array[String] = []
		for quest_id: StringName in Content.quest_ids():
			var quest: QuestDef = Content.quest(quest_id)
			if quest != null and quest.microskill == skill.id:
				quests.append(
					"%s (%s)" % [quest.display_name, UiFormat.lower_first(quest.description)]
				)
		var answers: String = "Answers: " + ", ".join(PackedStringArray(quests))
		var lines: Array[String] = WindowText.wrap(answers, _width)
		answers_label.text = "\n".join(PackedStringArray(lines))
		answers_label.size = Vector2(_width, lines.size() * UiText.LINE_HEIGHT)
		answers_label.visible = not quests.is_empty()
		_lay()

	## Shows the card as learned (bone, what it does, the slot owned) or to come (faint, its
	## level, the slot locked).
	func show_learned(has: bool) -> void:
		if has == learned:
			return
		learned = has
		_lay()

	## Words what the skill does or the level it comes at, and lays the card out to them.
	func _lay() -> void:
		var text: String = "Comes at level %d" % level
		if learned:
			text = skill.description + "."
		var lines: Array[String] = WindowText.wrap(text, _width)
		text_label.text = "\n".join(PackedStringArray(lines))
		text_label.size = Vector2(_width, lines.size() * UiText.LINE_HEIGHT)
		answers_label.position = Vector2(_words_x, text_label.position.y + text_label.size.y)
		var bottom: float = answers_label.position.y
		if answers_label.visible:
			bottom += answers_label.size.y
		slot.show_state(UiIcon.State.OWNED if learned else UiIcon.State.LOCKED)
		level_label.visible = not learned
		var low: float = level_label.position.y + level_label.size.y if not learned else slot.size.y
		size = Vector2(_words_x + _width, maxf(bottom, low))
		var dim: StringName = DIM
		WindowText.set_colour(name_label, UiColours.BONE if learned else dim)
		WindowText.set_colour(text_label, UiColours.BONE if learned else dim)
		WindowText.set_colour(answers_label, UiColours.SOFT if learned else dim)
