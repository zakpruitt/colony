class_name UiChoice
extends RefCounted
## One option chosen of a list: a window's open tab, the Tally's measure or its span. The
## options are an enum's values, in the order the window shows them; [method next] and
## [method previous] step through them and wrap round the ends.
##
## [signal changed] is heard when the chosen option becomes another. [signal picked] is heard
## each time an option it holds is chosen, the one already chosen too: a window that shows its
## choice afresh on a second press of the same tab (its content back at the top) listens to it.

## The chosen option became another.
signal changed
## An option it holds was chosen, whether or not it was already.
signal picked

var _options: Array[int] = []
var _chosen: int = 0


## A choice of [param values], [param first] chosen (the first option when it holds no such).
func _init(values: Array[int], first: int = 0) -> void:
	_options = values.duplicate()
	_chosen = first if _options.has(first) or _options.is_empty() else _options[0]


## The options, in order.
func options() -> Array[int]:
	return _options.duplicate()


## The option chosen.
func chosen() -> int:
	return _chosen


## Chooses [param option]; one it does not hold changes nothing and is not heard.
func choose(option: int) -> void:
	if not _options.has(option):
		return
	var other: bool = option != _chosen
	_chosen = option
	if other:
		changed.emit()
	picked.emit()


## Chooses the option after the chosen one, the first after the last.
func next() -> void:
	_step(1)


## Chooses the option before the chosen one, the last before the first.
func previous() -> void:
	_step(-1)


func _step(by: int) -> void:
	if _options.is_empty():
		return
	var at: int = _options.find(_chosen)
	choose(_options[posmod(at + by, _options.size())])
