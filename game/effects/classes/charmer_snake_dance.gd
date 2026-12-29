class_name CharmerSnakeDance
extends CharmerLook
## Snake Dance. It lifts its flute and plays ("dance"): notes float over to every enemy, the snake
## comes out from the hood and sways, and they sway along with it, a spiral turning before their
## eyes ("swayed"). On the last note the snake shoots along the line and bites them all ("bitten").
## The flute comes down for a step or a strike; what has been played goes on.
##
## Second Verse: they sway on after the bite, and notes go round their heads. Off Key: the notes are
## bent, and burst on their heads ("burst"). Two Left Feet: they knock into each other, and one
## alone falls over its own feet ("bumped", [CharmerBumps]). Slow Number: long low notes hang round
## the feet of whoever is slowed ("low"). Fangs Out: two long fangs come down over each of them.


## One tune, from its wind-up on. Times are of its act, in game seconds.
class Tune:
	extends RefCounted
	## When it is used, as the wind-up has it until it has been.
	var used: float = 0.0
	var is_used: bool = false
	## The tick of the bite, what it is, and when it has bitten; whether the snake shoots out, and how
	## far.
	var due: int = 0
	var from: int = 0
	var bite: AbilityEffect
	var bitten: float = INF
	var strikes: bool = false
	var there: Vector2 = Vector2.ZERO
	## Until when the flute is played, and the snake sways; how far that is out, from 0 to 1.
	var plays: float = INF
	var sways: float = INF
	var out: float = 0.0
	## How many notes it has, and which leaves next.
	var notes: int = NOTES
	var next: int = 0
	## Of each that has left: which it is, when it left and will be there, and where it left.
	var which := PackedInt32Array()
	var left := PackedFloat32Array()
	var lands := PackedFloat32Array()
	var froms := PackedVector2Array()
	## Whether they are bent, and the last of them is a long one.
	var bent: bool = false
	var low: bool = false
	## Where its hero stood in the last frame, and when it last stepped.
	var stood: float = INF
	var stepped: float = -INF

	## Goes on from [param before], [param after] seconds into that: the snake is out as far, and the
	## notes that are on their way fly on.
	func follow(before: Tune, after: float) -> void:
		out = before.out
		for i: int in before.which.size():
			which.append(before.which[i])
			left.append(before.left[i] - after)
			lands.append(before.lands[i] - after)
			froms.append(before.froms[i])


## Those who sway, each until its own end; when they knock into each other, and who into whom; and
## from when notes go round their heads. Times are of the act.
class Swayed:
	extends RefCounted
	var ids := PackedInt32Array()
	var ends := PackedFloat32Array()
	var knocks: float = INF
	var bumps: CharmerBumps
	var circled: float = INF


const ID: StringName = &"snake_dance"
const SECOND_VERSE: StringName = &"second_verse"
const OFF_KEY: StringName = &"off_key"
const SLOW_NUMBER: StringName = &"slow_number"
const TWO_LEFT_FEET: StringName = &"two_left_feet"
## The pose in which it plays, where the flute ends in it, ahead of its feet and over them, and how
## long after a step it is taken up again.
const PLAYS: StringName = &"play"
const BELL := Vector2(11, -9)
const SETTLES: float = 0.12
## The tune: seconds from one beat to the next, how many notes there are, the first at the use and
## the last at the bite, and when each leaves the flute, in seconds after the use. The two after
## those are the second verse's.
const BEAT: float = 0.4
const NOTES: int = 5
const LEAVES: Array[float] = [-0.42, -0.18, 0.06, 0.3, 0.54, 1.45, 1.69]
## Seconds the flute stays up after its last note.
const ENDS: float = 0.18
## How high a note flies on its way, at least and how much more at the most, and how far it wavers,
## one off key further.
const HIGH := Vector2(7, 9)
const WAVERS: float = 1.0
const WAVERS_BENT: float = 3.0
## How far over the eyes a note is as it arrives, and over the floor a long low one; and how far to
## the side of its middle the one that finds its enemy lying down.
const OVER_EYES: float = 3.0
const OVER_FLOOR: float = 2.0
const BESIDE: float = 6.0
## The snake: where its head is, ahead of where it rests, how far it swings to and fro there and
## dips, how high it bows, and in how many seconds it is out.
const OUT := Vector2(11, 0)
const SWINGS: float = 6.0
const DIPS: float = 2.0
const BOW: float = 2.0
const COMES: float = 0.3
## Those who sway: seconds to and fro and back, how far they lean, in radians, and go, how much
## thinner and taller they stand, and how soon they are in it and out of it again; and how far a
## guardian leans and goes.
const SWAYS: float = 0.8
const LEANS: float = 0.3
const GOES: float = 3.0
const RAPT := Vector2(0.92, 1.12)
const EASES: float = 0.15
const HEAVY_LEANS: float = 0.12
const HEAVY_GOES: float = 2.0
## The spiral before their eyes: its dots, how far apart they are and further out each is than the
## one before it, how fast it turns, and how many of the last are bright.
const DOTS: int = 11
const DOT_TURNS: float = 0.95
const DOT_OUT: float = 0.4
const SPINS: float = 7.0
const BRIGHT: int = 2
## Up to so many enemies have two notes going round each head, and hanging at each pair of feet;
## each of more has one.
const FEW: int = 3
## The notes round a head: how far off, how high over it, and how fast they go.
const ROUND := Vector2(9, 3)
const ROUND_UP: float = 3.0
const ROUND_GOES: float = 5.0
## Seconds they take to come together before they knock, and those after it for which they see no
## spiral.
const MEETS: float = 0.2
const WAKES: float = 0.4
## A note that bursts: for how long, how long its rays are, and the bits that fly off it, how fast
## and for how long.
const BURSTS: float = 0.13
const RAYS: int = 3
const RAY: float = 5.0
const BITS: int = 2
const FAST: float = 55.0
const BIT_LIFE: float = 0.3
## Whoever is bitten hops: for how long, how high, and how far over; a guardian shudders a while.
const HOP: float = 0.36
const HOPS: float = 9.0
const TIPS: float = 0.3
const SHUDDERS: float = 0.2
## Low notes: how far round the feet they hang, how fast they go to and fro, and the slow wave under
## them: how long it is each way, and how fast it runs.
const HANGS: float = 8.0
const HANGS_GO: float = 1.3
const WAVE: int = 11
const WAVE_RUNS: float = 3.0


## When whoever it was for fell and it is begun again, the snake stays out, and what it has played
## goes on.
func started(event: SimEvent, ability: AbilityDef) -> void:
	var before: ClassDrawer.Act = drawer.find(&"dance", event.source_id)
	var act: ClassDrawer.Act = _take_up(event, ability)
	var was: Tune = drawer.shape_of(before) as Tune if before != null else null
	if was != null and not was.is_used:
		(drawer.shape_of(act) as Tune).follow(was, before.age)
		before.life = 0.0


## When only whoever it was for fell, it plays on until the next wind-up can have begun. Else the
## snake draws back.
func dropped(act: ClassDrawer.Act) -> bool:
	if may_begin_again(act):
		var tune := drawer.shape_of(act) as Tune
		tune.plays = act.age + HANGS_ON
		tune.sways = act.age
		act.life = act.age + COMES
		drawer.figures.take(act)
		return true
	act.life = act.age + CharmerNeck.HURRIES
	return neck.is_out(act)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.find(&"dance", event.source_id)
	if act == null or (drawer.shape_of(act) as Tune).is_used:
		act = _take_up(event, ability)
	var tune := drawer.shape_of(act) as Tune
	tune.is_used = true
	tune.used = act.age
	tune.from = event.tick
	tune.bite = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	tune.due = DrawerEffects.last_landing(tune.bite, event.tick)
	tune.plays = act.age + LEAVES[tune.notes - 1] + ENDS
	var bites: float = act.age + when(tune.due, tune.from)
	var second: AbilityEffect = DrawerEffects.added_by(ability, SECOND_VERSE)
	tune.sways = bites if second == null else act.age + second.seconds
	act.life = maxf(bites + CharmerNeck.STAYS + CharmerNeck.HOMES, tune.sways + COMES) + SLACK
	var swayed: ClassDrawer.Act = drawer.begin(&"swayed", event, tune.sways - act.age)
	var those := Swayed.new()
	if second != null:
		those.circled = when(tune.due, tune.from)
	var bumps: AbilityEffect = DrawerEffects.added_by(ability, TWO_LEFT_FEET)
	if bumps != null:
		those.knocks = bumps.delay
	drawer.keep(swayed, those)


## It lifts its flute.
func _take_up(event: SimEvent, ability: AbilityDef) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"dance", event, ability.windup + SLACK)
	drawer.figures.take(act)
	var tune := Tune.new()
	drawer.keep(act, tune)
	tune.used = ability.windup
	tune.notes = NOTES if DrawerEffects.added_by(ability, SECOND_VERSE) == null else LEAVES.size()
	tune.bent = DrawerEffects.added_by(ability, OFF_KEY) != null
	tune.low = DrawerEffects.added_by(ability, SLOW_NUMBER) != null
	return act


## Somebody is stunned by it, and sways.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"swayed", event.source_id)
	if act == null or event.status != AbilityEffect.Status.STUNNED:
		return
	var those := drawer.shape_of(act) as Swayed
	var ends: float = act.age + when(event.amount, 0)
	act.life = maxf(act.life, ends)
	var index: int = those.ids.find(event.target_id)
	if index < 0:
		those.ids.append(event.target_id)
		those.ends.append(ends)
	else:
		those.ends[index] = maxf(those.ends[index], ends)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var those: Reached = those_reached()
	match augment:
		ID:
			var act: ClassDrawer.Act = drawer.find(&"dance", event.source_id)
			if act != null:
				(drawer.shape_of(act) as Tune).bitten = act.age
			var bitten: ClassDrawer.Act = drawer.begin(&"bitten", event, HOP)
			var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
			var bite: AbilityEffect = DrawerEffects.own_later(held, AbilityEffect.Does.DAMAGE)
			bitten.reach = 1.0 if bite.critical else 0.0  # its long fangs are out
			drawer.keep(bitten, those)
		OFF_KEY:
			drawer.keep(drawer.begin(&"burst", event, BURSTS), those)
			for id: int in those.ids:
				_throw_bits(id)
		TWO_LEFT_FEET:
			var swayed: ClassDrawer.Act = drawer.find(&"swayed", event.source_id)
			var bumps: CharmerBumps
			if swayed != null:
				bumps = (drawer.shape_of(swayed) as Swayed).bumps
			if bumps == null:
				bumps = CharmerBumps.new(self, those.ids)
			drawer.keep(drawer.begin(&"bumped", event, bumps.lasts()), bumps)
		SLOW_NUMBER:
			drawer.keep(drawer.begin(&"low", event, effect.seconds), those)


func ending(act: ClassDrawer.Act) -> void:
	match act.look:
		&"dance":
			DrawerMath.play_out(act, act.age + CharmerNeck.HURRIES if neck.is_out(act) else 0.0)
		&"swayed", &"low":
			act.end_tick = 0


func tick(act: ClassDrawer.Act, delta: float) -> void:
	match act.look:
		&"dance":
			_tend(act, drawer.shape_of(act) as Tune, delta)
		&"swayed":
			_sway(act, drawer.shape_of(act) as Swayed)
		&"bumped":
			(drawer.shape_of(act) as CharmerBumps).recoil(act.age)
		&"bitten":
			_hop(act, drawer.shape_of(act) as Reached)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"dance":
			_draw_dance(act, drawer.shape_of(act) as Tune)
		&"swayed":
			_draw_spirals(act, drawer.shape_of(act) as Swayed)
		&"burst":
			_draw_bursts(act, drawer.shape_of(act) as Reached)
		&"bumped":
			(drawer.shape_of(act) as CharmerBumps).draw_stars(act.age)
		&"bitten":
			jaws.long = act.reach > 0.0
			jaws.draw_shut(drawer.shape_of(act) as Reached, act.age)
		&"low":
			_draw_low(act, drawer.shape_of(act) as Reached)


# --- The tune ---------------------------------------------------------------------


## Holds the flute up while it plays and nothing else moves its hero, sends the notes, and has the
## snake out for as long as it sways or bites.
func _tend(act: ClassDrawer.Act, tune: Tune, delta: float) -> void:
	if tune.is_used and tune.bitten == INF and now() >= tune.due:
		tune.bitten = act.age  # and nobody was there
	var sprite: CharacterSprite = drawer.figures.of(act)
	var is_up: bool = sprite != null and act.age < tune.plays and _is_free(act, tune, sprite)
	if is_up:
		sprite.hold_pose(PLAYS)
	while tune.next < tune.notes and act.age >= tune.used + LEAVES[tune.next]:
		if is_up:
			tune.which.append(tune.next)
			tune.left.append(act.age)
			tune.lands.append(tune.used + BEAT * tune.next)
			tune.froms.append(sprite.position + BELL * Vector2(sprite.seat.facing, 1.0))
		tune.next += 1
	if sprite == null:
		return
	tune.out = move_toward(tune.out, 1.0 if act.age < tune.sways else 0.0, delta / COMES)
	var left: float = _left(act, tune)
	if tune.bitten == INF and CharmerNeck.is_biting(left):
		var aimed: int = furthest_reached(
			tune.bite, act.source, act.source, sprite.position.x, act.facing
		)
		tune.strikes = aimed >= 0
		if tune.strikes:
			tune.there = seen_middle(aimed) - Vector2(CharmerNeck.SHORT * act.facing, 0.0)
	if tune.out > 0.0 or (tune.strikes and CharmerNeck.is_biting(left)):
		CharmerNeck.take(sprite)


## Whether [param sprite] stands and does not strike, so that it can hold the flute.
func _is_free(act: ClassDrawer.Act, tune: Tune, sprite: CharacterSprite) -> bool:
	if tune.stood != INF and absf(sprite.position.x - tune.stood) > 0.01:
		tune.stepped = act.age
	tune.stood = sprite.position.x
	return not sprite.is_attacking() and act.age - tune.stepped > SETTLES


## Seconds to the bite of [param tune], or since it, below 0.
static func _left(act: ClassDrawer.Act, tune: Tune) -> float:
	if not tune.is_used:
		return INF
	if tune.bitten < INF:
		return tune.bitten - act.age
	return maxf(tune.used + when(tune.due, tune.from) - act.age, 0.0)


func _draw_dance(act: ClassDrawer.Act, tune: Tune) -> void:
	_draw_notes(act, tune)
	var left: float = _left(act, tune)
	if tune.is_used and tune.bitten == INF:
		jaws.long = tune.bite.critical
		jaws.draw_closing(tune.bite, act.source, act.source, left)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null:
		neck.go_home(act)
		return
	var way: float = sprite.seat.facing
	var turn: float = TAU * (act.age - tune.used) / SWAYS
	var rests: Vector2 = neck.rests_at(sprite)
	var sways: Vector2 = OUT + Vector2(SWINGS * sin(turn), DIPS * absf(sin(turn)))
	var base: Vector2 = rests + sways * Vector2(way, 1.0) * smoothstep(0.0, 1.0, tune.out)
	if tune.strikes and CharmerNeck.is_biting(left):
		neck.bite(act, base, tune.there, left)
	elif tune.out > 0.0:
		neck.stretch(act, base.round(), way, BOW * tune.out, false)


## The notes on their way: all of one beat leave the flute as one, and part for each enemy.
func _draw_notes(act: ClassDrawer.Act, tune: Tune) -> void:
	ink.clear()
	for i: int in tune.which.size():
		var gone: float = (act.age - tune.left[i]) / (tune.lands[i] - tune.left[i])
		if gone >= 1.0:
			continue
		var which: int = tune.which[i]
		var bent: bool = tune.bent and which > 0 and which < NOTES - 1
		var low: bool = tune.low and which == NOTES - 1
		var colour: Color = tone().hot if which % 2 == 0 else tone().colour
		for enemy: Combatant in enemies():
			if not drawer.faces.is_there(enemy.id):
				continue
			var to: Vector2 = _over_eyes(enemy.id)
			to.y = foot_row(enemy.id) - OVER_FLOOR if low else to.y
			var at: Vector2 = tune.froms[i].lerp(to, gone)
			at.y -= (HIGH.x + HIGH.y * chance(enemy.id * 5 + which, 1)) * sin(PI * gone)
			at.y += (WAVERS_BENT if bent else WAVERS) * sin(18.0 * gone + enemy.id)
			if low:
				CharmerNotes.lay(ink, CharmerNotes.LONG, at, tone().colour, tone().hot)
			elif bent:
				CharmerNotes.lay(ink, CharmerNotes.BENT, at, tone().colour, tone().hot)
			else:
				CharmerNotes.lay(ink, CharmerNotes.PLAIN, at, colour, tone().hot)
	ink.draw_on(drawer)


## Where a note comes to fighter [param id], who stands: over its eyes.
func _over_eyes(id: int) -> Vector2:
	var at: Vector2 = drawer.faces.eyes_of(id).get_center() - Vector2(0.0, OVER_EYES)
	var middle: float = seen_middle(id).x
	return Vector2(clampf(at.x, middle - BESIDE, middle + BESIDE), at.y)


# --- Those who dance --------------------------------------------------------------


## Has everyone who is stunned by it lean to and fro in time with the snake, and come together with
## the one beside it before they knock.
func _sway(act: ClassDrawer.Act, those: Swayed) -> void:
	var swing: float = sin(TAU * act.age / SWAYS) * act.facing
	for i: int in those.ids.size():
		var id: int = those.ids[i]
		if not _is_rapt(act, those, i):
			continue
		var much: float = minf(minf(act.age, those.ends[i] - act.age) / EASES, 1.0)
		var sprite: CharacterSprite = drawer.world().character(id)
		var heavy: bool = drawer.world().guardians.has(id)
		var by := Vector2((HEAVY_GOES if heavy else GOES) * swing * much, 0.0)
		var lean: float = (HEAVY_LEANS if heavy else LEANS) * swing * much
		sprite.loans.move_figure(by.round(), -lean * sprite.seat.facing)
		if not heavy:
			sprite.loans.squeeze(Vector2.ONE.lerp(RAPT, much))
	var left: float = those.knocks - act.age
	if left < MEETS and left > -SLACK:
		if those.bumps == null:
			those.bumps = CharmerBumps.new(self, those.ids)
		those.bumps.come(smoothstep(0.0, 1.0, 1.0 - left / MEETS))


## Whether the [param index]th of [param those] still sways.
func _is_rapt(act: ClassDrawer.Act, those: Swayed, index: int) -> bool:
	var id: int = those.ids[index]
	if act.age >= those.ends[index] or not drawer.standing(id):
		return false
	return has_status(id, AbilityEffect.Status.STUNNED)


## The spiral before the eyes of each, and the notes that go round its head after the bite.
func _draw_spirals(act: ClassDrawer.Act, those: Swayed) -> void:
	ink.clear()
	var knocked: float = act.age - those.knocks + MEETS
	var dots: int = 0 if knocked > 0.0 and knocked < MEETS + WAKES else DOTS
	for i: int in those.ids.size():
		var id: int = those.ids[i]
		if not _is_rapt(act, those, i) or not drawer.faces.is_there(id):
			continue
		var eyes: Vector2 = drawer.faces.eyes_of(id).get_center()
		for dot: int in dots:
			var turn: float = act.age * SPINS + dot * DOT_TURNS
			var at: Vector2 = eyes + Vector2.from_angle(turn) * (0.5 + dot * DOT_OUT)
			ink.put(at.round(), tone().hot if dot >= DOTS - BRIGHT else tone().colour)
		if act.age < those.circled:
			continue
		for note: int in _notes_each(those.ids):
			var turn: float = act.age * ROUND_GOES + PI * note + id
			var at: Vector2 = drawer.head_of(id) - Vector2(0.0, ROUND_UP)
			at += ROUND * Vector2(cos(turn), sin(turn))
			var colour: Color = tone().hot if note == 0 else tone().colour
			CharmerNotes.lay(ink, CharmerNotes.PLAIN, at, colour, tone().hot)
	ink.draw_on(drawer)


## Whoever was bitten hops; a guardian shudders.
func _hop(act: ClassDrawer.Act, those: Reached) -> void:
	var up: float = sin(PI * act.age / HOP)
	for id: int in those.ids:
		if not drawer.standing(id):
			continue
		var loans: SpriteLoans = drawer.world().character(id).loans
		if not drawer.world().guardians.has(id):
			loans.move_figure(Vector2(0.0, -HOPS * up).round(), TIPS * up)
		elif act.age < SHUDDERS:
			loans.move_figure(Vector2(1.0 if int(act.age * 30.0) % 2 == 0 else -1.0, 0.0))


# --- Its augments -----------------------------------------------------------------


## The bits of a note that burst on the head of fighter [param id].
func _throw_bits(id: int) -> void:
	if not drawer.standing(id):
		return
	var dice: RandomNumberGenerator = drawer.rng()
	var at: Vector2 = _over_eyes(id)
	for i: int in BITS:
		var out := Vector2(dice.randf_range(-1.0, 1.0), -dice.randf_range(0.3, 1.0)) * FAST
		drawer.spark(at, out, tone().colour, BIT_LIFE, 3.0 * FAST)


## The rays of the notes that have just burst on the heads.
func _draw_bursts(act: ClassDrawer.Act, those: Reached) -> void:
	var share: float = act.age / BURSTS
	var near: float = roundf(RAY * share)
	var far: float = roundf(RAY * minf(share * 2.0 + 0.4, 1.0))
	var colour: Color = tone().hot if share < 0.5 else tone().colour
	for i: int in those.ids.size():
		var at: Vector2 = those.at[i]
		if drawer.standing(those.ids[i]):
			at = _over_eyes(those.ids[i])
		for ray: int in RAYS:
			var way := Vector2.from_angle(-PI * (ray + 0.5) / RAYS)
			drawer.line(at + way * near, at + way * far, colour)


## How many notes each of [param ids] has.
static func _notes_each(ids: PackedInt32Array) -> int:
	return 2 if ids.size() <= FEW else 1


## The long low notes round the feet of each that is slowed, and the slow wave they lie on.
func _draw_low(act: ClassDrawer.Act, those: Reached) -> void:
	ink.clear()
	for id: int in those.ids:
		if not has_status(id, AbilityEffect.Status.SLOWED) or not drawer.faces.is_there(id):
			continue
		var feet := Vector2(drawer.world().character(id).position.x, foot_row(id))
		for x: int in range(-WAVE, WAVE + 1):
			var up: float = 1.5 + 1.5 * sin(x * 0.55 - act.age * WAVE_RUNS)
			ink.put((feet + Vector2(x, -up)).round(), tone().dim)
		for note: int in _notes_each(those.ids):
			var turn: float = act.age * HANGS_GO + PI * note + id
			var at: Vector2 = feet + Vector2(HANGS * cos(turn), -OVER_FLOOR - 1.0 - sin(2.0 * turn))
			CharmerNotes.lay(ink, CharmerNotes.LONG, at, tone().colour, tone().hot)
	ink.draw_on(drawer)
