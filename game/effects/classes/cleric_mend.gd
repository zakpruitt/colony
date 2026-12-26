class_name ClericMend
extends ClericLook
## Mend. At the use ("mend") two gold rings pass down over the ally it mends, one after the
## other [constant APART] apart, from over its head to its feet in [constant ClericLook.DOWN_LIFE]
## each (0.5 s in all), the second smaller and hot; they follow the ally. A short white line
## across the ally's chest closes from both ends to nothing in [constant CLOSE] as the first ring
## passes it, and a few motes rise.
##
## Second Ring passes a third ring down at its landing ("second_pass"); Overflow passes one down
## over every ally it mends at that landing ("rings"). Ward stands a dashed ring round the ally's
## chest, turning, its front half brighter, for as long as its shield lasts ("ward"). Lasting Mend
## and Stand Firm raise crosses and blades beside the ally.
##
## The ward waits on the fight; the rings play out.


## What one Mend shows: when its first ring passes the chest, worked out as it began.
class Mending:
	extends Pulse.Host
	var passes: float = 0.0


## The allies Overflow mended.
class Allies:
	extends RefCounted
	var ids := PackedInt32Array()


const ID: StringName = &"mend"
## Seconds between the two rings, and the second's size against the first.
const APART: float = 0.15
const SECOND_SIZE: float = 0.75
## The chest's line: half its length, and the seconds it takes to close.
const WOUND: int = 4
const CLOSE: float = 0.1
## Motes rising at the use.
const MOTES: int = 5
## Ward's ring round the chest: its half-width and half-height, its dashes, and how fast it turns.
const WARD: Vector2 = Vector2(9, 3)
const WARD_ON: int = 5
const WARD_OFF: int = 3
const WARD_TURN: float = 3.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.standing(event.target_id):
		drawer.begin(&"prayer", event, ability.windup + 0.25)


func used(event: SimEvent, _ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var act: ClassDrawer.Act = drawer.find(&"prayer", event.source_id)
	if act == null:
		act = drawer.begin(&"mend", event, APART + ClericLook.DOWN_LIFE)
	else:
		act.look = &"mend"
		act.target = event.target_id
		act.at = drawer.world().character(act.target).position
		act.age = 0.0
		act.life = APART + ClericLook.DOWN_LIFE
	var mending := Mending.new()
	var feet: float = act.at.y - 1.0
	var top: float = drawer.head_of(event.target_id).y - ClericLook.DOWN_ABOVE
	var chest: float = drawer.middle_of(event.target_id).y
	mending.passes = ClericLook.DOWN_LIFE * clampf((chest - top) / maxf(feet - top, 1.0), 0.0, 1.0)
	drawer.keep(act, mending)
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in MOTES:
		var spot := act.at + Vector2(rng.randf_range(-8.0, 8.0), -rng.randf_range(0.0, 8.0))
		var velocity := Vector2(0.0, -rng.randf_range(30.0, 60.0))
		drawer.spark(spot, velocity, tone().hot if i % 3 == 0 else tone().colour, 0.6)


## Second Ring: a third ring down over the ally it mended. Overflow: a ring down over each.
func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		&"second_ring":
			var act: ClassDrawer.Act = drawer.begin(&"second_pass", event, ClericLook.DOWN_LIFE)
			act.target = drawer.reached(0)
		&"overflow":
			var rings: ClassDrawer.Act = drawer.begin(&"rings", event, ClericLook.DOWN_LIFE)
			var allies := Allies.new()
			var count: int = drawer.reached_count()
			allies.ids.resize(count)
			for i: int in count:
				allies.ids[i] = drawer.reached(i)
			drawer.keep(rings, allies)


## Ward's shield: a ring round the ally's chest for the shield's ticks, unless it ends first.
func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.MENDING:
		Pulse.add(drawer, event, &"mend", &"lasting_mend", _bless)
	if event.status == AbilityEffect.Status.MIGHTY:
		Pulse.add(drawer, event, &"mend", &"stand_firm", _bless)
	if event.status != AbilityEffect.Status.SHIELDED:
		return
	var old: ClassDrawer.Act = drawer.find_on(&"ward", event.source_id, event.target_id)
	if old != null:
		old.end_tick = -1
		old.life = old.age
	var ward: ClassDrawer.Act = drawer.begin(&"ward", event, INF)
	ward.end_tick = event.tick + event.amount


func status_ended(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.SHIELDED:
		return
	var ward: ClassDrawer.Act = drawer.find_on(&"ward", event.source_id, event.target_id)
	if ward != null and ward.end_tick >= 0:
		ward.end_tick = -1
		ward.life = ward.age


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"ward" and not drawer.standing(act.target):
		act.end_tick = -1
		act.life = act.age


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"prayer":
			if drawer.standing(act.target):
				var t: float = minf(act.age / (act.life - 0.25), 1.0)
				var high := drawer.head_of(act.target) + Vector2.UP * DOWN_ABOVE
				for side: int in [-1, 1]:
					var p := high + Vector2(side * (16.0 - 12.0 * t), 5.0 - sin(PI * t) * 7.0)
					_star(p, 1.0 + 3.0 * t)
		&"mend":
			_draw_mend(act)
		&"second_pass":
			ring_down(act.target, act.age)
			var p: Vector2 = ring_down_at(act.target, act.age)
			if not is_nan(p.x):
				for side: int in [-1, 1]:
					_star(p + Vector2(10 * side, 0), 3.0)
		&"rings":
			var allies: Allies = drawer.shape_of(act) as Allies
			if allies != null:
				for id: int in allies.ids:
					ring_down(id, act.age)
		&"ward":
			if drawer.standing(act.target):
				var chest: Vector2 = drawer.middle_of(act.target)
				var turned: Vector3 = DrawerCanvas.dashes(
					WARD, WARD_ON, WARD_OFF, act.age * WARD_TURN
				)
				drawer.ring(chest, WARD, tone().dim, turned)
				drawer.ring(chest, WARD, tone().colour, turned, DrawerCanvas.LOWER_HALF)
				if act.age < 0.6:
					var span: float = 5.0 * sin(PI * act.age / 0.6)
					for side: int in [-1, 1]:
						var p := chest + Vector2(side * 9, 0)
						drawer.line(p, p + Vector2(-side * span, span), tone().colour)
						drawer.line(p, p + Vector2(-side * span, -span), tone().dim)


## How long the chest's line is each side of its middle at [param act]'s age: whole until the
## first ring passes, then closing from both ends to nothing.
func wound(act: ClassDrawer.Act) -> int:
	var mending: Mending = drawer.shape_of(act) as Mending
	if mending == null:
		return 0
	var closing: float = (act.age - mending.passes) / CLOSE
	if closing <= 0.0:
		return WOUND
	if closing >= 1.0:
		return -1
	return roundi(WOUND * (1.0 - closing))


func _draw_mend(act: ClassDrawer.Act) -> void:
	ring_down(act.target, act.age)
	ring_down(act.target, act.age - APART, SECOND_SIZE, true)
	var stitch: Vector2 = ring_down_at(act.target, act.age)
	if not is_nan(stitch.x):
		for side: int in [-1, 1]:
			var tail := stitch + Vector2(side * 11, 0)
			drawer.line(tail, tail + Vector2(-3 * side, -7), tone().dim)
			drawer.px(tail, tone().hot)
	var half: int = wound(act)
	if half < 0 or not drawer.standing(act.target):
		return
	var chest: Vector2 = drawer.middle_of(act.target)
	var x: int = roundi(chest.x)
	drawer.px_rect(Rect2i(x - half, roundi(chest.y), half * 2 + 1, 1), Color.WHITE)
