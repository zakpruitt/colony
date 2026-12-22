class_name CampProgress
extends RefCounted
## How far along each thing the camp runs is, as a share from 0 to 1 for a [UiBar]:
## [constant NONE] when there is nothing to measure. Read from the simulation, kept nowhere.

const NONE: float = -1.0


## The batch in hand at workshop [param id]. A batch keeps the length it began with, so one begun
## before a faster level can stand at 0 a while.
static func batch(works: Works, id: StringName) -> float:
	if works.held(id) <= 0:
		return NONE
	return _gone(works.ticks_left(id), Content.workshop(id).batch_ticks(works.level(id)))


## The trip hero [param hero_id] is out on; 1 once back.
static func trip(gathering: Gathering, hero_id: int) -> float:
	match gathering.state_of(hero_id):
		Gathering.State.OUT:
			var def: TripDef = Content.trip(gathering.trip_of(hero_id))
			return _gone(gathering.ticks_left(hero_id), def.ticks())
		Gathering.State.BACK:
			return 1.0
	return NONE


## How much of the draught running is left: it drains.
static func draught(draughts: Draughts) -> float:
	if draughts.running() == &"":
		return NONE
	return 1.0 - _gone(draughts.ticks_left(), Content.draught(draughts.running()).ticks())


## The store against the price of great work [param id]'s next stage.
static func stage(works: Works, id: StringName) -> float:
	var def: GreatWorkDef = Content.great_work(id)
	var next: int = works.stage(id)
	if next >= def.stages():
		return NONE
	return clampf(float(works.material(def.material)) / def.stage_prices[next], 0.0, 1.0)


## The batches of [param def] made, [param fired], from its last mark of use to the next.
static func mark(def: WorkshopDef, fired: int) -> float:
	var next: int = next_mark(def, fired)
	if next < 0:
		return NONE
	var at: int = def.finish_at.find(next)
	var from: int = def.finish_at[at - 1] if at > 0 else 0
	return float(fired - from) / (next - from)


## The batches at which [param def]'s next mark of use is earned; -1 once all are.
static func next_mark(def: WorkshopDef, fired: int) -> int:
	for at: int in def.finish_at:
		if fired < at:
			return at
	return -1


## The colour of [param def]'s bars: the light of the area that gives its first input, so the kiln's
## is clay and the apothecary's glowcaps.
static func light_of(def: WorkshopDef) -> StringName:
	var first: StringName = def.inputs.keys()[0]
	for area: StringName in Content.area_ids():
		if Content.area(area).resource == first:
			return StringName("%s_light" % area)
	return UiColours.BONE


## [param share] in whole pixels of a bar [param wide] across, so the bar is drawn again only
## when it moves by one; the share itself while the bar has no width yet, so one filled before it is
## laid out does not stand empty.
static func in_pixels(share: float, wide: float) -> float:
	return floorf(share * wide) / wide if wide > 0.0 else maxf(share, 0.0)


static func _gone(left: int, whole: int) -> float:
	return clampf(1.0 - float(left) / maxi(whole, 1), 0.0, 1.0)
