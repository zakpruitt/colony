class_name EnforcerSlapShot
extends EnforcerLook
## Slap Shot. Ice runs out along the floor and a pane of glass comes up at the end of it. The
## stick goes back and up ([EnforcerStick]), and the puck is gone: through every enemy, off the
## glass, back through all of them and under the stick; and then the big one, which has them off
## their feet. A use is one act from its wind-up on, and all that it shows is in its [class Rally].
##
## One-Timer: the stick is down as the puck comes in, and it goes off once more. Frozen Puck: the
## puck smokes with cold, and ice sets round their feet for as long as they are slow. Top Corner:
## the big one rises on its way, and goes in under a bar that stands round the last of them.
## Deflection: on its way back the puck flies off the first of them, up to the top of the glass.
## Broken Stick: the blade flies off with the last shot ([EnforcerBlade]).


## One use of it. Times are ages of its act, places the world's pixels.
class Rally:
	extends RefCounted
	## The ability as its hero held it.
	var held: AbilityDef
	var stick: EnforcerStick
	var way := EnforcerWay.new()
	var glass := EnforcerGlass.new()
	## How many of the stick's shots the puck has gone off for; and when it strikes the glass (x),
	## and how hard (y).
	var sent: int = 0
	var bangs := PackedVector2Array()
	## The last blow: whom it reached and when, which way the puck went and how hard it was.
	var those: Reached
	var struck: float = -INF
	var flew: Vector2 = Vector2.RIGHT
	var hard: float = 1.0
	var thrown: Dictionary[int, EnforcerThrown] = {}
	## Those with ice round their feet: since when (x), and until when (y).
	var iced: Dictionary[int, Vector2] = {}
	## Whom the big one goes in behind, the last of them; -1 without a bar round it.
	var last: int = -1
	## When the puck flies off the first of them, and where.
	var tips: float = INF
	var tipped: Vector2 = Vector2.ZERO
	## The blade that flies off with the last shot, or null.
	var blade: EnforcerBlade

	## Whether the puck is out, or waits under the stick for one more shot, at [param now].
	func is_on(now: float) -> bool:
		return sent < stick.shots.size() or now < way.ends()


const ID: StringName = &"slap_shot"
const ONE_TIMER: StringName = &"one_timer"
const FROZEN_PUCK: StringName = &"frozen_puck"
const DEFLECTION: StringName = &"deflection"
const BROKEN_STICK: StringName = &"broken_stick"
const RALLY: StringName = &"rally"
## Seconds the puck takes from the stick to the middle of them, less from near by: it is never
## slower than so many pixels a second; and its pace on its way back.
const OUT: float = 0.1
const LEAST_OUT: float = 0.03
const LEAST_PACE: float = 560.0
const BACK_PACE: float = 420.0
## Seconds that it winds up for the big one, and that the stick is down for a one-timer; and how
## hard those two are.
const WINDS: float = 0.34
const WAITS: float = 0.16
const BIG: float = 1.7
const HARD: float = 1.25
## How high over the ice it is in the middle of them, and where it strikes the glass: a shot, the
## big one, and one that has flown off somebody. A bar stands this far round the last of them, and
## the puck goes in so far under it.
const THROUGH_UP: float = 1.0
const UP: float = 3.0
const BIG_UP: float = 8.0
const TIPS_UP: float = 5.0
const TIPPED_UP: float = 27.0
const TIPPED_FOR: float = 0.1
const BAR_OFF: float = 3.0
const BAR_LEAST: float = 15.0
const BAR_MOST: float = 30.0
const UNDER_BAR: float = 3.0
## How far off the glass it comes down, how high it hops, and the seconds of that.
const DROPS_OFF: float = 9.0
const HOPS_OFF: float = 7.0
const DROPS: float = 0.14
## Seconds from its last bang until the glass goes, and the least from a fight's end.
const STANDS_ON: float = 0.32
const ENDS_IN: float = 0.1
## Those struck are thrown up: how high and for how long, by a shot and by the big one; the puck is
## come to them so soon after the blow at the latest.
const THROWN: float = 5.0
const THROWN_FOR: float = 0.24
const THROWN_BIG: float = 15.0
const THROWN_BIG_FOR: float = 0.4
const LATE: float = 0.08
## What is seen of a blow on each of them: lines that go on the way the puck went, for so long.
const KNOCK: float = 0.15
const KNOCKS: Array[float] = [-0.5, 0.05, 0.6]
## The streak behind the puck: so many pieces, each so many seconds of its way.
const STREAK: int = 9
const STREAK_PIECE: float = 0.009
## The bar: seconds it takes to come up, and that it stands from the big one's hit on; and the star
## where the puck goes in, or flies off somebody.
const BAR_RISES: float = 0.07
const BAR_STANDS: float = 0.55
const STAR: float = 0.12
## Ice chips off the stick, and off the glass, for an ordinary shot.
const CHIPS: float = 8.0
const CHIPS_OFF_GLASS: float = 6.0
## What the word stands over the floor, and off the glass.
const WORD := Vector2(-4.0, -40.0)
const ICE_FROM: float = 8.0

# --- What it is told ----------------------------------------------------------------


func started(event: SimEvent, ability: AbilityDef) -> void:
	_begin(wind_up(RALLY, event, ability), ability)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = use(RALLY, event, STANDS_ON)
	if drawer.shape_of(act) == null:
		_begin(act, ability)
	var rally := drawer.shape_of(act) as Rally
	rally.stick.lean_anew()
	act.life = INF


## One whose use the game skipped finds nothing: the puck is on its way, as far as it would be.
func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(RALLY, event.source_id)
	if act == null:
		act = drawer.begin(RALLY, event, INF)
		act.age = age_of_use(event, effect)
		_begin(act, drawer.world().class_drawers.held_by(event.source_id, ID))
		var fresh := drawer.shape_of(act) as Rally
		fresh.glass.rose = -INF
		_send(act, fresh)
	var rally := drawer.shape_of(act) as Rally
	match augment:
		FROZEN_PUCK:
			for i: int in drawer.reached_count():
				rally.iced[drawer.reached(i)] = Vector2(act.age, act.age + effect.seconds)
		BROKEN_STICK:
			rally.blade.stick_in(those_reached(), act.age)
		_:
			_strike(act, rally, effect)


## The fight is over: the puck comes to the end of the way it is on, and the glass goes.
func ending(act: ClassDrawer.Act) -> void:
	var rally := drawer.shape_of(act) as Rally
	rally.stick.shots.resize(rally.sent)
	rally.way.cut(act.age)
	rally.iced.clear()
	if rally.blade != null and act.age < rally.blade.comes_down:
		rally.blade = null
	var done: float = maxf(rally.way.ends(), act.age) + ENDS_IN
	rally.glass.goes = minf(rally.glass.goes, done)
	act.life = rally.glass.goes + EnforcerGlass.SINKS


# --- The way of the puck ------------------------------------------------------------


## What [param act] shows of a use of [param ability], from its wind-up on: the glass, and the shots
## the stick takes.
func _begin(act: ClassDrawer.Act, ability: AbilityDef) -> void:
	var rally := Rally.new()
	drawer.keep(act, rally)
	rally.held = ability
	rally.glass.way = act.facing
	rally.glass.row = drawer.floor_row()
	rally.glass.x = end_of_rink(act)
	rally.glass.rose = act.age
	rally.way.stick = feet_of(act).x + EnforcerPuck.LIES.x * act.facing
	rally.way.come_home(act.age)
	rally.stick = EnforcerStick.new(self)
	var own: Array[AbilityEffect] = ability.effects
	rally.stick.shoot(act.age, _leaves(act, own[0].delay))
	var big: float = _leaves(act, own[2].delay)
	rally.stick.shoot(big - WINDS, big, BIG)
	var again: AbilityEffect = DrawerEffects.added_by(ability, ONE_TIMER)
	if again != null:
		var off: float = _leaves(act, again.delay)
		rally.stick.shoot(off - WAITS, off, HARD).waits = true
	var broken: AbilityEffect = DrawerEffects.added_by(ability, BROKEN_STICK)
	if broken != null:
		rally.blade = EnforcerBlade.new(self)
		rally.blade.breaks = rally.stick.shots[-1].hits
		rally.blade.comes_down = broken.delay


## When the puck has to leave the stick to be in the middle of them for the blow at [param blow].
func _leaves(act: ClassDrawer.Act, blow: float) -> float:
	var far: float = absf(_middle_of_them(act) - act.from.x)
	return blow - clampf(far / LEAST_PACE, LEAST_OUT, OUT)


func _middle_of_them(act: ClassDrawer.Act) -> float:
	var ends: Vector2 = ends_of_them(act)
	return (ends.x + ends.y) * 0.5


## The puck goes off for each shot of [param rally] whose time has come: its way until the next.
func _send(act: ClassDrawer.Act, rally: Rally) -> void:
	var own: Array[AbilityEffect] = rally.held.effects
	while rally.sent < rally.stick.shots.size() and act.age >= rally.stick.shots[rally.sent].hits:
		rally.sent += 1
		if rally.blade != null and rally.sent == rally.stick.shots.size():
			var blade := Vector2(rally.way.stick, drawer.floor_row() - 2.0)
			rally.blade.fly(blade, _middle_of_them(act))
		match rally.sent:
			1:
				_goes_through(act, rally, own[0].delay, UP)
				_comes_back(act, rally, own[1].delay)
			2:
				if own[2].critical:
					_goes_in(act, rally, own[2].delay)
				else:
					_goes_through(act, rally, own[2].delay, BIG_UP)
				if rally.stick.shots.size() > 2:
					rally.way.come_home(rally.stick.shots[2].hits)
				else:
					_slides_home(act, rally)
			3:
				var again: AbilityEffect = DrawerEffects.added_by(rally.held, ONE_TIMER)
				_goes_through(act, rally, again.delay, UP)
				_slides_home(act, rally)


## The shot sent last goes from the stick through all of them, in their middle at [param blow], and
## strikes the glass [param up] pixels over the ice.
func _goes_through(act: ClassDrawer.Act, rally: Rally, blow: float, up: float) -> void:
	var shot: EnforcerStick.Shot = rally.stick.shots[rally.sent - 1]
	var middle: float = _middle_of_them(act)
	var glass: float = rally.glass.x - act.facing
	var pace: float = absf(middle - rally.way.stick) / (blow - shot.hits)
	rally.way.come_home(shot.hits)
	rally.way.go(blow, middle, THROUGH_UP)
	rally.way.go(blow + absf(glass - middle) / pace, glass, up)
	rally.bangs.append(Vector2(rally.way.ends(), shot.hard))


## The big one goes through all of them as any does, but rises to the last, and in under its bar.
func _goes_in(act: ClassDrawer.Act, rally: Rally, blow: float) -> void:
	var shot: EnforcerStick.Shot = rally.stick.shots[rally.sent - 1]
	var ends: Vector2 = ends_of_them(act)
	rally.last = _one_at(ends.y)
	var bar: Rect2i = _bar_of(rally, rally.last)
	var corner: float = bar.end.x if act.facing > 0.0 else bar.position.x
	var up: float = bar.size.y - UNDER_BAR
	var pace: float = absf(_middle_of_them(act) - rally.way.stick) / (blow - shot.hits)
	var glass: float = rally.glass.x - act.facing
	rally.way.come_home(shot.hits)
	rally.way.go(shot.hits + absf(corner - rally.way.stick) / pace, corner, up)
	rally.way.go(rally.way.ends() + absf(glass - corner) / pace, glass, up)
	rally.bangs.append(Vector2(rally.way.ends(), shot.hard))


## Off the glass and back through all of them, in their middle at [param blow], to the stick; with
## Deflection off the first of them on its way, and once more off the glass.
func _comes_back(act: ClassDrawer.Act, rally: Rally, blow: float) -> void:
	var middle: float = _middle_of_them(act)
	var tip: AbilityEffect = DrawerEffects.added_by(rally.held, DEFLECTION)
	if tip != null:
		rally.tips = tip.delay
		rally.tipped = Vector2(ends_of_them(act).x, TIPS_UP)
		rally.way.go(tip.delay, rally.tipped.x, TIPS_UP)
		rally.way.go(tip.delay + TIPPED_FOR, rally.glass.x - act.facing, TIPPED_UP)
		rally.bangs.append(Vector2(rally.way.ends(), 1.0))
	else:
		var off: float = _drops_off(act, rally)
		var goes: float = blow - absf(off - middle) / BACK_PACE
		rally.way.go(maxf(goes, rally.way.ends()), off)
	rally.way.go(blow, middle)
	rally.way.come_home(blow + absf(middle - rally.way.stick) / BACK_PACE)


## After the last: off the glass and home over the ice, and the glass goes.
func _slides_home(act: ClassDrawer.Act, rally: Rally) -> void:
	rally.glass.goes = rally.way.ends() + STANDS_ON
	var off: float = _drops_off(act, rally)
	rally.way.come_home(rally.way.ends() + absf(off - rally.way.stick) / BACK_PACE)


## It hops off the glass onto the ice: where it comes down.
func _drops_off(act: ClassDrawer.Act, rally: Rally) -> float:
	var off: float = rally.glass.x - DROPS_OFF * act.facing
	rally.way.go(rally.way.ends() + DROPS, off, 0.0, HOPS_OFF)
	return off


## The enemy that stands in column [param x], or -1.
func _one_at(x: float) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for monster: Combatant in battle.monsters:
			if drawer.standing(monster.id):
				if is_equal_approx(drawer.world().character(monster.id).position.x, x):
					return monster.id
	return -1


## The box of the bar round enemy [param id], on the ice; round the end of the rink with none.
func _bar_of(rally: Rally, id: int) -> Rect2i:
	var body := Rect2(rally.glass.x - 20.0 * rally.glass.way, rally.glass.row, 1.0, 0.0)
	if id >= 0 and drawer.world().character(id) != null:
		body = SpriteBounds.body_rect(drawer.world().character(id))
	var tall: float = clampf(rally.glass.row - body.position.y + BAR_OFF, BAR_LEAST, BAR_MOST)
	var from: float = roundf(body.position.x - BAR_OFF)
	var wide: float = roundf(body.size.x + 2.0 * BAR_OFF)
	return Rect2i(
		Vector2i(roundi(from), roundi(rally.glass.row - tall)), Vector2i(roundi(wide), roundi(tall))
	)


# --- As it goes on ------------------------------------------------------------------


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var rally := drawer.shape_of(act) as Rally
	var feet: Vector2 = feet_of(act)
	rally.way.stick = feet.x + EnforcerPuck.LIES.x * act.facing
	if act.age < rally.glass.goes:
		drawer.ask_ice(feet.x + ICE_FROM * act.facing, rally.glass.x)
	_send(act, rally)
	for shot: EnforcerStick.Shot in rally.stick.shots:
		if passed(act, shot.hits, delta):
			var off := Vector2(rally.way.stick, drawer.floor_row() - 2.0)
			EnforcerIce.chip(drawer, off, roundi(CHIPS * shot.hard), act.facing, tone())
	for bang: Vector2 in rally.bangs:
		if passed(act, bang.x, delta):
			_bang(act, rally, bang.y)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null and rally.is_on(act.age):
		sprite.companion.take()
		if not is_busy(act):
			rally.stick.swing(sprite, rally.held.move, act.age)
	EnforcerThrown.throw_them(drawer, rally.thrown, act.age)
	if _is_over(act, rally):
		act.life = 0.0


## Whether nothing more is to be seen of it: the puck is home, the glass gone and nobody's feet in
## ice.
func _is_over(act: ClassDrawer.Act, rally: Rally) -> bool:
	if act.life == SLACK or rally.is_on(act.age):
		return false
	for id: int in rally.iced:
		if act.age < rally.iced[id].y and has_status(id, AbilityEffect.Status.SLOWED):
			return false
	var blade: float = rally.blade.ends() + EnforcerBlade.GLINT if rally.blade != null else 0.0
	return act.age > maxf(rally.glass.goes + EnforcerGlass.SINKS, blade)


func _bang(act: ClassDrawer.Act, rally: Rally, how_hard: float) -> void:
	rally.glass.strike(act.age, how_hard)
	var row: float = drawer.floor_row()
	var at := Vector2(rally.glass.x, row - 2.0 - rally.way.place(act.age).y)
	EnforcerIce.chip(drawer, at, roundi(CHIPS_OFF_GLASS * how_hard), -act.facing, tone())
	var over := Vector2(rally.glass.x + WORD.x * act.facing, row + WORD.y)
	SmallWord.say(drawer.world(), "BANG", over, act.source)


## A blow of [param effect] has landed: each of those it reached is thrown up as the puck comes to
## it.
func _strike(act: ClassDrawer.Act, rally: Rally, effect: AbilityEffect) -> void:
	var own: Array[AbilityEffect] = rally.held.effects
	var big: bool = is_equal_approx(effect.delay, own[2].delay)
	rally.those = those_reached()
	rally.struck = act.age
	rally.hard = BIG if big else 1.0
	rally.flew = Vector2(act.facing, 0.0)
	if is_equal_approx(effect.delay, own[1].delay):
		rally.flew.x = -act.facing
	elif is_equal_approx(effect.delay, rally.tips):
		rally.flew.y = -1.0
	for i: int in rally.those.ids.size():
		var comes: float = rally.way.passes(rally.those.at[i].x, act.age - LATE)
		var from: float = clampf(comes, act.age, act.age + LATE)
		var up := EnforcerThrown.new(from, THROWN_FOR, THROWN)
		if big:
			up = EnforcerThrown.new(from, THROWN_BIG_FOR, THROWN_BIG, TAU)
		rally.thrown[rally.those.ids[i]] = up


# --- What is seen of it -------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var rally := drawer.shape_of(act) as Rally
	rally.glass.paint(canvas, act.age, tone())


func draw(act: ClassDrawer.Act) -> void:
	var rally := drawer.shape_of(act) as Rally
	var sprite: CharacterSprite = drawer.figures.of(act)
	var ice: float = drawer.floor_row() + EnforcerPuck.LIES.y
	_draw_iced(act, rally)
	if rally.is_on(act.age) and (sprite != null or not rally.way.is_home(act.age)):
		var at := _over(rally.way.place(act.age), ice)
		_draw_streak(act, rally, ice)
		if DrawerEffects.added_by(rally.held, FROZEN_PUCK) != null:
			EnforcerFrost.smoke(drawer, at, act.age, lines)
		EnforcerPuck.paint(drawer, at, tone())
	var swings: bool = sprite != null and not is_busy(act)
	var home := Vector2(rally.way.stick, ice)
	rally.stick.paint(sprite if swings else null, home, act.facing, act.age)
	_draw_bar(act, rally)
	if act.age >= rally.tips and act.age < rally.tips + STAR:
		_draw_star(_over(rally.tipped, ice), (act.age - rally.tips) / STAR)
	_draw_knocks(act, rally)
	if rally.blade != null:
		rally.blade.paint(sprite if swings else null, act.age)


## [param at], a place of the puck's way, in the world: over the ice, whose upper row for it is
## [param ice].
static func _over(at: Vector2, ice: float) -> Vector2:
	return Vector2(at.x, ice - at.y)


## The way it has just come, broken where that is: two rows of light behind it, and then one.
func _draw_streak(act: ClassDrawer.Act, rally: Rally, ice: float) -> void:
	var from: Vector2 = _over(rally.way.place(act.age), ice)
	for i: int in STREAK:
		var to: Vector2 = _over(rally.way.place(act.age - (i + 1) * STREAK_PIECE), ice)
		if from.distance_squared_to(to) > 4.0:
			var share: float = float(i) / STREAK
			var lit: Color = tone().hot if share < 0.3 else lines.colour
			drawer.line(from, to, lit if share < 0.7 else tone().dim)
			if share < 0.5:
				drawer.line(from + Vector2.DOWN, to + Vector2.DOWN, lines.colour)
		from = to


## Lines at each of those that the last blow reached, going on the way that the puck went.
func _draw_knocks(act: ClassDrawer.Act, rally: Rally) -> void:
	var share: float = (act.age - rally.struck) / KNOCK
	if share >= 1.0:
		return
	var lit: Color = tone().hot if share < 0.5 else lines.colour
	var along: float = rally.flew.angle()
	for i: int in rally.those.ids.size():
		var at: Vector2 = struck_at(rally.those, i)
		for aside: float in KNOCKS:
			var way: Vector2 = Vector2.from_angle(along + aside) * rally.hard
			drawer.line(at + way * (3.0 + 7.0 * share), at + way * (6.0 + 6.0 * share), lit)


func _draw_star(at: Vector2, share: float) -> void:
	var long: float = roundf(lerpf(6.0, 1.0, share))
	var lit: Color = Color.WHITE if share < 0.4 else tone().hot
	drawer.line(at - Vector2(long, 0.0), at + Vector2(long, 0.0), lit)
	drawer.line(at - Vector2(0.0, long), at + Vector2(0.0, minf(long, 2.0)), lit)


func _draw_iced(act: ClassDrawer.Act, rally: Rally) -> void:
	for id: int in rally.iced:
		var times: Vector2 = rally.iced[id]
		if act.age < times.y and has_status(id, AbilityEffect.Status.SLOWED):
			var one: CharacterSprite = drawer.world().character(id)
			var feet: Vector2 = one.position - Vector2(0.0, drawer.hover_of(id))
			var half: float = SpriteBounds.half_width(one)
			EnforcerFrost.set_round(drawer, feet, half, act.age - times.x, tone())


## The bar round the last of them, up as the big one leaves the stick, and a star where it goes in.
func _draw_bar(act: ClassDrawer.Act, rally: Rally) -> void:
	if rally.sent < 2 or not rally.held.effects[2].critical:
		return
	var since: float = act.age - rally.stick.shots[1].hits
	if since >= BAR_STANDS or (since > BAR_STANDS * 0.7 and DrawerMath.blinked(act.age)):
		return
	var bar: Rect2i = _bar_of(rally, rally.last)
	var up: int = roundi(bar.size.y * clampf(since / BAR_RISES, 0.0, 1.0))
	var row: int = bar.end.y - up
	drawer.px_rect(Rect2i(bar.position.x, row, 1, up), tone().hot)
	drawer.px_rect(Rect2i(bar.end.x - 1, row, 1, up), tone().hot)
	drawer.px_rect(Rect2i(bar.position.x, row, bar.size.x, 1), Color.WHITE)
	drawer.px_rect(Rect2i(bar.position.x + 1, row + 1, bar.size.x - 2, 1), lines.colour)
	var corner := Vector2(bar.end.x if act.facing > 0.0 else bar.position.x, row + UNDER_BAR)
	var goes_in: float = rally.way.passes(corner.x, act.age - STAR)
	if act.age >= goes_in:
		_draw_star(corner, (act.age - goes_in) / STAR)
