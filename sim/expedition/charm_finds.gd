class_name CharmFinds
extends RefCounted
## What finds a charm: each monster killed rolls once for its kind's charm
## ([method Content.charm_of]) while that charm is under its highest rank
## ([member CharmDef.one_in]; a champion at ten times the chance, [Champions]). Kept apart from
## [Expedition], as [PetFinds] is.
##
## Each roll comes from its own stream, forked from the expedition's under the charm, the
## monster's id and the tick, so it draws nothing from any other stream and leaves nothing to save.


## [param dead], a monster of [param def], fell in [param run]'s fight: it may drop its kind's
## charm, found once more and reported as [constant SimEvent.Kind.CHARM_FOUND] with its rank now.
static func on_kill(run: Expedition, dead: Combatant, def: MonsterDef) -> void:
	var id: StringName = Content.charm_of(def.id)
	if id == &"" or run.charms.rank(id) >= CharmDef.HIGHEST_RANK:
		return
	var one_in: int = Champions.find_one_in(dead, Content.charm(id).one_in)
	if not rolls(run._rng, id, dead.id, run._tick, one_in):
		return
	run.charms.give(id)
	run._emit(SimEvent.Kind.CHARM_FOUND, dead.id, Content.charm_ids().find(id), run.charms.rank(id))


## True when the kill of monster [param monster_id] on [param tick] drops charm [param charm]:
## one in [param one_in], on a stream forked from [param rng] that nothing else draws from.
static func rolls(rng: SimRng, charm: StringName, monster_id: int, tick: int, one_in: int) -> bool:
	var roll: SimRng = rng.fork("charm/%s/%d/%d" % [charm, monster_id, tick])
	return roll.next_int(1, maxi(one_in, 1)) == 1
