class_name DruidTrampled
extends RefCounted
## What the deer of the Druid's Great Stag have done to one enemy they ran over: it hops, is pressed
## flat with hoof marks on it until its stun ends, or goes up on the stag's antlers, turns over and
## comes down, flat if it is stunned still. A guardian is too heavy for any of that: it shudders.
## Its figure is lent for it frame by frame ([SpriteLoans]).

## A hop's seconds and height, and one from a hind.
const HOP: float = 0.3
const HOPS: float = 11.0
const SMALL_HOPS: float = 4.0
## Pressed flat: how wide and how high, the seconds that takes, and the seconds before its stun ends
## at which it is up again, in so many.
const FLAT := Vector2(1.4, 0.3)
const PRESSED: float = 0.05
const EARLY: float = 0.08
const GETS_UP: float = 0.2
## Up on the antlers: its seconds, how high and how far along, and how often it turns over.
const TOSSED: float = 0.55
const TOSSED_HIGH: float = 36.0
const TOSSED_FAR: float = 9.0
const TURNS: float = 1.0
## A guardian's shudder: its seconds, how far, and how often a second.
const SHUDDER: float = 0.3
const SHUDDERS: float = 2.0
const SHUDDERS_FAST: float = 60.0
## A hoof mark, how far apart two of them are, and how far over the floor.
const HOOF: Array[String] = [".#.#.", "#O#O#", "#O#O#", "#o#o#", ".#.#."]
const APART: float = 5.0
const HOOF_UP: float = 2.0

static var _hoof: DruidStamp

## When each of these began, in seconds of the act: a hop and how high, the pressing and the end of
## its stun, and the toss and which way it goes.
var _hops: float = -INF
var _high: float = 0.0
var _flat: float = INF
var _stunned_until: float = -INF
var _tossed: float = -INF
var _way: float = 1.0


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if _hoof == null:
		_hoof = DruidStamp.new(PackedStringArray(HOOF), Vector2i(2, 4))


## Something runs over it at [param when]: it hops [param high] pixels.
func hop(when: float, high: float) -> void:
	_hops = when
	_high = high


## It is flat from [param when] on, and stunned until [param until].
func press(when: float, until: float) -> void:
	_flat = when
	_stunned_until = until


## Its stun has ended at [param when].
func get_up(when: float) -> void:
	_stunned_until = minf(_stunned_until, when + GETS_UP + EARLY)


## The antlers have it from [param when] on, going [param way].
func toss(when: float, way: float) -> void:
	_tossed = when
	_way = way


## True from [param age] on, when nothing of it is left.
func is_over(age: float) -> bool:
	return age >= maxf(maxf(_hops + HOP, _stunned_until), _tossed + TOSSED)


## Lends the figure of fighter [param id] for how it is at [param age].
func pose(look: DruidLook, id: int, age: float) -> void:
	var sprite: CharacterSprite = look.drawer.world().character(id)
	if sprite == null or sprite.is_dead() or is_over(age):
		return
	if look.drawer.world().guardians.has(id):
		_shudder(sprite, age)
		return
	var light: float = look.lightness(id)
	var up: float = (age - _tossed) / TOSSED
	if up >= 0.0 and up < 1.0:
		var middle := Vector2(0.0, -look.drawer.height_of(id) / 2.0)
		var turned: float = up * TURNS * TAU
		var by := Vector2(_way * TOSSED_FAR * sin(up * PI), -4.0 * up * (1.0 - up) * TOSSED_HIGH)
		# It turns about its middle, not its feet.
		by = by * light + middle - middle.rotated(-sprite.seat.facing * turned)
		sprite.loans.move_figure(by, turned)
		return
	var flat: float = _how_flat(age)
	var hops: float = clampf((age - _hops) / HOP, 0.0, 1.0)
	if hops > 0.0 and hops < 1.0 and flat < 0.5:
		sprite.loans.move_figure(Vector2(0.0, -_high * light * sin(hops * PI)))
	elif flat > 0.0:
		sprite.loans.move_figure(Vector2(0.0, look.drawer.hover_of(id) * flat))
	if flat > 0.0:
		sprite.loans.squeeze(Vector2.ONE.lerp(FLAT, flat))


## Paints the hoof marks on fighter [param id] while it is flat.
func paint_marks(look: DruidLook, id: int, age: float) -> void:
	if _how_flat(age) < 0.9 or not look.drawer.standing(id):
		return
	if age < _tossed + TOSSED or look.drawer.world().guardians.has(id):
		return
	var feet: Vector2 = look.drawer.world().character(id).position
	for side: int in DruidLook.SIDES:
		var at := Vector2(feet.x + side * APART, look.drawer.floor_row() - HOOF_UP)
		_hoof.paint(look.drawer, look.inks, at)


## How flat it is at [param age], from 0 as it stands to 1.
func _how_flat(age: float) -> float:
	if age < _flat or age >= _stunned_until:
		return 0.0
	var rises: float = (age - _stunned_until + EARLY + GETS_UP) / GETS_UP
	if rises > 0.0:
		return 1.0 - DruidLook.back_out(minf(rises, 1.0))
	return clampf((age - maxf(_flat, _tossed + TOSSED)) / PRESSED, 0.0, 1.0)


func _shudder(sprite: CharacterSprite, age: float) -> void:
	var since: float = age - maxf(_hops, _tossed)
	if since >= 0.0 and since < SHUDDER:
		var much: float = SHUDDERS * (1.0 - since / SHUDDER)
		sprite.loans.move_figure(Vector2(roundf(sin(since * SHUDDERS_FAST) * much), 0.0))
