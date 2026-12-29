class_name EnforcerRain
extends RefCounted
## The hats that everybody throws at three goals ([EnforcerHats]). They come down in lots, one for
## each blow of theirs: the first are the party's own, from their heads, and the rest fall from over
## the picture. One comes down on the head of each enemy, stays there until the next does, and lies
## on the ice then, as those do that come down beside. One that is thrown to an ally stays on its
## head for as long as it has the shield that came with it. All its times are ages of the act that
## has it.


## One of them.
class Hat:
	extends RefCounted
	## Whose it is, how big, whether it is turned round, and how many quarters it turns on its way
	## and lies at then.
	var whose: StringName
	var big: bool = false
	var left: bool = false
	var spins: int = 0
	var lies: int = 0
	## Where it comes from and where it comes down, as the middle of its lowest row in the world's
	## pixels, how high over the way between them it is thrown, and when that is.
	var from: Vector2
	var to: Vector2
	var bow: float = 0.0
	var falls: float = 0.0
	var lands: float = 0.0
	## Whose head it comes down on, -1 for nobody's, and whether that is one of its side, who keeps
	## it; until when it stays there at the longest; since when it is off that head, and which
	## column of the ice it falls to.
	var on: int = -1
	var is_spare: bool = false
	var until: float = INF
	var off: float = INF
	var rests: float = 0.0


## A lot of them.
class Lot:
	extends RefCounted
	var lands: float
	var big: bool
	## When the party throws its own, for the first lot; INF for one the crowd throws.
	var thrown: float = INF


## Seconds one falls for from over the picture, and how high that is over the ice; how high one from
## a head is thrown.
const FALLS: float = 0.5
const FROM_UP: float = 96.0
const THROWN_UP: float = 44.0
## A lot is so many hats at least, and so many fall beside the enemies with each, as far as this
## before and past them, and so many seconds off its time.
const LOT: int = 5
const BESIDE: int = 2
const BEFORE: float = 6.0
const PAST: float = 9.0
const OFF_TIME: float = 0.12
## One that comes off a head, or down on the ice, hops: seconds, and how high; and how far beside a
## head it comes to lie.
const HOPS: float = 0.24
const HOPS_UP: float = 9.0
const ASIDE := Vector2(3.0, 9.0)
## An enemy that one comes down on is squashed for so long, by so much; a guardian shudders.
const SQUASHES: float = 0.2
const SQUASH := Vector2(0.2, -0.26)
## What is seen of its blow: a short line off each side of that head, for so long; how far out from
## its middle one begins, the hat small or big, how far it goes on, and how long it is.
const TAPS: float = 0.16
const TAPS_FROM: float = 6.0
const TAPS_FROM_BIG: float = 10.0
const TAPS_ON: float = 5.0
const TAP := Vector2(3.0, -2.0)
const SIDES: Array[float] = [-1.0, 1.0]
## No more than this many lie there: the oldest goes for the next. They lie for so long after the
## last lot is down, and after a fight is won.
const MOST: int = 26
const LIE: float = 0.8
const WON: float = 0.4
const HEAD: NodePath = ^"Mirror/Rig/head"

## Those in the air or on a head, those on the ice, and when all but those of its side go.
var hats: Array[Hat] = []
var lying: Array[Hat] = []
var goes: float = 0.0
## When each fighter was last hit by one, by its id, and where the top of it was.
var hit: Dictionary[int, float] = {}
var hit_at: Dictionary[int, Vector2] = {}
## How far from its place each enemy is thrown in this frame: a hat is on its head there.
var flung: Dictionary[int, Vector2] = {}

var _look: EnforcerLook
## When one comes down on everyone of its side, while those are still to be thrown.
var _spare: float = INF
var _lots: Array[Lot] = []
var _next: int = 0
## Whether the last lot that is down was of big ones.
var _was_big: bool = false
var _count: int = 0
var _salt: int = 0


func _init(look: EnforcerLook, salt: int) -> void:
	_look = look
	_salt = salt


## A lot comes down with each landing of [param effect], [param big] ones or not; the first of them
## the party throws at [param thrown].
func rain(effect: AbilityEffect, big: bool, thrown: float = INF) -> void:
	for i: int in maxi(effect.repeats, 1):
		var lot := Lot.new()
		lot.lands = effect.delay + i * effect.every
		lot.big = big
		lot.thrown = thrown if i == 0 else INF
		_lots.append(lot)
		goes = maxf(goes, lot.lands + LIE)


## Whether none of them is in the air or on a head any more at [param now].
func is_over(now: float) -> bool:
	return hats.is_empty() and now > goes and _spare == INF


## Those lots that are down by [param now] nobody has seen.
func skip(now: float) -> void:
	while _next < _lots.size() and _lots[_next].lands < now - 0.05:
		_next += 1


## No more of them are thrown from [param now] on, those just thrown come down as fast as any falls,
## and those on a head come off.
func stop(now: float) -> void:
	_next = _lots.size()
	_spare = INF
	goes = now + WON
	for hat: Hat in hats:
		hat.lands = minf(hat.lands, now + FALLS)
		goes = maxf(goes, hat.lands + WON)
		hat.until = minf(hat.until, now)


## One is to come down on everyone of the Enforcer's side at [param lands].
func spare(lands: float) -> void:
	_spare = lands


## Those that came down on [param ids] of its side at [param now] stay there for [param seconds].
func stay(ids: PackedInt32Array, now: float, seconds: float) -> void:
	if _spare < INF:
		_send_spare(ids)  # their fall was not seen
	for hat: Hat in hats:
		if hat.is_spare and ids.has(hat.on):
			hat.until = now + seconds


## A lot, of [param big] ones or not, has come down on [param ids] at [param now].
func come_down(ids: PackedInt32Array, now: float, big: bool) -> void:
	skip(now)
	if _next < _lots.size() and _lots[_next].lands <= now + 0.05:
		_send(_lots[_next], now)  # its fall was not seen
		_next += 1
	_was_big = big
	for id: int in ids:
		hit_at[id] = top_of(id, now)
		hit[id] = now


# --- As they fall -------------------------------------------------------------------


func advance(now: float) -> void:
	while _next < _lots.size():
		var lot: Lot = _lots[_next]
		if now < minf(lot.lands - FALLS, lot.thrown):
			break
		_send(lot, now)
		_next += 1
	if now >= _spare - FALLS:
		_send_spare()
	for i: int in range(hats.size() - 1, -1, -1):
		var hat: Hat = hats[i]
		if hat.on >= 0 and hat.off == INF:
			_keep_on(hat, now)
		if _is_loose(hat) and now >= (hat.off if hat.on >= 0 else hat.lands) + HOPS:
			hats.remove_at(i)
			if not hat.is_spare:
				lying.append(hat)
	while lying.size() > MOST:
		lying.remove_at(0)


## Whether [param hat] is on nobody's head, or off it again.
static func _is_loose(hat: Hat) -> bool:
	return hat.on < 0 or hat.off < INF


## [param hat] is thrown at a head, or on it: it comes off as that one falls, as the next one comes
## down, and as the time is up or the shield gone that an ally has it for.
func _keep_on(hat: Hat, now: float) -> void:
	var drawer: EnforcerDrawer = _look.drawer
	if drawer.standing(hat.on):
		hat.to = top_of(hat.on, now)
		if now < hat.lands:
			return
		var kept: bool = now < hat.until and not _is_next_there(hat, now)
		if not hat.is_spare:
			kept = kept and now < goes - HOPS
		if hat.is_spare and hat.until < INF:
			kept = kept and _look.has_status(hat.on, AbilityEffect.Status.SHIELDED)
		if kept:
			return
	if now < hat.lands:
		hat.on = -1
		hat.to.y = drawer.floor_row() - 1.0
		hat.rests = hat.to.x
		return
	hat.off = now


func _is_next_there(hat: Hat, now: float) -> bool:
	for other: Hat in hats:
		if other.on == hat.on and other.lands > hat.lands and now >= other.lands:
			return true
	return false


## The hats of [param lot] are thrown, or fall: one for each enemy that stands, and some beside.
func _send(lot: Lot, now: float) -> void:
	var drawer: EnforcerDrawer = _look.drawer
	var party: Array[int] = []
	var foes: Array[int] = []
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null:
		return
	for fighter: Combatant in battle.monsters:
		if drawer.standing(fighter.id):
			foes.append(fighter.id)
	if lot.thrown < INF and now < lot.lands:
		for hero: Combatant in battle.heroes:
			if drawer.standing(hero.id):
				party.append(hero.id)
	if foes.is_empty():
		return
	var ends := Vector2(INF, -INF)
	for id: int in foes:
		var body: Rect2 = SpriteBounds.body_rect(drawer.world().character(id))
		ends = Vector2(minf(ends.x, body.position.x), maxf(ends.y, body.end.x))
	for i: int in maxi(maxi(foes.size() + BESIDE, party.size()), LOT):
		var hat: Hat = _throw(lot.lands, lot.big, foes[i] if i < foes.size() else -1)
		if hat.on < 0:
			var share: float = EnforcerLook.chance(_salt, _count * 7)
			hat.rests = _in_room(lerpf(ends.x - BEFORE, ends.y + PAST, share))
			hat.to = Vector2(hat.rests, drawer.floor_row() - 1.0)
			hat.from.x = hat.to.x + 10.0 * (EnforcerLook.chance(_salt, _count * 7 + 1) - 0.5)
			hat.lands += OFF_TIME * (2.0 * EnforcerLook.chance(_salt, _count * 7 + 2) - 1.0)
			hat.falls = hat.lands - FALLS
		if i < party.size():
			hat.whose = drawer.world().character(party[i]).look.hero_class
			hat.from = top_of(party[i], now)
			hat.falls = now + 0.03 * i
			hat.bow = THROWN_UP


## One falls to everyone of the Enforcer's side that stands, or to each of [param ids]: not one of
## its own.
func _send_spare(ids: PackedInt32Array = PackedInt32Array()) -> void:
	var drawer: EnforcerDrawer = _look.drawer
	var battle: Battle = drawer.world().simulation.expedition.battle
	if ids.is_empty() and battle != null:
		for hero: Combatant in battle.heroes:
			if drawer.standing(hero.id):
				ids.append(hero.id)
	for id: int in ids:
		var hat: Hat = _throw(_spare, false, id)
		hat.is_spare = true
		hat.whose = EnforcerHats.for_one_of(drawer.world().character(id).look.hero_class, _count)
	_spare = INF


## A hat that comes down at [param lands], for the head of [param id] unless that is -1.
func _throw(lands: float, big: bool, id: int) -> Hat:
	var hat := Hat.new()
	_count += 1
	hat.whose = EnforcerHats.of_crowd(_salt + _count)
	hat.big = big
	hat.on = id
	hat.lands = lands
	hat.falls = lands - FALLS
	hat.left = EnforcerLook.chance(_salt, _count * 7 + 3) < 0.5
	hat.spins = 4 if EnforcerLook.chance(_salt, _count * 7 + 4) < 0.5 else 8
	var lies: float = EnforcerLook.chance(_salt, _count * 7 + 5)
	hat.lies = 0 if lies < 0.55 else (1 if lies < 0.72 else (3 if lies < 0.88 else 2))
	if id >= 0:
		hat.to = top_of(id, lands)
		var side: float = 1.0 if EnforcerLook.chance(_salt, _count * 7 + 6) < 0.5 else -1.0
		var far: float = lerpf(ASIDE.x, ASIDE.y, EnforcerLook.chance(_salt, _count * 7 + 1))
		var half: float = SpriteBounds.half_width(_look.drawer.world().character(id))
		hat.rests = _in_room(hat.to.x + side * (minf(half, 10.0) + far))
	hat.from = Vector2(hat.to.x, _look.drawer.floor_row() - FROM_UP)
	hats.append(hat)
	return hat


func _in_room(x: float) -> float:
	var room: LabyrinthChamber = _look.drawer.world().simulation.expedition.chamber()
	if room == null:
		return x
	var columns: Vector2i = room.floor_columns()
	return clampf(x, columns.x * World.TILE + 4.0, (columns.y + 1) * World.TILE - 5.0)


## Where a hat stands on the head of fighter [param id] at [param now], the middle of its lowest
## row: on the crown of a hero, on top of a monster.
func top_of(id: int, now: float) -> Vector2:
	var sprite: CharacterSprite = _look.drawer.world().character(id)
	var crown := -Vector2i.ONE
	if sprite.look.hero_class != &"":
		crown = HeroHat.crown_of(sprite.look.sheet_path)
	if crown != -Vector2i.ONE:
		return _look.on_figure(sprite, HEAD, crown)
	var body: Rect2 = SpriteBounds.body_rect(sprite)
	var is_heavy: bool = _look.drawer.world().guardians.has(id)
	var squashed: float = 1.0 if is_heavy else 1.0 + SQUASH.y * struck(id, now)
	var off: Vector2 = flung[id] if flung.has(id) else Vector2.ZERO
	var top: float = sprite.position.y - (sprite.position.y - body.position.y) * squashed
	return Vector2(sprite.position.x, roundf(top)) + off.round()


## How much of the hat that it was hit by last fighter [param id] still feels at [param now]: 1 as
## it lands, and then less.
func struck(id: int, now: float) -> float:
	return maxf(1.0 - (now - hit[id]) / SQUASHES, 0.0) if hit.has(id) else 0.0


# --- What is seen of them -----------------------------------------------------------


## Paints those on the ice on [param canvas], [param sunk] pixels in it, in [param inks].
func paint_lying(canvas: DrawerCanvas, sunk: float, inks: PackedColorArray) -> void:
	for hat: Hat in lying:
		var stamp: EnforcerStamp = EnforcerHats.hat(hat.whose, hat.big, hat.lies)
		var foot := Vector2(hat.rests, canvas.floor_row() - 1.0 + sunk)
		stamp.paint(canvas, inks, stamp.on_foot(foot), hat.left)


## Paints those in the air and on heads at [param now], and what is seen of a blow of theirs.
func paint(canvas: DrawerCanvas, now: float, inks: PackedColorArray) -> void:
	_paint_taps(canvas, now)
	for hat: Hat in hats:
		if now < hat.falls:
			continue
		if hat.is_spare and hat.off < INF and DrawerMath.blinked(now - hat.off):
			continue
		var turns: int = 0
		if now < hat.lands:
			turns = floori((now - hat.falls) / (hat.lands - hat.falls) * hat.spins)
		elif _is_loose(hat):
			turns = hat.lies
		var stamp: EnforcerStamp = EnforcerHats.hat(hat.whose, hat.big, turns)
		stamp.paint(canvas, inks, stamp.on_foot(_foot_of(hat, now)), hat.left)


## Paints a line off each side of every head that the last lot came down on, for as long as that is
## new: where the head was, if its fighter fell by it.
func _paint_taps(canvas: DrawerCanvas, now: float) -> void:
	for id: int in hit:
		var share: float = (now - hit[id]) / TAPS
		if share >= 1.0:
			continue
		var top: Vector2 = top_of(id, now) if _look.drawer.standing(id) else hit_at[id]
		var out: float = (TAPS_FROM_BIG if _was_big else TAPS_FROM) + TAPS_ON * share
		var lit: Color = _look.tone().hot if share < 0.5 else _look.lines.colour
		for side: float in SIDES:
			var from: Vector2 = top + Vector2(side * out, 0.0)
			canvas.line(from, from + Vector2(side * TAP.x, TAP.y), lit)


## Where [param hat] is at [param now].
func _foot_of(hat: Hat, now: float) -> Vector2:
	if now < hat.lands:
		var share: float = clampf((now - hat.falls) / (hat.lands - hat.falls), 0.0, 1.0)
		var down: float = share if hat.bow > 0.0 else share * (0.35 + 0.65 * share)
		var at := Vector2(lerpf(hat.from.x, hat.to.x, share), lerpf(hat.from.y, hat.to.y, down))
		return at - Vector2(0.0, 4.0 * hat.bow * share * (1.0 - share))
	if hat.on >= 0 and hat.off == INF:
		return hat.to
	var hopped: float = clampf((now - (hat.off if hat.on >= 0 else hat.lands)) / HOPS, 0.0, 1.0)
	var foot := Vector2(hat.rests, _look.drawer.floor_row() - 1.0)
	var high: float = HOPS_UP if hat.on >= 0 else HOPS_UP * 0.5
	return hat.to.lerp(foot, hopped) - Vector2(0.0, 4.0 * high * hopped * (1.0 - hopped))
