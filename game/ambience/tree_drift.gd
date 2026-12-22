class_name TreeDrift
extends Node2D
## What the Elder Tree at camp does in the labyrinth: leaves, and once it is in blossom petals,
## drift down round the party, more of them a stage ([constant COUNTS]). It is a thing to see
## alone: the simulation does not know of it.
##
## It draws under the darkness, so they are lit as the party is and lost in the black. Each is
## placed by the time and where the party is, so nothing is made or kept for them, and one the
## party walks past stays behind it. The stage is read as the view is set up and when one is
## raised, never every frame; with none raised it draws nothing.

const TREE: StringName = &"elder_tree"
## How many are in the air at each stage, from none raised.
const COUNTS: Array[int] = [0, 1, 3, 6, 14]
## The stage whose drift is petals.
const BLOSSOM: int = 4
## World pixels either side of the party they are in, how high over its middle they start, and
## how far down they come.
const HALF_WIDE: float = 96.0
const HIGH: float = 44.0
const TALL: float = 56.0
## Pixels a second down and across, and the sway.
const FALL: float = 9.0
const WIND: float = -5.0
const SWAY: float = 5.0
## The share of the way down in which one shows itself, and at the end is gone.
const FADE: float = 0.15
const LEAF: StringName = &"mossy_hollow_7"
const LEAF_HOT: StringName = &"mossy_hollow_light"
const PETAL: StringName = &"cleric_rosewater"
const PETAL_HOT: StringName = &"cleric_rosewater_hot"

## The tree's stage as the view last read it.
var stage: int = 0

var _simulation: Simulation
var _time: float = 0.0
var _about: Vector2 = Vector2.ZERO
var _colour: Color
var _hot: Color


func _init() -> void:
	name = "TreeDrift"
	visible = false


## Reads the stage now and again each time one is raised.
func setup(simulation: Simulation, listeners: WorldListeners) -> void:
	_simulation = simulation
	_read()
	listeners.hear(_on_sim_event, [SimEvent.Kind.GREAT_WORK_RAISED])


## How many are in the air.
func count() -> int:
	return COUNTS[clampi(stage, 0, COUNTS.size() - 1)]


## Moves them on by [param delta] seconds round a party whose middle is at [param about].
func advance(delta: float, about: Vector2) -> void:
	if not visible:
		return
	_time += delta
	_about = about
	queue_redraw()


## How far down number [param index] is at [param time] seconds, 0 to 1.
static func fallen(index: int, time: float) -> float:
	return fposmod(index * 0.618 + time * FALL / TALL, 1.0)


## Where number [param index] is at [param time] seconds, in world pixels, round a party at
## [param about].
static func place_of(index: int, time: float, about: Vector2) -> Vector2:
	var across: float = index * 71.0 + time * WIND + sin(time * 1.1 + index * 2.0) * SWAY
	return Vector2(
		about.x + fposmod(across - about.x + HALF_WIDE, HALF_WIDE * 2.0) - HALF_WIDE,
		about.y - HIGH + fallen(index, time) * TALL
	)


func _on_sim_event(_event: SimEvent) -> void:
	_read()


func _read() -> void:
	stage = _simulation.works.stage(TREE)
	visible = count() > 0
	var blossom: bool = stage >= BLOSSOM
	_colour = Deepglow.colour(PETAL if blossom else LEAF)
	_hot = Deepglow.colour(PETAL_HOT if blossom else LEAF_HOT)


func _draw() -> void:
	for index: int in count():
		var down: float = fallen(index, _time)
		var colour: Color = _hot if index % 3 == 0 else _colour
		colour.a = clampf(minf(down, 1.0 - down) / FADE, 0.0, 1.0)
		# Turning over as it falls: flat, then on its edge.
		var flat: bool = fposmod(_time * 1.6 + index * 0.7, 2.0) < 1.2
		var size := Vector2(2, 1) if flat else Vector2(1, 1)
		draw_rect(Rect2(place_of(index, _time, _about).round(), size), colour)
