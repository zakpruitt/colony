class_name ClockmakerWindUp
extends ClockmakerLook
## Wind Up. While it winds up, a key flies from the watch to the ally's back, growing as it comes
## ("coming"). There it turns a notch at a time, to a tick, and as the ally strikes faster it spins
## the other way, with a jolt at each of its blows, whose poses hang behind it as small ghosts. As
## the haste ends, or the ally falls, or the fight ends, the key drops and lies on the floor
## ("key").
##
## Overwound: the key shakes, and springs stick out of the back. Spare Spring: a smaller key in the
## back of whoever is wound up too ("spare"). Loose Cog: a wheel jumps out of the back in time to
## land on the nearest enemy as its blow does, and falls there ("cog"). Cuckoo: two doors open over
## the key, and the bird is at the enemy as its blow lands and goes back in ("bird"). Well Oiled:
## drops of oil fall behind the ally, and it slides back a little at each dodge.


## What one key has done and is to do. Times are seconds after the use.
class Wound:
	extends RefCounted
	## When its ally strikes faster than before, and when that is over.
	var faster := PackedFloat32Array()
	var over: float = 0.0
	## When it is overwound, each of its cogs lands, how many have, and its bird does.
	var overwound: float = INF
	var cogs := PackedFloat32Array()
	var landed: int = 0
	var bird: float = INF
	var oiled: bool = false
	var small: bool = false
	## Radians it has spun back, and those of its ally's last blow still to spin.
	var spun: float = 0.0
	var jolt: float = 0.0
	## How many blows of its ally's are shown, and how many ticks said.
	var blows: int = 0
	var ticks: int = 0
	## Where the ally's back is, or was when last seen, and which way that is.
	var at: Vector2 = Vector2.ZERO
	var way: float = -1.0
	## The age it began to fall at.
	var falls: float = INF
	## The drops of oil on the floor: where, and since when.
	var oil := PackedVector3Array()
	## The age its ally last slid at.
	var slid: float = -INF


## A bird on its way back to the ally it came out of.
class Out:
	extends RefCounted
	var ally: int = -1
	var struck: Vector2 = Vector2.ZERO


const ID: StringName = &"wind_up"
const OVERWOUND: StringName = &"overwound"
const LOOSE_COG: StringName = &"loose_cog"
const CUCKOO: StringName = &"cuckoo"
const WELL_OILED: StringName = &"well_oiled"
## Where the key goes in, from the ally's feet, the way it faces, and where the doors are.
const BACK: Vector2 = Vector2(-7, -15)
const DOORS: Vector2 = Vector2(-10, -28)
## How high the key's way over there goes, and the share of the way that it is a small one.
const COMES_OVER: float = 14.0
const COMES_SMALL: float = 0.55
## The notches it is wound: how many, the seconds of each, the radians it turns in the first half of
## one and by its end, and the notches that tick, by how many went before.
const NOTCHES: int = 5
const NOTCH: float = 0.24
const NOTCH_TURN: float = 0.6
const NOTCH_WHOLE: float = 1.25
const TICKS: Array[int] = [0, 2, 4]
const SAID_OVER: Vector2 = Vector2(-3, -8)
## Radians a second it spins back, by how often its ally has become faster; and those of a blow's
## jolt, with the share of what is left of it that goes in a second.
const SPINS: Array[float] = [1.5, 4.0, 9.0]
const JOLT: float = 2.2
const JOLT_GOES: float = 14.0
## The ghosts behind the ally at each blow, one more each time it becomes faster: how far apart they
## stand, what share of its pixels the first has and each has of the one before, how long the first
## lasts and how much longer each next one, and how soon those of the blow before are gone.
const TRAIL_APART: float = 6.0
const TRAIL_FROM: float = 0.5
const TRAIL_SHARE: float = 0.6
const TRAIL_LASTS: float = 0.45
const TRAIL_LONGER: float = 0.12
const TRAIL_GIVES_WAY: float = 0.12
## Overwound: how often it shakes a second, and the springs, by where each ends from the key's
## place, the way of the back: out past the key.
const SHAKES: float = 14.0
const SPRINGS: PackedVector2Array = [Vector2(3, -13), Vector2(13, -10), Vector2(12, 9)]
## Loose Cog and Cuckoo: seconds from the back to the enemy, how high over the way there, how fast a
## wheel turns, and the seconds it falls after its blow.
const FLIES: float = 0.45
const FLIES_OVER: float = 22.0
const WHEELS: float = 16.0
const COG_FALLS: float = 0.4
## Seconds before its blow that the doors begin to open and that the bird is out; how long they
## take; how long it is on its way back in; and how long they take to shut behind it and blink out.
const DOORS_OPEN: float = 0.6
const DOORS_TAKE: float = 0.15
const BIRD_OUT: float = 0.15
const BIRD_BACK: float = 0.45
const DOORS_CLOSE: float = 0.4
## Well Oiled: seconds between drops, how long one falls and lies, how wide it lies and how many do
## at most; and the slide's seconds and pixels.
const DRIPS: float = 0.55
const OIL_WIDE: int = 9
const DRIP_FALLS: float = 0.18
const OIL_LIES: float = 1.5
const MOST_OIL: int = 4
const SLIDES: float = 0.35
const SLID: float = 5.0
## The key's end: how fast it falls, how high it hops, and how long it is seen from then.
const PULL: float = 420.0
const HOPS: float = 3.0
const HOP_TAKES: float = 0.14
const DROPS: float = 1.0


func started(event: SimEvent, ability: AbilityDef) -> void:
	drawer.begin(&"coming", event, ability.windup + 0.1)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var coming: ClassDrawer.Act = drawer.find(&"coming", event.source_id)
	if coming != null:
		coming.life = coming.age
	var wound := Wound.new()
	for effect: AbilityEffect in ability.effects:
		var hastes: bool = effect.status == AbilityEffect.Status.HASTED
		if effect.does != AbilityEffect.Does.STATUS or not hastes:
			continue
		if effect.lands != AbilityEffect.Lands.TARGET:
			continue
		wound.over = maxf(wound.over, effect.delay + effect.seconds)
		if effect.delay > 0.0:
			wound.faster.append(effect.delay)
	wound.faster.sort()
	var more: AbilityEffect = DrawerEffects.added_by(ability, OVERWOUND)
	wound.overwound = more.delay if more != null else INF
	var cogs: AbilityEffect = DrawerEffects.added_by(ability, LOOSE_COG)
	for i: int in maxi(cogs.repeats, 1) if cogs != null else 0:
		wound.cogs.append(cogs.delay + i * cogs.every)
	var cuckoo: AbilityEffect = DrawerEffects.added_by(ability, CUCKOO)
	wound.bird = cuckoo.delay if cuckoo != null else INF
	wound.oiled = DrawerEffects.added_by(ability, WELL_OILED) != null
	_turn_in(&"key", event, wound)


## The other one wound up has a small key.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"key", event.source_id)
	var hasted: bool = event.status == AbilityEffect.Status.HASTED
	if act == null or not hasted or event.target_id == act.target:
		return
	var wound := Wound.new()
	wound.small = true
	wound.over = (drawer.shape_of(act) as Wound).over
	_turn_in(&"spare", event, wound)


func _turn_in(look: StringName, event: SimEvent, wound: Wound) -> void:
	var act: ClassDrawer.Act = drawer.begin(look, event, wound.over + DROPS)
	var blow: ClockmakerPoses.LastBlow = drawer.poses().of(event.target_id)
	wound.blows = blow.count if blow != null else 0
	drawer.keep(act, wound)
	_follow(act, wound)
	_say_tick(act, wound)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"key", event.source_id)
	var wound: Wound = drawer.shape_of(act) as Wound if act != null else null
	if augment == LOOSE_COG:
		if wound != null:
			wound.landed += 1
		var cog: ClassDrawer.Act = drawer.begin(&"cog", event, COG_FALLS)
		cog.at = drawer.reached_at(0, true)
		_burst(cog.at)
	elif augment == CUCKOO:
		var out := Out.new()
		out.struck = drawer.reached_at(0, true)
		_burst(out.struck)
		if wound != null:
			wound.bird = INF
			out.ally = act.target
			drawer.keep(drawer.begin(&"bird", event, BIRD_BACK + DOORS_CLOSE), out)


## A few sparks where a wheel or the bird strikes.
func _burst(at: Vector2) -> void:
	var colours: PackedColorArray = spark_colours()
	for i: int in 7:
		var way: Vector2 = Vector2.from_angle(drawer.rng().randf() * TAU)
		var speed: float = drawer.rng().randf_range(30.0, 75.0)
		drawer.spark(at, way * speed, colours[i % colours.size()], 0.3, 60.0, 2.0)


## One wound up with oil slides back as it dodges.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.MISSED or event.flag:
		return
	for act: ClassDrawer.Act in drawer._acts:
		var wound: Wound = drawer.shape_of(act) as Wound
		if act.look != &"key" or act.target != event.target_id or wound == null:
			continue
		if wound.oiled and wound.falls == INF:
			wound.slid = act.age


## An ally that slides goes back a little and comes forward again.
func _slide(act: ClassDrawer.Act, wound: Wound) -> void:
	var share: float = (act.age - wound.slid) / SLIDES
	if share < 1.0:
		draw_aside(act.target, -SLID * facing_of(act.target) * (1.0 - DrawerMath.ease_out(share)))


func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look != &"key" and act.look != &"spare":
		return
	var wound: Wound = drawer.shape_of(act) as Wound
	_slide(act, wound)
	if wound.falls < INF:
		return
	if act.age >= wound.over or not drawer.standing(act.target):
		_let_fall(act, wound)
		return
	_follow(act, wound)
	if act.age < NOTCHES * NOTCH:
		_say_tick(act, wound)
	else:
		wound.spun += (SPINS[_stage(act, wound)] + wound.jolt * JOLT_GOES) * delta
		wound.jolt = maxf(wound.jolt * (1.0 - JOLT_GOES * delta), 0.0)
	_watch_blows(act, wound)
	if wound.oiled:
		_drip(act, wound)


## Notes where the back of [param act]'s ally is.
func _follow(act: ClassDrawer.Act, wound: Wound) -> void:
	var facing: float = facing_of(act.target)
	wound.way = -facing
	var body: Vector2 = feet_of(act.target, act.at) + shift_of(act.target)
	wound.at = body + Vector2(BACK.x * facing, BACK.y)


## How often the ally of [param act] has become faster, as [constant SPINS] counts it.
func _stage(act: ClassDrawer.Act, wound: Wound) -> int:
	if act.age >= wound.overwound:
		return SPINS.size() - 1
	var stage: int = 0
	for at: float in wound.faster:
		stage += 1 if act.age >= at else 0
	return mini(stage, SPINS.size() - 1)


## The key ticks as it comes to each of [constant TICKS]; a small one is not heard.
func _say_tick(act: ClassDrawer.Act, wound: Wound) -> void:
	if wound.small or wound.ticks >= TICKS.size():
		return
	if act.age >= TICKS[wound.ticks] * NOTCH:
		wound.ticks += 1
		var over := Vector2(SAID_OVER.x * -wound.way, SAID_OVER.y)
		SmallWord.say(drawer.world(), "TICK", wound.at + over, act.source)


## Each blow of the ally's jolts its key, and leaves a ghost of how it stood behind it, or more the
## faster it strikes.
func _watch_blows(act: ClassDrawer.Act, wound: Wound) -> void:
	var blow: ClockmakerPoses.LastBlow = drawer.poses().of(act.target)
	if blow == null or blow.count == wound.blows:
		return
	wound.blows = blow.count
	wound.jolt += JOLT
	for node: Node2D in drawer.world().fx.nodes(ClockmakerGhost.BUDGET):
		var before := node as ClockmakerGhost
		if before.faint and before.of == act.target:
			before.goes_in(TRAIL_GIVES_WAY)
	var share: float = TRAIL_FROM
	for i: int in 1 if wound.small else _stage(act, wound) + 1:
		var ghost: ClockmakerGhost = ghost_of(act.target)
		if ghost == null:
			return
		ghost.pale()
		ghost.first.like(blow.back)
		ghost.facing = blow.facing
		ghost.posed = blow.facing
		ghost.share = share
		ghost.aside.x = -(i + 1) * TRAIL_APART * blow.facing
		ghost.goes_in(TRAIL_LASTS + i * TRAIL_LONGER)
		share *= TRAIL_SHARE


func _drip(act: ClassDrawer.Act, wound: Wound) -> void:
	var last: float = wound.oil[-1].z if not wound.oil.is_empty() else -DRIPS
	if act.age - last < DRIPS:
		return
	if wound.oil.size() == MOST_OIL:
		wound.oil.remove_at(0)
	wound.oil.append(Vector3(wound.at.x, wound.at.y, act.age))


func _let_fall(act: ClassDrawer.Act, wound: Wound) -> void:
	wound.falls = act.age
	act.life = act.age + DROPS


## The fight is over: a key falls out, and what struck falls or goes back in.
func ending(act: ClassDrawer.Act) -> void:
	var wound: Wound = drawer.shape_of(act) as Wound
	if wound != null and wound.falls == INF:
		_let_fall(act, wound)


# --- What is seen -------------------------------------------------------------


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"coming":
			_draw_coming(act)
		&"key", &"spare":
			_draw_key(act)
		&"cog":
			_draw_cog_off(act)
		&"bird":
			_draw_bird_back(act)


func _draw_coming(act: ClassDrawer.Act) -> void:
	var facing: float = facing_of(act.target)
	var back: Vector2 = feet_of(act.target, act.at) + Vector2(BACK.x * facing, BACK.y)
	var share: float = clampf(act.age / maxf(act.life - 0.1, 0.01), 0.0, 1.0)
	var from: Vector2 = watch_of(act)
	var at: Vector2 = _over(from, back, share, COMES_OVER)
	var turned: float = act.age * 18.0
	ClockmakerWorks.key(drawer, at, -facing, turned, lines, share < COMES_SMALL)
	for i: int in 3:
		var behind: float = share - 0.1 * (i + 1)
		if behind > 0.0:
			drawer.px(_over(from, back, behind, COMES_OVER), lines.hot if i == 0 else lines.colour)


## The place [param share] of the way from [param from] to [param to], over a bow [param high]
## pixels high.
static func _over(from: Vector2, to: Vector2, share: float, high: float) -> Vector2:
	return from.lerp(to, share) - Vector2(0.0, sin(share * PI) * high)


func _draw_key(act: ClassDrawer.Act) -> void:
	var wound: Wound = drawer.shape_of(act) as Wound
	_draw_oil(act, wound)
	if wound.falls < INF:
		_draw_falling(act.age - wound.falls, wound)
		return
	var at: Vector2 = wound.at
	if act.age >= wound.overwound:
		var side: float = 1.0 if fposmod(act.age * SHAKES, 1.0) < 0.5 else -1.0
		for i: int in SPRINGS.size():
			var end: Vector2 = SPRINGS[i] + Vector2(0.0, side * (1.0 if i % 2 == 0 else -1.0))
			var tip: Vector2 = at + Vector2(end.x * wound.way, end.y)
			ClockmakerWorks.spring(drawer, at, tip, lines.colour)
			drawer.px(tip, Color.WHITE)
		at.y += side * 0.5
		at.x += side
	ClockmakerWorks.key(drawer, at, wound.way, _phase(act, wound), lines, wound.small)
	for i: int in wound.cogs.size():
		var left: float = wound.cogs[i] - act.age
		if i >= wound.landed and left > 0.0 and left < FLIES:
			_draw_cog_out(act, wound, 1.0 - left / FLIES)
	if act.age > wound.bird - DOORS_OPEN:
		_draw_bird_out(act, wound)


## How far the key of [param act] is turned, in radians: a notch at a time as it is wound, then
## back.
func _phase(act: ClassDrawer.Act, wound: Wound) -> float:
	var notches: float = minf(act.age / NOTCH, NOTCHES)
	var into: float = clampf(fposmod(notches, 1.0) * 2.0, 0.0, 1.0)
	return floorf(notches) * NOTCH_WHOLE + NOTCH_TURN * into - wound.spun


func _draw_falling(since: float, wound: Wound) -> void:
	if since > DROPS - 0.25 and DrawerMath.blinked(since):
		return
	var lies_at: float = drawer.floor_row() - 1.0
	var takes: float = sqrt(maxf(lies_at - wound.at.y, 0.0) * 2.0 / PULL)
	if since < takes:
		var at := Vector2(wound.at.x, wound.at.y + 0.5 * PULL * since * since)
		ClockmakerWorks.key(drawer, at, wound.way, since * 12.0, lines, wound.small)
		return
	var hop: float = clampf((since - takes) / HOP_TAKES, 0.0, 1.0)
	var rests := Vector2(wound.at.x, lies_at - sin(hop * PI) * HOPS)
	ClockmakerWorks.fallen_key(drawer, rests, wound.way, lines, wound.small)


func _draw_cog_out(act: ClassDrawer.Act, wound: Wound, share: float) -> void:
	var foe: int = nearest_to(act.source)
	if foe < 0:
		return
	var at: Vector2 = _over(wound.at, drawer.middle_of(foe), share, FLIES_OVER)
	ClockmakerWorks.cog(drawer, at, act.age * WHEELS, lines)
	for i: int in 3:
		var behind: float = share - 0.09 * (i + 1)
		if behind > 0.0:
			var there: Vector2 = _over(wound.at, drawer.middle_of(foe), behind, FLIES_OVER)
			drawer.px(there, lines.hot if i == 0 else lines.colour)


## A wheel that has struck springs off, and falls to the floor beside the one it struck.
func _draw_cog_off(act: ClassDrawer.Act) -> void:
	var share: float = act.age / act.life
	if share > 0.7 and DrawerMath.blinked(act.age):
		return
	var rests := Vector2(act.at.x - act.facing * 9.0, drawer.floor_row() - 4.0)
	var at: Vector2 = act.at.lerp(rests, share) - Vector2(0.0, sin(share * PI) * 9.0)
	ClockmakerWorks.cog(drawer, at, -act.age * WHEELS, lines)


## The doors over the key, and the bird on its spring out of them.
func _draw_bird_out(act: ClassDrawer.Act, wound: Wound) -> void:
	var facing: float = -wound.way
	var home: Vector2 = feet_of(act.target, act.at) + Vector2(DOORS.x * facing, DOORS.y)
	var since: float = act.age - wound.bird + DOORS_OPEN
	ClockmakerWorks.doors(drawer, home, minf(since / DOORS_TAKE, 1.0), lines)
	var foe: int = nearest_to(act.source)
	var out: float = 1.0 - (wound.bird - act.age) / BIRD_OUT
	if out <= 0.0 or foe < 0:
		return
	_draw_bird(home, home.lerp(drawer.middle_of(foe), minf(out, 1.0)), facing)


func _draw_bird_back(act: ClassDrawer.Act) -> void:
	if act.age > BIRD_BACK + DOORS_TAKE and DrawerMath.blinked(act.age):
		return
	var out: Out = drawer.shape_of(act) as Out
	var facing: float = facing_of(out.ally)
	var home: Vector2 = feet_of(out.ally, act.from) + Vector2(DOORS.x * facing, DOORS.y)
	var shut: float = clampf((act.age - BIRD_BACK) / DOORS_TAKE, 0.0, 1.0)
	ClockmakerWorks.doors(drawer, home, 1.0 - shut, lines)
	var back: float = act.age / BIRD_BACK
	if back < 1.0:
		_draw_bird(home, out.struck.lerp(home, back * back), facing)


func _draw_bird(home: Vector2, at: Vector2, facing: float) -> void:
	ClockmakerWorks.spring(drawer, home, at, lines.colour)
	ClockmakerWorks.bird(drawer, at, facing, lines)


## The drops that fall and lie, and the line its ally slides on.
func _draw_oil(act: ClassDrawer.Act, wound: Wound) -> void:
	var row: float = drawer.floor_row() - 1.0
	for drop: Vector3 in wound.oil:
		var since: float = act.age - drop.z
		if since < DRIP_FALLS:
			var y: float = lerpf(drop.y, row, since * since / (DRIP_FALLS * DRIP_FALLS))
			ClockmakerWorks.drop(drawer, Vector2(drop.x, y), lines)
		elif since < OIL_LIES and not (since > OIL_LIES - 0.3 and DrawerMath.blinked(since)):
			ClockmakerWorks.oil(drawer, Vector2(drop.x, row), OIL_WIDE, lines)
	var slid: float = act.age - wound.slid
	if slid < SLIDES:
		var feet: Vector2 = feet_of(act.target, act.at)
		var long: float = 14.0 * (1.0 - slid / SLIDES)
		var from: float = feet.x + wound.way * 4.0
		drawer.line(Vector2(from, row), Vector2(from - wound.way * long, row), lines.hot)
