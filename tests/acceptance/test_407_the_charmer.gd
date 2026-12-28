extends HeroCardsFixture
## Acceptance tests for specs/407-the-charmer/spec.md: what its cards say is so in a fight (R2),
## each move is drawn on its beat (R3) and lets go (R4). R1 is test_380_every_class with the
## Charmer's table, R6 and R7 the tests over every hero, and R5 the tables of `dev.py parties` in
## the pull request.

const SEED: int = 407
const SHED: StringName = &"shed_skin"
const SOFTY: StringName = &"big_softy"
const DANCE: StringName = &"snake_dance"
const SWALLOW: StringName = &"swallowed_whole"
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/charmer.gd")


func before_all() -> void:
	super()
	_of_class(&"charmer", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


## Everybody is hurt, the Rogue the most of the others.
func _make_ready(_ability: StringName) -> void:
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle.heroes[1].health = 400


## Enemy 1 strikes at the Charmer while that has slipped out of its skin, and the shield of the
## party while the snake lies round it.
func _strike_into(ability: StringName, ticks: int) -> void:
	var foe: Combatant = _battle.monsters[0]
	if ability == SHED and ticks == 4:
		foe.ready_tick = _battle.tick
		foe.windup_ticks = 3
	elif ability == SHED and ticks == 8:
		_hold_still()
	elif ability == SOFTY and ticks == 9:
		_strike(foe, _fighter(), 100)
