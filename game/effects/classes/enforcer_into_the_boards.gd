class_name EnforcerIntoTheBoards
extends EnforcerLook
## Into the Boards. Ice runs out as far as the end of the room and the glass comes up there. The
## Enforcer goes at the nearest of them with its shoulder down, and that one and all the others
## ([EnforcerLine]) go along on it until the glass stops them, one on top of the other. It comes
## back off the glass and skates home. A use is one act from its wind-up on, and all that it shows
## is in its [class Check].
##
## Full Speed: lines of speed behind it, and snow off its skates as it stops. Pinned: they stay flat
## against the glass as long as they are stunned. Broken Pane: the glass cracks, and comes down on
## them ([EnforcerPane]). Finish Your Check: it goes on past them to the glass, turns round, and has
## the nearest of them with its other shoulder on its way home. Big Hit: a stick is tapped on the
## ice at the feet of each of its side.


## One use of it. Times are ages of its act; places are pixels the way it goes, as an
## [EnforcerLine]'s are.
class Check:
	extends RefCounted
	## The ability as its hero held it, and whether that comes in faster.
	var held: AbilityDef
	var fast: bool = false
	var glass: EnforcerGlass
	## Those it takes along, once its first blow has shown who that is.
	var line := EnforcerLine.new()
	var set_out: bool = false
	## Where its figure is in this frame, how far it leans, how it holds its arm and its stick, and
	## whether it looks back; and whether it is away from its place at all.
	var ahead: float = 0.0
	var leans: float = 0.0
	var holds: Vector2 = HOLDS_IN
	var turned: bool = false
	var is_out: bool = true
	## The first blow: whom it reached. The second: whom that did, and when.
	var hit: Reached
	var crushed: Reached
	var crunched: float = INF
	## When it has the nearest once more, whom, and when it did.
	var again: float = INF
	var takes: int = -1
	var took: float = INF
	## The one it has had once more, on its way through the air.
	var thrown: EnforcerThrown
	## The pieces of the glass: whom the last lot reached, and when.
	var under: Reached
	var fell: float = INF
	## Those of its side that a stick is tapped for, and since when.
	var tapped: Reached
	var taps: float = INF


const ID: StringName = &"into_the_boards"
const PINNED: StringName = &"pinned"
const BROKEN_PANE: StringName = &"broken_pane"
const FINISH: StringName = &"finish_your_check"
const BIG_HIT: StringName = &"big_hit"
const CHECK: StringName = &"check"
## Seconds of its run at them, and of a fast one; how far it draws back before it; and how far its
## shoulder is before its middle.
const RUNS_IN: float = 0.2
const RUNS_IN_FAST: float = 0.13
const DRAWS_BACK: float = 5.0
const SHOULDER: float = 9.0
## How far it leans, drawn back, into them, and as it glides backwards; and how it holds its arm and
## its stick with its shoulder down, and as it glides.
const LEANS_BACK: float = -0.16
const LEANS_IN: float = 0.32
const GLIDES: float = -0.12
const HOLDS_IN := Vector2(-0.6, -1.0)
const HOLDS_LOOSE := Vector2(-0.3, -0.35)
## The seconds it leans on them as the glass stops them; how far it comes back off it, and in what
## time; and the seconds of its way home.
const PRESSES: float = 0.07
const GIVES: float = 9.0
const GIVES_FOR: float = 0.16
const HOME_FOR: float = 0.42
## Finish Your Check, in seconds before that blow: it is at the glass, it has turned, it lunges. How
## far off the glass its middle is then, how far it carries on through the one it takes, and how
## that one is thrown.
const AT_GLASS: float = 0.36
const TURNED: float = 0.3
const LUNGES: float = 0.1
const OFF_GLASS: float = 9.0
const CARRIES: float = 14.0
const CARRIES_FOR: float = 0.1
const TAKEN_UP: float = 13.0
const TAKEN_ASIDE: float = 20.0
const TAKEN_FOR: float = 0.38
## They are flat against the glass for so long after the second blow, unless they are pinned.
const FLAT_FOR: float = 0.36
## How hard the glass is struck, and by a fast one.
const HARD: float = 1.6
const HARD_FAST: float = 2.3
## Seconds the glass stands on after the last that has to do with it, and the least from the fight's
## end.
const STANDS_ON: float = 0.5
const ENDS_IN: float = 0.12
## What is seen of a blow on each of them, in seconds; and lines that go on the way it went.
const KNOCK: float = 0.15
const KNOCKS: Array[float] = [-0.55, 0.0, 0.55]
const SPLASHES: Array[float] = [-1.0, -0.4, 0.4, 1.0]
const JOLT: float = 0.2
const JOLTS: float = 5.0
## Chips off its skates in a second, and off the glass, from low and from high up.
const CHIPS: float = 45.0
const CHIPS_LOW: int = 12
const CHIPS_HIGH: int = 8
const WORD := Vector2(-48.0, -38.0)
const ICE_FROM: float = 8.0
## The snow of a fast stop: how many flakes, how long they fly and how fast they fall.
const FLAKES: int = 26
const FLIES: float = 0.42
const FLAKE_FALLS: float = 300.0
## A stick that is tapped: how often, the seconds from one tap to the next, and how high it is
## lifted between them; how tall it is, how long its blade, and how far before the feet.
const TAPS: int = 3
const TAP_EVERY: float = 0.18
const TAP_LIFTS: float = 5.0
const TAP_TALL: int = 13
const TAP_BLADE: int = 4
const TAP_AHEAD: float = 9.0

# --- What it is told ----------------------------------------------------------------


func started(event: SimEvent, ability: AbilityDef) -> void:
	_begin(wind_up(CHECK, event, ability), ability)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = use(CHECK, event, STANDS_ON)
	if drawer.shape_of(act) == null:
		_begin(act, ability)
	act.life = INF


## The shoulder's first blow, at each of them.
func struck(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(CHECK, event.source_id)
	if act != null and act.life == INF:
		var check := drawer.shape_of(act) as Check
		check.hit.ids.append(event.target_id)
		check.hit.at.append(drawer.middle_of(event.target_id))


## One whose use the game skipped finds nothing: they are at the glass by then.
func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(CHECK, event.source_id)
	if act == null:
		act = drawer.begin(CHECK, event, INF)
		act.age = age_of_use(event, effect)
		_begin(act, drawer.world().class_drawers.held_by(event.source_id, ID))
		(drawer.shape_of(act) as Check).glass.rose = -INF
	var check := drawer.shape_of(act) as Check
	if not check.set_out:
		_line_up(act, check)
	match augment:
		ID when effect.does == AbilityEffect.Does.DAMAGE:
			_crunch(act, check)
		PINNED:
			for i: int in drawer.reached_count():
				var one: EnforcerLine.One = check.line.one_of(drawer.reached(i))
				if one != null:
					one.comes_off = act.age + effect.seconds - EnforcerLine.SLIDES
		BROKEN_PANE:
			check.under = those_reached()
			check.fell = act.age
		FINISH:
			_finish(act, check)
		BIG_HIT:
			check.tapped = those_reached()
			check.taps = act.age


## One of them can move again before its time: it is off the glass.
func status_ended(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.STUNNED:
		return
	for act: ClassDrawer.Act in drawer.acts():
		if act.look != CHECK or act.source != event.source_id:
			continue
		var one: EnforcerLine.One = (drawer.shape_of(act) as Check).line.one_of(event.target_id)
		if one != null and not has_status(event.target_id, AbilityEffect.Status.STUNNED):
			one.comes_off = minf(one.comes_off, act.age)


## The fight is over: what has been struck is seen through, and the glass goes.
func ending(act: ClassDrawer.Act) -> void:
	var check := drawer.shape_of(act) as Check
	var done: float = act.age + ENDS_IN
	if check.crunched < INF:
		done = maxf(done, check.crunched + EnforcerGlass.SHAKES)
	if check.fell < INF:
		done = maxf(done, check.fell + KNOCK)
	check.glass.goes = minf(check.glass.goes, done)
	if check.crunched == INF:
		check.line.ones.clear()
	if check.glass is EnforcerPane:
		_leave_the_rest(check.glass as EnforcerPane, act.age)
	if check.taps == INF:
		check.tapped = null
	act.life = check.glass.goes + EnforcerGlass.SINKS


## The lots of [param pane] that are to come down on somebody after [param now] stay up.
static func _leave_the_rest(pane: EnforcerPane, now: float) -> void:
	var down := PackedFloat32Array()
	for lot: float in pane.lots:
		down.append(lot if lot <= now + EnforcerPane.FALLS * 0.5 else INF)
	pane.lots = down


# --- What it comes to ---------------------------------------------------------------


## What [param act] shows of a use of [param ability], from its wind-up on: the glass at the end of
## the room.
func _begin(act: ClassDrawer.Act, ability: AbilityDef) -> void:
	var check := Check.new()
	drawer.keep(act, check)
	check.held = ability
	check.hit = Reached.new()
	check.fast = ability.effects[0].multiplier > Content.ability(ID).effects[0].multiplier
	check.line.way = act.facing
	check.line.stops = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE).delay
	check.ahead = feet_of(act).x * act.facing
	var falls: AbilityEffect = DrawerEffects.added_by(ability, BROKEN_PANE)
	check.glass = EnforcerGlass.new() if falls == null else EnforcerPane.new()
	if falls != null:
		var pane := check.glass as EnforcerPane
		for i: int in falls.repeats:
			pane.lots.append(falls.delay + i * falls.every)
		pane.cracks = check.line.stops
	var more: AbilityEffect = DrawerEffects.added_by(ability, FINISH)
	if more != null:
		check.again = more.delay
	check.glass.way = act.facing
	check.glass.row = drawer.floor_row()
	check.glass.x = _end_of_room(act)
	check.glass.rose = act.age


## The column of the glass, at the end of the room: before it each of them has room to stand where
## the shove leaves its fighter, side by side from the wall on.
func _end_of_room(act: ClassDrawer.Act) -> float:
	var way: float = act.facing
	var room: LabyrinthChamber = drawer.world().simulation.expedition.chamber()
	if room == null:
		return end_of_rink(act)
	var columns: Vector2i = room.floor_columns()
	var last: float = float(columns.y if way > 0.0 else columns.x) * World.TILE * way
	var past: float = 0.0
	for monster: Combatant in _monsters():
		if not _is_in_it(monster):
			continue
		var before: int = 0
		for other: Combatant in _monsters():
			before += int(_is_in_it(other) and other.x * way > monster.x * way)
		past = maxf(past, _half_of(monster.id) - before * Battle.MIN_SPACING * World.TILE)
	return roundf(last + past) * way


## The enemies of the fight, the fallen among them; none between fights.
func _monsters() -> Array[Combatant]:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null:
		return []
	return battle.monsters


func _is_in_it(monster: Combatant) -> bool:
	return monster.is_alive() and drawer.standing(monster.id)


## Half the width that enemy [param id] takes up in the line.
func _half_of(id: int) -> float:
	var half: float = SpriteBounds.half_width(drawer.world().character(id))
	return half if drawer.world().guardians.has(id) else minf(half, EnforcerLine.WIDEST)


## Those who stand after the first blow are in line, the ones before the Enforcer.
func _line_up(act: ClassDrawer.Act, check: Check) -> void:
	check.set_out = true
	for monster: Combatant in _monsters():
		if not _is_in_it(monster):
			continue
		var sprite: CharacterSprite = drawer.world().character(monster.id)
		if (sprite.position.x - act.from.x) * act.facing < 0.0:
			continue
		var tall: float = SpriteBounds.body_rect(sprite).size.y
		var heavy: bool = drawer.world().guardians.has(monster.id)
		check.line.take(monster.id, sprite.position.x, _half_of(monster.id), tall, heavy)
	check.line.seat_at(check.glass.x)
	for one: EnforcerLine.One in check.line.ones:
		one.comes_off = check.line.stops + FLAT_FOR
	if act.age > check.line.stops:
		check.line.ones.clear()  # they have been at the glass


## The glass stops them.
func _crunch(act: ClassDrawer.Act, check: Check) -> void:
	check.crushed = those_reached()
	check.crunched = act.age
	var hard: float = HARD_FAST if check.fast else HARD
	check.glass.strike(act.age, hard)
	var way: float = act.facing
	var foot := Vector2(check.glass.x - way, drawer.floor_row() - 10.0)
	EnforcerIce.chip(drawer, foot, CHIPS_LOW, -way, tone())
	EnforcerIce.chip(drawer, foot - Vector2(0.0, 16.0), CHIPS_HIGH, -way, tone())
	var over := Vector2(check.glass.x + WORD.x * way, drawer.floor_row() + WORD.y)
	SmallWord.say(drawer.world(), "CRUNCH", over, act.source)


## The nearest of them is thrown the way the Enforcer goes home.
func _finish(act: ClassDrawer.Act, check: Check) -> void:
	check.takes = drawer.reached(0)
	check.took = act.age
	var one: EnforcerLine.One = check.line.one_of(check.takes)
	if one != null:
		one.comes_off = minf(one.comes_off, act.age)
	check.thrown = EnforcerThrown.new(act.age, TAKEN_FOR, TAKEN_UP)


# --- As it goes on ------------------------------------------------------------------


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var check := drawer.shape_of(act) as Check
	if act.life != SLACK and act.age >= 0.0 and not check.set_out:
		_line_up(act, check)
	var way: float = act.facing
	if act.age < check.glass.goes:
		drawer.ask_ice(feet_of(act).x + ICE_FROM * way, check.glass.x)
	_see_where_they_stand(act, check, delta)
	_glide(act, check)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null and check.is_out:
		skate(act, sprite, check.ahead * way, check.leans, check.holds, check.turned)
		_shed(act, check, delta)
	_place_them(act, check)
	_see_off(act, check)


## Where the Enforcer is by now: drawn back, on its way at them, behind them, off the glass and
## home.
func _glide(act: ClassDrawer.Act, check: Check) -> void:
	var now: float = act.age
	var home: float = feet_of(act).x * act.facing
	check.holds = HOLDS_IN
	check.turned = false
	if now < 0.0 or check.line.ones.is_empty():
		_run_in(act, check, home)
		return
	var stops: float = check.line.stops
	if now < stops:
		check.ahead = check.line.near_side(now) - SHOULDER
		check.leans = LEANS_IN
		return
	var at_glass: float = check.line.near_side(stops) - SHOULDER
	if check.again < INF:
		_go_round(act, check, home, at_glass)
		return
	_go_home(check, now - stops, at_glass, home)


## Its run at the nearest of them, and past where they were if its first blow left nobody.
func _run_in(act: ClassDrawer.Act, check: Check, home: float) -> void:
	var now: float = act.age
	var begins: float = -(RUNS_IN_FAST if check.fast else RUNS_IN)
	var back: float = home - DRAWS_BACK
	if now < begins:
		var drawn: float = DrawerMath.ease_out(clampf(1.0 - (begins - now) / 0.1, 0.0, 1.0))
		check.ahead = lerpf(home, back, drawn)
		check.leans = LEANS_BACK * drawn
		return
	if now < 0.0:
		var share: float = 1.0 - now / begins
		check.ahead = lerpf(back, _first_side(act) - SHOULDER, pow(share, 1.6))
		check.leans = lerpf(LEANS_BACK, LEANS_IN, minf(share * 3.0, 1.0))
		return
	_go_home(check, now, _first_side(act) - SHOULDER, home)


## [param stopped] seconds ago it stopped at [param at]: it comes back off that, and glides home
## backwards.
func _go_home(check: Check, stopped: float, at: float, home: float) -> void:
	var since: float = stopped - PRESSES
	var share: float = smoothstep(0.0, 1.0, (since - GIVES_FOR) / HOME_FOR)
	check.ahead = lerpf(_off(at, since), home, share)
	check.leans = GLIDES * (1.0 - share)
	if since <= 0.0:
		check.leans = LEANS_IN
	else:
		check.holds = HOLDS_LOOSE
	check.is_out = since < GIVES_FOR + HOME_FOR


## Where it is [param since] it began to come back off what stopped it at [param at].
static func _off(at: float, since: float) -> float:
	return at - GIVES * DrawerMath.ease_out(clampf(since / GIVES_FOR, 0.0, 1.0))


## Finish Your Check: off the glass, past them and to it again, round, and home with the nearest on
## its other shoulder.
func _go_round(act: ClassDrawer.Act, check: Check, home: float, at: float) -> void:
	var now: float = act.age
	var stops: float = check.line.stops
	var glass: float = check.glass.x * act.facing - OFF_GLASS
	var there: float = check.again - AT_GLASS
	if now < there:
		var since: float = now - stops - PRESSES
		var past: float = smoothstep(GIVES_FOR, there - stops - PRESSES, since)
		check.ahead = lerpf(_off(at, since), glass, past)
		check.leans = lerpf(GLIDES, 0.1, past) if since > 0.0 else LEANS_IN
		check.holds = HOLDS_LOOSE if since > 0.0 else HOLDS_IN
		return
	check.turned = now >= check.again - TURNED
	check.holds = HOLDS_IN
	var lunges: float = check.again - LUNGES
	if now < lunges:
		check.ahead = glass
		check.leans = LEANS_BACK * (1.0 if check.turned else -0.5)
		return
	if now < check.again:
		_find_nearest(act, check)
	var through: float = _far_side(act, check, glass) + SHOULDER
	var share: float = clampf((now - lunges) / LUNGES, 0.0, 1.0)
	check.ahead = lerpf(glass, minf(through, glass), share * share)
	check.leans = lerpf(LEANS_BACK, LEANS_IN, share)
	if now < check.again:
		return
	var carried: float = minf((now - check.again) / CARRIES_FOR, 1.0)
	var back: float = smoothstep(0.0, 1.0, (now - check.again - CARRIES_FOR) / HOME_FOR)
	check.ahead = lerpf(check.ahead - CARRIES * carried, home, back)
	check.leans = lerpf(LEANS_IN, 0.1, back)
	check.is_out = back < 1.0


## Whom the last blow would find now.
func _find_nearest(act: ClassDrawer.Act, check: Check) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var user: Combatant = battle.combatant(act.source) if battle != null else null
	if user == null:
		return
	var effect: AbilityEffect = DrawerEffects.added_by(check.held, FINISH)
	var found: Combatant = BattleAbilities.one_found(battle, user, effect, null)
	check.takes = found.id if found != null else -1


## The side of the one it takes that is towards the glass; [param otherwise] with none.
func _far_side(act: ClassDrawer.Act, check: Check, otherwise: float) -> float:
	var sprite: CharacterSprite = drawer.world().character(check.takes)
	if sprite == null:
		return otherwise - SHOULDER
	var one: EnforcerLine.One = check.line.one_of(check.takes)
	var now: float = minf(act.age, check.again)
	if one != null and EnforcerLine.has(one, now):
		return check.line.place(one, now) + one.half
	return sprite.position.x * act.facing + SpriteBounds.half_width(sprite)


## The near side of the nearest of them, or where it aimed with none.
func _first_side(act: ClassDrawer.Act) -> float:
	var nearest: float = INF
	for monster: Combatant in _monsters():
		if _is_in_it(monster):
			var at: float = drawer.world().character(monster.id).position.x * act.facing
			nearest = minf(nearest, at - _half_of(monster.id))
	return nearest if nearest < INF else act.at.x * act.facing - SHOULDER


## Notes where the world is about to have each of their fighters.
func _see_where_they_stand(act: ClassDrawer.Act, check: Check, delta: float) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	for one: EnforcerLine.One in check.line.ones:
		var fighter: Combatant = battle.combatant(one.id) if battle != null else null
		var sprite: CharacterSprite = drawer.world().character(one.id)
		if fighter != null and sprite != null:
			var to := Vector2(fighter.x * World.TILE, sprite.position.y)
			one.stands = LadderRoute.step(sprite.position, to, delta, false).x * act.facing


## Has each of them drawn where the shoulder and the glass have it.
func _place_them(act: ClassDrawer.Act, check: Check) -> void:
	var now: float = act.age
	var way: float = act.facing
	if now < 0.0 or drawer.world().simulation.expedition.battle == null:
		return
	for one: EnforcerLine.One in check.line.ones:
		var thrown: EnforcerThrown = check.thrown if one.id == check.takes else null
		if not drawer.standing(one.id) or not (EnforcerLine.has(one, now) or thrown != null):
			continue
		var sprite: CharacterSprite = drawer.world().character(one.id)
		var flat: float = check.line.flat(one, now)
		var off: float = (check.line.place(one, now) - one.stands) * way
		var by := Vector2(off, -check.line.height(one, now))
		if flat > 0.0:
			by.y += drawer.hover_of(one.id) * flat
			sprite.loans.squeeze(EnforcerLine.share_of(one, flat))
		var up: float = JOLTS * there_and_back(now / JOLT)
		var turned: float = check.line.lean(one, now)
		var aside: float = 0.0
		if thrown != null:
			up = thrown.height(now)
			aside = -way * TAKEN_ASIDE * there_and_back(thrown.share(now))
		EnforcerThrown.throw_up(drawer, one.id, up, aside, turned, by)


## What flies off its skates.
func _shed(act: ClassDrawer.Act, check: Check, delta: float) -> void:
	var runs: bool = act.age > -RUNS_IN_FAST and act.age < check.line.stops
	if runs and drawer.rng().randf() < CHIPS * delta:
		var heels := Vector2(check.ahead * act.facing, drawer.floor_row() - 1.0)
		EnforcerIce.chip(drawer, heels, 1, -act.facing, tone())


## Lets go of the glass once nobody needs it, and of the act once it is gone.
func _see_off(act: ClassDrawer.Act, check: Check) -> void:
	if act.life != INF:
		return
	var last: float = check.line.stops
	for one: EnforcerLine.One in check.line.ones:
		if drawer.standing(one.id):
			last = maxf(last, one.comes_off + EnforcerLine.SLIDES)
	if check.again < INF:
		last = maxf(last, check.again)
	if check.glass is EnforcerPane:
		last = maxf(last, (check.glass as EnforcerPane).lots[-1])
	check.glass.goes = last + STANDS_ON - EnforcerLine.SLIDES
	var ends: float = maxf(check.glass.goes + EnforcerGlass.SINKS, last)
	if check.taps < INF:
		ends = maxf(ends, check.taps + TAPS * TAP_EVERY)
	if act.age > ends and not check.is_out:
		act.life = 0.0


# --- What is seen of it -------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	(drawer.shape_of(act) as Check).glass.paint(canvas, act.age, tone())


func draw(act: ClassDrawer.Act) -> void:
	var check := drawer.shape_of(act) as Check
	var now: float = act.age
	var way: float = act.facing
	if check.fast:
		if drawer.figures.of(act) != null and check.is_out:
			_draw_pace(act, check)
		_draw_snow(act, check)
	_draw_hits(check.hit, now, way)
	if check.crushed != null:
		_draw_crush(act, check)
	if check.took < INF:
		_draw_knock(_middle_of(act, check, check.takes), now - check.took, -way, 1.6)
	if check.glass is EnforcerPane and (check.glass as EnforcerPane).falls(now):
		(check.glass as EnforcerPane).paint_pieces(drawer, now, tone(), _heads(act, check))
	if check.under != null:
		_draw_splashes(act, check)
	if check.tapped != null:
		for i: int in check.tapped.ids.size():
			_draw_tap(act, check, check.tapped.ids[i], now - check.taps)


## Lines at each of [param those], [param since] they were struck, going on [param way].
func _draw_hits(those: Reached, since: float, way: float) -> void:
	for i: int in those.ids.size():
		_draw_knock(struck_at(those, i), since, way, 1.2)


func _draw_knock(at: Vector2, since: float, way: float, how_hard: float) -> void:
	var share: float = since / KNOCK
	if share < 0.0 or share >= 1.0:
		return
	var lit: Color = tone().hot if share < 0.5 else lines.colour
	for aside: float in KNOCKS:
		var along := Vector2(way * cos(aside), sin(aside)) * how_hard
		drawer.line(at + along * (3.0 + 7.0 * share), at + along * (7.0 + 6.0 * share), lit)


## The glass stops them: light shoots up out of each of them.
func _draw_crush(act: ClassDrawer.Act, check: Check) -> void:
	var share: float = (act.age - check.crunched) / KNOCK
	if share >= 1.0:
		return
	var lit: Color = Color.WHITE if share < 0.4 else tone().hot
	for i: int in check.crushed.ids.size():
		var box: Rect2 = _box_of(act, check, check.crushed.ids[i])
		if box.size == Vector2.ZERO:
			box = Rect2(check.crushed.at[i] - Vector2(3.0, 8.0), Vector2(6.0, 16.0))
		var head := Vector2(box.get_center().x, box.position.y)
		for aside: float in KNOCKS:
			var along: Vector2 = Vector2.UP.rotated(aside)
			drawer.line(head + along * (2.0 + 8.0 * share), head + along * (7.0 + 6.0 * share), lit)


## Snow that its skates throw before it as the glass stops them all.
func _draw_snow(act: ClassDrawer.Act, check: Check) -> void:
	var since: float = act.age - check.line.stops
	if since < 0.0 or since >= FLIES or check.line.ones.is_empty():
		return
	var from: float = check.line.near_side(check.line.stops) - SHOULDER
	var row: float = drawer.floor_row() - 1.0
	for i: int in FLAKES:
		var fast: float = 15.0 + 75.0 * chance(act.salt, i)
		var up: float = 25.0 + 85.0 * chance(act.salt, i + FLAKES)
		var high: float = up * since - 0.5 * FLAKE_FALLS * since * since
		if high >= 0.0:
			var x: float = (from - 4.0 + fast * since * 1.3) * act.facing
			drawer.px(Vector2(x, row - high), tone().hot if i % 3 != 0 else tone().colour)


func _draw_pace(act: ClassDrawer.Act, check: Check) -> void:
	var at := Vector2(check.ahead * act.facing, drawer.floor_row() - 1.0)
	var now: float = act.age
	if now > -RUNS_IN_FAST and now < check.line.stops:
		var how: float = clampf((now + RUNS_IN_FAST) / RUNS_IN_FAST, 0.0, 1.0)
		draw_speed(at, act.facing, how, now)
	elif now > check.again - LUNGES and now < check.again + CARRIES_FOR + HOME_FOR * 0.6:
		draw_speed(at, -act.facing, 0.8, now)


## A star of light where pieces of the glass have come down on each of them.
func _draw_splashes(act: ClassDrawer.Act, check: Check) -> void:
	var share: float = (act.age - check.fell) / KNOCK
	if share < 0.0 or share >= 1.0:
		return
	for i: int in check.under.ids.size():
		var box: Rect2 = _box_of(act, check, check.under.ids[i])
		var at: Vector2 = check.under.at[i]
		if box.size != Vector2.ZERO:
			at = Vector2(box.get_center().x, box.position.y + 2.0)
		for aside: float in SPLASHES:
			var along: Vector2 = Vector2.UP.rotated(aside)
			var lit: Color = tone().hot if share < 0.6 else lines.colour
			drawer.line(at + along * (2.0 + 5.0 * share), at + along * (4.0 + 5.0 * share), lit)


## A stick beside the feet of [param id], [param since] it was tapped on the ice first.
func _draw_tap(act: ClassDrawer.Act, check: Check, id: int, since: float) -> void:
	if since < 0.0 or since >= TAPS * TAP_EVERY or not drawer.standing(id):
		return
	var sprite: CharacterSprite = drawer.world().character(id)
	var x: float = sprite.position.x
	if id == act.source and check.is_out and drawer.figures.of(act) != null:
		x = check.ahead * act.facing
	var way: float = sprite.seat.facing
	var beat: float = fposmod(since, TAP_EVERY) / TAP_EVERY
	var up: float = roundf(TAP_LIFTS * there_and_back(beat))
	var foot := Vector2(roundf(x + TAP_AHEAD * way), sprite.position.y - 1.0 - up)
	drawer.line(foot - Vector2(0.0, 1.0), foot - Vector2(way * 4.0, TAP_TALL), lines.colour)
	drawer.line(foot, foot + Vector2(way * TAP_BLADE, 0.0), tone().hot)
	if beat < 0.4:
		var out: float = 3.0 + 8.0 * beat
		var ice := Vector2(foot.x + way * TAP_BLADE * 0.5, sprite.position.y)
		drawer.line(ice - Vector2(out, 0.0), ice + Vector2(out, 0.0), tone().colour)
		for side: float in [-1.0, 1.0]:
			var off := Vector2(side * (out + 1.0), -2.0 - 4.0 * beat)
			drawer.line(ice + off, ice + off + Vector2(side * 2.0, -2.0), tone().hot)


## The box that [param id] is drawn in now; empty for one that isn't shown or has fallen.
func _box_of(act: ClassDrawer.Act, check: Check, id: int) -> Rect2:
	if not drawer.standing(id):
		return Rect2()
	var sprite: CharacterSprite = drawer.world().character(id)
	var box: Rect2 = SpriteBounds.body_rect(sprite)
	var one: EnforcerLine.One = check.line.one_of(id)
	if one == null or not EnforcerLine.has(one, act.age):
		return box
	var flat: float = check.line.flat(one, act.age)
	var size: Vector2 = box.size * EnforcerLine.share_of(one, flat)
	var middle: float = check.line.place(one, act.age) * act.facing
	var foot: float = drawer.floor_row() - check.line.height(one, act.age)
	return Rect2(Vector2(middle - size.x * 0.5, foot - size.y), size)


func _middle_of(act: ClassDrawer.Act, check: Check, id: int) -> Vector2:
	var box: Rect2 = _box_of(act, check, id)
	return box.get_center() if box.size != Vector2.ZERO else drawer.middle_of(id)


## The heads of all who stand, for the pieces of the glass to come down on.
func _heads(act: ClassDrawer.Act, check: Check) -> PackedVector2Array:
	var heads := PackedVector2Array()
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for monster: Combatant in battle.monsters:
			var box: Rect2 = _box_of(act, check, monster.id)
			if box.size != Vector2.ZERO:
				heads.append(Vector2(box.get_center().x, box.position.y))
	return heads
