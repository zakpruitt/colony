class_name BenchWork
extends RefCounted
## What the benched heroes do while four go down: each is given a share of the XP the heroes going
## down are given ([method Upgrades.bench_share]), and each has the party gather more of every
## resource ([method Upgrades.forage_bonus]). The [Expedition] holds it and tells it of every XP
## and resource given; it also gives any hero its XP ([method give]).
##
## The foragers' gain, with the area's mastery ([AreaMastery]), is worked out in hundredths of a
## resource: what a gain leaves over a whole number is kept for that resource and added to its
## next gain, so every machine gathers the same.
## The hundredths kept are saved ([ResourceSave]) and in the state hash while any is kept.

## Hundredths in one of a resource.
const _WHOLE: int = 100

## The expedition that holds this, weakly, so neither keeps the other alive.
var _run: WeakRef
var _party: Party
## The hundredths of each resource gathered beyond whole ones, by id; a resource with none kept
## is left out.
var _kept: Dictionary[StringName, int] = {}


func _init(run: Expedition) -> void:
	_run = weakref(run)
	_party = run._party


## Gives [param hero] [param amount] XP, telling of it, its levels, the talent points they pay
## and the microskills they teach; nothing at the cap. The XP's event has its flag set when it is
## a benched hero's share ([param benched]), so a reader of a reward counts the four going down
## alone. Returns the levels gained.
func give(hero: Hero, amount: int, benched: bool = false) -> int:
	if hero.at_cap():
		return 0
	var run: Expedition = _run.get_ref()
	run._emit(SimEvent.Kind.XP_GAINED, -1, hero.id, amount, benched)
	var before: int = hero.level
	var gained: int = hero.gain_xp(amount)
	var def: HeroClassDef = hero.def()
	for new_level: int in range(before + 1, hero.level + 1):
		run._emit(SimEvent.Kind.LEVEL_UP, -1, hero.id, new_level)
		if TalentRules.level_pays(def, new_level):
			run._emit(SimEvent.Kind.TALENT_POINT_GAINED, hero.id, -1, new_level)
		for i: int in mini(def.microskills.size(), def.microskill_levels.size()):
			if def.microskill_levels[i] == new_level:
				var skill: int = Content.microskill_ids().find(def.microskills[i])
				run._emit(SimEvent.Kind.MICROSKILL_LEARNED, hero.id, skill, new_level)
	return gained


## The heroes going down were each given [param base] XP (a kill's, a quest's or a cache's) times
## the XP upgrades: each benched hero below the cap is given that times
## [method Upgrades.bench_share], rounded ([method give]). Nothing with no share.
func teach(base: int) -> void:
	var upgrades: Upgrades = _party.upgrades
	var share: float = upgrades.bench_share()
	if share <= 0.0:
		return
	var amount: int = roundi(upgrades.xp_of(base) * share)
	if amount <= 0:
		return
	for hero: Hero in _party.bench:
		give(hero, amount, true)


## [param amount] of resource [param id] as the party is given it: times one and
## [method Upgrades.forage_bonus] for the heroes benched, times [param share] (the area's
## mastery, [method AreaMastery.bonus]), each a whole number of hundredths and their product
## exact; in whole ones, the hundredths left over kept for the next of [param id] (what is under
## a hundredth is let go). [param amount] itself with no bonus.
func forage(id: StringName, amount: int, share: float = 1.0) -> int:
	var bonus: int = roundi(_party.upgrades.forage_bonus(_party.bench.size()) * _WHOLE)
	var mastered: int = roundi(share * _WHOLE)
	if bonus == 0 and mastered == _WHOLE:
		return amount
	var parts: int = amount * (_WHOLE + bonus) * mastered + _kept.get(id, 0) * _WHOLE
	var whole: int = _WHOLE * _WHOLE
	keep(id, (parts % whole) / _WHOLE)
	return parts / whole


## The hundredths kept of resource [param id]; 0 for none.
func kept(id: StringName) -> int:
	return _kept.get(id, 0)


## Keeps [param hundredths] of resource [param id] for its next gain (a save loaded, or a gain's
## leftover); 0 keeps none.
func keep(id: StringName, hundredths: int) -> void:
	if hundredths == 0:
		_kept.erase(id)
	else:
		_kept[id] = hundredths


## The hundredths kept as plain values, for the state hash: nothing while none is kept, so a run
## without the foragers hashes as one made before them.
func hash_parts() -> Array:
	if _kept.is_empty():
		return []
	var each: Array = []
	for id: StringName in Content.resource_ids():
		each.append(_kept.get(id, 0))
	return [["forage_kept", each]]
