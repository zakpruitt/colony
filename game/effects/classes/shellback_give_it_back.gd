class_name ShellbackGiveItBack
extends ShellbackLook
## Give It Back. All through a fight the light in the spiral on its shell is what it has kept
## ([ShellbackDrawer] has that lit), and every blow runs into it. As it winds up the light runs on
## to the middle, and all of the spiral is white ("gather"). With the use it lets go of it: a huge
## spiral of light unwinds out of the shell ([ShellbackSpiral]), is over every enemy as the blow
## lands, and throws them up ("burst").
##
## For the Others: threads of light run from the shell to each ally. Twice Round: a second spiral,
## flatter, turns the other way. Too Bright: the spirals are white, and those they blind have spots
## before their eyes. Bill for the Boss: one arm whips out at the strongest like a tongue. Small
## Change: drops of light fall on each ally and close round it ([ShellbackLight] paints all these).


## What one use lets go of. Times are the act's ages, places pixels.
class Burst:
	extends RefCounted
	## Where it all comes from.
	var middle: Vector2 = Vector2.ZERO
	## Its spiral, and the second with the age it sets out at; null for none.
	var first: ShellbackSpiral
	var second: ShellbackSpiral
	var again: float = INF
	## Its allies at its use, and when the threads and the drops are at them.
	var allies := PackedInt32Array()
	var threads: float = INF
	var drops: float = INF
	## When the drops closed round whom.
	var closed: Reached
	var closed_at: float = INF
	## When the arm is at the strongest, the effect that finds it, and who that is.
	var licks: float = INF
	var finds: AbilityEffect
	var strongest: int = -1
	## Whom the last blow reached, and when.
	var those: Reached
	var struck_at: float = -INF
	## What it has done to each enemy, by its id.
	var each: Dictionary[int, Struck] = {}
	## False from when its hero steps or strikes.
	var leans: bool = true


## One enemy it reached: when it was last thrown, how high and how far over; and from when until
## when it sees spots.
class Struck:
	extends RefCounted
	var thrown: float = -INF
	var high: float = 0.0
	var over: float = 0.0
	var dazzled: float = INF
	var sees: float = INF


const ID: StringName = &"give_it_back"
const FOR_THE_OTHERS: StringName = &"for_the_others"
const TWICE_ROUND: StringName = &"twice_round"
const TOO_BRIGHT: StringName = &"too_bright"
const BILL_FOR_THE_BOSS: StringName = &"bill_for_the_boss"
const SMALL_CHANGE: StringName = &"small_change"
## A blow on it: the sparks that run into the shell, from how far off, and in how many seconds.
const WISPS: int = 3
const AWAY: float = 12.0
const HOMES: float = 0.22
## As it winds up: how low it sits, how far it leans back, in radians, and the share of it by which
## all of the spiral is lit.
const SITS := Vector2(1.05, 0.92)
const LEANS_BACK: float = 0.16
const ALL_LIT: float = 0.85
## As it lets go: how far it leans in and moves, for how long, and how soon it is there.
const LEANS_IN: float = 0.16
const MOVES: float = 5.0
const LEANS: float = 0.5
const THRUSTS: float = 0.08
## Where the light comes from, ahead of the feet and over the floor; and how far off it takes the
## one that stands furthest to be, at least and at most.
const OUT := Vector2(9.0, 13.0)
const LEAST: float = 4.0 * World.TILE
const MOST: float = 16.0 * World.TILE
## Seconds all is over in after the last of its landings, but for the spots.
const AFTER: float = 0.5
## How far round the spiral's arm goes, in radians, and the second's; and of the second how long it
## takes to come to them and is seen, how fast it turns, and how flat it is.
const WINDS: float = 17.0
const WINDS_AGAIN: float = 11.0
const COMES: float = 0.28
const SEEN: float = 0.5
const TURNS: float = 12.0
const FLAT: float = 0.45
## One that a burst throws up: for how long, how high and how far over, in radians, a small one;
## and the same for the second.
const HOP: float = 0.42
const HOPS: float = 11.0
const TIPS: float = 0.6
const HOPS_AGAIN: float = 7.0
const TIPS_AGAIN: float = -0.35
## A thread lets go of the shell so long before it is there, takes so long to be drawn in, and its
## lights run so many pixels a second. Where it ends as many sparks rise, so fast.
const LETS_GO: float = 0.04
const DRAWN_IN: float = 0.16
const RUNS: float = 90.0
const MOTES: int = 4
const RISES: float = 34.0
## Drops fall for so long, close round one in so long, and are gone so long after; and how far off
## it they are, to the side and over its head.
const DROPS_FALL: float = 0.2
const CLOSES: float = 0.2
const CLOSED: float = 0.38
const ROUND_IT := Vector2(9.0, 3.0)
## The arm is on its way for so long, sticks for so long, and is back in so long; and how far it
## pulls the strongest as it lets go.
const WHIPS: float = 0.17
const STICKS: float = 0.08
const BACK: float = 0.1
const PULLS: float = 4.0
## Spots: how many, how far each drifts and how fast, how often each blinks out and for which share
## of that; and for how long they are white, and then hot and one of them big.
const SPOTS: int = 3
const DRIFTS := Vector2(6.0, 3.0)
const DRIFTS_ROUND: float = 2.2
const BLINKS: float = 0.9
const BLINKED: float = 0.25
const WHITE_FOR: float = 0.25
const HOT_FOR: float = 0.9

## The arms of both spirals.
var _arm := ShellbackSpiral.Arm.new(WINDS)
var _arm_again := ShellbackSpiral.Arm.new(WINDS_AGAIN)


func started(event: SimEvent, ability: AbilityDef) -> void:
	drawer.figures.take(drawer.begin(&"gather", event, ability.windup + SLACK))


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = _open(event)
	var gather: ClassDrawer.Act = drawer.find(&"gather", event.source_id)
	if gather != null:
		gather.life = 0.0
	var burst := drawer.shape_of(act) as Burst
	burst.first = _spiral(act, burst)
	burst.first.lands = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE).delay
	burst.first.white = DrawerEffects.added_by(ability, TOO_BRIGHT) != null
	var again: AbilityEffect = DrawerEffects.added_by(ability, TWICE_ROUND)
	if again != null:
		burst.second = _second(act, burst)
		burst.again = again.delay - COMES
	burst.threads = _due(ability, FOR_THE_OTHERS)
	burst.drops = _due(ability, SMALL_CHANGE)
	burst.licks = _due(ability, BILL_FOR_THE_BOSS)
	burst.finds = DrawerEffects.added_by(ability, BILL_FOR_THE_BOSS)
	for hero: Hero in drawer.world().simulation.party.heroes:
		if drawer.standing(hero.id):
			burst.allies.append(hero.id)
	for effect: AbilityEffect in ability.effects:
		act.life = maxf(act.life, effect.delay + AFTER)
	drawer.figures.take(act)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"burst", event.source_id)
	if act == null:
		act = _open(event)
	var burst := drawer.shape_of(act) as Burst
	act.life = maxf(act.life, act.age + effect.seconds + AFTER)
	match augment:
		FOR_THE_OTHERS:
			for i: int in drawer.reached_count():
				_lift_motes(drawer.reached_at(i, true))
		SMALL_CHANGE:
			burst.closed = those_reached()
			burst.closed_at = act.age
		TOO_BRIGHT:
			for i: int in drawer.reached_count():
				var one: Struck = _struck(burst, drawer.reached(i))
				one.dazzled = act.age
				one.sees = INF
		_:
			burst.those = those_reached()
			burst.struck_at = act.age
			for id: int in burst.those.ids:
				if augment == BILL_FOR_THE_BOSS:
					burst.strongest = id
					burst.licks = act.age
				else:
					_throw(_struck(burst, id), id, act.age, augment == TWICE_ROUND)


func status_ended(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"burst", event.source_id)
	if act == null or event.status != AbilityEffect.Status.BLINDED:
		return
	var burst := drawer.shape_of(act) as Burst
	if burst.each.has(event.target_id):
		burst.each[event.target_id].sees = act.age


## Sparks of a blow run into the shell.
func struck_at_home(event: SimEvent) -> void:
	var sprite: CharacterSprite = drawer.world().character(event.target_id)
	if (
		sprite == null
		or sprite.is_dead()
		or (event.kind == SimEvent.Kind.MISSED and not event.flag)
	):
		return
	var closed: ShellbackShell = drawer.closed_round(event.target_id)
	var shell: Vector2 = closed.middle if closed != null else ShellbackFigure.on_arm(sprite)
	var begins: float = drawer.rng().randf() * TAU
	for i: int in WISPS:
		var way: Vector2 = Vector2.from_angle(begins + TAU * i / WISPS)
		var colour: Color = Color.WHITE if i == 0 else tone().hot
		drawer.spark(shell + way * AWAY, -way * AWAY / HOMES, colour, HOMES)


## What is out plays out; what would have come later does not.
func ending(act: ClassDrawer.Act) -> void:
	var burst := drawer.shape_of(act) as Burst
	if burst == null:
		return
	act.life = minf(act.life, act.age + AFTER)
	burst.threads = burst.threads if burst.threads <= act.age else INF
	burst.drops = burst.drops if burst.drops <= act.age else INF
	burst.licks = burst.licks if burst.licks <= act.age else INF
	if burst.again > act.age:
		burst.second = null
	for one: Struck in burst.each.values():
		one.sees = minf(one.sees, act.age)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	match act.look:
		&"gather":
			_gather(act)
		&"burst":
			var burst := drawer.shape_of(act) as Burst
			_lean(act, burst)
			_aim(act, burst)
			_move_those(act, burst)


func draw(act: ClassDrawer.Act) -> void:
	var burst := drawer.shape_of(act) as Burst
	if burst == null:
		return
	_draw_threads(act, burst)
	if burst.first != null:
		burst.first.paint(drawer, tone(), act.age)
	if burst.second != null:
		burst.second.paint(drawer, tone(), act.age - burst.again)
	if burst.those != null:
		draw_strokes(burst.those, burst.middle.x, act.age - burst.struck_at)
	_draw_drops(act, burst)
	_draw_arm(act, burst)
	for id: int in burst.each:
		_draw_spots(act, burst, id)


# --- The Shellback ------------------------------------------------------------------


## It sits back as the light on its shell runs on to the middle of the spiral.
func _gather(act: ClassDrawer.Act) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null:
		return
	var share: float = _wound(act)
	var back: float = DrawerMath.ease_out(share)
	sprite.loans.squeeze(Vector2.ONE.lerp(SITS, back))
	sprite.loans.move_figure(Vector2(0.0, -minf(sprite.moves.shift.y, 0.0)), LEANS_BACK * back)
	var light := sprite.companion as ShellbackCompanion
	if light != null:
		light.light_up(lerpf(drawer.kept_by(act.source), 1.0, minf(share / ALL_LIT, 1.0)), true)


## It leans in behind what it lets go of, until it steps or strikes.
func _lean(act: ClassDrawer.Act, burst: Burst) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null or not burst.leans or act.age >= LEANS:
		return
	if sprite.is_attacking() or absf(sprite.position.x - act.from.x) > 0.5:
		burst.leans = false
		return
	var there: float = minf(act.age / THRUSTS, 1.0) * minf((LEANS - act.age) / LEANS * 2.0, 1.0)
	var by := Vector2(MOVES * there * act.facing, -minf(sprite.moves.shift.y, 0.0))
	sprite.loans.move_figure(by, -LEANS_IN * there)


# --- What it lets go of --------------------------------------------------------------


## Begins the burst of [param event], nothing in it yet.
func _open(event: SimEvent) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"burst", event, 0.0)
	var burst := Burst.new()
	burst.middle = Vector2(act.from.x + OUT.x * act.facing, drawer.floor_row() - OUT.y)
	drawer.keep(act, burst)
	return act


## A spiral out of the shell that reaches everyone.
func _spiral(act: ClassDrawer.Act, burst: Burst) -> ShellbackSpiral:
	var spiral := ShellbackSpiral.new()
	spiral.arm = _arm
	spiral.middle = burst.middle
	spiral.facing = act.facing
	spiral.far = LEAST
	var battle: Battle = drawer.world().simulation.expedition.battle
	for monster: Combatant in battle.monsters if battle != null else []:
		if drawer.standing(monster.id):
			var x: float = drawer.world().character(monster.id).position.x
			spiral.far = maxf(spiral.far, absf(x - burst.middle.x))
	spiral.far = minf(spiral.far, MOST)
	return spiral


func _second(act: ClassDrawer.Act, burst: Burst) -> ShellbackSpiral:
	var spiral: ShellbackSpiral = _spiral(act, burst)
	spiral.arm = _arm_again
	spiral.white = burst.first.white
	spiral.way = -1.0
	spiral.lands = COMES
	spiral.life = SEEN
	spiral.turns = TURNS
	spiral.flat = FLAT
	return spiral


## When what [param augment] adds to [param ability] lands; INF without it.
static func _due(ability: AbilityDef, augment: StringName) -> float:
	var effect: AbilityEffect = DrawerEffects.added_by(ability, augment)
	return effect.delay if effect != null else INF


## What has been done to enemy [param id].
static func _struck(burst: Burst, id: int) -> Struck:
	if not burst.each.has(id):
		burst.each[id] = Struck.new()
	return burst.each[id]


## Enemy [param id] is thrown up at [param age], by the second burst with [param again]: a big one
## less.
func _throw(one: Struck, id: int, age: float, again: bool) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return
	one.thrown = age
	one.high = lightness(sprite) * (HOPS_AGAIN if again else HOPS)
	one.over = lightness(sprite) * (TIPS_AGAIN if again else TIPS)


## How far [param one] is drawn over its place at [param age].
static func _up(one: Struck, age: float) -> Vector2:
	return Vector2(0.0, -one.high * there_and_back((age - one.thrown) / HOP))


## Draws each of them where a burst has thrown it, tipped over, and the strongest where the arm has
## pulled it.
func _move_those(act: ClassDrawer.Act, burst: Burst) -> void:
	for id: int in burst.each:
		var sprite: CharacterSprite = drawer.world().character(id)
		if sprite == null or sprite.is_dead():
			continue
		var one: Struck = burst.each[id]
		var share: float = there_and_back((act.age - one.thrown) / HOP)
		var pulled := 0.0
		if id == burst.strongest:
			pulled = there_and_back((act.age - burst.licks - STICKS * 0.5) / (STICKS + BACK))
		if share > 0.0 or pulled > 0.0:
			var side: float = signf(burst.middle.x - sprite.position.x)
			var by: Vector2 = _up(one, act.age) + Vector2(PULLS * pulled * side, 0.0)
			sprite.loans.move_figure(by, one.over * share)


## Finds the strongest while the arm is on its way to it.
func _aim(act: ClassDrawer.Act, burst: Burst) -> void:
	if act.age >= burst.licks or act.age < burst.licks - WHIPS:
		return
	var battle: Battle = drawer.world().simulation.expedition.battle
	var user: Combatant = battle.combatant(act.source) if battle != null else null
	var found: Combatant = null
	if user != null:
		found = BattleAbilities.one_found(battle, user, burst.finds, null)
	burst.strongest = found.id if found != null else -1


## Sparks rise from where a thread has come to an ally, at [param at].
func _lift_motes(at: Vector2) -> void:
	for i: int in MOTES:
		var beside: float = 4.0 * (i - (MOTES - 1) * 0.5)
		var from: Vector2 = at + Vector2(beside, 4.0 * (i % 2))
		drawer.spark(from, Vector2(0.0, -RISES - 8.0 * (i % 3)), spark_colours()[i % 3], 0.4)


func _draw_threads(act: ClassDrawer.Act, burst: Burst) -> void:
	if burst.threads == INF or act.age >= burst.threads + DRAWN_IN:
		return
	var ends := Vector2(
		clampf((act.age - burst.threads + LETS_GO) / DRAWN_IN, 0.0, 1.0),
		minf(act.age / burst.threads, 1.0)
	)
	for id: int in burst.allies:
		if id != act.source and drawer.standing(id):
			var to: Vector2 = drawer.middle_of(id)
			var runs: int = floori(act.age * RUNS)
			ShellbackLight.thread(drawer, tone(), burst.middle, to, ends, runs)


func _draw_drops(act: ClassDrawer.Act, burst: Burst) -> void:
	var falling: float = (act.age - burst.drops + DROPS_FALL) / DROPS_FALL
	if burst.closed == null and falling >= 0.0 and falling <= 1.0:
		for id: int in burst.allies:
			if drawer.standing(id):
				ShellbackLight.drops(drawer, tone(), drawer.head_of(id), falling)
	var since: float = act.age - burst.closed_at
	if burst.closed == null or since < 0.0 or since >= CLOSED:
		return
	if since > CLOSES and DrawerMath.blinked(since - CLOSES):
		return
	for i: int in burst.closed.ids.size():
		var half := Vector2(ROUND_IT.x, drawer.height_of(burst.closed.ids[i]) * 0.5 + ROUND_IT.y)
		var middle: Vector2 = struck_at(burst.closed, i)
		ShellbackLight.close_round(drawer, tone(), middle, half, since / CLOSES)


func _draw_arm(act: ClassDrawer.Act, burst: Burst) -> void:
	var since: float = act.age - burst.licks
	if burst.strongest < 0 or since < -WHIPS or since >= STICKS + BACK:
		return
	if not drawer.standing(burst.strongest):
		return
	var out: float = pow(clampf(1.0 + since / WHIPS, 0.0, 1.0), 1.5)
	if since > STICKS:
		out = 1.0 - (since - STICKS) / BACK
	var to: Vector2 = drawer.middle_of(burst.strongest)
	if burst.each.has(burst.strongest):
		to += _up(burst.each[burst.strongest], act.age)
	ShellbackLight.arm(drawer, tone(), burst.middle, to, out)


## The spots before the eyes of enemy [param id]: they drift about, one or another out for a
## moment, and fade as time goes by.
func _draw_spots(act: ClassDrawer.Act, burst: Burst, id: int) -> void:
	var one: Struck = burst.each[id]
	var since: float = act.age - one.dazzled
	if since < 0.0 or act.age >= one.sees or not drawer.standing(id):
		return
	var colour: Color = tone().colour
	if since < HOT_FOR:
		colour = Color.WHITE if since < WHITE_FOR else tone().hot
	var sprite: CharacterSprite = drawer.world().character(id)
	var eyes: Vector2 = drawer.middle_of(id).lerp(drawer.head_of(id), 0.3) + _up(one, act.age)
	eyes.x += 3.0 * sprite.seat.facing
	for i: int in SPOTS:
		var turn: float = since * DRIFTS_ROUND + TAU * i / SPOTS + id
		if fposmod(since / BLINKS + float(i) / SPOTS, 1.0) >= BLINKED:
			var at: Vector2 = eyes + Vector2(cos(turn), sin(turn * 1.3)) * DRIFTS
			var radius: int = 2 if i == 0 and since < HOT_FOR else 1
			ShellbackLight.round_spot(drawer, at, radius, colour)
