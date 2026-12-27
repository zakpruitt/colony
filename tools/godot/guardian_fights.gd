class_name GuardianFights
extends RefCounted
## Parties against one area's guardian, where it first stands. A fight is a [Battle] in the room a
## winding game of its seed has there, with what that game puts in it, played to its end or to the
## time limit an [Expedition] gives it; or watched for a minute, with foes who do not fall
## ([method watch]). A seed's room and dice are the same for every party and level.

## How long a fight is watched, in seconds of play.
const WATCHED_SECONDS: float = 60.0
## How many ordinary monsters a party is watched against.
const ORDINARY_MONSTERS: int = 3
## The health of a foe that does not fall.
const NEVER_FALLS: int = 1_000_000_000


## What a party's fights at one level came to.
class Outcome:
	extends RefCounted
	## The class of each hero who fought them, front first.
	var fought: Array[StringName] = []
	var wins: int = 0
	## Of the fights won, all together: their ticks, the health the party had left and its most.
	var ticks: int = 0
	var health: int = 0
	var max_health: int = 0
	## In how many of the fights won each class lay fallen at the end.
	var fallen: Dictionary[StringName, int] = {}

	func add(battle: Battle) -> void:
		fought = GuardianFights.classes_in(battle)
		if battle.result() != Battle.Result.HEROES_WON:
			return
		wins += 1
		ticks += battle.tick
		for hero: Combatant in battle.heroes:
			health += hero.health
			max_health += hero.max_health
		GuardianFights.count_fallen(battle, fallen)


var area: AreaDef

var _camp: Upgrades
var _seeds: int
var _labyrinths: Dictionary[int, Labyrinth] = {}


## The guardian of [param area_in] against parties under [param camp], on seeds 1 to [param seeds].
func _init(area_in: AreaDef, camp: Upgrades, seeds: int) -> void:
	area = area_in
	_camp = camp
	_seeds = seeds


## The lowest level at which [param classes] win two of three of their fights, and what those came
## to, as a row's part: found by halving, so at the level under it they were seen not to. Level 0
## when no level up to [constant Hero.LEVEL_CAP] is enough; the level under it is then the cap.
func lowest_level(classes: Array[StringName]) -> Dictionary:
	var needed: int = ceili(_seeds * 2 / 3.0)
	var lost_at: int = 0
	var won_at: int = Hero.LEVEL_CAP + 1
	var lost := Outcome.new()
	var won := Outcome.new()
	var fought: Array[StringName] = []
	while won_at - lost_at > 1:
		var level: int = (lost_at + won_at) / 2
		var outcome: Outcome = at_level(classes, level)
		fought = outcome.fought
		if outcome.wins >= needed:
			won_at = level
			won = outcome
		else:
			lost_at = level
			lost = outcome
	return {
		"fought": fought,
		"level": won_at if won_at <= Hero.LEVEL_CAP else 0,
		"wins": won.wins,
		"wins_a_level_lower": lost.wins,
		"ticks": won.ticks,
		"health": won.health,
		"max_health": won.max_health,
		"fallen": won.fallen,
	}


## The fights of [param classes], all at [param level]: one for each seed.
func at_level(classes: Array[StringName], level: int) -> Outcome:
	var heroes: Array[Hero] = PartyStand.party(classes, level, _camp)
	var outcome := Outcome.new()
	for seed_value: int in range(1, _seeds + 1):
		var battle: Battle = begin(seed_value, heroes)
		play(battle)
		outcome.add(battle)
	return outcome


## The fight of [param heroes] on seed [param seed_value], its first tick still to come: against
## what the guardian's room holds, or in that room against [param foes].
func begin(seed_value: int, heroes: Array[Hero], foes: Array[Combatant] = []) -> CountedBattle:
	if not _labyrinths.has(seed_value):
		_labyrinths[seed_value] = Labyrinth.new(
			seed_value, AreaTravel.label(area.id), Labyrinth.Shape.WINDING
		)
	var labyrinth: Labyrinth = _labyrinths[seed_value]
	var stage: LabyrinthLevel = labyrinth.level(area.guardian_stage)
	var room: LabyrinthChamber = stage.chambers[ChamberRules.way_on_room(stage.course)]
	var rng: SimRng = SimRng.new(seed_value).fork("expedition")
	var against: Array[Combatant] = foes
	if against.is_empty():
		against = ChamberRules.monsters_of(labyrinth, area, rng, stage.depth, room.index, 0)
	var fighters: Array[Combatant] = []
	for hero: Hero in heroes:
		# Kept from fight to fight, where it breaks ties between actions.
		hero.used.clear()
		fighters.append(hero.combatant())
	var came_in: float = stage.course.stretch_of(room.index).x
	return (
		CountedBattle
		. new(
			fighters,
			against,
			room.floor_columns().x,
			room.floor_columns().y,
			stage.course.heading_at(came_in) > 0,
			# A game numbers its own fights from 1.
			rng.fork("battle/0")
		)
	)


## Plays [param battle] to its end or for [param seconds] of play: left out, the most an
## [Expedition] gives a fight, after which the heroes have lost it.
static func play(battle: Battle, seconds: float = Expedition.BATTLE_LIMIT_SECONDS) -> void:
	for tick: int in Combatant.seconds_to_ticks(seconds):
		if battle.result() != Battle.Result.ONGOING:
			return
		battle.step()


## The fight of [param classes], all at [param level], on seed [param seed_value], after
## [constant WATCHED_SECONDS] of play: against the guardian or, if [param ordinary], against
## [constant ORDINARY_MONSTERS] of its area's other monsters. None of the foes can fall, so it ends
## sooner only if every hero does.
func watch(
	seed_value: int, classes: Array[StringName], level: int, ordinary: bool
) -> CountedBattle:
	var foes: Array[Combatant] = []
	if ordinary:
		foes = _ordinary_monsters()
	var battle: CountedBattle = begin(seed_value, PartyStand.party(classes, level, _camp), foes)
	for foe: Combatant in battle.monsters:
		foe.max_health = NEVER_FALLS
		foe.health = NEVER_FALLS
	play(battle, WATCHED_SECONDS)
	return battle


## The class of each hero of [param battle], front first.
static func classes_in(battle: Battle) -> Array[StringName]:
	var classes: Array[StringName] = []
	for hero: Combatant in battle.heroes:
		classes.append(hero.def_id)
	return classes


## Adds one to [param counts] for the class of each hero of [param battle] who lies fallen.
static func count_fallen(battle: Battle, counts: Dictionary[StringName, int]) -> void:
	for hero: Combatant in battle.heroes:
		if not hero.is_alive():
			counts[hero.def_id] = counts.get(hero.def_id, 0) + 1


## Ordinary monsters of the area as the guardian's stage has them, one of each kind that has
## appeared by then, the first kinds again if there are fewer.
func _ordinary_monsters() -> Array[Combatant]:
	var kinds: Array[StringName] = []
	for i: int in area.monsters.size():
		if area.monster_stages[i] <= area.guardian_stage:
			kinds.append(area.monsters[i])
	var monsters: Array[Combatant] = []
	for i: int in ORDINARY_MONSTERS:
		var def: MonsterDef = Content.monster(kinds[i % kinds.size()])
		var level: int = area.level_at(area.guardian_stage)
		monsters.append(Combatant.from_monster(def, level, Expedition.FIRST_MONSTER_ID + i))
	return monsters
