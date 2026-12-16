class_name ShowcaseChampion
extends RefCounted
## The champion's moment of the [Showcase]: the first ordinary monster waiting in a chamber of the
## party's stage is crowned as the simulation crowns one ([Champions]), and the party is put a few
## tiles of course before that chamber, walking in. It meets the champion (its callout), fights it
## for [constant FIGHT_SECONDS] (its bar emptying) and slays it (its gains drawn large, its line in
## the journal). Seen once it is slain. Its row in [constant Showcase.ROWS] names &"champion",
## which the showcase hands here rather than to [ShowcaseMoments].

## Tiles of course before the champion's chamber the party is put.
const APPROACH: float = 2.0
## How many times a champion's health it is given, so the fight lasts until it is made to fall.
const TOUGHER: int = 10
## Seconds the fight is watched before the champion is made to fall, and the most the walk to it
## is waited for before the fight is cut to.
const FIGHT_SECONDS: float = 3.0
const WALK_SECONDS: float = 4.0

## The champion's id, or -1 when the stage had no chamber to crown one in.
var champion_id: int = -1
## Seconds into the moment it was met, or -1 before; and whether it has been slain.
var met_at: float = -1.0
var slain: bool = false


## Crowns a monster in the first chamber of the party's stage that holds ordinary ones, and stands
## the party before that chamber.
func begin(moments: ShowcaseMoments) -> void:
	champion_id = -1
	met_at = -1.0
	slain = false
	moments.settle_now()
	var sim: Simulation = moments.main.simulation
	var depth: int = sim.expedition.depth
	for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
		var held: Array[Combatant] = sim.expedition.chambers.monsters_in(depth, room.index)
		if held.is_empty() or Content.monster(held[0].def_id).guardian:
			continue
		var crowned: Combatant = held[0]
		crowned.champion = true
		crowned.max_health *= Champions.HEALTH_TIMES * TOUGHER
		crowned.health = crowned.max_health
		crowned.damage = roundi(crowned.damage * Champions.DAMAGE_TIMES)
		champion_id = crowned.id
		moments.stand_before(room.index, APPROACH)
		return


## True once the champion has been slain, told of [param event] (null: the frame's state),
## [param moment_time] the seconds the moment has shown.
func watch(moments: ShowcaseMoments, event: SimEvent, moment_time: float) -> bool:
	if slain or champion_id < 0:
		return slain
	var battle: Battle = moments.main.simulation.expedition.battle
	if event != null and event.source_id == champion_id:
		if event.kind == SimEvent.Kind.CHAMPION_MET:
			met_at = moment_time
		elif event.kind == SimEvent.Kind.CHAMPION_SLAIN:
			slain = true
	elif event == null and met_at < 0.0 and battle == null and moment_time > WALK_SECONDS:
		moments.cut_to_fight()
	elif event == null and met_at >= 0.0 and moment_time - met_at >= FIGHT_SECONDS:
		var fighter: Combatant = battle.combatant(champion_id) if battle != null else null
		if fighter != null and fighter.is_alive():
			fighter.health = mini(fighter.health, 1)
	return slain
