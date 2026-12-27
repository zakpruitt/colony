extends CampFixture
## Acceptance tests for specs/369-the-heroes-tab-leads-to-who-can-join/spec.md, one per
## requirement. R1, R2 and R4, who can join first, the scroll to them and a swap's two names, ended
## with the rows of spec 390; R6 is the older suites', 114, 212, 319, 338, 346 and 356 among them.

const MAGE: StringName = &"mage"
const TINKER: StringName = &"tinker"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const WIKI: String = "res://docs/wiki/heroes.html"

# --- Helpers -------------------------------------------------------------------


## The main scene in [param room] with [param benched] at Camp, the Camp still shut.
func _colony_in(room: Vector2i, benched: Array[StringName]) -> Main:
	var main: Main = _main(room)
	_bench_classes(main.simulation, benched)
	main.simulation.party.artifacts.append_array(benched)
	return main


## The gold tag on [param card], or null while it wears none.
static func _tag_on(card: RosterCard) -> UiBadge:
	for node: Node in card.find_children("*", "", true, false):
		var tag: UiBadge = node as UiBadge
		if tag != null and tag.is_visible_in_tree():
			return tag
	return null


# --- R3 ------------------------------------------------------------------------


func test_r3_a_benched_heros_points_show_on_its_card() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _colony_in(room, [MAGE, TINKER])
		var sim: Simulation = main.simulation
		var tinker: Hero = sim.party.bench[1]
		tinker.level = 1
		tinker.xp = 0
		assert_eq(HeroWindow.unspent(tinker), 0, "setup: the Tinker has none")
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
		var tab: RosterTab = shop.heroes
		var mage: Hero = sim.party.bench[0]
		var points: int = mage.talent_points()
		assert_gt(points, 1, "setup: the Mage has points")
		var card: RosterCard = tab.bench_cards[0]
		var tag: UiBadge = _tag_on(card)
		assert_not_null(tag, "%s: the Mage's tag" % room)
		if tag == null:
			main.free()
			return
		assert_eq(tag.count, HeroWindow.unspent(mage), "%s: its count" % room)
		assert_true(card.get_global_rect().encloses(tag.get_global_rect()), "on its card")
		var name_end: float = (
			card.title_label.get_global_rect().position.x
			+ UiText.width(card.title_label.text, true)
		)
		assert_gte(tag.get_global_rect().position.x, name_end, "clear of its name")
		for button: UiButton in [card.trip_button, card.swap_button]:
			var at: Rect2 = button.get_global_rect()
			assert_false(at.intersects(tag.get_global_rect()), "clear of %s" % button.name)
		var plain: RosterCard = tab.bench_cards[1]
		assert_null(_tag_on(plain), "%s: none to spend, no tag" % room)
		assert_eq(card.size.y, plain.size.y, "the tag makes no card taller")
		for down: RosterCard in tab.field_cards:
			assert_null(_tag_on(down), "one going down wears it on its frame")
		# The tooltips.
		var told: String = "Level 20. %d talent points unspent." % points
		assert_eq(_camp_tip(main, card.title_label)[1], told, "the Mage's tooltip")
		assert_eq(_camp_tip(main, plain.title_label)[1], "Level 1.", "the Tinker's: no points")
		# Past the last talent, paragon points count too, on the tag and in words.
		raise(mage, 80)
		await _play_still(main)
		assert_gt(mage.paragon.points(), 1, "setup: paragon points")
		assert_eq(_tag_on(card).count, HeroWindow.unspent(mage), "both kinds")
		told = (
			"Level 80. %d talent points and %d paragon points unspent."
			% [mage.talent_points(), mage.paragon.points()]
		)
		assert_eq(_camp_tip(main, card.title_label)[1], told, "both kinds told")
		main.free()


func test_r3_the_tag_goes_with_the_last_point() -> void:
	var main: Main = _colony_in(ROOM_SMALL, [MAGE])
	var mage: Hero = main.simulation.party.bench[0]
	mage.level = 80
	mage.xp = Hero.xp_for_level(80)
	mage.set_talents(AbilityTree.nodes(mage.def()))
	assert_eq(mage.talent_points(), 0, "setup: every talent taken")
	var stat: TrainingDef.Stat = TrainingDef.Stat.POWER
	mage.paragon.spend(stat, mage.paragon.points() - 1)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
	var card: RosterCard = shop.heroes.bench_cards[0]
	assert_eq(_tag_on(card).count, 1, "one paragon point left")
	mage.paragon.spend(stat)
	await _play_still(main)
	assert_null(_tag_on(card), "the last one spent with the tab open: no tag")
	assert_eq(_camp_tip(main, card.title_label)[1], "Level 80.", "nor a word of points")
	main.free()


func test_r3_the_tag_pulses_as_a_frames_does() -> void:
	var main: Main = _colony_in(ROOM_SMALL, [MAGE])
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
	var tag: UiBadge = _tag_on(shop.heroes.bench_cards[0])
	assert_not_null(tag, "setup: a tag")
	if tag != null:
		var before: float = tag.pulse()
		await _frames()
		assert_ne(tag.pulse(), before, "its pulse runs while it shows")
	main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_the_wiki_agrees() -> void:
	var wiki: String = FileAccess.get_file_as_string(WIKI)
	for phrase: String in [
		"Goes down after the next fight",
		"gold tag beside its name",
	]:
		assert_true(wiki.contains(phrase), "the wiki says: %s" % phrase)
	for phrase: String in ["at the next rest", "Recruit above.", "Swaps with the"]:
		assert_false(wiki.contains(phrase), "and no longer: %s" % phrase)
