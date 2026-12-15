extends ColonyTest
## Wardrobe's questions about a buy (spec 232): what can be bought, and how much gold is missing.

const VERDIGRIS: StringName = &"knight_verdigris"


func _wardrobe(gold: int) -> Wardrobe:
	var party: Party = Party.new()
	party.gold = gold
	return Wardrobe.new(party)


func test_can_buy_with_the_price_held() -> void:
	var price: int = Content.cosmetic(VERDIGRIS).price
	assert_true(_wardrobe(price).can_buy(VERDIGRIS), "the price held")
	assert_false(_wardrobe(price - 1).can_buy(VERDIGRIS), "a gold short")
	assert_false(_wardrobe(price).can_buy(&"no_such_cosmetic"), "an unknown id")


func test_short_by_is_the_gold_missing() -> void:
	var price: int = Content.cosmetic(VERDIGRIS).price
	assert_eq(_wardrobe(price - 120_000).short_by(VERDIGRIS), 120_000, "what is missing")
	assert_eq(_wardrobe(price * 2).short_by(VERDIGRIS), 0, "nothing when held")
	assert_eq(_wardrobe(0).short_by(&"no_such_cosmetic"), 0, "nothing for an unknown id")


func test_an_owned_cosmetic_is_not_for_sale() -> void:
	var price: int = Content.cosmetic(VERDIGRIS).price
	var wardrobe: Wardrobe = _wardrobe(price * 3)
	wardrobe.buy(VERDIGRIS)
	wardrobe.apply(1)
	assert_true(wardrobe.owns(VERDIGRIS), "setup: bought")
	assert_false(wardrobe.can_buy(VERDIGRIS), "not twice")
	assert_eq(wardrobe.short_by(VERDIGRIS), 0, "nothing missing for one owned")


func test_the_buy_asks_the_same_rule() -> void:
	var price: int = Content.cosmetic(VERDIGRIS).price
	var poor: Wardrobe = _wardrobe(price - 1)
	poor.buy(VERDIGRIS)
	assert_eq(poor.apply(1).size(), 0, "a buy can_buy refuses does nothing")
	assert_false(poor.owns(VERDIGRIS), "and owns nothing")
