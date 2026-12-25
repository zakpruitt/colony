class_name QuestWalk
extends RefCounted
## An [Expedition]'s party walking in to a quest it has found: from the step its anchor enters the
## quest's room until every living hero is in and [method QuestWork.meet] begins it, closing the
## line up where the room is too short for it. Only this class writes what it keeps.

## Tiles of course between the party's heroes in line: [constant PartyPlaces.HERO_SPACING], less
## once they have closed up to fit in a short room, until they have walked it open again. Written
## here alone.
var spacing: float = PartyPlaces.HERO_SPACING
## The chamber of the quest being walked to; (0, -1) when none.
var found: Vector2i = Vector2i(0, -1)
## Where that quest stands along the course, worked out once as it is found; 0 when none.
var _place: float = 0.0


## Where [param run]'s anchor walks: toward the quest found, then on through its room for as long
## as someone is still outside; [param otherwise] while none is found.
func goal(run: Expedition, otherwise: float) -> float:
	if found.y < 0:
		return otherwise
	if (_place - run.x) * run.facing > Expedition._EPSILON:
		return _place
	return _last_tile(run)


## Finds the quest of a room [param run]'s anchor has just stepped into, or moves the walk to one
## found on, the anchor having gone [param walked] tiles this tick: with it at or past the quest's
## place and every living hero in its room, the party meets it. Returns true if a quest took the
## tick. Until it is met, the room is not the one the party last entered, so a side path that
## leaves the room waits as it does for a fight there.
func approach(run: Expedition, walked: float) -> bool:
	var here: Vector2i = run._key_here()
	if found.y >= 0 and found != here:
		leave()  # put somewhere else than its walk led
	if found.y < 0:
		return _find(run, here)
	if (_place - run.x) * run.facing > Expedition._EPSILON:
		return true
	var room: LabyrinthChamber = run.labyrinth.level(here.x).chambers[here.y]
	if absf(_last_tile(run) - run.x) <= Expedition._EPSILON:
		_close_up(run, room, walked)
	if PartyPlaces.all_in(run, room):
		found = Vector2i(0, -1)
		_place = 0.0
		run._entered_key = here
		run.work.meet(run, room, run.chambers.quest_in(here.x, here.y))
	return true


## The party stopped walking to the quest it found, having begun nothing (it fell, or was put
## somewhere), and stands in line as usual.
func leave() -> void:
	found = Vector2i(0, -1)
	_place = 0.0
	spacing = PartyPlaces.HERO_SPACING


## [param run]'s anchor walked [param stride] tiles: a line that closed up opens by as much, so its
## last hero stands until it is open.
func open_out(run: Expedition, stride: float) -> void:
	if spacing < PartyPlaces.HERO_SPACING:
		var last: int = maxi(_last_rank(run), 1)
		spacing = minf(spacing + stride / last, PartyPlaces.HERO_SPACING)


## The quest walked to and a line closed up, as parts of the state hash; nothing while there is
## neither, so a run that never meets a quest hashes as it would without them.
func hash_parts() -> Array:
	var parts: Array = []
	if found.y >= 0:
		parts.append(["found", found])
	if spacing < PartyPlaces.HERO_SPACING:
		parts.append(["spacing", spacing])
	return parts


## The quest of the room at [param here], which [param run]'s anchor was not in a tick ago, is
## found, and told of unless it was passed before on this visit. False if there is none.
func _find(run: Expedition, here: Vector2i) -> bool:
	if here == run._entered_key or here.y < 0:
		return false
	var quest_id: StringName = run.chambers.quest_in(here.x, here.y)
	if quest_id == &"":
		return false
	found = here
	_place = run.chambers.quest_place(here.x, here.y)
	if ChamberRules.is_passed_by(run, here.x, here.y):
		return true
	var def: QuestDef = Content.quest(quest_id)
	var skill: int = Content.microskill_ids().find(def.microskill)
	var able: bool = not run._party.heroes_with_microskill(def.microskill).is_empty()
	var size: QuestDef.Size = run.chambers.quest_size(here.x, here.y)
	var quest: int = Content.quest_ids().find(quest_id)
	QuestWork.tell(run, size, SimEvent.Kind.QUEST_FOUND, -1, quest, skill, able)
	return true


## The last tile of the found room's part of the course, the way [param run]'s party travels.
func _last_tile(run: Expedition) -> float:
	var stretch: Vector2 = PartyPlaces.course(run).stretch_of(found.y)
	return stretch.y if run.facing > 0 else stretch.x


## With the anchor on the last tile of [param room] and someone still outside, the heroes behind it
## close up evenly, the last one at a walk (the [param walked] tiles of this tick counted), until
## the whole line fits on the room's floor; nearer still if someone is outside even then (a line
## that has not straightened after a turn).
func _close_up(run: Expedition, room: LabyrinthChamber, walked: float) -> void:
	if PartyPlaces.all_in(run, room):
		return
	var last: int = maxi(_last_rank(run), 1)
	var stretch: Vector2 = PartyPlaces.course(run).stretch_of(room.index)
	var fits: float = (stretch.y - stretch.x - Expedition._EPSILON) / last
	var nearer: float = (PartyPlaces.stride(run, INF) - walked) / last
	spacing = maxf(spacing - nearer, maxf(fits, 0.0) if spacing > fits else 0.0)


## The place in line of [param run]'s last living hero.
func _last_rank(run: Expedition) -> int:
	for rank: int in range(run._party.heroes.size() - 1, -1, -1):
		if run._party.heroes[rank].is_alive():
			return rank
	return 0
