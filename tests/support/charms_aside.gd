class_name CharmsAside
extends RefCounted
## A simulation's state hash with the charms it found set aside: what a recorded hash taken before
## charms were found is checked against. A charm found and worn by nobody changes no fight, so a
## run that found one hashes as it did once its charms' part is left out; a run with one worn
## answers its whole hash, which then holds only if wearing it changed nothing either.


## [param sim]'s state hash as if it had found no charm, unless one is worn; its charms are as
## they were after.
static func state_hash(sim: Simulation) -> int:
	if not sim.charms.wearers().is_empty():
		return sim.state_hash()
	var counts: Dictionary[StringName, int] = {}
	for id: StringName in sim.charms.found():
		counts[id] = sim.charms.finds(id)
	sim.charms.restore({}, {})
	var without: int = sim.state_hash()
	sim.charms.restore(counts, {})
	return without
