extends CampFixture
## Acceptance test for specs/346-the-heroes-tab-promises-what-is-there/spec.md, R1. Its R2 to R4,
## the instruction of a swap, the promises of an empty bench and the room for a choice, ended with
## the rows of spec 390, whose test holds that everyone at camp fits; R5 is the older suites'.

const TINKER: StringName = &"tinker"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
## Words the price no longer takes on a waiting class's card.
const REMOVED: Array[String] = ["Costs", "and ", "(have", "Recruit"]

# --- Helpers -------------------------------------------------------------------


## Every word that shows under [param node], a line each.
func _words_shown_under(node: Control) -> String:
	var labels: Array[Label] = _shown_labels(node)
	var lines := PackedStringArray()
	for label: Label in labels:
		if label.is_visible_in_tree():
			lines.append(label.text)
	return "\n".join(lines)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_recruits_price_is_its_button() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _heroes_on(room, [], [TINKER])
		var sim: Simulation = main.simulation
		var def: HeroClassDef = Content.hero_class(TINKER)
		var card: RosterCard = main.hud.shop.heroes.recruit_cards[0]
		sim.party.gold = def.recruit_gold
		sim.party.set_resource(def.recruit_resource, 12)
		await _play_still(main)
		var price: PriceButton = card.find_children("*", "UiButton", true, false)[0] as PriceButton
		assert_not_null(price, "%s: a price button" % room)
		if price == null:
			return
		assert_eq(price, card.recruit_button, "the card's one button")
		assert_eq(card.find_children("*", "UiButton", true, false).size(), 1, "and no other")
		assert_eq(price.text, "800", "the gold's number")
		assert_true(price.coin_drawn.has_area(), "after its coin")
		assert_eq(price.parts.size(), 1, "the resource")
		assert_eq(price.parts[0].id, def.recruit_resource, "its own")
		assert_eq(price.parts[0].words, "12/30", "held of asked")
		assert_eq(price.parts[0].state, PricePart.State.LACKING, "short of it")
		assert_eq(price.parts[0].picture, ResourceIcon.texture(def.recruit_resource), "its picture")
		assert_true(price.parts[0].picture_drawn.has_area(), "drawn")
		assert_true(price.disabled and not price.offers, "off while short")
		assert_eq(
			_camp_tip(main, price)[1],
			"Recruit the Tinker. Needs 18 more Old bones.",
			"why, its tip"
		)
		var ends: float = card.get_global_rect().end.x - price.get_global_rect().end.x
		assert_between(ends, 0.0, 8.0, "%s: the card ends in it" % room)
		assert_true(card.get_global_rect().encloses(price.get_global_rect()), "whole on the card")
		# What is held moves: so does the button.
		sim.party.set_resource(def.recruit_resource, 13)
		await _play_still(main)
		assert_eq(price.parts[0].words, "13/30", "one more found")
		var said: String = _words_shown_under(card)
		for word: String in REMOVED:
			assert_false(said.contains(word), "no '%s' on the card: %s" % [word, said])
		assert_eq(card.find_children("*", "CheckMark", true, false).size(), 0, "no tick")
		for word: String in ["Tinker", "Joins at level "]:
			assert_string_contains(said, word)
		_click(main, price)
		_frame(main)
		assert_true(sim.party.bench.is_empty(), "short: a press recruits no one")
		# Short of gold alone: how much of it is held is the bar at the button's foot.
		sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		sim.party.gold = 400
		await _play_still(main)
		assert_true(price.disabled, "short of gold: off")
		assert_eq(price.saved, PriceButton.saved_pixels(400, 800, price.size.x), "half the bar")
		assert_true(price.gold_lacking, "and its number says so")
		sim.party.gold = 600
		await _play_still(main)
		assert_eq(price.saved, PriceButton.saved_pixels(600, 800, price.size.x), "and more")
		sim.party.set_resource(def.recruit_resource, 0)
		await _play_still(main)
		assert_true(price.gold_lacking, "short of both: the gold's number says so")
		assert_eq(price.saved, -1, "with no bar")
		# All of it in hand.
		sim.party.gold = def.recruit_gold
		sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		await _play_still(main)
		assert_false(price.disabled, "on")
		assert_true(price.offers, "offering")
		assert_eq(price.saved, -1, "no bar")
		assert_eq(price.parts[0].words, "30", "all of it held")
		assert_string_starts_with(_camp_tip(main, price)[1], "Recruit the Tinker")
		_click(main, price)
		_frame(main)
		assert_eq(sim.party.bench.size(), 1, "a press recruits")
		assert_eq(sim.party.bench[0].class_id, TINKER, "the Tinker")
		assert_eq(sim.party.gold, 0, "the gold paid")
		assert_eq(sim.party.resource(def.recruit_resource), 0, "and the resource")
		main.free()
