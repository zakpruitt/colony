class_name RangerPounce
extends RangerLook
## Pounce ("pounce"). At the use a short rising note of two rings leaves the Ranger (the whistle),
## and the beast leaves its heel as a streak along the floor to the target, arcing up at the end; a
## claw mark of three parallel cuts, torn wide with a black edge as they open, crosses the target,
## and another the other way at the second bite; then a dimmer streak bounds home to the heel in
## two hops. The beast drawn at the Ranger's heel is the Ranger's picture's and does not move.
##
## Third Claw lands as a third claw mark. Second Beast ("second") sends a second streak from the
## heel to the other enemy its first landing reached, and claws it at each landing; when it
## reached the same target it flanks the first beast. Howl ("howl") opens a ring
## from the Ranger's heel and a short rising ring over each living ally.
##
## A pounce's [member ClassDrawer.Act.from] is the heel and its [member ClassDrawer.Act.reach]
## the height of its whistle over the feet; its way home is its last [constant HOME_LIFE].


## The claw marks of one beast.
class Claws:
	extends RefCounted
	## Each mark's middle (x, y), the way its cuts lean, and the act's age at its making.
	var marks := PackedVector4Array()
	var rend: bool = false
	var maul: bool = false
	var flank: float = -INF


## The rings of a howl over the allies it reached.
class Notes:
	extends RefCounted
	## Over each ally's head.
	var over := PackedVector2Array()


const ID: StringName = &"pounce"
## The whistle: its seconds, those between its two rings, and how far each rises.
const WHISTLE_LIFE: float = 0.45
const WHISTLE_APART: float = 0.12
const WHISTLE_RISE: float = 14.0
## The beast's leap: its seconds, the share of its way its streak trails, and the share where it
## starts to arc up.
const LEAP_LIFE: float = 0.3
const LEAP_TRAIL: float = 0.5
const LEAP_ARC: float = 0.6
## Pixels above the floor the beast runs.
const RUN_HEIGHT: float = 3.0
## A claw mark: seconds; its cuts' spacing, the middle one's half length and lean in pixels (the
## outer two are shorter); the seconds each cut is wide at its waist with a black edge behind it;
## the sparks it throws.
const CLAW_LIFE: float = 0.35
const CLAW_APART: float = 8.0
const CLAW_HALF: float = 11.0
const CLAW_LEAN: float = 5.0
const CLAW_WIDE: float = 0.2
const CLAW_SPARKS: int = 6
## The way home: its seconds, after the last bite by [constant HOME_AFTER], its hops' height and
## the share of its way its streak trails.
const HOME_LIFE: float = 0.4
const HOME_AFTER: float = 0.1
const HOME_HOP: float = 7.0
const HOME_TRAIL: float = 0.3
## Howl: the ring's seconds and widest reach, and a note's rise.
const HOWL_LIFE: float = 0.5
const HOWL_REACH: float = 26.0
const NOTE_RISE: float = 10.0
## The points a streak is drawn through.
const STREAK_STEPS: int = 4


func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.standing(event.source_id):
		var ready := drawer.begin(&"crouch", event, ability.windup)
		ready.from = drawer.heel(ready)


func status(event: SimEvent) -> void:
	var act := drawer.find(&"pounce", event.source_id)
	if act == null or act.target != event.target_id:
		return
	var claws := drawer.shape_of(act) as Claws
	match event.status:
		AbilityEffect.Status.BLEEDING:
			claws.rend = true
		AbilityEffect.Status.WEAKENED:
			claws.maul = true


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var last: float = 0.0
	for effect: AbilityEffect in ability.effects:
		if effect.lands == AbilityEffect.Lands.TARGET and effect.does == AbilityEffect.Does.DAMAGE:
			last = maxf(last, effect.delay)
	var pounce: ClassDrawer.Act = drawer.begin(&"pounce", event, last + HOME_AFTER + HOME_LIFE)
	pounce.reach = roundf(drawer.height_of(event.source_id) * 0.9)
	pounce.from = drawer.heel(pounce)
	var claws := Claws.new()
	drawer.keep(pounce, claws)
	_claw(pounce, claws, event.target_id, 1.0)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		ID, &"third_claw":
			var pounce: ClassDrawer.Act = drawer.find(&"pounce", event.source_id)
			var claws: Claws = drawer.shape_of(pounce) as Claws if pounce != null else null
			if claws != null and drawer.world().character(pounce.target) != null:
				_claw(pounce, claws, pounce.target, -1.0 if augment == ID else 1.0)
				pounce.life = maxf(pounce.life, pounce.age + CLAW_LIFE)
		&"second_beast":
			_second(event, drawer.reached(0))
		&"howl":
			_howl(event)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"crouch":
			var tension := act.age / act.life
			_beast(act.from + Vector2(-act.facing * tension * 3.0, -4.0), act.facing, tension)
		&"pounce":
			_draw_whistle(act)
			_draw_leap(act)
			_draw_claws(act)
			var t: float = act.age - (act.life - HOME_LIFE)
			if t >= 0.0:
				var head: float = clampf(t / (HOME_LIFE * 0.85), 0.0, 1.0)
				_draw_run(act, head, maxf(head - HOME_TRAIL, 0.0), true)
		&"second":
			_draw_leap(act)
			_draw_claws(act)
		&"howl":
			_draw_howl(act)


## A claw mark on fighter [param target], its cuts leaning [param lean], kept in [param claws].
func _claw(act: ClassDrawer.Act, claws: Claws, target: int, lean: float) -> void:
	var at: Vector2 = drawer.middle_of(target)
	claws.marks.append(Vector4(at.x, at.y, lean, act.age))
	drawer.burst(at, CLAW_SPARKS, act.facing, tone())


## Second Beast lands, on fighter [param prey]: a streak to it the first time, a claw each time.
func _second(event: SimEvent, prey: int) -> void:
	var pounce: ClassDrawer.Act = drawer.find(&"pounce", event.source_id)
	if pounce == null or drawer.world().character(prey) == null:
		return
	if prey == pounce.target:
		var original := drawer.shape_of(pounce) as Claws
		original.flank = pounce.age
		pounce.life = maxf(pounce.life, pounce.age + CLAW_LIFE)
		return
	var second: ClassDrawer.Act = drawer.find(&"second", event.source_id)
	if second == null or second.target != prey or second.age > pounce.age:
		second = drawer.begin(&"second", event, LEAP_LIFE + CLAW_LIFE)
		second.target = prey
		second.at = drawer.world().character(prey).position
		second.facing = signf(second.at.x - second.from.x) if second.at.x != second.from.x else 1.0
		second.from = drawer.heel(second)
		drawer.keep(second, Claws.new())
	var claws: Claws = drawer.shape_of(second) as Claws
	if claws != null:
		_claw(second, claws, prey, 1.0 if claws.marks.is_empty() else -1.0)
		second.life = maxf(second.life, second.age + CLAW_LIFE)


## The howl: a ring opening from the user's heel and a note rising over each living ally.
func _howl(event: SimEvent) -> void:
	var howl: ClassDrawer.Act = drawer.begin(&"howl", event, HOWL_LIFE)
	howl.facing = drawer.toward_foes(event.source_id)
	howl.at = drawer.heel(howl) - Vector2(0.0, 2.0)
	var notes := Notes.new()
	for hero: Hero in drawer.world().simulation.party.heroes:
		var sprite: CharacterSprite = drawer.world().character(hero.id)
		if sprite != null and not sprite.is_dead():
			notes.over.append(note_over(hero.id))
	drawer.keep(howl, notes)


## Where the howl's note over ally [param id] starts: just over its head, hat and all.
func note_over(id: int) -> Vector2:
	return drawer.head_of(id) - Vector2(0.0, 2.0)


## The whistle: two small rings rising over the Ranger one after the other.
func _draw_whistle(act: ClassDrawer.Act) -> void:
	var head: Vector2 = act.from + Vector2(RangerDrawer.HEEL * act.facing, -act.reach)
	for k: int in 2:
		var t: float = act.age - k * WHISTLE_APART
		if t < 0.0 or t > WHISTLE_LIFE - WHISTLE_APART:
			continue
		var reach: float = 1.5 + t * 8.0
		var centre: Vector2 = head + Vector2(act.facing * 2.0, -2.0 - t * WHISTLE_RISE)
		drawer.px_ring(centre, Vector2(reach, reach), tone().hot if t < 0.1 else tone().colour)


## The beast's streak from the heel to its prey, arcing up at the end.
func _draw_leap(act: ClassDrawer.Act) -> void:
	if act.age >= LEAP_LIFE:
		return
	var head: float = clampf(act.age / (LEAP_LIFE * 0.85), 0.0, 1.0)
	_draw_run(act, head, maxf(head - LEAP_TRAIL, 0.0), false)


## The claw marks: three short parallel cuts each, white as they are made, then hot, then the
## class colour, blinking out.
func _draw_claws(act: ClassDrawer.Act) -> void:
	var claws: Claws = drawer.shape_of(act) as Claws
	if claws == null:
		return
	var flank := (act.age - claws.flank) / CLAW_LIFE
	if flank < 1.0:
		var aim := Vector2(claws.marks[0].x, claws.marks[0].y)
		_beast(
			aim + Vector2((1.0 - flank) * 13.0 * act.facing, -6.0 * sin(flank * PI)),
			-act.facing,
			flank
		)
		for i: int in 3:
			var tip := aim + Vector2(8.0 * act.facing, (i - 1) * 3.0)
			drawer.px_line(tip, tip - Vector2((1.0 - flank) * 12.0 * act.facing, 1.0), tone().hot)
	if act.age < 0.64 and not claws.marks.is_empty():
		_draw_wound(act, claws)
	for i: int in claws.marks.size():
		var mark: Vector4 = claws.marks[i]
		var age: float = act.age - mark.w
		if age >= CLAW_LIFE or (age > CLAW_LIFE - 0.08 and DrawerMath.blinked(age)):
			continue
		var colour: Color = Color.WHITE if age < 0.07 else tone().hot
		if age > 0.18:
			colour = tone().colour
		var d: float = mark.z
		for j: int in 3:
			var x: float = mark.x + d * (j - 1) * CLAW_APART
			var long: float = CLAW_HALF if j == 1 else CLAW_HALF * 0.7
			var top := Vector2(x + d * CLAW_LEAN * long / CLAW_HALF, mark.y - long)
			var end := Vector2(x - d * CLAW_LEAN * long / CLAW_HALF, mark.y + long)
			var travel := DrawerMath.ease_out(clampf(age * 10.0 - j * 0.12, 0, 1))
			var tip := top.lerp(end, travel)
			var from: Vector2 = top.lerp(tip, pow(age / CLAW_LIFE, 2.0))
			if age < CLAW_WIDE:
				var edge := Vector2(2.0, 0.0)
				drawer.px_line(from.lerp(tip, 0.1) + edge, tip + edge, drawer.dark)
				for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
					drawer.px_line(
						from.lerp(tip, 0.25) + side, from.lerp(tip, 0.75) + side, tone().colour
					)
			drawer.px_line(from, tip, colour)
			if i == 2:
				drawer.px_line(top + Vector2.LEFT, tip + Vector2.LEFT, tone().colour)


## A ring opening from the heel, and a small ring rising over each ally reached.
func _draw_howl(act: ClassDrawer.Act) -> void:
	var opened: float = clampf(act.age / act.life, 0.0, 1.0)
	var reach: float = lerpf(3.0, HOWL_REACH, opened)
	var colour: Color = tone().hot if opened < 0.3 else tone().colour
	if opened > 0.7:
		colour = tone().dim
	drawer.px_ring(act.at, Vector2(reach, reach * 0.45), colour)
	var notes: Notes = drawer.shape_of(act) as Notes
	if notes == null:
		return
	var note: Color = tone().hot if opened < 0.4 else tone().colour
	for over: Vector2 in notes.over:
		var lift := Vector2(0.0, opened * NOTE_RISE)
		for side: float in [-1.0, 1.0]:
			drawer.px_line(over - lift + Vector2(side * 3.0, 0), over - lift + Vector2(0, -4), note)
		drawer.px_ring(over - lift, Vector2(2.0 + opened, (2.0 + opened) * 0.8), note)


## A streak of the beast running from [param tail] to [param head] (shares of its way): out from
## the heel along the floor and up onto its prey, or with [param home] back in two hops.
func _draw_run(act: ClassDrawer.Act, head: float, tail: float, home: bool) -> void:
	if head <= tail:
		return
	var previous: Vector2 = _run_at(act, tail, home)
	for i: int in range(1, STREAK_STEPS + 1):
		var point: Vector2 = _run_at(act, lerpf(tail, head, float(i) / STREAK_STEPS), home)
		var colour: Color = tone().dim if home or i * 2 <= STREAK_STEPS else tone().colour
		drawer.px_line(previous, point, colour)
		if not home and i * 2 > STREAK_STEPS:
			drawer.px_line(previous + Vector2.UP, point + Vector2.UP, tone().hot)
		previous = point
	_beast(previous, -act.facing if home else act.facing, sin(head * TAU * 1.5))


## Where the beast is [param share] of its way along: out to its prey, or with [param home] back
## from it.
func _run_at(act: ClassDrawer.Act, share: float, home: bool) -> Vector2:
	var ground: float = drawer.floor_row() - RUN_HEIGHT
	if home:
		var x: float = lerpf(act.at.x, act.from.x, share)
		return Vector2(x, ground - HOME_HOP * absf(sin(share * TAU)))
	var aim: Vector2 = drawer.middle_of(act.target)
	if drawer.world().character(act.target) == null:
		aim = Vector2(act.at.x, ground)
	if act.look == &"second":
		ground -= sin(share * PI) * 13.0
	var up: float = clampf((share - LEAP_ARC) / (1.0 - LEAP_ARC), 0.0, 1.0)
	return Vector2(lerpf(act.from.x, aim.x, share), lerpf(ground, minf(aim.y, ground), up * up))


func _beast(nose: Vector2, f: float, stride: float) -> void:
	var rump := nose + Vector2(-8.0 * f, -1.0)
	var ear := nose + Vector2(-3.0 * f, -4.0)
	drawer.px_line(rump + Vector2(-4.0 * f, -2.0 + stride), rump, tone().colour)
	drawer.px_line(rump, ear + Vector2.DOWN * 2.0, tone().colour)
	drawer.px_line(rump + Vector2.DOWN, nose, tone().dim)
	drawer.px_line(ear, nose, tone().colour)
	drawer.px_line(ear, ear + Vector2.DOWN * 3.0, tone().colour)
	drawer.px(nose + Vector2(-f, -1), tone().hot)
	drawer.px_line(rump + Vector2.DOWN, rump + Vector2(-f * 2.0 * stride, 3.0), tone().dim)
	drawer.px_line(nose + Vector2(-3.0 * f, 0), nose + Vector2(f * stride, 2), tone().colour)


func _draw_wound(act: ClassDrawer.Act, claws: Claws) -> void:
	var at := Vector2(claws.marks[0].x, claws.marks[0].y)
	if claws.rend:
		for i: int in 3:
			var fall := fmod(act.age * 2.0 + i * 0.25, 1.0)
			var drip := at + Vector2((i - 1) * 4, minf(3 + fall * fall * 9, act.at.y - at.y - 1))
			drawer.px_line(drip + Vector2.UP * 3, drip, tone().colour)
			drawer.px(drip, tone().hot)
	if claws.maul:
		var bite := 10.0 - 7.0 * sin(minf(act.age * 7.0, PI * 0.5))
		for side: float in [-1.0, 1.0]:
			var jaw := at + Vector2(0, side * bite)
			for edge: float in [-1.0, 1.0]:
				var fang := jaw + Vector2(edge * 8, side * 3)
				drawer.px_line(jaw, fang, tone().dim)
				drawer.px_line(fang, fang + Vector2(-edge * 2, -side * 5), tone().colour)
