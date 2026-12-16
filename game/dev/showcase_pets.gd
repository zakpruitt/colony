class_name ShowcasePets
extends RefCounted
## The pets' moment of the [Showcase]: the colony finds the three pets, and each in turn goes down
## with the party, follows it to a fight, stands through its start (its habit at rest) and helps;
## then the next is fielded and the fight is ended, so the party walks on to the next with it (cut
## to it after [constant WALK_SECONDS], should a quest or a rest hold the party up). Once the last
## has helped, the pet is sent back. Its row in [constant Showcase.ROWS] names
## &"pets", which the showcase hands here rather than to [ShowcaseMoments].

## The pets, in the order they are shown.
const ORDER: Array[StringName] = [&"gloop", &"wick", &"singe"]
## How many times their health the monsters of each fight have: a pet's first help comes some
## seconds in.
const TOUGHER: int = 6
## The share of its health the front hero is left with as Wick's fight begins: Wick helps only
## a hurt hero.
const HURT: float = 0.6
## The most seconds of the moment the party walks to a pet's fight before it is cut to.
const WALK_SECONDS: float = 3.0

## The place in [constant ORDER] of the pet showing.
var _turn: int = 0
## The fights already steered, by their first monster's id.
var _steered: Dictionary[int, bool] = {}
## The seconds into the moment the walk to the pet's fight began.
var _walk_from: float = 0.0
var _moments: ShowcaseMoments


## Has the colony find every pet and the first go down with the party, which walks to a fight.
func begin(moments: ShowcaseMoments) -> void:
	moments.settle_now()
	var sim: Simulation = moments.main.simulation
	_moments = moments
	_turn = 0
	_walk_from = 0.0
	_steered.clear()
	for id: StringName in ORDER:
		sim.pets.give(id)
	sim.pets.field(ORDER[0])


## True once every pet has helped in a fight, told of [param event] (null: the frame's state),
## [param moment_time] the seconds the moment has shown.
func watch(main: Main, event: SimEvent, moment_time: float) -> bool:
	if _turn >= ORDER.size():
		return true
	var sim: Simulation = main.simulation
	if event == null and sim.expedition.battle == null and moment_time - _walk_from > WALK_SECONDS:
		_moments.settle_now()
		_moments.cut_to_fight()
	var battle: Battle = sim.expedition.battle
	if event == null and battle != null and not battle.monsters.is_empty():
		_steer(battle)
	if event == null or event.kind != SimEvent.Kind.PET_ACTED or event.ability_id != ORDER[_turn]:
		return false
	_turn += 1
	_walk_from = moment_time
	if _turn < ORDER.size():
		sim.pets.field(ORDER[_turn])
		# The rest of the fight is short and leaves nobody hurt: the party walks on to the next
		# fight with the next pet, and does not stop to rest.
		if battle != null:
			for monster: Combatant in battle.monsters:
				monster.health = mini(monster.health, 1)
			for hero: Combatant in battle.heroes:
				if hero.is_alive():
					hero.health = hero.max_health
	return _turn >= ORDER.size()


## Sends the pet back to camp.
func end(main: Main) -> void:
	main.simulation.pets.field(&"")


## Makes [param battle]'s monsters tougher, and for Wick its front hero hurt, once.
func _steer(battle: Battle) -> void:
	var key: int = battle.monsters[0].id
	if _steered.has(key):
		return
	_steered[key] = true
	for monster: Combatant in battle.monsters:
		monster.max_health *= TOUGHER
		monster.health = monster.max_health
	var front: Combatant = battle.heroes[0] if not battle.heroes.is_empty() else null
	if ORDER[_turn] == &"wick" and front != null and front.is_alive():
		front.health = maxi(1, roundi(front.max_health * HURT))
