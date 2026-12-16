class_name RestHealing
extends RefCounted
## How a resting or journeying party heals, kept apart from [Expedition], which holds the count of
## ticks rested ([member Expedition._rest_ticks]) and each hero's health as the rest began.


## Heals every hero of [param run] as its ticks of resting from where each began do, never past
## full and never below where it stands; true once all are full.
static func heal(run: Expedition) -> bool:
	var seconds: float = float(run._rest_ticks) / Simulation.TICKS_PER_SECOND
	var all_full: bool = true
	var rate: float = Expedition.REST_HEAL_PER_SECOND * run._upgrade(UpgradeDef.Stat.REST_HEALING)
	for hero: Hero in run._party.heroes:
		var full: int = hero.max_health()
		var healed: int = floori(rate * full * seconds + Expedition._EPSILON)
		var start: int = run._rest_start.get(hero.id, hero.health)
		hero.health = mini(full, maxi(hero.health, start + healed))
		if hero.health < full:
			all_full = false
	return all_full
