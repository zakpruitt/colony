class_name ShepherdDog
extends RefCounted
## The sheepdog of the Shepherd's flock ([ShepherdWholeFlock]). It runs along behind everybody to
## the far side of the enemies, from there once round them, back before them and on behind them
## again, and lies down on the far side with its eyes on them for as long as they are slow. A place
## is counted the way the flock runs ([ShepherdHerd]); times are the ages of the act that shows it.

## How far past the enemies' bodies it turns round, and how fast it is round them, in pixels a
## second, with the least and the most seconds that takes.
const ASIDE: float = 13.0
const FAST: float = 230.0
const ROUND: Vector2 = Vector2(0.7, 1.5)
## The least pace it comes at.
const PACE: float = 150.0
## How long one of its leaps is, and how high.
const LEAP: float = 26.0
const HIGH: float = 2.0
## How fast it is off as they are slow no more, and for how long it is seen then.
const OFF: float = 170.0
const GOES: float = 0.4
const SHRINKS: float = 0.1
## How often it pricks up its ears as it lies, in seconds, and for how long.
const PRICKS: float = 1.3
const PRICKED: float = 0.3

## When it is on the far side, and since when it is not wanted any more.
var comes: float
var goes: float = INF

var _herd: ShepherdHerd
## Where it comes from and when it sets off, and how long it takes round them.
var _from: float
var _leaves: float = INF
var _round: float = 0.0
## Where it lies, once it does.
var _lies: float = INF


## The dog of [param herd], which is on the far side of the enemies at [param at].
func _init(herd: ShepherdHerd, at: float) -> void:
	_herd = herd
	comes = at
	tick(-INF)


func _near() -> float:
	return _herd.near - ASIDE


func _far() -> float:
	return _herd.far + ASIDE


## Until it sets off it waits where the flock does. It has lain down by [param now] if it is round
## them.
func tick(now: float) -> void:
	if now < _leaves:
		_from = _herd.from
		var long: float = _far() - _from
		_leaves = comes - long / maxf(PACE, long / ShepherdHerd.TAKES)
		_round = clampf(2.0 * (_far() - _near()) / FAST, ROUND.x, ROUND.y)
	if _lies == INF and now >= comes + _round:
		_lies = _far()


## Whether it is gone at [param now].
func is_gone(now: float) -> bool:
	return now >= goes + GOES


## Whether it is behind the figures at [param now].
func is_behind(now: float) -> bool:
	if now >= goes or now < comes:
		return true
	return now >= comes + _round * 0.5 and now < comes + _round


## Where the middle of it is at [param now].
func place(now: float) -> float:
	if now >= goes:
		return place(goes - 0.001) - OFF * (now - goes)
	if now < comes:
		return lerpf(_from, _far(), (now - _leaves) / (comes - _leaves))
	if _lies < INF:
		return _lies
	var done: float = minf((now - comes) / _round, 1.0) * 2.0
	return lerpf(_far(), _near(), done) if done < 1.0 else lerpf(_near(), _far(), done - 1.0)


## Draws it on [param canvas] as it is at [param now], in [param worn].
func draw(canvas: DrawerCanvas, now: float, worn: PackedColorArray) -> void:
	if now < _leaves or is_gone(now):
		return
	var at := Vector2(place(now) * _herd.way, _herd.row - 1.0)
	if _lies < INF and now < goes:
		var pricks: bool = fposmod(now, PRICKS) < PRICKED
		ShepherdPictures.dog_lies[int(pricks)].draw(canvas, at, worn, -_herd.way)
		return
	var goes_on: bool = now < comes or (now < goes and is_behind(now))
	var leapt: float = absf(place(now) - _from) / LEAP
	at.y -= roundf(HIGH * sin(PI * fposmod(leapt, 1.0)))
	var size: float = clampf((now - _leaves) / SHRINKS, 0.4, 1.0)
	if now >= goes:
		size = clampf((goes + GOES - now) / SHRINKS, 0.3, 1.0)
	var frames: Array[ShepherdStamp] = ShepherdPictures.dog_runs
	var frame: int = int(fposmod(leapt, 1.0) * frames.size())
	var looks: float = _herd.way if goes_on else -_herd.way
	frames[frame].draw(canvas, at, worn, looks, Vector2.ONE * size)
