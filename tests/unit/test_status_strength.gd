extends HudFixture
## The strength the screen gives a status is the one its ability has in the fight, so a ward wears
## as the shield does: a charm's at the rank worn, not only a class's ability's.

const CHARM: StringName = &"mud_heart"
const SHIELDED: AbilityEffect.Status = AbilityEffect.Status.SHIELDED


func test_a_charms_shield_is_known_at_the_rank_worn() -> void:
	_sim = Simulation.new(1)
	for i: int in CharmDef.finds_for(3):
		_sim.charms.give(CHARM)
	_sim.charms.wear(&"knight", CHARM)
	_build_hud(false)
	var knight: int = -1
	for hero: Hero in _sim.party.heroes:
		if hero.class_id == &"knight":
			knight = hero.id
	_fx.advance(STEP)
	var book: StatusBook = _fx.ability_effects.credit.statuses
	assert_true(_step_until(func() -> bool: return book.find(knight, SHIELDED) != null), "shielded")
	var shown: ShownStatus = book.find(knight, SHIELDED)
	var most: int = _sim.party.hero(knight).max_health()
	var effect: AbilityEffect = Content.charm(CHARM).ability_at(3).effects[0]
	assert_eq(shown.ability_id, CHARM, "by the charm")
	assert_eq(shown.full, roundf(most * effect.amount), "as strong as the rank worn makes it")
