class_name StatusBook
extends RefCounted
## The statuses on every fighter, kept from the simulation's events and in their order:
## a status is on from its STATUS_BEGAN to its STATUS_ENDED, so a frame holding both leaves
## nothing over. A fight's end, a wipe, a change of area or of stage clears the book as well, so no
## mark outlives the fight it was put on in. It reads nothing but the events, and changes nothing.
##
## As the battle does, a status put on again keeps its once-a-second clock
## ([method ShownStatus.put_on]). How strong it is its event says ([member SimEvent.strength]); a
## shield's left is worn down by the blows the flagged MISSED events say it absorbed.

## Fighter id to status kind to what the events have said of it.
var _on: Dictionary[int, Dictionary] = {}


## Notes what [param event] says of statuses, if anything.
func observe(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.STATUS_BEGAN:
			var mine: Dictionary = _on.get(event.target_id, {})
			var on: ShownStatus = mine.get(event.status, null)
			if on == null:
				on = ShownStatus.new(event.status as AbilityEffect.Status, event.tick)
				mine[event.status] = on
			var until: int = event.tick + event.amount
			on.put_on(event.source_id, event.ability_id, until, event.strength)
			_on[event.target_id] = mine
		SimEvent.Kind.MISSED:
			var shield: ShownStatus = find(event.target_id, AbilityEffect.Status.SHIELDED)
			if event.flag and shield != null:
				shield.amount = maxf(shield.amount - event.amount, 0.0)
		SimEvent.Kind.STATUS_ENDED:
			var mine: Dictionary = _on.get(event.target_id, {})
			mine.erase(event.status)
			if mine.is_empty():
				_on.erase(event.target_id)
		SimEvent.Kind.ENCOUNTER_ENDED, SimEvent.Kind.PARTY_WIPED, SimEvent.Kind.AREA_CHANGED:
			_on.clear()
		SimEvent.Kind.DEPTH_CHANGED:
			_on.clear()


## The statuses on fighter [param id], in [enum AbilityEffect.Status] order.
func statuses_of(id: int) -> Array[ShownStatus]:
	var found: Array[ShownStatus] = []
	var mine: Dictionary = _on.get(id, {})
	var kinds: Array = mine.keys()
	kinds.sort()
	for kind: int in kinds:
		var status: ShownStatus = mine[kind]
		found.append(status)
	return found


## The status [param kind] on fighter [param id], or null.
func find(id: int, kind: int) -> ShownStatus:
	if not _on.has(id):
		return null  # no empty dictionary made for a fighter with none: asked on every blow
	var status: ShownStatus = _on[id].get(kind, null)
	return status


## The share of fighter [param id]'s shield still to absorb, from 0 to 1 (1 with none on it).
func shield_left(id: int) -> float:
	var shield: ShownStatus = find(id, AbilityEffect.Status.SHIELDED)
	if shield == null or shield.full <= 0.0:
		return 1.0
	return clampf(shield.amount / shield.full, 0.0, 1.0)


## Every fighter with a status on it.
func fighters() -> Array[int]:
	var ids: Array[int] = []
	ids.assign(_on.keys())
	return ids


## True while no fighter has a status.
func is_empty() -> bool:
	return _on.is_empty()
