class_name QuestBrink
extends RefCounted
## A party on the brink of a quest, for a test of what the quest does and not of the way to it:
## [method before] stands one outside a quest's room, and [method stand] walks it in to the quest.

## The hero [method second_cleric] makes.
const SECOND_CLERIC: int = 5


## A flat simulation whose party, every hero at [param level], stands a step outside a room holding
## [param quest] on its first visit, walking in, auto-push off; in [param area] when one is given,
## arrived there first. Null, and an error, when no seed tried has one on stages 1 to 3.
static func before(quest: StringName, level: int, area: StringName = &"") -> Simulation:
	for seed_value: int in range(1, 1000):
		var sim := Simulation.new(seed_value)
		if area != &"" and not _arrives(sim, area):
			continue
		for depth: int in range(1, 4):
			for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
				if sim.expedition.chambers.quest_in(depth, room.index) == quest:
					_put_outside(sim, depth, room)
					ColonyTest.raise_party(sim, level)
					return sim
	push_error("no seed has a %s on stages 1 to 3" % quest)
	return null


## The stage and the room the party of [param sim] is a step from walking into.
static func room_ahead(sim: Simulation) -> Vector2i:
	var e: Expedition = sim.expedition
	var ahead: float = e.x + e.facing * PartyPlaces.stride(e, INF)
	return Vector2i(e.depth, PartyPlaces.course(e).chamber_at(ahead))


## Puts a second cleric, hero [constant SECOND_CLERIC], in the Mage's place at its level, so that
## two mend.
static func second_cleric(sim: Simulation) -> void:
	var cleric := Hero.new(SECOND_CLERIC, Content.hero_class(&"cleric"))
	ColonyTest.raise(cleric, sim.party.heroes[ColonyTest.MAGE_PLACE].level)
	sim.party.heroes[ColonyTest.MAGE_PLACE] = cleric


## Moves [param sim]'s party, travelling a step outside a quest's room, to less than a stride short
## of the quest's place, on its feet and in line. Takes one step, in which the quest is found, and
## drops its events: the next step is the one it begins (or is missed) on.
static func stand(sim: Simulation) -> void:
	var e: Expedition = sim.expedition
	var place: Vector2i = room_ahead(sim)
	e.x = e.chambers.quest_place(e.depth, place.y) - e.facing * PartyPlaces.stride(e, INF) * 1.5
	sim.step()
	sim.drain_events()
	assert(e.work.found() == place, "the quest is found")


## Whether the party of [param sim], sent to [param area], is there within the time a journey takes.
static func _arrives(sim: Simulation, area: StringName) -> bool:
	var e: Expedition = sim.expedition
	e.travel.open[area] = true
	sim.set_destination(area, 1)
	for i: int in 400:
		sim.step()
		if e.area == area and e.state != Expedition.State.JOURNEYING:
			break
	sim.drain_events()
	return e.place == area


static func _put_outside(sim: Simulation, depth: int, room: LabyrinthChamber) -> void:
	var e: Expedition = sim.expedition
	sim.set_auto_push(false)
	e.depth = depth
	e.target_depth = depth
	e.deepest_depth = depth
	e.x = room.rect.position.x - 0.1
	e.facing = 1
