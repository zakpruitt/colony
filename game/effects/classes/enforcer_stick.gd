class_name EnforcerStick
extends RefCounted
## The shots of one of the Enforcer's moves, as it takes them: for each the stick goes back along
## the ice and up behind it, its body leaning back as the ability's own move has it, comes down
## through the puck and ends up in front, the body behind it. What is seen at the stick is here too:
## a glint at the top, the sweep of the blade, and where it hits a flash and a ring. All its times
## are ages of the act that has it.


## One of them.
class Shot:
	extends RefCounted
	## When it winds up for it, and when the stick hits the puck.
	var winds: float = 0.0
	var hits: float = 0.0
	## How much harder than an ordinary one it is: all that is seen of it is as much bigger.
	var hard: float = 1.0
	## True for one straight off the stick, that waits for the puck on the ice.
	var waits: bool = false


## How far round the stick is at the top, and how far up in front of it as it has gone through, in
## radians from how it is drawn in that pose: more than the figure's moves may turn it.
const TOP: float = 3.63
const AHEAD: float = -1.1
## Seconds it takes to the top at the most, down from there, through to the front and up there, and
## until it comes down again, and those that takes.
const RISES: float = 0.34
const COMES_DOWN: float = 0.06
const GOES_THROUGH: float = 0.045
const STAYS_UP: float = 0.3
const LOWERS: float = 0.14
## How far the stick held up in front leans at first.
const UP_LEANS: float = 0.5
## How its body goes from leaning back into the shot, and steps after it, from the moment the stick
## comes down ([method CharacterSprite.play_attack]): the stick itself is swung here.
const INTO_IT: Dictionary[StringName, Vector2] = {
	&"lean": Vector2(-0.15, 0.17), &"shift": Vector2(-3.0, 5.0)
}
## A glint at the top, so long before the stick hits, and for how long.
const GLINT_FROM: float = 0.22
const GLINT: float = 0.13
## The sweep of the blade: its band about the stick's pivot; the angles from the top to the front
## (by the way the hands of a clock go, from straight up), at which it is with the stick not turned;
## and the seconds that its end is behind the blade.
const PIVOT := Vector2(12, 19)
const BAND := Vector2(12.0, 16.5)
const SWEEP := Vector2(328.0, 57.0)
const UNTURNED: float = 120.0
const LAGS: float = 0.045
## Where it hits: the seconds of the flash and the ring, and how wide each gets.
const FLASH: float = 0.1
const FLARE: float = 7.0
const RING: float = 0.24
const RING_FROM: float = 3.0
const RING_WIDE: float = 12.0
const CHIPS: int = 8
## The blade on the sheet, as it is lit, with the stick down and with it up.
const BLADE_DOWN: Array[Vector2] = [
	Vector2(23, 30), Vector2(24, 30), Vector2(26, 30), Vector2(27, 30)
]
const BLADE_UP: Array[Vector2] = [Vector2(23, 0), Vector2(24, 0), Vector2(26, 0), Vector2(27, 0)]
const BLADE_BACK := Vector2(24, 24)
## Its shaft on the sheet, from the hand to the blade, as it goes back and as it is held up; and how
## far it is raised before its edge is lit.
const SHAFT_BACK: Array[Vector2] = [Vector2(9, 16.5), Vector2(18, 24)]
const SHAFT_UP: Array[Vector2] = [Vector2(21.5, 16), Vector2(21.5, 1)]
const EDGE: float = 0.7
const LIT_FROM: float = 0.45
const WEAPON: NodePath = ^"Mirror/Rig/weapon"

var shots: Array[Shot] = []

var _look: EnforcerLook
## The shot its body leans back for or into now, and whether it is into it.
var _leaning: Shot
var _into: bool = false
## The shares of the sweep's way that the blade and the sweep's end are at, and the row under which
## nothing of it is seen, as it is painted; and what says how a pixel of it is lit, made once.
var _head: float = 0.0
var _tail: float = 0.0
var _under: int = 0
var _sweep_lit: Callable = _light_of_sweep


func _init(look: EnforcerLook) -> void:
	_look = look


## It winds up for a shot from [param winds] on and hits the puck at [param hits], [param hard]
## times as hard as an ordinary one.
func shoot(winds: float, hits: float, hard: float = 1.0) -> Shot:
	var shot := Shot.new()
	shot.winds = winds
	shot.hits = hits
	shot.hard = hard
	shots.append(shot)
	return shot


## The game has brought the move its body leans back in to its blow: it leans back again.
func lean_anew() -> void:
	_leaning = null


## The shot under way at [param now], from its wind-up until the stick is down again; null for none.
func under_way(now: float) -> Shot:
	var found: Shot = null
	for shot: Shot in shots:
		if now >= shot.winds and now < shot.hits + STAYS_UP + LOWERS:
			found = shot
	return found


## Has [param sprite], the Enforcer's, take its shots in this frame, at [param now], its body
## leaning back as in [param move].
func swing(sprite: CharacterSprite, move: StringName, now: float) -> void:
	var shot: Shot = under_way(now)
	if shot == null:
		return
	var since: float = now - shot.hits
	if shot != _leaning:
		_leaning = shot
		_into = false
		# It is at the furthest back as the stick comes down.
		var back: float = shot.hits - COMES_DOWN - shot.winds
		var lead: float = back / (1.0 - CharacterMoves.STRIKE_SHARE)
		sprite.play_move(move, lead / GamePace.RATE, 0.0, GamePace.RATE)
		sprite.moves.advance((now - shot.winds) / GamePace.RATE)
	if since >= -COMES_DOWN and not _into:
		_into = true
		sprite.play_move(&"", 0.0)
		sprite.play_attack(0.0, false, INTO_IT)
	var pose: StringName = &"swing"
	if since < 0.0 and not shot.waits:
		pose = &"wind"
	elif since >= GOES_THROUGH and since < STAYS_UP:
		pose = &"up"
	sprite.hold_pose(pose)
	turn(sprite, 0.0, _turned(shot, now))


# --- What a figure has in its hands -------------------------------------------------


## The puck of [param sprite], an Enforcer's, is a look's own in this frame. A figure that was given
## no life of its own has none, and no hold on its stick beside its moves'.
static func take_puck(sprite: CharacterSprite) -> void:
	if sprite.companion != null:
		sprite.companion.take()


## Its arm and its stick are at these angles in this frame ([method EnforcerCompanion.swing_stick]).
static func turn(sprite: CharacterSprite, arm: float, stick: float) -> void:
	var skater := sprite.companion as EnforcerCompanion
	if skater != null:
		skater.swing_stick(arm, stick)


## It leans so far in this frame ([method EnforcerCompanion.lean]).
static func lean(sprite: CharacterSprite, by: float) -> void:
	var skater := sprite.companion as EnforcerCompanion
	if skater != null:
		skater.lean(by)


## How far round the stick is for [param shot] at [param now], from how it is drawn in the pose it
## has then.
static func _turned(shot: Shot, now: float) -> float:
	var since: float = now - shot.hits
	if since < 0.0:
		return 0.0 if shot.waits else TOP * _raised(shot, now)
	if since < GOES_THROUGH:
		return AHEAD * since / GOES_THROUGH
	if since < STAYS_UP:
		return UP_LEANS * pow(1.0 - (since - GOES_THROUGH) / (STAYS_UP - GOES_THROUGH), 2.0)
	return AHEAD * (1.0 - smoothstep(0.0, 1.0, (since - STAYS_UP) / LOWERS))


## How far up behind it the stick is for [param shot] at [param now], from 0 on the ice to 1.
static func _raised(shot: Shot, now: float) -> float:
	var left: float = shot.hits - now
	if left <= COMES_DOWN:
		return 1.0 - pow(1.0 - left / COMES_DOWN, 2.0)
	var rises: float = minf(RISES, shot.hits - COMES_DOWN - shot.winds)
	return smoothstep(0.0, 1.0, (now - shot.winds) / rises)


# --- What is seen of it -------------------------------------------------------------


## Paints what is seen of its shots at [param now]: at the stick of [param sprite], or, with null,
## only where the puck was hit, on the ice at [param puck].
func paint(sprite: CharacterSprite, puck: Vector2, way: float, now: float) -> void:
	for shot: Shot in shots:
		var since: float = now - shot.hits
		if since >= 0.0 and since < RING:
			_paint_hit(puck, since, shot.hard)
		if sprite == null or shot.waits:
			continue
		if since < -COMES_DOWN and now >= shot.winds and _raised(shot, now) > LIT_FROM:
			paint_edge(sprite, SHAFT_BACK, way)
		if since >= -GLINT_FROM and since < GLINT - GLINT_FROM:
			_paint_glint(sprite, (since + GLINT_FROM) / GLINT)
		elif since >= -COMES_DOWN and since < GOES_THROUGH + LAGS:
			_paint_sweep(sprite, way, shot, now)


## A flash where the stick hits, and a ring that opens round it, over the ice at [param puck].
func _paint_hit(puck: Vector2, since: float, hard: float) -> void:
	var canvas: EnforcerDrawer = _look.drawer
	var under: float = canvas.floor_row()
	if since < FLASH:
		var long: float = roundf(FLARE * hard * (1.0 - pow(since / FLASH, 2.0) * 0.7))
		var lit: Color = Color.WHITE if since < FLASH * 0.5 else _look.tone().hot
		canvas.line(puck - Vector2(long * 1.6, 0), puck + Vector2(long * 1.6, 0), lit)
		canvas.line(puck, puck - Vector2(0, long), lit)
		var short: float = roundf(long * 0.45)
		canvas.line(puck, puck + Vector2(short, -short), lit)
		canvas.line(puck, puck + Vector2(-short, -short), lit)
	var share: float = since / RING
	var wide: float = roundf(lerpf(RING_FROM, RING_WIDE * hard, DrawerMath.ease_out(share)))
	var dashed: Vector3 = Vector3.ZERO
	if share > 0.45:
		dashed = DrawerCanvas.dashes(Vector2(wide, wide), 3, 2 if share < 0.7 else 5)
	var colour: Color = _look.tone().hot if share < 0.3 else _look.lines.colour
	canvas.ring(puck, Vector2(wide, wide), colour, dashed, DrawerCanvas.RING_POINTS, under)


## A line of light along the upper side of the stick, [param shaft] on the sheet, as
## [param sprite], who faces [param way], holds it up: black before somebody dark, it would not be
## seen without.
func paint_edge(sprite: CharacterSprite, shaft: Array[Vector2], way: float) -> void:
	var aside: Vector2 = (shaft[1] - shaft[0]).orthogonal().normalized() * EDGE
	var one: Vector2 = _look.on_figure(sprite, WEAPON, shaft[0] + aside)
	var other: Vector2 = _look.on_figure(sprite, WEAPON, shaft[0] - aside)
	if (other - one).dot(Vector2(way, -2.0)) > 0.0:
		one = other
		aside = -aside
	var blade: Vector2 = _look.on_figure(sprite, WEAPON, shaft[1] + aside)
	_look.drawer.line(one, blade, _look.lines.colour)


## A light at the blade as it is at the top, [param share] of its time gone.
func _paint_glint(sprite: CharacterSprite, share: float) -> void:
	var at: Vector2 = _look.on_figure(sprite, WEAPON, BLADE_BACK)
	var long: int = roundi(4.0 * EnforcerLook.there_and_back(clampf(share, 0.05, 0.95)))
	var canvas: EnforcerDrawer = _look.drawer
	canvas.line(at - Vector2(long, 0), at + Vector2(long, 0), _look.tone().hot)
	canvas.line(at - Vector2(0, long), at + Vector2(0, long), _look.tone().hot)
	canvas.px(at, Color.WHITE)


## The way the blade of [param shot] has just come at [param now], from behind it through the puck
## and up in front.
func _paint_sweep(sprite: CharacterSprite, way: float, shot: Shot, now: float) -> void:
	_head = _along(shot, now)
	_tail = _along(shot, now - LAGS)
	_under = roundi(_look.drawer.floor_row())
	var middle: Vector2 = _look.on_figure(sprite, ^"Mirror/Rig/body", PIVOT)
	_look.drawer.px_crescent(middle, BAND.x, BAND.y, SWEEP.x * way, SWEEP.y * way, _sweep_lit)


## Which share of the sweep's way the blade of [param shot] has gone at [param now].
static func _along(shot: Shot, now: float) -> float:
	var turned: float = AHEAD if now - shot.hits >= GOES_THROUGH else _turned(shot, now)
	return inverse_lerp(SWEEP.x, SWEEP.y, UNTURNED + rad_to_deg(turned))


## How the sweep is lit [param along] its way and [param band] of the way out across it, at
## [param place]: brightest at the blade, and thinner behind it.
func _light_of_sweep(along: float, band: float, place: Vector2i) -> Color:
	if along > _head or along < _tail or place.y >= _under:
		return DrawerCanvas.NONE
	var behind: float = (_head - along) / maxf(_head - _tail, 0.001)
	if band < 0.25 + behind * 0.65:
		return DrawerCanvas.NONE
	if behind < 0.35 and band > 0.6:
		return _look.tone().hot
	return _look.lines.colour if behind < 0.7 else _look.tone().dim
