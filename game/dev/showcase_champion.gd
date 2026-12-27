class_name ShowcaseChampion
extends RefCounted
## The champion's moment of the [Showcase]: the first ordinary monster waiting in each chamber of
## the party's stage is crowned as the simulation crowns one ([Champions]), so whichever chamber
## the party walks into holds one, and the party is put a few tiles of course before the first of
## them. It meets a champion (its callout), fights it for [constant FIGHT_SECONDS] (its bar
## emptying) and slays it (its gains drawn large, its line in the journal). Seen once it is slain;
## the champions it did not meet are ordinary again as the moment ends. Its row in
## [constant Showcase.ROWS] names &"champion", which the showcase hands here rather than to
## [ShowcaseMoments].

## Tiles of course before the first crowned chamber the party is put.
const APPROACH: float = 2.0
## How many times a champion's health it is given, so the fight lasts until it is made to fall.
const TOUGHER: int = 10
## Seconds the fight is watched before the champion is made to fall, and the most the walk to it
## is waited for before the fight is cut to.
const FIGHT_SECONDS: float = 3.0
const WALK_SECONDS: float = 4.0

## The champion met, or -1 before one is.
var champion_id: int = -1
## Seconds into the moment it was met, or -1 before; and whether it has been slain.
var met_at: float = -1.0
var slain: bool = false
## Every monster crowned for the moment, and the health and damage each had before.
var _crowned: Array[Combatant] = []
var _health_was: PackedInt32Array = []
var _damage_was: PackedInt32Array = []


## Crowns a monster in each chamber of the party's stage that holds ordinary ones, and stands the
## party before the first; with none left there (the moments before cleared them), the party
## arrives on the stage again, and failing that on the next.
func begin(moments: ShowcaseMoments) -> void:
	champion_id = -1
	met_at = -1.0
	slain = false
	_crowned.clear()
	_health_was.clear()
	_damage_was.clear()
	moments.cuts.settle_now()
	if _crown_stage(moments):
		return
	var depth: int = moments.main.simulation.expedition.depth
	for stage: int in [depth, depth + 1]:
		moments.cuts.cut_to_depth(stage, stage)
		moments.cuts.settle_now()
		if _crown_stage(moments):
			return


## True once a champion has been slain, told of [param event] (null: the frame's state),
## [param moment_time] the seconds the moment has shown.
func watch(moments: ShowcaseMoments, event: SimEvent, moment_time: float) -> bool:
	if slain or _crowned.is_empty():
		return slain
	var battle: Battle = moments.main.simulation.expedition.battle
	if event != null:
		if event.kind == SimEvent.Kind.CHAMPION_MET and champion_id < 0:
			champion_id = event.source_id
			met_at = moment_time
		elif event.kind == SimEvent.Kind.CHAMPION_SLAIN and event.source_id == champion_id:
			slain = true
	elif met_at < 0.0 and battle == null and moment_time > WALK_SECONDS:
		moments.cuts.cut_to_fight()
	elif met_at >= 0.0 and moment_time - met_at >= FIGHT_SECONDS:
		var fighter: Combatant = battle.combatant(champion_id) if battle != null else null
		if fighter != null and fighter.is_alive():
			fighter.health = mini(fighter.health, 1)
	return slain


## The champions not met are ordinary monsters again in [param world]: their health, their
## damage and their look as they were, their marks taken off.
func end(world: World) -> void:
	for i: int in _crowned.size():
		var crowned: Combatant = _crowned[i]
		if crowned.id == champion_id:
			continue
		crowned.champion = false
		crowned.max_health = _health_was[i]
		crowned.health = mini(crowned.health, crowned.max_health)
		crowned.damage = _damage_was[i]
		var sprite: CharacterSprite = world.character(crowned.id)
		if sprite != null:
			ChampionMark.take_off(sprite)
	_crowned.clear()
	_health_was.clear()
	_damage_was.clear()


## Crowns the first ordinary monster waiting in each chamber of the party's stage and stands the
## party before the first of those chambers: false when no chamber there holds one.
func _crown_stage(moments: ShowcaseMoments) -> bool:
	var sim: Simulation = moments.main.simulation
	var depth: int = sim.expedition.depth
	var first: int = -1
	for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
		var held: Array[Combatant] = sim.expedition.chambers.monsters_in(depth, room.index)
		if held.is_empty() or Content.monster(held[0].def_id).guardian:
			continue
		var crowned: Combatant = held[0]
		_health_was.append(crowned.max_health)
		_damage_was.append(crowned.damage)
		crowned.champion = true
		crowned.max_health *= Champions.HEALTH_TIMES * TOUGHER
		crowned.health = crowned.max_health
		crowned.damage = roundi(crowned.damage * Champions.DAMAGE_TIMES)
		_crowned.append(crowned)
		if first < 0:
			first = room.index
	if first >= 0:
		moments.cuts.stand_before(first, APPROACH)
	return first >= 0
