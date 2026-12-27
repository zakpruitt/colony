class_name HealthBefore
extends RefCounted
## Every hero's maximum health, noted before something changes what the whole party is worth (an
## upgrade's rank, a draught poured or spent) so that their health follows, and the fighters of a
## fight under way: make one, make the change, then call [method raise] or [method hold].

var _party: Party
var _expedition: Expedition
## The maximum of each hero, going down and benched, by hero id.
var _maxima: Dictionary[int, int] = {}


func _init(party: Party, expedition: Expedition) -> void:
	_party = party
	_expedition = expedition
	for hero: Hero in party.roster():
		_maxima[hero.id] = hero.max_health()


## Heals every standing hero going down, and its fighter mid-battle, by the maximum it gained; the
## fighter has its new numbers.
func raise() -> void:
	for hero: Hero in _party.heroes:
		if hero.is_alive():
			hero.health += hero.max_health() - _maxima[hero.id]
		_grow(hero, true)


## Holds every hero's health, and its fighter's mid-battle, to the maximum it lost; the fighter has
## its new numbers.
func hold() -> void:
	for hero: Hero in _party.roster():
		hero.health = mini(hero.health, hero.max_health())
		_grow(hero, false)


func _grow(hero: Hero, heals: bool) -> void:
	var fight: Battle = _expedition.battle
	var fighter: Combatant = fight.combatant(hero.id) if fight != null else null
	if fighter != null:
		fighter.grow_into(hero.combatant(), heals)
