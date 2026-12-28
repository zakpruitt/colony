class_name BardEarworm
extends BardLook
## Earworm ("staff"). At the use a staff of three wavy lines grows from the Bard's instrument to
## the target over [constant GROW], [constant LINES_APART] pixels apart, the middle line in the
## class colour and the outer two dim, the waves moving along it; four notes ride along it toward
## the target. It stands for as long as the ability has landings to come, and while it stands
## four notes circle the target's head. At each landing that reaches the target a note pops off
## it and a ring pulses on the floor under it. On the tick of the last landing held, whether or not
## that took hold of the target, the staff pulls back from the Bard over [constant PULL], a halo
## stands at the target's feet and six notes are thrown out from it. The target's body is not
## moved.
##
## Stuck in the Head keeps the staff until its three landings more. Catchy widens the floor ring
## to its radius and pops a note off each fighter beside the target it weakened. Singalong pops a
## note off each fighter it struck at each of its landings. Off Beat drops notes out of time,
## Dizzy spins them round the victim.
##
## The staff and the notes about the head end with the fight; a ring, the halo and the notes
## thrown play out.


## What one Earworm shows as it goes.
class Staff:
	extends Pulse.Host
	## Where the staff's ends are: the instrument, and over the target's feet (followed while it
	## stands).
	var from: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2.ZERO
	## The target's head, followed while it stands.
	var head: Vector2 = Vector2.ZERO
	## The tick of the last landing held.
	var last_tick: int = -1
	## The act's age the staff began to pull back at, and the fight ended at; INF before.
	var pulled: float = INF
	var cut: float = INF
	## The floor ring's half-width, and the rings pulsing: each one's start, the first [member
	## rings].
	var ring_half: float = 0.0
	var reprise: float = INF
	var ring_since := PackedFloat32Array()
	var rings: int = 0
	## The halo at the end: its place and start.
	var halo_at: Vector2 = Vector2.ZERO
	var halo_since: float = -INF


const ID: StringName = &"earworm"
## Seconds the staff takes to grow and to pull back.
const GROW: float = 0.4
const PULL: float = 0.2
## The staff: pixels between its lines, its waves' height, length and speed, and where it ends
## over the target's feet.
const LINES_APART: int = 3
const WAVE_HIGH: float = 2.4
const WAVE_LENGTH: float = 0.3
const WAVE_SPEED: float = 9.0
const AIM_HIGH: float = 15.0
## The notes riding along it and round the head: how many, how fast, how far round.
const RIDING: int = 4
const RIDE_SPEED: float = 0.7
const CIRCLE_SPEED: float = 5.0
const CIRCLE: Vector2 = Vector2(11, 4)
## The floor ring: its seconds and its half-width without Catchy; rings a use may keep.
const RING_LIFE: float = 0.35
const RING_HALF: float = 14.0
const MOST_RINGS: int = 8
## Notes thrown at the end.
const END_NOTES: int = 6


func used(event: SimEvent, ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var staff := Staff.new()
	var source: CharacterSprite = drawer.world().character(event.source_id)
	var target: CharacterSprite = drawer.world().character(event.target_id)
	var facing: float = 1.0 if target.position.x >= source.position.x else -1.0
	staff.from = BardDrawer.instrument(source.position, facing) + Vector2(3.0 * facing, -1.0)
	staff.to = Vector2(target.position.x, drawer.floor_row() - AIM_HIGH)
	staff.head = drawer.head_of(event.target_id)
	staff.last_tick = event.tick
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later() and effect.lands == AbilityEffect.Lands.TARGET:
			staff.last_tick = maxi(staff.last_tick, DrawerEffects.last_landing(effect, event.tick))
	var catchy: AbilityEffect = DrawerEffects.added_by(ability, &"catchy")
	var extra: AbilityEffect = DrawerEffects.added_by(ability, &"stuck_in_the_head")
	if extra != null:
		staff.reprise = extra.delay
	staff.ring_half = RING_HALF
	if catchy != null:
		staff.ring_half = maxf(RING_HALF, catchy.radius * World.TILE)
	staff.ring_since.resize(MOST_RINGS)
	var act: ClassDrawer.Act = drawer.begin(&"staff", event, INF)
	act.end_tick = staff.last_tick + BardLook.PAST_LAST
	drawer.keep(act, staff)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"staff", event.source_id)
	var staff: Staff = drawer.shape_of(act) as Staff if act != null else null
	if staff == null:
		return
	if augment == &"dizzy" or augment == &"singalong":
		Pulse.add(drawer, event, &"staff", augment, _sound)
	if augment == &"singalong":
		for i: int in drawer.reached_count():
			_pop(drawer.reached_at(i))
		return
	var feet: Vector2 = Vector2.INF
	for i: int in drawer.reached_count():
		if drawer.reached(i) == act.target:
			feet = drawer.reached_at(i)
	if feet == Vector2.INF:
		return
	if staff.rings < MOST_RINGS:
		staff.ring_since[staff.rings] = act.age
		staff.rings += 1
	_pop(feet)
	if event.tick >= staff.last_tick:
		_finish(act, staff, feet)


## Catchy: a note off each fighter beside the target it weakened.
func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.SLOWED:
		Pulse.add(drawer, event, &"staff", &"off_beat", _sound)
	if event.status != AbilityEffect.Status.WEAKENED:
		return
	var act: ClassDrawer.Act = drawer.find(&"staff", event.source_id)
	if act == null or act.age > 0.0 or event.target_id == act.target:
		return
	if drawer.standing(event.target_id):
		Pulse.add(drawer, event, &"staff", &"catchy", _sound)
		_pop(drawer.world().character(event.target_id).position)


## A last landing that did not take hold (a guardian shakes a stun off) is never handed on: the tune
## ends on its tick all the same.
func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var staff: Staff = drawer.shape_of(act) as Staff
	if staff == null or not drawer.standing(act.target):
		return
	var feet: Vector2 = drawer.world().character(act.target).position
	staff.to.x = feet.x
	staff.head = drawer.head_of(act.target)
	if drawer.world().simulation.tick >= staff.last_tick:
		_finish(act, staff, feet)


## The tune ends, once: the staff pulls back, the halo opens at the target's [param feet] and the
## notes are thrown out from there.
func _finish(act: ClassDrawer.Act, staff: Staff, feet: Vector2) -> void:
	if staff.pulled < INF:
		return
	staff.pulled = act.age
	staff.halo_at = Vector2(feet.x, feet.y - 3.0)
	staff.halo_since = act.age
	throw_notes(Vector2(feet.x, feet.y - 12.0), END_NOTES, 35.0, 16.0)
	act.end_tick = -1
	act.life = act.age + maxf(DrawerEffects.HALO_LIFE, RING_LIFE)


## The staff ends; a ring, the halo and the notes play out.
func ending(act: ClassDrawer.Act) -> void:
	var staff: Staff = drawer.shape_of(act) as Staff
	if staff == null:
		return
	staff.cut = act.age
	var done: float = staff.halo_since + DrawerEffects.HALO_LIFE
	if staff.pulled < INF:
		done = maxf(done, staff.pulled + PULL)
	for i: int in staff.rings:
		done = maxf(done, staff.ring_since[i] + RING_LIFE)
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"upbeat":
		_upbeat(act)
		return
	var staff: Staff = drawer.shape_of(act) as Staff
	if staff == null:
		return
	if act.age < staff.cut:
		_draw_staff(act, staff)
	for i: int in staff.rings:
		var since: float = act.age - staff.ring_since[i]
		if since >= 0.0 and since < RING_LIFE:
			var share: float = since / RING_LIFE
			var wide: float = roundf(lerpf(6.0, staff.ring_half, DrawerMath.ease_out(share)))
			var colour: Color = tone().hot if share < 0.25 else tone().colour
			var row: float = drawer.floor_row() - 2.0
			var opened := Vector2(wide, maxf(roundf(wide * 0.25), 1.0))
			drawer.ring(Vector2(staff.to.x, row), opened, colour)
	halo(staff.halo_at, act.age - staff.halo_since)


## How far the staff reaches from the Bard at [param age], as a share of the way (0 to 1), and
## from where it is pulled back: Vector2(back, front).
func reach(staff: Staff, age: float) -> Vector2:
	var front: float = DrawerMath.ease_out(age / GROW)
	var back: float = 0.0
	if age >= staff.pulled:
		back = clampf((age - staff.pulled) / PULL, 0.0, 1.0)
	return Vector2(back, front)


## The staff's three lines, painted as runs along their rows; the notes riding it and round the
## head while it stands.
func _draw_staff(act: ClassDrawer.Act, staff: Staff) -> void:
	var span: Vector2 = reach(staff, act.age)
	if span.x >= 1.0:
		return
	var x0: int = roundi(staff.from.x)
	var x1: int = roundi(staff.to.x)
	var long: int = absi(x1 - x0)
	if long < 2:
		return
	var way: int = signi(x1 - x0)
	var first: int = ceili(span.x * long)
	var last: int = floori(span.y * long)
	var run_from: int = first
	var run_y: int = _wave_y(staff, act.age, first, long, x0 + way * first)
	for i: int in range(first + 1, last + 2):
		var y: int = run_y if i > last else _wave_y(staff, act.age, i, long, x0 + way * i)
		if i <= last and y == run_y:
			continue
		_three(x0 + way * run_from, x0 + way * (i - 1), run_y)
		run_from = i
		run_y = y
	if act.age >= staff.pulled:
		return
	var hot: Color = tone().hot
	if span.y >= 1.0:
		var tip := staff.to + Vector2(0, -3)
		var coil: float = act.age * CIRCLE_SPEED
		for i: int in 12:
			var a: float = coil + i * 0.45
			var p := tip + Vector2(cos(a), sin(a)) * (2.0 + i * 0.44)
			drawer.px(p, tone().colour if i > 7 else tone().dim)
	for k: int in RIDING:
		var share: float = fposmod(act.age * RIDE_SPEED + float(k) / RIDING, 1.0)
		if share < span.x or share > span.y:
			continue
		var i: int = roundi(share * long)
		BardNotes.glyph(
			drawer,
			x0 + way * i,
			_wave_y(staff, act.age, i, long, x0 + way * i) + 1,
			hot,
			Color.WHITE
		)
	if span.y < 1.0:
		return
	for k: int in RIDING:
		var angle: float = act.age * CIRCLE_SPEED + k * TAU / RIDING
		if act.age >= staff.reprise:
			angle -= (act.age - staff.reprise) * CIRCLE_SPEED * 2.5
		var x: int = roundi(staff.head.x + cos(angle) * CIRCLE.x)
		var y: int = roundi(staff.head.y - 2.0 + sin(angle) * CIRCLE.y)
		BardNotes.glyph(drawer, x, y, hot if sin(angle) > 0.0 else tone().colour, hot)


## The middle line's row at step [param i] of [param long] along the staff (column [param x]).
func _wave_y(staff: Staff, age: float, i: int, long: int, x: int) -> int:
	var share: float = float(i) / long
	var bend: float = sin(x * WAVE_LENGTH - age * WAVE_SPEED) * WAVE_HIGH * sin(PI * share)
	return roundi(lerpf(staff.from.y, staff.to.y, share) + bend)


## One run of the staff's three lines from column [param a] to [param b], the middle on row
## [param y].
func _three(a: int, b: int, y: int) -> void:
	var low: int = mini(a, b)
	var wide: int = absi(b - a) + 1
	drawer.px_rect(Rect2i(low, y - LINES_APART, wide, 1), tone().dim)
	drawer.px_rect(Rect2i(low, y + LINES_APART, wide, 1), tone().dim)
	drawer.px_rect(Rect2i(low, y, wide, 1), tone().colour)


## A note pops off a fighter standing at [param feet].
func _pop(feet: Vector2) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	var at := Vector2(feet.x + rng.randf_range(-4.0, 4.0), feet.y - 18.0)
	var way := Vector2(rng.randf_range(-7.0, 7.0), -rng.randf_range(16.0, 24.0))
	drawer.notes().throw(at, way, BardLook.NOTE_LIFE, rng.randf() * 6.0, tone())
