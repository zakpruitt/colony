class_name CharmerLook
extends AbilityLook
## The look of one of the Charmer's abilities: what [CharmerDrawer] hands the ability's events and
## acts to. Shared by the four: the snake stretched out from the hood ([method stretch]), the jaws
## that close over whoever it bites ([method draw_jaws]), and whom a landing will reach.


## Those a landing reached, each with where it was struck.
class Reached:
	extends RefCounted
	var ids := PackedInt32Array()
	var at := PackedVector2Array()


## Seconds a wind-up's act is kept past its time, for the use to find it.
const SLACK: float = 0.1
## The enemies when there is no fight.
const NOBODY: Array[Combatant] = []
## The part of the figure whose hood the snake lies over.
const HOOD: NodePath = ^"Mirror/Rig/head"
## The stretches its neck is bent in on its way from the hood to its head.
const BENDS: int = 7
## The jaws that close over one it bites, the upper one: `m` its gums and `w` its teeth. The lower
## one is the same upside down.
const JAW: Array[String] = ["..mmmmmmm..", ".mm.....mm.", ".ww.w.w.ww.", "..w.....w.."]
## How far each is from the middle, wide open; the seconds they close in, and are seen shut for.
const GAPE: float = 8.0
const SNAPS: float = 0.1
const SHUT: float = 0.16

var drawer: CharmerDrawer
## The snake as this shows it, and what else it paints in one stroke.
var snake := CharmerSnake.new()
var ink := CharmerInk.new()

## The points its neck is laid through, from its head back.
var _line: PackedVector2Array = []


func _init(by: CharmerDrawer) -> void:
	drawer = by
	_line.resize(BENDS + CharmerCompanion.OVER.size())


func dress() -> void:
	super()
	snake.dress(tone(), drawer.dark)


## Paints on [param canvas], behind the figures, what [param act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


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


## Where the [param index]th of [param those] is struck: on it while it stands.
func struck_at(those: Reached, index: int) -> Vector2:
	var id: int = those.ids[index]
	return seen_middle(id) if drawer.standing(id) else those.at[index]


## The middle of the body of fighter [param id], who stands, where its figure is drawn: it lunges
## and is knocked back with that.
func seen_middle(id: int) -> Vector2:
	return drawer.middle_of(id) + drawer.world().character(id).seat.rig_shift()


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
		var off: float = (drawer.middle_of(enemy.id).x - x) * way if enemy.is_alive() else 0.0
		if off > far and would_reach(effect, user, target, enemy.id):
			found = enemy.id
			far = off
	return found


## Whether fighter [param id] has status [param kind] now.
func has_status(id: int, kind: AbilityEffect.Status) -> bool:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	return fighter != null and fighter.is_alive() and fighter.has_status(kind)


## A steady share from 0 up to 1 for the [param index]th of what [param salt] is of.
static func chance(salt: int, index: int) -> float:
	return fposmod(sin(float(salt % 1000) + index * 12.9898) * 43758.5453, 1.0)


# --- The snake --------------------------------------------------------------------


## What takes a pixel of the figure's head to where [param sprite] draws it now, in the world's
## pixels.
func on_hood(sprite: CharacterSprite) -> Transform2D:
	var part := sprite.get_node(HOOD) as Sprite2D
	var seen: Transform2D = drawer.world().global_transform.affine_inverse() * part.global_transform
	seen = seen.translated_local(part.offset + HeroCompanion.CENTRE)
	return seen.translated(-HeroCompanion.CENTRE)


## Where the head of the snake is at rest on the hood of [param sprite].
func rests_at(sprite: CharacterSprite) -> Vector2:
	return on_hood(sprite) * (sprite.companion as CharmerCompanion).at


## Paints the snake of [param sprite] stretched from the hood to its head at [param head], its neck
## bowed [param bow] pixels up on the way there, looking [param way] and with its jaws open when it
## [param bites]. The companion's own neck and head have to be taken in this frame
## ([method CharmerCompanion.take_head]).
func stretch(sprite: CharacterSprite, head: Vector2, way: float, bow: float, bites: bool) -> void:
	var hood: Transform2D = on_hood(sprite)
	var over: Array[Vector2] = CharmerCompanion.OVER
	var root: Vector2 = hood * over[-1]
	for i: int in BENDS:
		var share: float = float(i) / BENDS
		_line[i] = head.lerp(root, share) - Vector2(0.0, 4.0 * bow * share * (1.0 - share))
	for i: int in over.size():
		_line[BENDS + i] = hood * over[over.size() - 1 - i]
	snake.clear()
	snake.run = -float((sprite.companion as CharmerCompanion).neck.step)
	snake.lay(_line, _line.size())
	snake.lay_head(head, way, bites)
	snake.over.draw_on(drawer)


## The jaws over one that is bitten at [param at], [param open] of the way open, from 0 to 1, the
## lower one no lower than row [param floor_at].
func draw_jaws(at: Vector2, open: float, floor_at: float) -> void:
	var worn: DeepglowTone = tone()
	var middle: Vector2 = at.round()
	var off: float = roundf(GAPE * open)
	var under: float = minf(middle.y + JAW.size() - 1.0 + off, floor_at)
	ink.clear()
	for y: int in JAW.size():
		var row: String = JAW[y]
		for x: int in row.length():
			if row[x] == ".":
				continue
			var colour: Color = Color.WHITE if row[x] == "w" else worn.colour
			var across: float = middle.x + x - row.length() / 2
			ink.put(Vector2(across, middle.y - JAW.size() - off + y), colour)
			ink.put(Vector2(across, under - y), colour)
	ink.draw_on(drawer)


## The jaws over each of [param those], [param since] seconds after they were bitten.
func draw_bitten(those: Reached, since: float) -> void:
	if since >= SHUT:
		return
	for i: int in those.ids.size():
		draw_jaws(struck_at(those, i), 0.0, INF)
