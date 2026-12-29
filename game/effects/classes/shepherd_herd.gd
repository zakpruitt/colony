class_name ShepherdHerd
extends RefCounted
## The run of the Shepherd's flock through a fight ([ShepherdWholeFlock]): a dozen sheep from behind
## the party past everybody's feet, over the enemies and out at the far side, and with them the ram
## before and the stragglers after. Where each of them is follows from the age of the act that shows
## them and from where the enemies are going to stand, so that they are there on the beat whatever
## those do. A place is counted along the floor the way they run, in pixels; times are the act's
## ages.

## How many there are, and after them by their index the ram and the three stragglers, the last of
## whom goes the wrong way first.
const SHEEP: int = 12
const RAM: int = 12
const STRAGGLER: int = 13
const WRONG_ONE: int = 15
const ALL: int = 16
## The share of the way over the enemies that the first has done as it is there; behind the ram it
## is so far before them.
const INTO_THEM: float = 0.4
const AFTER_THE_RAM: float = 12.0
## The seconds the first would like to take from where they come from to there, the slowest and the
## fastest they run, in pixels a second, and how fast the enemies' ends are followed.
const TAKES: float = 1.3
const PACES: Vector2 = Vector2(140, 260)
const FOLLOWS: float = 160.0
## For how long after the first is there they are still coming over the nearest enemy; how near and
## how far apart they run then, and by how much each is out of line.
const COMING: float = 0.6
const APART: Vector2 = Vector2(13, 22)
const UNEVEN: float = 5.0
## How far past the enemies they are gone, and by how much more some of them.
const PAST: float = 34.0
const SPREAD: float = 30.0
## How far the ram's nose is before its middle, how much faster than the flock the stragglers are
## and how far the second is behind the first.
const RAMS_NOSE: float = 13.0
const LATE_PACE: float = 1.25
const PAIR: float = 24.0
## The one that goes the wrong way first: for how long, how far, and how much faster it is then.
const ERRS: float = 0.42
const ERRS_BY: float = 34.0
const HURRIES: float = 1.6
## For how long after the fight is over those that are on their way run on.
const AFTER: float = 0.5
## How they bob, in radians a second and in pixels, and how much higher over the floor those behind
## the figures run.
const BOBS: float = 11.0
const BOB: float = 5.0
const RAMS_BOB: float = 3.0
const BEHIND: float = 3.0
## Over how many pixels one that comes in grows to its size, and the least of that it has.
const GROWS: float = 9.0
const LEAST: float = 0.4
## The tufts one leaves as it is gone, and how fast.
const TUFTS: int = 5
const TUFTS_FAST: float = 45.0

## 1 when they run to the right, -1 to the left, and the row their feet are over.
var way: float = 1.0
var row: float = 0.0
## Where they come from, and the last and the first of the party, followed.
var from: float = 0.0
var party: Vector2 = Vector2.ZERO
## The two ends of the enemies' bodies as the first is there, and later as they are, followed.
var near: float = 0.0
var far: float = 0.0
## When the first is there and when it sets off; when the ram butts the nearest enemy; when the
## first two stragglers are over the middle of them and when the last is.
var comes: float = INF
var butts: float = INF
var late: Vector2 = Vector2(INF, INF)
## Since when the fight is over.
var ended: float = INF

var _leaves: float = INF
var _pace: float = PACES.x
var _goal: float = 0.0
var _out: float = 0.0
var _apart: float = APART.x


## The party stands at [param ends], which it follows for [param delta] seconds.
func between(ends: Vector2, delta: float) -> void:
	party.x = move_toward(party.x, ends.x, FOLLOWS * delta)
	party.y = move_toward(party.y, ends.y, FOLLOWS * delta)


## The enemies stand from [param nearest] to [param furthest] at [param now], which it follows for
## [param delta] seconds.
func over(nearest: float, furthest: float, now: float, delta: float) -> void:
	near = move_toward(near, nearest, FOLLOWS * delta)
	far = move_toward(far, furthest, FOLLOWS * delta)
	if now < comes:
		_goal = near - AFTER_THE_RAM if butts < INF else lerpf(near, far, INTO_THEM)
		_out = far + PAST


## Whether none of them has set off by [param now].
func waits(now: float) -> bool:
	return now < _leaves


## Has them come from [param start], at the pace that has them there when [member comes] and the
## other times say. For as long as they wait ([method waits]) it may be asked again.
func set_out(start: float) -> void:
	from = start
	over(near, far, -INF, 0.0)
	var long: float = maxf(_goal - from, 1.0)
	_pace = clampf(long / TAKES, PACES.x, PACES.y)
	_leaves = comes - long / _pace
	if butts < INF:
		_leaves = minf(_leaves, butts - (near - RAMS_NOSE - from) / _pace)
	_apart = clampf((_goal - near + COMING * _pace) / (SHEEP - 1), APART.x, APART.y)


## Runner [param index] is at x at the age y, and runs on from there at z pixels a second.
func _line(index: int) -> Vector3:
	if index < SHEEP:
		var behind: float = index * _apart + UNEVEN * ShepherdTufts.share(index, 2)
		return Vector3(_goal - behind, comes, _pace)
	if index == RAM:
		return Vector3(near - RAMS_NOSE, butts, _pace)
	var middle: float = (near + far) * 0.5
	if index == WRONG_ONE:
		return Vector3(middle, late.y, _pace * HURRIES)
	return Vector3(middle - (index - STRAGGLER) * PAIR, late.x, _pace * LATE_PACE)


## Where the middle of runner [param index] is at [param now].
func place(index: int, now: float) -> float:
	var line: Vector3 = _line(index)
	if index == WRONG_ONE:
		var since: float = now - _turns(line)
		if since < -ERRS:
			return _party() + ERRS_BY + line.z / HURRIES * (since + ERRS)
		if since < 0.0:
			return _party() - ERRS_BY * since / ERRS
	return line.x + line.z * (now - line.y)


## When the one that goes the wrong way turns round for good, running then as [param line] says.
func _turns(line: Vector3) -> float:
	return line.y - (line.x - _party()) / line.z


## The middle of the party.
func _party() -> float:
	return (party.x + party.y) * 0.5


## Whether runner [param index] comes at all.
func is_coming(index: int) -> bool:
	if index < SHEEP:
		return true
	return butts < INF if index == RAM else late.x < INF


## Whether runner [param index] is on its way at [param now].
func is_here(index: int, now: float) -> bool:
	return is_coming(index) and _has_come(index, now) and now < gone(index)


func _has_come(index: int, now: float) -> bool:
	return place(index, minf(now, ended)) >= from


## When runner [param index] is gone.
func gone(index: int) -> float:
	var line: Vector3 = _line(index)
	var out: float = _out + SPREAD * ShepherdTufts.share(index, 5)
	return minf(line.y + (out - line.x) / line.z, ended + AFTER)


## When the last of them is gone, and what it left.
func last() -> float:
	var latest: float = -INF
	for index: int in ALL:
		if is_coming(index) and _has_come(index, ended):
			latest = maxf(latest, gone(index) + ShepherdTufts.LAST)
	return latest


## Where the feet of runner [param index] are in the world at [param now].
func feet(index: int, now: float) -> Vector2:
	var high: float = RAMS_BOB if index == RAM else BOB
	var up: float = high * absf(sin(now * BOBS + index * 1.9))
	return Vector2(place(index, now) * way, row - 1.0 - roundf(up))


## Draws on [param canvas] those that run before the figures at [param now], or [param is_behind]
## them, in [param worn]; before them also what those leave that are gone, each time the same for
## [param salt].
func draw(
	canvas: DrawerCanvas, now: float, is_behind: bool, worn: PackedColorArray, salt: int
) -> void:
	for index: int in ALL:
		if not is_coming(index):
			continue
		if is_here(index, now):
			if (index % 2 == 1 and index != WRONG_ONE) == is_behind:
				_draw_one(canvas, index, now, is_behind, worn)
		elif not is_behind and now >= gone(index) and _has_come(index, now):
			var spot: Vector2 = feet(index, gone(index)) - Vector2(0.0, 5.0)
			var since: float = now - gone(index)
			var most: float = ended + ShepherdLook.GOES_BY - gone(index)
			ShepherdTufts.draw(
				canvas, worn, spot, since, TUFTS, TUFTS_FAST, salt + index, 0.0, Vector2.ZERO, most
			)


func _draw_one(
	canvas: DrawerCanvas, index: int, now: float, is_behind: bool, worn: PackedColorArray
) -> void:
	var at: Vector2 = feet(index, now)
	var up: float = row - 1.0 - at.y
	at.y -= BEHIND if is_behind else 0.0
	var looks: float = way
	if index == WRONG_ONE:
		var since: float = now - _turns(_line(index))
		looks = -way if since >= -ERRS and since < 0.0 else way
	var frames: Array[ShepherdStamp] = ShepherdPictures.sheep
	if index == RAM:
		frames = ShepherdPictures.rams
	var grown: float = clampf((place(index, now) - from) / GROWS, LEAST, 1.0)
	frames[int(up * 2.0 > BOB)].draw(canvas, at, worn, looks, Vector2.ONE * grown)
