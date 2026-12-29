class_name CharmerLook
extends AbilityLook
## The look of one of the Charmer's abilities: what [CharmerDrawer] hands the ability's events and
## acts to. Shared by the four: the snake stretched out from the hood ([CharmerNeck]), the jaws that
## close over whoever it bites ([CharmerJaws]), and whom a landing will reach.


## Those a landing reached, each with where it was struck.
class Reached:
	extends RefCounted
	var ids := PackedInt32Array()
	var at := PackedVector2Array()


## Seconds a wind-up's act is kept past its time, for the use to find it.
const SLACK: float = 0.1
## Seconds one is kept whose target has fallen, for the next to find it: that begins a tick later.
const HANGS_ON: float = 0.15
## The enemies when there is no fight.
const NOBODY: Array[Combatant] = []

var drawer: CharmerDrawer
## The snake as this shows it, stretched out from the hood or not, its jaws, and what else this
## paints in one stroke.
var snake := CharmerSnake.new()
var neck := CharmerNeck.new(self)
var jaws := CharmerJaws.new(self)
var ink := CharmerInk.new()


func _init(by: CharmerDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	snake.dress(tone(), drawer.dark)
	jaws.dress(tone(), drawer.dark)


## Paints on [param canvas], behind the figures, what [param act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


## What [param act] shows at its age that gives no light, [param behind] the figures or over them,
## as last laid; null for nothing.
func unlit(_act: ClassDrawer.Act, _behind: bool) -> CharmerInk:
	return null


## The use of the ability that [param act] was begun for in the wind-up never comes. The act ends
## with this, unless the look gives it an end of its own and returns true.
func dropped(_act: ClassDrawer.Act) -> bool:
	return false


## [param event] of the fight, of one of [constant CharmerDrawer.HEARD], whoever's it is.
func heard(_event: SimEvent) -> void:
	pass


# --- Whom, and when ---------------------------------------------------------------


## The tick it is.
func now() -> int:
	return drawer.world().simulation.tick


## When tick [param due] comes, in game seconds after tick [param from].
static func when(due: int, from: int) -> float:
	return float(due - from) / Simulation.TICKS_PER_SECOND


## Whom the landing being handed to this look reached.
func those_reached() -> Reached:
	var those := Reached.new()
	for i: int in drawer.reached_count():
		those.ids.append(drawer.reached(i))
		those.at.append(drawer.reached_at(i, true))
	return those


## Where the [param index]th of [param those] is struck: on it while it stands, or on what has it
## inside.
func struck_at(those: Reached, index: int) -> Vector2:
	var id: int = those.ids[index]
	if not drawer.standing(id):
		return those.at[index]
	return seen_middle(id) if drawer.faces.is_there(id) else drawer.middle_of(id)


## The middle of the body of fighter [param id], who stands, where its figure is drawn: it lunges
## and is knocked back with that.
func seen_middle(id: int) -> Vector2:
	return drawer.place_of(id) + drawer.world().character(id).seat.rig_shift()


## The lowest row over the floor that fighter [param id], who stands, stands on.
func foot_row(id: int) -> float:
	return drawer.world().character(id).position.y - 1.0


## Whether [param effect] of fighter [param user]'s, used on fighter [param target], would land on
## enemy [param id] now.
func would_reach(effect: AbilityEffect, user: int, target: int, id: int) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null or effect == null or not drawer.standing(id):
		return false
	var by: Combatant = battle.combatant(user)
	var aimed: Combatant = battle.combatant(target)
	var enemy: Combatant = battle.combatant(id)
	if by == null or aimed == null or enemy == null:
		return false
	return BattleAbilities.lands_on(battle, by, effect, aimed, enemy, aimed.x)


## The enemies of the heroes in the fight that is on; none without one.
func enemies() -> Array[Combatant]:
	var battle: Battle = drawer.world().simulation.expedition.battle
	return battle.monsters if battle != null else NOBODY


## The nearest enemy of fighter [param id], or -1.
func nearest_to(id: int) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	var found: Combatant = battle.aim.nearest_enemy(fighter) if fighter != null else null
	return found.id if found != null else -1


## The one that stands furthest from [param x] to the side [param way] (1 right, -1 left) of those
## [param effect] of fighter [param user]'s, used on [param target], would land on now, or -1.
func furthest_reached(effect: AbilityEffect, user: int, target: int, x: float, way: float) -> int:
	var found: int = -1
	var far: float = 0.0
	for enemy: Combatant in enemies():
		var off: float = (drawer.place_of(enemy.id).x - x) * way if enemy.is_alive() else 0.0
		if off > far and would_reach(effect, user, target, enemy.id):
			found = enemy.id
			far = off
	return found


## Whether the hero of [param act], a wind-up that is lost, may wind the same up again at once: only
## whoever it was for has fallen.
func may_begin_again(act: ClassDrawer.Act) -> bool:
	if drawer.world().simulation.expedition.battle == null or not drawer.standing(act.source):
		return false
	return not has_status(act.source, AbilityEffect.Status.STUNNED)


## Whether fighter [param id] has status [param kind] now.
func has_status(id: int, kind: AbilityEffect.Status) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	return fighter != null and fighter.is_alive() and fighter.has_status(kind)


## A steady share from 0 up to 1 for the [param index]th of what [param salt] is of.
static func chance(salt: int, index: int) -> float:
	return fposmod(sin(float(salt % 1000) + index * 12.9898) * 43758.5453, 1.0)
