class_name DruidRun
extends RefCounted
## The way the stag of one use of the Druid's Great Stag goes: out of the ring behind the Druid,
## its nose in the middle of the allies as they are healed, slower for a moment as it lowers its
## antlers, and those in the middle of the enemies as its blow lands; then on past the last of them.
## With Round Again it rears there, turns, and goes back the same way into the ring. All of it is
## worked out from the seconds since the use, so a hind goes the same way so much later.

## Of its middle pace from the allies to the enemies how much it sets off at; and the least it does
## past the enemies, in pixels a second, which is how fast it goes home.
const SETS_OFF: float = 0.35
const LEAST_PACE: float = 240.0
## The seconds before its blow from which its antlers are lowered, and those after it.
const LOWERS: float = 0.34
const LIFTS: float = 0.06
## How long it takes from where it turned to its blow on the way back.
const CHARGES: float = 0.42
## How fast the middles it runs for may move, in pixels a second: a fighter that falls moves one at
## once, and the stag is not to jump.
const FOLLOWS: float = 150.0

## Which way the enemies are, 1 to the right and -1 to the left, and where the ring stands.
var way: float = 1.0
var ring: float = 0.0
## The middle of the allies (x) and of the enemies (y) as it comes to them, on its way out and on
## its way back, and how far past the enemies it goes.
var out: Vector2 = Vector2.ZERO
var back: Vector2 = Vector2.ZERO
var end: float = 0.0
## When it heals the allies and strikes the enemies, on its way out and on its way back.
var heals: float = 0.4
var strikes: float = 1.0
var strikes_again: float = INF
var heals_again: float = INF


## At [param age] the middles of the allies and of the enemies are at [param now], and it goes as
## far as [param to]: whichever it has not come to yet moves there, so far as it may in [param
## delta] seconds.
func follow(age: float, now: Vector2, to: float, delta: float) -> void:
	var far: float = FOLLOWS * delta
	if age < heals:
		out.x = move_toward(out.x, now.x, far)
	if age < strikes:
		out.y = move_toward(out.y, now.y, far)
		end = move_toward(end, to, far)
	if age < strikes_again:
		back.y = move_toward(back.y, now.y, far)
	if age < heals_again:
		back.x = move_toward(back.x, now.x, far)


## Where the middle of its body is at [param age].
func place(age: float) -> float:
	var in_front: float = out.x - way * DruidDeer.NOSE
	var blow: float = out.y - way * DruidDeer.HORNS
	if age <= heals:
		return lerpf(ring - way * DruidDeer.NOSE, in_front, age / heals)
	if age <= strikes:
		var share: float = (age - heals) / (strikes - heals)
		return lerpf(in_front, blow, share * lerpf(SETS_OFF, 1.0, share))
	if age < turns_back():
		return move_toward(blow, end, (age - strikes) * _pace())
	blow = back.y + way * DruidDeer.HORNS
	in_front = back.x + way * DruidDeer.NOSE
	if age <= strikes_again:
		return lerpf(end, blow, pow((age - turns_back()) / CHARGES, 2.0))
	if age <= heals_again:
		return lerpf(blow, in_front, (age - strikes_again) / (heals_again - strikes_again))
	return move_toward(in_front, _in_the_ring(), (age - heals_again) * LEAST_PACE)


## How fast it comes to the enemies on its way out, and goes on past them.
func _pace() -> float:
	var far: float = absf(out.y - way * DruidDeer.HORNS - out.x + way * DruidDeer.NOSE)
	return maxf(far * (2.0 - SETS_OFF) / (strikes - heals), LEAST_PACE)


func _in_the_ring() -> float:
	return ring - way * DruidDeer.TAIL


## When it is at the end of its way out.
func at_end() -> float:
	return strikes + absf(end - out.y + way * DruidDeer.HORNS) / _pace()


## When it sets off back; never without Round Again.
func turns_back() -> float:
	return strikes_again - CHARGES


## When it is gone: in the ring or, for one that does not turn, at the end of its way.
func is_gone() -> float:
	if strikes_again == INF:
		return at_end()
	return heals_again + absf(back.x + way * DruidDeer.NOSE - _in_the_ring()) / LEAST_PACE


## True while it stands on its hind legs, where it turns.
func rears(age: float) -> bool:
	return strikes_again < INF and age >= at_end() and age < turns_back()


## Which way it goes at [param age].
func facing(age: float) -> float:
	return -way if age >= (at_end() + turns_back()) / 2.0 else way


## True while its antlers are lowered.
func is_low(age: float) -> bool:
	return _near(age, strikes) or _near(age, strikes_again)


static func _near(age: float, blow: float) -> bool:
	return age >= blow - LOWERS and age < blow + LIFTS


## How long it takes at [param age] from its antlers to one who stands at [param x]; below 0 for one
## it has passed.
func until_at(x: float, age: float) -> float:
	var ahead: float = facing(age)
	return (x - place(age) - ahead * DruidDeer.HORNS) * ahead / _pace()
