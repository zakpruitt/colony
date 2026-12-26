class_name HealthBefore
extends RefCounted
## Every hero's maximum health as it was before something changed it (an upgrade's rank, a draught
## poured or spent), so that their health follows: make one, make the change, then call
## [method raise] or [method hold].

var _party: Party
var _expedition: Expedition
## The maximum of each hero, going down and benched, by hero id.
var _maxima: Dictionary[int, int] = {}


func _init(party: Party, expedition: Expedition) -> void:
	_party = party
	_expedition = expedition
	for hero: Hero in party.roster():
		_maxima[hero.id] = hero.max_health()


## Heals every standing hero going down, and its fighter mid-battle, by the maximum it gained.
func raise() -> void:
	for hero: Hero in _party.heroes:
		var gain: int = hero.max_health() - _maxima[hero.id]
		if gain == 0:
			continue
		if hero.is_alive():
			hero.health += gain
		var fighter: Combatant = _fighter(hero.id)
		if fighter != null:
			fighter.max_health += gain
			if fighter.is_alive():
				fighter.health += gain


## Holds every hero's health, and its fighter's mid-battle, to the maximum it lost.
func hold() -> void:
	for hero: Hero in _party.roster():
		var loss: int = _maxima[hero.id] - hero.max_health()
		if loss == 0:
			continue
		hero.health = mini(hero.health, hero.max_health())
		var fighter: Combatant = _fighter(hero.id)
		if fighter != null:
			fighter.max_health -= loss
			fighter.health = mini(fighter.health, fighter.max_health)


func _fighter(hero_id: int) -> Combatant:
	var fight: Battle = _expedition.battle
	return fight.combatant(hero_id) if fight != null else null
