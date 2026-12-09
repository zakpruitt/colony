class_name GamePace
extends RefCounted
## The game's one pace: how fast game time runs against the clock on the wall, and the only
## place that says so.
##
## The simulation counts ticks and game seconds and knows nothing of real time. Whatever
## turns one into the other asks here: the driver for the ticks real time comes to, the replay
## of time away, what plays along with the simulation, and every time the player reads, which
## is in real seconds ([method real], [method real_of_ticks], [method a_second]).

## Seconds of game time that pass in a second of real time.
const RATE: float = 1.5
## Ticks of the simulation in a second of real time.
const TICKS_A_SECOND: float = Simulation.TICKS_PER_SECOND * RATE


## The real seconds [param game_seconds] of game time last: what a countdown, a clock or a
## length in a tip shows.
static func real(game_seconds: float) -> float:
	return game_seconds / RATE


## The real seconds [param ticks] of the simulation last.
static func real_of_ticks(ticks: int) -> float:
	return float(ticks) / TICKS_A_SECOND


## How many times a real second what happens [param a_game_second] times in a game second
## happens: what a rate shows.
static func a_second(a_game_second: float) -> float:
	return a_game_second * RATE


## The ticks [param real_seconds] of real time come to, to the nearest tick.
static func ticks_in(real_seconds: float) -> int:
	return roundi(real_seconds * TICKS_A_SECOND)


## A window of [param ticks] ticks of real time at one game second a second, as wide in real
## time at the pace: rounded up to a whole tick.
static func window(ticks: int) -> int:
	return ceili(ticks * RATE)
