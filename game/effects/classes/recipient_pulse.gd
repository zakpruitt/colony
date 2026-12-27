extends RefCounted
## A flourish on each fighter a spell actually reached. Kept on the spell's
## shape so a chord with many parts uses a single act for all its recipients.


class Group:
	extends RefCounted
	var tick: int
	var since: float
	var part: StringName
	var ids := PackedInt32Array()
	var paint: Callable
	## How often it plays through, one time after the other.
	var times: int = 1


class Host:
	extends RefCounted
	var pulses: Array[Group] = []


## Game seconds a flourish plays through in.
const LIFE: float = 0.78


## Immediate statuses arrive one fighter at a time. A delayed effect comes
## with the list of those it reached. A fighter has one flourish of a part a tick,
## however many effects of that part reach it.
static func add(
	by: ClassDrawer,
	event: SimEvent,
	look: StringName,
	part: StringName,
	paint: Callable,
	times: int = 1
) -> void:
	var act: ClassDrawer.Act = by.find(look, event.source_id)
	var host: Host = by.shape_of(act) as Host if act != null else null
	if host == null or act.ability_id != event.ability_id:
		return
	var group: Group = null
	for other: Group in host.pulses:
		if other.tick == event.tick and other.part == part:
			group = other
			break
	if group == null:
		group = Group.new()
		group.part = part
		group.paint = paint
		group.times = times
		group.since = act.age
		group.tick = event.tick
		host.pulses.append(group)
	if event.kind == SimEvent.Kind.EFFECT_LANDED:
		for i: int in by.reached_count():
			group.ids.append(by.reached(i))
	elif not group.ids.has(event.target_id):
		group.ids.append(event.target_id)


## Follow the fighter briefly. The shared status mark lasts for the status.
static func show(by: ClassDrawer, act: ClassDrawer.Act) -> void:
	var host: Host = by.shape_of(act) as Host
	if host == null:
		return
	for group: Group in host.pulses:
		var t: float = (act.age - group.since) / LIFE
		if t >= group.times:
			continue
		for id: int in group.ids:
			if by.standing(id):
				group.paint.call(group.part, id, fmod(t, 1.0))
