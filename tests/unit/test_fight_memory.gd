extends AbilityKitFixture
## FightMemory (spec 403): which of the blows it is told of a fighter keeps, and as what. What an
## ability makes of them is test_403's.

const STRIKE := Battle.Via.STRIKE
const ACTION := Battle.Via.ACTION
const PASSIVE := Battle.Via.PASSIVE
const STATUS := Battle.Via.STATUS
const MOST: int = 100

var _memory: FightMemory


func before_each() -> void:
	super()
	_memory = FightMemory.new()


## A blow of [param amount] by hero [param by], of which [param took] came through to its target's
## health.
func _landed(by: int, amount: int, took: int, via := STRIKE) -> Blow:
	var blow := Blow.new(_hero(by), _dummy(11), via, amount)
	blow.took = took
	return blow


func test_its_own_last_and_its_hardest() -> void:
	assert_null(_memory.to_repeat(true), "none dealt")
	var first: Blow = _landed(1, 10, 10)
	var as_hard: Blow = _landed(1, 10, 0, ACTION)
	var light: Blow = _landed(1, 3, 3, PASSIVE)
	for blow: Blow in [first, as_hard, light]:
		_memory.dealt(blow)
	var repeated: Blow = _landed(1, 50, 50)
	repeated.again = true
	for passed: Blow in [repeated, _landed(1, 50, 50, STATUS)]:
		_memory.dealt(passed)
	assert_same(_memory.to_repeat(false), light, "a passive's too, but no status's or repeated one")
	assert_same(_memory.to_repeat(true), first, "the first of two as hard")


func test_what_waits_on_it_is_numbered() -> void:
	var blows: Array[Blow] = [_landed(1, 10, 0), _landed(2, 10, 0), _landed(1, 10, 0)]
	_memory.hold(blows[0])
	_memory.hold(blows[1])
	var first: Blow = _memory.waiting.pop_front()
	assert_same(first, blows[0], "the first to come is the first to land")
	_memory.hold(blows[2])
	assert_eq(_memory.waiting, [blows[1], blows[2]] as Array[Blow])
	var numbers: Array = blows.map(func(blow: Blow) -> int: return blow.waited)
	assert_eq(numbers, [0, 1, 2], "no two of a fight alike, though the first is gone")
	assert_eq(_landed(1, 10, 10).waited, -1, "one that never waited")


func test_who_struck_it_and_what_that_took() -> void:
	assert_null(_memory.take_back(), "none suffered")
	var through: Blow = _landed(2, 10, 6, ACTION)
	for blow: Blow in [through, _landed(3, 10, 0), _landed(4, 10, 10, PASSIVE)]:
		_memory.suffered(blow, MOST)
	_memory.suffered(_landed(5, 10, 10, STATUS), MOST)
	assert_eq(_memory.striker_id, 3, "a strike a shield stopped, and no passive or status after it")
	assert_eq(_memory.hurts.size(), 1, "only a strike's or an action's that took health")
	assert_same(_memory.take_back(), through)
	assert_eq(_memory.kept, 40, "every one of them is kept")
