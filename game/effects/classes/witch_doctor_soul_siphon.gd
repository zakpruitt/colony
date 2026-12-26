class_name WitchDoctorSoulSiphon
extends WitchDoctorLook
## Soul Siphon ("coil"). At the use a double coil of smoke grows from the target back to the head
## of the staff over [constant GROW], one strand in the class colour (hot near the staff) and one
## dim, waving in counter-phase; three hot beads of soul travel along it toward the staff, wisps
## rise off the target and fly to the staff, and a hot disc at the staff's head grows while it
## runs. It stands for as long as the ability, as its user holds it, has landings to come (on the
## target or on its allies: Shared Soul's mending keeps it too). At each landing
## that strikes the target a small dot of light shows on it; each ally it mends takes a rising
## mote. After the last landing held the coil pulls in toward the staff over [constant PULL] and a
## halo stands at the staff's head. The target's body is not changed.
##
## Deep Draw keeps the coil until its three landings more. Shared Soul and Soul Feast raise a mote
## over each ally they reach. Drain Strength draws the victim inward. Hollow winds down.
##
## The coil ends with the fight, unless its last landing was handed on (the one that ended it),
## whose pull and halo play out; a dot on the target and the motes play out.


## What one Soul Siphon shows as it goes.
class Coil:
	extends Pulse.Host
	## The head of the staff, and the coil's end at the target (followed while it stands).
	var staff: Vector2 = Vector2.ZERO
	var from: Vector2 = Vector2.ZERO
	## The tick of the last landing held on the target.
	var last_tick: int = -1
	## The act's age the coil began to pull in at, and the fight ended at; INF before.
	var pulled: float = INF
	var cut: float = INF
	## The dots of light on the target: each one's place and start, the first [member dots].
	var dot_at := PackedVector2Array()
	var dot_since := PackedFloat32Array()
	var dots: int = 0
	## The act's age the last landing was handed on at; game seconds of wisps owed.
	var handed: float = -INF
	var shed: float = 0.0


const ID: StringName = &"soul_siphon"
## Seconds the coil takes to grow, and to pull in.
const GROW: float = 0.18
const PULL: float = 0.1
## The coil's end over the foot of the target's figure (a floating one's in the air), its waves
## (per share of its length, and a second), how far each strand waves, and the share of it near the
## staff drawn hot.
const FROM_UP: float = 8.0
const WAVES: float = 10.0
const WAVE_SPEED: float = 9.0
const WAVE_HIGH: float = 3.2
const HOT_SHARE: float = 0.8
## The beads: how many, and how fast they travel (shares of the coil a second).
const BEADS: int = 3
const BEAD_SPEED: float = 0.9
## The disc at the staff's head: its radius at first, what it grows by, and the seconds it grows
## over.
const DISC_FROM: float = 1.0
const DISC_GROWS: float = 1.5
const DISC_SECONDS: float = 1.1
## Wisps off the target: a second, their seconds to the staff, and how far they start about it.
const WISP_RATE: float = 14.0
const WISP_LIFE: float = 0.6
const WISP_SPREAD: float = 6.0
## A dot of light on the target: its seconds, and the share of them its middle is white.
const DOT_LIFE: float = 0.25
const DOT_WHITE: float = 0.4
## Seconds before the fight's end a landing handed on still counts as the one that ended it.
const RECENT: float = 0.15


func used(event: SimEvent, ability: AbilityDef) -> void:
	if not drawer.standing(event.target_id):
		return
	var coil := Coil.new()
	var source: CharacterSprite = drawer.world().character(event.source_id)
	var target: CharacterSprite = drawer.world().character(event.target_id)
	var facing: float = 1.0 if target.position.x >= source.position.x else -1.0
	coil.staff = WitchDoctorDrawer.staff_head(source.position, facing)
	var foot := Vector2(target.position.x, drawer.floor_row() - FROM_UP)
	coil.from = _lifted(foot, event.target_id)
	coil.last_tick = event.tick
	for effect: AbilityEffect in ability.effects:
		if effect.comes_later():
			coil.last_tick = maxi(coil.last_tick, DrawerEffects.last_landing(effect, event.tick))
	coil.dot_at.resize(MOST)
	coil.dot_since.resize(MOST)
	var act: ClassDrawer.Act = drawer.begin(&"coil", event, INF)
	act.end_tick = coil.last_tick + WitchDoctorLook.PAST_LAST
	drawer.keep(act, coil)


func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.WEAKENED:
		Pulse.add(drawer, event, &"coil", &"drain_strength", _curse)
	elif event.status == AbilityEffect.Status.SLOWED:
		Pulse.add(drawer, event, &"coil", &"hollow", _curse)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if augment == &"soul_feast" or augment == &"shared_soul":
		Pulse.add(drawer, event, &"coil", augment, _gift)
	var act: ClassDrawer.Act = drawer.find(&"coil", event.source_id)
	var coil: Coil = drawer.shape_of(act) as Coil if act != null else null
	var draws: bool = effect.does == AbilityEffect.Does.DAMAGE
	for i: int in drawer.reached_count():
		var id: int = drawer.reached(i)
		if id < Expedition.FIRST_MONSTER_ID:
			mote_over(id, event.tick)
		elif draws and coil != null and id == act.target and coil.dots < MOST:
			coil.dot_at[coil.dots] = drawer.reached_at(i, true)
			coil.dot_since[coil.dots] = act.age
			coil.dots += 1
	if coil == null:
		return
	coil.handed = act.age
	if event.tick >= coil.last_tick and coil.pulled == INF:
		_pull(act, coil)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var coil: Coil = drawer.shape_of(act) as Coil
	if coil == null:
		return
	if drawer.standing(act.target):
		coil.from.x = drawer.world().character(act.target).position.x
	if act.age >= coil.pulled or act.age >= coil.cut:
		return
	coil.shed += delta
	var rng: RandomNumberGenerator = drawer.rng()
	while coil.shed >= 1.0 / WISP_RATE:
		coil.shed -= 1.0 / WISP_RATE
		var at := coil.from + Vector2(rng.randf_range(-WISP_SPREAD, WISP_SPREAD), rng.randf() * 4.0)
		var way: Vector2 = (coil.staff - at) / WISP_LIFE + Vector2(0.0, -rng.randf() * 12.0)
		var colour: Color = tone().hot if rng.randf() < 0.3 else tone().colour
		drawer.spark(at, way, colour, WISP_LIFE)


## The coil ends, unless its last landing was handed on as the fight ended: then it pulls in and
## the halo stands. The dots play out.
func ending(act: ClassDrawer.Act) -> void:
	var coil: Coil = drawer.shape_of(act) as Coil
	if coil == null:
		return
	if coil.pulled == INF and act.age - coil.handed < RECENT:
		_pull(act, coil)
	if coil.pulled == INF:
		coil.cut = act.age
	var done: float = coil.pulled + PULL + DrawerEffects.HALO_LIFE if coil.pulled < INF else -INF
	for i: int in coil.dots:
		done = maxf(done, coil.dot_since[i] + DOT_LIFE)
	DrawerMath.play_out(act, done)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"staff_light":
		_staff_light(act)
		return
	var coil: Coil = drawer.shape_of(act) as Coil
	if coil == null:
		return
	var span: Vector2 = reach(coil, act.age)
	if act.age < coil.cut and span.x < span.y:
		_strand(act, coil, span, 1)
		_strand(act, coil, span, 0)
		for i: int in BEADS:
			var s: float = fposmod(act.age * BEAD_SPEED + float(i) / BEADS, 1.0)
			if s < span.x or s > span.y:
				continue
			var at: Vector2 = bead_at(coil, i, act.age)
			drawer.px_rect(Rect2i(roundi(at.x) - 1, roundi(at.y) - 1, 2, 2), tone().hot)
		var grown: float = WitchDoctorLook.share_of(act.age, 0.0, DISC_SECONDS)
		disc(coil.staff, DISC_FROM + DISC_GROWS * grown, tone().hot)
		if coil.dots >= 4:
			ring(coil.staff, Vector2(8, 5), tone().colour, 3, act.age * 3.0)
	halo(coil.staff, act.age - coil.pulled - PULL)
	for i: int in coil.dots:
		var since: float = act.age - coil.dot_since[i]
		if since < 0.0 or since >= DOT_LIFE:
			continue
		var at := Vector2i(coil.dot_at[i].round())
		var taken: float = since / DOT_LIFE
		var pulse: Vector2 = coil.from.lerp(coil.staff, taken * taken)
		var radius: float = (7.0 if i >= 3 else 4.0) * (1.0 - taken)
		ring(pulse, Vector2(radius, radius + 2.0), tone().colour)
		drawer.px_rect(Rect2i(at.x - 1, at.y - 1, 2, 2), tone().hot)
		if since < DOT_LIFE * DOT_WHITE:
			drawer.px_rect(Rect2i(at.x - 1, at.y - 1, 1, 1), Color.WHITE)


## Where bead [param i] is at [param age]: travelling along the coil toward the staff, coming
## round again from the target.
func bead_at(coil: Coil, i: int, age: float) -> Vector2:
	return coil.from.lerp(coil.staff, fposmod(age * BEAD_SPEED + float(i) / BEADS, 1.0))


## How much of the coil shows at [param age], as shares of its length from the target (0) to
## the staff (1): Vector2(from, to). It grows toward the staff, and pulls in toward it.
func reach(coil: Coil, age: float) -> Vector2:
	var front: float = WitchDoctorLook.share_of(age, 0.0, GROW)
	var back: float = 0.0
	if age >= coil.pulled:
		back = WitchDoctorLook.share_of(age, coil.pulled, coil.pulled + PULL)
	return Vector2(back, front)


func _pull(act: ClassDrawer.Act, coil: Coil) -> void:
	coil.pulled = act.age
	act.end_tick = -1
	act.life = act.age + PULL + DrawerEffects.HALO_LIFE


## One strand of the coil ([param strand] 0 the bright one, 1 the dim), from [param span]'s
## first share to its last, a run for each stretch of columns on one row and in one colour.
func _strand(act: ClassDrawer.Act, coil: Coil, span: Vector2, strand: int) -> void:
	var x0: int = roundi(coil.from.x)
	var x1: int = roundi(coil.staff.x)
	var long: int = absi(x1 - x0)
	if long < 2:
		return
	var way: int = signi(x1 - x0)
	var first: int = ceili(span.x * long)
	var last: int = floori(span.y * long)
	var run_from: int = first
	var run_y: int = _wave_y(coil, act.age, first, long, strand)
	var run_colour: Color = _colour(first, long, strand)
	for i: int in range(first + 1, last + 2):
		var y: int = run_y
		var colour: Color = run_colour
		if i <= last:
			y = _wave_y(coil, act.age, i, long, strand)
			colour = _colour(i, long, strand)
			if y == run_y and colour == run_colour:
				continue
		var low: int = mini(x0 + way * run_from, x0 + way * (i - 1))
		drawer.px_rect(Rect2i(low, run_y, absi(i - 1 - run_from) + 1, 1), run_colour)
		run_from = i
		run_y = y
		run_colour = colour


## The row of strand [param strand] at step [param i] of [param long] along the coil.
func _wave_y(coil: Coil, age: float, i: int, long: int, strand: int) -> int:
	var s: float = float(i) / long
	var phase: float = s * WAVES - age * WAVE_SPEED + strand * PI
	return roundi(lerpf(coil.from.y, coil.staff.y, s) + sin(phase) * WAVE_HIGH * sin(PI * s))


func _colour(i: int, long: int, strand: int) -> Color:
	if strand == 1:
		return tone().dim
	return tone().hot if float(i) / long > HOT_SHARE else tone().colour


func _gift(part: StringName, id: int, t: float) -> void:
	var mid: Vector2 = drawer.middle_of(id)
	if part == &"shared_soul":
		var p := mid + Vector2.UP * (t - 0.5) * 10.0
		ring(p, Vector2(11.0, 4.0) * sin(PI * t), tone().colour)
		drawer.px(p, tone().hot)
	else:
		for s: int in [-1, 1]:
			var p := mid + Vector2(s * (8 + 2 * sin(TAU * t)), 9 - 18 * t)
			line(p - Vector2.UP * 2, p + Vector2.UP * 2, tone().colour)
			line(p - Vector2.RIGHT * 2, p + Vector2.RIGHT * 2, tone().colour)
			drawer.px(p, tone().hot)
