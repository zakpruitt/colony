class_name CampRound
extends RefCounted
## The round of the camp made by one button: collect every hero back and hand in every request
## done, then send the same heroes out again. It spends nothing, and asks only what the cards and
## the notes ask.
##
## The simulation forgets a trip as it is collected, so where a hero was is noted here just before
## ([method note]) and kept while the game is open. A hero sent anywhere is noted anew when next
## collected; one that has left the bench is passed over.

const COLLECT: String = "Collect all"
const AGAIN: String = "Send again"

var _simulation: Simulation
## The area and the trip each hero last came back from.
var _areas: Dictionary[int, StringName] = {}
var _trips: Dictionary[int, StringName] = {}
## The tick last asked on: a second press that tick asks nothing.
var _asked_on: int = -1


func _init(simulation: Simulation) -> void:
	_simulation = simulation


## Notes the trip hero [param hero_id] is back from; called as it is collected.
func note(hero_id: int) -> void:
	var gathering: Gathering = _simulation.gathering
	if gathering.state_of(hero_id) != Gathering.State.BACK:
		return
	_areas[hero_id] = gathering.area_of(hero_id)
	_trips[hero_id] = gathering.trip_of(hero_id)


## How many hauls and requests wait to be collected.
func waiting() -> int:
	return _simulation.gathering.waiting() + _simulation.requests.waiting()


## How many heroes at camp could be sent where they last were.
func sendable() -> int:
	var count: int = 0
	for hero: Hero in _simulation.party.bench:
		if _can_go(hero.id):
			count += 1
	return count


## What the button would do now, in its words.
func words() -> String:
	return AGAIN if waiting() == 0 and sendable() > 0 else COLLECT


## Does it: collects while anything waits, else sends again. True when it asked for anything.
func go() -> bool:
	if _asked_on == _simulation.tick:
		return false
	var asked: bool = _collect() if waiting() > 0 else _send()
	if asked:
		_asked_on = _simulation.tick
	return asked


func _collect() -> bool:
	for hero: Hero in _simulation.party.bench:
		if _simulation.gathering.state_of(hero.id) == Gathering.State.BACK:
			note(hero.id)
			_simulation.gathering.collect(hero.id)
	for place: int in Requests.PLACES:
		if _simulation.requests.done_at(place):
			_simulation.requests.hand_in(place)
	return true


func _send() -> bool:
	var sent: bool = false
	for hero: Hero in _simulation.party.bench:
		if _can_go(hero.id):
			_simulation.gathering.send(hero.id, _areas[hero.id], _trips[hero.id])
			sent = true
	return sent


func _can_go(hero_id: int) -> bool:
	return (
		_areas.has(hero_id)
		and _simulation.gathering.state_of(hero_id) == Gathering.State.NONE
		and not _simulation.roster.swap_waits(hero_id)
		and _simulation.expedition.travel.is_open(_areas[hero_id])
	)
