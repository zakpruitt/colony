extends ColonyTest
## AbilityCredit (spec 056): what each blow and heal was, from the events alone and in their order.
## Its examples are abilities no class has now, built in the test ([StandInAbilities]).

const KNIGHT: int = 1
const MAGE: int = 3
const CLERIC: int = 4
const FOE: int = Expedition.FIRST_MONSTER_ID + 1
const OTHER_FOE: int = Expedition.FIRST_MONSTER_ID + 2

## Abilities no class has, built for these tests ([StandInAbilities]).
const STAND_INS: Array[StringName] = [
	&"meteor", &"ignite", &"wildfire", &"prayer", &"shield_bash", &"whirlwind", &"reckless_swing"
]

var _credit: AbilityCredit


func before_all() -> void:
	StandInAbilities.install(STAND_INS)


func after_all() -> void:
	StandInAbilities.remove(STAND_INS)
	super()


func before_each() -> void:
	_credit = AbilityCredit.new()


func _tell(
	kind: SimEvent.Kind,
	tick: int,
	source: int,
	target: int,
	amount: int = 0,
	ability: StringName = &"",
	status: int = -1
) -> void:
	var event := SimEvent.new(kind, tick, source, target, amount)
	event.ability_id = ability
	if status >= 0:
		event.status = status as AbilityEffect.Status
	_credit.observe(event)


func test_an_action_keeps_its_hits_past_a_passive_that_fires_between() -> void:
	_tell(SimEvent.Kind.ABILITY_USED, 10, MAGE, FOE, 0, &"meteor")
	_tell(SimEvent.Kind.HIT, 10, MAGE, FOE, 40)
	assert_eq(_credit.ability_id, &"meteor", "the first receiver")
	_tell(SimEvent.Kind.ABILITY_USED, 10, MAGE, FOE, 0, &"ignite")
	_tell(SimEvent.Kind.STATUS_BEGAN, 10, MAGE, FOE, 30, &"ignite", AbilityEffect.Status.BURNING)
	_tell(SimEvent.Kind.HIT, 10, MAGE, OTHER_FOE, 40)
	assert_eq(_credit.ability_id, &"meteor", "the second, after Ignite fired")


func test_a_passive_that_deals_nothing_is_never_credited_with_damage() -> void:
	_tell(SimEvent.Kind.ATTACK_STARTED, 0, MAGE, FOE, 5)
	_tell(SimEvent.Kind.HIT, 5, MAGE, FOE, 20)
	assert_eq(_credit.ability_id, &"", "the strike")
	_tell(SimEvent.Kind.ABILITY_USED, 5, MAGE, FOE, 0, &"wildfire")
	_tell(
		SimEvent.Kind.STATUS_BEGAN,
		5,
		MAGE,
		OTHER_FOE,
		30,
		&"wildfire",
		AbilityEffect.Status.BURNING
	)
	_tell(SimEvent.Kind.HIT, 5, MAGE, OTHER_FOE, 20)
	assert_ne(_credit.ability_id, &"wildfire", "Wildfire deals nothing itself")
	assert_eq(_credit.label(), AbilityCredit.STRIKES, "a blow begun before")


func test_a_heal_goes_only_to_what_heals() -> void:
	_tell(SimEvent.Kind.ABILITY_USED, 3, MAGE, FOE, 0, &"meteor")
	_tell(SimEvent.Kind.HEALED, 3, MAGE, MAGE, 10)
	assert_eq(_credit.ability_id, &"", "Meteor heals nobody")
	assert_eq(_credit.label(true), AbilityCredit.HEALS, "an ordinary heal")
	_tell(SimEvent.Kind.ABILITY_USED, 4, CLERIC, KNIGHT, 0, &"prayer")
	_tell(SimEvent.Kind.HEALED, 4, CLERIC, KNIGHT, 30)
	assert_eq(_credit.ability_id, &"prayer", "Prayer heals")


func test_a_wind_up_an_action_replaced_is_lost() -> void:
	_tell(SimEvent.Kind.ATTACK_STARTED, 0, KNIGHT, FOE, 4)
	_tell(SimEvent.Kind.ABILITY_STARTED, 1, KNIGHT, FOE, 3, &"shield_bash")
	_tell(SimEvent.Kind.ABILITY_USED, 4, KNIGHT, FOE, 0, &"shield_bash")
	_tell(SimEvent.Kind.HIT, 4, KNIGHT, FOE, 45)
	assert_eq(_credit.ability_id, &"shield_bash", "the action's blow, not the lost strike's")


func test_a_wind_up_a_stun_or_a_death_ended_is_lost() -> void:
	_tell(SimEvent.Kind.ATTACK_STARTED, 0, KNIGHT, FOE, 4)
	_tell(
		SimEvent.Kind.STATUS_BEGAN, 1, FOE, KNIGHT, 20, &"shield_bash", AbilityEffect.Status.STUNNED
	)
	_tell(SimEvent.Kind.ABILITY_USED, 4, KNIGHT, FOE, 0, &"whirlwind")
	_tell(SimEvent.Kind.HIT, 4, KNIGHT, FOE, 30)
	assert_eq(_credit.ability_id, &"whirlwind", "a stun took the strike's wind-up")
	_tell(SimEvent.Kind.ATTACK_STARTED, 10, KNIGHT, FOE, 4)
	_tell(SimEvent.Kind.ATTACK_STARTED, 10, FOE, KNIGHT, 4)
	_tell(SimEvent.Kind.DIED, 11, FOE, -1)
	assert_false(_credit._windups.has(KNIGHT), "a wind-up at the fallen is lost")
	assert_false(_credit._windups.has(FOE), "and the fallen's own")


func test_a_strike_boost_takes_its_strike_and_its_life_steal() -> void:
	_tell(SimEvent.Kind.ATTACK_STARTED, 0, KNIGHT, FOE, 4)
	_tell(SimEvent.Kind.ABILITY_USED, 4, KNIGHT, FOE, 0, &"reckless_swing")
	_tell(SimEvent.Kind.HIT, 4, KNIGHT, FOE, 60)
	assert_eq(_credit.ability_id, &"reckless_swing", "the boosted strike")
	_tell(SimEvent.Kind.HEALED, 4, KNIGHT, KNIGHT, 30)
	assert_eq(_credit.ability_id, &"reckless_swing", "its life steal")


func test_a_strike_is_told_from_the_rest() -> void:
	_tell(SimEvent.Kind.ATTACK_STARTED, 0, KNIGHT, FOE, 4)
	_tell(SimEvent.Kind.HIT, 4, KNIGHT, FOE, 20)
	assert_true(_credit.strike, "a strike wound up")
	_tell(SimEvent.Kind.ATTACK_STARTED, 5, KNIGHT, FOE, 4)
	_tell(SimEvent.Kind.ABILITY_USED, 9, KNIGHT, FOE, 0, &"reckless_swing")
	_tell(SimEvent.Kind.HIT, 9, KNIGHT, FOE, 60)
	assert_true(_credit.strike, "one a passive multiplied")
	_tell(SimEvent.Kind.HEALED, 9, KNIGHT, KNIGHT, 30)
	assert_false(_credit.strike, "a heal is none")
	_tell(SimEvent.Kind.ABILITY_USED, 12, KNIGHT, FOE, 0, &"whirlwind")
	_tell(SimEvent.Kind.HIT, 12, KNIGHT, FOE, 30)
	assert_false(_credit.strike, "nor an action's blow")
	_tell(SimEvent.Kind.STATUS_BEGAN, 13, MAGE, FOE, 30, &"ignite", AbilityEffect.Status.BURNING)
	_tell(SimEvent.Kind.HIT, 23, MAGE, FOE, 5)
	assert_false(_credit.strike, "nor a burn's")
	_tell(SimEvent.Kind.HIT, 24, MAGE, FOE, 20)
	assert_true(_credit.strike, "one begun before the events were heard is a strike")


func test_a_later_landing_is_no_strike() -> void:
	# A bolt due on the tick its caster's meteor lands: the landing's blows are told first.
	_tell(SimEvent.Kind.PROJECTILE_LAUNCHED, 0, MAGE, FOE, 6)
	_tell(SimEvent.Kind.EFFECT_LANDED, 6, MAGE, 0, 0, &"meteor")
	for foe: int in [FOE, OTHER_FOE]:
		_tell(SimEvent.Kind.HIT, 6, MAGE, foe, 40)
		assert_false(_credit.strike, "the landing's blow on %d" % foe)
		assert_eq(_credit.label(), AbilityCredit.STRIKES, "though it goes by that name")
	_tell(SimEvent.Kind.HIT, 6, KNIGHT, FOE, 15)
	assert_true(_credit.strike, "another hero's blow is none of it")
	_tell(SimEvent.Kind.HIT, 6, MAGE, FOE, 20)
	assert_true(_credit.strike, "its second on one foe is the bolt")
	_tell(SimEvent.Kind.EFFECT_LANDED, 7, MAGE, 0, 0, &"meteor")
	_tell(SimEvent.Kind.HIT, 8, MAGE, FOE, 20)
	assert_true(_credit.strike, "and a landing is over with its tick")


func test_a_landing_that_strikes_no_one_leaves_the_strike() -> void:
	_tell(SimEvent.Kind.EFFECT_LANDED, 3, CLERIC, 0, 0, &"prayer")
	_tell(SimEvent.Kind.HEALED, 3, CLERIC, KNIGHT, 30)
	_tell(SimEvent.Kind.HIT, 3, CLERIC, FOE, 20)
	assert_true(_credit.strike, "after a landing that healed")
	_tell(SimEvent.Kind.EFFECT_LANDED, 5, MAGE, 0, 0, &"wildfire")
	_tell(SimEvent.Kind.STATUS_BEGAN, 5, MAGE, FOE, 9, &"wildfire", AbilityEffect.Status.SLOWED)
	_tell(SimEvent.Kind.HIT, 5, MAGE, FOE, 20)
	assert_true(_credit.strike, "after one that put a status on")


func test_a_shot_that_lands_beside_a_landing_is_not_kept() -> void:
	# A heal's shot lands on the tick of its healer's own later landing, which struck a foe.
	_tell(SimEvent.Kind.PROJECTILE_LAUNCHED, 0, CLERIC, KNIGHT, 6)
	_tell(SimEvent.Kind.EFFECT_LANDED, 6, CLERIC, 0, 0, &"consecrate")
	_tell(SimEvent.Kind.HIT, 6, CLERIC, FOE, 5)
	_tell(SimEvent.Kind.HEALED, 6, CLERIC, KNIGHT, 20)
	_tell(SimEvent.Kind.ABILITY_USED, 30, CLERIC, KNIGHT, 0, &"mend")
	_tell(SimEvent.Kind.HEALED, 30, CLERIC, KNIGHT, 33)
	assert_eq(_credit.label(true), "Mend", "the action's heal, not the shot's")


func test_a_bolt_that_lands_beside_a_landing_is_not_kept() -> void:
	# A bolt at one foe lands on the tick of its caster's later landing on another.
	_tell(SimEvent.Kind.PROJECTILE_LAUNCHED, 0, MAGE, FOE, 6)
	_tell(SimEvent.Kind.EFFECT_LANDED, 6, MAGE, 0, 0, &"meteor")
	_tell(SimEvent.Kind.HIT, 6, MAGE, OTHER_FOE, 40)
	_tell(SimEvent.Kind.HIT, 6, MAGE, FOE, 20)
	_tell(SimEvent.Kind.ABILITY_USED, 30, MAGE, FOE, 0, &"meteor")
	_tell(SimEvent.Kind.HIT, 30, MAGE, FOE, 40)
	assert_eq(_credit.ability_id, &"meteor", "the action's blow, not the bolt's")
	assert_false(_credit.strike, "and no strike")
