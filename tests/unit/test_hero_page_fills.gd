extends ColonyTest
## The Hero page takes the height its window has (HeroPage.fill): the columns run to the foot,
## the ability shortcuts say what each does, and the page gives the height back when asked to.

const WIDTH: float = 720.0


func _page(class_id: StringName) -> HeroPage:
	var sim := Simulation.new(1)
	var hero: Hero = sim.party.heroes[0]
	for each: Hero in sim.party.heroes:
		if each.class_id == class_id:
			hero = each
	var page := HeroPage.new(sim, hero.id, WIDTH)
	add_child_autofree(page)
	return page


func test_the_columns_run_to_the_foot_of_the_room_given() -> void:
	var page: HeroPage = _page(&"knight")
	var needed: float = page.needed
	assert_eq(page.size.y, needed, "with no room given, what it needs")
	page.fill(needed + 60.0)
	assert_eq(page.size.y, needed + 60.0, "as tall as the room")
	assert_eq(page.rule().end.y, page.size.y, "the hairline to its foot")
	assert_eq(page.needed, needed, "what it needs is what it was")
	var foot: float = page.actions.position.y + page.actions.size.y
	assert_eq(foot, page.size.y, "the shortcuts at the foot")
	assert_gte(
		page.actions.position.y, page.skills.position.y + page.skills.size.y, "under the skills"
	)


func test_it_gives_the_height_back() -> void:
	var page: HeroPage = _page(&"knight")
	var needed: float = page.needed
	page.fill(needed + 120.0)
	page.fill(needed + 10.0)
	assert_eq(page.size.y, needed + 10.0, "shorter again")
	page.fill(needed - 50.0)
	assert_eq(page.size.y, needed, "and never under what it needs")


func test_shortcuts_with_room_say_what_each_ability_does() -> void:
	var page: HeroPage = _page(&"knight")
	page.actions.stretch(page.actions.least())
	for tale: Label in page.actions._tales:
		assert_false(tale.visible, "no room: no description")
	page.fill(page.needed + 60.0)
	for i: int in page.actions.buttons.size():
		var tale: Label = page.actions._tales[i]
		var button: UiButton = page.actions.buttons[i]
		assert_true(tale.visible, "room: the description shows")
		assert_ne(tale.text, "", "and says something")
		assert_lte(tale.position.y + tale.size.y, button.size.y, "inside its slot")
		for line: String in tale.text.split("\n"):
			assert_lte(
				float(UiText.width(line)), button.size.x - tale.position.x, "within its width"
			)


func test_the_shortcuts_stand_two_to_a_row() -> void:
	var page: HeroPage = _page(&"rogue")
	var buttons: Array[UiButton] = page.actions.buttons
	page.fill(page.needed + 120.0)
	assert_eq(buttons[0].position.y, buttons[1].position.y, "two to a row")
	assert_gt(buttons[2].position.y, buttons[0].position.y, "and two rows")
	assert_eq(page.actions.position.y + page.actions.size.y, page.size.y, "down to the foot")


func test_another_skill_moves_nothing_on_the_page() -> void:
	var page: HeroPage = _page(&"knight")
	page.fill(page.needed + 120.0)
	page.refresh(0.0)
	var card: HeroSkillsTab.Card = page.skills.cards[0]
	var tall: float = page.skills.size.y
	var card_tall: float = card.size.y
	for id: StringName in Content.microskill_ids():
		page._hero.skill = id
		page.refresh(0.0)
		assert_eq(card.skill.id, id, "the card shows %s" % id)
		assert_eq(page.skills.cards, [card] as Array[HeroSkillsTab.Card], "the same card")
		assert_eq(page.skills.size.y, tall, "%s: as tall as any other" % id)
		assert_eq(card.size.y, card_tall, "%s: its card too" % id)
