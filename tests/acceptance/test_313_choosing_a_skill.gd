extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 313, choosing a skill: the Hero page's Skills section shows the five skills in a row, a
## click gives the hero another, one card tells of the one held, and a last line names what
## nobody going down carries.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
## The eight classes, four to a party.
const PARTIES: Array[Array] = [
	[&"knight", &"rogue", &"mage", &"cleric"],
	[&"ranger", &"tinker", &"witch_doctor", &"bard"],
]
## The side of a slot, in UI pixels.
const SLOT: Vector2 = Vector2(28, 28)

# --- Helpers -------------------------------------------------------------------


## A main of the classes of [param party], in the order they stand.
func _main_with(party: Array, room: Vector2i) -> Main:
	var ids: Array[StringName] = []
	ids.assign(party)
	return _party_of(ids, room)


## The slot of [param skill] in [param shown]'s row, found by its place among the skills.
static func _slot(shown: HeroWindow, skill: StringName) -> UiIcon:
	return shown.skills.slots[Content.microskill_ids().find(skill)]


## [param label]'s words with its wrapping taken out.
static func _words(label: Label) -> String:
	return label.text.replace("\n", " ")


## The skills whose slots [param shown] shows as held.
static func _held_on(shown: HeroWindow) -> Array[StringName]:
	var held: Array[StringName] = []
	for id: StringName in Content.microskill_ids():
		if _slot(shown, id).state() == UiIcon.State.OWNED:
			held.append(id)
	return held


## The mouse rested on [param control] of [param main], and the tip that shows there.
func _tip_over(main: Main, control: Control) -> UiTip:
	var tip: UiTip = main.ui.tip
	mouse_move(main.ui.ui_to_world(control.get_global_rect().get_center()))
	tip.advance(UiTip.DELAY)
	tip.advance(UiTip.FADE_SECONDS)
	assert_eq(tip.hovered(), control, "the mouse is over it")
	assert_true(tip.visible, "its tip shows")
	return tip


## Who holds [param skill], as the tip of its slot in [param shown] says.
func _held_by_tip(main: Main, shown: HeroWindow, skill: StringName) -> String:
	return main.ui.tip.card_for(_slot(shown, skill)).stand


## Every word on [param tip], a line a part.
func _said(tip: UiTip) -> String:
	var parts: PackedStringArray = []
	for label: Label in _shown_labels(tip):
		parts.append(_words(label))
	return "\n".join(parts)


# --- R1 ------------------------------------------------------------------------


func test_r1_five_skills_in_a_row() -> void:
	var main: Main = _main(ROOM_LARGE)
	var ids: Array[StringName] = Content.microskill_ids()
	assert_eq(ids.size(), 5, "setup: five skills")
	for class_id: StringName in CLASSES:
		var hero: Hero = _hero(main, class_id)
		var natural: StringName = hero.def().natural_skill()
		var shown: HeroWindow = _open(main, hero, HeroWindow.Page.HERO)
		for held: StringName in [natural, ids[(ids.find(natural) + 1) % 5]]:
			main.simulation.set_skill(hero.id, held)
			main.hud.advance(STEP)
			var what: String = "%s holding %s" % [class_id, held]
			assert_eq(shown.skills.slots.size(), 5, "%s: five slots" % what)
			if shown.skills.slots.size() != 5:
				return
			for i: int in 5:
				_check_slot(shown, i, hero, what)
			await _check_mark(shown, ids.find(natural), hero, what)
		shown.close()


## Slot [param i] of [param shown]: its skill, its place, and how it stands for [param hero].
func _check_slot(shown: HeroWindow, i: int, hero: Hero, what: String) -> void:
	var id: StringName = Content.microskill_ids()[i]
	var slot: UiIcon = shown.skills.slots[i]
	var named: String = "%s: %s" % [what, id]
	assert_true(slot.is_visible_in_tree(), "%s shows" % named)
	assert_eq(slot.size, SLOT, "%s: 28 by 28" % named)
	assert_eq(slot.picture_rect.texture, UiIcon.picture(id), "%s: its picture" % named)
	if i > 0:
		var before: Rect2 = shown.skills.slots[i - 1].get_global_rect()
		assert_gt(slot.global_position.x, before.end.x, "%s: right of the last" % named)
		assert_eq(slot.global_position.y, before.position.y, "%s: in one row" % named)
	var light: Color = slot.picture_rect.modulate
	if id == hero.skill:
		assert_eq(slot.state(), UiIcon.State.OWNED, "%s: held, owned" % named)
		assert_eq(slot.frame_colour(), ClassTint.of(hero), "%s: in the class's colour" % named)
		assert_eq(light, Color.WHITE, "%s: whole" % named)
	else:
		assert_eq(slot.state(), UiIcon.State.CHOICE, "%s: there to pick" % named)
		assert_ne(slot.frame_colour(), ClassTint.of(hero), "%s: not framed as held" % named)
		assert_lt(light.v, 1.0, "%s: dimmer" % named)
		assert_gt(light.v, UiIcon.LOCKED_TINT.v, "%s: brighter than a locked one" % named)
		assert_false(slot.has_lock(), "%s: no padlock" % named)


## The one mark painted under the row's slots stands under slot [param at], in the class's colour.
func _check_mark(shown: HeroWindow, at: int, hero: Hero, what: String) -> void:
	shown.skills.row.queue_redraw()
	await _frames()
	var painted: Array[Array] = shown.skills.row.painted
	assert_gt(painted.size(), 0, "%s: a mark" % what)
	var slot: UiIcon = shown.skills.slots[at]
	for stroke: Array in painted:
		var rect: Rect2 = stroke[0]
		assert_gte(rect.position.y, slot.position.y + slot.size.y, "%s: under the slot" % what)
		assert_gte(rect.position.x, slot.position.x, "%s: the natural one's" % what)
		assert_lte(rect.end.x, slot.position.x + slot.size.x, "%s: and no other's" % what)
		assert_eq(stroke[1] as Color, UiColours.colour(ClassTint.of(hero)), "%s: its colour" % what)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_click_chooses() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	var knight: Hero = _hero(main, &"knight")
	var rogue: Hero = _hero(main, &"rogue")
	main.hud.hero_windows.open(rogue.id, HeroWindow.Page.HERO)
	main.hud.hero_windows.open(knight.id, HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	await _frames()
	var shown: HeroWindow = _window(main, knight)
	var other: HeroWindow = _window(main, rogue)
	assert_eq(shown.skills.slots.size(), 5, "setup: five slots")
	if shown.skills.slots.size() != 5:
		return
	assert_eq(_words(other.skills.nobody_label), "", "setup: each a skill of their own")
	var slot: UiIcon = _slot(shown, &"trapspotter")
	var rest: Vector2 = slot.scale
	_click_on(main, slot)
	assert_eq(knight.skill, &"trapspotter", "the simulation has it at once")
	main.hud.advance(STEP)
	assert_eq(_held_on(shown), [&"trapspotter"] as Array[StringName], "the row")
	assert_eq(shown.skills.cards[0].name_label.text, "Trapspotter", "the card")
	assert_eq(_held_by_tip(main, other, &"trapspotter"), "Held by the Knight", "the other window")
	# The pop: bigger, then at rest within a fifth of a second or so.
	assert_gt(slot.scale.x, rest.x, "the slot answers with a pop")
	for i: int in 15:
		main.hud.advance(STEP)
	assert_eq(slot.scale, rest, "short")

	# The held slot: nothing.
	var told: Array[SimEvent] = _of_kind(run_ticks(sim, 1), SimEvent.Kind.SKILL_CHOSEN)
	assert_eq(told.size(), 1, "setup: the first choice was told")
	_click(main, slot)
	assert_eq(knight.skill, &"trapspotter", "still held")
	assert_eq(slot.scale, rest, "no pop")
	told = _of_kind(run_ticks(sim, 1), SimEvent.Kind.SKILL_CHOSEN)
	assert_eq(told.size(), 0, "and nothing asked of the simulation")

	# Whatever the hero is at.
	step_until(
		sim, func() -> bool: return sim.expedition.state == Expedition.State.FIGHTING, LIMIT_TICKS
	)
	main.hud.advance(STEP)
	_click(main, _slot(shown, &"mender"))
	assert_eq(knight.skill, &"mender", "while fighting")
	sim.expedition.state = Expedition.State.WORKING
	_click_on(main, _slot(shown, &"runereader"))
	assert_eq(knight.skill, &"runereader", "while working")
	knight.health = 0
	_click_on(main, _slot(shown, &"lockpicker"))
	assert_eq(knight.skill, &"lockpicker", "fallen")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_card_says_how_the_hero_stands() -> void:
	assert_eq(QuestWork.NATURAL_SHARE, 0.25, "setup: a quarter")
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, &"knight")
	raise(knight, knight.def().skill_level())
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.HERO)
	assert_eq(shown.skills.cards.size(), 1, "one card")
	var card: HeroSkillsTab.Card = shown.skills.cards[0]
	assert_eq(card.name_label.text, "Strongarm", "its name")
	assert_eq(card.name_label.get_theme_font(&"font"), UiText.font(true), "in bold")
	assert_eq(_words(card.text_label), "Forces what is stuck.", "what it does")
	assert_eq(
		_words(card.answers_label),
		(
			"Answers: Stuck Door (a door swollen shut, with a store room behind it), "
			+ "Rubble (a fall of stones across the way)"
		),
		"its quests and its gate"
	)
	_says(card.stand_label, "Natural to the Knight: a quarter quicker", &"soft", "a natural")
	assert_false(card.level_label.is_visible_in_tree(), "learned: no level")
	for above: Label in [card.name_label, card.text_label, card.answers_label]:
		assert_lt(above.position.y, card.stand_label.position.y, "the last line")
	assert_eq(HeroSkillsTab.share_words(0.4), "40%", "another share says itself")

	main.simulation.set_skill(knight.id, &"mender")
	main.hud.advance(STEP)
	assert_eq(_words(card.answers_label).count("("), 1, "a skill with a quest and no gate")
	_says(card.stand_label, "The Knight's natural skill is Strongarm", &"soft", "another")

	_abilities_follow(shown.hero_page, "learned")

	# Below the learning level.
	set_level_keeping_health(knight, knight.def().skill_level() - 1)
	main.hud.advance(STEP)
	assert_true(card.level_label.is_visible_in_tree(), "to come: a line says so")
	assert_eq(card.level_label.text, "From level 3", "the class's level")
	for label: Label in [card.name_label, card.text_label, card.answers_label, card.stand_label]:
		assert_true(label.is_visible_in_tree(), "still told: %s" % label.name)
		assert_eq(_colour(label), UiColours.colour(HeroSkillsTab.DIM), "faint: %s" % label.name)
	_abilities_follow(shown.hero_page, "to come, a line taller")


## The abilities of [param page] start a section's gap under its skills, whatever their height.
func _abilities_follow(page: HeroPage, what: String) -> void:
	var foot: float = page.skills.position.y + page.skills.size.y
	assert_eq(page.actions.position.y, foot + HeroPage.SECTION_GAP, "%s: right under" % what)


# --- R4 ------------------------------------------------------------------------


func test_r4_what_nobody_carries() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	var knight: Hero = _hero(main, &"knight")
	var rogue: Hero = _hero(main, &"rogue")
	raise_party(sim, 5)  # every hero has learned its skill
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.HERO)
	var line: Label = shown.skills.nobody_label
	assert_eq(line.text, "", "the default party: four skills, nobody to spare")
	sim.set_skill(rogue.id, &"mender")
	main.hud.advance(STEP)
	assert_eq(line.text, "Nobody carries: Lockpicker, Trapspotter", "two heroes on one skill")
	assert_true(line.is_visible_in_tree(), "shown")
	var tone: Color = _colour(line)
	for label: Label in _shown_labels(shown.skills):
		if label != line:
			assert_ne(_colour(label), tone, "the one line in its tone: %s" % label.text)
			var foot: float = label.get_global_rect().end.y
			assert_lte(foot, line.global_position.y, "the last line")
	sim.set_skill(rogue.id, &"trapspotter")
	main.hud.advance(STEP)
	assert_eq(line.text, "", "each on their own again")
	for hero: Hero in sim.party.heroes:
		sim.set_skill(hero.id, &"mender")
	main.hud.advance(STEP)
	assert_eq(
		line.text, "Nobody carries: Lockpicker, Runereader, Strongarm, Trapspotter", "all on one"
	)


# --- R5 ------------------------------------------------------------------------


func test_r5_a_slot_says_what_it_is() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, &"knight")
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.HERO)
	await _frames()
	assert_eq(shown.skills.slots.size(), 5, "setup: five slots")
	if shown.skills.slots.size() != 5:
		return
	var tip: UiTip = _tip_over(main, _slot(shown, &"strongarm"))
	var said: String = _said(tip)
	for line: String in ["Strongarm", "Forces what is stuck.", "Stuck Door", "Rubble"]:
		assert_true(said.contains(line), "held: %s in %s" % [line, said])
	assert_true(said.contains("Held by the Knight"), "who holds it: %s" % said)
	assert_false(said.contains("Click"), "nothing to click for: %s" % said)

	said = _said(_tip_over(main, _slot(shown, &"lockpicker")))
	for line: String in [
		"Lockpicker",
		"Opens locks.",
		"Locked Chest",
		"Locked Gate",
		"Held by the Rogue",
		"Click to make the Knight a Lockpicker"
	]:
		assert_true(said.contains(line), "another's: %s in %s" % [line, said])

	said = _said(_tip_over(main, _slot(shown, &"trapspotter")))
	for line: String in [
		"Trapspotter",
		"Sees a trap before it sees you.",
		"Tripwire",
		"Hidden Crack",
		"Nobody carries it",
		"Click to make the Knight a Trapspotter"
	]:
		assert_true(said.contains(line), "nobody's: %s in %s" % [line, said])
	assert_false(said.contains("Held by"), "and nobody named: %s" % said)

	# Two holders, and the tip still open as the choice is made.
	_click(main, _slot(shown, &"lockpicker"))
	said = _said(_tip_over(main, _slot(shown, &"lockpicker")))
	assert_true(said.contains("Held by the Knight and the Rogue"), "both: %s" % said)
	assert_false(said.contains("Click"), "held now: %s" % said)


func test_r5_a_tip_is_worded_once() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, &"knight")
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.HERO)
	var slot: UiIcon = _slot(shown, &"trapspotter")
	var first: UiTip.Card = main.ui.tip.card_for(slot)
	main.hud.advance(STEP)
	assert_same(main.ui.tip.card_for(slot), first, "the same card while nobody changes skill")
	main.simulation.set_skill(_hero(main, &"mage").id, &"trapspotter")
	main.hud.advance(STEP)
	assert_eq(main.ui.tip.card_for(slot).stand, "Held by the Mage", "worded again on a change")


func test_r4_r5_the_bench_does_not_count() -> void:
	var simulation := Simulation.new(1)
	var ranger := Hero.new(10, Content.hero_class(&"ranger"))
	simulation.party.bench.append(ranger)
	simulation.party.artifacts.append(&"ranger")
	var main: Main = _main_of(simulation, ROOM_LARGE)
	assert_eq(main.simulation.party.bench.size(), 1, "setup: one at Camp")
	assert_eq(main.simulation.party.bench[0].skill, &"trapspotter", "setup: holding the fifth")
	var benched: int = main.simulation.party.bench[0].id
	main.hud.hero_windows.open_hero(benched)
	main.hud.advance(STEP)
	var shown: HeroWindow = main.hud.hero_windows.window_of(benched)
	assert_eq(_held_on(shown), [&"trapspotter"] as Array[StringName], "its own window: held")
	assert_eq(shown.skills.nobody_label.text, "", "four going down, each on their own")
	raise_party(main.simulation, 5)
	main.simulation.set_skill(_hero(main, &"rogue").id, &"mender")
	main.hud.advance(STEP)
	assert_eq(
		shown.skills.nobody_label.text,
		"Nobody carries: Lockpicker, Trapspotter",
		"nobody going down"
	)
	var tip: UiTip.Card = main.ui.tip.card_for(_slot(shown, &"trapspotter"))
	assert_eq(tip.stand, "Nobody carries it", "the tip too")
	assert_eq(tip.note, "", "and nothing to click for")


# --- R6 ------------------------------------------------------------------------


func test_r6_it_fits() -> void:
	for room: Vector2i in ROOMS:
		for party: Array in PARTIES:
			var main: Main = _main_with(party, room)
			for hero: Hero in main.simulation.party.heroes:
				var shown: HeroWindow = _open(main, hero, HeroWindow.Page.HERO)
				for level: int in [1, 60]:
					raise(hero, level)
					for skill: StringName in Content.microskill_ids():
						main.simulation.set_skill(hero.id, skill)
						main.hud.advance(STEP)
						var what: String = "%s, %s at %d, %s" % [room, hero.class_id, level, skill]
						_check_page(main, shown, what)
				shown.close()
			main.free()


## Every part of [param shown]'s Hero page is inside the window, whole and clear of the others.
func _check_page(main: Main, shown: HeroWindow, what: String) -> void:
	assert_eq(shown.skills.slots.size(), 5, "%s: five slots" % what)
	assert_false(shown.scrolls(), "%s: whole, with nothing to scroll to" % what)
	_check_fits(main, shown, what)
	var view: Rect2 = shown.scroll.get_global_rect()
	var parts: Array[Rect2] = []
	for slot: UiIcon in shown.skills.slots:
		parts.append(slot.get_global_rect())
	for label: Label in _shown_labels(shown.skills):
		parts.append(_text_rect(label))
	for button: UiButton in shown.hero_page.actions.buttons:
		parts.append(button.get_global_rect())
	for a: int in parts.size():
		assert_true(view.encloses(parts[a]), "%s: part %d %s inside" % [what, a, parts[a]])
		for b: int in range(a + 1, parts.size()):
			assert_false(parts[a].intersects(parts[b]), "%s: parts %d and %d" % [what, a, b])
