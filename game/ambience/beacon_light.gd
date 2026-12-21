class_name BeaconLight
extends RefCounted
## What the Beacon at camp does to the labyrinth's light, as the view sees it: each stage built
## lights the labyrinth a step more. It is light alone: the simulation does not know of it.
##
## The stage is read from the simulation as the view is set up and when a stage is raised
## ([code]GREAT_WORK_RAISED[/code]), never every frame; whoever uses it compares [member stage]
## with the stage it last acted on.

## How much further the party's own light reaches, its core and rings alike, from stage 1.
const TORCH_REACH: float = 1.25
## How many tiles round a seen place are seen, from stage 2.
const SEEN_REACH: int = 6
const BEACON: StringName = &"beacon"
## The stage from which each step of light is lit.
const FOOTING: int = 1
const TOWER: int = 2
const LAMP_ROOM: int = 3
const THE_LIGHT: int = 4

## The Beacon's stage as the view last read it.
var stage: int = 0
## How many times the stage has been read, for tests.
var reads: int = 0

var _simulation: Simulation


## Reads the stage now and again each time one is raised.
func setup(simulation: Simulation, listeners: WorldListeners) -> void:
	_simulation = simulation
	_read()
	listeners.hear(_on_sim_event, [SimEvent.Kind.GREAT_WORK_RAISED])


## How far the party's light reaches, as a share of its reach with no Beacon.
func torch_scale() -> float:
	return TORCH_REACH if stage >= FOOTING else 1.0


## How many tiles of earth round a seen place are seen.
func seen_reach() -> int:
	return SEEN_REACH if stage >= TOWER else AmbienceSeen.REACH


## True when every side path's gate glints in the black.
func shows_side_paths() -> bool:
	return stage >= LAMP_ROOM


## True when nothing of the stage shown is black and every room's lamps are lit.
func lights_all() -> bool:
	return stage >= THE_LIGHT


func _on_sim_event(_event: SimEvent) -> void:
	_read()


func _read() -> void:
	reads += 1
	stage = _simulation.works.stage(BEACON)
