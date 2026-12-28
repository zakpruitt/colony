class_name ClockmakerTurnItBack
extends ClockmakerLook
## Turn It Back. While it winds up, the Clockmaker swings the watch backwards on its chain, and a
## clock face opens behind the ally, its hands running backwards. The enemy that struck the ally
## last goes to it once more and is pulled back past its place, by rings round its waist, and the
## number of its blow goes along ("pulling"): the blow lands on it at the use. The face runs on a
## little and breaks up ("turned").
##
## Further Back: the hands go round once more, and the enemy of the blow before is pulled back too.
## Haven't We Met: the enemy steps forward again, stops, wonders, and is pulled back; the hands go
## as it does. Much Younger: the face shrinks, and the enemy is smaller for as long as it is
## weakened. Good Morning: the face is an alarm clock's, and a small one stands at whoever gets up
## ("morning"). Old Scars: cracks open on the face, and a line on the enemy with every second it
## bleeds ("worn").


## One enemy that goes nearer the ally and is pulled back, by the rings, as a blow lands on it. Its
## times are ages of the act that shows it.
class Pull:
	extends RefCounted
	var who: int = -1
	## The blow undone, whose number goes along, or null.
	var blow: Blow = null
	## When it begins to go, when the rings have it, and when the blow lands.
	var begins: float = 0.0
	var caught: float = 0.0
	var lands: float = 0.0
	## When it was let go before that, as another has struck the ally since.
	var let_go: float = INF
	## How many pixels nearer it goes at most; as near as it can, unless it only steps.
	var far: float = GOES


## What one use holds. Times are seconds after the use.
class Turning:
	extends RefCounted
	var pulls: Array[Pull] = []
	## Those they pull, each once.
	var pulled: Array[int] = []
	## The one whose blow the use undoes.
	var first: Pull = null
	## Which side of the ally its striker is on, and so the face.
	var side: float = 1.0
	## When Further Back and Haven't We Met land; never without.
	var further: float = INF
	var meets: float = INF
	## Who steps forward again, or -1 for nobody, and whether it has wondered.
	var met: int = -1
	var wonders: bool = false
	var younger: bool = false
	var alarm: bool = false
	var cracked: bool = false
	## The age the face begins to go at.
	var closes: float = INF
	## Who a blow has landed on, and the ages they did.
	var struck: Array[int] = []
	var struck_at := PackedFloat32Array()

	func add(pull: Pull) -> void:
		pulls.append(pull)
		if not pulled.has(pull.who):
			pulled.append(pull.who)


## What the enemy that was turned back has for a while.
class Worn:
	extends RefCounted
	var scars: bool = false
	## The seconds it is smaller for.
	var younger: float = 0.0


const ID: StringName = &"turn_it_back"
const FURTHER_BACK: StringName = &"further_back"
const HAVENT_WE_MET: StringName = &"havent_we_met"
const MUCH_YOUNGER: StringName = &"much_younger"
const GOOD_MORNING: StringName = &"good_morning"
const OLD_SCARS: StringName = &"old_scars"
## The face behind the ally: its size, that of a younger one, how far it stands to the enemy's side
## and over the feet, and the seconds it takes to open.
const SIZE: int = 27
const YOUNG_SIZE: int = 20
const ASIDE: float = 12.0
const UP: float = 34.0
const OPENS: float = 0.2
## Where the hands stand at first, as shares of the round; how far the long one goes back as it
## winds up, and after the use, in how many seconds; and in Further Back.
const LONG_FROM: float = 0.12
const SHORT_FROM: float = 0.35
const BACK_WINDING: float = 1.0
const BACK_AFTER: float = 0.5
const RUNS_ON: float = 0.4
const BACK_FURTHER: float = 1.0
## Seconds before its blow that an enemy goes to the ally, and that the rings pull it back; how many
## pixels it goes at most and how near the ally at most, how far past its place it is pulled, and
## the seconds it takes to stand there again.
const COMES: float = 0.3
const PULLS: float = 0.18
const GOES: float = 18.0
const NEAR: float = 9.0
const PAST: float = 8.0
const STANDS_IN: float = 0.2
## The rings round its waist: how many, the seconds each is behind the one before, and their width
## and height as shares of the enemy's height, with the least and the most half a width.
const RINGS: int = 3
const LAGS: float = 0.045
const RING_WIDE: float = 0.42
const RING_TALL: float = 0.4
const RING_LEAST: float = 8.0
const RING_MOST: float = 18.0
## Haven't We Met: seconds before its blow that the enemy steps forward, has stopped, and is pulled
## back; how far it steps, how far over its head it wonders, and how far the hands go with it and
## back.
const STEPS: float = 0.45
const STOPS: float = 0.3
const GOES_BACK: float = 0.16
const STEP: float = 8.0
const WORD_UP: float = 10.0
const HANDS_STEP: float = 0.12
const HANDS_BACK: float = 0.6
## The watch on its chain: rounds a second, how far out it is, and how long after the use it is out.
const SWINGS: float = 3.2
const CHAIN: float = 11.0
const SWINGS_ON: float = 0.35
## The number that goes from the ally to the enemy: how far over their heads, and the budget of the
## pool it is held under.
const NUMBER_UP: float = 12.0
const NUMBERS: StringName = &"clockmaker_number"
## Seconds the mark of a blow that has landed is seen, and its size at first and at last.
const LANDS: float = 0.28
const LANDS_FROM: float = 12.0
const LANDS_TO: float = 3.0
## The face at an ally that gets up: its size, so that its rim shows on either side of the light it
## gets up in, how far over the feet, and its seconds.
const MORNING_SIZE: int = 16
const MORNING_UP: float = 19.0
const MORNING: float = 0.7
## Much Younger: an enemy's size while it is smaller, and the seconds it takes to come to it and
## back.
const YOUNGER: float = 0.8
const AGES_IN: float = 0.25
## The scars, each its middle from the enemy's and half its length, in shares of the enemy's height;
## and the seconds from one to the next.
const SCARS: Array[Vector4] = [
	Vector4(-0.12, -0.08, 0.13, 0.1),
	Vector4(0.15, 0.08, -0.14, 0.07),
	Vector4(0.0, 0.18, 0.15, -0.03),
	Vector4(-0.18, 0.12, 0.05, 0.13),
	Vector4(0.13, -0.16, 0.11, 0.11),
]
const SCARS_APART: float = 1.0
const SCAR_OPENS: float = 0.15


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"pulling", event, ability.windup + 0.1)
	drawer.keep(act, _read(ability))
	drawer.figures.take(act)
	_watch_the_ally(act)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var turning: Turning = _read(ability)
	var last: float = RUNS_ON
	for later: float in [turning.further, turning.meets]:
		last = maxf(last, later if later < INF else 0.0)
	turning.closes = last + LANDS
	var act: ClassDrawer.Act = drawer.begin(&"turned", event, turning.closes + CLOSES)
	drawer.keep(act, turning)
	drawer.figures.take(act)
	var pulling: ClassDrawer.Act = drawer.find(&"pulling", event.source_id)
	if pulling != null:
		_go_on(turning, pulling)
	click(act)
	_begin_what_comes_later(act, turning)


## What was drawn as the ability wound up goes on in [param turning], whose act's age begins now.
func _go_on(turning: Turning, pulling: ClassDrawer.Act) -> void:
	var wound: Turning = drawer.shape_of(pulling) as Turning
	pulling.life = pulling.age
	turning.side = wound.side
	turning.first = wound.first
	for pull: Pull in wound.pulls:
		pull.begins -= pull.lands
		pull.caught -= pull.lands
		pull.let_go -= pull.lands
		pull.lands = 0.0
		turning.add(pull)


## Whom the use is still to strike is settled as it is used ([BattleAbilities.Past]): the one who
## feels the blow before, and the one that is met again. One that has just fallen is neither.
func _begin_what_comes_later(act: ClassDrawer.Act, turning: Turning) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null:
		return
	for echo: BattleEchoes.Echo in battle.echoes:
		if echo.user.id != act.source or echo.ability.id != ID:
			continue
		var effect: AbilityEffect = echo.ability.effects[echo.index]
		if effect.lands == AbilityEffect.Lands.ITS_STRIKER and echo.target.is_alive():
			_meet_again(act, turning, echo.target.id)
		elif effect.does == AbilityEffect.Does.UNDO:
			for undone: BattleAbilities.Undone in echo.undone[0] as Array[BattleAbilities.Undone]:
				if undone.felt_by != null and undone.felt_by.is_alive():
					var pull: Pull = _pull(act, undone.felt_by.id, turning.further)
					_carry_number(act, pull, undone.blow)


## Haven't We Met has [param who] step forward again, and be pulled back.
func _meet_again(act: ClassDrawer.Act, turning: Turning, who: int) -> void:
	turning.met = who
	var again: Pull = _pull(act, who, turning.meets)
	again.begins = turning.meets - STEPS
	again.caught = turning.meets - GOES_BACK
	again.far = STEP


## The blow that will be undone is the last on the ally as the ability lands. One may still come
## while it winds up, and whoever dealt it may fall: from then on another enemy goes to the ally.
func _watch_the_ally(act: ClassDrawer.Act) -> void:
	var turning: Turning = drawer.shape_of(act) as Turning
	var battle: Battle = drawer.world().simulation.expedition.battle
	var ally: Combatant = battle.combatant(act.target) if battle != null else null
	if ally == null or ally.memory.hurts.is_empty():
		return
	var last: Blow = ally.memory.hurts[-1]
	var who: int = last.source_id if drawer.standing(last.source_id) else nearest_to(act.source)
	var first: Pull = turning.first
	if who < 0 or (first != null and first.blow == last and first.who == who):
		return
	if first == null:
		var apart: float = feet_of(who).x - feet_of(act.target).x
		turning.side = signf(apart) if apart != 0.0 else 1.0
	else:
		first.let_go = act.age
	turning.first = _pull(act, who, act.life - 0.1)
	_carry_number(act, turning.first, last)


## Enemy [param who] goes to the ally of [param act] and is pulled back as a blow lands on it, at
## the age of [param lands].
func _pull(act: ClassDrawer.Act, who: int, lands: float) -> Pull:
	var turning: Turning = drawer.shape_of(act) as Turning
	var pull := Pull.new()
	pull.who = who
	pull.begins = maxf(lands - COMES, minf(act.age, lands))
	pull.caught = maxf(lands - PULLS, lerpf(pull.begins, lands, 0.4))
	pull.lands = lands
	turning.add(pull)
	return pull


## How many pixels to the right of where it stands enemy [param who] is drawn at [param age] of
## [param act].
func _aside(act: ClassDrawer.Act, turning: Turning, who: int, age: float) -> float:
	var apart: float = feet_of(act.target, act.at).x - feet_of(who).x
	var room: float = maxf(absf(apart) - NEAR, 0.0)
	var nearer: float = 0.0
	for pull: Pull in turning.pulls:
		if pull.who == who:
			nearer += _nearer(pull, minf(pull.far, room), age)
	return nearer * (signf(apart) if apart != 0.0 else facing_of(who))


## How many pixels nearer the ally than it stands [param pull] has its enemy at [param age], which
## goes [param far] at most.
static func _nearer(pull: Pull, far: float, age: float) -> float:
	if age > pull.let_go:
		var back: float = DrawerMath.ease_out(minf((age - pull.let_go) / STANDS_IN, 1.0))
		return _nearer(pull, far, pull.let_go) * (1.0 - back)
	if age <= pull.begins:
		return 0.0
	if age < pull.caught:
		var going: float = minf(pull.caught - pull.begins, COMES - PULLS)
		return far * smoothstep(0.0, going, age - pull.begins)
	if age < pull.lands:
		var pulled: float = (age - pull.caught) / (pull.lands - pull.caught)
		return lerpf(far, -PAST, pulled * pulled)
	return -PAST * (1.0 - DrawerMath.ease_out(minf((age - pull.lands) / STANDS_IN, 1.0)))


## What [param ability], as its user holds it, does to the face and after the use.
func _read(ability: AbilityDef) -> Turning:
	var turning := Turning.new()
	var further: AbilityEffect = DrawerEffects.added_by(ability, FURTHER_BACK)
	turning.further = further.delay if further != null else INF
	var meets: AbilityEffect = DrawerEffects.added_by(ability, HAVENT_WE_MET)
	turning.meets = meets.delay if meets != null else INF
	turning.younger = DrawerEffects.added_by(ability, MUCH_YOUNGER) != null
	turning.alarm = DrawerEffects.added_by(ability, GOOD_MORNING) != null
	turning.cracked = DrawerEffects.added_by(ability, OLD_SCARS) != null
	return turning


## The number of [param blow] goes from over the ally to over the enemy of [param pull].
func _carry_number(act: ClassDrawer.Act, pull: Pull, blow: Blow) -> void:
	pull.blow = blow
	var number := FxText.new()
	number.name = "UndoneNumber"
	number.kind = &"undone"
	number.color = tone().colour
	number.scale_factor = CombatEffects.NUMBER_SCALE
	number.pops = false
	number.life = GamePace.real(pull.lands)
	number.text = str(blow.took)
	number.follow = _carry.bind(act, pull)
	number.visible = false
	drawer.world().fx.add(number, NUMBERS)


## Has [param number] go with [param pull] of [param act]; false, and it goes, once either is over
## or the enemy has fallen.
func _carry(number: FxText, act: ClassDrawer.Act, pull: Pull) -> bool:
	if act.age >= minf(pull.lands, pull.let_go) or not drawer._acts.has(act):
		return false
	if not drawer.standing(pull.who):
		return false
	number.visible = act.age >= pull.begins
	var share: float = smoothstep(pull.begins, pull.lands, act.age)
	var over: Vector2 = drawer.head_of(act.target).lerp(drawer.head_of(pull.who), share)
	number.set_anchor(over - Vector2(0.0, NUMBER_UP))
	return true


## The use undid a blow: it has landed on who dealt it.
func struck(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"turned", event.source_id)
	if act == null or event.kind != SimEvent.Kind.HIT:
		return
	var turning: Turning = drawer.shape_of(act) as Turning
	_land(act, event.target_id)
	if turning.first == null or turning.first.who != event.target_id:
		if turning.first != null:
			turning.first.let_go = 0.0
		turning.first = _pull(act, event.target_id, 0.0)


func landed(event: SimEvent, _effect: AbilityEffect, _augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"turned", event.source_id)
	if act == null:
		return
	for i: int in drawer.reached_count():
		if drawer.reached(i) >= Expedition.FIRST_MONSTER_ID:
			_land(act, drawer.reached(i))


func _land(act: ClassDrawer.Act, who: int) -> void:
	var turning: Turning = drawer.shape_of(act) as Turning
	turning.struck.append(who)
	turning.struck_at.append(act.age)


## The enemy is weakened, and so younger, or bleeds from its scars.
func status(event: SimEvent) -> void:
	var weakened: bool = event.status == AbilityEffect.Status.WEAKENED
	if not weakened and event.status != AbilityEffect.Status.BLEEDING:
		return
	var act: ClassDrawer.Act = drawer.find(&"worn", event.source_id)
	if act == null or act.target != event.target_id or act.age > 0.1:
		act = drawer.begin(&"worn", event, 0.0)
		drawer.keep(act, Worn.new())
	var lasts: float = _lasts(event)
	act.life = maxf(act.life, lasts)
	var worn: Worn = drawer.shape_of(act) as Worn
	if weakened:
		worn.younger = lasts
	else:
		worn.scars = true


## The seconds the status that [param event] tells of lasts.
func _lasts(event: SimEvent) -> float:
	for augment: AugmentDef in Content.ability(ID).augments:
		for effect: AbilityEffect in augment.adds:
			if effect.does == AbilityEffect.Does.STATUS and effect.status == event.status:
				return effect.seconds
	return 0.0


## One of the Clockmaker's allies gets up.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.REVIVED:
		return
	var act: ClassDrawer.Act = drawer.find(&"turned", event.source_id)
	if act == null or act.age > 0.1:
		return
	var told := SimEvent.new(SimEvent.Kind.ABILITY_USED, event.tick, event.source_id)
	told.target_id = event.target_id
	told.ability_id = ID
	drawer.begin(&"morning", told, MORNING)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"worn":
		_wear(act, drawer.shape_of(act) as Worn)
		return
	var turning: Turning = drawer.shape_of(act) as Turning
	if act.look == &"pulling":
		_watch_the_ally(act)
		watch_is_out(act)
	elif act.look == &"turned":
		if act.age < SWINGS_ON:
			watch_is_out(act)
		_wonder(act, turning)
	if turning != null:
		_let_go_of_the_fallen(act, turning)
		for who: int in turning.pulled:
			draw_aside(who, _aside(act, turning, who, act.age))


## One that has fallen is pulled no more, and does not go to the ally again.
func _let_go_of_the_fallen(act: ClassDrawer.Act, turning: Turning) -> void:
	for pull: Pull in turning.pulls:
		if act.age < minf(pull.lands, pull.let_go) and not drawer.standing(pull.who):
			pull.let_go = act.age


## The enemy is smaller for as long as it is younger; with one that has fallen all of it is over.
func _wear(act: ClassDrawer.Act, worn: Worn) -> void:
	if not drawer.standing(act.target):
		act.life = act.age
	elif act.age < worn.younger:
		var eased: float = minf(act.age, worn.younger - act.age) / AGES_IN
		var size: float = lerpf(1.0, YOUNGER, clampf(eased, 0.0, 1.0))
		drawer.world().character(act.target).loans.squeeze(Vector2(size, size))


## The enemy that steps forward again asks itself something as it stops.
func _wonder(act: ClassDrawer.Act, turning: Turning) -> void:
	if turning.wonders or turning.met < 0 or act.age < turning.meets - STOPS:
		return
	turning.wonders = true
	if drawer.standing(turning.met):
		var over: Vector2 = drawer.head_of(turning.met) - Vector2(0.0, WORD_UP)
		SmallWord.say(drawer.world(), "?", over, act.source)


## The fight is over: the face goes, and what the enemy wore.
func ending(act: ClassDrawer.Act) -> void:
	if act.look == &"turned":
		var turning: Turning = drawer.shape_of(act) as Turning
		turning.closes = minf(turning.closes, act.age)
		DrawerMath.play_out(act, turning.closes + CLOSES)
	elif act.look == &"worn":
		act.life = act.age


# --- What is seen -------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	match act.look:
		&"pulling", &"turned":
			_draw_face(act, canvas)
		&"morning":
			var middle: Vector2 = feet_of(act.target, act.at) - Vector2(0.0, MORNING_UP)
			var gone: float = clampf((act.age - MORNING + CLOSES) / CLOSES, 0.0, 1.0)
			ClockmakerDial.paint(
				canvas,
				middle,
				MORNING_SIZE,
				lines,
				-act.age * 2.0,
				0.3,
				1.0,
				gone,
				drawer.floor_row()
			)
			if gone <= 0.0:
				ClockmakerWorks.bells(canvas, middle, MORNING_SIZE, act.age * 12.0, lines)


func _draw_face(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var turning: Turning = drawer.shape_of(act) as Turning
	var winding: bool = act.look == &"pulling"
	var middle: Vector2 = feet_of(act.target, act.at) + Vector2(ASIDE * turning.side, -UP)
	var long: float = _long_at(act, turning, winding)
	var gone: float = clampf((act.age - turning.closes) / CLOSES, 0.0, 1.0)
	var open: float = clampf(act.age / OPENS, 0.0, 1.0) if winding else 1.0
	var size: int = SIZE
	if turning.younger and not winding:
		size = roundi(lerpf(SIZE, YOUNG_SIZE, smoothstep(0.0, 0.3, act.age)))
	ClockmakerDial.paint(
		canvas, middle, size, lines, long, SHORT_FROM + long / 12.0, open, gone, drawer.floor_row()
	)
	if gone > 0.0 or open < 1.0:
		return
	if turning.alarm:
		ClockmakerWorks.bells(canvas, middle, size, act.age * 12.0, lines)
	if turning.cracked and not winding:
		_draw_cracks(canvas, middle, size, act.age)


## Where the long hand is, in turns: back as it winds up and a little on, once more round for
## Further Back, and forward and back with the enemy of Haven't We Met.
static func _long_at(act: ClassDrawer.Act, turning: Turning, winding: bool) -> float:
	if winding:
		return LONG_FROM - BACK_WINDING * act.age / maxf(act.life - 0.1, 0.01)
	var long: float = LONG_FROM - BACK_WINDING
	long -= BACK_AFTER * DrawerMath.ease_out(minf(act.age / RUNS_ON, 1.0))
	if turning.further < INF:
		long -= BACK_FURTHER * smoothstep(0.0, turning.further, act.age)
	if turning.met >= 0:
		var at: float = turning.meets
		long += HANDS_STEP * smoothstep(at - STEPS, at - STOPS, act.age)
		long -= (HANDS_STEP + HANDS_BACK) * smoothstep(at - GOES_BACK, at, act.age)
	return long


## Three cracks that run in from the rim, one after another.
static func _draw_cracks(canvas: DrawerCanvas, middle: Vector2, size: int, age: float) -> void:
	for i: int in 3:
		var open: float = clampf((age - i * 0.15) / SCAR_OPENS, 0.0, 1.0)
		if open <= 0.0:
			return
		var at: float = 0.3 + i * 0.27
		var from: Vector2 = middle + ClockmakerDial.way(at) * size
		var bend: Vector2 = middle + ClockmakerDial.way(at + 0.03) * size * lerpf(1.0, 0.72, open)
		canvas.px_line(from, bend, Color.WHITE)
		if open >= 1.0:
			canvas.px_line(bend, middle + ClockmakerDial.way(at - 0.02) * size * 0.5, Color.WHITE)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"pulling", &"turned":
			var turning: Turning = drawer.shape_of(act) as Turning
			if act.look == &"turned":
				draw_click(act, act.age)
				_draw_struck(act, turning)
			for pull: Pull in turning.pulls:
				var had: bool = act.age >= pull.caught and act.age < minf(pull.lands, pull.let_go)
				if had and drawer.standing(pull.who):
					_draw_rings(act, turning, pull)
			_draw_watch(act)
		&"worn":
			if (drawer.shape_of(act) as Worn).scars:
				_draw_scars(act)


## The rings that pull: one round the enemy's waist, and the others where that was a moment ago.
func _draw_rings(act: ClassDrawer.Act, turning: Turning, pull: Pull) -> void:
	var wide: float = drawer.height_of(pull.who) * RING_WIDE
	wide = roundf(clampf(wide, RING_LEAST, RING_MOST))
	var waist: Vector2 = drawer.middle_of(pull.who) + own_shift_of(pull.who)
	for i: int in range(RINGS - 1, -1, -1):
		var then: float = act.age - i * LAGS
		if then < pull.caught:
			continue
		var at: Vector2 = waist + Vector2(_aside(act, turning, pull.who, then), 0.0)
		var worn: Color = lines.hot if i == 0 else lines.colour
		var size := Vector2(wide - i, roundf(wide * RING_TALL) - i)
		ring(at, size, worn if i < 2 else lines.dim)


## The watch on its chain, going round backwards over the hand, and in again.
func _draw_watch(act: ClassDrawer.Act) -> void:
	var winding: bool = act.look == &"pulling"
	if drawer.figures.of(act) == null or (not winding and act.age >= SWINGS_ON):
		return
	var hand: Vector2 = hand_of(act)
	var since: float = act.age if winding else act.age + act.life
	var out: float = CHAIN
	if winding:
		out *= clampf(act.age / 0.1, 0.3, 1.0)
	else:
		out *= 1.0 - smoothstep(SWINGS_ON - 0.12, SWINGS_ON, act.age)
	for i: int in range(3, 0, -1):
		var behind: Vector2 = _swung(hand, since - i * 0.03, out, act.facing)
		drawer.px(behind, lines.dim if i > 1 else lines.colour)
	ClockmakerWorks.watch(drawer, hand, _swung(hand, since, out, act.facing), lines)


static func _swung(hand: Vector2, since: float, out: float, facing: float) -> Vector2:
	var round_it: Vector2 = ClockmakerDial.way(-since * SWINGS * facing)
	return hand + Vector2(0.0, -4.0) + round_it * Vector2(out, out * 0.85)


## A ring that closes on each enemy a blow has just come back to, and its strokes.
func _draw_struck(act: ClassDrawer.Act, turning: Turning) -> void:
	for i: int in turning.struck.size():
		var share: float = (act.age - turning.struck_at[i]) / LANDS
		var who: int = turning.struck[i]
		if share >= 1.0 or drawer.world().character(who) == null:
			continue
		var at: Vector2 = drawer.middle_of(who) + shift_of(who)
		var wide: float = roundf(lerpf(LANDS_FROM, LANDS_TO, DrawerMath.ease_out(share)))
		ring(at, Vector2(wide, wide), lines.hot if share < 0.5 else lines.colour)
		for side: int in 4:
			var out: Vector2 = Vector2.from_angle(PI / 4.0 + side * PI / 2.0)
			stroke(at + out * lerpf(4.0, 11.0, share), out, 4.0 * (1.0 - share), Color.WHITE)


## The lines open on the enemy so far.
func _draw_scars(act: ClassDrawer.Act) -> void:
	var middle: Vector2 = drawer.middle_of(act.target) + shift_of(act.target)
	var tall: float = drawer.height_of(act.target)
	for i: int in SCARS.size():
		var since: float = act.age - i * SCARS_APART
		if since < 0.0:
			return
		var open: float = clampf(since / SCAR_OPENS, 0.0, 1.0)
		var at: Vector2 = middle + Vector2(SCARS[i].x, SCARS[i].y) * tall
		var along: Vector2 = Vector2(SCARS[i].z, SCARS[i].w) * tall * open
		drawer.px_line(at - along, at + along, Color.WHITE if since < 0.3 else lines.colour)
