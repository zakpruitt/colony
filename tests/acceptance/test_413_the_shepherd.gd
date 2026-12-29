extends HeroCardsFixture
## Acceptance tests for specs/413-the-shepherd/spec.md: what its cards say is so in a fight (R2).
## R1 is test_380_every_class with the Shepherd's table, R6 and R7 the tests over every hero, and
## R5 the tables of `dev.py parties` in the pull request.

const SEED: int = 407
const FLEECE: StringName = &"fleece"
const MILK: StringName = &"warm_milk"
const COUNT: StringName = &"counting_sheep"
const FLOCK: StringName = &"whole_flock"
const HIT := SimEvent.Kind.HIT
const HEALED := SimEvent.Kind.HEALED
const BEGAN := SimEvent.Kind.STATUS_BEGAN
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/shepherd.gd")


func before_all() -> void:
	super()
	_of_class(&"shepherd", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


## Everybody is hurt, the Rogue the most and the Bard after it.
func _make_ready(_ability: StringName) -> void:
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle.heroes[1].health = 400
	_battle.heroes[2].health = 500


## Enemy 1 strikes the Rogue twice while it is in the wool.
func _strike_into(ability: StringName, ticks: int) -> void:
	if ability == FLEECE and ticks in [5, 24]:
		_strike(_battle.monsters[0], _battle.heroes[1], 5)
