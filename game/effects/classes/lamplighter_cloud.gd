class_name LamplighterCloud
extends RefCounted
## A lot of moths on one trip: they set off one after another, from the lamp or from where they
## were, fly over in loops, and sit on a monster ([LamplighterBody]) till they set off on the
## next, or are home and gone. For whom it has no seat, those fly round it. Times are seconds after
## the use of the ability they fly for.

## Nowhere: a moth that is still in the lamp, or home again.
const GONE: Vector2 = Vector2.INF
## Seconds between one and the next: out of the lamp, on to another monster, and home.
const GAP_OUT: float = 0.055
const GAP_ON: float = 0.045
const GAP_HOME: float = 0.03
## Seconds the first flies for, which is there on the beat, and any from the fourth on; and home.
const FIRST: float = 0.4
const OTHERS: float = 0.65
const HOME: float = 0.45
## How high their way goes, by turns, and how wide the loop is that they fly in the middle of it.
const HIGH: Array[float] = [13.0, 18.0, 23.0, 9.0]
const LOOP: float = 5.0
## At a hit on the monster they rise by so much, by turns, and as far out; how many seconds they
## take to be up, and to sit again.
const RISE: Array[float] = [5.0, 8.0, 11.0]
const OUT: float = 5.0
const UP_IN: float = 0.07
const DOWN_IN: float = 0.4
## Those with no seat fly round it: how far beyond its side and how high over its middle, and
## radians a second.
const BESIDE: float = 5.0
const HOVER: float = 8.0
const TURNS: float = 2.6

## The fighter they fly to and sit on; -1 when they fly home.
var on: int = -1
## True once it is known that they are to sit there; while they fly round it till they may; and
## while they eat holes in it.
var sure: bool = false
var waits: bool = false
var eats: bool = false
var count: int = 0
## When the first sets off, and when they set off from there again.
var start: float = 0.0
var leaves: float = INF

var _first: float = FIRST
var _others: float = OTHERS
var _gap: float = GAP_OUT
var _salt: int = 0
## Where each sets off from, none for the lamp; the seats as the monster stands now, its middle and
## half its width.
var _from := PackedVector2Array()
var _seats := PackedVector2Array()
var _middle: Vector2 = Vector2.ZERO
var _half: float = 0.0
## How far up they are from a hit, 0 to 1, and whether they still rise.
var _up: float = 0.0
var _rising: bool = false


## [param moths] moths that leave the lamp for fighter [param id], the first there at [param due].
static func sent(id: int, moths: int, due: float, salt: int) -> LamplighterCloud:
	var cloud := LamplighterCloud.new()
	cloud.on = id
	cloud.count = moths
	cloud.start = due - FIRST
	cloud._salt = salt
	return cloud


## The same moths, from where they are at [param now], on their way to fighter [param id], the first
## there [param within] seconds on; home for -1.
func going_on(id: int, now: float, lamp: Vector2, within: float = FIRST) -> LamplighterCloud:
	var cloud := LamplighterCloud.new()
	cloud.on = id
	cloud.start = now
	cloud._first = within
	cloud._salt = _salt
	cloud._gap = GAP_ON if id >= 0 else GAP_HOME
	if id < 0:
		cloud._first = HOME
		cloud._others = HOME
	for index: int in count:
		var at: Vector2 = moth_at(index, now, lamp)
		if at != GONE:
			cloud._from.append(at)
	cloud.count = cloud._from.size()
	return cloud


## All of them sit where they fly to already.
func settle() -> void:
	start = -INF


## The monster has been hit: they flutter up.
func startle() -> void:
	_rising = true


## They sit where the monster stands now, and [param delta] seconds have gone by.
func follow(drawer: ClassDrawer, delta: float) -> void:
	_up = move_toward(_up, 1.0 if _rising else 0.0, delta / (UP_IN if _rising else DOWN_IN))
	_rising = _rising and _up < 1.0
	var sprite: CharacterSprite = drawer.world().character(on) if on >= 0 else null
	if sprite == null or (sprite.is_dead() and not _seats.is_empty()):
		return
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	_middle = drawer.middle_of(on)
	_half = SpriteBounds.half_width(sprite)
	var places: PackedVector2Array = body.seats_by_holes if eats else body.seats
	_seats.resize(places.size())
	body.bring_to_world(sprite, places, _seats)


## True once every one of them is home.
func is_home(now: float) -> bool:
	return on < 0 and now >= start + (count - 1) * _gap + _others


## True while moth [param index] sits.
func sits(index: int, now: float) -> bool:
	var there: bool = now >= start + index * _gap + _flight(index)
	return on >= 0 and not waits and _up <= 0.0 and index < _seats.size() and there


## Where moth [param index] is at [param now], [constant GONE] while it is in the lamp, at
## [param lamp].
func moth_at(index: int, now: float, lamp: Vector2) -> Vector2:
	var since: float = now - start - index * _gap
	var from: Vector2 = lamp if _from.is_empty() else _from[index]
	if since < 0.0:
		return GONE if _from.is_empty() else from
	var share: float = since / _flight(index)
	if share >= 1.0:
		return GONE if on < 0 else _seat(index, now) + _risen(index, now)
	var to: Vector2 = lamp if on < 0 else _seat(index, now)
	var turn: float = TAU * (1.25 * share + LamplighterLook.chance(_salt, index))
	var loop: Vector2 = Vector2.from_angle(turn) * LOOP * sin(share * PI)
	var high: float = HIGH[index % HIGH.size()]
	return LamplighterLook.over(from, to, smoothstep(0.0, 1.0, share), high) + loop


func _flight(index: int) -> float:
	return lerpf(_first, _others, minf(index / 3.0, 1.0))


## Where moth [param index] belongs at [param now]: on its seat, or round the monster.
func _seat(index: int, now: float) -> Vector2:
	if index < _seats.size() and not waits:
		return _seats[index]
	var angle: float = now * TURNS + index * 2.1
	return _middle + Vector2(cos(angle) * (_half + BESIDE), sin(angle * 1.7) * HOVER - HOVER / 2.0)


## How far moth [param index] is off its seat after a hit.
func _risen(index: int, now: float) -> Vector2:
	if _up <= 0.0:
		return Vector2.ZERO
	var away: float = clampf((_seat(index, now).x - _middle.x) / 8.0, -1.0, 1.0)
	var shiver := Vector2(sin(now * 17.0 + index * 2.0), cos(now * 13.0 + index))
	return (Vector2(away * OUT, -RISE[index % RISE.size()]) + shiver) * _up
