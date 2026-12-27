class_name ShowcaseCuts
extends RefCounted
## The cuts the [Showcase]'s moments make: a fight, a stage, an area, the way on, a guardian or a
## quest at once, by stepping the simulation of its [Main] or by placing the party. A cut that
## places it gives it a distance along its stage's course and the way it travels along it, never a
## world column.

## The most ticks stepped at once to cut to the next fight.
const CUT_TICKS: int = 1200
## The first stage searched for a quest or a gate, and the deepest.
const SEARCH_FROM: int = 2
const SEARCH_TO: int = 40
## The most visits looked ahead for a grand quest: one in some thousand is a grand chest.
const GRAND_VISITS: int = 40000
## How many tiles of course before a quest's chamber the party is put, at most: the find comes
## at once, and the whole walk in is seen.
const QUEST_APPROACH: float = 0.1
## How many tiles of course outside a guardian's chamber the party is put.
const GUARDIAN_APPROACH: float = 1.0
## How many tiles of course short of the way on the cut to a climb stops, so the walk to the
## doorway shows.
const WAY_ON_APPROACH: float = 4.0

## The game the showcase runs.
var main: Main


## Ends any fight and rest at once, stepping the simulation (the world snaps to the result).
func settle_now() -> void:
	var sim: Simulation = main.simulation
	for i: int in CUT_TICKS:
		var expedition: Expedition = sim.expedition
		if expedition.state == Expedition.State.FIGHTING and expedition.battle != null:
			for monster: Combatant in expedition.battle.monsters:
				if monster.is_alive():
					monster.health = 1
		elif expedition.state == Expedition.State.RESTING:
			for hero: Hero in sim.party.heroes:
				hero.health = hero.max_health()
		else:
			return
		sim.step()


## Stands the party at the arrival point of [param depth], heading for [param target].
func cut_to_depth(depth: int, target: int) -> void:
	var sim: Simulation = main.simulation
	var expedition: Expedition = sim.expedition
	var deepest: int = maxi(expedition.deepest_depth, depth)
	Arrival.from_save(expedition, sim.tick, depth, deepest, target, false)
	for hero: Hero in sim.party.heroes:
		hero.health = hero.max_health()
	# More ticks at once than the world animates: it puts everything in place.
	for i: int in World.STALL_TICKS + 1:
		sim.step()


## Steps the simulation until the party is in a fight.
func cut_to_fight() -> void:
	var sim: Simulation = main.simulation
	for i: int in CUT_TICKS:
		if sim.expedition.state == Expedition.State.FIGHTING:
			return
		sim.step()


## Steps the simulation (ending any fight on the way at once) until the party is a few tiles of
## course short of the way on from its stage, or leaving by it.
func cut_to_way_on() -> void:
	var sim: Simulation = main.simulation
	for i: int in CUT_TICKS:
		var expedition: Expedition = sim.expedition
		if expedition.state == Expedition.State.CLIMBING:
			return
		if expedition.state == Expedition.State.TRAVELLING and expedition.side_path < 0:
			var way_on: float = PartyPlaces.course(expedition).exit
			if absf(expedition.x - way_on) <= WAY_ON_APPROACH:
				return
		settle_now()
		sim.step()


## Puts the party a step outside the chamber of the guardian holding its stage's way on, walking
## in.
func cut_to_guardian() -> void:
	var line: StageCourse = PartyPlaces.course(main.simulation.expedition)
	stand_before(ChamberRules.way_on_room(line), GUARDIAN_APPROACH)


## Cuts to the first depth from SEARCH_FROM holding [param quest] in a chamber (one walked into
## along its floor if there is one), a grand one with [param grand], and puts the party a few tiles
## of course before that chamber, walking in.
func cut_to_quest(quest: StringName, grand: bool = false) -> void:
	var sim: Simulation = main.simulation
	# A room walked into along its floor first: the party stops in it, in sight of the work.
	for along_floor: bool in [true, false]:
		for depth: int in range(SEARCH_FROM, SEARCH_TO + 1):
			var level: LabyrinthLevel = sim.labyrinth.level(depth)
			var found: LabyrinthChamber = null
			for room: LabyrinthChamber in level.chambers:
				var line: StageCourse = level.course
				var by_ladder: bool = line.on_ladder(line.stretch_of(room.index).x - 1.0)
				if (
					sim.expedition.chambers.quest_in(depth, room.index) == quest
					and not (along_floor and by_ladder)
				):
					found = room
					break
			if found == null:
				continue
			sim.set_auto_push(false)
			cut_to_depth(depth, depth)
			settle_now()
			if sim.expedition.chambers.quest_in(depth, found.index) != quest:
				continue
			if grand:
				_bring_grand(depth, found.index, quest)
			stand_before(found.index, QUEST_APPROACH)
			return


## Puts that chamber on its next visit whose quest is [param quest] and grand.
func _bring_grand(depth: int, index: int, quest: StringName) -> void:
	var held: Chambers = main.simulation.expedition.chambers
	var room: ChamberState = held.kept(depth, index)
	held._records[Vector2i(depth, index)] = room
	room.cleared_tick = -1
	room.missed = false
	for visit: int in range(room.visit, room.visit + GRAND_VISITS):
		room.visit = visit
		if held.quest_size(depth, index) == QuestDef.Size.GRAND:
			if held.quest_in(depth, index) == quest:
				return


## Stands the party [param back] tiles of course before chamber [param index] of its stage,
## nearer if that would be inside another chamber, travelling on along the course: it walks in
## from the side the course comes from, off a tunnel or a ladder.
func stand_before(index: int, back: float) -> void:
	var expedition: Expedition = main.simulation.expedition
	var line: StageCourse = PartyPlaces.course(expedition)
	var first: float = line.stretch_of(index).x
	var gap: float = back
	while gap > 0.1 and line.chamber_at(first - gap) not in [-1, index]:
		gap -= 0.5
	expedition.x = maxf(first - maxf(gap, 0.1), line.start)
	expedition.facing = 1


## Sends the party to area [param id] and steps the simulation (ending fights and rests on the way)
## until it has arrived; the world shows the arrival as it would after a long frame.
func cut_to_area(id: StringName) -> void:
	var sim: Simulation = main.simulation
	if sim.expedition.place == id and sim.expedition.state != Expedition.State.JOURNEYING:
		return
	sim.expedition.travel.open[id] = true
	sim.set_destination(id, 1)
	for i: int in CUT_TICKS:
		settle_now()
		sim.step()
		var there: bool = sim.expedition.place == id
		if there and sim.expedition.state != Expedition.State.JOURNEYING:
			return


## Puts [param hero] at [param level], whole.
func set_level(hero: Hero, level: int) -> void:
	hero.level = level
	hero.xp = Hero.xp_for_level(level)
	hero.health = hero.max_health()
