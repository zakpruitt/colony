class_name ReaperOutOfTheMist
extends ReaperLook
## Out of the Mist. While it winds up its figure comes apart from the hem to the hood, and mist runs
## from its feet along the floor to the enemies ("in"). From the use on that lies over them and the
## Reaper isn't there ("mist"): two eyes open in it, its figure is there for as long as a cut takes,
## and gone again, on another side of the row each time. A cut goes through all of them ("cut").
## Then the mist rolls back, and the Reaper stands where it is by then.
##
## Thick as Soup: the mist stands twice as high. At the Ankles: the cuts run along the floor, and
## cold hangs round the feet of whom they slow ("cold"). Whetstone: a spark runs along the blade
## before each cut, and the cuts reach further. Lost in It: the enemies turn this way and that, and
## the light is out of their eyes. Old Wounds: each cut stays on whom it hit, a thin line of light,
## until the bleeding stops ("wounds").


## What one use has going on. Times are game seconds after it.
class Mist:
	extends RefCounted
	## How long it wound up, and how much of that had been done as it began.
	var wound: float = 0.0
	var began: float = 0.0
	## When it cuts, and when its Reaper is there again.
	var cuts := PackedFloat32Array()
	var back: float = 0.0
	## How high it stands.
	var high: float = 0.0
	## Its cuts run along the floor; they reach further, and a spark comes before each.
	var low: bool = false
	var keen: bool = false
	## Which way it ran out, 0 before it has: whomever it is for by now, its edges keep to that.
	var toward: float = 0.0
	## The columns the enemies stood between last, those it lies between, which come after them, and
	## how tall the tallest was.
	var row: Vector2 = Vector2.ZERO
	var lies: Vector2 = Vector2.ZERO
	var tall: float = 0.0
	## The enemies that turn this way and that, and until when.
	var lost := PackedInt32Array()
	var lost_until: float = 0.0
	## How many cuts have landed, and the one it swung for last.
	var made: int = 0
	var swung: int = -1
	## The cut its Reaper came for last, and where its feet are as it makes that.
	var comes: int = -1
	var stands: Vector2 = Vector2.ZERO
	## When it began to go, its Reaper let go of: it lies where it is and thins.
	var goes: float = INF

	## It lies where [param before] lay.
	func follow(before: Mist) -> void:
		toward = before.toward
		row = before.row
		lies = before.lies
		tall = before.tall


## The cuts that stay: for each enemy, where each begins and ends, from its middle.
class Wounds:
	extends RefCounted
	var lines: Dictionary[int, PackedVector2Array] = {}
	## When the last was cut, and until when they stay though nobody bleeds yet.
	var last: float = 0.0
	var until: float = 0.0


## Those with cold round their feet.
class Cold:
	extends RefCounted
	var ids := PackedInt32Array()


const ID: StringName = &"out_of_the_mist"
const AT_THE_ANKLES: StringName = &"at_the_ankles"
const THICK_AS_SOUP: StringName = &"thick_as_soup"
const OLD_WOUNDS: StringName = &"old_wounds"
## How far the mist reaches past the enemies on each side, how high it stands over them, and both at
## the feet of its Reaper; and how thick it is.
const PAST_THEM: float = 16.0
const HIGH: float = 21.0
const AT_HOME := Vector2(16.0, 9.0)
const MUCH: float = 1.1
## The seconds each edge of it takes from one place to the other, the first to go ahead of the
## last by so much; the first goes so soon after the wind-up began, or so long before the Reaper is
## back.
const ROLLS: float = 0.3
const APART: float = 0.18
const ROLLS_FROM: float = 0.04
const ROLLS_BACK: float = 0.36
## How many pixels a second it draws in or out, as those at an end of the row fall or walk.
const DRAWS_IN: float = 240.0
## Seconds it takes to thin away.
const THINS: float = 0.3
## The share of the wind-up from which the figure comes apart. As it is back it comes together over
## so many seconds, the last of them after.
const COMES_APART: float = 0.15
const COMES_BACK: float = 0.2
const WHOLE_AFTER: float = 0.06
## Before a cut: the seconds from which its eyes open, from which its figure comes, and from which
## that is there; and how long after the cut it goes, and is gone.
const EYES_FROM: float = 0.28
const COMES: float = 0.21
const THERE: float = 0.11
const GOES: float = 0.12
const GONE: float = 0.22
## Where it stands beside the row, from the end of it, and at least from whoever of its own side is
## foremost there; over it, how far from its middle, how high it is as it cuts, how much lower than
## the tallest of them, and how much higher it comes from. Its hood stays so far under the ceiling.
const BESIDE: float = 10.0
const CLEAR_OF: float = 18.0
const OFF_MIDDLE: float = 12.0
const CUTS_AT: float = 9.0
const UNDER_TOP: float = 18.0
const COMES_FROM: float = 29.0
const HOOD_HIGH: float = 28.0
## A cut's line: how far it reaches past those it hits, on the party's side and beyond them, and
## with Whetstone; from how high over them one from above comes; and how far over the floor a low
## one runs.
const REACHES := Vector2(5.0, 14.0)
const REACHES_KEEN := Vector2(12.0, 34.0)
const FROM_ABOVE: float = 30.0
const LOW: float = 4.0
## The spark on the blade, so many seconds before the cut.
const SPARK: float = 0.17
## The sparks a cut throws off each it hits, and how fast.
const BITS: int = 2
const BIT_SPEED: float = 70.0
## After its last cut: how often its eyes look out of the mist, and for how long.
const LOOKS_EVERY: float = 0.6
const LOOKS: float = 0.3
## How often a small enemy that is lost turns round, and the share of that it stands so.
const TURNS_EVERY: float = 0.62
const TURNED: float = 0.45
## The lines that stay: how long one is on a body half as wide, and the shortest and the longest;
## how it leans; and how far each lies from the middle, in pixels and in shares of the body's
## height.
const LINE_SHARE: float = 0.45
const LINE_LONG := Vector2(5.0, 10.0)
const LEANS: float = 0.5
const LINES_AT: Array[Vector2] = [
	Vector2(-1, -0.28), Vector2(1, 0.06), Vector2(-1, 0.32), Vector2(2, -0.1)
]
## They glow for so long after each cut, and are so much darker from then on; a glint runs along one
## so many times a second, and rests for all but one of so many.
const FRESH: float = 0.3
const OLD: float = 0.45
const GLINTS: float = 1.6
const GLINT_RESTS: float = 3.0

## The colour of a cut that is no longer fresh.
var _old: Color


func dress() -> void:
	super()
	drawer.fog.dye(tone())
	_old = tone().colour.darkened(OLD)


## When whoever it was for fell and it is begun again, the figure goes on from where it is.
func started(event: SimEvent, ability: AbilityDef) -> void:
	var before: ClassDrawer.Act = drawer.find(&"in", event.source_id)
	var act: ClassDrawer.Act = drawer.begin(&"in", event, windup_of(event) + SLACK)
	var mist: Mist = _mist_of(ability)
	mist.wound = windup_of(event)
	if before != null:
		var was := drawer.shape_of(before) as Mist
		mist.began = minf(_wound_up(before, was), 1.0)
		mist.follow(was)
		before.life = 0.0
	drawer.keep(act, mist)
	drawer.figures.take(act)


## When only whoever it was for fell, the figure stays apart until the next wind-up can have begun.
func dropped(act: ClassDrawer.Act) -> bool:
	if _is_held(act.source):
		return false
	act.life = act.age + HANGS_ON
	drawer.figures.take(act)
	return true


func used(event: SimEvent, ability: AbilityDef) -> void:
	var mist: Mist = _mist_of(ability)
	mist.wound = ability.windup
	var going: ClassDrawer.Act = drawer.find(&"in", event.source_id)
	if going != null:
		var came := drawer.shape_of(going) as Mist
		mist.wound = came.wound
		mist.follow(came)
		going.life = 0.0
	var act: ClassDrawer.Act = drawer.begin(&"mist", event, mist.back + THINS)
	drawer.keep(act, mist)
	drawer.figures.take(act)


## What [param ability] has coming, as its user holds it.
func _mist_of(ability: AbilityDef) -> Mist:
	var mist := Mist.new()
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.DAMAGE:
			for i: int in maxi(effect.repeats, 1):
				mist.cuts.append(effect.delay + i * effect.every)
		elif effect.status == AbilityEffect.Status.UNTOUCHABLE:
			mist.back = maxf(mist.back, effect.seconds)
	mist.cuts.sort()
	var thick: bool = DrawerEffects.added_by(ability, THICK_AS_SOUP) != null
	mist.high = HIGH * (2.0 if thick else 1.0)
	mist.low = DrawerEffects.added_by(ability, AT_THE_ANKLES) != null
	mist.keen = is_stronger(ability)
	return mist


## An enemy is blind: it turns this way and that.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"mist", event.source_id)
	if event.status != AbilityEffect.Status.BLINDED or act == null:
		return
	var mist := drawer.shape_of(act) as Mist
	mist.lost.append(event.target_id)
	mist.lost_until = act.age + float(event.amount) / Simulation.TICKS_PER_SECOND


func landed(event: SimEvent, effect: AbilityEffect, _augment: StringName) -> void:
	if effect.does == AbilityEffect.Does.DAMAGE:
		_cut_them(event)
	elif effect.status == AbilityEffect.Status.SLOWED:
		var cold := Cold.new()
		cold.ids = those_reached().ids
		drawer.keep(drawer.begin(&"cold", event, effect.seconds + SLACK), cold)


func ending(act: ClassDrawer.Act) -> void:
	if act.look == &"mist":
		_let_it_go(act, drawer.shape_of(act) as Mist)
		act.life = act.age + THINS
	elif act.look != &"cut":
		act.end_tick = 0


func tick(act: ClassDrawer.Act, delta: float) -> void:
	match act.look:
		&"in":
			_go_in(act, drawer.shape_of(act) as Mist, delta)
		&"mist":
			_stay(act, drawer.shape_of(act) as Mist, delta)
		&"wounds":
			_heal(act, drawer.shape_of(act) as Wounds)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"in":
			_draw_what_is_left(act)
		&"mist":
			var mist := drawer.shape_of(act) as Mist
			if act.age < mist.lost_until:
				_put_out_their_eyes(mist)
			_draw_eyes_and_blade(act, mist)
		&"cut":
			(drawer.shape_of(act) as ReaperCut).draw(self, act.age)
		&"wounds":
			_draw_wounds(act, drawer.shape_of(act) as Wounds)
		&"cold":
			_draw_cold(act, drawer.shape_of(act) as Cold)


# --- The mist -------------------------------------------------------------------


## The mist of [param act] lies where it is by now: it runs to the enemies, one edge ahead of the
## other, lies over them wherever they go, and rolls back in the same way.
func _roll(act: ClassDrawer.Act, mist: Mist, now: float, delta: float) -> void:
	var box: Rect2 = box_of_enemies()
	if box.size.x > 0.0:
		mist.row = Vector2(box.position.x, box.end.x)
		if mist.tall <= 0.0:
			mist.lies = mist.row
		mist.lies.x = move_toward(mist.lies.x, mist.row.x, DRAWS_IN * delta)
		mist.lies.y = move_toward(mist.lies.y, mist.row.y, DRAWS_IN * delta)
		mist.tall = drawer.floor_row() - box.position.y
	elif mist.tall <= 0.0:
		return  # told of when the fight was won already: there never was anybody to lie over
	if mist.toward == 0.0:
		mist.toward = act.facing
	var toward: float = mist.toward
	var home: float = act.from.x
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite != null:
		home = sprite.position.x
	var since: float = now + mist.wound - ROLLS_FROM
	var ahead: float = _rolled(since)
	var behind: float = _rolled(since - APART)
	if now > mist.back - ROLLS_BACK:
		var left: float = now - mist.back + ROLLS_BACK
		behind = 1.0 - _rolled(left)
		ahead = 1.0 - _rolled(left - APART)
	var near: float = mist.lies.x if toward > 0.0 else mist.lies.y
	var far: float = mist.lies.y if toward > 0.0 else mist.lies.x
	near = lerpf(home - AT_HOME.x * toward, near - PAST_THEM * toward, behind)
	far = lerpf(home + AT_HOME.x * toward, far + PAST_THEM * toward, ahead)
	var thins: float = minf(mist.goes, mist.back)
	var much: float = MUCH * clampf(1.0 - (now - thins) / THINS, 0.0, 1.0)
	drawer.fog.lie(near, far, lerpf(AT_HOME.y, mist.high, minf(ahead, behind)), much)


static func _rolled(since: float) -> float:
	return smoothstep(0.0, 1.0, clampf(since / ROLLS, 0.0, 1.0))


## Its Reaper is let go of: with no cut left to come the mist thins where it lies.
func _let_it_go(act: ClassDrawer.Act, mist: Mist) -> void:
	if mist.goes == INF:
		mist.goes = act.age


# --- The figure -----------------------------------------------------------------


## The figure comes apart as it winds up, and the mist runs ahead.
func _go_in(act: ClassDrawer.Act, mist: Mist, delta: float) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null:
		return
	var share: float = _wound_up(act, mist)
	_roll(act, mist, (share - 1.0) * mist.wound, delta)
	_be_apart(sprite, (share - COMES_APART) / (1.0 - COMES_APART))


## How much of its wind-up is done, from 0 to 1 as it comes to its use.
static func _wound_up(act: ClassDrawer.Act, mist: Mist) -> float:
	return lerpf(mist.began, 1.0, act.age / maxf(mist.wound, 0.01))


## The figure of [param sprite] is [param share] of the way apart, not there at all at 1.
func _be_apart(sprite: CharacterSprite, share: float) -> void:
	var mist := sprite.companion as ReaperCompanion
	if share >= 1.0:
		sprite.loans.hide_figure()
	elif share > 0.0 and mist != null:
		mist.come_apart(share)


## The mist lies over them, and the figure is in it.
func _stay(act: ClassDrawer.Act, mist: Mist, delta: float) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null and act.age < mist.back and act.age > _last_cut(mist):
		_let_it_go(act, mist)
	if act.age < minf(mist.goes, mist.back) + THINS:
		_roll(act, mist, act.age, delta)
	if act.age < mist.lost_until:
		_turn_them(act, mist)
	if sprite == null:
		return
	var left: float = mist.back + WHOLE_AFTER - act.age
	if left < COMES_BACK:
		_be_apart(sprite, minf(left / COMES_BACK, 0.99))
		return
	var next: int = _cut_near(mist, act.age)
	if next >= 0:
		_come_out(act, mist, sprite, next)
	else:
		sprite.loans.hide_figure()


static func _last_cut(mist: Mist) -> float:
	return mist.cuts[-1] if not mist.cuts.is_empty() else 0.0


## The cut that the figure is in the mist for at [param now], its eyes at least, or -1.
static func _cut_near(mist: Mist, now: float) -> int:
	for i: int in mist.cuts.size():
		if now > mist.cuts[i] - EYES_FROM and now < mist.cuts[i] + GONE:
			return i
	return -1


## The figure of [param sprite] comes out of the mist for cut [param index], on that one's side.
func _come_out(act: ClassDrawer.Act, mist: Mist, sprite: CharacterSprite, index: int) -> void:
	var since: float = act.age - mist.cuts[index]
	var faces: float = act.facing if index % 2 == 0 else -act.facing
	if mist.comes != index:
		mist.comes = index
		mist.stands = _place_for(act, mist, index)
	sprite.loans.move_figure(_stands_at(mist, index, since) - sprite.position)
	if faces != sprite.seat.facing:
		sprite.loans.squeeze(Vector2(-1.0, 1.0))
	if since < -THERE:
		_be_apart(sprite, remap(since, -COMES, -THERE, 1.0, 0.0))
	elif since > GOES:
		_be_apart(sprite, remap(since, GOES, GONE, 0.0, 1.0))
	if mist.swung != index and since > -COMES:
		mist.swung = index
		swing(sprite, -since)


## Where its feet are as it makes cut [param index]: at the near end of the row, at its far end,
## then over the middle of it on either side. It is worked out once for a cut, so that the figure
## does not slide along with a row that somebody falls out of.
func _place_for(act: ClassDrawer.Act, mist: Mist, index: int) -> Vector2:
	var side: float = act.facing if index % 2 == 0 else -act.facing
	var end: float = mist.row.x if side > 0.0 else mist.row.y
	var at := Vector2(end - side * BESIDE, drawer.floor_row())
	if index % 4 >= 2:
		at.x = (mist.row.x + mist.row.y) * 0.5 - side * OFF_MIDDLE
		at.y -= roundf(maxf(0.0 if mist.low else CUTS_AT, mist.tall - UNDER_TOP))
	elif side == act.facing:
		at.x = _clear_of_its_own(act, at.x)
	var room: Rect2 = _room()
	at.x = clampf(at.x, room.position.x + BESIDE, room.end.x - BESIDE)
	return at


## Where they are [param since] seconds after cut [param index]: over the row it comes down on them,
## its hood under the roof.
func _stands_at(mist: Mist, index: int, since: float) -> Vector2:
	var at: Vector2 = mist.stands
	if index % 4 >= 2:
		var fallen: float = clampf(1.0 + since / COMES, 0.0, 1.0)
		at.y -= roundf(COMES_FROM * (1.0 - fallen * fallen))
	var ground: float = drawer.floor_row()
	return Vector2(at.x, clampf(at.y, minf(_room().position.y + HOOD_HIGH, ground), ground))


## The column [param x] at the enemies' near end, further in when one of its own side is there.
func _clear_of_its_own(act: ClassDrawer.Act, x: float) -> float:
	var clear: float = x
	for hero: Hero in drawer.world().simulation.party.heroes:
		if hero.id == act.source or not drawer.standing(hero.id):
			continue
		var past: float = drawer.world().character(hero.id).position.x + act.facing * CLEAR_OF
		clear = maxf(clear, past) if act.facing > 0.0 else minf(clear, past)
	return clear


## While it winds up its two eyes are the last of it.
func _draw_what_is_left(act: ClassDrawer.Act) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null and _wound_up(act, drawer.shape_of(act) as Mist) >= 0.6:
		draw_eyes(sprite, 1.0, tone().hot)


## Its eyes open in the mist before each cut, wide at first; and with Whetstone a spark runs along
## the blade.
func _draw_eyes_and_blade(act: ClassDrawer.Act, mist: Mist) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null or act.age > mist.back - COMES_BACK:
		return
	var next: int = _cut_near(mist, act.age)
	if next < 0:
		return
	var since: float = act.age - mist.cuts[next]
	if since > -COMES and since < GOES:
		_draw_hood(sprite)
		draw_blade(sprite, tone().hot)
		draw_eyes(sprite, 1.0, tone().hot)
	if since < 0.0:
		var open: float = (since + EYES_FROM) / (EYES_FROM - COMES)
		draw_eyes(sprite, open, Color.WHITE, open > 0.6 and open < 1.6)
	if mist.keen and since > -SPARK and since < 0.0:
		_draw_spark(sprite, 1.0 + since / SPARK)


## The hood of [param sprite], as dark as it gets: whoever can't be touched is drawn half faded
## ([StatusMarks]), and nobody is to see a face in there for it.
func _draw_hood(sprite: CharacterSprite) -> void:
	_draw_on_head(sprite, HOOD, drawer.dark)
	_draw_on_head(sprite, RIM, tone().dim)


## The spark that runs along the blade of [param sprite], [param share] of the way to the tip, the
## blade white behind it.
func _draw_spark(sprite: CharacterSprite, share: float) -> void:
	draw_blade(sprite, Color.WHITE, share)
	var at := Vector2i(on_blade(sprite, share))
	drawer.px_rect(Rect2i(at - Vector2i(2, 0), Vector2i(5, 1)), Color.WHITE)
	drawer.px_rect(Rect2i(at - Vector2i(0, 2), Vector2i(1, 5)), Color.WHITE)


# --- What it does to them ---------------------------------------------------------


## One more cut, through all the landing [param event] reached.
func _cut_them(event: SimEvent) -> void:
	var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	var mist: Mist = null
	var stays: ClassDrawer.Act = drawer.find(&"mist", event.source_id)
	if stays != null:
		mist = drawer.shape_of(stays) as Mist
	else:
		mist = _mist_of(held)
	var act: ClassDrawer.Act = drawer.begin(&"cut", event, ReaperCut.LASTS)
	var toward: float = stays.facing if stays != null else act.facing
	var cut: ReaperCut = _cut_from(mist, mist.made, toward)
	mist.made += 1
	drawer.keep(act, cut)
	var way: Vector2 = (cut.to - cut.from).normalized()
	for i: int in cut.those.ids.size() * BITS:
		var at: Vector2 = cut.those.at[i % cut.those.ids.size()]
		var flies: Vector2 = way * BIT_SPEED * drawer.rng().randf_range(0.5, 1.2)
		flies.y -= drawer.rng().randf_range(20.0, 60.0)
		drawer.spark(at, flies, spark_colours()[i % 4], 0.4, 160.0, 0.3)
	var bleeds: AbilityEffect = DrawerEffects.added_by(held, OLD_WOUNDS)
	if bleeds != null:
		_leave_lines(event, cut, mist.made, bleeds)


## Cut [param index] of a use, over the row of those it reached: from the near end, from the far
## one, and from above on either side, [param toward] the enemies.
func _cut_from(mist: Mist, index: int, toward: float) -> ReaperCut:
	var cut := ReaperCut.new()
	cut.those = those_reached()
	cut.low = mist.low
	var row := Vector2(INF, -INF)
	var middle: float = 0.0
	for i: int in cut.those.ids.size():
		var sprite: CharacterSprite = drawer.world().character(cut.those.ids[i])
		var half: float = SpriteBounds.half_width(sprite) if sprite != null else BESIDE
		row.x = minf(row.x, cut.those.at[i].x - half)
		row.y = maxf(row.y, cut.those.at[i].x + half)
		middle += cut.those.at[i].y / cut.those.ids.size()
	var side: float = toward if index % 2 == 0 else -toward
	var past: Vector2 = REACHES_KEEN if mist.keen else REACHES
	var ground: float = drawer.floor_row() - LOW
	cut.from.x = (row.x if side > 0.0 else row.y) - side * (past.x if side == toward else past.y)
	cut.to.x = (row.y if side > 0.0 else row.x) + side * (past.y if side == toward else past.x)
	if index % 4 >= 2:
		cut.from.y = middle - FROM_ABOVE
		cut.to.y = ground
		cut.bend = FROM_ABOVE * (0.6 if mist.low else 0.35)
	elif mist.low:
		cut.from.y = ground - 2.0
		cut.to.y = ground
		cut.bend = 2.0
	else:
		cut.from.y = middle - (5.0 if side == toward else 10.0)
		cut.to.y = middle - 1.0
		cut.bend = 4.0
	return cut


## Each enemy [param cut] hit keeps a thin line of it, the [param number]th of its use, until it
## bleeds no more ([param bleeds] is what has it bleed).
func _leave_lines(event: SimEvent, cut: ReaperCut, number: int, bleeds: AbilityEffect) -> void:
	var act: ClassDrawer.Act = drawer.find(&"wounds", event.source_id)
	if act == null:
		act = drawer.begin(&"wounds", event, INF)
		drawer.keep(act, Wounds.new())
	var wounds := drawer.shape_of(act) as Wounds
	wounds.last = act.age
	wounds.until = act.age + bleeds.delay + SLACK
	var way := Vector2(signf(cut.to.x - cut.from.x), LEANS).normalized()
	for id: int in cut.those.ids:
		var sprite: CharacterSprite = drawer.world().character(id)
		if sprite == null:
			continue
		var body: Vector2 = SpriteBounds.body_rect(sprite).size
		var long: float = clampf(body.x * 0.5 * LINE_SHARE, LINE_LONG.x, LINE_LONG.y)
		var along: Vector2 = way * long * 0.5
		var middle: Vector2 = LINES_AT[(number - 1) % LINES_AT.size()] * Vector2(1.0, body.y)
		var lines: PackedVector2Array = wounds.lines.get(id, PackedVector2Array())
		lines.append(middle - along)
		lines.append(middle + along)
		wounds.lines[id] = lines


## The lines go with the bleeding, each enemy's own.
func _heal(act: ClassDrawer.Act, wounds: Wounds) -> void:
	if act.age < wounds.until:
		return
	for id: int in wounds.lines:
		if has_status(id, AbilityEffect.Status.BLEEDING):
			return
	act.life = 0.0


func _draw_wounds(act: ClassDrawer.Act, wounds: Wounds) -> void:
	var lit: Color = _old if act.age - wounds.last > FRESH else tone().colour
	for id: int in wounds.lines:
		var bleeds: bool = act.age < wounds.until or has_status(id, AbilityEffect.Status.BLEEDING)
		if not bleeds or not drawer.standing(id):
			continue
		var middle: Vector2 = drawer.middle_of(id)
		var lines: PackedVector2Array = wounds.lines[id]
		for i: int in range(0, lines.size(), 2):
			drawer.line(middle + lines[i], middle + lines[i + 1], lit)
			var along: float = fposmod(act.age * GLINTS + i * 0.2 + id * 0.3, GLINT_RESTS)
			if along < 1.0:
				drawer.px(middle + lines[i].lerp(lines[i + 1], along), tone().hot)


func _draw_cold(act: ClassDrawer.Act, cold: Cold) -> void:
	for id: int in cold.ids:
		if drawer.standing(id) and has_status(id, AbilityEffect.Status.SLOWED):
			draw_cold(id, act.age)


## Those who are lost in it turn round and back, each in its own time and a big one slower; one that
## strikes strikes the way it faces, and one that is held stands still.
func _turn_them(act: ClassDrawer.Act, mist: Mist) -> void:
	for id: int in mist.lost:
		var sprite: CharacterSprite = drawer.world().character(id)
		if (
			sprite == null
			or sprite.is_attacking()
			or not has_status(id, AbilityEffect.Status.BLINDED)
			or _is_held(id)
		):
			continue
		if fposmod(act.age * _lightness(sprite) / TURNS_EVERY + id * 0.37, 1.0) < TURNED:
			sprite.loans.squeeze(Vector2(-1.0, 1.0))


## The eyes of those who are lost in it have no light in them.
func _put_out_their_eyes(mist: Mist) -> void:
	for id: int in mist.lost:
		if not drawer.standing(id) or not has_status(id, AbilityEffect.Status.BLINDED):
			continue
		var sprite: CharacterSprite = drawer.world().character(id)
		var face: ReaperEyes.Face = drawer.eyes.of(sprite)
		for i: int in face.boxes.size():
			var from := Vector2i(on_figure(sprite, face.parts[i], face.boxes[i].position))
			var to := Vector2i(on_figure(sprite, face.parts[i], face.boxes[i].end - Vector2i.ONE))
			var whole := Rect2i(from, Vector2i.ONE).merge(Rect2i(to, Vector2i.ONE))
			drawer.px_rect(whole, tone().dim)
