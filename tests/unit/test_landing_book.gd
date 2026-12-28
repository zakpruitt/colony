extends HudFixture
## LandingBook and the blows on a stopped enemy (spec 403), told by hand as a battle tells them:
## those that wait as they come, those that waited as a tick begins, before anything lands in it.
## What the book makes of every other blow is test_160's. The last test is ClassDrawers', which says
## what a use dealt there and then.

const FOE: int = Expedition.FIRST_MONSTER_ID
const FOE_2: int = FOE + 1

var _book: LandingBook
var _mage: int
## The tick being told.
var _tick: int = 10
## Whom each landing the book handed on in its last settling reached.
var _reached: Array[Array] = []


func before_each() -> void:
	super()
	_sim = Simulation.new(403)
	_mage = stand_in(_sim.party, &"mage").id
	_build_world()
	_book = LandingBook.new(_world, &"mage", LandingBook.ANYWHERE, [])


## A blow of the Mage's on fighter [param target], as [param kind] tells it; [param waited] is its
## number among those that waited, -1 for one that did not.
func _deals(kind: SimEvent.Kind, target: int, waited: int = -1) -> void:
	var event := SimEvent.new(kind, _tick, _mage, target, 5)
	event.waited = waited
	_book.hear(event)


## A later landing of the Mage's begins.
func _lands() -> void:
	var landing: SimEvent = _effect_landed(_sim, _mage, &"comet_fall", 0, 5.0)
	landing.tick = _tick
	_book.hear(landing)
	_book.open(landing, AbilityEffect.new())


## The Mage's own shot at [param target] is due in the next tick, which begins.
func _shot_due(target: int) -> void:
	var shot := SimEvent.new(SimEvent.Kind.PROJECTILE_LAUNCHED, _tick, _mage, target, 1)
	_book.hear(shot)
	_drawn()
	_tick += 1


## Whom each landing told of reached, for those that are drawn, as the tick is settled.
func _drawn() -> Array[Array]:
	_reached.clear()
	_book.settle(
		func(_landing: SimEvent, _effect: AbilityEffect) -> void:
			_reached.append(range(_book.reached_count()).map(_book.reached_id))
	)
	return _reached


func test_a_landing_whose_blows_wait_is_drawn() -> void:
	_lands()
	_deals(SimEvent.Kind.BLOW_WAITS, FOE, 0)
	_deals(SimEvent.Kind.BLOW_WAITS, FOE_2, 0)
	assert_eq(_drawn(), [[FOE, FOE_2]] as Array[Array], "as it lands, and it reached the two")
	_tick += 1
	_lands()
	assert_eq(_drawn(), [] as Array[Array], "one that reached nobody is not")


## A passive that the first of them set off lands in the same tick, on somebody else.
func test_a_blow_that_waited_is_no_other_landings() -> void:
	_deals(SimEvent.Kind.HIT, FOE, 0)
	_lands()
	_deals(SimEvent.Kind.HIT, FOE_2)
	_deals(SimEvent.Kind.HIT, FOE, 1)
	var absorbed := SimEvent.new(SimEvent.Kind.MISSED, _tick, _mage, FOE, 5, true)
	absorbed.waited = 2
	_book.hear(absorbed)
	assert_eq(_drawn(), [[FOE_2]] as Array[Array])


## The Mage's own shot falls due on the enemy its landing and what waited strike.
func test_a_blow_that_waited_is_no_shot_falling_due() -> void:
	_shot_due(FOE)
	_deals(SimEvent.Kind.HIT, FOE, 0)
	_lands()
	_deals(SimEvent.Kind.HIT, FOE)
	_book.hear(SimEvent.new(SimEvent.Kind.DIED, _tick, FOE))
	assert_eq(_drawn(), [[FOE]] as Array[Array], "the landing killed it before the shot came")


func test_a_shot_at_the_stopped_is_told_from_a_landing() -> void:
	_shot_due(FOE)
	_lands()
	_deals(SimEvent.Kind.BLOW_WAITS, FOE, 0)
	assert_eq(_drawn(), [] as Array[Array], "the shot's alone: the landing reached nobody")
	_shot_due(FOE)
	_lands()
	_deals(SimEvent.Kind.BLOW_WAITS, FOE, 1)
	_deals(SimEvent.Kind.BLOW_WAITS, FOE, 2)
	assert_eq(_drawn(), [[FOE]] as Array[Array], "the landing's, then the shot's")


func test_a_later_blow_that_waited_is_not_the_use_it_falls_beside() -> void:
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, _tick, _mage, FOE)
	used.ability_id = &"comet_fall"
	_world.sim_event.emit(used)
	var blow := SimEvent.new(SimEvent.Kind.HIT, _tick, _mage, FOE, 5)
	blow.ability_id = used.ability_id
	blow.later = true
	assert_eq(_world.class_drawers.dealt_at_once(blow), used.ability_id, "its first landing's is")
	blow.waited = 0
	assert_eq(_world.class_drawers.dealt_at_once(blow), &"")
	blow.later = false
	assert_eq(_world.class_drawers.dealt_at_once(blow), used.ability_id, "what a use dealt is its")
