class_name SimRng
extends RefCounted
## A seeded random stream owned by the simulation.
##
## The sim never uses the global random functions: every roll comes from a
## SimRng, so a seed reproduces a run and the stream's position can be saved.

var _seed: int
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_seed = seed_value
	_rng.seed = seed_value


## A whole number from [param from] to [param to], both included.
func next_int(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


## A number from 0.0 to 1.0, both included.
func next_float() -> float:
	return _rng.randf()


## True with the given probability (0.0 never, 1.0 always).
func chance(probability: float) -> bool:
	return _rng.randf() < probability


## The index of one of [param weights], each drawn as often as its weight, 0 or more, is of
## their sum; one number is drawn. -1, with none drawn, when every weight is 0.
func weighted(weights: PackedInt32Array) -> int:
	var total: int = 0
	for weight: int in weights:
		total += weight
	if total <= 0:
		return -1
	var roll: int = next_int(1, total)
	for i: int in weights.size():
		roll -= weights[i]
		if roll <= 0:
			return i
	return weights.size() - 1


## An independent stream derived from this stream's seed and [param label].
## The result depends only on the seed and the label, never on how many
## numbers have been drawn, so systems cannot disturb each other's rolls.
func fork(label: String) -> SimRng:
	var derived: int = ("%d/%s" % [_seed, label]).sha256_buffer().decode_s64(0)
	return SimRng.new(derived)


## The stream's seed and position, for the state hash.
func save_state() -> Dictionary[String, int]:
	return {"seed": _seed, "state": _rng.state}
