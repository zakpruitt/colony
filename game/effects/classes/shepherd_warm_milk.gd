class_name ShepherdWarmMilk
extends ShepherdLook
## Warm Milk ("milk", one act from the wind-up until the last of it is gone). While it winds up, a
## bottle goes from the crook to the lamb. The lamb trots over to the ally with it, hands it up and
## trots home. The ally leans back and empties it in three gulps, its heal with the first of them,
## and has a white moustache for a while ([ShepherdDrinker]). Whatever calls the lamb back, a bottle
## on its way comes all the same, by itself.
##
## Seconds: the lamb has another bottle on its back, and goes straight on with it to whoever is to
## drink that. Spilt Milk: the first one leaves some, and the bottle rolls over to the enemies, who
## slip in what runs out of it. Honey in It, Strong Bones and Full Cream show on who has drunk.


## All there is of one use. Times are the act's ages.
class Milk:
	extends Kept
	var is_used: bool = false
	var bottles: Array[Bottle] = []
	## Everybody a bottle has been for, by id.
	var drinkers: Dictionary[int, ShepherdDrinker] = {}
	## The lamb with the bottles, until it is home or called back; when it was called back, and from
	## where.
	var errand: ShepherdErrand
	var called: float = INF
	var left: Vector2 = Vector2.ZERO
	## The effect that has a second ally drink, or null.
	var another: AbilityEffect
	## When some is to be spilt, and when it was: from where to where it lies, and until when.
	var spills: float = INF
	var spilt: float = INF
	var puddle: Vector2 = Vector2.ZERO
	var dries: float = 0.0
	## The enemies that slip in it, by id: when each did last; and where each of
	## them stood when it was spilt.
	var slips: Dictionary[int, float] = {}
	var under := PackedFloat32Array()


## A bottle, and whoever it is for.
class Bottle:
	extends RefCounted
	## Who drinks it, or would if it came now; -1 for nobody.
	var whose: int = -1
	## When it is due, since when it is drunk from, how many gulps go out of it, and how many have.
	var due: float = 0.0
	var drunk: float = INF
	var gulps: int = ShepherdPictures.GULPS
	var gone: int = 0
	## Since when it is on its way without the lamb, since when it falls, and from where.
	var alone: float = INF
	var fell: float = INF
	var from: Vector2 = Vector2.ZERO


const ID: StringName = &"warm_milk"
const HONEY: StringName = &"honey_in_it"
const SECONDS: StringName = &"seconds"
const STRONG_BONES: StringName = &"strong_bones"
const SPILT_MILK: StringName = &"spilt_milk"
const FULL_CREAM: StringName = &"full_cream"
## Seconds past its time that a wind-up waits for its use, and a bottle for its heal.
const LATE: float = 0.15
## Seconds a bottle takes from the crook to the lamb, how much later the second goes, and how high
## over the straight way they fly.
const GIVEN: float = 0.22
const NEXT: float = 0.06
const FLIES_OVER: float = 8.0
## Where the lamb has them, the way it looks and up from its nose: at its mouth, and on its back.
const AT_MOUTH: Vector2 = Vector2(4, -11)
const ON_BACK: Vector2 = Vector2(-6, -14)
## How far from the ally's feet the middle of the lamb stands, the seconds it takes to hand up a
## bottle, and those it stays on after that.
const ASIDE: float = 13.0
const HANDS: float = 0.12
const STAYS: float = 0.06
## Seconds of a gulp, how far back who drinks leans, in radians, the seconds it takes to stand up
## again, and how it is squeezed as it swallows, for how long.
const GULP: float = 0.2
const LEANS: float = 0.16
const RIGHTS: float = 0.15
const SWALLOWS: float = 0.12
const SWALLOWED: Vector2 = Vector2(0.06, -0.09)
## The drops that go beside at a gulp: how many, how fast and for how long they fly, and how fast
## they fall.
const DROPS: int = 3
const DROPS_FAST: Vector2 = Vector2(14, 38)
const DROPS_LAST: Vector2 = Vector2(0.35, 0.55)
const DROPS_FALL: float = 170.0
## An empty bottle as it falls: how fast it goes ahead and up, how fast it falls and turns, how high
## over the floor its middle comes to lie, how long it slides, and the seconds until it is gone.
const FALLS_BY: Vector2 = Vector2(24, -34)
const FALLS: float = 260.0
const TURNS: float = 14.0
const LIES: float = 3.0
const SLIDES: float = 0.5
const GONE: float = 0.85
## The bottle that rolls: how much of its way it falls on, how high it hops, how long its turn is,
## and how far from the nearest enemy's feet it stops.
const ROLLS_FROM: float = 0.3
const ROLLS_OVER: float = 3.0
const ROLLS_ROUND: float = 32.0
const SHORT_OF: float = 10.0
## The puddle: how far past the feet it goes, the seconds it takes to run out and to dry up. Before
## it has run as far as somebody that one stands in some already, this much at once and all of it so
## soon.
const PAST: float = 8.0
const RUNS_OUT: float = 0.25
const AT_ONCE: float = 4.0
const SPLASHES: float = 0.1
const DRIES: float = 0.6
const PATCH: int = 3
## An enemy that slips: for how long, how far its feet shoot out, how far over it tips, in radians,
## and how often it does afterwards, and how much less.
const LOSES: float = 0.45
const SHOOTS: float = 5.0
const TIPS: float = 0.45
const AGAIN: float = 1.3
const LESS: float = 0.4
## After a fight a moustache is wiped off this soon. A lamb that is called back from no nearer than
## this leaves so many tufts, this fast.
const AFTERWARDS: float = 0.7
const AWAY: float = 8.0
const TUFTS: int = 5
const TUFTS_FAST: float = 45.0

# --- What the fight tells ------------------------------------------------------------


func started(event: SimEvent, ability: AbilityDef) -> void:
	_fill(drawer.begin(&"milk", event, ability.windup + LATE), ability, ability.windup)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = _of_last_use(event.source_id, false)
	if act == null:
		act = drawer.begin(&"milk", event, INF)
		act.age = ability.windup
		_fill(act, ability, ability.windup)
	act.target = event.target_id
	act.life = INF
	var milk := drawer.shape_of(act) as Milk
	milk.is_used = true
	_set_times(act, milk, ability, act.age)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = _of_last_use(event.source_id, true)
	if act == null:
		act = _pick_up(event)
	var milk := drawer.shape_of(act) as Milk
	if augment == SPILT_MILK:
		_spill(act, milk, effect.seconds)
		return
	var drinker: ShepherdDrinker = _drinker(milk, drawer.reached(0))
	var lasts := Vector2(act.age, act.age + effect.seconds)
	match augment:
		HONEY:
			drinker.mends = lasts
		STRONG_BONES:
			drinker.shielded = lasts
			drinker.lit = act.age
		FULL_CREAM:
			drinker.strong = lasts
		_:
			var bottle: Bottle = milk.bottles[-1 if augment == SECONDS else 0]
			bottle.whose = drinker.id
			bottle.drunk = act.age


## A blow that the shield takes lights up the bones, and one landed by somebody strong bends arms.
func heard(event: SimEvent) -> void:
	for act: ClassDrawer.Act in drawer._acts:
		var milk: Milk = drawer.shape_of(act) as Milk
		if milk == null:
			continue
		if event.kind == SimEvent.Kind.MISSED and event.flag:
			var struck_at: ShepherdDrinker = milk.drinkers.get(event.target_id)
			if struck_at != null and act.age < struck_at.shielded.y:
				struck_at.lit = act.age
		elif event.kind == SimEvent.Kind.HIT and event.status < 0:
			var strikes: ShepherdDrinker = milk.drinkers.get(event.source_id)
			if strikes != null:
				strikes.flexed = act.age


func ending(act: ClassDrawer.Act) -> void:
	var milk := drawer.shape_of(act) as Milk
	for bottle: Bottle in milk.bottles:
		_let_fall(act, milk, bottle)
	for id: int in milk.drinkers:
		milk.drinkers[id].ends(act.age, act.age + AFTERWARDS)
	milk.spills = INF
	milk.dries = minf(milk.dries, act.age + DRIES)
	milk.slips.clear()
	super(act)


# --- A use, from its beginning -------------------------------------------------------


## The act of the newest use of the Shepherd with [param id], or, unless [param is_used], of a
## wind-up whose use has not come; null for none.
func _of_last_use(id: int, is_used: bool) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.find(&"milk", id)
	if act == null or (drawer.shape_of(act) as Milk).is_used != is_used:
		return null
	return act


## [param act] shows a use of [param ability] that comes at the age [param use]: it has the lamb.
func _fill(act: ClassDrawer.Act, ability: AbilityDef, use: float) -> void:
	var milk: Milk = _begin(act, ability)
	milk.errand = ShepherdErrand.lent(self, act)
	_set_times(act, milk, ability, use)


## The bottles there are in a use of [param ability], for [param act] to show.
func _begin(act: ClassDrawer.Act, ability: AbilityDef) -> Milk:
	var milk := Milk.new()
	milk.another = DrawerEffects.added_by(ability, SECONDS)
	for i: int in 1 if milk.another == null else 2:
		milk.bottles.append(Bottle.new())
	drawer.keep(act, milk)
	return milk


## Works out when everything is to happen, for a use at [param use] of the act's age.
func _set_times(act: ClassDrawer.Act, milk: Milk, ability: AbilityDef, use: float) -> void:
	milk.bottles[0].whose = act.target
	milk.bottles[0].due = use + DrawerEffects.own_later(ability, AbilityEffect.Does.HEAL).delay
	if milk.another != null:
		milk.bottles[1].due = use + milk.another.delay
	var spills: AbilityEffect = DrawerEffects.added_by(ability, SPILT_MILK)
	if spills != null:
		milk.spills = use + spills.delay
		milk.bottles[0].gulps = ShepherdPictures.GULPS - 1
	if milk.errand == null:
		return
	milk.errand.earliest = use
	milk.errand.stops.clear()
	for bottle: Bottle in milk.bottles:
		milk.errand.stop(bottle.due - HANDS, bottle.due + STAYS)


## A use that the game skipped, as old as it is by [param event], one of its landings: its bottles
## come by themselves.
func _pick_up(event: SimEvent) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"milk", event, INF)
	var ability: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	act.age = ability.windup + since_use(event)
	act.target = _last_use(event).y
	var milk: Milk = _begin(act, ability)
	milk.is_used = true
	_set_times(act, milk, ability, ability.windup)
	for bottle: Bottle in milk.bottles:
		bottle.alone = act.age
		bottle.from = crook_of(act)
	return act


func _drinker(milk: Milk, id: int) -> ShepherdDrinker:
	if not milk.drinkers.has(id):
		milk.drinkers[id] = ShepherdDrinker.new(self, id)
	return milk.drinkers[id]


## The enemies that the landing being handed on reached slip, and the milk is under all of them for
## [param seconds].
func _spill(act: ClassDrawer.Act, milk: Milk, seconds: float) -> void:
	var from: float = INF
	var to: float = -INF
	for i: int in drawer.reached_count():
		var x: float = drawer.reached_at(i).x
		from = minf(from, x)
		to = maxf(to, x)
		milk.slips[drawer.reached(i)] = act.age
		milk.under.append(x)
		_drip(Vector2(x, drawer.floor_row() - 2.0))
	from = drawer.ground.on_it(from - PAST)
	to = drawer.ground.on_it(to + PAST)
	milk.spilt = act.age
	milk.dries = act.age + seconds
	milk.puddle = Vector2(from, to) if act.from.x < from else Vector2(to, from)


# --- Each frame ----------------------------------------------------------------------


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var milk := drawer.shape_of(act) as Milk
	for place: int in milk.bottles.size() if milk.is_used else 0:
		_look_after(act, milk, place)
	if milk.errand != null and not milk.errand.go_on(drawer, act, delta):
		_call_back(act, milk)
	for id: int in milk.drinkers:
		milk.drinkers[id].leans = 0.0
		if not drawer.standing(id):
			milk.drinkers[id].ends(act.age, act.age)
	for bottle: Bottle in milk.bottles:
		if bottle.drunk < INF:
			_drink(act, milk, bottle)
		elif milk.is_used and bottle.fell == INF:
			_lean(act, milk, bottle, (act.age - bottle.due + HANDS) / HANDS)
	_have_them_slip(act, milk)
	if milk.is_used and _is_over(act, milk):
		act.life = act.age


## Sees that the bottle at [param place] comes to whoever is to drink it by now, or falls when
## nobody is.
func _look_after(act: ClassDrawer.Act, milk: Milk, place: int) -> void:
	var bottle: Bottle = milk.bottles[place]
	if bottle.drunk < INF or bottle.fell < INF:
		return
	if place > 0:
		bottle.whose = _another(act, milk)
	var is_wanted: bool = bottle.whose >= 0 and drawer.standing(bottle.whose)
	if act.age > bottle.due + LATE or (place == 0 and not is_wanted):
		_let_fall(act, milk, bottle)
	elif milk.errand != null and is_wanted:
		_meet(act, milk.errand, milk.errand.stops[place], bottle.whose)


## Who would have the second bottle if it came now, or -1.
func _another(act: ClassDrawer.Act, milk: Milk) -> int:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null or act.target < 0:
		return -1
	var user: Combatant = battle.combatant(act.source)
	var target: Combatant = battle.combatant(act.target)
	var found: Combatant = null
	if user != null and target != null:
		found = BattleAbilities.one_found(battle, user, milk.another, target)
	return found.id if found != null else -1


## Has the lamb at [param stop] stand beside fighter [param id], on the side it comes from; its own
## hero it stands before.
func _meet(
	act: ClassDrawer.Act, errand: ShepherdErrand, stop: ShepherdErrand.Stop, id: int
) -> void:
	var x: float = feet_of(id).x
	if id == act.source:
		stop.looks = -facing_of(id)
	elif stop.looks == 0.0 or absf(x - errand.x) > ASIDE:
		stop.looks = 1.0 if x >= errand.x else -1.0
	stop.x = x - stop.looks * ASIDE


## The lamb is home, or in its place again before it could be: what it still had comes by itself.
func _call_back(act: ClassDrawer.Act, milk: Milk) -> void:
	for bottle: Bottle in milk.bottles:
		if bottle.drunk == INF and bottle.fell == INF:
			bottle.from = _where(act, milk, bottle)
			bottle.alone = act.age
	var home: float = feet_of(act.source, act.from).x
	if not milk.errand.is_home and absf(milk.errand.x - home) > ASIDE + AWAY:
		milk.called = act.age
		milk.left = drawer.lamb.at
	milk.errand = null


## Nobody has [param bottle] any more, unless it has fallen already.
func _let_fall(act: ClassDrawer.Act, milk: Milk, bottle: Bottle) -> void:
	if bottle.fell == INF:
		bottle.from = _where(act, milk, bottle)
		bottle.fell = act.age
		if bottle.drunk < INF:
			_drinker(milk, bottle.whose).empties(act.age)


## Whoever has [param bottle] at its mouth swallows, lets go of it when it is empty and stands up
## straight again.
func _drink(act: ClassDrawer.Act, milk: Milk, bottle: Bottle) -> void:
	if bottle.fell < INF:
		_lean(act, milk, bottle, 1.0 - (act.age - bottle.fell) / RIGHTS)
		return
	var gulps: float = (act.age - bottle.drunk) / GULP
	if gulps >= bottle.gulps or not drawer.standing(bottle.whose):
		_let_fall(act, milk, bottle)
		return
	if int(gulps) >= bottle.gone:
		bottle.gone = int(gulps) + 1
		_drip(_drinker(milk, bottle.whose).mouth())
	var into: float = fposmod(gulps, 1.0) * GULP
	var shape: Vector2 = Vector2.ONE + SWALLOWED * there_and_back(into / SWALLOWS)
	_lean(act, milk, bottle, 1.0, shape)


## Whoever [param bottle] is for leans back by [param share], from 0 to 1, at [param shape] of its
## size.
func _lean(
	act: ClassDrawer.Act, milk: Milk, bottle: Bottle, share: float, shape: Vector2 = Vector2.ONE
) -> void:
	if share <= 0.0 or bottle.whose < 0:
		return
	var leans: float = LEANS * minf(share, 1.0)
	if tip_back(act, bottle.whose, leans, shape):
		_drinker(milk, bottle.whose).leans = leans


## A few drops go beside at [param mouth].
func _drip(mouth: Vector2) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in DROPS:
		var flung: Vector2 = Vector2.from_angle(rng.randf_range(-PI, 0.0))
		flung *= rng.randf_range(DROPS_FAST.x, DROPS_FAST.y)
		var life: float = rng.randf_range(DROPS_LAST.x, DROPS_LAST.y)
		drawer.spark(mouth, flung, Color.WHITE, life, DROPS_FALL)


## The enemies slip as the milk runs out under them, and now and then for as long as it slows them.
func _have_them_slip(act: ClassDrawer.Act, milk: Milk) -> void:
	for id: int in milk.slips:
		var since: float = act.age - milk.slips[id]
		if since > AGAIN + 0.5 * ShepherdTufts.share(act.salt, id):
			if act.age > milk.dries - LOSES or status_on(id, AbilityEffect.Status.SLOWED) == null:
				continue
			milk.slips[id] = act.age
			since = 0.0
		var lost: float = there_and_back(since / LOSES)
		if lost > 0.0:
			lost *= 1.0 if milk.slips[id] == milk.spilt else LESS
			var light: float = lightness(id)
			var out := Vector2(SHOOTS * maxf(light, 0.3) * lost * facing_of(id), 0.0)
			tip_back(act, id, TIPS * light * lost, Vector2.ONE, out)


## Whether nothing of it is to be seen any more, nor to come.
func _is_over(act: ClassDrawer.Act, milk: Milk) -> bool:
	if milk.errand != null or (milk.spilt < INF and act.age < milk.dries):
		return false
	for bottle: Bottle in milk.bottles:
		if act.age < bottle.fell + GONE:
			return false
	for id: int in milk.drinkers:
		if act.age < milk.drinkers[id].last():
			return false
	return milk.called == INF or act.age >= milk.called + ShepherdTufts.LAST


# --- Where a bottle is ---------------------------------------------------------------


## Where the teat of [param bottle] is until it falls: on its way to the lamb, with it, on its way
## from there to the mouth of whoever drinks it, or there.
func _where(act: ClassDrawer.Act, milk: Milk, bottle: Bottle) -> Vector2:
	var mouth: Vector2 = bottle.from
	if bottle.whose >= 0:
		mouth = _drinker(milk, bottle.whose).mouth()
	if bottle.drunk < INF:
		return mouth
	if bottle.alone < INF:
		var gone: float = _gone_alone(act, bottle)
		var over := Vector2(0.0, FLIES_OVER * 2.0 * sin(PI * gone))
		return bottle.from.lerp(mouth, gone) - over
	var place: int = milk.bottles.find(bottle)
	var has_it: Vector2 = AT_MOUTH
	if place > 0:
		has_it = ON_BACK.lerp(AT_MOUTH, clampf((act.age - milk.bottles[0].due) / HANDS, 0.0, 1.0))
	var lamb: ShepherdLamb = drawer.lamb
	var on_lamb: Vector2 = lamb.at + Vector2(has_it.x * lamb.looks, has_it.y)
	var given: float = clampf((act.age - place * NEXT) / GIVEN, 0.0, 1.0)
	if given < 1.0:
		var up := Vector2(0.0, FLIES_OVER * sin(PI * given))
		return crook_of(act).lerp(on_lamb, given * given) - up
	return on_lamb.lerp(mouth, _handed(act, bottle)) if bottle.whose >= 0 else on_lamb


## How far [param bottle] is from the lamb to the ally's mouth, from 0 to 1.
static func _handed(act: ClassDrawer.Act, bottle: Bottle) -> float:
	return DrawerMath.ease_out((act.age - bottle.due + HANDS) / HANDS)


## How far it is on its way by itself.
static func _gone_alone(act: ClassDrawer.Act, bottle: Bottle) -> float:
	var long: float = maxf(bottle.due - bottle.alone, HANDS)
	return clampf((act.age - bottle.alone) / long, 0.0, 1.0)


# --- Drawing -------------------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var milk := drawer.shape_of(act) as Milk
	for id: int in milk.drinkers:
		if is_seen(id):
			milk.drinkers[id].draw_behind(act.age, canvas)


func draw(act: ClassDrawer.Act) -> void:
	var milk := drawer.shape_of(act) as Milk
	if milk.spilt < INF and act.age < milk.dries:
		_draw_puddle(act, milk)
	for id: int in milk.drinkers:
		if is_seen(id):
			milk.drinkers[id].draw(act.age)
	for bottle: Bottle in milk.bottles:
		if bottle.fell < INF:
			_draw_fallen(act, milk, bottle)
		elif bottle.drunk == INF or is_seen(bottle.whose):
			_draw_bottle(act, milk, bottle)
	if milk.called < INF:
		_draw_tufts(act, milk.left, milk.called, TUFTS, TUFTS_FAST, 0)


## A bottle on its way, or level at the mouth of who drinks it, where it empties from its base.
func _draw_bottle(act: ClassDrawer.Act, milk: Milk, bottle: Bottle) -> void:
	var tipped: float = _handed(act, bottle)
	if bottle.drunk < INF:
		tipped = 1.0
	elif bottle.alone < INF:
		tipped = clampf(_gone_alone(act, bottle) * 3.0 - 2.0, 0.0, 1.0)
	var grown: Vector2 = Vector2.ONE * clampf(act.age / 0.08, 0.4, 1.0)
	var looks: float = facing_of(bottle.whose)
	ShepherdPictures.bottles[bottle.gone].draw(
		drawer, _where(act, milk, bottle), paints, looks, grown, -PI * 0.5 * tipped
	)


## A bottle that nobody has any more falls and lies there until it blinks out; one that some is to
## be spilt from rolls over to the enemies.
func _draw_fallen(act: ClassDrawer.Act, milk: Milk, bottle: Bottle) -> void:
	var since: float = act.age - bottle.fell
	if since >= GONE or (since > GONE - 0.25 and DrawerMath.blinked(since)):
		return
	var low: float = drawer.floor_row() - LIES
	var way: float = 1.0 if act.facing >= 0.0 else -1.0
	var at: Vector2 = bottle.from
	var turned: float = -PI * 0.5
	if bottle == milk.bottles[0] and bottle.drunk < INF and milk.spills < INF:
		var gone: float = clampf(since / maxf(milk.spills - bottle.fell, 0.01), 0.0, 1.0)
		var goal: float = _spills_at(act, milk, way)
		at.x = lerpf(bottle.from.x, goal, gone)
		at.y = lerpf(bottle.from.y, low, minf(gone / ROLLS_FROM, 1.0) ** 2)
		if gone > ROLLS_FROM:
			at.y -= ROLLS_OVER * absf(sin(TAU * (gone - ROLLS_FROM) / (1.0 - ROLLS_FROM)))
		turned += TAU * roundf(absf(goal - bottle.from.x) / ROLLS_ROUND + 0.5) * gone
	else:
		at.x += FALLS_BY.x * way * minf(since, SLIDES)
		at.y = minf(at.y + FALLS_BY.y * since + FALLS * 0.5 * since * since, low)
		turned += TURNS * minf(since, SLIDES * 0.7)
	ShepherdPictures.bottles[bottle.gone].draw(drawer, at, paints, way, Vector2.ONE, turned)


## Where the bottle that rolls stops: short of the puddle, or of the nearest enemy before there is
## one.
func _spills_at(act: ClassDrawer.Act, milk: Milk, way: float) -> float:
	if milk.spilt < INF:
		return milk.puddle.x - way * (SHORT_OF - PAST)
	return feet_of(nearest_to(act.source), act.at).x - way * SHORT_OF


## The milk on the floor, over the feet that stand in it: it splashes up round each and runs out
## from the bottle, glints, and dries up in patches.
func _draw_puddle(act: ClassDrawer.Act, milk: Milk) -> void:
	var since: float = act.age - milk.spilt
	var out: float = DrawerMath.ease_out(since / RUNS_OUT)
	var end: float = lerpf(milk.puddle.x, milk.puddle.y, out)
	var from: int = roundi(minf(milk.puddle.x, end))
	var to: int = roundi(maxf(milk.puddle.x, end))
	var row: int = roundi(drawer.floor_row()) - 1
	if since < RUNS_OUT:
		var half: int = roundi(lerpf(AT_ONCE, PAST, minf(since / SPLASHES, 1.0)))
		for x: float in milk.under:
			drawer.px_rect(Rect2i(roundi(x) - half, row, half * 2, 1), Color.WHITE)
	var dry: float = 1.0 - (milk.dries - act.age) / DRIES
	if dry <= 0.0:
		drawer.px_rect(Rect2i(from, row, to - from, 1), Color.WHITE)
	for x: int in range(from, to, PATCH):
		var wide: int = mini(PATCH, to - x)
		if dry > 0.0 and ShepherdTufts.share(act.salt, x) >= dry:
			drawer.px_rect(Rect2i(x, row, wide, 1), Color.WHITE)
		if posmod(x / PATCH + int(act.age * 5.0), 7) == 0 and dry <= 0.0:
			drawer.px_rect(Rect2i(x, row - 1, wide, 1), lines.hot)
