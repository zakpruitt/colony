extends ColonyTest
## BuffCredit (spec 393): whose each point of a blow is, by the statuses an [AbilityCredit] has
## heard of. What each status adds, alone and together, is test_393's.

const FOUR: Array[StringName] = [&"knight", &"rogue", &"bard", &"cleric"]
const FOE: int = Expedition.FIRST_MONSTER_ID
const PET: int = PetDef.COMBATANT_ID
const MIGHTY: AbilityEffect.Status = AbilityEffect.Status.MIGHTY
const MARKED: AbilityEffect.Status = AbilityEffect.Status.MARKED
const HASTED: AbilityEffect.Status = AbilityEffect.Status.HASTED
const KEEN: AbilityEffect.Status = AbilityEffect.Status.KEEN
const STOPPED: AbilityEffect.Status = AbilityEffect.Status.STOPPED

var _buffs: BuffCredit
var _credit: AbilityCredit
var _rogue: int
var _bard: int
var _cleric: int


func before_each() -> void:
	super()
	var party: Party = full_party(FOUR).party
	_rogue = hero_of(party, &"rogue").id
	_bard = hero_of(party, &"bard").id
	_cleric = hero_of(party, &"cleric").id
	_buffs = BuffCredit.new()
	_buffs.party = party
	_credit = AbilityCredit.new()


## [param event] is told to both, as a [Tally] hands them what it is told.
func _hear(event: SimEvent) -> void:
	_buffs.observe(event, _credit)
	_credit.observe(event)


## [param giver] puts [param status] on [param bearer], for longer than the test.
func _buff(status: AbilityEffect.Status, giver: int, bearer: int, strength: float) -> void:
	var event := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, 0, giver, bearer, 1000)
	event.status = status
	event.strength = strength
	_hear(event)


## [param status] is off [param bearer].
func _end(status: AbilityEffect.Status, bearer: int) -> void:
	var event := SimEvent.new(SimEvent.Kind.STATUS_ENDED, 6, -1, bearer)
	event.status = status
	_hear(event)


## A plain strike of [param amount] by [param striker] is told as [param kind] tells it,
## [param keen] of whose chance to be critical a keen status gave, or one that happens
## [param again]; [param waited] is its number among those that waited, -1 for one that did not.
func _strike_told(
	kind: SimEvent.Kind, striker: int, amount: int, keen: float, again: bool, waited: int
) -> SimEvent:
	var blow := SimEvent.new(kind, 7, striker, FOE, amount)
	blow.keen = keen
	blow.again = again
	blow.waited = waited
	_hear(blow)
	return blow


## The [param number]th blow that waits on the foe comes.
func _waits(number: int, striker: int, amount: int, keen: float = 0.0, again: bool = false) -> void:
	_strike_told(SimEvent.Kind.BLOW_WAITS, striker, amount, keen, again, number)


## Whose the points of a blow that lands are.
func _whose(
	striker: int, amount: int, keen: float = 0.0, again: bool = false, waited: int = -1
) -> Dictionary[int, int]:
	return _buffs.split(
		_strike_told(SimEvent.Kind.HIT, striker, amount, keen, again, waited), _credit
	)


func test_a_blow_with_no_buff_is_its_strikers() -> void:
	assert_eq(_whose(_rogue, 100), {_rogue: 100})
	_buff(MIGHTY, _bard, _rogue, 1.0)
	assert_eq(_whose(_rogue, 100), {_rogue: 100}, "nor does one as strong as nothing add")


func test_the_strongest_of_a_kind_has_it() -> void:
	_buff(MIGHTY, _cleric, _rogue, 1.1)
	_buff(MIGHTY, _bard, _rogue, 1.25)
	_buff(MIGHTY, _cleric, _rogue, 1.1)
	assert_eq(_whose(_rogue, 100), {_rogue: 80, _bard: 20}, "the one the fight goes by")


func test_only_heroes_share_a_blow() -> void:
	_buff(MARKED, PET, FOE, 1.25)
	assert_eq(_whose(_rogue, 100), {_rogue: 100}, "what a pet's mark adds is the striker's")
	_buff(MARKED, _bard, FOE, 2.0)
	assert_eq(_whose(_rogue, 100), {_rogue: 50, _bard: 50}, "a hero's is the hero's")
	assert_eq(_whose(PET, 100), {PET: 100}, "a pet's blow is its own")


func test_haste_needs_to_know_the_swing() -> void:
	_buff(HASTED, _bard, _rogue, 0.8)
	assert_eq(_whose(_rogue, 70), {_rogue: 60, _bard: 10}, "the Rogue's 0.2 s and 0.5 s")
	_buffs.party = null
	assert_eq(_whose(_rogue, 70), {_rogue: 70}, "of no party's hero, none")


## Half of a critical blow is there because it is critical, and the keen status has the part of that
## half that it has of the whole chance.
func test_what_being_keen_added() -> void:
	_buff(KEEN, _bard, _rogue, 0.5)
	assert_eq(_whose(_rogue, 200), {_rogue: 200}, "no critical blow, nothing added")
	assert_eq(_whose(_rogue, 200, 1.0), {_rogue: 100, _bard: 100}, "critical by it alone")
	assert_eq(_whose(_rogue, 200, 0.6), {_rogue: 140, _bard: 60}, "by it six times in ten")
	# Beside another buff the two share, by what each is above 1, what both added.
	_buff(MARKED, _cleric, FOE, 2.0)
	assert_eq(_whose(_rogue, 400, 1.0), {_rogue: 100, _bard: 150, _cleric: 150}, "as any two")


func test_a_blow_again_is_wholly_its_strikers() -> void:
	_buff(MIGHTY, _bard, _rogue, 2.0)
	_buff(MARKED, _cleric, FOE, 2.0)
	assert_eq(_whose(_rogue, 100), {_rogue: 25, _bard: 38, _cleric: 37}, "one that is not")
	assert_eq(_whose(_rogue, 100, 0.0, true), {_rogue: 100})


func test_a_blow_that_waited_goes_by_what_it_was_dealt_with() -> void:
	_buff(STOPPED, _rogue, FOE, 1.0)
	_buff(MIGHTY, _bard, _rogue, 1.25)
	_waits(0, _rogue, 100)
	_end(MIGHTY, _rogue)
	_buff(KEEN, _bard, _rogue, 0.5)
	_waits(1, _rogue, 200, 0.6)
	_end(KEEN, _rogue)
	_buff(MARKED, _cleric, FOE, 2.0)
	_waits(2, _rogue, 100)
	_end(STOPPED, FOE)
	assert_eq(_whose(_rogue, 100, 0.0, false, 0), {_rogue: 80, _bard: 20}, "mighty, not marked")
	assert_eq(_whose(_rogue, 200, 0.6, false, 1), {_rogue: 140, _bard: 60}, "keen, not marked")
	assert_eq(_whose(_rogue, 100, 0.0, false, 2), {_rogue: 50, _cleric: 50}, "marked by then")
	assert_eq(_whose(_rogue, 100), {_rogue: 50, _cleric: 50}, "one dealt now, by what is on now")


func test_what_a_stop_added_is_its_givers() -> void:
	_buff(MIGHTY, _bard, _rogue, 2.0)
	_buff(STOPPED, _bard, FOE, 1.25)
	_waits(0, _rogue, 100)
	_waits(1, _rogue, 100)
	_waits(2, _rogue, 100, 0.0, true)
	_waits(3, _cleric, 100)
	_waits(4, PET, 100)
	_buff(STOPPED, _cleric, FOE, 1.5)  # the stronger of the two takes over
	_end(STOPPED, FOE)
	var thirds: Dictionary[int, int] = {_rogue: 50, _bard: 50, _cleric: 50}
	assert_eq(_whose(_rogue, 150, 0.0, false, 0), thirds, "beside what the buffs had of it")
	thirds = {_rogue: 20, _bard: 20, _cleric: 20}
	assert_eq(_whose(_rogue, 60, 0.0, false, 1), thirds, "of what a shield left of one")
	assert_eq(_whose(_rogue, 150, 0.0, true, 2), {_rogue: 100, _cleric: 50}, "of one again")
	assert_eq(_whose(_cleric, 150, 0.0, false, 3), {_cleric: 150}, "of its own, its own")
	assert_eq(_whose(PET, 150, 0.0, false, 4), {PET: 150}, "a pet's is its own, as ever")
	_buff(STOPPED, PET, FOE, 2.0)
	_waits(5, _cleric, 100)
	_end(STOPPED, FOE)
	assert_eq(_whose(_cleric, 200, 0.0, false, 5), {_cleric: 200}, "one no hero gave adds to none")


## A passive one of them set off has stopped the foe again.
func test_those_left_waiting_go_by_the_stop_that_lands_them() -> void:
	_buff(STOPPED, _bard, FOE, 2.0)
	_waits(0, _rogue, 100)
	_waits(1, _rogue, 100)
	_end(STOPPED, FOE)
	assert_eq(_whose(_rogue, 200, 0.0, false, 0), {_rogue: 100, _bard: 100})
	_buff(STOPPED, _cleric, FOE, 1.25)
	_end(STOPPED, FOE)
	assert_eq(_whose(_rogue, 125, 0.0, false, 1), {_rogue: 100, _cleric: 25})


func test_what_waited_goes_with_the_fight() -> void:
	_buff(STOPPED, _bard, FOE, 2.0)
	_buff(MIGHTY, _bard, _rogue, 1.25)
	_waits(0, _rogue, 100)
	_end(STOPPED, FOE)
	_hear(SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, 6))
	_hear(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, 7))
	_buff(MARKED, _cleric, FOE, 2.0)
	# One of the next fight's that it did not hear begin to wait: by what is on now, all it knows.
	assert_eq(_whose(_rogue, 100, 0.0, false, 0), {_rogue: 50, _cleric: 50})


func test_an_even_part_is_the_strikers() -> void:
	_buff(MARKED, _bard, FOE, 2.0)
	assert_eq(_whose(_rogue, 1), {_rogue: 1}, "and one with no point has no part")
	assert_eq(_whose(_rogue, 3), {_rogue: 2, _bard: 1})
