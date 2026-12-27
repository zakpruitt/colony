extends ColonyTest
## AbilityCredit (specs 056 and 399): the key each blow and heal is counted under, read from its
## event alone, and the name the tally has for it. What a battle's events say is test_399's.

const HERO: int = 1
const FOE: int = Expedition.FIRST_MONSTER_ID
const BURNING: AbilityEffect.Status = AbilityEffect.Status.BURNING

var _credit: AbilityCredit


func before_each() -> void:
	super()
	_credit = AbilityCredit.new()


## Tells the credit of an event of [param kind] that names [param ability] and [param status], of a
## later landing with [param later].
func _tell(
	kind: SimEvent.Kind, ability: StringName = &"", status: int = -1, later: bool = false
) -> void:
	var event := SimEvent.new(kind, 10, HERO, FOE, 12)
	event.ability_id = ability
	event.status = status
	event.later = later
	_credit.observe(event)


func test_a_key_is_what_the_event_says() -> void:
	assert_eq(_credit.key(), "", "nothing heard yet")
	for kind: SimEvent.Kind in [SimEvent.Kind.HIT, SimEvent.Kind.HEALED, SimEvent.Kind.MISSED]:
		var what: String = SimEvent.Kind.find_key(kind)
		_tell(kind, &"judgment")
		assert_eq(_credit.key(), "judgment", "%s of an ability" % what)
		_tell(kind, &"judgment", BURNING)
		assert_eq(_credit.key(), "status:%d" % BURNING, "%s of a burn it left" % what)
		_tell(kind)
		assert_eq(_credit.key(), "", "%s of a strike" % what)
		_tell(kind, &"judgment", -1, true)
		assert_eq(_credit.key(), "judgment", "%s of a later landing" % what)


func test_what_is_told_between_two_blows_changes_nothing() -> void:
	_tell(SimEvent.Kind.HIT, &"judgment")
	_tell(SimEvent.Kind.ABILITY_USED, &"mend")
	assert_eq(_credit.key(), "judgment", "a use is no blow")


func test_the_names() -> void:
	assert_eq(AbilityCredit.name_of("", false), "Strikes")
	assert_eq(AbilityCredit.name_of("", true), "Heals")
	assert_eq(AbilityCredit.name_of(AbilityCredit.BUFFS, false), "Buffs")
	assert_eq(AbilityCredit.name_of("status:%d" % BURNING, false), "Burning")
	assert_eq(AbilityCredit.name_of("star_lance", false), "Star Lance")
	assert_eq(AbilityCredit.name_of("gloop", false), "gloop", "one the data has no ability for")
