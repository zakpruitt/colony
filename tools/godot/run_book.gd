class_name RunBook
extends RefCounted
## What happened in a run of run_sim.gd, counted from the events it drains: the fights and who fell
## in them, the quests, the champions, what the guardians cost, and when things first happened.
## [SimSeries] measures what the simulation itself holds.

## The firsts --timeline reports, in order.
const TIMELINE_KEYS: Array[String] = [
	"level_2",
	"level_5",
	"depth_2",
	"depth_5",
	"upgrade_affordable",
	"guardian_met",
	"guardian_beaten",
]

## The game seconds each hero first held every node of its class at, by the hero's id.
var full_at: Dictionary[int, float] = {}
## The caches the party opened.
var caches: int = 0

var _won: int = 0
var _lost: int = 0
var _wipes: int = 0
var _champions: Dictionary[String, int] = {"met": 0, "slain": 0}
var _quests: Dictionary[String, int] = {"done": 0, "missed": 0, "gold": 0, "xp": 0}
## Monsters slain, by id.
var _kills: Dictionary[String, int] = {}
## The game seconds of each of [constant TIMELINE_KEYS] that has happened.
var _firsts: Dictionary[String, float] = {}
## The game seconds of the first win over the Slime King, null before it, and the wipes before it.
var _king_won: Variant = null
var _wipes_before_king: int = 0
var _guardians: GuardianBook = GuardianBook.new()
## Each microskill, by id, to the real hours each rank past the first was reached at, by rank.
var _skills: Dictionary[String, Dictionary] = {}


func _init(sim: Simulation) -> void:
	_skills = _skill_ranks(sim)


## Hears [param event], drained after a step of [param sim] that began in [param fight] (null for no
## fight): a battle can end within the step, and its dead are named by it.
func hear(sim: Simulation, event: SimEvent, fight: Battle) -> void:
	_guardians.hear(event, sim.expedition.battle)
	match event.kind:
		SimEvent.Kind.ENCOUNTER_STARTED:
			if _holds_guardian(sim.expedition.battle):
				_first("guardian_met", sim)
		SimEvent.Kind.GUARDIAN_SLAIN:
			_first("guardian_beaten", sim)
			if _king_won == null and _slain(event, fight) == &"slime_king":
				_king_won = sim.seconds()
		SimEvent.Kind.DEPTH_CHANGED:
			if event.amount == 2 or event.amount == 5:
				_first("depth_%d" % event.amount, sim)
		SimEvent.Kind.LEVEL_UP:
			var lowest: int = _lowest_level(sim.party)
			if lowest >= 2:
				_first("level_2", sim)
			if lowest >= 5:
				_first("level_5", sim)
		SimEvent.Kind.ENCOUNTER_ENDED:
			_won += int(event.flag)
			_lost += int(not event.flag)
		SimEvent.Kind.PARTY_WIPED:
			_wipes += 1
			_wipes_before_king += int(_king_won == null)
		SimEvent.Kind.CACHE_OPENED:
			caches += 1
		SimEvent.Kind.QUEST_DONE:
			_quests["done"] += 1
			_quests[_quest_pays(event)] += event.amount
		SimEvent.Kind.QUEST_MISSED:
			_quests["missed"] += 1
		SimEvent.Kind.SKILL_RANKED:
			var skill := String(Content.microskill_ids()[event.target_id])
			_skills[skill][str(event.amount)] = SimSeries.hours_of(sim)
		SimEvent.Kind.CHAMPION_MET:
			_champions["met"] += 1
		SimEvent.Kind.CHAMPION_SLAIN:
			_champions["slain"] += 1
		SimEvent.Kind.TALENT_TAKEN:
			_note_talent(sim, event.source_id)
		SimEvent.Kind.DIED:
			var kind := String(_slain(event, fight))
			if kind != "":
				_kills[kind] = _kills.get_or_add(kind, 0) + 1


## Notes when the party first holds the price of an upgrade, which no event tells.
func note_affordable(sim: Simulation) -> void:
	if not _firsts.has("upgrade_affordable"):
		if sim.upgrades.cheapest_affordable(sim.party) != &"":
			_first("upgrade_affordable", sim)


## The game seconds of each of [constant TIMELINE_KEYS], null for one that did not happen.
func timeline() -> Dictionary:
	var times: Dictionary = {}
	for key: String in TIMELINE_KEYS:
		times[key] = _firsts.get(key, null)
	return times


## Adds what every run counts to [param summary].
func tell(summary: Dictionary) -> void:
	summary["battles_won"] = _won
	summary["battles_lost"] = _lost
	summary["wipes"] = _wipes
	summary["kills"] = _kills
	summary["slime_king_won"] = _king_won
	summary["wipes_before_slime_king"] = _wipes_before_king
	summary["champions"] = _champions
	summary["quests"] = _quests
	summary["guardians"] = _guardians.won
	summary["skill_ranks"] = _skills


## Records now as the time of [param key], unless that first already happened.
func _first(key: String, sim: Simulation) -> void:
	if not _firsts.has(key):
		_firsts[key] = sim.seconds()


## The id of the monster [param event] tells the death of, by [param fight]; empty for a hero's.
static func _slain(event: SimEvent, fight: Battle) -> StringName:
	var dead: Combatant = fight.combatant(event.source_id) if fight != null else null
	return dead.def_id if dead != null and dead.team == Combatant.Team.MONSTERS else &""


## Records now as when hero [param hero_id] first held every node of its class, if it does.
func _note_talent(sim: Simulation, hero_id: int) -> void:
	var hero: Hero = sim.party.hero(hero_id)
	if hero == null or full_at.has(hero_id):
		return
	if AbilityTree.open(hero.def(), hero.talents()).is_empty():
		full_at[hero_id] = sim.seconds()


## What the quest of [param event], a QUEST_DONE, paid in: "gold" or "xp".
static func _quest_pays(event: SimEvent) -> String:
	var def: QuestDef = Content.quest(Content.quest_ids()[event.target_id])
	return "xp" if def.reward == QuestDef.Reward.XP else "gold"


## Each microskill, by id, to the real hours each rank past the first was reached at, by rank: the
## hour now for one [param sim]'s party has already, null for the others.
static func _skill_ranks(sim: Simulation) -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	for id: StringName in Content.microskill_ids():
		var hours: Dictionary = {}
		for rank: int in range(2, SkillRanks.TOP + 1):
			var reached: Variant = null
			if sim.party.skills.rank(id) >= rank:
				reached = SimSeries.hours_of(sim)
			hours[str(rank)] = reached
		found[String(id)] = hours
	return found


## The level of the party's lowest hero.
static func _lowest_level(party: Party) -> int:
	var lowest: int = party.heroes[0].level
	for hero: Hero in party.heroes:
		lowest = mini(lowest, hero.level)
	return lowest


## True if [param battle] is against a guardian.
static func _holds_guardian(battle: Battle) -> bool:
	if battle == null:
		return false
	for monster: Combatant in battle.monsters:
		if Content.monster(monster.def_id).guardian:
			return true
	return false
