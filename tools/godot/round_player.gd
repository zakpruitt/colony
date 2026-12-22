class_name RoundPlayer
extends RefCounted
## The camp's second round as the --works player ([WorksPlayer] in run_sim.gd) plays it at each
## look, and what it counted.
##
## At a look it builds the apothecary's next level when the gold left after the kiln's next (if
## that is built on the same look) pays it, queues tonics while the apothecary holds fewer
## batches than its level allows, pours a draught when none runs and the store holds its price,
## hands in every request that is done and takes down each one not done whose area is not the one
## the party is in, and deals with the trader ([TraderPlayer]). A benched hero goes to its
## class's knack area when that area is open, the
## works' next batch or the Colony's next rank is short of the area's resource, and the kiln's
## next batch is short of nothing but what that area gives. Made not [member playing]
## (--no-round) it plays none of that and only counts.

const APOTHECARY: StringName = &"apothecary"
## The workshop a knack trip gives way to.
const KILN: StringName = &"kiln"
## The draughts it pours: [constant LUCKY] while an upgrade has a rank to buy, else
## [constant WISE] while a hero is under the cap, else [constant KEEN].
const LUCKY: StringName = &"lucky_draught"
const WISE: StringName = &"wise_draught"
const KEEN: StringName = &"keen_draught"

## False under --no-round: no apothecary, no draught, no hand-in and no knack area.
var playing: bool = true
## The finds the hauls collected brought, by find id.
var finds: Dictionary[String, int] = {}
## The gold the finds collected gave.
var find_gold: int = 0
## Every tonic the store took in: brewed, salvaged, and given for requests and by the trader.
var tonics: int = 0
## The real hours each level of the apothecary was built, null until it is.
var apothecary_levels: Array = []
## The draughts poured, by id.
var draughts: Dictionary[String, int] = {}
## The requests handed in, by kind (lower case).
var requests: Dictionary[String, int] = {}
## The requests taken down.
var requests_dismissed: int = 0
## The gold the requests handed in paid.
var request_gold: int = 0
## The materials the requests handed in gave, by material id.
var request_materials: Dictionary[String, int] = {}
## The camp's trader, dealt with at the same look.
var trader: TraderPlayer
## The Elder Tree, watered at the same look.
var tree: TreePlayer
## Ticks a draught was running.
var _draught_ticks: int = 0
## How many of the --series rows have been given the round's columns.
var _rows: int = 0
## Each class's knack area, by class id, as data gives it: read before a run that leaves the
## knacks out (--no-knacks) clears them, so its heroes still go where their knack would be.
var _knacks: Dictionary[StringName, StringName] = {}


func _init(plays: bool, trades: bool, waters: bool) -> void:
	playing = plays
	trader = TraderPlayer.new(plays and trades)
	tree = TreePlayer.new(plays and waters)
	trader.never = &"" if waters else TreePlayer.TREE
	for id: StringName in Content.hero_class_ids():
		_knacks[id] = Content.hero_class(id).knack if plays else &""
	for id: StringName in Content.find_ids():
		finds[String(id)] = 0
	for id: StringName in Content.draught_ids():
		draughts[String(id)] = 0
	for kind: String in RequestDef.Kind.keys():
		requests[kind.to_lower()] = 0
	for id: StringName in Content.material_ids():
		request_materials[String(id)] = 0
	apothecary_levels.resize(Content.workshop(APOTHECARY).levels())


## Leaves every class's knack out of this process's content: no haul is raised by one.
static func leave_out_knacks() -> void:
	for id: StringName in Content.hero_class_ids():
		Content.hero_class(id).knack = &""


## Leaves every trip's finds out of this process's content: no trip turns one up.
static func leave_out_finds() -> void:
	for id: StringName in Content.trip_ids():
		Content.trip(id).find_chance = 0.0


## Asks for the apothecary's next level when it is open and the party's gold, less
## [param kiln_gold] (the kiln's level asked for on this look, 0 for none), pays it; true when
## asked.
func build(sim: Simulation, kiln_gold: int) -> bool:
	if not playing or not sim.works.can_build(APOTHECARY):
		return false
	var def: WorkshopDef = Content.workshop(APOTHECARY)
	if sim.party.gold - kiln_gold < def.level_gold[sim.works.level(APOTHECARY)]:
		return false
	sim.works.build(APOTHECARY)
	return true


## Waters the tree, pours the draught of the moment when none runs and the store holds its price
## over what is set aside for the tree, hands in every
## request that is done and takes down each one not done in an area the party is not in.
func play(sim: Simulation) -> void:
	if not playing:
		return
	tree.play(sim)
	if sim.draughts.running() == &"":
		var draught: StringName = _draught(sim)
		var spare: int = sim.works.material(_tonic()) - tree.aside(sim)
		if sim.draughts.can_pour(draught) and spare >= Content.draught(draught).price:
			sim.draughts.pour(draught)
	for place: int in Requests.PLACES:
		if sim.requests.done_at(place):
			sim.requests.hand_in(place)
		elif sim.requests.area_at(place) not in [&"", sim.expedition.place]:
			sim.requests.dismiss(place)
	trader.play(sim)


## Where [param hero] goes on a trip: its class's knack area when that area is open,
## [method needed] says its resource is short and the kiln's next batch is short of nothing else,
## else [param otherwise].
func area_for(
	sim: Simulation,
	hero: Hero,
	held: Dictionary[StringName, int],
	otherwise: StringName,
	next: StringName
) -> StringName:
	var knack: StringName = _knacks.get(hero.class_id, &"")
	if knack == &"" or not sim.expedition.travel.is_open(knack):
		return otherwise
	var resource: StringName = Content.area(knack).resource
	var kiln: WorkshopDef = Content.workshop(KILN)
	if sim.works.level(KILN) > 0:
		for input: StringName in kiln.inputs:
			if input != resource and held[input] < kiln.inputs[input]:
				return otherwise
	return knack if needed(sim, held, resource, next) else otherwise


## True when a built workshop's next batch asks more of [param resource] than [param held] (what
## the party holds once the look's hauls are in and the workshops fed) holds, or the Colony's
## cheapest next rank [param next] (&"" for none) does.
static func needed(
	sim: Simulation, held: Dictionary[StringName, int], resource: StringName, next: StringName
) -> bool:
	for id: StringName in Content.workshop_ids():
		var inputs: Dictionary[StringName, int] = Content.workshop(id).inputs
		if sim.works.level(id) > 0 and inputs.get(resource, 0) > held[resource]:
			return true
	if next == &"":
		return false
	var def: UpgradeDef = Content.upgrade(next)
	if not def.every_resource and def.resource != resource:
		return false
	return sim.upgrades.resource_cost(next) > held[resource]


## Counts what [param events], drained after a step, tell of the round, the salvage of the step
## having gone to [param salvage]; gives each new row of [param series] the tonics held and the
## draught running.
func hear(sim: Simulation, events: Array[SimEvent], series: SimSeries, salvage: StringName) -> void:
	if sim.draughts.running() != &"":
		_draught_ticks += 1
	var before: int = tonics
	for event: SimEvent in events:
		trader.hear(event)
		tree.hear(event, _hours(sim.seconds()))
		match event.kind:
			SimEvent.Kind.TRIP_FIND:
				var find: FindDef = Content.find(Content.find_ids()[event.target_id])
				finds[String(find.id)] += 1
				if find.kind == FindDef.Kind.GOLD:
					find_gold += event.amount
				elif find.kind == FindDef.Kind.MATERIAL and salvage == _tonic():
					tonics += event.amount
			SimEvent.Kind.BATCH_FIRED:
				if Content.workshop_ids()[event.source_id] == APOTHECARY:
					tonics += event.amount
			SimEvent.Kind.WORKSHOP_BUILT:
				if Content.workshop_ids()[event.source_id] == APOTHECARY:
					apothecary_levels[event.amount - 1] = _hours(sim.seconds())
			SimEvent.Kind.DRAUGHT_POURED:
				draughts[String(Content.draught_ids()[event.source_id])] += 1
			SimEvent.Kind.REQUEST_PAID:
				var request: RequestDef = Content.request(Content.request_ids()[event.target_id])
				var kind: String = RequestDef.Kind.keys()[request.kind]
				requests[kind.to_lower()] += 1
				request_gold += event.amount
				if request.material != &"":
					request_materials[String(request.material)] += request.material_count
				if request.material == _tonic():
					tonics += request.material_count
			SimEvent.Kind.TRADE_DONE:
				if Content.trade(Content.trade_ids()[event.target_id]).gives == _tonic():
					tonics += event.amount
			SimEvent.Kind.REQUEST_DISMISSED:
				requests_dismissed += 1
	tree.save_from(tonics - before)
	while _rows < series.rows.size():
		series.rows[_rows]["tonics"] = sim.works.material(_tonic())
		series.rows[_rows]["draught"] = String(sim.draughts.running())
		_rows += 1


## Adds what the round did to [param summary].
func tell(summary: Dictionary) -> void:
	summary["finds"] = finds
	summary["find_gold"] = find_gold
	summary["tonics"] = tonics
	summary["apothecary_levels"] = apothecary_levels
	summary["draughts"] = draughts
	summary["draught_hours"] = roundf(GamePace.real_of_ticks(_draught_ticks) / 36.0) / 100.0
	summary["requests"] = requests
	summary["requests_dismissed"] = requests_dismissed
	summary["request_gold"] = request_gold
	summary["request_materials"] = request_materials
	trader.tell(summary)
	tree.tell(summary)


## The draught of the moment (see the class).
static func _draught(sim: Simulation) -> StringName:
	for id: StringName in Content.upgrade_ids():
		if sim.upgrades.rank(id) < Content.upgrade(id).max_rank:
			return LUCKY
	for hero: Hero in sim.party.roster():
		if not hero.at_cap():
			return WISE
	return KEEN


static func _tonic() -> StringName:
	return Content.workshop(APOTHECARY).output


## [param seconds] of game time as real hours, to two decimals.
static func _hours(seconds: float) -> float:
	return roundf(GamePace.real(seconds) / 36.0) / 100.0
