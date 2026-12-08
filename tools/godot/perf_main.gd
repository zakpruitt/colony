extends Main
## The main scene as `python tools/dev.py perf` plays it, from the simulation it is handed.
## Run through `-s`, the scene has no save store, settings or window settings, so nothing it
## does reaches a file.

## The simulation to play. Set before the scene enters the tree.
var start: Simulation


func _load_or_new() -> Simulation:
	return start
