class_name CharmerThrown
extends RefCounted
## One that flies out of the mouth of the Charmer's snake, turning over in the air: at the others,
## where it is as the blow lands, or, coughed up before its time, back to its place, where it lies
## on its back until then. Where one has fallen that the snake had in it, a ball of slime flies
## there ([method is_slime]).
##
## Times are of the act that throws it, in game seconds.

## The figure's own upright, as the Mirror that carries it.
const MIRROR: NodePath = ^"Mirror"
## How often it turns over on its way and how high that goes, coughed up and spat out.
const TURNS := Vector2(2.0, 1.0)
const HIGH := Vector2(20.0, 5.0)
## One that lies there hops up so long before the blow, and so high.
const HOPS_UP: float = 0.2
const HOPS: float = 8.0
## The slime: how far it is from its middle to its edge.
const SLIME: int = 3

var id: int = -1
## Where its middle leaves from, and how far from where it stands that comes down.
var from: Vector2 = Vector2.ZERO
var to: Vector2 = Vector2.ZERO
## Where its middle is as it stands: for one that has fallen, where that was.
var stands: Vector2 = Vector2.ZERO
var leaves: float = 0.0
var lands: float = 0.0
## When the blow lands.
var due: float = 0.0

var _drawer: CharmerDrawer


func _init(drawer: CharmerDrawer, which: int, stood: Vector2) -> void:
	_drawer = drawer
	id = which
	stands = stood


## Whether it is a ball of slime that flies.
func is_slime() -> bool:
	return not _drawer.standing(id)


## Whether it was coughed up and will lie there before the blow lands.
func is_early() -> bool:
	return lands < due - HOPS_UP


## Where its middle is at [param age].
func at(age: float) -> Vector2:
	var share: float = clampf((age - leaves) / maxf(lands - leaves, 0.001), 0.0, 1.0)
	var up: float = (HIGH.x if is_early() else HIGH.y) * 4.0 * share * (1.0 - share)
	return from.lerp(stands + to, share) - Vector2(0.0, up)


## Has its figure be where it is at [param age], for this frame.
func move(age: float) -> void:
	if is_slime():
		return
	stands = _drawer.middle_of(id)
	var sprite: CharacterSprite = _drawer.world().character(id)
	var spin: float = signf(stands.x - from.x)
	if age < lands or not is_early():
		var share: float = clampf((age - leaves) / maxf(lands - leaves, 0.001), 0.0, 1.0)
		var turns: float = TURNS.x if is_early() else TURNS.y
		tumble(sprite, at(age) - stands, spin * TAU * turns * (share - 1.0), _drawer.height_of(id))
		return
	var up: float = clampf((age - due + HOPS_UP) / HOPS_UP, 0.0, 1.0)
	sprite.loans.move_figure(Vector2(0.0, -HOPS * sin(PI * up)).round(), PI / 2.0 * (1.0 - up))


## Has the figure of [param sprite], [param high] pixels high, be [param off] its place in this
## frame, turned [param turned] radians to the right about its middle.
static func tumble(sprite: CharacterSprite, off: Vector2, turned: float, high: float) -> void:
	var up := Vector2(0.0, -high * CombatEffects.IMPACT_HEIGHT)
	var over: float = -turned / (sprite.get_node(MIRROR) as Node2D).scale.x
	var box: Rect2i = SpriteBounds.box_of(sprite)
	var feet: float = SpriteLoans.FEET.x
	var under: float = feet - box.position.x if over > 0.0 else box.end.x - feet
	var lift := Vector2(0.0, -under * absf(sin(over)))
	sprite.loans.move_figure((off + up - up.rotated(turned) - lift).round(), over)
