class_name HeroSkillsTab
extends Control
## The Hero page's Skills section ([HeroPage]): the five skills in a row ([HeroSkillRow]), where
## a click gives the hero another; under it a [HeroSkillsTab.Card] for the one it holds, which
## says what it does, the party's rank and practice at it ([SkillRanks]), what it answers and
## how the hero stands with it; and last the skills nobody going down holds, while one of the
## heroes could take one up with none left out ([method SkillGoals.doubled]). Everything is read
## from the simulation at each [method refresh], so a skill chosen in another window shows here
## too. The section is as tall whichever skill is held.

## UI pixels between the row and the card, and between the card and the last line.
const ROW_GAP: float = 6.0
const LAST_GAP: float = 4.0
## The colour of a skill still to come: readable, but plainly not in play.
const DIM: StringName = UiColours.FAINT
## The colour of what the party goes without, which nothing else in the section has.
const WARN: StringName = UiColours.GOLD

## The card of the skill held; empty for a hero the colony does not have.
var cards: Array[Card] = []
## The five skills' slots, in [method Content.microskill_ids]' order.
var slots: Array[UiIcon] = []
var row: HeroSkillRow
## [code]Nobody carries: Trapspotter[/code]; empty while no skill is doubled.
var nobody_label: Label

var _simulation: Simulation
var _hero_id: int = -1
var _ids: Array[StringName] = Content.microskill_ids()
## Which skills are held by a hero going down, a bit each in [member _ids]' order, as last
## worded; -1 before the first time.
var _carried: int = -1
## One number for the heroes' levels, which say who has learned the skill it holds, as last worded.
var _levels: int = -1
## What each skill answers.
var _answers: Dictionary[StringName, String] = {}
## The slots' tooltips as last asked for (null: not yet), and who held what as they were worded:
## a tooltip is asked for every frame it shows.
var _tips: Array[UiTip.Card] = []
var _held_by: int = -1
## One number for the party's practice at every skill, as last shown; -1 before the first time.
var _practised: int = -1


## The section of hero [param hero_id], [param width] UI pixels wide; [param tips] gives the
## slots their tooltips (none with null).
func _init(simulation: Simulation, hero_id: int, width: float, tips: UiTip = null) -> void:
	name = "Skills"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simulation = simulation
	_hero_id = hero_id
	size = Vector2(width, 0)
	var hero: Hero = simulation.party.hero(hero_id)
	var skill: MicroskillDef = Content.microskill(hero.skill) if hero != null else null
	if skill != null:
		row = HeroSkillRow.new(ClassTint.of(hero), hero.def().natural_skill())
		row.picked.connect(_on_picked)
		add_child(row)
		slots = row.slots
		_tips.resize(slots.size())
		for i: int in slots.size():
			_answers[_ids[i]] = answers(Content.microskill(_ids[i]))
			if tips != null:
				tips.attach_card(slots[i], _tip.bind(i))
		var card := Card.new(skill, hero.def(), width, _answers)
		card.position.y = HeroSkillRow.HEIGHT + ROW_GAP
		add_child(card)
		cards.append(card)
		nobody_label = WindowText.label("Nobody", "", WARN)
		add_child(nobody_label)
	refresh()


## Brings the row, the card and the last line up to date with what the heroes hold, and runs a
## chosen slot's pop on by [param delta] seconds.
func refresh(delta: float = 0.0) -> void:
	var hero: Hero = _simulation.party.hero(_hero_id) if _simulation != null else null
	if hero == null or cards.is_empty():
		return
	row.show_held(hero.skill)
	row.advance(delta)
	var card: Card = cards[0]
	if card.skill.id != hero.skill:
		card.show_skill(Content.microskill(hero.skill))
	card.show_learned(hero.level >= card.level)
	var skills: SkillRanks = _simulation.party.skills
	card.show_practice(skills)
	var practised: int = 0
	for id: StringName in _ids:
		practised = practised * 1009 + skills.practice(id)
	if practised != _practised:
		_practised = practised
		row.show_ranks(skills)
		_tips.fill(null)
	var carried: int = 0
	var levels: int = 0
	var held_by: int = _ids.find(hero.skill)
	for each: Hero in _simulation.party.heroes:
		var at: int = _ids.find(each.skill)
		carried |= 1 << at
		levels = levels * 1009 + each.level
		held_by = held_by * 1009 + each.id * _ids.size() + at  # one number for who holds what
	if held_by != _held_by or levels != _levels:
		_carried = carried
		_levels = levels
		WindowText.set_text(nobody_label, _nobody_words())
	if held_by != _held_by:
		_held_by = held_by
		_tips.fill(null)
	var last: float = card.position.y + card.size.y + LAST_GAP
	if nobody_label.position.y == last:
		return
	nobody_label.position.y = last
	# The least first: a control may not be made smaller than the least it had.
	custom_minimum_size = Vector2(size.x, last + UiText.LINE_HEIGHT)
	size = custom_minimum_size


## The slot of [param skill], or null.
func slot_of(skill: StringName) -> UiIcon:
	var at: int = _ids.find(skill)
	return slots[at] if at >= 0 and at < slots.size() else null


## What the card shows as text: [code]Lockpicker: Opens locks[/code] once learned,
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


## What [param skill] is asked for by: each quest and each gate, with what it is.
static func answers(skill: MicroskillDef) -> String:
	var jobs: Array[JobDef] = []
	for id: StringName in Content.quest_ids():
		jobs.append(Content.quest(id))
	for id: StringName in Content.gate_ids():
		jobs.append(Content.gate(id))
	var told: PackedStringArray = []
	for job: JobDef in jobs:
		if job.microskill == skill.id:
			told.append("%s (%s)" % [job.display_name, UiFormat.lower_first(job.description)])
	return "Answers: " + ", ".join(told)


## [param share] in words: [code]a quarter[/code] for 0.25, any other as [code]40%[/code].
static func share_words(share: float) -> String:
	return "a quarter" if is_equal_approx(share, 0.25) else "%d%%" % roundi(share * 100.0)


func _on_picked(skill: StringName) -> void:
	_simulation.set_skill(_hero_id, skill)


## The skills no hero going down holds, learned or not; "" while no skill is doubled.
func _nobody_words() -> String:
	if not SkillGoals.doubled(_simulation.party):
		return ""
	var missing: PackedStringArray = []
	for i: int in _ids.size():
		if not _carried & (1 << i):
			missing.append(Content.microskill(_ids[i]).display_name)
	return "Nobody carries: " + ", ".join(missing) if not missing.is_empty() else ""


## The card shown over slot [param i], worded again only once who holds what, or the party's
## practice, has changed.
func _tip(i: int) -> UiTip.Card:
	if _tips[i] == null:
		_tips[i] = _tip_words(Content.microskill(_ids[i]))
	return _tips[i]


func _tip_words(skill: MicroskillDef) -> UiTip.Card:
	var card := UiTip.Card.new()
	card.picture_id = skill.id
	card.title = skill.display_name
	card.kind = "%s.\n%s" % [skill.description, _rank_words(skill.id)]
	card.body = _answers[skill.id]
	var holders: PackedStringArray = []
	for each: Hero in _simulation.party.heroes:
		if each.skill == skill.id:
			holders.append("the " + each.def().display_name)
	card.stand = "Nobody carries it"
	card.stand_colour = WARN
	if not holders.is_empty():
		var last: String = holders[-1]
		holders.resize(holders.size() - 1)
		var before: String = ", ".join(holders) + " and " if not holders.is_empty() else ""
		card.stand = "Held by %s%s" % [before, last]
		card.stand_colour = UiColours.BONE
	var hero: Hero = _simulation.party.hero(_hero_id)
	if hero != null and hero.skill != skill.id:
		var named: Array[String] = [hero.def().display_name, skill.display_name]
		card.note = "Click to make the %s a %s" % named
	return card


## The party's rank at skill [param id] as a slot's tip tells it: its name, and the practice the
## next still wants with what that one will give.
func _rank_words(id: StringName) -> String:
	var skills: SkillRanks = _simulation.party.skills
	var rank: int = skills.rank(id)
	var named: String = "Rank %d, %s" % [rank, RankWords.name_of(rank)]
	if rank >= SkillRanks.TOP:
		return named + ", the last"
	var left: int = skills.next_at(id) - skills.practice(id)
	return (
		"%s\n%d more practice for %s:\n%s"
		% [named, left, RankWords.name_of(rank + 1), RankWords.gives(rank + 1)]
	)


## The held skill's card. On its first line its name in bold, a dot, the party's rank at it, what
## it does, and the level it is learned at while it is still to come ([code]From level 3[/code]);
## then a bar of the practice from this rank to the next with its count and what the rank gives;
## what it answers; and how the hero stands with it. All but the level is
## [constant DIM] while it is to come. It leaves room for the longest answers of any skill.
class Card:
	extends Control

	## UI pixels between the name and what the skill does.
	const NAME_GAP: float = 8.0
	## The dot between the name and the rank, and the pixels either side of it.
	const DOT: Vector2 = Vector2(2, 2)
	const DOT_GAP: float = 4.0
	## The practice's bar, and the pixels between it, its count and what the rank gives.
	const BAR: Vector2 = Vector2(72, 6)
	const BAR_GAP: float = 6.0
	const GIVES_GAP: float = 10.0
	## What the first rank says in place of what it gives.
	const FIRST_WORDS: String = "Grows with every quest and gate"

	## The microskill shown, and the level the hero learns it at.
	var skill: MicroskillDef
	var level: int = 0
	## True when the hero has it.
	var learned: bool = false
	var name_label: Label
	var text_label: Label
	## The rank's name, after the skill's ([code]Adept[/code]).
	var rank_label: Label = WindowText.label("Rank", "", UiColours.SOFT)
	## The practice from this rank to the next, and its count ([code]7 / 30[/code]) or, full,
	## [code]Master[/code].
	var bar: UiBar = UiBar.new(UiColours.GOLD)
	var count_label: Label = WindowText.label("Count", "", UiColours.SOFT)
	## What the rank gives now.
	var gives_label: Label = WindowText.label("Gives", "", UiColours.SOFT)
	## [code]From level 3[/code], while the microskill is still to come.
	var level_label: Label
	var answers_label: Label
	## [code]Natural to the Knight: a quarter quicker[/code], or which skill is.
	var stand_label: Label

	var _def: HeroClassDef
	## What each skill answers, wrapped to the card, and the most lines any takes.
	var _answers: Dictionary[StringName, String] = {}
	var _most_lines: int = 0
	## The practice last shown; -1 before the first time and after a change of skill.
	var _practice: int = -1
	## The room kept for the widest count, so what the rank gives stands still as it grows.
	var _count_room: float = 0.0

	## The card of [param shown] for a hero of [param def], [param width] UI pixels wide;
	## [param answers] says what each skill answers.
	func _init(
		shown: MicroskillDef,
		def: HeroClassDef,
		width: float,
		answers: Dictionary[StringName, String]
	) -> void:
		_def = def
		level = def.skill_level()
		name = "Card"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size.x = width
		for id: StringName in answers:
			var lines: Array[String] = WindowText.wrap(answers[id], width)
			_answers[id] = "\n".join(PackedStringArray(lines))
			_most_lines = maxi(_most_lines, lines.size())
		name_label = WindowText.label("Name", "", UiColours.BONE, true)
		text_label = WindowText.label("Text", "", UiColours.BONE)
		level_label = WindowText.label("Level", "From level %d" % level, UiColours.SOFT)
		answers_label = WindowText.label("Answers", "", UiColours.SOFT)
		stand_label = WindowText.label("Stand", "", UiColours.SOFT)
		for label: Label in [name_label, text_label, level_label, answers_label, stand_label]:
			add_child(label)
		for part: Control in [rank_label, bar, count_label, gives_label]:
			add_child(part)
		bar.size = BAR
		var from: int = 0
		for at: int in SkillRanks.RANK_AT:
			var widest: String = "%d / %d" % [at - from, at - from]
			_count_room = maxf(_count_room, UiText.width(widest))
			from = at
		show_skill(shown)

	## The dot between the skill's name and the rank's, in the card's pixels.
	func dot() -> Rect2:
		var at: float = ceilf(WindowText.ink(name_label)) + DOT_GAP
		return Rect2(Vector2(at, floorf((UiText.LINE_HEIGHT - DOT.y) / 2.0)), DOT)

	## Makes this the card of [param shown], and leaves whether it is learned alone.
	func show_skill(shown: MicroskillDef) -> void:
		skill = shown
		_practice = -1
		WindowText.set_text(name_label, shown.display_name)
		WindowText.set_text(text_label, shown.description + ".")
		WindowText.set_text(answers_label, _answers[shown.id])
		var stand: String = (
			"Natural to the %s: %s quicker"
			% [_def.display_name, HeroSkillsTab.share_words(QuestWork.NATURAL_SHARE)]
		)
		if shown.id != _def.natural_skill():
			var natural: MicroskillDef = Content.microskill(_def.natural_skill())
			stand = "The %s's natural skill is %s" % [_def.display_name, natural.display_name]
		WindowText.set_text(stand_label, stand)
		_lay()

	## Shows the party's rank and practice at the skill in [param skills].
	func show_practice(skills: SkillRanks) -> void:
		var now: int = skills.practice(skill.id)
		if now == _practice:
			return
		_practice = now
		var rank: int = skills.rank(skill.id)
		var come: Vector2i = RankWords.progress(skills, skill.id)
		WindowText.set_text(rank_label, RankWords.name_of(rank))
		if come.y > 0:
			bar.fraction = float(come.x) / come.y
			WindowText.set_text(count_label, "%d / %d" % [come.x, come.y])
		else:
			bar.fraction = 1.0
			WindowText.set_text(count_label, RankWords.name_of(rank))
		var said: String = "Rank %d: %s" % [rank, RankWords.gives(rank)]
		WindowText.set_text(gives_label, said if rank > 1 else FIRST_WORDS)
		_lay()

	## Shows the card as learned or to come.
	func show_learned(has: bool) -> void:
		if has == learned:
			return
		learned = has
		_lay()

	## Lays the lines out one under another, in the colours of a skill learned or to come.
	func _lay() -> void:
		rank_label.position.x = dot().end.x + DOT_GAP
		text_label.position.x = _after(rank_label) + NAME_GAP
		level_label.visible = not learned
		level_label.position.x = _after(text_label) + NAME_GAP
		var line: float = UiText.LINE_HEIGHT
		bar.position = Vector2(0, line + floorf((line - BAR.y) / 2.0))
		count_label.position = Vector2(BAR.x + BAR_GAP, line)
		gives_label.position = Vector2(count_label.position.x + _count_room + GIVES_GAP, line)
		answers_label.position.y = line * 2
		stand_label.position.y = answers_label.position.y + answers_label.size.y
		size.y = answers_label.position.y + (_most_lines + 1) * UiText.LINE_HEIGHT
		WindowText.set_colour(name_label, UiColours.BONE if learned else DIM)
		WindowText.set_colour(text_label, UiColours.BONE if learned else DIM)
		WindowText.set_colour(answers_label, UiColours.SOFT if learned else DIM)
		for label: Label in [rank_label, count_label, gives_label, stand_label] as Array[Label]:
			WindowText.set_colour(label, UiColours.SOFT if learned else DIM)
		bar.fill = UiColours.GOLD if learned else DIM
		queue_redraw()

	## Where [param label]'s ink ends, in the card's pixels.
	static func _after(label: Label) -> float:
		return label.position.x + ceilf(WindowText.ink(label))

	func _draw() -> void:
		draw_rect(dot(), UiColours.colour(UiColours.SOFT if learned else DIM))
