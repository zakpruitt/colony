class_name ShellbackSliding
extends ShellbackLook.Closed
## The way the Shellback slides in one Slick: back a little for a run, then in, its shell at the
## nearest enemy as the shove lands, on behind them as that takes them away, and home.
##
## It is worked out from the seconds alone ([method place]), so it is where it should be whatever
## the frames are. Times are game seconds after the use, places pixels.

## When it sets off, and until what share of the time from there to the shove it goes back.
const SETS_OFF: float = 0.3
const GATHERS: float = 0.5
## The run it makes to the nearest if it can, and how far it goes back for it at least and at most.
const RUN: float = 36.0
const BACK := Vector2(8.0, 20.0)
## It goes on behind them for so long, so much of the way they are shoved, and is home so long
## after.
const GOES_ON: float = 0.3
const WITH_THEM: float = 0.7
const HOMEWARD: float = 0.55
## How fast it makes up for where the nearest goes meanwhile, in pixels a second.
const STEERS: float = 150.0
## How far it leans back as it gathers and as it slides home, and forward as it comes in.
const LEANS_BACK: float = 0.12
const LEANS_IN: float = 0.24
## Seconds its shell takes to grow as it sets off, and to be itself again as it is home; and the
## share of its run by which it is thrust out ahead.
const GROWS: float = 0.12
const THRUST: float = 0.6

## 1 to the right, -1 to the left.
var way: float = 1.0
## When the shove lands and how far that takes them.
var shove: float = 1.0
var pushed: float = 0.0
## Its hero's place, as that is now, and where that is drawn as the shove lands.
var home: float = 0.0
var goal: float = NAN


## Has it be at [param x] as the shove lands, [param delta] game seconds after it was told last: at
## once if it is told for the first time, else no faster than it can steer.
func aim(x: float, delta: float) -> void:
	goal = x if is_nan(goal) else move_toward(goal, x, STEERS * delta)


## Where its hero is drawn [param since] seconds after the use.
func place(since: float) -> float:
	var gathered: float = lerpf(SETS_OFF, shove, GATHERS)
	var behind: float = home - clampf(RUN - (goal - home) * way, BACK.x, BACK.y) * way
	if since < gathered:
		return lerpf(home, behind, smoothstep(SETS_OFF, gathered, since))
	var furthest: float = goal + pushed * WITH_THEM * way
	if since < shove:
		return lerpf(behind, goal, pow(_ran(since), 2.0))
	if since < shove + GOES_ON:
		return lerpf(goal, furthest, DrawerMath.ease_out((since - shove) / GOES_ON))
	return lerpf(furthest, home, smoothstep(shove + GOES_ON, at_home(), since))


## How far over backwards it leans, in radians; forwards below 0.
func lean(since: float) -> float:
	var gathered: float = lerpf(SETS_OFF, shove, GATHERS)
	if since < gathered:
		return LEANS_BACK * smoothstep(SETS_OFF, gathered, since)
	if since < shove:
		return lerpf(LEANS_BACK, -LEANS_IN, minf(_ran(since) * 2.0, 1.0))
	var over: float = smoothstep(shove + GOES_ON * 0.5, shove + GOES_ON, since)
	return (
		lerpf(-LEANS_IN, LEANS_BACK, over) * (1.0 - smoothstep(shove + GOES_ON, at_home(), since))
	)


## How far it holds its shell out ahead, from 0 to 1.
func thrust(since: float) -> float:
	var back: float = smoothstep(shove + GOES_ON, shove + GOES_ON + HOMEWARD * 0.6, since)
	return minf(_ran(since) / THRUST, 1.0) * (1.0 - back)


## How much bigger its shell is than on its arm, from 0 to 1.
func grown(since: float) -> float:
	var left: float = clampf((at_home() - since) / ShellbackLook.SHRINKS, 0.0, 1.0)
	return clampf((since - SETS_OFF) / GROWS, 0.0, 1.0) * left


## True from when it sets off until it is home.
func is_under_way(since: float) -> bool:
	return since >= SETS_OFF and since < at_home()


func at_home() -> float:
	return shove + GOES_ON + HOMEWARD


## How far it has got on its run, from 0 to 1.
func _ran(since: float) -> float:
	var gathered: float = lerpf(SETS_OFF, shove, GATHERS)
	return clampf((since - gathered) / (shove - gathered), 0.0, 1.0)
