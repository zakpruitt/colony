class_name CampSwells
extends RefCounted
## The swells of what stands in the camp ([CampScene]): one told to grows to [constant MOST] times
## its size and back over [constant SECONDS], about its foot. What is at rest is never touched.

const SECONDS: float = 0.3
const MOST: float = 1.2

var _nodes: Array[Node2D] = []
## Seconds of each one's swell gone, or less than 0 while it has none, and how many have one: made
## once, so a swell allocates nothing a frame.
var _gone: PackedFloat32Array = PackedFloat32Array()
var _going: int = 0


## For [param nodes], each at [constant CampScene.SCALE] at rest.
func _init(nodes: Array[Node2D]) -> void:
	_nodes = nodes
	_gone.resize(nodes.size())
	_gone.fill(-1.0)


## Swells the one at [param index], from the start of its swell if it has one already.
func begin(index: int = 0) -> void:
	if _gone[index] < 0.0:
		_going += 1
	_gone[index] = 0.0


## Runs the swells on by [param delta] seconds; false when there was none.
func advance(delta: float) -> bool:
	if _going == 0:
		return false
	for i: int in _nodes.size():
		if _gone[i] < 0.0:
			continue
		var gone: float = _gone[i] + delta
		var grown: float = 1.0
		if gone >= SECONDS:
			gone = -1.0
			_going -= 1
		else:
			grown += (MOST - 1.0) * sin(PI * gone / SECONDS)
		_gone[i] = gone
		_nodes[i].scale = Vector2.ONE * CampScene.SCALE * grown
	return true


## Ends every swell at once, each thing at rest.
func stop() -> void:
	if _going == 0:
		return
	_going = 0
	for i: int in _nodes.size():
		if _gone[i] >= 0.0:
			_gone[i] = -1.0
			_nodes[i].scale = Vector2.ONE * CampScene.SCALE
