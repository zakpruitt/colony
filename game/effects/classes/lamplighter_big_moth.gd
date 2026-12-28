class_name LamplighterBigMoth
extends RefCounted
## The one of the Lamplighter's moths that is as big as a hero's head. It comes out of the lamp with
## the others and circles a monster, before it and behind it by turns; at each of its blows it dives
## through it and is up again on the far side, and after the last it flies home. Times are seconds
## after the use.

## Its wings up, level and down: `#` black, `m` dim, `o` the colour, `O` hot, `W` white.
const UP: Array[String] = [
	"oo...........oo",
	"oOo.........oOo",
	"o#Oo..m.m..oO#o",
	".o#Oo..m..oO#o.",
	".o##Oo.W.oO##o.",
	"..o###oWo###o..",
	"...oO#OWO#Oo...",
	"....oooOooo....",
	".......O.......",
]
const LEVEL: Array[String] = [
	"....m.....m....",
	".....m...m.....",
	".oooo..W..oooo.",
	"oO##OooWooO##Oo",
	"o#WW#OoWoO#WW#o",
	".oO##OoWoO##Oo.",
	"..oooo.O.oooo..",
	"....oo.O.oo....",
	".......O.......",
]
const DOWN: Array[String] = [
	".....m...m.....",
	"......m.m......",
	".....ooWoo.....",
	"...ooO#W#Ooo...",
	"..oO##oWo##Oo..",
	".oO#WooWooW#Oo.",
	".o##Oo.O.oO##o.",
	"oO#oo..O..oo#Oo",
	"oo.....O.....oo",
]
## The pixel of them that is its middle.
const MIDDLE: Vector2i = Vector2i(7, 4)
## Its wing beats, in changes a second, and the poses they go through.
const BEATS: float = 13.0
const BEAT: Array[int] = [0, 1, 2, 1]
## When it leaves the lamp and is there, and how high its way goes.
const LEAVES: float = -0.1
const THERE: float = 0.5
const HIGH: float = 20.0
## Its circle: how far out at least and beyond the monster's side, how flat, and how far over the
## monster's middle. It goes round once from blow to blow.
const ROUND: float = 19.0
const BEYOND: float = 6.0
const FLAT: float = 6.0
const OVER: float = 4.0
## Seconds it dives for, and is up again in; how long after its last blow it turns home, and the
## seconds it takes.
const DIVES: float = 0.28
const RISES: float = 0.34
const LINGERS: float = 0.5
const HOME: float = 0.5

## When each of its blows lands, and when it turns home.
var blows := PackedFloat32Array()
var home: float = INF

## The way it dives, 1 to the right, how wide it circles, and the seconds of a round.
var _way: float = 1.0
var _round: float = ROUND
var _turn: float = 1.2
## Where the monster's middle was last, and where it turned home.
var _middle: Vector2 = Vector2.ZERO
var _from: Vector2 = Vector2.ZERO


## One that strikes as [param effect] lands, [param way] the way it dives.
static func sent(effect: AbilityEffect, way: float) -> LamplighterBigMoth:
	var moth := LamplighterBigMoth.new()
	moth._way = way
	moth._turn = effect.every
	for i: int in effect.repeats:
		moth.blows.append(effect.delay + i * effect.every)
	return moth


## Its three poses painted in [param tone].
static func painted(tone: DeepglowTone, dark: Color) -> Array[PixelInk]:
	var inks: Array[PixelInk] = []
	for rows: Array[String] in [UP, LEVEL, DOWN] as Array[Array]:
		var ink := PixelInk.new()
		for y: int in rows.size():
			for x: int in rows[y].length():
				var colour: Color = tone.colour
				match rows[y][x]:
					".":
						continue
					"#":
						colour = dark
					"m":
						colour = tone.dim
					"O":
						colour = tone.hot
					"W":
						colour = Color.WHITE
				ink.put(Vector2(Vector2i(x, y) - MIDDLE), colour)
		inks.append(ink)
	return inks


## The monster stands at [param middle], [param half] pixels wide to either side. It turns home at
## [param now] when it [param falls], or once its last blow has landed.
func follow(middle: Vector2, half: float, now: float, falls: bool, lamp: Vector2) -> void:
	if home < INF:
		return
	if not falls:
		_middle = middle
		_round = maxf(ROUND, half + BEYOND)
	if falls or now >= blows[-1] + LINGERS:
		_from = place(now, lamp)
		home = now


## True while it is out of the lamp.
func is_out(now: float) -> bool:
	return now >= LEAVES and now < home + HOME


## Which of its poses it has at [param now].
func pose(now: float) -> int:
	for blow: float in blows:
		if now > blow - DIVES and now < blow:
			return 0
		if now >= blow and now < blow + 0.1:
			return 2
	return BEAT[posmod(int(now * BEATS), BEAT.size())]


## True while it goes round behind the monster.
func is_behind(now: float) -> bool:
	return now > THERE and now < home and _dive(now) <= 0.0 and sin(_angle(now)) < 0.0


## Where its middle is at [param now], the lamp at [param lamp].
func place(now: float, lamp: Vector2) -> Vector2:
	if now >= home:
		return LamplighterLook.over(_from, lamp, minf((now - home) / HOME, 1.0), HIGH)
	var angle: float = _angle(now)
	var out := Vector2(cos(angle) * _round * _way, sin(angle) * FLAT - OVER)
	if now < THERE:
		var share: float = smoothstep(0.0, 1.0, (now - LEAVES) / (THERE - LEAVES))
		return LamplighterLook.over(lamp, _middle + out, share, HIGH)
	return _middle + out * (1.0 - _dive(now))


## Round its circle, in radians: a quarter before its furthest back as each blow lands, so that it
## dives from the near side and comes up on the far one.
func _angle(now: float) -> float:
	return TAU * (now - blows[0]) / _turn - PI / 2.0


## How far it is down from its circle in a dive: 1 as a blow lands.
func _dive(now: float) -> float:
	for blow: float in blows:
		if now > blow - DIVES and now <= blow:
			return ((now - blow + DIVES) / DIVES) ** 2.0
		if now > blow and now < blow + RISES:
			return (1.0 - (now - blow) / RISES) ** 2.0
	return 0.0
