class_name LamplighterMoths
extends LamplighterLook
## Moths. The three that live by the lamp leave it as it winds up, more come out of it after them,
## and all fly over in loops ([LamplighterCloud]): the first sits on the strongest enemy as the
## ability is used. They open and close their wings there, flutter up at each hit on it, and fly
## home as its mark ends or it falls. The lamp has none while they are out. All of it is one act,
## which begins in the wind-up.
##
## Second Cloud: a second lot sits on another enemy. Wing Dust: fine dust falls round the first
## one's eyes. The Big Moth: one as big as a hero's head goes too ([LamplighterBigMoth]), and dust
## flies off its wings where it strikes ("struck"). Moth-Eaten: they eat holes in it, one more each
## second. To the Next Light: they fly on to another in place of going home, the first there as that
## is marked. If theirs falls before that they are off at once, and fly round that one till then.


## The moths that are out. Times are seconds after the use.
class Out:
	extends RefCounted
	## The act's age as the ability is used, and whether it has been.
	var from: float = 0.0
	var used: bool = false
	var clouds: Array[LamplighterCloud] = []
	var big: LamplighterBigMoth
	## Till when dust falls round the target's eyes, and till when the holes in it are seen.
	var dust: float = 0.0
	var holes: float = 0.0
	## What marks the next enemy, when the first of them are there, and the lot that is to sit there.
	var further: AbilityEffect
	var next: float = INF
	var onward: LamplighterCloud


const ID: StringName = &"moths"
const SECOND_CLOUD: StringName = &"second_cloud"
const WING_DUST: StringName = &"wing_dust"
const THE_BIG_MOTH: StringName = &"the_big_moth"
const MOTH_EATEN: StringName = &"moth_eaten"
const TO_THE_NEXT_LIGHT: StringName = &"to_the_next_light"
## How many go, and how many in a second lot.
const MANY: int = 11
const MORE: int = 6
## The act outlives a use that is late by this, and is over so long after the last could be home.
const SLACK: float = 0.1
const LONGEST: float = 1.5
## The wings of one that sits: seconds of a turn of theirs, and the shares of it they are level and
## up for; they are shut for the rest.
const RESTS: float = 1.3
const LEVEL: float = 0.55
const UP: float = 0.75
## The first is on the next enemy this long after it set off, however late that was.
const SOONEST: float = 0.1
## The dust: how many motes, how wide round its head, how far they fall and in how many seconds.
const DUST: int = 9
const DUST_WIDE: float = 9.0
const DUST_FALLS: float = 15.0
const DUST_LIFE: float = 0.9
## A hole: seconds between two, those in which a new one shows white, and how a big one and a little
## one look: `#` black, `m` its edge.
const EATS_IN: float = 1.0
const NEW: float = 0.15
const BIG_HOLE: Array[String] = [".mm..", "m##m.", "m###m", ".m##m", "..mm."]
const LITTLE_HOLE: Array[String] = [".m.", "m#m", ".m."]
## The dust off the big one's wings where it strikes: its seconds, how much of it, and from how far
## out to how far.
const PUFF: float = 0.25
const PUFFS: int = 10
const PUFF_FROM: float = 5.0
const PUFF_TO: float = 12.0

## In the tone: the big one's poses, and a big hole and a little one.
var _big: Array[PixelInk] = []
var _big_hole: PixelInk
var _little_hole: PixelInk
## Where the holes are in this frame.
var _holes := PackedVector2Array()


func dress() -> void:
	super()
	_big = LamplighterBigMoth.painted(tone(), drawer.dark)
	_big_hole = _hole(BIG_HOLE)
	_little_hole = _hole(LITTLE_HOLE)


## A hole that looks like [param rows], painted round its middle.
func _hole(rows: Array[String]) -> PixelInk:
	var ink := PixelInk.new()
	var half: int = rows.size() / 2
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] != ".":
				ink.put(
					Vector2(x - half, y - half), drawer.dark if rows[y][x] == "#" else lines.dim
				)
	return ink


func started(event: SimEvent, ability: AbilityDef) -> void:
	var before: ClassDrawer.Act = drawer.find(ID, event.source_id)
	var due: float = float(event.amount) / Simulation.TICKS_PER_SECOND
	var act: ClassDrawer.Act = _send(event, ability, due)
	if before != null and not (drawer.shape_of(before) as Out).used:
		_take_over(act, before)


## Those that still fly home from [param before], a wind-up that came to nothing, are of
## [param act] from now on, and that one is over.
func _take_over(act: ClassDrawer.Act, before: ClassDrawer.Act) -> void:
	var out: Out = drawer.shape_of(act)
	var left: Out = drawer.shape_of(before)
	for cloud: LamplighterCloud in left.clouds:
		cloud.start += act.age - out.from - (before.age - left.from)
		out.clouds.append(cloud)
	before.life = before.age


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.find(ID, event.source_id)
	if act == null or (drawer.shape_of(act) as Out).used:
		act = _send(event, ability, 0.0)
	var out: Out = drawer.shape_of(act)
	out.used = true
	out.from = act.age
	act.target = event.target_id
	var mark: float = ability.effects[0].seconds
	for cloud: LamplighterCloud in out.clouds:
		cloud.leaves = mark
	out.clouds[0].on = act.target
	out.clouds[0].sure = true
	var blinds: AbilityEffect = DrawerEffects.added_by(ability, WING_DUST)
	out.dust = blinds.seconds if blinds != null else 0.0
	var weakens: AbilityEffect = DrawerEffects.added_by(ability, MOTH_EATEN)
	out.holes = weakens.seconds if weakens != null else 0.0
	act.life = act.age + mark + LONGEST
	out.further = DrawerEffects.added_by(ability, TO_THE_NEXT_LIGHT)
	if out.further != null:
		out.next = out.further.delay
		act.life += out.further.seconds


## Begins the act for [param event], the use due in [param due] seconds.
func _send(event: SimEvent, ability: AbilityDef, due: float) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(ID, event, due + SLACK)
	var out := Out.new()
	out.from = due
	out.clouds.append(LamplighterCloud.sent(event.target_id, MANY, 0.0, act.salt))
	out.clouds[0].eats = DrawerEffects.added_by(ability, MOTH_EATEN) != null
	var second: AbilityEffect = DrawerEffects.added_by(ability, SECOND_CLOUD)
	if second != null:
		var other: int = one_found(second, event.source_id, event.target_id)
		if other >= 0:
			out.clouds.append(LamplighterCloud.sent(other, MORE, 0.0, act.salt + 1))
	var swoops: AbilityEffect = DrawerEffects.added_by(ability, THE_BIG_MOTH)
	if swoops != null:
		out.big = LamplighterBigMoth.sent(swoops, act.facing)
	for cloud: LamplighterCloud in out.clouds:
		cloud.follow(drawer, 0.0)
	drawer.keep(act, out)
	return act


## Whoever is marked beside the target has the second lot.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(ID, event.source_id)
	if act == null or event.status != AbilityEffect.Status.MARKED:
		return
	for cloud: LamplighterCloud in (drawer.shape_of(act) as Out).clouds:
		if cloud.on >= 0 and not cloud.sure and event.target_id != act.target:
			cloud.on = event.target_id
			cloud.sure = true
			cloud.follow(drawer, 0.0)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	if augment == THE_BIG_MOTH:
		drawer.begin(&"struck", event, PUFF).at = drawer.reached_at(0, true)
	elif augment == TO_THE_NEXT_LIGHT:
		_sit_on_the_next(event, drawer.reached(0))


## The next enemy, fighter [param id], is marked: those on their way are there. With nobody on the
## way they sit there from now on.
func _sit_on_the_next(event: SimEvent, id: int) -> void:
	var act: ClassDrawer.Act = drawer.find(ID, event.source_id)
	var out: Out = drawer.shape_of(act) as Out if act != null else null
	if out != null and out.onward != null:
		out.onward.on = id
		out.onward = null
		return
	var stays: float = Content.ability(ID).effects[0].seconds
	act = drawer.begin(ID, event, stays + LONGEST)
	out = Out.new()
	out.used = true
	var there: LamplighterCloud = LamplighterCloud.sent(id, MANY, 0.0, act.salt)
	there.settle()
	there.sure = true
	there.leaves = stays
	there.follow(drawer, 0.0)
	out.clouds.append(there)
	drawer.keep(act, out)


## At each hit on whomever they sit on they flutter up.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HIT:
		return
	for act: ClassDrawer.Act in drawer._acts:
		var out: Out = drawer.shape_of(act) as Out
		if out == null:
			continue
		for cloud: LamplighterCloud in out.clouds:
			if cloud.on == event.target_id:
				cloud.startle()


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var out: Out = drawer.shape_of(act) as Out
	if out == null:
		return
	var now: float = act.age - out.from
	var lamp: Vector2 = lamp_of(act)
	for index: int in range(out.clouds.size() - 1, -1, -1):
		var cloud: LamplighterCloud = out.clouds[index]
		cloud.follow(drawer, delta)
		if cloud.is_home(now):
			out.clouds.remove_at(index)
		elif cloud.on >= 0 and out.used:
			_move_on(act, out, index, now, lamp)
	if out.big != null:
		var on: int = act.target
		var falls: bool = out.used and not drawer.standing(on)
		out.big.follow(drawer.middle_of(on), _half_of(on), now, falls, lamp)
		if not out.big.is_out(now) and now > 0.0:
			out.big = null
	if out.clouds.is_empty() and out.big == null:
		act.life = act.age
	else:
		_empty_the_lamp(act.source)


## The [param index]th lot sets off again once its time is up, whoever it is on has fallen, or that
## one was not marked after all: home, or the first on to the next enemy, if there is one to come.
## Off before it is time for that, they only fly round that one.
func _move_on(act: ClassDrawer.Act, out: Out, index: int, now: float, lamp: Vector2) -> void:
	var cloud: LamplighterCloud = out.clouds[index]
	var onward: bool = cloud == out.onward
	var first: bool = cloud.on == act.target or cloud.waits or onward
	var left: float = out.next - now
	var goes_on: bool = out.further != null and first and left > 0.0
	var marked: bool = now <= 0.0 or cloud.sure or cloud.waits
	var stays: bool = marked and now < cloud.leaves and drawer.standing(cloud.on)
	if stays and (onward or not goes_on or left > LamplighterCloud.FIRST):
		return
	var to: int = one_found(out.further, act.source, act.target) if goes_on else -1
	if stays and to < 0:
		return
	var within: float = clampf(left, SOONEST, LamplighterCloud.FIRST)
	var sent: LamplighterCloud = cloud.going_on(to, now, lamp, within)
	out.clouds[index] = sent
	if onward:
		out.onward = null
	if to < 0:
		return
	if left > LamplighterCloud.FIRST:
		sent.waits = true
	else:
		sent.sure = true
		sent.leaves = out.next + out.further.seconds
		out.onward = sent
	sent.follow(drawer, 0.0)


## Those that are out of the lamp already fly home.
func dropped(act: ClassDrawer.Act) -> bool:
	ending(act)
	act.life = act.age + LONGEST
	var out: Out = drawer.shape_of(act)
	return out.big != null or out.clouds.any(func(c: LamplighterCloud) -> bool: return c.count > 0)


## The fight is over: all of them fly home from wherever they are.
func ending(act: ClassDrawer.Act) -> void:
	var out: Out = drawer.shape_of(act) as Out
	if out == null:
		return
	var now: float = act.age - out.from
	var lamp: Vector2 = lamp_of(act)
	for index: int in out.clouds.size():
		if out.clouds[index].on >= 0:
			out.clouds[index] = out.clouds[index].going_on(-1, now, lamp)
	out.dust = 0.0
	out.holes = 0.0
	if out.big != null and not out.big.is_out(now):
		out.big = null
	elif out.big != null:
		out.big.follow(Vector2.ZERO, 0.0, now, true, lamp)


## How far the figure of fighter [param id] reaches to either side.
func _half_of(id: int) -> float:
	var sprite: CharacterSprite = drawer.world().character(id)
	return SpriteBounds.half_width(sprite) if sprite != null else 0.0


## The moths that live by the lamp are out with the others.
func _empty_the_lamp(source: int) -> void:
	var sprite: CharacterSprite = drawer.world().character(source)
	if sprite != null and sprite.companion != null:
		(sprite.companion as LamplighterCompanion).let_moths_out()


# --- What is seen -------------------------------------------------------------


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"struck":
		_draw_puff(act)
		return
	var out: Out = drawer.shape_of(act) as Out
	if out == null:
		return
	var now: float = act.age - out.from
	var lamp: Vector2 = lamp_of(act)
	if out.used and drawer.standing(act.target):
		if now < out.holes:
			_draw_holes(drawer.world().character(act.target), now)
		if now < out.dust:
			_draw_dust(act, now)
	for cloud: LamplighterCloud in out.clouds:
		for index: int in cloud.count:
			var at: Vector2 = cloud.moth_at(index, now, lamp)
			if at != LamplighterCloud.GONE:
				_draw_moth(at.round(), index, now, cloud.sits(index, now))
	if out.big != null and out.big.is_out(now):
		lay(drawer, _big[out.big.pose(now)], Vector2i(out.big.place(now, lamp).round()))


## A moth, its body on [param at]: its wings beat, or open and shut slowly while it sits.
func _draw_moth(at: Vector2, index: int, now: float, sits: bool) -> void:
	var up: float = float((int(now * FLICKERS) + index) % 2)
	if sits:
		var turn: float = fposmod(now / RESTS + chance(index, MANY), 1.0)
		if turn > UP:
			drawer.px(at + Vector2.UP, tone().colour)
			drawer.px(at, tone().hot)
			return
		up = 1.0 if turn > LEVEL else 0.0
	drawer.px(at + Vector2(-1.0, -up), tone().colour)
	drawer.px(at + Vector2(1.0, -up), tone().colour)
	drawer.px(at, tone().hot)


## Dust falls round the eyes of the one they sit on, from over its head.
func _draw_dust(act: ClassDrawer.Act, now: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(act.target)
	var top: Vector2 = LamplighterBody.of(sprite.look.drawn_sheet).top_of(sprite)
	for index: int in DUST:
		var turn: float = now / DUST_LIFE + float(index) / DUST
		var share: float = fposmod(turn, 1.0)
		var side: float = chance(act.salt + int(turn), index) * 2.0 - 1.0
		var sway: float = sin(turn * TAU + index)
		var at := Vector2(top.x + side * DUST_WIDE + sway, top.y - 4.0 + share * DUST_FALLS)
		var colour: Color = tone().hot if share < 0.4 else tone().colour
		drawer.px(at.round(), tone().dim if share > 0.8 else colour)


## The holes they have eaten by [param now] in the one they sit on, [param sprite].
func _draw_holes(sprite: CharacterSprite, now: float) -> void:
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	_holes.resize(body.holes.size())
	body.bring_to_world(sprite, body.holes, _holes)
	for index: int in _holes.size():
		var since: float = now - index * EATS_IN
		if since < 0.0:
			return
		var at := Vector2i(_holes[index])
		lay(drawer, _big_hole if index < body.big_holes else _little_hole, at)
		if since < NEW:
			drawer.px_rect(Rect2i(at - Vector2i.ONE, Vector2i(3, 3)), Color.WHITE)


## Dust flies off the big one's wings, out to all sides from where it struck.
func _draw_puff(act: ClassDrawer.Act) -> void:
	var share: float = act.age / act.life
	for index: int in PUFFS:
		var way: Vector2 = Vector2.from_angle(TAU * (index + chance(act.salt, index)) / PUFFS)
		var far: float = PUFF_TO * lerpf(0.6, 1.0, chance(act.salt + 1, index))
		var at: Vector2 = act.at + way * lerpf(PUFF_FROM, far, DrawerMath.ease_out(share))
		drawer.px(at.round(), tone().hot if share < 0.5 else tone().colour)
