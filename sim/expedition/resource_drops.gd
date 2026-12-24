class_name ResourceDrops
extends RefCounted
## What the party gathers of the area's resource: a monster killed may drop some, by its
## size, and a quest finished pays some; the amount grows with the stage. Kept apart from
## [Expedition] so its file stays under gdlint's 1000 lines.
##
## Each kill's roll comes from its own stream, forked from the expedition's under the area's label
## and the monster's id, so a drop takes nothing from any other stream (no fight changes) and leaves
## nothing to save: the same monster always drops the same.

## The chance a monster of each [enum MonsterDef.Size] drops anything: small sometimes, large
## usually, a guardian always.
const _DROP_CHANCE: Dictionary[MonsterDef.Size, float] = {
	MonsterDef.Size.SMALL: 0.3,
	MonsterDef.Size.LARGE: 0.8,
	MonsterDef.Size.BOSS: 1.0,
}
## How many a drop of each size is on stage 1.
const _DROP_BASE: Dictionary[MonsterDef.Size, int] = {
	MonsterDef.Size.SMALL: 1,
	MonsterDef.Size.LARGE: 2,
	MonsterDef.Size.BOSS: 6,
}
## Each stage past the first adds this share of the stage-1 amount, so farming further pays more.
const _STAGE_GROWTH: float = 0.25
## A plain quest finished pays what a large monster's drop on its stage is.
const _QUEST_SIZE: MonsterDef.Size = MonsterDef.Size.LARGE


## How many a drop of a monster of [param size] is on [param stage].
static func amount_at(size: MonsterDef.Size, stage: int) -> int:
	return maxi(roundi(_DROP_BASE[size] * (1.0 + _STAGE_GROWTH * maxi(stage - 1, 0))), 1)


## [param dead], a monster of [param def], fell in [param run]'s fight: it may drop the area's
## resource, with [constant SimEvent.Kind.RESOURCE_GAINED]; a champion always does, and more
## ([constant Champions.DROP_TIMES]).
static func on_kill(run: Expedition, dead: Combatant, def: MonsterDef) -> void:
	var label: String = AreaTravel.label(run._here.id)
	var rng: SimRng = run._rng.fork(label + "resource/%d" % dead.id)
	if not rng.chance(_DROP_CHANCE[def.size]) and not dead.champion:
		return
	var times: int = Champions.DROP_TIMES if dead.champion else 1
	_give(run, dead.id, amount_at(def.size, run._battle_key.x) * times)


## The party finished a quest of [param size] on [param stage], [param worker] doing it: it pays
## some of the area's resource, a bigger one more ([constant QuestDef.SIZE_HAUL]).
static func on_quest(
	run: Expedition, worker: int, stage: int, size: QuestDef.Size = QuestDef.Size.PLAIN
) -> void:
	_give(run, worker, amount_at(_QUEST_SIZE, stage) * QuestDef.SIZE_HAUL[size])


## The party opened a cache on [param stage], [param opener] having opened its gate: it pays
## [param drops] large monsters' drops of the area's resource.
static func on_cache(run: Expedition, opener: int, stage: int, drops: int) -> void:
	_give(run, opener, drops * amount_at(MonsterDef.Size.LARGE, stage))


## Gives the party [param amount] of the area's resource, with what the foragers and the area's
## mastery add ([method BenchWork.forage]), telling of it as from [param source].
static func _give(run: Expedition, source: int, amount: int) -> void:
	var id: StringName = run._here.resource
	var position: int = Content.resource_ids().find(id)
	if position < 0 or amount <= 0:
		return
	var given: int = run.bench.forage(id, amount, run.mastery.bonus(run._here.id))
	run._party.set_resource(id, run._party.resource(id) + given)
	run._emit(SimEvent.Kind.RESOURCE_GAINED, source, position, given)
