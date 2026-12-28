class_name ShellbackStrike
extends HeroStrike
## The Shellback's strike: its shell leaves its arm, goes out spinning on a string of slime, hits
## the one it strikes and is reeled in, the slime dripping from the string; from where it is when
## that one falls first. It is caught with a step back. The shell is the one its abilities show, lit
## as far as on its arm.

const ARM: StringName = &"arm"
## On the arm's canvas: the middle of the shell on it, and the hand that has the string.
const ON_ARM: Vector2 = Vector2(21, 20)
const HAND: Vector2 = Vector2(21, 19)
## How far into the body the shell goes, and how high its way there and back is bowed.
const INTO: float = 6.0
const BOWED: float = 2.0
## On its way back: the ticks it lies against the one it struck, and those in which its hero gives
## to it as it is on the arm again; each at the most this share of that way.
const LIES: float = 0.9
const GIVES: float = 1.5
const MOST_SHARE: float = 0.2
## How far its hero gives, in pixels, and how far it leans back, in radians.
const GIVES_BY: float = 2.0
const LEANS_BY: float = 0.09
## How far it turns in a tick, on its way out and back, in radians: to the nearest whole turn.
const SPINS: Vector2 = Vector2(1.73, -1.47)
## The string: how far from the middle of the shell it ends, how far it sags pulled out and as the
## shell has struck, how far apart its glints are, how long each is and how many pixels they run in
## a tick, and the share of it at each end that is thicker.
const HOLDS: float = 6.0
const TAUT: float = 1.0
const SLACK: float = 3.5
const GLINT_EVERY: int = 9
const GLINT: int = 2
const GLINT_PACE: float = 2.7
const THICK: float = 0.22
## The drops: how many fall from the string in a tick, the most in one frame, and those that fly as
## the shell is caught; how long they last and how they fall.
const DRIPS: float = 1.7
const MOST_DRIPS: int = 3
const SPLASH: int = 4
const DROP_LIFE: Vector2 = Vector2(0.5, 1.0)
const DROP_FALLS: float = 260.0

var shell := ShellbackShell.new()

var _hand: Vector2 = Vector2.ZERO
var _sag: float = TAUT
## How far round the shell had turned as the strike began, or as it lost its point.
var _spun: float = 0.0
var _dripped: int = 0
var _caught: bool = false


func _init() -> void:
	ShellbackShell.make_ready()
	_least_out = 3.0
	_most_back = 7.0
	_swing = {
		&"arm": Vector2(0.59, -0.42), &"lean": Vector2(-0.14, 0.14), &"shift": Vector2(-2.0, 3.0)
	}


func class_id() -> StringName:
	return &"shellback"


func _began() -> void:
	_dripped = 0
	_caught = false
	_spun = fposmod(shell.turn, TAU) if late.is_finite() else 0.0


func _lost() -> void:
	_spun = fposmod(shell.turn, TAU)


func _strikes_at() -> Vector2:
	return _near_side(INTO)


func _borrow(sprite: CharacterSprite) -> void:
	if _is_out():
		sprite.hold_pose(&"bare")
	elif now >= lands:
		var given: float = sin(gone_by(_caught_on(), home) * PI)
		sprite.loans.move_figure(Vector2(-way * GIVES_BY * given, 0.0), LEANS_BY * given)


## From the tick it leaves on, or from the first when the last strike's was not home yet, until it is
## caught.
func _is_out() -> bool:
	return (now >= leaves or late.is_finite()) and now < _caught_on()


## The tick the shell sets off home on, and the one it is on the arm again.
func _reeled_on() -> float:
	return lands if turned else lands + minf(LIES, (home - lands) * MOST_SHARE)


func _caught_on() -> float:
	return home - minf(GIVES, (home - lands) * MOST_SHARE)


func _place() -> void:
	var on_arm: Vector2 = on_figure(ARM, ON_ARM)
	var front := Vector2(way * shell.radius, 0.0)
	var far: Vector2 = there - front
	var gone: float = DrawerMath.ease_out(gone_by(leaves, lands))
	shell.turn = _spins(SPINS.x, leaves, lands)
	_hand = on_figure(ARM, HAND)
	_sag = TAUT
	if now >= lands:
		var reeled: float = gone_by(_reeled_on(), _caught_on())
		gone = 1.0 - reeled * reeled
		shell.turn = _spins(SPINS.y, _reeled_on(), _caught_on()) + _spun * (1.0 - reeled)
		if not turned:
			_sag = lerpf(SLACK, TAUT, minf(reeled * 2.0, 1.0))
	elif now < leaves and late.is_finite():
		far = late - front
		gone = 1.0 - gone_by(began, leaves)
		shell.turn = _spun * gone
	shell.middle = on_arm.lerp(far, gone) - Vector2(0.0, BOWED * sin(gone * PI))
	at = shell.middle + front
	shell.facing = way
	shell.kept = _kept()
	if _is_out():
		_drip()
	elif now >= lands and not _caught:
		_caught = true
		for i: int in SPLASH:
			_drop(on_arm, Vector2(way * (20.0 - _rng.randf() * 60.0), -20.0 - _rng.randf() * 30.0))


## How far it has turned on the way from tick [param start] to tick [param end], at
## [param pace] radians a tick: whole turns from one to the other.
func _spins(pace: float, start: float, end: float) -> float:
	var turns: float = maxf(roundf(absf(pace) * (end - start) / TAU), 1.0)
	return signf(pace) * turns * TAU * gone_by(start, end)


## How much of the spiral on it is lit: as much as on its hero's arm.
func _kept() -> float:
	var drawer := _world.class_drawers.drawer(class_id()) as ShellbackDrawer
	return drawer.kept_by(hero) if drawer != null else 0.0


## Lets go of the drops that are due from the string by now.
func _drip() -> void:
	var by_now: int = floori((now - leaves) * DRIPS)
	for i: int in mini(by_now - _dripped, MOST_DRIPS):
		_drop(_on_string(_rng.randf()), Vector2.ZERO)
	_dripped = by_now


func _drop(spot: Vector2, flung: Vector2) -> void:
	spark(spot, flung, tone().colour, _rng.randf_range(DROP_LIFE.x, DROP_LIFE.y), DROP_FALLS)


## The point [param share] of the way along the string, from the hand to the shell.
func _on_string(share: float) -> Vector2:
	var end: Vector2 = shell.middle.move_toward(_hand, HOLDS)
	return _hand.lerp(end, share) + Vector2(0.0, 4.0 * _sag * share * (1.0 - share))


func _draw_strike() -> void:
	if not _is_out():
		return
	var worn: DeepglowTone = tone()
	var end: Vector2 = shell.middle.move_toward(_hand, HOLDS)
	var long: int = roundi(maxf(absf(end.x - _hand.x), absf(end.y - _hand.y)))
	var run: int = roundi(now * GLINT_PACE)
	for i: int in long + 1:
		var share: float = float(i) / maxi(long, 1)
		var spot: Vector2 = _on_string(share)
		if absf(share - 0.5) > 0.5 - THICK:
			px(spot + Vector2.DOWN, worn.dim)
		px(spot, worn.hot if posmod(i - run, GLINT_EVERY) < GLINT else worn.colour)
	shell.paint(self, worn, worn.dim)
