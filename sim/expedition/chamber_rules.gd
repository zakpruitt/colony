class_name ChamberRules
extends RefCounted
## What a chamber of an area's labyrinth holds on a visit, as [Expedition] reads it: whether it is
## always empty or a guardian's, its quest and its monsters. Plain functions of their
## arguments, depending only on the seed, the stage, the chamber and the visit; nothing here
## keeps state or changes the game.

## The chance that a plain chamber holds a quest instead of monsters, on each visit.
const QUEST_SHARE: float = 0.3
## The chances that a quest is fine and that it is grand; the rest are plain.
const FINE_SHARE: float = 0.12
const GRAND_SHARE: float = 0.025


## True if chamber [param chamber_index] of [param level] never holds monsters or a quest: the
## START chamber, and the chambers a party arrives in and the way on leaves from, unless a
## guardian of [param area] holds it.
static func always_empty(
	labyrinth: Labyrinth, area: AreaDef, level: LabyrinthLevel, chamber_index: int
) -> bool:
	if level.chambers[chamber_index].kind == LabyrinthChamber.Kind.START:
		return true
	if is_guardians(labyrinth, area, level.depth, chamber_index):
		return false
	var line: StageCourse = level.course
	return chamber_index == way_on_room(line) or chamber_index == line.chamber_at(line.entry)


## Index of the chamber the way on leaves [param line] from, which a guardian holds on its
## stages; -1 if it leaves from no chamber.
static func way_on_room(line: StageCourse) -> int:
	return line.chamber_at(line.exit)


## True for the chamber the way on leaves from, on a stage of [param area] that a guardian holds.
static func is_guardians(
	labyrinth: Labyrinth, area: AreaDef, level_depth: int, chamber_index: int
) -> bool:
	if chamber_index < 0 or EncounterRoll.guardian_at(area, level_depth) == &"":
		return false
	return way_on_room(labyrinth.level(level_depth).course) == chamber_index


## The visit a chamber with record [param fill] (null if none) is on at [param tick]: the next one
## once it has refilled, though the record still says the last.
static func visit_now(fill: ChamberState, tick: int) -> int:
	if fill == null:
		return 0
	return fill.visit + 1 if fill.has_refilled(tick) else fill.visit


## The tick the chamber at [param chamber_index] of [param level_depth] refills on, or -1 if it is
## waiting for none (never entered, refilled, holding monsters, or with a quest not passed by).
## With its time over and the party still in it, the next tick, the soonest it can. Reads; changes
## nothing.
static func refill_tick(run: Expedition, level_depth: int, chamber_index: int) -> int:
	var fill: ChamberState = run.chambers.kept(level_depth, chamber_index)
	if not fill.is_spent() or fill.has_refilled(run._tick):
		return -1
	return maxi(fill.refill_tick(), run._tick + 1)


## The visit the chamber at [param chamber_index] of [param level_depth] is on now.
static func visit_in(run: Expedition, level_depth: int, chamber_index: int) -> int:
	return visit_now(run.chambers.kept(level_depth, chamber_index), run._tick)


## True if that chamber holds a quest the party has walked past on this visit.
static func is_passed_by(run: Expedition, level_depth: int, chamber_index: int) -> bool:
	var fill: ChamberState = run.chambers.kept(level_depth, chamber_index)
	return fill.missed and not fill.has_refilled(run._tick)


## The quest a chamber holds on [param visit] in place of monsters, or &"": only a plain
## chamber that is not always empty and holds no guardian, with chance [constant QUEST_SHARE],
## drawn from a fork of [param rng].
static func quest_on_visit(
	labyrinth: Labyrinth,
	area: AreaDef,
	rng: SimRng,
	level_depth: int,
	chamber_index: int,
	visit: int
) -> StringName:
	var level: LabyrinthLevel = labyrinth.level(level_depth)
	if level.chambers[chamber_index].kind != LabyrinthChamber.Kind.PLAIN:
		return &""
	if is_guardians(labyrinth, area, level_depth, chamber_index):
		return &""
	if always_empty(labyrinth, area, level, chamber_index):
		return &""
	# Joined by hand: a format string builds an array, and this is asked as the party walks.
	var where: String = str(level_depth) + "/" + str(chamber_index) + "/" + str(visit)
	# The label keeps this spelling: every game's roll of which rooms hold a quest is seeded from
	# its text, so a new word would change every recorded game and every saved one.
	var quest_rng: SimRng = rng.fork(AreaTravel.label(area.id) + "sidequest/" + where)
	if not quest_rng.chance(QUEST_SHARE):
		return &""
	var ids: Array[StringName] = Content.quest_ids()
	if ids.is_empty():
		return &""
	return ids[quest_rng.next_int(0, ids.size() - 1)]


## The size of the quest a chamber of [param area] holds on [param visit], whether or not it holds
## one ([method quest_on_visit] says): drawn from a fork of [param rng] of its own, so it moves no
## other roll.
static func size_on_visit(
	area: AreaDef, rng: SimRng, level_depth: int, chamber_index: int, visit: int
) -> QuestDef.Size:
	# Joined by hand, as in quest_on_visit: this too is asked as the party walks.
	var where: String = str(level_depth) + "/" + str(chamber_index) + "/" + str(visit)
	var roll: float = rng.fork(AreaTravel.label(area.id) + "questsize/" + where).next_float()
	if roll < GRAND_SHARE:
		return QuestDef.Size.GRAND
	return QuestDef.Size.FINE if roll < GRAND_SHARE + FINE_SHARE else QuestDef.Size.PLAIN


## The monsters of one visit to a chamber, drawn from a fork of [param rng], and the champion
## among them, if any, from another ([Champions]). Which monsters, and their ids, depend only on
## the seed, stage, chamber and visit (see [method Expedition.monster_id]).
static func monsters_of(
	labyrinth: Labyrinth,
	area: AreaDef,
	rng: SimRng,
	level_depth: int,
	chamber_index: int,
	visit: int
) -> Array[Combatant]:
	var room: LabyrinthChamber = labyrinth.level(level_depth).chambers[chamber_index]
	var guardian: StringName = &""
	if is_guardians(labyrinth, area, level_depth, chamber_index):
		guardian = EncounterRoll.guardian_at(area, level_depth)
	var label: String = AreaTravel.label(area.id)
	var encounter: SimRng = rng.fork(
		label + "encounter/%d/%d/%d" % [level_depth, chamber_index, visit]
	)
	var monsters: Array[Combatant] = EncounterRoll.roll(
		room, area, level_depth, visit, guardian, encounter
	)
	var where: String = "%d/%d/%d" % [level_depth, chamber_index, visit]
	Champions.crown(monsters, area, level_depth, rng.fork(label + "champion/" + where))
	return monsters
