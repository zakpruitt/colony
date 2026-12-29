class_name EnforcerDropTheGloves
extends EnforcerLook
## Drop the Gloves. The gloves and the stick go flying ([EnforcerGloves]), and the Enforcer is at
## the nearest of them in a stride, takes hold of it with one hand and has it with the other: five
## jabs, and an uppercut that sends it up in the air ([EnforcerFight], [EnforcerFists]). One that is
## down before that has lost, and the Enforcer puts its arms up. It skates home, and its gloves are
## back on. A use is one act from its wind-up on, and all that it shows is in its [class Bout].
##
## Five for Fighting: the other hand meets it as it comes down, and keeps it up. Over the Head: the
## one it holds has its shirt over its head, and waves its arms. Helmet Off: a helmet flies off that
## head and spins on the ice. Missing Tooth: a last blow, and a tooth flies out. Who's Next?: the
## Enforcer turns round and has the next one; with both of the last, it is between the two, a fist
## for each.


## One use of it. Times are ages of its act.
class Bout:
	extends RefCounted
	## The ability as its hero held it.
	var held: AbilityDef
	var gloves := EnforcerGloves.new()
	var fight: EnforcerFight
	## Where the Enforcer is, how high off the ice, the way it looks, how far it leans and how much
	## it is squeezed; whether it is away from its place at all, and since when it is on its way
	## back, from where.
	var x: float = 0.0
	var up: float = 0.0
	var looks: float = 1.0
	var leans: float = 0.0
	var squeezed: Vector2 = Vector2.ONE
	var is_out: bool = true
	var left: float = INF
	var left_from: float = 0.0
	## How much of a hold it has on them, 0 to 1.
	var grip: float = 0.0
	## Whether the one it holds has its shirt over its head.
	var hooded: bool = false
	## When the helmet flew off and when the tooth did, and from where.
	var helmet: float = INF
	var helmet_from: Vector2 = Vector2.ZERO
	var tooth: float = INF
	var tooth_from: Vector2 = Vector2.ZERO
	## When the uppercut landed.
	var rose: float = INF


const ID: StringName = &"drop_the_gloves"
const FIVE: StringName = &"five_for_fighting"
const OVER: StringName = &"over_the_head"
const HELMET: StringName = &"helmet_off"
const TOOTH: StringName = &"missing_tooth"
const NEXT: StringName = &"whos_next"
const BOUT: StringName = &"bout"
const BARE: StringName = &"bare"
## Seconds of its way in, before the use, and of its way home; how fast it goes from one to the
## other of the two, and how fast those are shoved, in pixels a second.
const RUNS_IN: float = 0.14
const HOME_FOR: float = 0.42
const STEPS: float = 700.0
const SHOVES: float = 320.0
## How far its middle is from the near side of the one it fights; how far on it shoves that one, for
## there to be room between that and whoever holds the enemies off, and how high it holds it; and
## how much of its half width a heavy one, which it can't, lets it come in.
const ARM: float = 11.0
const HOLDS_OFF: float = 6.0
const HOLDS_UP: float = 6.0
const COMES_IN: float = 0.6
## It stays for so long after its last blow, and with its arms up over one that is down; how high it
## hops for joy.
const LINGERS: float = 0.18
const CHEERS: float = 0.42
const HOPS: float = 4.0
## Seconds it takes hold in, and lets go in.
const TAKES_HOLD: float = 0.07
## A fist: seconds it is drawn back in, is on its way out, stays, and is on its way back; for a jab,
## the uppercut and the last one, by [enum EnforcerFight.What].
const DRAWS: Array[float] = [0.07, 0.2, 0.2]
const OUT: float = 0.05
const STAYS: Array[float] = [0.03, 0.18, 0.08]
const BACK: float = 0.09
## The uppercut goes from where it lands to as high as it goes in so long.
const GOES_UP: float = 0.05
## Where its fists are, in pixels before its middle and over the ice, the one behind and the one
## before: at the ready, flung out as the gloves go, on its way home, and up in joy.
const READY: Array[Vector2] = [Vector2(5, 14), Vector2(9, 11)]
const FLUNG: Array[Vector2] = [Vector2(-9, 21), Vector2(12, 24)]
const RELAXED: Array[Vector2] = [Vector2(3, 10), Vector2(8, 10)]
const ARMS_UP: Array[Vector2] = [Vector2(-7, 29), Vector2(9, 30)]
## Drawn back for a jab, an uppercut and the last one, by [enum EnforcerFight.What]; and where the
## uppercut ends.
const COCKED: Array[Vector2] = [Vector2(0, 12), Vector2(-5, 5), Vector2(-8, 15)]
const HIGH_UP := Vector2(9, 31)
## How far it leans on its way in, in the fight, into a jab, down for the uppercut and up with it,
## and as it glides home.
const LEANS_IN: float = 0.26
const LEANS_ON: float = 0.08
const LEANS_JAB: float = 0.1
const LEANS_DOWN: float = -0.2
const LEANS_UP: float = 0.14
const LEANS_HOOK: float = 0.24
const GLIDES: float = -0.1
const DOWN := Vector2(1.08, 0.84)
const TALL := Vector2(0.96, 1.08)
## How a blow is seen on the one it strikes: seconds, pixels it gives way, and how far it leans; and
## how much more an uppercut or the last one does.
const JOLT: float = 0.16
const GIVES: float = 4.0
const TIPS: float = 0.3
const SHUDDER: float = 3.0
## Up in the air: how high, for how long, and how often round; kept up by the other hand, how high
## it flies first, is held and hops, and how long it falls; and struck for the tooth.
const FLIES_UP: float = 37.0
const FLIES_FOR: float = 0.8
const ROUND: float = 2.0
const JUGGLED_FIRST: float = 24.0
const JUGGLED: float = 11.0
const JUGGLE_HOPS: float = 5.0
const FALLS_FOR: float = 0.24
const HOOKED_UP: float = 17.0
const HOOKED_ASIDE: float = 12.0
const HOOKED_FOR: float = 0.42
## As it comes down it is squashed for so long, by so much.
const SQUASHED: float = 0.18
const SQUASH := Vector2(0.28, -0.32)
## The light an uppercut leaves: its band, its sweep, its middle, and its seconds.
const UP_BAND := Vector2(10.0, 15.0)
const UP_SWEEP := Vector2(165.0, 0.0)
const UP_ARC := Vector2(5.0, 17.0)
const UP_LIGHT: float = 0.26
## What is seen of a blow where it lands: seconds, and lines that go on the way it went.
const KNOCK: float = 0.14
const KNOCKS: Array[float] = [-0.8, -0.3, 0.3, 0.8]
const SPEEDS: Array[float] = [18.0, 11.0]
## What lies there still at the end blinks for so long, dark last ([method DrawerMath.blinked]).
const GOES_OUT: float = 0.5
## The ice reaches so far behind the Enforcer's place and past those it fights.
const ICE_BEHIND: float = 19.0
const ICE_PAST: float = 30.0

var _inks := PackedColorArray()
## What is painted of the uppercut's light now: how far it has got, and from where it is left.
var _arc := Vector2.ZERO


func dress() -> void:
	super()
	_inks = EnforcerStamp.inks_of(tone(), drawer.dark)
	EnforcerStamp.dress(_inks)


# --- What it is told ----------------------------------------------------------------


func started(event: SimEvent, ability: AbilityDef) -> void:
	_begin(wind_up(BOUT, event, ability), ability, event.target_id)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = use(BOUT, event, INF)
	if drawer.shape_of(act) == null:
		_begin(act, ability, event.target_id)


## At the use its shirt is over its head, and its helmet is off.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(BOUT, event.source_id)
	if act == null or act.life != INF:
		return
	var bout := drawer.shape_of(act) as Bout
	if event.target_id != bout.fight.one.id:
		return
	match event.status:
		AbilityEffect.Status.STUNNED:
			bout.hooded = true
		AbilityEffect.Status.MARKED:
			bout.helmet = act.age
			bout.helmet_from = EnforcerHead.top_of(drawer.world().character(event.target_id))


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(BOUT, event.source_id)
	if act == null:
		act = _begin_late(event, effect)
	var bout := drawer.shape_of(act) as Bout
	var fight: EnforcerFight = bout.fight
	var foe: EnforcerFight.Foe = fight.one
	if augment == NEXT:
		foe = fight.next
		if foe.id != drawer.reached(0):
			_measure(foe, drawer.reached(0))
	foe.struck = act.age
	foe.hard = 1.0
	foe.way = 1.0 if foe.feet.x + foe.shift >= bout.x else -1.0
	if augment == TOOTH:
		foe.hard = 1.8
		bout.tooth = act.age
		bout.tooth_from = foe.middle()
	elif augment == ID and is_equal_approx(effect.delay, bout.held.effects[1].delay):
		foe.hard = 1.8
		bout.rose = act.age


## The fight is over: what is in the air comes down, and its gloves are back on.
func ending(act: ClassDrawer.Act) -> void:
	var bout := drawer.shape_of(act) as Bout
	_give_it_back(act, bout)
	act.life = act.age + (GOES_OUT if bout.helmet < INF else EnforcerGloves.RETURNS)
	if bout.rose < INF:
		act.life = maxf(act.life, bout.rose + UP_LIGHT)
	if bout.tooth < INF:
		act.life = maxf(act.life, bout.tooth + EnforcerSpoils.TOOTH_FLIES)


# --- What it comes to ---------------------------------------------------------------


## What [param act] shows of a use of [param ability] on fighter [param target].
func _begin(act: ClassDrawer.Act, ability: AbilityDef, target: int) -> void:
	var bout := Bout.new()
	drawer.keep(act, bout)
	bout.held = ability
	bout.fight = EnforcerFight.new(
		ability,
		DrawerEffects.added_by(ability, FIVE),
		DrawerEffects.added_by(ability, TOOTH),
		DrawerEffects.added_by(ability, NEXT)
	)
	bout.gloves.thrown = -ability.windup + 0.04
	bout.x = feet_of(act).x
	bout.looks = act.facing
	_measure(bout.fight.one, target)


## The act of a use that the game skipped, as old as it is by now ([param event], a landing of its
## [param effect]).
func _begin_late(event: SimEvent, effect: AbilityEffect) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(BOUT, event, INF)
	act.age = age_of_use(event, effect)
	var target: int = drawer.reached(0)
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for echo: BattleEchoes.Echo in battle.echoes:
			if echo.user.id == event.source_id and echo.ability.id == ID:
				target = echo.target.id
	_begin(act, drawer.world().class_drawers.held_by(event.source_id, ID), target)
	var bout := drawer.shape_of(act) as Bout
	bout.is_out = false
	bout.gloves.returns = -INF
	return act


## Its figure is its own again before its time, with gloves and stick: those that lie there fly back
## to it, unless it has fallen.
func _give_it_back(act: ClassDrawer.Act, bout: Bout) -> void:
	if not bout.is_out:
		return
	bout.is_out = false
	var stands: bool = drawer.standing(act.source)
	bout.gloves.returns = minf(bout.gloves.returns, act.age) if stands else -INF


## Has [param foe] stand for fighter [param id] from now on.
func _measure(foe: EnforcerFight.Foe, id: int) -> void:
	foe.id = id
	foe.fell = INF
	foe.shift = 0.0
	foe.up = 0.0
	foe.turned = 0.0
	foe.struck = -INF
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return
	foe.heavy = drawer.world().guardians.has(id)
	foe.half = SpriteBounds.half_width(sprite)
	foe.half = foe.half * COMES_IN if foe.heavy else minf(foe.half, EnforcerLine.WIDEST)
	foe.tall = SpriteBounds.body_rect(sprite).size.y
	foe.head = EnforcerHead.box_of(sprite)
	foe.hover = drawer.hover_of(id)
	foe.light = EnforcerThrown.lightness(sprite)
	foe.feet = sprite.position


# --- As it goes on ------------------------------------------------------------------


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var bout := drawer.shape_of(act) as Bout
	_look_at_them(act, bout)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null:
		_give_it_back(act, bout)
	if bout.is_out:
		_go(act, bout, delta)
	var holds: bool = bout.is_out and act.age >= 0.0 and bout.left == INF
	bout.grip = move_toward(bout.grip, 1.0 if holds else 0.0, delta / TAKES_HOLD)
	var shoves: Vector2 = _shoves(bout, act.age) if holds else Vector2.ZERO
	_hold(act, bout, bout.fight.one, shoves.x, delta)
	_hold(act, bout, bout.fight.next, shoves.y, delta)
	if bout.is_out:
		_lend(bout, sprite)
		_ask_for_ice(act, bout)
	elif act.life == INF and act.age > _is_done(bout) and bout.gloves.back(act.age) >= 1.0:
		act.life = act.age + (GOES_OUT if bout.helmet < INF else 0.0)


## Where the two it fights are by now, whether they stand yet, and who the next one is.
func _look_at_them(act: ClassDrawer.Act, bout: Bout) -> void:
	var fight: EnforcerFight = bout.fight
	if act.life == INF and fight.is_time_for_next(act.age):
		var found: int = _find_next(act, bout)
		if found != fight.next.id and found >= 0:
			_measure(fight.next, found)
	for foe: EnforcerFight.Foe in fight.foes:
		if not foe.stands():
			continue
		if drawer.standing(foe.id):
			foe.feet = drawer.world().character(foe.id).position
		else:
			foe.fell = act.age


## Whom a blow for the next one would find now; -1 for nobody.
func _find_next(act: ClassDrawer.Act, bout: Bout) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var user: Combatant = battle.combatant(act.source) if battle != null else null
	var one: Combatant = battle.combatant(bout.fight.one.id) if battle != null else null
	if user == null or one == null:
		return -1
	var effect: AbilityEffect = DrawerEffects.added_by(bout.held, NEXT)
	var found: Combatant = BattleAbilities.one_found(battle, user, effect, one)
	return found.id if found != null else -1


## Where the Enforcer is by now, and how.
func _go(act: ClassDrawer.Act, bout: Bout, delta: float) -> void:
	var now: float = act.age
	var home: float = feet_of(act).x
	bout.up = 0.0
	bout.squeezed = Vector2.ONE
	if now < 0.0:
		var share: float = maxf(1.0 + now / RUNS_IN, 0.0)
		bout.x = lerpf(home, _stand(bout, now), share * share)
		bout.leans = LEANS_IN * minf(share * 3.0, 1.0)
		return
	if bout.left == INF and now > _leaves(bout.fight, now):
		bout.left = now
		bout.left_from = bout.x
		bout.gloves.returns = now + HOME_FOR - EnforcerGloves.RETURNS
	if bout.left < INF:
		var back: float = smoothstep(0.0, HOME_FOR, now - bout.left)
		bout.x = lerpf(bout.left_from, home, back)
		bout.looks = act.facing
		bout.leans = GLIDES * (1.0 - back)
		bout.is_out = now < bout.left + HOME_FOR
		return
	bout.x = move_toward(bout.x, _stand(bout, now), STEPS * delta)
	if _cheers(bout, now) > 0.0:
		bout.up = roundf(HOPS * absf(sin((now - _last_fell(bout.fight)) * 14.0)))
		bout.leans = 0.0
		return
	bout.leans = LEANS_ON
	for blow: EnforcerFight.Punch in bout.fight.blows:
		if bout.fight.is_thrown(blow):
			_lean_into(bout, blow, now)


## How [param blow] has its body.
func _lean_into(bout: Bout, blow: EnforcerFight.Punch, now: float) -> void:
	var out: float = _out(blow, now)
	var drawn: float = _drawn(blow, now)
	match blow.what:
		EnforcerFight.What.JAB:
			bout.leans += LEANS_JAB * out
		EnforcerFight.What.UPPERCUT:
			bout.leans += LEANS_DOWN * drawn + LEANS_UP * out
			bout.squeezed = Vector2.ONE.lerp(DOWN, drawn).lerp(TALL, out)
		EnforcerFight.What.HOOK:
			bout.leans += LEANS_DOWN * drawn + LEANS_HOOK * out


## Where it stands to fight whom it fights now, and has it look at that one.
func _stand(bout: Bout, now: float) -> float:
	var fight: EnforcerFight = bout.fight
	var one: EnforcerFight.Foe = fight.one
	var next: EnforcerFight.Foe = fight.next
	if fight.is_on_next(now):
		bout.looks = -1.0 if next.feet.x < one.feet.x else 1.0
		return next.feet.x + next.shift - bout.looks * (next.half + ARM)
	var at: float = one.feet.x + one.shift
	if now > fight.up_at and absf(at - bout.x) > one.half:
		bout.looks = signf(at - bout.x)
	return at - bout.looks * (one.half + ARM)


## How far the two are to be drawn from where they stand, to the right, for it to have both within
## its reach, itself between them: the one that is too heavy stays, and nobody goes into the wall.
func _shoves(bout: Bout, now: float) -> Vector2:
	var fight: EnforcerFight = bout.fight
	if not fight.has_both(now):
		var on: float = HOLDS_OFF * bout.looks if fight.one.stands() else 0.0
		return Vector2(0.0 if fight.one.heavy or fight.is_on_next(now) else on, 0.0)
	var one: float = fight.one.feet.x
	var next: float = fight.next.feet.x
	var way: float = -1.0 if next < one else 1.0
	var off := Vector2(fight.one.half + ARM, fight.next.half + ARM) * way
	var middle: float = (one + next) * 0.5
	if fight.one.heavy:
		middle = one + off.x
	elif fight.next.heavy:
		middle = next - off.y
	var room: LabyrinthChamber = drawer.world().simulation.expedition.chamber()
	if room != null:
		var columns: Vector2i = room.floor_columns()
		var least: float = columns.x * World.TILE
		var most: float = columns.y * World.TILE
		var ends := Vector2(middle - absf(off.x), middle + absf(off.y))
		if way < 0.0:
			ends = Vector2(middle - absf(off.y), middle + absf(off.x))
		middle += maxf(least - ends.x, 0.0) - maxf(ends.y - most, 0.0)
	return Vector2(
		0.0 if fight.one.heavy else middle - off.x - one,
		0.0 if fight.next.heavy else middle + off.y - next
	)


## When it is done with them, as things are at [param now].
func _leaves(fight: EnforcerFight, now: float) -> float:
	var fell: float = _last_fell(fight)
	var stays: float = fight.last_blow(now) + LINGERS
	return maxf(stays, fell + CHEERS) if fell > -INF else stays


## When the last of them went down that it was at; -INF for none.
static func _last_fell(fight: EnforcerFight) -> float:
	var last: float = -INF
	for foe: EnforcerFight.Foe in fight.foes:
		if foe.id >= 0 and foe.fell < INF:
			last = maxf(last, foe.fell)
	return last


## How far up its arms are at [param now], 0 to 1, over one that is down: not while the next one is
## to be had.
func _cheers(bout: Bout, now: float) -> float:
	var fight: EnforcerFight = bout.fight
	if bout.left < INF or fight.is_on_next(now):
		return 0.0
	return clampf((now - _last_fell(fight)) / 0.08, 0.0, 1.0) if _last_fell(fight) > -INF else 0.0


## Has its figure where it is, for this frame.
func _lend(bout: Bout, sprite: CharacterSprite) -> void:
	EnforcerStick.take_puck(sprite)
	sprite.hold_pose(BARE)
	var by := Vector2(roundf(bout.x) - roundf(sprite.position.x), -bout.up)
	sprite.loans.move_figure(by)
	var share: Vector2 = bout.squeezed
	if bout.looks != sprite.seat.facing:
		share.x = -share.x
	sprite.loans.squeeze(share)
	EnforcerStick.lean(sprite, bout.leans)


func _ask_for_ice(act: ClassDrawer.Act, bout: Bout) -> void:
	var way: float = act.facing
	var far: float = bout.x * way
	for foe: EnforcerFight.Foe in bout.fight.foes:
		if foe.id >= 0:
			far = maxf(far, (foe.feet.x + foe.shift) * way)
	drawer.ask_ice(feet_of(act).x - ICE_BEHIND * way, (far + ICE_PAST) * way)


## Has [param foe] drawn as the blows have it: [param shove] pixels aside.
func _hold(
	act: ClassDrawer.Act, bout: Bout, foe: EnforcerFight.Foe, shove: float, delta: float
) -> void:
	if not foe.stands() or act.age < 0.0:
		return
	var now: float = act.age
	foe.shift = move_toward(foe.shift, shove, SHOVES * delta)
	var jolt: float = clampf(1.0 - (now - foe.struck) / JOLT, 0.0, 1.0) * foe.hard
	if foe.heavy:
		foe.up = SHUDDER * minf(jolt, 1.0) * absf(sin(now * 45.0))
		if foe.up > 0.0:
			EnforcerThrown.throw_up(drawer, foe.id, foe.up / foe.light)
		return
	var flight := Vector2.ZERO
	if foe == bout.fight.one:
		flight = _flight(bout, now)
	var pulled: float = maxf(foe.hover - 3.0, 0.0) * bout.grip
	var sprite: CharacterSprite = drawer.world().character(foe.id)
	var back: float = -foe.way * sprite.seat.facing
	foe.up = flight.x * foe.light - pulled
	foe.turned = flight.y + TIPS * minf(jolt, 1.3) * back
	var aside: float = foe.way * GIVES * jolt
	if absf(foe.shift) + absf(foe.up) + absf(foe.turned) + absf(aside) > 0.01:
		var off := Vector2(foe.shift, pulled)
		EnforcerThrown.throw_up(drawer, foe.id, flight.x, aside, foe.turned, off)
	if foe == bout.fight.one:
		var down: float = now - _lands(bout)
		if down >= 0.0 and down < SQUASHED:
			sprite.loans.squeeze(Vector2.ONE + SQUASH * (1.0 - down / SQUASHED))
			if down < delta:
				EnforcerIce.chip(drawer, foe.feet - Vector2(0.0, 1.0), 6, 0.0, tone())


## How high up in the air the one it holds is at [param now] (x), and how far round (y).
func _flight(bout: Bout, now: float) -> Vector2:
	var fight: EnforcerFight = bout.fight
	if bout.rose == INF:
		return Vector2(HOLDS_UP * bout.grip, 0.0)
	if now >= _lands(bout):
		return Vector2.ZERO
	if bout.tooth < INF:
		var u: float = (now - bout.tooth) / HOOKED_FOR
		return Vector2(JUGGLED * (1.0 - u) + HOOKED_UP * _bow(u), -TAU * u)
	if not fight.goes_on():
		var u: float = (now - bout.rose) / FLIES_FOR
		return Vector2(FLIES_UP * _bow(u), TAU * ROUND * u)
	return _kept_up(bout, now)


## As [method _flight], for the one that the other hand keeps up: it comes down once to be met by
## the first of those jabs, hops on each, and falls after the last.
func _kept_up(bout: Bout, now: float) -> Vector2:
	var fight: EnforcerFight = bout.fight
	if fight.one.struck <= bout.rose:
		var u: float = clampf((now - bout.rose) / (fight.more_from - fight.up_at), 0.0, 1.0)
		return Vector2(JUGGLED * bout.grip * u + JUGGLED_FIRST * _bow(u), TAU * u)
	var hops: float = JUGGLE_HOPS * _bow((now - fight.one.struck) / 0.2)
	var fallen: float = maxf((now - fight.one_until) / FALLS_FOR, 0.0)
	return Vector2(JUGGLED * bout.grip * (1.0 - fallen * fallen) + hops, 0.0)


## When the one that was sent up is down on the ice again.
func _lands(bout: Bout) -> float:
	if bout.rose == INF:
		return INF
	if bout.tooth < INF:
		return bout.tooth + HOOKED_FOR
	return bout.fight.one_until + FALLS_FOR if bout.fight.goes_on() else bout.rose + FLIES_FOR


## A throw's height at [param share] of its way, 1 in its middle.
static func _bow(share: float) -> float:
	return maxf(4.0 * share * (1.0 - share), 0.0)


## When all of it is over.
func _is_done(bout: Bout) -> float:
	var fight: EnforcerFight = bout.fight
	var last: float = maxf(fight.one.struck, fight.next.struck) + JOLT
	last = maxf(last, fight.last_blow(INF) + JOLT)
	if bout.rose < INF:
		last = maxf(last, _lands(bout) + SQUASHED)
	if bout.tooth < INF:
		last = maxf(last, bout.tooth + EnforcerSpoils.TOOTH_STAYS)
	return last


# --- What is seen of it -------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var bout := drawer.shape_of(act) as Bout
	if bout.gloves.lie(act.age):
		bout.gloves.paint(canvas, act.age, act.from, act.facing, _inks, lines, false)
	var left: float = act.life - act.age
	var goes: bool = left < GOES_OUT and DrawerMath.blinked(GOES_OUT - left)
	if act.age >= bout.helmet and not goes:
		var past: float = bout.fight.one.half
		var since: float = act.age - bout.helmet
		EnforcerSpoils.paint_helmet(canvas, bout.helmet_from, past, act.facing, since, _inks)


func draw(act: ClassDrawer.Act) -> void:
	var bout := drawer.shape_of(act) as Bout
	var now: float = act.age
	var are_off: bool = bout.is_out or bout.gloves.back(now) < 1.0
	if are_off and not bout.gloves.lie(now):
		var feet: Vector2 = act.from.lerp(feet_of(act), bout.gloves.back(now))
		bout.gloves.paint(drawer, now, feet, act.facing, _inks, lines, not bout.is_out)
	var one: EnforcerFight.Foe = bout.fight.one
	if bout.hooded and has_status(one.id, AbilityEffect.Status.STUNNED):
		var facing: float = drawer.world().character(one.id).seat.facing
		EnforcerSpoils.paint_shirt(drawer, one, facing, now, _inks)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null and bout.is_out and sprite.look.pose == BARE:
		for hand: int in 2:
			_draw_arm(act, bout, sprite, hand)
		_draw_pace(act, bout)
	if bout.rose < INF and now < bout.rose + UP_LIGHT:
		_draw_uppercut(bout, now - bout.rose)
	var last: float = maxf(one.struck, bout.fight.next.struck)
	for foe: EnforcerFight.Foe in bout.fight.foes:
		if foe.struck == last:  # what is seen of a blow ends as the next one lands
			_draw_knock(foe, now)
	if now >= bout.tooth:
		EnforcerSpoils.paint_tooth(drawer, bout.tooth_from, act.facing, now - bout.tooth, _inks)


## Its arm [param hand], from its shoulder to where that fist is now, with lines of speed along it
## while it is on its way out.
func _draw_arm(act: ClassDrawer.Act, bout: Bout, sprite: CharacterSprite, hand: int) -> void:
	var now: float = act.age
	var fist: Vector2 = _rests(act, bout, hand)
	var way: float = bout.looks
	var hits: bool = false
	for blow: EnforcerFight.Punch in bout.fight.blows:
		if blow.hand != hand or absf(now - blow.at) > 0.4 or not bout.fight.is_thrown(blow):
			continue
		var foe: EnforcerFight.Foe = bout.fight.whom(blow)
		var to: float = 1.0 if foe.feet.x + foe.shift >= bout.x else -1.0
		var back: Vector2 = COCKED[blow.what]
		fist = fist.lerp(_from_it(bout, back, to), _drawn(blow, now))
		var out: float = _out(blow, now)
		if out <= 0.0:
			continue
		var from: Vector2 = fist
		fist = fist.lerp(_aim(bout, blow, foe, to, now), out)
		way = to
		hits = hits or absf(now - blow.at - 0.02) < 0.05
		if now < blow.at + 0.02 and from.distance_to(fist) > 3.0:
			var along: Vector2 = from.direction_to(fist)
			EnforcerFists.paint_speed(self, fist, along, SPEEDS[hand] * out, _inks)
	EnforcerFists.paint(self, sprite, hand, fist, way, _inks, hits)


## Where [param blow] is to go: into [param foe], which is to its [param to], on the side it is on;
## an uppercut from there on up.
func _aim(
	bout: Bout, blow: EnforcerFight.Punch, foe: EnforcerFight.Foe, to: float, now: float
) -> Vector2:
	var middle: Vector2 = foe.middle()
	var row: float = drawer.floor_row()
	var into := Vector2(
		middle.x - to * (foe.half - 3.0), clampf(middle.y - blow.high, row - 26.0, row - 5.0)
	)
	if blow.what != EnforcerFight.What.UPPERCUT:
		return into
	return into.lerp(_from_it(bout, HIGH_UP, to), clampf((now - blow.at) / GOES_UP, 0.0, 1.0))


## Where its fist [param hand] is with no blow to throw.
func _rests(act: ClassDrawer.Act, bout: Bout, hand: int) -> Vector2:
	var now: float = act.age
	var way: float = bout.looks
	var ready: Vector2 = _from_it(bout, READY[hand], way)
	if now < 0.0:
		var begins: float = -bout.held.windup
		var flung: float = EnforcerFists.swell(
			now, begins, begins + 0.07, -RUNS_IN - 0.03, -RUNS_IN + 0.05
		)
		return ready.lerp(_from_it(bout, FLUNG[hand], way), flung)
	if bout.left < INF:
		return _from_it(bout, RELAXED[hand], way)
	var joy: float = _cheers(bout, now)
	if joy > 0.0:
		return ready.lerp(_from_it(bout, ARMS_UP[hand], way), joy)
	var one: EnforcerFight.Foe = bout.fight.one
	if hand == 0 and one.stands() and now < bout.fight.up_at:
		var middle: Vector2 = one.middle()
		var row: float = drawer.floor_row()
		var scruff := Vector2(
			middle.x - way * (one.half - 1.0), clampf(middle.y - 2.0, row - 22.0, row - 9.0)
		)
		return ready.lerp(scruff, bout.grip)
	return ready


## The world's pixel [param place] pixels before its middle, to [param way], and over the ice.
func _from_it(bout: Bout, place: Vector2, way: float) -> Vector2:
	return Vector2(bout.x + way * place.x, drawer.floor_row() - place.y - bout.up)


## How far out the fist of [param blow] is at [param now], 0 to 1.
static func _out(blow: EnforcerFight.Punch, now: float) -> float:
	var stays: float = blow.at + STAYS[blow.what]
	return EnforcerFists.swell(now, blow.at - OUT, blow.at, stays, stays + BACK)


## How far back it is drawn for it.
static func _drawn(blow: EnforcerFight.Punch, now: float) -> float:
	var goes: float = blow.at - OUT
	return EnforcerFists.swell(now, goes - DRAWS[blow.what], goes - 0.02, goes, blow.at)


## Lines of speed behind it on its way in and home.
func _draw_pace(act: ClassDrawer.Act, bout: Bout) -> void:
	var at := Vector2(bout.x, drawer.floor_row() - 1.0)
	var now: float = act.age
	if now > -RUNS_IN and now < 0.06:
		draw_speed(at, act.facing, clampf((now + RUNS_IN) / 0.06, 0.0, 1.0), now)
	elif bout.left < INF and now < bout.left + HOME_FOR * 0.7:
		draw_speed(at, -act.facing, 0.6, now)


## The light that an uppercut leaves, [param since] it landed.
func _draw_uppercut(bout: Bout, since: float) -> void:
	var share: float = since / UP_LIGHT
	_arc = Vector2(minf(share * 3.0, 1.0), clampf(share * 1.5 - 0.4, 0.0, 1.0))
	var middle: Vector2 = _from_it(bout, UP_ARC, bout.looks)
	var sweep: Vector2 = UP_SWEEP * bout.looks
	drawer.px_crescent(middle, UP_BAND.x, UP_BAND.y, sweep.x, sweep.y, _colour_on_arc)


func _colour_on_arc(along: float, across: float, _place: Vector2i) -> Color:
	if along > _arc.x or along < _arc.y or across < 0.9 - along:
		return DrawerCanvas.NONE
	if along > _arc.x - 0.25:
		return Color.WHITE
	return tone().hot if across > 0.55 else tone().colour


## Lines that go on from [param foe] the way the last blow on it went.
func _draw_knock(foe: EnforcerFight.Foe, now: float) -> void:
	var share: float = (now - foe.struck) / KNOCK
	if foe.id < 0 or share < 0.0 or share >= 1.0:
		return
	var at: Vector2 = foe.middle() + Vector2(foe.way * foe.half * 0.3, 0.0)
	var lit: Color = tone().hot if share < 0.5 else lines.colour
	for aside: float in KNOCKS:
		var along := Vector2(foe.way * cos(aside), sin(aside)) * foe.hard
		drawer.line(at + along * (4.0 + 6.0 * share), at + along * (7.0 + 6.0 * share), lit)
