class_name QuestBrink
## Puts a party on the brink of a quest: found, everyone in its room, and the next step the one it
## begins (or is missed) on, for a test of what a quest does and not of the walk in to it.


## Moves [param sim]'s party, travelling a step outside a quest's room, to less than a stride short
## of the quest's place, on its feet and in line. Takes one step, in which the quest is found, and
## drops its events.
static func stand(sim: Simulation) -> void:
	var e: Expedition = sim.expedition
	var line: StageCourse = PartyPlaces.course(e)
	var stride: float = PartyPlaces.stride(e, INF)
	var room: int = line.chamber_at(e.x + e.facing * stride)
	e.x = e.chambers.quest_place(e.depth, room) - e.facing * stride * 1.5
	sim.step()
	sim.drain_events()
	assert(e.work.found() == Vector2i(e.depth, room), "the quest is found")
