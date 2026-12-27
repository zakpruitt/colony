class_name RunPlayer
extends RefCounted
## The player of a run of run_sim.gd: what it does before each step, as the run's options say
## (run_sim.gd tells what each of them means). [GatherPlayer] and [WorksPlayer] play the parts that
## need a memory of their own.

## Ticks between two looks at what waits for hours: the classes at camp, the heroes to rotate, the
## Colony's next rank, the cosmetics. A look every 30 seconds of play costs the run nothing it would
## see.
const LOOK_TICKS: int = 300

var buys_upgrades: bool = false
var buys_looks: bool = false
var spends_talents: bool = false
var travels: bool = false
var recruits: bool = false
var rotates: bool = false
## What plays --gather and --works; null without them.
var gather: GatherPlayer
var works: WorksPlayer
## The area it farms once the last area's guardian falls, or empty.
var farm: StringName = &""
## The real hours farming began at and the area's kills then; null before.
var farm_from: Variant = null
var farm_kills: Variant = null

var _sim: Simulation
## The least gold any upgrade's next rank costs: under it, nothing is asked for.
var _cheapest: int = 0
## Whether a point may wait to be spent: at the start, and after a level gained or a hero sent down.
var _spend_due: bool = true


func _init(sim: Simulation) -> void:
	_sim = sim
	_cheapest = _cheapest_price()


## Plays the part before step [param index] of the run, the first being 0.
func play(index: int) -> void:
	var looks: bool = index % LOOK_TICKS == 0
	if looks and recruits:
		_recruit()
	if looks and rotates:
		_rotate()
	if looks and gather != null:
		gather.look(_sim)
	# The camp applies an upgrade before the works a step, so on a step the kiln is asked to
	# be built no upgrade is asked for: the gold the look saw stays the kiln's.
	var building: bool = works != null and index % works.look_ticks == 0 and works.look(_sim)
	if buys_upgrades and not building and _sim.party.gold >= _cheapest:
		var cheapest: StringName = _sim.upgrades.cheapest_affordable(_sim.party)
		if cheapest != &"":
			_sim.camp.buy_upgrade(cheapest)
	if looks and buys_looks:
		_buy_looks()
	if spends_talents and _spend_due:
		TalentSpender.spend(_sim)
	_spend_due = false


## Hears [param event], drained after a step, and answers what it asks of a player.
func hear(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.UPGRADE_BOUGHT:
			_cheapest = _cheapest_price()
		SimEvent.Kind.HERO_FIELDED, SimEvent.Kind.LEVEL_UP:
			_spend_due = true
		SimEvent.Kind.AREA_OPENED:
			if travels and farm_from == null:
				_sim.set_destination(Content.area_ids()[event.amount], 1)
		SimEvent.Kind.GUARDIAN_SLAIN:
			var last: StringName = Content.area_ids().back()
			if farm != &"" and farm_from == null and _sim.expedition.travel.is_beaten(last):
				start_farming()


## Adds what its parts did to [param summary].
func tell(summary: Dictionary) -> void:
	if farm != &"":
		summary["farm"] = {"area": String(farm), "from_hours": farm_from, "kills_from": farm_kills}
	if gather != null:
		summary["gathers"] = gather.trips
	if works != null:
		works.tell(_sim, summary)


## Sends the party to stay in area [member farm] at its safe stage, auto-push off.
func start_farming() -> void:
	_sim.set_auto_push(false)
	var travel: AreaTravel = _sim.expedition.travel
	if farm == _sim.expedition.area:
		_sim.set_target_depth(_sim.expedition.last_stable_depth)
	else:
		travel.open[farm] = true
		_sim.set_destination(farm, maxi(travel.progress_of(farm).x, 1))
	farm_from = GamePace.real(_sim.seconds()) / 3600.0
	farm_kills = _sim.expedition.mastery.kills(farm)


## Asks to recruit each class waiting at camp whose request the party can pay.
func _recruit() -> void:
	for class_id: StringName in _sim.roster.waiting_at_camp():
		if _sim.roster.can_recruit(class_id):
			_sim.roster.recruit(class_id)


## Asks for each hero at camp whose turn it is to go down ([method is_due]), the lowest level first:
## of two for one spot that one goes, as the roster takes one at a time.
func _rotate() -> void:
	var due: Array[Hero] = _sim.party.bench.filter(is_due.bind(_sim))
	due.sort_custom(
		func(a: Hero, b: Hero) -> bool:
			return a.level < b.level or (a.level == b.level and a.id < b.id)
	)
	for hero: Hero in due:
		_sim.roster.swap(hero.id)


## True when --rotate sends [param hero], at camp in [param sim], down: it is below the cap and the
## hero in its role's spot is at it.
static func is_due(hero: Hero, sim: Simulation) -> bool:
	return not hero.at_cap() and sim.party.heroes[hero.def().role].at_cap()


## The least gold any upgrade's next rank costs, open or not; past every price when each is at
## its highest rank.
func _cheapest_price() -> int:
	var least: int = -1
	for id: StringName in Content.upgrade_ids():
		var price: int = _sim.upgrades.cost(id)
		if price >= 0 and (least < 0 or price < least):
			least = price
	return least if least >= 0 else 1 << 62


## Asks to buy, for the gold no upgrade rank is saved for, the cheapest cosmetic not owned and
## then the next cheapest while that gold lasts (see run_sim.gd). Nothing while an
## upgrade can be paid: that gold is the rank's.
func _buy_looks() -> void:
	var free: int = _sim.party.gold
	if free <= 0 or _sim.upgrades.cheapest_affordable(_sim.party) != &"":
		return
	var cheapest: int = -1
	var covered: int = 0
	for id: StringName in Content.upgrade_ids():
		var price: int = _sim.upgrades.cost(id)
		if price < 0 or not _sim.upgrades.is_open(id):
			continue
		cheapest = price if cheapest < 0 else mini(cheapest, price)
		if _sim.upgrades.has_resource_for(id, _sim.party):
			covered = maxi(covered, price)
	free -= maxi(cheapest, covered)
	var wanted: Array[CosmeticDef] = []
	for id: StringName in Content.cosmetic_ids():
		if not _sim.wardrobe.owns(id):
			wanted.append(Content.cosmetic(id))
	# Stable on equal prices: content order.
	wanted.sort_custom(func(a: CosmeticDef, b: CosmeticDef) -> bool: return a.price < b.price)
	for def: CosmeticDef in wanted:
		if def.price > free:
			return
		_sim.wardrobe.buy(def.id)
		free -= def.price
