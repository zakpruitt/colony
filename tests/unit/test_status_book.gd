extends ColonyTest
## StatusBook (spec 056): the statuses on every fighter, from the events alone, as the sim keeps
## them: a stronger status put on again takes its new source; a shield wears down by what the
## flagged MISSED events say it absorbed. How strong each is, its event says (spec 393).

const WEAK: int = 1
const STRONG: int = 3
const KNIGHT: int = 1
const FOE: int = Expedition.FIRST_MONSTER_ID + 1

var _book: StatusBook


func before_each() -> void:
	_book = StatusBook.new()


func _tell(
	kind: SimEvent.Kind,
	tick: int,
	source: int,
	target: int,
	amount: int,
	ability: StringName,
	status: int,
	strength: float = 0.0
) -> void:
	var event := SimEvent.new(kind, tick, source, target, amount, kind == SimEvent.Kind.MISSED)
	event.ability_id = ability
	event.status = status as AbilityEffect.Status
	event.strength = strength
	_book.observe(event)


func test_a_stronger_status_put_on_again_takes_its_source() -> void:
	var burning: int = AbilityEffect.Status.BURNING
	_tell(SimEvent.Kind.STATUS_BEGAN, 0, WEAK, FOE, 30, &"ignite", burning, 3.0)
	assert_eq(_book.find(FOE, burning).source_id, WEAK, "the first")
	_tell(SimEvent.Kind.STATUS_BEGAN, 5, STRONG, FOE, 30, &"wildfire", burning, 4.5)
	assert_eq(_book.find(FOE, burning).source_id, STRONG, "4.5 a second beats 3: the new source")
	assert_eq(_book.find(FOE, burning).ability_id, &"wildfire", "and ability")
	assert_eq(_book.find(FOE, burning).amount, 4.5, "and strength")
	assert_eq(_book.find(FOE, burning).begin_tick, 0, "its once-a-second clock stays")
	_tell(SimEvent.Kind.STATUS_BEGAN, 8, WEAK, FOE, 30, &"ignite", burning, 3.0)
	assert_eq(_book.find(FOE, burning).source_id, STRONG, "a weaker one only moves its end")
	assert_eq(_book.find(FOE, burning).end_tick, 38, "which it does")


func test_the_smaller_haste_is_the_stronger() -> void:
	var hasted: int = AbilityEffect.Status.HASTED
	_tell(SimEvent.Kind.STATUS_BEGAN, 0, WEAK, KNIGHT, 30, &"ballad", hasted, 0.9)
	_tell(SimEvent.Kind.STATUS_BEGAN, 1, STRONG, KNIGHT, 30, &"bassline", hasted, 0.8)
	_tell(SimEvent.Kind.STATUS_BEGAN, 2, WEAK, KNIGHT, 30, &"ballad", hasted, 0.9)
	assert_eq(_book.find(KNIGHT, hasted).amount, 0.8, "strikes 0.8 as far apart beat 0.9")
	assert_eq(_book.find(KNIGHT, hasted).source_id, STRONG)


func test_a_shield_wears_down_by_what_it_absorbed() -> void:
	var shielded: int = AbilityEffect.Status.SHIELDED
	_tell(SimEvent.Kind.STATUS_BEGAN, 0, KNIGHT, KNIGHT, 60, &"bulwark", shielded, 30.0)
	assert_eq(_book.shield_left(KNIGHT), 1.0, "whole")
	_tell(SimEvent.Kind.MISSED, 2, FOE, KNIGHT, 20, &"", -1)
	assert_almost_eq(_book.shield_left(KNIGHT), 1.0 / 3.0, 0.001, "a third left")
	_tell(SimEvent.Kind.STATUS_BEGAN, 3, KNIGHT, KNIGHT, 60, &"bulwark", shielded, 5.0)
	assert_almost_eq(_book.shield_left(KNIGHT), 1.0 / 3.0, 0.001, "one of 5 adds nothing to 10")
	_tell(SimEvent.Kind.STATUS_BEGAN, 4, KNIGHT, KNIGHT, 60, &"bulwark", shielded, 30.0)
	assert_eq(_book.shield_left(KNIGHT), 1.0, "put on again whole")
	assert_eq(_book.shield_left(FOE), 1.0, "none to wear down")
