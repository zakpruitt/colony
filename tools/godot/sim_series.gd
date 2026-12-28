class_name SimSeries
extends RefCounted
## What `python tools/dev.py sim` measures along a run, without changing it: the milestones
## every summary holds, each the real hours (through [GamePace]) at which it first held, and with
## --series a row of numbers every so many game minutes.
##
## Feed it every event the run drains, after each step ([method hear]). It only reads the
## simulation.

## The levels the "level" milestone lists: when the lowest of the heroes going down reached each.
const LEVELS: Array[int] = [10, 24, 50, 100]
## Every milestone, by its key in the summary, with the kinds of event after which it may first
## hold. Each is answered by the function of its name with a "_" before it, which returns true
## when it holds, or a dictionary of its parts (by id or level) to whether each holds.
const MILESTONES: Dictionary[String, Array] = {
	"area_opened": [SimEvent.Kind.AREA_OPENED],
	"guardian_beaten": [SimEvent.Kind.GUARDIAN_SLAIN],
	"tree_full": [SimEvent.Kind.TALENT_TAKEN],
	"level": [SimEvent.Kind.LEVEL_UP],
	"camp_maxed": [SimEvent.Kind.UPGRADE_BOUGHT],
	"colony_maxed": [SimEvent.Kind.UPGRADE_BOUGHT],
	"upgrade_maxed": [SimEvent.Kind.UPGRADE_BOUGHT],
	"four_capped": [SimEvent.Kind.LEVEL_UP],
	"all_capped": [SimEvent.Kind.LEVEL_UP, SimEvent.Kind.HERO_RECRUITED],
}

## One dictionary for each whole span of the run, oldest first; empty without a span.
var rows: Array[Dictionary] = []
## The real hours, to three decimals, at which the lowest hero going down first stood at each
## level: the first entry level 1's, the last the highest reached.
var level_hours: Array[float] = [0.0]
## The real hours, to two decimals, at which the colony first owned every cosmetic; null until
## then.
var wardrobe_full: Variant = null

var _sim: Simulation
## Ticks between rows; 0 for none.
var _span_ticks: int = 0
## True when each row also lists the benched heroes' levels ("bench_levels").
var _bench_rows: bool = false
## True when each row also counts the cosmetics owned ("looks").
var _looks_rows: bool = false
## Each milestone's real hours, or null; a dictionary of those for one with parts.
var _milestones: Dictionary = {}
## The milestones that may first hold after each kind of event, by kind.
var _heard: Dictionary[int, Array] = {}
var _gold_gained: int = 0
## How many of each resource the party has gathered since the run began, by its position in
## [method Content.resource_ids]: what it holds plus what it has paid.
var _gathered: Array[int] = []
var _span_gold: int = 0
var _span_xp: int = 0
var _span_wipes: int = 0
var _span_won: int = 0


## Measures [param sim], with a row every [param span_minutes] game minutes (none for 0), each
## listing the benched heroes' levels too when [param bench_rows] and counting the cosmetics owned
## when [param looks_rows].
func _init(
	sim: Simulation, span_minutes: float, bench_rows: bool = false, looks_rows: bool = false
) -> void:
	_sim = sim
	_bench_rows = bench_rows
	_looks_rows = looks_rows
	_gathered.resize(Content.resource_ids().size())
	if span_minutes > 0.0:
		_span_ticks = maxi(roundi(span_minutes * 60.0 * Simulation.TICKS_PER_SECOND), 1)
	for key: String in MILESTONES:
		var holds: Variant = _holds(key)
		if holds is Dictionary:
			var parts: Dictionary = {}
			for part: String in holds:
				parts[part] = null
			_milestones[key] = parts
		else:
			_milestones[key] = null
		for kind: int in MILESTONES[key]:
			if not _heard.has(kind):
				_heard[kind] = []
			_heard[kind].append(key)
		_note(key)


## Takes in [param events], the ones drained after the step just taken, and adds a row when a
## span ends on it.
func hear(events: Array[SimEvent]) -> void:
	for event: SimEvent in events:
		match event.kind:
			SimEvent.Kind.GOLD_GAINED:
				_gold_gained += event.amount
				_span_gold += event.amount
			SimEvent.Kind.XP_GAINED:
				# The heroes going down's alone: a benched hero's share is no hero's pace.
				if _fielded(event.target_id):
					_span_xp += event.amount
			SimEvent.Kind.PARTY_WIPED:
				_span_wipes += 1
			SimEvent.Kind.RESOURCE_GAINED:
				_gathered[event.target_id] += event.amount
			SimEvent.Kind.LEVEL_UP:
				_note_level()
			SimEvent.Kind.COSMETIC_BOUGHT:
				_note_wardrobe()
			SimEvent.Kind.ENCOUNTER_ENDED:
				if event.flag:
					_span_won += 1
		if _heard.has(event.kind):
			for key: String in _heard[event.kind]:
				_note(key)
	if _span_ticks > 0 and _sim.tick % _span_ticks == 0:
		rows.append(_row())


## Each milestone's real hours to two decimals, or null where it never held.
func milestones() -> Dictionary:
	return _milestones.duplicate(true)


## The real hours [param sim] has lasted, to two decimals.
static func hours_of(sim: Simulation) -> float:
	return roundf(GamePace.real(sim.seconds()) / 36.0) / 100.0


## Each upgrade's rank, by id.
static func upgrade_ranks(sim: Simulation) -> Dictionary:
	var ranks: Dictionary = {}
	for id: StringName in Content.upgrade_ids():
		ranks[String(id)] = sim.upgrades.rank(id)
	return ranks


## How many of each resource the party holds, by id.
static func resource_counts(sim: Simulation) -> Dictionary:
	var counts: Dictionary = {}
	for id: StringName in Content.resource_ids():
		counts[String(id)] = sim.party.resource(id)
	return counts


## How many of each resource the party has gathered since the run began, by id.
func _gathered_counts() -> Dictionary:
	var counts: Dictionary = {}
	var ids: Array[StringName] = Content.resource_ids()
	for i: int in ids.size():
		counts[String(ids[i])] = _gathered[i]
	return counts


## Each area's rank of mastery, in area order.
static func mastery_ranks(sim: Simulation) -> Array[int]:
	var ranks: Array[int] = []
	for id: StringName in Content.area_ids():
		ranks.append(sim.expedition.mastery.rank(id))
	return ranks


## Records the hour now for each level the lowest hero going down stands at for the first time.
func _note_level() -> void:
	var lowest: int = _sim.party.heroes[0].level
	for hero: Hero in _sim.party.heroes:
		lowest = mini(lowest, hero.level)
	while level_hours.size() < lowest:
		level_hours.append(roundf(_hours() * 1000.0) / 1000.0)


## Records the hour now as [member wardrobe_full] when the colony owns every cosmetic for the
## first time.
func _note_wardrobe() -> void:
	if wardrobe_full == null and _sim.wardrobe.owned().size() == Content.cosmetic_ids().size():
		wardrobe_full = roundf(_hours() * 100.0) / 100.0


## True when hero [param hero_id] is one of the four going down.
func _fielded(hero_id: int) -> bool:
	for hero: Hero in _sim.party.heroes:
		if hero.id == hero_id:
			return true
	return false


## The real hours the run has lasted.
func _hours() -> float:
	return GamePace.real(_sim.seconds()) / 3600.0


## The row for the span that ends now, starting the next.
func _row() -> Dictionary:
	var span_hours: float = GamePace.real_of_ticks(_span_ticks) / 3600.0
	var lowest: int = _sim.party.heroes[0].level
	var highest: int = lowest
	for hero: Hero in _sim.party.heroes:
		lowest = mini(lowest, hero.level)
		highest = maxi(highest, hero.level)
	var row: Dictionary = {
		"game_minutes": _sim.seconds() / 60.0,
		"real_hours": _hours(),
		"area": String(_sim.expedition.place),
		"stage": _sim.expedition.depth,
		"safe": _sim.expedition.last_stable_depth,
		"level_lowest": lowest,
		"level_highest": highest,
		"gold": _sim.party.gold,
		"gold_gained": _gold_gained,
		"gold_an_hour": roundi(_span_gold / span_hours),
		"xp_an_hour": roundi(_span_xp / float(_sim.party.heroes.size()) / span_hours),
		"upgrades": upgrade_ranks(_sim),
		"resources": resource_counts(_sim),
		"resources_gathered": _gathered_counts(),
		"wipes": _span_wipes,
		"fights_won": _span_won,
		"mastery": mastery_ranks(_sim),
	}
	if _bench_rows:
		var levels: Array[int] = []
		for hero: Hero in _sim.party.bench:
			levels.append(hero.level)
		row["bench_levels"] = levels
	if _looks_rows:
		row["looks"] = _sim.wardrobe.owned().size()
	_span_gold = 0
	_span_xp = 0
	_span_wipes = 0
	_span_won = 0
	return row


## Records the hour now for milestone [param key], or each of its parts, that holds for the
## first time.
func _note(key: String) -> void:
	var holds: Variant = _holds(key)
	var hours: float = roundf(_hours() * 100.0) / 100.0
	if holds is Dictionary:
		var parts: Dictionary = _milestones[key]
		var now: Dictionary = holds
		for part: String in now:
			if parts[part] == null and now[part]:
				parts[part] = hours
	elif holds and _milestones[key] == null:
		_milestones[key] = hours


## Whether milestone [param key] holds now: a bool, or a dictionary of its parts.
func _holds(key: String) -> Variant:
	return call("_" + key)


## Each area, by id, to whether it is open.
func _area_opened() -> Dictionary:
	var parts: Dictionary = {}
	for id: StringName in Content.area_ids():
		parts[String(id)] = _sim.expedition.travel.is_open(id)
	return parts


## Each area, by id, to whether its guardian has been beaten.
func _guardian_beaten() -> Dictionary:
	var parts: Dictionary = {}
	for id: StringName in Content.area_ids():
		parts[String(id)] = _sim.expedition.travel.is_beaten(id)
	return parts


## True when each hero going down holds every node of its class's tree.
func _tree_full() -> bool:
	for hero: Hero in _sim.party.heroes:
		var taken: Array[StringName] = hero.talents()
		for node: StringName in AbilityTree.nodes(hero.def()):
			if not taken.has(node):
				return false
	return true


## Each of [constant LEVELS], as text, to whether the lowest hero going down has reached it.
func _level() -> Dictionary:
	var lowest: int = _sim.party.heroes[0].level
	for hero: Hero in _sim.party.heroes:
		lowest = mini(lowest, hero.level)
	var parts: Dictionary = {}
	for level: int in LEVELS:
		parts[str(level)] = lowest >= level
	return parts


## True when every upgrade of the Camp's shelf is at its highest rank.
func _camp_maxed() -> bool:
	return _shelf_maxed(UpgradeDef.Shelf.CAMP)


## True when every upgrade of the Colony's shelf is at its highest rank.
func _colony_maxed() -> bool:
	return _shelf_maxed(UpgradeDef.Shelf.COLONY)


func _shelf_maxed(shelf: UpgradeDef.Shelf) -> bool:
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		if def.shelf == shelf and _sim.upgrades.rank(id) < def.max_rank:
			return false
	return true


## True when each hero going down is at [constant Hero.LEVEL_CAP].
func _four_capped() -> bool:
	return _all_at_cap(_sim.party.heroes)


## True when the colony holds a hero of every class in play and each is at
## [constant Hero.LEVEL_CAP].
func _all_capped() -> bool:
	var roster: Array[Hero] = _sim.party.roster()
	return roster.size() == Content.classes_in_play().size() and _all_at_cap(roster)


static func _all_at_cap(heroes: Array[Hero]) -> bool:
	for hero: Hero in heroes:
		if not hero.at_cap():
			return false
	return true


## Each upgrade, by id, to whether it is at its highest rank.
func _upgrade_maxed() -> Dictionary:
	var parts: Dictionary = {}
	for id: StringName in Content.upgrade_ids():
		parts[String(id)] = _sim.upgrades.rank(id) >= Content.upgrade(id).max_rank
	return parts
