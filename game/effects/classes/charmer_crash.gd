class_name CharmerCrash
extends RefCounted
## What the blow at the end of the Charmer's meal does to those it reaches: slime bursts on each and
## throws it off its feet; whoever flew at the others bounces back to its place; a guardian, too
## heavy for either, shudders, and is slapped by the snake that lets go of it. And the burp that may
## go out with it: a ring of bubbles.

## Seconds in all of it, those in which one hops or bounces back, and how high.
const LASTS: float = 0.5
const HOP: float = 0.34
const BACK: float = 0.36
const HOPS := Vector2(7.0, 10.0)
## How far over one leans in its hop, in radians.
const TIPS: float = 0.45
## Seconds a guardian shudders for, and how far.
const SHUDDERS: float = 0.26
const SHUDDER: float = 1.0
## The slime that bursts on each: for how long, its rays, and how long they are.
const BURSTS: float = 0.18
const RAYS: int = 7
const RAY := Vector2(5.0, 9.0)
## The slap: for how long, how far over the middle it begins, how far it reaches each way, and how
## many of its pixels are lit.
const SLAPS: float = 0.16
const SLAP := Vector2(13.0, 15.0)
const SLAP_LONG: int = 22
## The bubbles of a burp: how many, in how many seconds they are out, how flat their ring is, how
## far they rise, and from when on they burst.
const BUBBLES: int = 14
const BURPS: float = 0.42
const RING: float = 0.4
const RISE: float = 7.0
const POPS: float = 0.6

## Where it lands, as high as a blow strikes the one it is aimed at.
var middle: Vector2 = Vector2.ZERO
## Whom it reached; and those of them who flew at the others: how far from their places they are.
var those: CharmerLook.Reached
var flew: Dictionary[int, Vector2] = {}
## Whether a guardian is slapped; and how far the burp goes, in pixels, 0 without one.
var slaps: bool = false
var burps: float = 0.0

var _look: CharmerLook


func _init(look: CharmerLook, at: Vector2) -> void:
	_look = look
	middle = at
	those = CharmerLook.Reached.new()


## Moves the figures of those it reached, [param act] having them for this frame.
func move(act: ClassDrawer.Act) -> void:
	var drawer: CharmerDrawer = _look.drawer
	for id: int in those.ids:
		if not drawer.standing(id):
			continue
		var sprite: CharacterSprite = drawer.world().character(id)
		if drawer.world().guardians.has(id):
			if act.age < SHUDDERS:
				var by: float = SHUDDER if int(act.age * 30.0) % 2 == 0 else -SHUDDER
				sprite.loans.move_figure(Vector2(by, 0.0))
		elif flew.has(id):
			var share: float = minf(act.age / BACK, 1.0)
			var off: Vector2 = flew[id].lerp(Vector2.ZERO, DrawerMath.ease_out(share))
			off.y -= HOPS.y * 4.0 * share * (1.0 - share)
			var away: float = -1.0 if flew[id].x > 0.0 else 1.0
			if share < 1.0:
				CharmerThrown.tumble(sprite, off, away * TAU * share, drawer.height_of(id))
		elif act.age < HOP:
			var up: float = sin(PI * act.age / HOP)
			var away: float = signf(drawer.middle_of(id).x - act.at.x) * sprite.seat.facing
			sprite.loans.move_figure(Vector2(0.0, -HOPS.x * up).round(), -TIPS * up * away)


## Draws it.
func draw(act: ClassDrawer.Act) -> void:
	_draw_bursts(act)
	if slaps and act.age < SLAPS:
		_draw_slap(act)
	if burps > 0.0 and act.age < BURPS:
		_draw_bubbles(act)


func _draw_bursts(act: ClassDrawer.Act) -> void:
	if act.age >= BURSTS:
		return
	var share: float = act.age / BURSTS
	var worn: DeepglowTone = _look.tone()
	for i: int in those.ids.size():
		var on: Vector2 = _look.struck_at(those, i)
		for ray: int in RAYS:
			var out := Vector2.from_angle(TAU * (ray + CharmerLook.chance(act.salt, i)) / RAYS)
			var long: float = RAY.y if ray % 2 == 0 else RAY.x
			var near: Vector2 = on + out * long * share
			var far: Vector2 = on + out * long * minf(share * 1.5 + 0.5, 1.0)
			_look.drawer.line(near.round(), far.round(), worn.hot if ray % 2 == 0 else worn.colour)


## The snake's tail whips over the body it lets go of.
func _draw_slap(act: ClassDrawer.Act) -> void:
	var worn: DeepglowTone = _look.tone()
	var share: float = act.age / SLAPS
	var ink: CharmerInk = _look.ink
	ink.clear()
	for i: int in SLAP_LONG:
		var along: float = float(i) / (SLAP_LONG - 1)
		if along < share * 1.4 - 0.5 or along > share * 1.6 + 0.35:
			continue
		var turn: float = lerpf(-0.6 * PI, 0.35 * PI, along)
		var at: Vector2 = middle + Vector2(act.facing * cos(turn) * SLAP.y, sin(turn) * SLAP.x)
		var thick: int = 1 + roundi(3.0 * sin(PI * along))
		ink.run((at - Vector2(thick / 2.0, 0.0)).round(), thick, worn.hot)
		ink.put(at.round() + Vector2(act.facing * thick / 2.0, 0.0).round(), Color.WHITE)
	ink.draw_on(_look.drawer)


func _draw_bubbles(act: ClassDrawer.Act) -> void:
	var worn: DeepglowTone = _look.tone()
	var share: float = act.age / BURPS
	var ink: CharmerInk = _look.ink
	ink.clear()
	for i: int in BUBBLES:
		var luck: float = CharmerLook.chance(act.salt, i)
		if share > POPS + (1.0 - POPS) * luck:
			continue
		var out := Vector2.from_angle(TAU * (i + 0.6 * luck) / BUBBLES) * Vector2(1.0, RING)
		var at: Vector2 = middle + out * burps * DrawerMath.ease_out(share)
		at.y -= RISE * share * (0.5 + luck)
		at = at.round()
		var colour: Color = worn.hot if i % 2 == 0 else worn.colour
		if i % 3 == 0:
			ink.put(at, colour)
			continue
		ink.run(at + Vector2(0, -1), 2, colour)
		ink.run(at + Vector2(0, 2), 2, colour)
		ink.column(at + Vector2(-1, 0), 2, colour)
		ink.column(at + Vector2(2, 0), 2, colour)
		ink.put(at, Color.WHITE)
	ink.draw_on(_look.drawer)
