class_name ShellbackDuckIn
extends ShellbackLook
## Duck In. While it winds up its figure goes into its shell ("in"), which from the use on stands
## there closed, as big as a hero ("shell"). It rocks at every blow, two eyes come up over its rim
## between blows and look, and it rolls where the fight walks its hero. With the shock it is out
## again, and a ring and a wave along the floor go out from it ("shock").
##
## Room for One More: a small shell closes over the ally too ("lent"). Hard Edge: it spins round once
## at each cut, its rim white ("cut"). Sleep It Off: a z rises out of it at each heal ("z"). Spring
## Back: the wave is twice as tall and carries drops. Twice Shy: with the shock only its eyes come
## out, look one way and the other, and it stays in for the second shield.


## What one use has going on. Times are game seconds after it.
class Hiding:
	extends RefCounted
	var shell := ShellbackShell.new()
	## The ticks of the use, of the shock and of its coming out.
	var used: int = 0
	var shock: int = 0
	var out: int = 0
	## When it cuts.
	var cuts := PackedFloat32Array()
	## The last blow on it, which way it rocks from it, and the last heal it slept through.
	var struck: float = -INF
	var rocks: float = 1.0
	var slept: float = -INF
	## When the shock came, and when it came out.
	var shocked: float = INF
	var came_out: float = INF

	## When tick [param due] comes.
	func when(due: int) -> float:
		return float(due - used) / Simulation.TICKS_PER_SECOND


## The small shell an ally has.
class Lent:
	extends RefCounted
	var shell := ShellbackShell.new()
	## The age it broke at.
	var broke: float = INF


## Those the shock reached.
class Shock:
	extends RefCounted
	var those: Reached
	## Its wave is twice as tall.
	var tall: bool = false


const ID: StringName = &"duck_in"
const HARD_EDGE: StringName = &"hard_edge"
const SPRING_BACK: StringName = &"spring_back"
const TWICE_SHY: StringName = &"twice_shy"
## Seconds the shell takes to swell round it and to shrink again before it comes out.
const SWELLS: float = 0.2
const SHRINKS: float = 0.08
## The drops it sheds as it closes.
const DROPS: int = 6
## Seconds it rocks after a blow, how far at first, in radians, and how fast.
const ROCKS: float = 0.5
const ROCKED: float = 0.5
const ROCKING: float = 17.0
## The arc over it at a blow: its seconds, its width and how far it reaches each way from the top.
const ARC: float = 0.35
const ARC_WIDE: float = 1.0
const ARC_REACH: float = 80.0
## Its eyes come up so long after a blow, in so many seconds, and are in again so long before what
## is to come, which they take as long for; how often they look back, and for how long.
const EYES_AFTER: float = 0.12
const EYES_TAKE: float = 0.2
const EYES_BEFORE: float = 0.1
const LOOKS_EVERY: float = 1.1
const LOOKS_BACK: float = 0.3
## Seconds a spin takes, the cut in the middle of it; and the edge that goes out from it: its
## seconds, and its height as a share of its width.
const SPIN: float = 0.36
const EDGE: float = 0.22
const FLAT: float = 0.2
## The shock: the seconds of the ring and of the wave, how wide both get, the ring's middle over the
## floor, and how high the wave is.
const RING: float = 0.4
const WAVE: float = 0.5
const WIDE: float = 2.0 * World.TILE
const RING_OVER: float = 12.0
const TALL: float = 3.0
const TWICE_AS_TALL: float = 6.0
## Twice Shy: seconds it looks round for, how much further out its eyes are and further over they
## lean, and how high it hops, for how long.
const LOOKS_ROUND: float = 0.7
const FAR_OUT: float = 1.2
const LOOKS_FAR: float = 3.0
const HOPS: float = 5.0
const HOP: float = 0.3
## The ally's shell: its seconds from round all of it to its place on its back, how big it is at
## first and there, where that is from the feet, the way it faces, how long it takes to break, and
## the least that is drawn of it.
const CLOSES: float = 0.3
const ROUND_IT: float = 14.0
const ON_BACK: float = ShellbackShell.ON_ARM
const BACK := Vector2(-4.0, -13.0)
const BREAKS: float = 0.2
const LEAST: float = 3.0
## A z: its seconds, from where on the shell it rises, how high and how far back it drifts, and its
## sizes in pixels as it goes; and the seconds the eyes stay in after a heal.
const SLEEPS: float = 0.95
const Z_FROM := Vector2(-6.0, -4.0)
const RISES: float = 18.0
const DRIFTS: float = -9.0
const SIZES: Array[int] = [4, 5, 6]
const DOZES: float = 0.45
## The drops a tall wave throws up, a second, and until what share of its time.
const SPRAY: float = 70.0
const SPRAYS: float = 0.6


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"in", event, ability.windup + SLACK)
	drawer.keep(act, ShellbackShell.new())
	drawer.take_figure(act)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var going: ClassDrawer.Act = drawer.find(&"in", event.source_id)
	if going != null:
		going.life = 0.0
	var hiding := Hiding.new()
	hiding.used = event.tick
	var shock: AbilityEffect = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	hiding.shock = DrawerEffects.last_landing(shock, event.tick)
	hiding.out = hiding.shock
	var again: AbilityEffect = DrawerEffects.added_by(ability, TWICE_SHY)
	if again != null:
		hiding.out = event.tick + Combatant.seconds_to_ticks(again.delay + again.seconds)
	var cut: AbilityEffect = DrawerEffects.added_by(ability, HARD_EDGE)
	for i: int in cut.repeats if cut != null else 0:
		hiding.cuts.append(cut.delay + i * cut.every)
	var life: float = hiding.when(hiding.out) + EYES_OUT + 1.0
	var act: ClassDrawer.Act = drawer.begin(&"shell", event, life)
	hiding.shell.facing = act.facing
	hiding.shell.lie_at(act.from.x + AHEAD * act.facing, act.from.y)
	drawer.keep(act, hiding)
	drawer.take_figure(act)
	for i: int in DROPS:
		var way := Vector2.from_angle(TAU * i / DROPS) * drawer.rng().randf_range(20.0, 50.0)
		drawer.spark(
			hiding.shell.middle, way - Vector2(0.0, 25.0), spark_colours()[i % 4], 0.5, 200.0, 0.4
		)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		ID:
			var shock := Shock.new()
			shock.those = those_reached()
			var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
			shock.tall = DrawerEffects.added_by(held, SPRING_BACK) != null
			drawer.keep(drawer.begin(&"shock", event, WAVE), shock)
		HARD_EDGE:
			drawer.keep(drawer.begin(&"cut", event, STROKE), those_reached())


## An ally is shielded.
func status(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.SHIELDED or event.target_id == event.source_id:
		return
	var lasts: float = float(event.amount) / Simulation.TICKS_PER_SECOND
	drawer.keep(drawer.begin(&"lent", event, lasts + BREAKS), Lent.new())


func status_ended(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.SHIELDED:
		return
	for act: ClassDrawer.Act in drawer.acts():
		if act.look == &"lent" and act.target == event.target_id:
			_break(act)


func heard(event: SimEvent) -> void:
	var sleeps: bool = event.kind == SimEvent.Kind.HEALED
	if sleeps:
		if event.ability_id != ID or event.status != AbilityEffect.Status.MENDING:
			return
		drawer.begin(&"z", event, SLEEPS)
	elif event.kind == SimEvent.Kind.MISSED and not event.flag:
		return  # it was missed altogether: no shield took the blow
	var act: ClassDrawer.Act = drawer.find(&"shell", event.target_id)
	if act == null:
		return
	var hiding := drawer.shape_of(act) as Hiding
	if sleeps:
		hiding.slept = act.age
	else:
		hiding.struck = act.age
		hiding.rocks = -hiding.rocks


func ending(act: ClassDrawer.Act) -> void:
	match act.look:
		&"shell":
			act.end_tick = 0
		&"lent":
			_break(act)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var sprite: CharacterSprite = drawer.figure_of(act)
	match act.look:
		&"in":
			if sprite != null:
				go_in(sprite, wound(act))
		&"shell":
			if sprite == null:
				act.life = 0.0
			else:
				_hide(act, drawer.shape_of(act) as Hiding, sprite)
		&"lent":
			if not drawer.standing(act.target):
				_break(act)
		&"shock":
			if (drawer.shape_of(act) as Shock).tall and act.age < WAVE * SPRAYS:
				_spray(act, delta)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"in":
			_draw_going_in(act, drawer.shape_of(act) as ShellbackShell)
		&"shell":
			_draw_shell(act, drawer.shape_of(act) as Hiding)
		&"shock":
			_draw_shock(act, drawer.shape_of(act) as Shock)
		&"cut":
			_draw_cut(act, drawer.shape_of(act) as Reached)
		&"lent":
			_draw_lent(act, drawer.shape_of(act) as Lent)
		&"z":
			_draw_z(act)


# --- Going in -------------------------------------------------------------------


## The shell comes down from the arm to the floor as the figure goes into it.
func _draw_going_in(act: ClassDrawer.Act, shell: ShellbackShell) -> void:
	var sprite: CharacterSprite = drawer.figure_of(act)
	if sprite == null:
		return
	shell.facing = sprite.seat.facing
	shell.kept = kept_by(act.source)
	shell.lie_at(sprite.position.x + AHEAD * shell.facing, sprite.position.y)
	var share: float = wound(act)
	shell.middle = on_arm(sprite).lerp(shell.middle, share * share)
	shell.paint(drawer, tone(), tone().dim)


# --- The shell ------------------------------------------------------------------


## Has the figure in its shell until it is time to come out, and out from then on.
func _hide(act: ClassDrawer.Act, hiding: Hiding, sprite: CharacterSprite) -> void:
	var now: int = drawer.world().simulation.tick
	if now >= hiding.shock and hiding.shocked == INF:
		hiding.shocked = act.age
	if now < hiding.out:
		sprite.loans.hide_figure()
		(sprite.companion as ShellbackCompanion).draw_in(1.0)
		return
	if hiding.came_out == INF:
		hiding.came_out = act.age
		sprite.play_move(CharacterMoves.HOP, 0.0, 0.0, GamePace.RATE)
	var since: float = act.age - hiding.came_out
	come_out(sprite, since)
	if since >= EYES_OUT:
		act.life = 0.0


func _draw_shell(act: ClassDrawer.Act, hiding: Hiding) -> void:
	var sprite: CharacterSprite = drawer.figure_of(act)
	if sprite == null or hiding.came_out < INF:
		return
	var shell: ShellbackShell = hiding.shell
	var left: float = clampf((hiding.when(hiding.out) - act.age) / SHRINKS, 0.0, 1.0)
	shell.radius = lerpf(
		ShellbackShell.ON_ARM, ShellbackShell.WHOLE, back_out(act.age / SWELLS) * left
	)
	shell.facing = sprite.seat.facing
	shell.kept = kept_by(act.source)
	var feet: Vector2 = feet_of(sprite)
	var hop: float = _hop_of(act, hiding)
	shell.roll_to(feet.x + AHEAD * shell.facing, feet.y - hop)
	var rolled: float = shell.turn
	var since: float = act.age - hiding.struck
	if since < ROCKS:
		shell.turn += hiding.rocks * ROCKED * (1.0 - since / ROCKS) * cos(ROCKING * since)
	var spin: float = _spin_of(act, hiding)
	shell.turn += TAU * spin
	shell.paint_eyes(drawer, tone(), _eyes_of(act, hiding), act.age, _way_of(act, hiding))
	shell.paint(drawer, tone(), Color.WHITE if spin > 0.0 else tone().dim)
	shell.turn = rolled
	if since < ARC:
		_draw_arc(shell, since / ARC)


## The arc over the shell, [param share] of the way through its time.
func _draw_arc(shell: ShellbackShell, share: float) -> void:
	var colour: Color = Color.WHITE if share < 0.6 else tone().colour
	var inner: float = ceilf(shell.radius) + 1.0
	var pieces: float = 2.0 if share < 0.6 else 1.0
	drawer.px_crescent(
		shell.middle,
		inner,
		inner + ARC_WIDE,
		-ARC_REACH,
		ARC_REACH,
		func(along: float, _across: float, _place: Vector2i) -> Color:
			return colour if absf(along - 0.5) < 0.25 * pieces else DrawerCanvas.NONE
	)


## How much of a whole turn it has spun for the cut that is on, 0 for none.
func _spin_of(act: ClassDrawer.Act, hiding: Hiding) -> float:
	for cut: float in hiding.cuts:
		var share: float = (act.age - cut) / SPIN + 0.5
		if share > 0.0 and share < 1.0:
			return share * share * (3.0 - 2.0 * share)
	return 0.0


## How far its eyes are out over the rim: in for a blow, a spin, a heal it sleeps through and the
## shock, and out between them. After the shock they are far out, to look round.
func _eyes_of(act: ClassDrawer.Act, hiding: Hiding) -> float:
	var since: float = act.age - maxf(SWELLS, hiding.struck) - EYES_AFTER
	since = minf(since, act.age - hiding.slept - DOZES)
	var left: float = hiding.when(hiding.shock) - act.age
	if hiding.shocked < INF:
		var looks: float = act.age - hiding.shocked
		if looks < LOOKS_ROUND:
			return FAR_OUT * back_out(looks / EYES_TAKE) * minf((LOOKS_ROUND - looks) / 0.08, 1.0)
		since = minf(since, looks - LOOKS_ROUND - EYES_AFTER)
		left = hiding.when(hiding.out) - act.age
	for cut: float in hiding.cuts:
		if act.age < cut + SPIN * 0.5:
			left = minf(left, cut - SPIN * 0.5 - act.age)
		else:
			since = minf(since, act.age - cut - SPIN * 0.5)
	return back_out(since / EYES_TAKE) * clampf((left - EYES_BEFORE) / EYES_BEFORE, 0.0, 1.0)


## Which way its eyes look: 1 ahead, -1 back, more as it looks round.
func _way_of(act: ClassDrawer.Act, hiding: Hiding) -> float:
	var looks: float = act.age - hiding.shocked
	if looks >= 0.0 and looks < LOOKS_ROUND:
		return clampf((looks - LOOKS_ROUND * 0.5) / 0.05, -1.0, 1.0) * LOOKS_FAR
	return -1.0 if fposmod(act.age, LOOKS_EVERY) > LOOKS_EVERY - LOOKS_BACK else 1.0


## Pixels it is off the floor, as the shock goes out from under it while it stays in.
func _hop_of(act: ClassDrawer.Act, hiding: Hiding) -> float:
	var share: float = (act.age - hiding.shocked) / HOP
	return roundf(HOPS * sin(PI * share)) if share > 0.0 and share < 1.0 else 0.0


## A z that rises out of the shell, or over the head of one that is out of it, growing as it goes.
func _draw_z(act: ClassDrawer.Act) -> void:
	if act.age > SLEEPS * 0.75 and DrawerMath.blinked(act.age):
		return
	var share: float = act.age / SLEEPS
	var size: int = SIZES[mini(int(share * SIZES.size()), SIZES.size() - 1)]
	var over: float = 2.0 * ShellbackShell.WHOLE
	if drawer.find(&"shell", act.source) == null:
		over = drawer.height_of(act.source)
	var way := Vector2(DRIFTS * share, -RISES * DrawerMath.ease_out(share)) + Z_FROM
	way.x = (way.x + AHEAD + sin(TAU * share)) * act.facing
	var corner: Vector2 = act.from + way - Vector2(size * 0.5, over + size * 0.5)
	for shadow: bool in [true, false]:
		var at := Vector2i(corner.round()) + (Vector2i.ONE if shadow else Vector2i.ZERO)
		var colour: Color = tone().hot if share < 0.5 else tone().colour
		colour = drawer.dark if shadow else colour
		drawer.px_rect(Rect2i(at, Vector2i(size, 1)), colour)
		drawer.px_rect(Rect2i(at + Vector2i(0, size - 1), Vector2i(size, 1)), colour)
		for i: int in range(1, size - 1):
			drawer.px(Vector2(at) + Vector2(size - 1 - i, i), colour)


# --- What it does to the others ---------------------------------------------------


## The ally's shell breaks, if it has not yet.
func _break(act: ClassDrawer.Act) -> void:
	var lent := drawer.shape_of(act) as Lent
	if lent.broke < INF:
		return
	lent.broke = act.age
	act.life = act.age + BREAKS
	for i: int in DROPS:
		var way: Vector2 = Vector2.from_angle(TAU * i / DROPS) * 35.0
		drawer.spark(
			lent.shell.middle, way - Vector2(0.0, 25.0), spark_colours()[i % 4], 0.45, 200.0, 0.4
		)


## The ally's shell: at first as big as the ally, closing to a small one on its back.
func _draw_lent(act: ClassDrawer.Act, lent: Lent) -> void:
	var sprite: CharacterSprite = drawer.world().character(act.target)
	if sprite == null:
		return
	var shell: ShellbackShell = lent.shell
	shell.facing = sprite.seat.facing
	var feet: Vector2 = feet_of(sprite)
	shell.middle = feet + BACK * Vector2(shell.facing, 1.0)
	var closed: float = clampf(act.age / CLOSES, 0.0, 1.0)
	if closed < 1.0:
		shell.middle = (feet - Vector2(0.0, ROUND_IT)).lerp(shell.middle, closed * closed)
		shell.radius = lerpf(ROUND_IT, ON_BACK, closed * closed)
		shell.paint_coil(drawer, tone(), closed * 2.0)
		return
	shell.radius = ON_BACK * (1.0 - clampf((act.age - lent.broke) / BREAKS, 0.0, 1.0))
	if shell.radius >= LEAST:
		shell.paint(drawer, tone(), tone().dim)


## Drops that the crests of a tall wave throw up, in [param delta] game seconds.
func _spray(act: ClassDrawer.Act, delta: float) -> void:
	var reach: float = WIDE * DrawerMath.ease_out(act.age / WAVE)
	for side: float in [-1.0, 1.0]:
		if drawer.rng().randf() > SPRAY * delta:
			continue
		var way := Vector2(
			side * drawer.rng().randf_range(20.0, 60.0), -drawer.rng().randf_range(50.0, 100.0)
		)
		drawer.spark(
			Vector2(act.from.x + side * reach, drawer.floor_row() - TWICE_AS_TALL),
			way,
			spark_colours()[drawer.rng().randi() % 4],
			0.5,
			260.0,
			0.35
		)


## The ring and the wave, and a stroke over each they struck.
func _draw_shock(act: ClassDrawer.Act, shock: Shock) -> void:
	draw_wave(act.from.x, act.age, WAVE, WIDE, TWICE_AS_TALL if shock.tall else TALL)
	if act.age < RING:
		var share: float = act.age / RING
		var wide: float = roundf(lerpf(8.0, WIDE, DrawerMath.ease_out(share)))
		var size := Vector2(wide, wide)
		var dashed: Vector3 = DrawerCanvas.dashes(size, 3, 3) if share > 0.6 else Vector3.ZERO
		drawer.ring(
			Vector2(act.from.x, drawer.floor_row() - RING_OVER),
			size,
			tone().hot if share < 0.35 else tone().colour,
			dashed,
			DrawerCanvas.RING_POINTS,
			drawer.floor_row()
		)
	draw_strokes(shock.those, act.from.x, act.age)


## The edge going out flat from the shell, and a stroke over each it cut.
func _draw_cut(act: ClassDrawer.Act, those: Reached) -> void:
	if act.age < EDGE:
		var share: float = act.age / EDGE
		var wide: float = roundf(lerpf(12.0, WIDE, DrawerMath.ease_out(share)))
		drawer.ring(
			Vector2(act.from.x, drawer.floor_row() - RING_OVER),
			Vector2(wide, roundf(wide * FLAT)),
			Color.WHITE if share < 0.5 else tone().hot
		)
	draw_strokes(those, act.from.x, act.age)
