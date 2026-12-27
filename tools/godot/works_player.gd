class_name WorksPlayer
extends RefCounted
## The --works player of a run of run_sim.gd: a look at the camp's works every so many real hours,
## as a player who looks in that often, and what it counted. At each look every benched hero back is
## collected (one due back on the step the look's commands take effect counts as back) and every
## benched hero with no trip is sent, on the longest trip no longer than the look (the short trip
## for a look of two hours), to the open area of the resource the kiln's next batch is shortest of,
## else of the one the Colony's next rank is shortest of, else of the one the party holds least of.
## Under --rotate a benched hero below the cap is kept at camp once the four going down are capped,
## so the rotation can send it down. Then the kiln's next level is built if it can be paid, its
## queue filled, and the Beacon's next stages raised while the store pays them. The camp's second
## round is played at the same look by [member second_round] ([RoundPlayer]), which also sends a
## hero to its knack area where that area's resource is short.

const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"

## Ticks between two looks.
var look_ticks: int
## Trips started.
var trips: int = 0
## What the hauls collected brought, by resource id.
var hauled: Dictionary[String, int] = {}
## What the salvage the hauls collected found brought, by material id.
var salvaged: Dictionary[String, int] = {}
## Batches the kiln fired.
var batches: int = 0
## The real hours each level of the kiln was built, null until it is.
var kiln_levels: Array = []
## The real hours each stage of the Beacon was raised, null until it is.
var beacon_stages: Array = []
## The second round's play and counts.
var second_round: RoundPlayer
## The material a salvage find collected at the last look went to: hauls are only collected
## at a look, and a workshop built on its step is built after them.
var _salvage: StringName = &""
## The trip each hero is sent on.
var _trip: StringName = &""
var _rotating: bool = false
## How many of the --series rows have been given the works' columns.
var _rows: int = 0


func _init(look_hours: float, rotating: bool, playing: bool, trades: bool, waters: bool) -> void:
	look_ticks = maxi(GamePace.ticks_in(look_hours * 3600.0), 1)
	_rotating = rotating
	second_round = RoundPlayer.new(playing, trades, waters)
	for id: StringName in Content.trip_ids():
		if _trip == &"" or Content.trip(id).ticks() <= look_ticks:
			_trip = id
	for id: StringName in Content.resource_ids():
		hauled[String(id)] = 0
	for id: StringName in Content.material_ids():
		salvaged[String(id)] = 0
	kiln_levels.resize(Content.workshop(KILN).levels())
	beacon_stages.resize(Content.great_work(BEACON).stages())


## Collects, builds, queues, raises, plays the round and sends, as the class says; true when
## the kiln's or the apothecary's next level is asked for.
func look(sim: Simulation) -> bool:
	var gathering: Gathering = sim.gathering
	_salvage = TripRules.salvaged(sim.works)
	# What the party will hold once this look's hauls are collected, before the kiln is fed.
	var held: Dictionary[StringName, int] = {}
	for resource: StringName in Content.resource_ids():
		held[resource] = sim.party.resource(resource)
	var free: Array[Hero] = []
	for hero: Hero in sim.party.bench:
		var state: Gathering.State = gathering.state_of(hero.id)
		if state == Gathering.State.OUT and gathering.ticks_left(hero.id) > 1:
			continue
		if state != Gathering.State.NONE:
			gathering.collect(hero.id)
			held[Content.area(gathering.area_of(hero.id)).resource] += gathering.haul_of(hero.id)
		free.append(hero)
	var works: Works = sim.works
	var building: bool = works.can_build(KILN)
	var kiln_gold: int = 0
	if building:
		kiln_gold = Content.workshop(KILN).level_gold[works.level(KILN)]
		works.build(KILN)
	if second_round.build(sim, kiln_gold):
		building = true
	_feed(sim, held, KILN)
	if second_round.playing:
		_feed(sim, held, RoundPlayer.APOTHECARY)
	for i: int in Content.great_work(BEACON).stages() - works.stage(BEACON):
		works.raise(BEACON)
	second_round.play(sim)
	var area: StringName = _area(sim, held)
	var next: StringName = GatherPlayer.next_colony_rank(sim)
	for hero: Hero in free:
		if _kept_for_rotation(sim, hero):
			continue
		var to: StringName = second_round.area_for(sim, hero, held, area, next)
		if to != &"":
			gathering.send(hero.id, to, _trip)
	return building


## Fills workshop [param id]'s queue from [param held], and takes what the batches cost out
## of it.
static func _feed(sim: Simulation, held: Dictionary[StringName, int], id: StringName) -> void:
	var level: int = sim.works.level(id)
	if level == 0:
		return
	var shop: WorkshopDef = Content.workshop(id)
	for i: int in shop.level_holds[level - 1] - sim.works.held(id):
		for resource: StringName in shop.inputs:
			if held[resource] < shop.inputs[resource]:
				return
		for resource: StringName in shop.inputs:
			held[resource] -= shop.inputs[resource]
		sim.works.queue(id)


## Counts what [param events], drained after a step, tell of the works, and gives each new
## row of [param series] the store's firebrick and the Beacon's stage.
func hear(sim: Simulation, events: Array[SimEvent], series: SimSeries) -> void:
	for event: SimEvent in events:
		match event.kind:
			SimEvent.Kind.TRIP_STARTED:
				trips += 1
			SimEvent.Kind.TRIP_COLLECTED:
				hauled[String(Content.resource_ids()[event.target_id])] += event.amount
			SimEvent.Kind.TRIP_FIND:
				var find: FindDef = Content.find(Content.find_ids()[event.target_id])
				if find.kind == FindDef.Kind.MATERIAL:
					salvaged[String(_salvage)] += event.amount
			SimEvent.Kind.BATCH_FIRED:
				if Content.workshop_ids()[event.source_id] == KILN:
					batches += 1
			SimEvent.Kind.WORKSHOP_BUILT:
				if Content.workshop_ids()[event.source_id] == KILN:
					kiln_levels[event.amount - 1] = SimSeries.hours_of(sim)
			SimEvent.Kind.GREAT_WORK_RAISED:
				if Content.great_work_ids()[event.source_id] == BEACON:
					beacon_stages[event.amount - 1] = SimSeries.hours_of(sim)
	second_round.hear(sim, events, series, _salvage)
	while _rows < series.rows.size():
		series.rows[_rows]["firebrick"] = sim.works.material(_firebrick())
		series.rows[_rows]["beacon"] = sim.works.stage(BEACON)
		_rows += 1


## Adds what the works did to [param summary].
func tell(sim: Simulation, summary: Dictionary) -> void:
	summary["trips"] = trips
	summary["hauled"] = hauled
	summary["salvaged"] = salvaged
	summary["batches"] = batches
	summary["firebrick"] = sim.works.material(_firebrick())
	summary["kiln_levels"] = kiln_levels
	summary["beacon_stages"] = beacon_stages
	second_round.tell(summary)


## The open area the bench is sent to (see the class), [param held] being what the party
## holds once the look's hauls are in and the kiln fed; empty with none open.
static func _area(sim: Simulation, held: Dictionary[StringName, int]) -> StringName:
	if sim.works.level(KILN) > 0:
		var kiln: WorkshopDef = Content.workshop(KILN)
		var most: StringName = &""
		var most_short: int = 0
		for resource: StringName in kiln.inputs:
			var short: int = kiln.inputs[resource] - held[resource]
			if short > most_short:
				most = resource
				most_short = short
		var for_kiln: StringName = GatherPlayer.area_of(sim, most) if most != &"" else &""
		if for_kiln != &"":
			return for_kiln
	var next: StringName = GatherPlayer.next_colony_rank(sim)
	if next != &"":
		var short_of: StringName = GatherPlayer.shortest(sim, next)
		var for_rank: StringName = GatherPlayer.area_of(sim, short_of) if short_of != &"" else &""
		if for_rank != &"":
			return for_rank
	var least: StringName = &""
	for id: StringName in Content.area_ids():
		if not sim.expedition.travel.is_open(id):
			continue
		if least == &"" or held[Content.area(id).resource] < held[Content.area(least).resource]:
			least = id
	return least


## True when, under --rotate, [param hero] is one the rotation would send down now.
func _kept_for_rotation(sim: Simulation, hero: Hero) -> bool:
	if not _rotating or hero.at_cap():
		return false
	for fielded: Hero in sim.party.heroes:
		if not fielded.at_cap():
			return false
	return true


static func _firebrick() -> StringName:
	return Content.great_work(BEACON).material
