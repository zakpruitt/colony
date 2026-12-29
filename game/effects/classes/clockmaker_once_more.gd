class_name ClockmakerOnceMore
extends ClockmakerLook
## Once More. While it winds up, a clock face opens round the ally it is for, behind it
## ("opening"). At the use the watch clicks and the face stands ("again"): before each blow its long
## hand jumps back a quarter, and a ghost of the ally as it stood in that blow draws back beside
## it. As the blow lands the ghost strikes it: an arc beside the one it strikes, or a streak to one
## far off, and a small face there ("blow"). Then the round breaks up.
##
## And Again brings a third ghost, paler. For The Good One the hand goes all the way round, and the
## ghost is bright. Out of Step: the nearest enemy looks the wrong way at each blow, and turns to
## where it came from a moment too late ("lost"). All of You: a small face at each ally's feet, and
## a ghost of each at once. Word for Word: the face has a second rim, and the ghosts their black.


## One blow to come: its place in the use's seconds, the augment it is of (the ability's own id for
## its own), and whether its ghosts have been called and have struck.
class Beat:
	extends RefCounted
	var at: float = 0.0
	var augment: StringName = &""
	var called: bool = false
	var struck: bool = false


## The blows of one use, in the order they land, and how it is drawn.
class Again:
	extends RefCounted
	var beats: Array[Beat] = []
	## When they land, each moment once: All of You's come with one of the ally's own.
	var moments := PackedFloat32Array()
	var whole: bool = false
	## The act's age as the face began to go, and as the fight was over.
	var closes: float = INF
	var over: float = INF


## Whom one landing struck, by where each stood, and from where.
class Struck:
	extends RefCounted
	var bright: bool = false
	var places := PackedVector2Array()
	## For each ghost that struck: where its middle was, whom it struck by the place in
	## [member places], and whether from afar.
	var from := PackedVector2Array()
	var whom := PackedInt32Array()
	var far := PackedByteArray()


const ID: StringName = &"once_more"
const AND_AGAIN: StringName = &"and_again"
const THE_GOOD_ONE: StringName = &"the_good_one"
const ALL_OF_YOU: StringName = &"all_of_you"
## The face round the ally: its size and how far over the feet its middle is; and the small ones at
## the allies' feet.
const SIZE: int = 21
const UP: float = 16.0
const SMALL_SIZE: int = 7
const SMALL_UP: float = 8.0
## Seconds before its blow that a ghost is called, and those the hand takes to jump.
const LEADS: float = 0.3
const JUMPS: float = 0.2
## Where the hands stand at first, as shares of the round, and how far the long one jumps.
const LONG_FROM: float = 0.0
const SHORT_FROM: float = 10.0 / 12.0
const QUARTER: float = 0.25
## Of a ghost's pixels, the most a third one has.
const PALER: float = 0.5
## How far behind the first a second ghost of one ally stands.
const BESIDE: float = 5.0
## A blow: its seconds; the pixels from its target a ghost stands as it strikes, and the furthest it
## goes; the arc's size inside and out; the size of the small face at the one struck.
const BLOW_LIFE: float = 0.3
const SHORT_OF: float = 12.0
const FURTHEST: float = 40.0
const ARC: Vector2 = Vector2(17, 21)
const FLASH_SIZE: int = 6
## Out of Step: seconds after a blow that the enemy turns to it, and before the next that it looks
## away again; and how wide the line round its feet is as it turns.
const LATE: float = 0.2
const AWAY: float = 0.15
const TURNS_IN: float = 0.2
const TURN_WIDE: Vector2 = Vector2(10, 3)

## The arc being drawn, for the callable that gives each of its pixels its colour, which is made
## once: how much of it is gone from its tail, its light, whether it still flares, and the floor.
var _arc_tail: float = 0.0
var _arc_light: Color = Color.WHITE
var _arc_flares: bool = false
var _arc_floor: int = 0
var _arc_paint: Callable = _arc_colour


func started(event: SimEvent, ability: AbilityDef) -> void:
	drawer.begin(&"opening", event, ability.windup + LEADS)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var opening: ClassDrawer.Act = drawer.find(&"opening", event.source_id)
	if opening != null:
		opening.life = opening.age
	var again := Again.new()
	again.whole = ability.effects[0].multiplier > Content.ability(ID).effects[0].multiplier
	_add_beats(again, ability.effects[0], ID)
	for augment: StringName in [AND_AGAIN, THE_GOOD_ONE, ALL_OF_YOU]:
		_add_beats(again, DrawerEffects.added_by(ability, augment), augment)
	again.beats.sort_custom(func(a: Beat, b: Beat) -> bool: return a.at < b.at)
	for beat: Beat in again.beats:
		if again.moments.is_empty() or not is_equal_approx(again.moments[-1], beat.at):
			again.moments.append(beat.at)
	var last: float = again.beats[-1].at
	var act: ClassDrawer.Act = drawer.begin(&"again", event, last + PAST_LAST * 0.1 + CLOSES)
	again.closes = last + CLOSES * 0.5
	drawer.keep(act, again)
	click(act)


func _add_beats(again: Again, effect: AbilityEffect, augment: StringName) -> void:
	if effect == null:
		return
	for i: int in maxi(effect.repeats, 1):
		var beat := Beat.new()
		beat.at = effect.delay + i * effect.every
		beat.augment = augment
		again.beats.append(beat)


## Out of Step has it look the wrong way: the way it does not look now, at every blow.
func status(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.BLINDED:
		return
	var act: ClassDrawer.Act = drawer.find(&"again", event.source_id)
	var again: Again = drawer.shape_of(act) as Again if act != null else null
	if again == null:
		return
	var lost: ClassDrawer.Act = drawer.begin(&"lost", event, again.moments[-1] + LATE + TURNS_IN)
	drawer.keep(lost, again)
	var wrong: int = -roundi(facing_of(event.target_id))
	for i: int in again.moments.size():
		var at: float = again.moments[i]
		var from: float = at - AWAY if i > 0 else 0.0
		var away: ClockmakerTouch = ClockmakerTouch.lay(
			drawer, event.target_id, ClockmakerTouch.Does.LOOKS, lost, at + LATE - from, from
		)
		away.side = wrong


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"again", event.source_id)
	var again: Again = drawer.shape_of(act) as Again if act != null else null
	var hits := Struck.new()
	hits.bright = augment == THE_GOOD_ONE
	for i: int in drawer.reached_count():
		hits.places.append(drawer.reached_at(i, true))
	drawer.keep(drawer.begin(&"blow", event, BLOW_LIFE), hits)
	if again == null:
		return
	for i: int in again.beats.size():
		if again.beats[i].augment == augment and not again.beats[i].struck:
			again.beats[i].struck = true
			_strike(act, i, hits)
			return


## The ghosts called for blow [param beat] of [param act] strike those of [param hits].
func _strike(act: ClassDrawer.Act, beat: int, hits: Struck) -> void:
	for node: Node2D in drawer.world().fx.nodes(ClockmakerGhost.BUDGET):
		var ghost := node as ClockmakerGhost
		if ghost.act != act or ghost.beat != beat:
			continue
		var whom: int = _nearest(hits.places, _aimed_at(ghost), ghost.feet().x)
		var apart: float = hits.places[whom].x - ghost.feet().x
		var blow: ClockmakerPoses.LastBlow = drawer.poses().of(ghost.of)
		var far: bool = blow.far or absf(apart) > FURTHEST + SHORT_OF
		if apart != 0.0:
			ghost.facing = signf(apart)
		ghost.reach = 0.0 if far else clampf(absf(apart) - SHORT_OF, 0.0, FURTHEST)
		ghost.strike()
		var out: float = ghost.facing * (ghost.reach if not far else 10.0)
		hits.from.append(ghost.feet() + Vector2(out, -UP))
		hits.whom.append(whom)
		hits.far.append(1 if far else 0)


## The place in [param places] nearest to [param aim], or to [param x] where [param aim] is not one.
static func _nearest(places: PackedVector2Array, aim: Vector2, x: float) -> int:
	var found: int = 0
	for i: int in places.size():
		var from: float = aim.x if is_finite(aim.x) else x
		if absf(places[i].x - from) < absf(places[found].x - from):
			found = i
	return found


## Where the one that [param ghost]'s fighter struck last stands; no place at all for one gone.
func _aimed_at(ghost: ClockmakerGhost) -> Vector2:
	var blow: ClockmakerPoses.LastBlow = drawer.poses().of(ghost.of)
	return drawer.middle_of(blow.struck) if drawer.standing(blow.struck) else Vector2(INF, 0.0)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"lost" and not drawer.standing(act.target):
		act.life = act.age
	if act.look != &"again":
		return
	var again: Again = drawer.shape_of(act) as Again
	if not drawer.standing(act.target):
		again.closes = minf(again.closes, act.age)
	for i: int in again.beats.size():
		var beat: Beat = again.beats[i]
		if not beat.called and act.age >= beat.at - LEADS and act.age < again.closes:
			beat.called = true
			_call_ghosts(act, again, i)


func _call_ghosts(act: ClassDrawer.Act, again: Again, place: int) -> void:
	var beat: Beat = again.beats[place]
	var whose: Array[int] = [act.target]
	if beat.augment == ALL_OF_YOU:
		whose = _allies()
	for id: int in whose:
		var ghost: ClockmakerGhost = ghost_with_its_blow(id, act)
		if ghost == null:
			continue
		ghost.beat = place
		ghost.whole = again.whole
		ghost.bright = beat.augment == THE_GOOD_ONE
		ghost.share = PALER if beat.augment == AND_AGAIN else 1.0
		if beat.augment == ALL_OF_YOU and id == act.target:
			ghost.aside.x = -BESIDE * ghost.facing


## The heroes standing in the fight.
func _allies() -> Array[int]:
	var found: Array[int] = []
	for hero: Hero in drawer.world().simulation.party.heroes:
		if drawer.standing(hero.id):
			found.append(hero.id)
	return found


## The fight is over: the face goes, and no blow comes again.
func ending(act: ClassDrawer.Act) -> void:
	if act.look != &"again":
		return
	var again: Again = drawer.shape_of(act) as Again
	again.closes = minf(again.closes, act.age)
	again.over = act.age
	DrawerMath.play_out(act, again.closes + CLOSES)


## Where the long hand is at [param age] seconds after the use of [param again], in turns.
static func long_at(again: Again, age: float) -> float:
	var turns: float = LONG_FROM
	for beat: Beat in again.beats:
		if beat.augment == ALL_OF_YOU:
			continue
		var full: bool = beat.augment == THE_GOOD_ONE
		var takes: float = LEADS if full else JUMPS
		var gone: float = clampf((age - beat.at + LEADS) / takes, 0.0, 1.0)
		turns -= (1.0 if full else QUARTER) * DrawerMath.ease_out(gone)
	return turns


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var middle: Vector2 = feet_of(act.target, act.at) - Vector2(0.0, UP)
	var floor_at: float = drawer.floor_row()
	if act.look == &"opening":
		var open: float = act.age / maxf(act.life - LEADS, 0.01)
		ClockmakerDial.paint(
			canvas, middle, SIZE, lines, LONG_FROM, SHORT_FROM, open, 0.0, floor_at
		)
		return
	if act.look != &"again":
		return
	var again: Again = drawer.shape_of(act) as Again
	var gone: float = clampf((act.age - again.closes) / CLOSES, 0.0, 1.0)
	var long: float = long_at(again, act.age)
	var short: float = SHORT_FROM + (long - LONG_FROM) / 12.0
	ClockmakerDial.paint(canvas, middle, SIZE, lines, long, short, 1.0, gone, floor_at)
	if again.whole:
		ClockmakerDial.rim(canvas, middle, SIZE + 3, lines.dim, 1.0, gone, floor_at)
	for beat: Beat in again.beats:
		var opens: float = beat.at - LEADS
		if beat.augment == ALL_OF_YOU and opens < again.over:
			_draw_small_faces(canvas, act.age - opens, act.age - again.over, floor_at)


## The small faces at the allies' feet, [param since] seconds after they began to open: with the
## fight over they close, [param over] seconds after it.
func _draw_small_faces(canvas: DrawerCanvas, since: float, over: float, floor_at: float) -> void:
	if since < 0.0 or since > LEADS + CLOSES * 2.0:
		return
	var open: float = clampf(since / LEADS, 0.0, 1.0)
	var gone: float = clampf(maxf(since - LEADS - CLOSES, over) / CLOSES, 0.0, 1.0)
	for hero: Hero in drawer.world().simulation.party.heroes:
		if drawer.standing(hero.id):
			var middle: Vector2 = feet_of(hero.id) - Vector2(0.0, SMALL_UP)
			ClockmakerDial.paint(
				canvas, middle, SMALL_SIZE, lines, -since, SHORT_FROM, open, gone, floor_at
			)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"again":
			draw_click(act, act.age)
		&"blow":
			_draw_blow(act)
		&"lost":
			_draw_turns(act)


## A line that runs half round the feet of the enemy that has lost its place, each time it turns to
## where a blow came from.
func _draw_turns(act: ClassDrawer.Act) -> void:
	var again: Again = drawer.shape_of(act) as Again
	var middle: Vector2 = feet_of(act.target, act.at) - Vector2(0.0, TURN_WIDE.y + 2.0)
	for at: float in again.moments:
		var since: float = act.age - at - LATE
		if since < 0.0 or since >= TURNS_IN:
			continue
		var share: float = since / TURNS_IN
		var points: int = roundi(DrawerCanvas.LOWER_HALF * DrawerMath.ease_out(share))
		drawer.ring(middle, TURN_WIDE, lines.hot, Vector3.ZERO, points, drawer.floor_row())


func _draw_blow(act: ClassDrawer.Act) -> void:
	var hits: Struck = drawer.shape_of(act) as Struck
	var share: float = act.age / act.life
	var light: Color = lines.hot if hits.bright or share < 0.4 else lines.colour
	for place: Vector2 in hits.places:
		var size: int = FLASH_SIZE + roundi(3.0 * DrawerMath.ease_out(share))
		ClockmakerDial.paint(drawer, place, size, lines, -act.age * 3.0, 0.4, 1.0, share * share)
	for i: int in hits.from.size():
		var to: Vector2 = hits.places[hits.whom[i]]
		if hits.far[i] == 1:
			_draw_streak(hits.from[i], to, share, light)
		else:
			_draw_arc(hits.from[i], signf(to.x - hits.from[i].x), share, light)


## A streak from [param from] to [param to] that runs after its head and is gone at [param share] 1.
func _draw_streak(from: Vector2, to: Vector2, share: float, light: Color) -> void:
	var tail: Vector2 = from.lerp(to, DrawerMath.ease_out(share))
	drawer.line(tail, to, light, 3, 2)
	drawer.line(to.lerp(tail, 0.35), to, Color.WHITE if share < 0.3 else light)


## The arc of a weapon about [param at], from over the head down before it, thinner from its tail
## on.
func _draw_arc(at: Vector2, way: float, share: float, light: Color) -> void:
	_arc_tail = DrawerMath.ease_out(share)
	_arc_light = light
	_arc_flares = share < 0.5
	_arc_floor = roundi(drawer.floor_row())
	drawer.px_crescent(at, ARC.x, ARC.y, -70.0 * way, 90.0 * way, _arc_paint)


func _arc_colour(along: float, across: float, place: Vector2i) -> Color:
	if along < _arc_tail or place.y >= _arc_floor or across < 0.6 * (1.0 - along):
		return DrawerCanvas.NONE
	return Color.WHITE if _arc_flares and along > 0.8 else _arc_light
