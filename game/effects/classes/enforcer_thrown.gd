class_name EnforcerThrown
extends RefCounted
## One that a move of the Enforcer's throws up: since when, by the age of its act, for how long, how
## high, and how far round. And how any of them is thrown, in one frame ([method throw_up]): a big
## one less far than a small one, and a guardian not at all.

## One no wider than this each way is thrown as far as any ([method lightness]).
const SMALL: float = 11.0
## How high a guardian shudders at most, in pixels.
const SHUDDERS: float = 3.0

var from: float = 0.0
var takes: float = 1.0
var up: float = 0.0
var turns: float = 0.0
## How far to the right it is at the top of it, for one that goes some way along.
var along: float = 0.0


func _init(begins: float, seconds: float, high: float, round_by: float = 0.0) -> void:
	from = begins
	takes = seconds
	up = high
	turns = round_by


## How much of its flight is behind it at [param now]: 0 before it, 1 after it.
func share(now: float) -> float:
	return clampf((now - from) / takes, 0.0, 1.0)


## How high up it is at [param now].
func height(now: float) -> float:
	return up * EnforcerLook.there_and_back(share(now))


## How far [param sprite]'s figure is thrown, as a share of what a small one's is: the wider it is
## the less.
static func lightness(sprite: CharacterSprite) -> float:
	return minf(SMALL / SpriteBounds.half_width(sprite), 1.0)


## How far from its place the figure of fighter [param id] of [param drawer]'s world is when it is
## thrown [param high] pixels up and [param aside] to the right: a big one less far, and a guardian,
## too heavy to be thrown, shudders.
static func way_of(drawer: EnforcerDrawer, id: int, high: float, aside: float = 0.0) -> Vector2:
	var light: float = lightness(drawer.world().character(id))
	if drawer.world().guardians.has(id):
		return Vector2(0.0, -minf(high * light, SHUDDERS))
	return Vector2(aside, -high) * light


## Has that figure thrown so in this frame ([method way_of]), from [param off] its place, and turned
## over backwards about its middle by [param turned] radians, which a guardian isn't.
static func throw_up(
	drawer: EnforcerDrawer,
	id: int,
	high: float,
	aside: float = 0.0,
	turned: float = 0.0,
	off: Vector2 = Vector2.ZERO
) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null or sprite.is_dead():
		return
	var by: Vector2 = way_of(drawer, id, high, aside)
	if drawer.world().guardians.has(id):
		turned = 0.0
	if turned != 0.0:
		# The loan turns it about its feet and lifts it off the floor: that much back again.
		var box: Rect2i = SpriteBounds.box_of(sprite)
		var half_tall: float = box.size.y * 0.5
		var out: float = SpriteLoans.FEET.x - box.position.x
		if sin(turned) < 0.0:
			out = box.end.x - SpriteLoans.FEET.x
		by.x += half_tall * sin(turned) * sprite.seat.facing
		by.y += out * absf(sin(turned)) - half_tall * (1.0 - cos(turned))
	sprite.loans.move_figure(off + by, turned)


## Has each of [param thrown], by its fighter's id, as high up as it is at [param now].
static func throw_them(
	drawer: EnforcerDrawer, thrown: Dictionary[int, EnforcerThrown], now: float
) -> void:
	for id: int in thrown:
		var one: EnforcerThrown = thrown[id]
		var gone: float = one.share(now)
		if gone > 0.0 and gone < 1.0:
			throw_up(drawer, id, one.height(now), 0.0, one.turns * gone)
