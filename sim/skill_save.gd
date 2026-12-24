class_name SkillSave
extends RefCounted
## The party's practice at each microskill in the save, kept apart from [Simulation] as
## [PetSave] is.
##
## [code]skills[/code] is a dictionary of microskill id to practice. It is written only once there
## is any. Nothing in it is ever a problem: a save without it loads with none, and an entry that is
## no skill of the game's or no count above 0 is dropped.


## The practice of [param sim]'s party as plain values, written into [param data]; nothing with
## none.
static func write(sim: Simulation, data: Dictionary) -> void:
	var skills: SkillRanks = sim.party.skills
	if not skills.any():
		return
	var saved: Dictionary = {}
	for id: StringName in Content.microskill_ids():
		if skills.practice(id) > 0:
			saved[String(id)] = skills.practice(id)
	data["skills"] = saved


## Gives [param sim]'s party, new and unpractised, the practice of [param data].
static func read(sim: Simulation, data: Dictionary) -> void:
	var value: Variant = data.get("skills")
	if not (value is Dictionary):
		return
	var saved: Dictionary = value
	for id: StringName in Content.microskill_ids():
		var amount: int = SaveChecks.whole(saved.get(String(id)))
		if amount > 0:
			sim.party.skills.train(id, amount)
