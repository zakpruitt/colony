class_name ShowcaseEffects
extends RefCounted
## The effects' moment of the [Showcase]: the front hero in Prism over a colourway and under a
## hat, the second in Neon, in a fight, for long enough to see each through its cycle; then both
## are taken off. Its row in [constant Showcase.ROWS] names &"effects", which the showcase hands
## here rather than to [ShowcaseMoments].

## Who wears what: by place in the party, an effect, and a colourway and a hat (&"" for none).
const DRESSED: Array[Array] = [
	[&"prism", &"knight_verdigris", &"crown"],
	[&"neon", &"", &""],
]
## The seconds the two are watched in a fight at least before the moment is seen: a cycle of
## Neon's flicker, half a turn of Prism.
const WORN_SECONDS: float = 4.0

## What each class was put in, to take off after.
var _dressed: Dictionary[StringName, Array] = {}
## The seconds into the moment the fight was first seen; -1 before.
var _fight_from: float = -1.0


## Dresses the two and cuts to a fight.
func begin(moments: ShowcaseMoments) -> void:
	moments.cuts.settle_now()
	var sim: Simulation = moments.main.simulation
	_dressed.clear()
	_fight_from = -1.0
	for place: int in mini(DRESSED.size(), sim.party.heroes.size()):
		var hero: Hero = sim.party.heroes[place]
		var worn: Array[StringName] = []
		for id: StringName in DRESSED[place]:
			if id.is_empty():
				continue
			if not sim.wardrobe.owns(id):
				sim.party.gold += Content.cosmetic(id).price
				sim.wardrobe.buy(id)
			sim.wardrobe.wear(hero.class_id, id)
			worn.append(id)
		_dressed[hero.class_id] = worn
	moments.cuts.cut_to_fight()


## True once the two have been seen in a fight for [constant WORN_SECONDS], [param moment_time]
## the seconds the moment has shown.
func watch(main: Main, moment_time: float) -> bool:
	if main.simulation.expedition.state != Expedition.State.FIGHTING:
		return false
	if _fight_from < 0.0:
		_fight_from = moment_time
	return moment_time - _fight_from >= WORN_SECONDS


## Takes off what the moment put on.
func end(main: Main) -> void:
	for class_id: StringName in _dressed:
		for id: StringName in _dressed[class_id]:
			main.simulation.wardrobe.take_off(class_id, id)
	_dressed.clear()
