class_name ShepherdLook
extends AbilityLook
## The look of one of the Shepherd's abilities: what [ShepherdDrawer] hands the ability's events and
## acts to. Shared by the four: the colours their small pictures are drawn in ([ShepherdStamp]),
## what is painted behind the figures ([method draw_behind]), whom a landing reached
## ([method _those_reached]), and where somebody is drawn.


## Those a landing reached, each with where it stood.
class Some:
	extends RefCounted
	var who: Array[int] = []
	var at := PackedVector2Array()


## How much of its colour a line is painted in, over its dim. The glow lightens what is lit
## ([WorldGlow]), and this pale a colour to white; painted so it comes out as the colour itself.
const UNDER_GLOW: float = 0.6
## Where the curl of the crook is on the Shepherd's sheet, and where that is from its feet, the way
## it faces and up, when the figure is not shown.
const ON_SHEET: Vector2 = Vector2(22.5, 3.5)
const CROOK: Vector2 = Vector2(7, -28)
const PART: NodePath = ^"Mirror/Rig/weapon"

var drawer: ShepherdDrawer
## The ability's tone, its colour as lines are painted in it ([constant UNDER_GLOW]), and all its
## small pictures are drawn in ([constant ShepherdStamp.PAINTS]).
var lines := DeepglowTone.new()
var paints := PackedColorArray()


func _init(by: ShepherdDrawer) -> void:
	drawer = by


func dress() -> void:
	super()
	lines.colour = tone().dim.lerp(tone().colour, UNDER_GLOW)
	lines.hot = tone().hot
	lines.dim = tone().dim
	paints = [drawer.dark, lines.dim, lines.colour, lines.hot, Color.WHITE]


## Paints on [param canvas], behind the figures, what [param act] shows there at its age.
func draw_behind(_act: ClassDrawer.Act, _canvas: DrawerCanvas) -> void:
	pass


## [param event] of the fight, of one of [constant ShepherdDrawer.HEARD], whoever's it is.
func heard(_event: SimEvent) -> void:
	pass


## Whom the landing being handed to this look reached.
func _those_reached() -> Some:
	var some := Some.new()
	for i: int in drawer.reached_count():
		some.who.append(drawer.reached(i))
		some.at.append(drawer.reached_at(i))
	return some


## Where the curl of the crook of the Shepherd of [param act] is, as its arm is held now.
func crook_of(act: ClassDrawer.Act) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite == null:
		return act.from + Vector2(CROOK.x * act.facing, CROOK.y)
	var part := sprite.get_node(PART) as Sprite2D
	var on_it: Vector2 = part.global_transform * (part.offset + ON_SHEET)
	return sprite.position + on_it - sprite.global_position


## 1 for a fighter [param id] that faces right, -1 for one that faces left.
func facing_of(id: int) -> float:
	var sprite: CharacterSprite = drawer.world().character(id)
	return float(sprite.seat.facing) if sprite != null else 1.0


## The nearest enemy of fighter [param id], as an effect that lands on it would find it now, or -1.
func nearest_to(id: int) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	var found: Combatant = battle.aim.nearest_enemy(fighter) if fighter != null else null
	return found.id if found != null else -1


## Where fighter [param id] stands, or [param otherwise] when it is not shown.
func feet_of(id: int, otherwise: Vector2 = Vector2.ZERO) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	return sprite.position if sprite != null else otherwise


## How far from its feet its body is drawn in this frame: it lunges, is thrown back and hops, and a
## look may have it drawn elsewhere ([SpriteLoans]).
func shift_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return Vector2.ZERO
	var mirror := sprite.get_node("Mirror") as Node2D
	var stands: float = 0.0 if sprite.seat.facing > 0 else 1.0
	return own_shift_of(id) + mirror.position - Vector2(stands, 0.0)


## The same without what a look does to it.
func own_shift_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return Vector2.ZERO
	var shift: Vector2 = sprite.seat.rig_shift()
	if sprite.monster != null:
		var own: Vector2 = sprite.monster.body.shift
		shift += Vector2(own.x * sprite.seat.facing, own.y).round()
	return shift


## The status [param kind] that is on fighter [param id] in the fight now, or null.
func status_on(id: int, kind: AbilityEffect.Status) -> CombatStatus:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	return fighter.status(kind) if fighter != null else null


## Whether [param id] is a hero's.
static func is_hero(id: int) -> bool:
	return id >= 0 and id < Expedition.FIRST_MONSTER_ID
