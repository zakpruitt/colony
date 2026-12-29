class_name ShepherdSleeper
extends RefCounted
## An enemy that counts the Shepherd's sheep ([ShepherdCountingSheep]): how its figure is held as
## it looks up at one after another, sleeps, hangs its head for as long as it is drowsy, and wakes
## up cross; and what rises from it meanwhile. A guardian is too heavy for most of that: it nods.
## Times are the ages of the act that shows it.

## By how much a figure grows, over 1, as it looks up, sleeps, sleeps with heavy eyelids and hangs
## its head with them, and how far it is turned over then, in radians.
const UP: Vector2 = Vector2(-0.07, 0.12)
const SUNK: Vector2 = Vector2(0.12, -0.26)
const SUNK_LOW: Vector2 = Vector2(0.17, -0.36)
const HUNG: Vector2 = Vector2(0.04, -0.1)
const HUNG_OVER: float = 0.14
## The seconds it takes to sink and to get up again, and how it breathes meanwhile.
const SINKS: float = 0.18
const BREATHES: float = 5.0
const BREATH: float = 0.025
## The least share of all this that shows on one, however heavy.
const LEAST: float = 0.3
## The z's: how often one rises, and from one that is only drowsy, by a share more or less so that
## neighbours are out of step; for how long, and from where to where, to its back and over it:
## over the marks at its head.
const EVERY: float = 0.6
const EVERY_DROWSY: float = 1.0
const UNEVEN: float = 0.3
const RISES: float = 0.85
const FROM: Vector2 = Vector2(3, 17)
const TO: Vector2 = Vector2(9, 34)
## The black sheep on it: for how long it is flat, and how flat.
const FLAT: float = 0.25
const FLATTENED: Vector2 = Vector2(0.2, -0.32)
## Hitting: for how many seconds, and how often a fist comes back in them after the first, half a
## time for its way out; how far one lunges at the one beside it, and how thin one's own fists make
## it; how far up they hit, and from how far out they come.
const HITTING: float = 0.5
const HITS: float = 1.5
const LUNGES: float = 5.0
const BOXED: Vector2 = Vector2(-0.14, 0.08)
const EARS: float = 0.75
const FISTS_FROM: float = 7.0

var id: int
## From when to when it sleeps and is drowsy.
var asleep: Vector2 = Vector2(INF, INF)
var drowsy: Vector2 = Vector2(INF, INF)
## When the black sheep came down on it; when it began to hit about it, and on which side whoever
## it hits is, 0 for nobody.
var struck: float = INF
var cross: float = INF
var hits: float = 0.0

var _look: ShepherdLook
## How far it reaches either side of its feet, and how tall it is.
var _reaches: Vector2


## Fighter [param who], as [param look] shows it.
func _init(look: ShepherdLook, who: int) -> void:
	id = who
	_look = look
	var sprite: CharacterSprite = look.drawer.world().character(who)
	if sprite != null:
		_reaches = SpriteBounds.body_rect(sprite).size * Vector2(0.5, 1.0)


## The status [param kind] has left it at [param at].
func wakes(kind: int, at: float) -> void:
	if kind == AbilityEffect.Status.STUNNED:
		asleep.y = minf(asleep.y, at)
	elif kind == AbilityEffect.Status.MARKED:
		drowsy.y = minf(drowsy.y, at)


## Whether nothing shows on it at [param now] any more.
func is_awake(now: float) -> bool:
	if not _look.drawer.standing(id):
		return true
	var last: float = -INF
	if asleep.x < INF:
		last = asleep.y + RISES
	if drowsy.x < INF:
		last = maxf(last, drowsy.y + RISES)
	return now >= last


## Holds its figure as it is for [param act] in this frame, looking up by [param looks_up], from 0
## to 1.
func hold(act: ClassDrawer.Act, looks_up: float) -> void:
	var now: float = act.age
	var much: float = maxf(_look.lightness(id), LEAST)
	var shape := Vector2.ZERO
	var turned: float = 0.0
	var by := Vector2.ZERO
	if now < asleep.x or now >= asleep.y:
		shape = UP * looks_up
	var sunk: float = _within(asleep, now)
	if sunk > 0.0:
		shape += (SUNK_LOW if drowsy.x < INF else SUNK) * sunk
		shape += Vector2(-BREATH, BREATH) * sin(now * BREATHES + id)
	var hung: float = _within(drowsy, now) * (1.0 - sunk)
	if hung > 0.0:
		shape += HUNG * hung
		turned -= HUNG_OVER * hung * (0.65 + 0.35 * sin(now * BREATHES * 0.6 + id))
	shape += FLATTENED * ShepherdLook.there_and_back((now - struck) / FLAT)
	var hit: float = _hit(now)
	if hit > 0.0:
		shape += BOXED * hit if hits == 0.0 else Vector2.ZERO
		by.x = hits * LUNGES * hit
	if shape != Vector2.ZERO or turned != 0.0 or by != Vector2.ZERO:
		_look.tip_back(act, id, turned * much, Vector2.ONE + shape * much, by * much)


## How near the fists are at [param now], from 0 to 1: they hit at once, and again.
func _hit(now: float) -> float:
	var since: float = now - cross
	return absf(cos(PI * HITS * since / HITTING)) if since >= 0.0 and since < HITTING else 0.0


## How much of what lasts as [param span] says shows at [param now]: it comes and goes in a moment.
static func _within(span: Vector2, now: float) -> float:
	if now < span.x or now >= span.y + SINKS:
		return 0.0
	return smoothstep(0.0, 1.0, minf((now - span.x) / SINKS, (span.y + SINKS - now) / SINKS))


## The z's that rise from it, and the fists that hit it, at [param now].
func draw(now: float) -> void:
	if asleep.x < INF:
		_draw_zeds(now, asleep, EVERY)
	if drowsy.x < INF and asleep.y < INF:
		_draw_zeds(now, Vector2(maxf(drowsy.x, asleep.y), drowsy.y), EVERY_DROWSY)
	if now >= cross and now < cross + HITTING:
		_draw_fists(now)


## The place on top of it, but no higher over its feet than [param most].
func on_it(most: float) -> Vector2:
	return _look.feet_of(id) - Vector2(0.0, minf(_reaches.y + _look.drawer.hover_of(id), most))


## One z after another, some [param seconds] apart, for as long as [param span] says, each on its
## way up.
func _draw_zeds(now: float, span: Vector2, seconds: float) -> void:
	var every: float = seconds * lerpf(1.0 - UNEVEN, 1.0 + UNEVEN, ShepherdTufts.share(id, 0))
	var newest: int = floori((minf(now, span.y) - span.x) / every)
	var stamp: ShepherdStamp = ShepherdPictures.zed
	if drowsy.x < INF:
		stamp = ShepherdPictures.big_zed
	for i: int in range(maxi(newest - ceili(RISES / every), 0), newest + 1):
		var since: float = now - span.x - i * every
		if since < 0.0 or since >= RISES or (since > RISES - 0.15 and DrawerMath.blinked(since)):
			continue
		var gone: float = since / RISES
		var gone_to: Vector2 = FROM.lerp(TO, gone)
		gone_to.x += 1.5 * sin(since * 7.0 + i)
		var at: Vector2 = _over() - Vector2(_look.facing_of(id) * gone_to.x, gone_to.y)
		stamp.draw(_look.drawer, at, _look.paints)


## The top of it, as low as it lies.
func _over() -> Vector2:
	var tall: float = _reaches.y * (1.0 + SUNK.y) + _look.drawer.hover_of(id)
	return _look.feet_of(id) - Vector2(0.0, tall)


## The fist of the one beside it, or its own two, which box its ears.
func _draw_fists(now: float) -> void:
	var out: float = _reaches.x * 0.8 + FISTS_FROM * (1.0 - _hit(now))
	var tall: float = _reaches.y * EARS + _look.drawer.hover_of(id)
	for side: float in [-1.0, 1.0]:
		if side == -hits:
			continue
		var at: Vector2 = _look.feet_of(id) + Vector2(side * out, -tall)
		ShepherdPictures.fist.draw(_look.drawer, at, _look.paints, -side)
