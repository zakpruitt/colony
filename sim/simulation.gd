class_name Simulation
extends RefCounted
## The whole game state, advanced one fixed tick at a time.
##
## Every later system lives in here. The simulation never asks what time it
## is: something outside calls [method step], and each call is one tick.

## How many ticks make one second of game time.
const TICKS_PER_SECOND: int = 10
## The length of one tick in microseconds of game time.
const TICK_USEC: int = 1_000_000 / TICKS_PER_SECOND
## The format of [method to_save]. A save of any other version is refused.
const SAVE_VERSION: int = 13

## Ticks stepped since the simulation was created. Read-only outside this class.
var tick: int:
	get:
		return _tick
	set(_value):
		push_error("Simulation.tick is read-only; call step() to advance it")

## The endless levels of the area the party is in, made from the seed (each area has its own).
## Read-only.
var labyrinth: Labyrinth:
	get:
		return expedition.labyrinth

## The heroes, going down and benched, and their gold.
var party: Party
## Where the party is and what it is doing.
var expedition: Expedition
## The camp upgrades bought: the party's own, shared with every hero.
var upgrades: Upgrades
## Recruiting heroes and choosing the four who go down.
var roster: Roster
## Buying upgrades, by hand or by itself.
var camp: Camp
## The heroes' talent nodes, paragon points and fresh starts.
var training: Training
## The cosmetics the colony owns and what each class wears: looks, never power.
var wardrobe: Wardrobe
## The pets found, and the one going down with the party: [member Expedition.pets].
var pets: Pets
## Benched heroes away on gathering trips, and the hauls waiting at camp.
var gathering: Gathering
## The camp's workshops, the batches they fire and the materials they have made.
var works: Works
## The draught poured from the works' store and running, a boon to the whole party.
var draughts: Draughts
## The camp's notice board: requests for the party, counted from each step's events after the
## expedition has stepped, and paid when handed in.
var requests: Requests
## The trader the great works draw to the camp, and the offers he has while he is here.
var trader: Trader

var _seed: int
var _tick: int = 0
var _events: Array[SimEvent] = []


## A new game from [param seed_value], every area's stages of [param shape].
func _init(seed_value: int, shape: Labyrinth.Shape = Labyrinth.Shape.FLAT) -> void:
	_seed = seed_value
	party = Party.new()
	upgrades = party.upgrades
	var first := Labyrinth.new(seed_value, "", shape)
	expedition = Expedition.new(first, party, SimRng.new(seed_value).fork("expedition"))
	roster = Roster.new(party, expedition)
	camp = Camp.new(party, expedition)
	training = Training.new(party, expedition)
	wardrobe = Wardrobe.new(party)
	pets = expedition.pets
	works = Works.new(party, expedition)
	draughts = Draughts.new(party, expedition, works)
	gathering = Gathering.new(party, expedition, roster, camp, works, seed_value)
	roster.gathering = gathering
	requests = Requests.new(party, expedition, works, seed_value)
	trader = Trader.new(party, expedition, works, seed_value)


## The ticks [param minutes] game minutes last.
static func minutes_to_ticks(minutes: int) -> int:
	return minutes * 60 * TICKS_PER_SECOND


## Advances the simulation by exactly one tick.
func step() -> void:
	_tick += 1
	_events.append_array(camp.apply(_tick))
	_events.append_array(training.apply(_tick))
	_events.append_array(roster.apply(_tick))
	_events.append_array(gathering.apply(_tick))
	_events.append_array(works.apply(_tick))
	_events.append_array(draughts.apply(_tick))
	_events.append_array(wardrobe.apply(_tick))
	_events.append_array(pets.apply(_tick))
	_events.append_array(camp.buy_by_itself(_tick))
	expedition.step(_tick)
	var run_events: Array[SimEvent] = expedition.drain_events()
	_events.append_array(run_events)
	_events.append_array(requests.apply(_tick, run_events))
	_events.append_array(trader.apply(_tick))
	if _tick % CampRank.COUNT_EVERY == 0:
		_count_camp()


## Sets the depth the party heads for (1 or more), from the next tick.
func set_target_depth(depth: int) -> void:
	expedition.command_target_depth(depth)


## Turns auto-push (going one level deeper once the target depth is stable) on or off.
func set_auto_push(enabled: bool) -> void:
	expedition.auto_push = enabled


## Sets the party's pace: how hurt it may be before it rests after a fight. It applies
## from the next step and reports [constant SimEvent.Kind.ORDER_CHANGED]; an unknown value is
## ignored.
func set_pace(pace: Expedition.Pace) -> void:
	expedition.command_order(PartyOrders.PACE, pace)


## Sets the party's guardian order: under Hold it never enters a living guardian's
## chamber. It applies from the next step and reports [constant SimEvent.Kind.ORDER_CHANGED]; an
## unknown value is ignored.
func set_guardian_order(order: Expedition.GuardianOrder) -> void:
	expedition.command_order(PartyOrders.GUARDIANS, order)


## Sets the party's side path order: under Press on it turns onto no side path. It applies from
## the next step and reports [constant SimEvent.Kind.ORDER_CHANGED]; an unknown value is ignored.
func set_side_paths(order: Expedition.SidePaths) -> void:
	expedition.command_order(PartyOrders.SIDE_PATHS, order)


## Sends the party to [param stage] of area [param area_id]. If the area is open, the party
## finishes any fight it is in, leaves, spends [constant AreaTravel.JOURNEY_SECONDS] on the way
## and arrives alive, its health unchanged, at the start of that stage (or of the area's safe
## stage, if the stage asked for is beyond it), with the stage asked for as its target. A command
## for an area that is not open does nothing.
func set_destination(area_id: StringName, stage: int) -> void:
	expedition.travel.ask(area_id, stage)


## Calls off a destination asked for that the party has not left for yet: it stays in the area it
## is in. A journey under way goes on.
func cancel_destination() -> void:
	expedition.travel.call_off()


## Gives hero [param hero_id], going down or benched, the microskill [param skill_id] to hold in
## place of its own, at once: below its class's [method HeroClassDef.skill_level] it is what the
## hero will learn. Work under way keeps the workers it began with. True, told by
## [constant SimEvent.Kind.SKILL_CHOSEN]; false, with nothing changed, for a hero or a skill that
## does not exist.
func set_skill(hero_id: int, skill_id: StringName) -> bool:
	var hero: Hero = party.hero(hero_id)
	var place: int = Content.microskill_ids().find(skill_id)
	if hero == null or place < 0:
		return false
	hero.skill = skill_id
	_events.append(SimEvent.new(SimEvent.Kind.SKILL_CHOSEN, _tick, hero_id, place))
	return true


## Every event since the last call, oldest first, each stamped with its tick.
func drain_events() -> Array[SimEvent]:
	var drained: Array[SimEvent] = _events
	_events = []
	return drained


## Game time elapsed, in seconds.
func seconds() -> float:
	return float(_tick) / TICKS_PER_SECOND


## The most real time away, in seconds, played back on loading a save: the hours the upgrades
## give ([method Upgrades.away_hours]).
func away_cap_seconds() -> float:
	return upgrades.away_hours() * 3600.0


## A number that is equal for two simulations in the same state: the seed, the
## tick, the party, the expedition and the battle in progress.
func state_hash() -> int:
	var parts: Array = [_seed, _tick, party.hash_parts(), expedition.hash_parts()]
	# Only when one is bought, to keep the hash of a run without upgrades.
	if upgrades.any():
		parts.append(upgrades.hash_parts())
	# Only when on, to keep the hash of a run without auto-buy.
	if camp.auto_buy:
		parts.append("auto_buy")
	# Only when a cosmetic is owned (none can be worn before), to keep the hash of a run without.
	if wardrobe.any():
		parts.append(wardrobe.hash_parts())
	# Only once a pet is found (none can go down before), to keep the hash of a run without.
	if pets.any():
		parts.append(pets.hash_parts())
		if expedition.battle != null and expedition.battle.pet != null:
			parts.append(expedition.battle.pet.hash_parts())
	# Only while a hero has a trip, to keep the hash of a run without.
	if gathering.any():
		parts.append(gathering.hash_parts())
	# Only once a workshop or a great work's stage is built, to keep the hash of a run without.
	if works.any():
		parts.append(works.hash_parts())
	# Only while one runs, to keep the hash of a run that pours none.
	if draughts.running() != &"":
		parts.append(draughts.hash_parts())
	# Only once the board is open, to keep the hash of a run whose board is shut.
	if requests.is_open():
		parts.append(requests.hash_parts())
	# Only once he is known, to keep the hash of a run with no great work begun.
	if trader.is_known():
		parts.append(trader.hash_parts())
	# Only once a skill is practised, to keep the hash of a run with no quest done or gate opened.
	if party.skills.any():
		parts.append(party.skills.hash_parts())
	return hash(parts)


# --- Saving progress -----------------------------------------------------------


## The party's progress as plain values (numbers, strings, booleans, arrays and
## dictionaries), for a save file. Not the exact moment: see [method from_save].
func to_save() -> Dictionary:
	var ranks: Dictionary = {}
	for id: StringName in Content.upgrade_ids():
		ranks[String(id)] = upgrades.rank(id)
	var saved: Dictionary = {
		"version": SAVE_VERSION,
		"seed": _seed,
		"tick": _tick,
		"gold": party.gold,
		"last_stable_depth": expedition.last_stable_depth,
		"deepest_depth": expedition.deepest_depth,
		"target_depth": expedition.wanted_target,
		"auto_push": expedition.auto_push,
		"upgrades": ranks,
		"auto_buy": camp.auto_buy,
		"pace": PartyOrders.PACE_SAVED[expedition.pace],
		"guardian_order": PartyOrders.GUARDIAN_SAVED[expedition.guardian_order],
		"side_paths": PartyOrders.SIDE_PATHS_SAVED[expedition.side_paths],
	}
	RosterSave.write(party, saved)
	AreaSave.write(expedition, saved)
	ResourceSave.write(self, saved)
	WardrobeSave.write(self, saved)
	PetSave.write(self, saved)
	TripSave.write(self, saved)
	WorksSave.write(self, saved)
	DraughtSave.write(self, saved)
	RequestSave.write(self, saved)
	TraderSave.write(self, saved)
	PlansSave.write(self, saved)
	SkillSave.write(self, saved)
	return saved


## A simulation carrying on from saved progress, or null if [param data] has
## problems ([method save_problems] says which). Every hero stands up at the level its XP earns,
## alive and full, where revival would put the party: at its last stable depth, travelling,
## with every chamber freshly populated and no events pending. Every area's stages are of
## [param shape], which no save holds: it is what the caller plays.
static func from_save(
	data: Dictionary, shape: Labyrinth.Shape = Labyrinth.Shape.FLAT
) -> Simulation:
	if not save_problems(data).is_empty():
		return null
	var sim := Simulation.new(SaveChecks.whole(data["seed"]), shape)
	sim._tick = SaveChecks.whole(data["tick"])
	sim.party.gold = SaveChecks.whole(data["gold"])
	var ranks: Dictionary = data["upgrades"]
	for key: Variant in ranks:
		var id_text: String = key
		sim.upgrades.set_rank(StringName(id_text), SaveChecks.whole(ranks[key]))
	# Before the heroes, who stand up full at the maximum a stout draught gives.
	DraughtSave.read(sim, data)
	RosterSave.read(sim, data)
	var auto_push: bool = data["auto_push"]
	var stable: int = SaveChecks.whole(data["last_stable_depth"])
	var deepest: int = SaveChecks.whole(data["deepest_depth"])
	var target: int = SaveChecks.whole(data["target_depth"])
	AreaSave.read(sim, data)
	ResourceSave.read(sim, data)
	WardrobeSave.read(sim, data)
	PetSave.read(sim, data)
	TripSave.read(sim, data)
	WorksSave.read(sim, data)
	RequestSave.read(sim, data)
	TraderSave.read(sim, data)
	PlansSave.read(sim, data)
	SkillSave.read(sim, data)
	Arrival.from_save(sim.expedition, sim._tick, stable, deepest, target, auto_push)
	var auto_buy_on: bool = data["auto_buy"]
	sim.camp.restore(auto_buy_on)
	var pace_text: String = data["pace"]
	var order_text: String = data["guardian_order"]
	sim.expedition.pace = PartyOrders.PACE_SAVED.find(pace_text) as Expedition.Pace
	sim.expedition.guardian_order = (
		PartyOrders.GUARDIAN_SAVED.find(order_text) as Expedition.GuardianOrder
	)
	var side_text: String = data["side_paths"]
	sim.expedition.side_paths = (
		PartyOrders.SIDE_PATHS_SAVED.find(side_text) as Expedition.SidePaths
	)
	sim._count_camp()
	return sim


## Gives the heroes what the camp's rank now is worth.
func _count_camp() -> void:
	upgrades.standing = CampRank.xp_bonus(CampRank.now(self))


## Every reason [param data] cannot be loaded, one line each naming the field;
## empty when it can. Never raises an error, whatever the dictionary holds.
static func save_problems(data: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if not SaveChecks.is_whole(data.get("version")):
		problems.append("version: missing or not a whole number")
		return problems
	var version: int = SaveChecks.whole(data.get("version"))
	if version != SAVE_VERSION:
		problems.append("version: version %d, not %d" % [version, SAVE_VERSION])
		return problems
	if not SaveChecks.is_whole(data.get("seed")):
		problems.append("seed: missing or not a whole number")
	SaveChecks.check_whole(problems, data, "tick", 0)
	SaveChecks.check_whole(problems, data, "gold", 0)
	for field: String in ["last_stable_depth", "deepest_depth", "target_depth"]:
		SaveChecks.check_whole(problems, data, field, 1)
	if typeof(data.get("auto_push")) != TYPE_BOOL:
		problems.append("auto_push: missing or not true or false")
	if typeof(data.get("auto_buy")) != TYPE_BOOL:
		problems.append("auto_buy: missing or not true or false")
	_check_name(problems, data, "pace", PartyOrders.PACE_SAVED)
	_check_name(problems, data, "guardian_order", PartyOrders.GUARDIAN_SAVED)
	_check_name(problems, data, "side_paths", PartyOrders.SIDE_PATHS_SAVED)
	RosterSave.check(problems, data)
	var stable: Variant = data.get("last_stable_depth")
	var deepest: Variant = data.get("deepest_depth")
	if (
		SaveChecks.is_whole(stable)
		and SaveChecks.is_whole(deepest)
		and SaveChecks.whole(stable) > SaveChecks.whole(deepest)
	):
		problems.append("last_stable_depth: deeper than deepest_depth")
	_check_upgrades(problems, data.get("upgrades"))
	AreaSave.check(problems, data)
	ResourceSave.check(problems, data)
	WardrobeSave.check(problems, data)
	PetSave.check(problems, data)
	TripSave.check(problems, data)
	WorksSave.check(problems, data)
	DraughtSave.check(problems, data)
	RequestSave.check(problems, data)
	TraderSave.check(problems, data)
	PlansSave.check(problems, data)
	return problems


## Adds a problem unless [param data][[param field]] is one of [param names], naming the field.
static func _check_name(
	problems: PackedStringArray, data: Dictionary, field: String, names: Array[String]
) -> void:
	var value: Variant = data.get(field)
	if typeof(value) != TYPE_STRING or not names.has(value as String):
		problems.append(
			"%s: missing or not one of %s" % [field, ", ".join(PackedStringArray(names))]
		)


## Adds a problem for each saved upgrade rank that is not a known upgrade's
## whole rank from 0 to its maximum. Upgrades left out are rank 0.
static func _check_upgrades(problems: PackedStringArray, value: Variant) -> void:
	if not (value is Dictionary):
		problems.append("upgrades: missing or not a dictionary of ranks")
		return
	var ranks: Dictionary = value
	for key: Variant in ranks:
		if typeof(key) != TYPE_STRING:
			problems.append("upgrades: key %s is not an upgrade id" % str(key))
			continue
		var id_text: String = key
		var def: UpgradeDef = Content.upgrade(StringName(id_text))
		var where: String = "upgrades.%s" % id_text
		if def == null:
			problems.append("%s: unknown upgrade '%s'" % [where, id_text])
			continue
		var rank_value: Variant = ranks[key]
		if not SaveChecks.is_whole(rank_value):
			problems.append("%s: rank missing or not a whole number" % where)
		elif SaveChecks.whole(rank_value) < 0:
			problems.append("%s: rank %d is below 0" % [where, SaveChecks.whole(rank_value)])
		elif SaveChecks.whole(rank_value) > def.max_rank:
			problems.append(
				(
					"%s: rank %d is above the maximum %d"
					% [where, SaveChecks.whole(rank_value), def.max_rank]
				)
			)
