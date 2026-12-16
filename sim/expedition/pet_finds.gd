class_name PetFinds
extends RefCounted
## What finds a pet: each monster killed rolls once for each pet its kind drops that the colony
## has not found ([member PetDef.one_in]; a champion at ten times the chance, [Champions]). Kept
## apart from [Expedition], as [ResourceDrops] is.
##
## Each roll comes from its own stream, forked from the expedition's under the pet, the monster's
## id and the tick, so it draws nothing from any other stream and leaves nothing to save. The tick
## is in it because monster ids come round again ([constant Expedition.VISIT_SPAN]): by id alone,
## a monster that missed once would miss on every visit after.


## [param dead], a monster of [param def], fell in [param run]'s fight: it may drop each pet its
## kind drops that is not found yet, reported as [constant SimEvent.Kind.PET_FOUND]. The pet
## waits at camp.
static func on_kill(run: Expedition, dead: Combatant, def: MonsterDef) -> void:
	var ids: Array[StringName] = Content.pet_ids()
	for place: int in ids.size():
		var id: StringName = ids[place]
		if run.pets.has(id):
			continue
		var pet: PetDef = Content.pet(id)
		var at: int = pet.monsters.find(def.id)
		if at < 0:
			continue
		if not rolls(run._rng, id, dead.id, run._tick, Champions.find_one_in(dead, pet.one_in[at])):
			continue
		run.pets.give(id)
		run._emit(SimEvent.Kind.PET_FOUND, dead.id, place, Content.monster_ids().find(def.id))


## True when the kill of monster [param monster_id] on [param tick] drops pet [param pet]: one in
## [param one_in], on a stream forked from [param rng] that nothing else draws from.
static func rolls(rng: SimRng, pet: StringName, monster_id: int, tick: int, one_in: int) -> bool:
	var roll: SimRng = rng.fork("pet/%s/%d/%d" % [pet, monster_id, tick])
	return roll.next_int(1, maxi(one_in, 1)) == 1
