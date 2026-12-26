class_name WorldListeners
extends RefCounted
## Who hears each kind of the world's events ([signal World.sim_event]): every listener under
## `game/` connects here, saying the kinds it hears, and is called for those and no other. A
## fight's busiest frame tells some thirty events, and most listeners care for a few kinds, so a
## listener is not called for an event only to return at once.
##
## The world connects [method tell] to its signal before anything else, so a listener here hears
## each event in the order it connected, as it would on the signal, and before anything that
## connects to the signal itself (tests and tools may).

## Every listener, in the order it connected, and the kinds each hears (none: every kind).
var _listeners: Array[Callable] = []
var _kinds: Array[PackedInt32Array] = []
## Per kind, the listeners that hear it, in order; empty once a listener came or went, until the
## next event. Made anew, never changed in place: an event being told goes on to those it was told
## to as it began.
var _by_kind: Array[Array] = []


## Calls [param listener] with every event of [param kinds] from now on, after those connected
## before it; with no kinds, with every event. Nothing when it already listens.
func hear(listener: Callable, kinds: Array[SimEvent.Kind] = []) -> void:
	if _listeners.has(listener):
		return
	_listeners.append(listener)
	var heard: PackedInt32Array = []
	for kind: SimEvent.Kind in kinds:
		heard.append(kind)
	_kinds.append(heard)
	_by_kind = []


## [param listener] hears nothing more.
func stop(listener: Callable) -> void:
	var index: int = _listeners.find(listener)
	if index < 0:
		return
	_listeners.remove_at(index)
	_kinds.remove_at(index)
	_by_kind = []


## True while [param listener] listens.
func hears(listener: Callable) -> bool:
	return _listeners.has(listener)


## Every listener, in the order each hears an event. A listener whose object has been freed is
## dropped first.
func listeners() -> Array[Callable]:
	_drop_freed()
	return _listeners.duplicate()


## The kinds [param listener] hears; none when it hears every kind (or does not listen).
func kinds_of(listener: Callable) -> Array[SimEvent.Kind]:
	var found: Array[SimEvent.Kind] = []
	var index: int = _listeners.find(listener)
	if index >= 0:
		for kind: int in _kinds[index]:
			found.append(kind as SimEvent.Kind)
	return found


## Tells [param event] to each listener of its kind, in order. A listener whose object has been
## freed is dropped.
func tell(event: SimEvent) -> void:
	if _by_kind.is_empty():
		_sort()
	var gone: bool = false
	for listener: Callable in _by_kind[event.kind]:
		if listener.is_valid():
			listener.call(event)
		else:
			gone = true
	if gone:
		_drop_freed()


func _drop_freed() -> void:
	var dropped: bool = false
	for index: int in range(_listeners.size() - 1, -1, -1):
		if not _listeners[index].is_valid():
			_listeners.remove_at(index)
			_kinds.remove_at(index)
			dropped = true
	if dropped:
		_by_kind = []


## Makes the lists of who hears each kind again.
func _sort() -> void:
	var made: Array[Array] = []
	for kind: int in SimEvent.Kind.size():
		var told: Array[Callable] = []
		for index: int in _listeners.size():
			if _kinds[index].is_empty() or _kinds[index].has(kind):
				told.append(_listeners[index])
		made.append(told)
	_by_kind = made
