class_name RangerPounce
extends RangerLook
## Pounce ("pounce"). At the use a short rising note of two rings leaves the Ranger (the whistle),
## and the beast leaves its heel as a streak along the floor to the target, arcing up at the end;
## a claw mark of three short parallel cuts crosses the target, and another the other way at the
## second bite; then a dimmer streak bounds home to the heel in two hops. The beast drawn at the
## Ranger's heel is the Ranger's picture's and does not move.
##
## Third Claw lands as a third claw mark. Second Beast ("second") sends a second streak from the
## heel to the other enemy its first landing reached, and claws it at each landing; when it
## reached the pounce's own target (no other enemy) it is not drawn. Howl ("howl") opens a ring
## from the Ranger's heel and a short rising ring over each living ally.
##
## A pounce's [member ClassDrawer.Act.from] is the heel and its [member ClassDrawer.Act.reach]
## the height of its whistle over the feet; its way home is its last [constant HOME_LIFE].


## The claw marks of one beast.
class Claws:
	extends RefCounted
	## Each mark's middle (x, y), the way its cuts lean, and the act's age at its making.
	var marks := PackedVector4Array()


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
const LEAP_TRAIL: float = 0.25
const LEAP_ARC: float = 0.6
## Pixels above the floor the beast runs.
const RUN_HEIGHT: float = 3.0
## A claw mark: seconds, its cuts' spacing, half length and lean in pixels; the sparks it throws.
const CLAW_LIFE: float = 0.35
const CLAW_APART: float = 4.0
const CLAW_HALF: float = 6.0
const CLAW_LEAN: float = 3.0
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
	drawer.burst(at, CLAW_SPARKS, act.facing)


## Second Beast lands, on fighter [param prey]: a streak to it the first time, a claw each time.
func _second(event: SimEvent, prey: int) -> void:
	var pounce: ClassDrawer.Act = drawer.find(&"pounce", event.source_id)
	if pounce == null or prey == pounce.target or drawer.world().character(prey) == null:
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
			var top := Vector2(x + d * CLAW_LEAN, mark.y - CLAW_HALF)
			drawer.px_line(top, Vector2(x - d * CLAW_LEAN, mark.y + CLAW_HALF), colour)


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
		drawer.px_ring(over - lift, Vector2(2.0 + opened, (2.0 + opened) * 0.8), note)


## A streak of the beast running from [param tail] to [param head] (shares of its way): out from
## the heel along the floor and up onto its prey, or with [param home] back in two hops.
func _draw_run(act: ClassDrawer.Act, head: float, tail: float, home: bool) -> void:
	if head <= tail:
		return
	var colour: Color = tone().dim if home else tone().colour
	var previous: Vector2 = _run_at(act, tail, home)
	for i: int in range(1, STREAK_STEPS + 1):
		var point: Vector2 = _run_at(act, lerpf(tail, head, float(i) / STREAK_STEPS), home)
		drawer.px_line(previous, point, colour)
		previous = point
	if not home:
		drawer.px(previous, tone().hot)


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
	var up: float = clampf((share - LEAP_ARC) / (1.0 - LEAP_ARC), 0.0, 1.0)
	return Vector2(lerpf(act.from.x, aim.x, share), lerpf(ground, minf(aim.y, ground), up * up))
