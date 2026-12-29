class_name CharmerSwallowedWhole
extends CharmerLook
## Swallowed Whole. The snake on the hood rears up, grows ([CharmerMaw]) and closes its jaws over
## the strongest enemy ("meal"): nobody stands there any more, and a lump with two eyes goes down
## the snake, a step every half second, to its tail. Then it comes up again and flies out
## ([CharmerThrown]) at the others, who are thrown off their feet as it hits them ("crash").
##
## A guardian is too big. The snake winds round it, presses it at every step ([CharmerGrip]) and
## lets go with a slap; into one that shakes the stun off it bites, and shakes its head.
##
## When its hero needs the snake for something else, or can't hold it any longer, that is back on
## the hood in a moment, and whoever is in it is coughed up.
##
## Chew First: the lump is squeezed at every step; one that is out of the snake is bitten where it
## is ("chewed"). Big Mouth: two lumps. Full Up: each second the stripes light up one by one from
## the lump to the hood ("fills"). Excuse Me: a ring of bubbles goes out with the blow. Aftertaste:
## two rows of tooth marks stay on it as long as it bleeds ("marks").


## One that the snake has swallowed.
class Eaten:
	extends RefCounted
	var id: int = -1
	## Where its middle was as it stood there, and where in the snake it is.
	var stood: Vector2 = Vector2.ZERO
	var at: Vector2 = Vector2.ZERO
	## Its way out, once it is on that.
	var thrown: CharmerThrown


## What one use has going on. Times are of its act, in game seconds.
class Meal:
	extends RefCounted
	var maw := CharmerMaw.new()
	var grip := CharmerGrip.new()
	## When the jaws close, whether they have, and on which tick.
	var bites: float = 0.0
	var is_used: bool = false
	var from: int = 0
	## What lands at the end, on which tick, and when that is.
	var blow: AbilityEffect
	var due: int = 0
	var lands: float = INF
	## The effect of a second one that goes in, null without it, and how long after the bite each
	## step comes.
	var another: AbilityEffect
	var steps: PackedFloat32Array = STEPS
	## When it was squeezed last.
	var chewed: float = -INF
	## Where the snake's nape is as the jaws close, and how far they are open now.
	var there: Vector2 = Vector2.ZERO
	var open: float = 0.0
	## Those in it, the last to go in first, and whether anybody has gone in; and whether it has
	## wound round one too big for that.
	var eaten: Array[Eaten] = []
	var swallows: bool = false
	var holds: bool = false
	## Where its head was as this began, and how far it had grown, when it was out of the hood.
	var began_at: Vector2 = Vector2.INF
	var began_as: float = 0.0
	## When it was cut short, and where its head was then, how far it had grown and was wound.
	var goes: float = INF
	var left_at: Vector2 = Vector2.ZERO
	var left_as: Vector2 = Vector2.ZERO


const ID: StringName = &"swallowed_whole"
const CHEW_FIRST: StringName = &"chew_first"
const BIG_MOUTH: StringName = &"big_mouth"
const EXCUSE_ME: StringName = &"excuse_me"
const AFTERTASTE: StringName = &"aftertaste"
const GULP: String = "GULP"
const GULP_UP: float = 10.0
## The steps of a lump on its way down, in seconds after the bite, how long it rests at each, and
## the seconds it is squeezed for.
const STEPS: Array[float] = [0.5, 1.0, 1.5, 2.0]
const RESTS: float = 0.15
const SQUEEZED: float = 0.18
## The wind-up: in how many seconds it grows and rears up, how far that is, from when on it opens
## its jaws and in how many; and how long before the bite it darts out and closes them.
const GROWS: float = 0.24
const REARS: float = 0.2
const REARED := Vector2(-4, -6)
const OPENS_AT: float = 0.14
const OPENS: float = 0.14
const DARTS: float = 0.18
const SNAPS: float = 0.04
## Where the nape of the big head is at rest from where the small one is, and as it spits.
const RESTING := Vector2(-3, -4)
const SPITTING := Vector2(8, 13)
## How far short of its victim's middle its nape is as the jaws close, at the side of one too big,
## and how high over the floor at the least.
const SHORT: float = 4.0
const OVER_FLOOR: float = 9.0
## Seconds it stays there, and by when after the bite it is home.
const STAYS: float = 0.14
const HOMES: float = 0.58
## How long before the blow the lump sets out for the mouth, the head bends forward, the jaws open,
## and it leaves them, the second of two so much later; and how long after the blow the snake is
## small again.
const COMES_UP: float = 0.5
const BENDS_AT: float = 0.44
const GAPES_AT: float = 0.36
const FLIES: float = 0.24
const NEXT: float = 0.07
const SHRINKS: float = 0.42
## Seconds in which it is back on the hood when it is cut short, and in which it coughs one up.
const HURRIES: float = 0.18
const COUGHS: float = 0.7
## A lump: how much thicker it makes the snake for one and for two, and how flat it is squeezed; how
## far behind the head it is as it has gone in, how far down the tail it comes, which is where it is
## seen beside its hero's back, and how far apart two are; and its eyes.
const LUMP := Vector2(6.2, 5.0)
const FLAT: float = 0.5
const THROAT: float = 6.0
const DOWN: float = 12.0
const TWO_APART: float = 14.0
const EYES: float = 2.0
## How far what is drawn on one in the snake may be from the middle of its lump.
const LUMP_HALF: float = 7.0
## Round a guardian: the seconds in which it winds on, and off again after the blow; how far it
## presses, and at each step for how long, and springs open as it lets go.
const WINDS: float = 0.42
const UNWINDS: float = 0.24
const PRESSES := Vector2(1.0, 3.0)
const PRESSED: float = 0.2
const SPRINGS: float = 7.0
## It shakes one it has bitten into: how far, how fast, how far open its jaws are, where they meet
## ahead of its nape, and how many bits fly a second; and how far that one shudders.
const SHAKES := Vector2(3.0, 2.0)
const SHAKEN := Vector2(34.0, 27.0)
const HALF_OPEN: float = 0.45
const TEETH_AT := Vector2(8, 1)
const SHEDS: float = 22.0
const SHUDDERS: float = 1.0
## The bits of slime that fly at each squeeze, out of the mouth, and off each that is hit; how fast
## and for how long.
const BITS := Vector3i(4, 8, 4)
const FAST: float = 70.0
const BIT_LIFE: float = 0.4

## The tooth marks: how many in a row, how far apart on a small body and on a big one, how far the
## rows are bent, and how far those are from its middle, at the least, as a share of its height, and
## at the most; how wide a body is that is bitten by teeth twice as big; and for how long they are
## white as it hurts.
const TEETH: int = 4
const TEETH_APART := Vector2(2, 6)
const BENT: float = 0.07
const JAW := Vector2(2, 9)
const JAW_OPEN: float = 0.3
const BIG_BODY: float = 24.0
const HURTS: float = 0.15
## How fast the bands of the snake run, in pixels a second, and how far before the tail the light on
## them ends, on the hood.
const RUNS: float = 16.0
const ON_HOOD: float = 8.0
## The tail of a figure that has none.
const NO_LINKS: PackedVector2Array = []

var _top := CharmerInk.new()
## The eyes of those in it, and the light on the scarf's tail.
var _eyes := CharmerInk.new()
var _hung := CharmerInk.new()
var _stripes := CharmerStripes.new()


## When whoever it was for fell and it is begun again, the snake goes on from where it is.
func started(event: SimEvent, ability: AbilityDef) -> void:
	var before: ClassDrawer.Act = drawer.find(&"meal", event.source_id)
	var act: ClassDrawer.Act = _rear_up(event, ability, ability.windup)
	var was: Meal = drawer.shape_of(before) as Meal if before != null else null
	if was != null and not was.is_used:
		var meal := drawer.shape_of(act) as Meal
		meal.began_at = was.maw.head
		meal.began_as = was.maw.grown
		before.life = 0.0


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.find(&"meal", event.source_id)
	if act == null or (drawer.shape_of(act) as Meal).is_used:
		act = _rear_up(event, ability, 0.0)
	var meal := drawer.shape_of(act) as Meal
	meal.is_used = true
	meal.bites = act.age
	meal.from = event.tick
	meal.blow = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	meal.due = DrawerEffects.last_landing(meal.blow, event.tick)
	meal.lands = act.age + when(meal.due, meal.from)
	act.life = meal.lands + SHRINKS
	_aim(act, meal)


## The snake rears up, to bite in [param windup] seconds.
func _rear_up(event: SimEvent, ability: AbilityDef, windup: float) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"meal", event, windup + SLACK)
	drawer.figures.take(act)
	var meal := Meal.new()
	drawer.keep(act, meal)
	meal.bites = windup
	meal.another = DrawerEffects.added_by(ability, BIG_MOUTH)
	meal.maw.way = act.facing
	_aim(act, meal)
	return act


## One it has stunned is swallowed, or held when it is too big for that; or its hero begins to mend.
func status(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.MENDING:
		drawer.begin(&"fills", event, when(event.amount, 0))
	var act: ClassDrawer.Act = drawer.find(&"meal", event.source_id)
	if act == null or event.status != AbilityEffect.Status.STUNNED:
		return
	var meal := drawer.shape_of(act) as Meal
	if not drawer.world().guardians.has(event.target_id):
		_swallow(act, meal, event.target_id)
	elif event.target_id == act.target:
		meal.holds = true


func _swallow(act: ClassDrawer.Act, meal: Meal, id: int) -> void:
	var one := Eaten.new()
	one.id = id
	one.stood = drawer.place_of(id)
	one.at = one.stood
	var further: bool = false
	if not meal.eaten.is_empty():
		further = (one.stood.x - meal.eaten[0].stood.x) * act.facing > 0.0
	else:
		var over: Vector2 = drawer.head_of(id) - Vector2(0.0, GULP_UP)
		SmallWord.say(drawer.world(), GULP, over, act.source)
	meal.eaten.insert(0 if further else meal.eaten.size(), one)
	meal.swallows = true


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"meal", event.source_id)
	var meal: Meal = drawer.shape_of(act) as Meal if act != null else null
	match augment:
		CHEW_FIRST:
			_chew(event, act, meal)
		AFTERTASTE:
			drawer.begin(&"marks", event, effect.seconds).target = drawer.reached(0)
		EXCUSE_ME:
			_crash(event).burps = effect.radius * World.TILE
		ID:
			var crash: CharmerCrash = _crash(event)
			crash.those = those_reached()
			for i: int in crash.those.ids.size():
				_throw_bits(struck_at(crash.those, i), BITS.z, 0.0)
			if meal != null:
				crash.slaps = meal.holds and meal.goes == INF
				for one: Eaten in meal.eaten:
					if one.thrown != null and drawer.standing(one.id):
						crash.flew[one.id] = one.thrown.to
				meal.eaten.clear()


## What lands at the end, its first landing that is told beginning it.
func _crash(event: SimEvent) -> CharmerCrash:
	var act: ClassDrawer.Act = drawer.find(&"crash", event.source_id)
	if act == null or act.age > 0.0:
		act = drawer.begin(&"crash", event, CharmerCrash.LASTS)
		var meal: ClassDrawer.Act = drawer.find(&"meal", event.source_id)
		var on: int = meal.target if meal != null else -1
		drawer.keep(act, CharmerCrash.new(self, drawer.middle_round(on, event)))
	return drawer.shape_of(act) as CharmerCrash


## Whoever is in the snake is squeezed, or pressed by its loops; one that is out of it is bitten.
func _chew(event: SimEvent, act: ClassDrawer.Act, meal: Meal) -> void:
	var those: Reached = those_reached()
	if meal != null and meal.goes == INF:
		meal.chewed = act.age
		for one: Eaten in meal.eaten:
			if those.ids.has(one.id) and one.thrown == null:
				_throw_bits(one.at, BITS.x, 0.0)
				return
		if not meal.swallows:
			_throw_bits(meal.grip.head if meal.holds else _teeth_of(meal), BITS.x, 0.0)
			return
	drawer.keep(drawer.begin(&"chewed", event, CharmerJaws.SHUT), those)


## It draws back onto the hood, unless its hero winds it up again meanwhile.
func dropped(act: ClassDrawer.Act) -> bool:
	_cough_up(act, drawer.shape_of(act) as Meal)
	return true


func ending(act: ClassDrawer.Act) -> void:
	match act.look:
		&"meal":
			var meal := drawer.shape_of(act) as Meal
			_cough_up(act, meal)
			meal.eaten.clear()
			act.life = minf(act.life, meal.goes + HURRIES)
		&"fills", &"marks":
			act.end_tick = 0


func tick(act: ClassDrawer.Act, delta: float) -> void:
	match act.look:
		&"meal":
			_dine(act, drawer.shape_of(act) as Meal)
			_worry(act, drawer.shape_of(act) as Meal, delta)
		&"crash":
			(drawer.shape_of(act) as CharmerCrash).move(act)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"meal":
			_draw_meal(act, drawer.shape_of(act) as Meal)
		&"crash":
			(drawer.shape_of(act) as CharmerCrash).draw(act)
		&"chewed":
			jaws.long = false
			jaws.draw_shut(drawer.shape_of(act) as Reached, act.age)
		&"fills":
			_lay_filling(act)
			ink.draw_on(drawer)
		&"marks":
			_draw_marks(act)


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	match act.look:
		&"meal":
			snake.shine_behind.draw_on(canvas)
			if (drawer.shape_of(act) as Meal).grip.is_behind:
				_top.draw_on(canvas)
		&"fills":
			_hung.draw_on(canvas)


func unlit(act: ClassDrawer.Act, behind: bool) -> CharmerInk:
	if act.look != &"meal":
		return null
	return snake.behind if behind else snake.over


# --- The meal ---------------------------------------------------------------------


## Has the snake off the hood, whoever is in it out of sight, and throws them up in time.
func _dine(act: ClassDrawer.Act, meal: Meal) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null and sprite.companion != null:
		sprite.companion.take()
	elif sprite == null:
		_cough_up(act, meal)
	if not meal.is_used:
		_aim(act, meal)
		return
	var left: float = meal.lands - act.age
	for i: int in meal.eaten.size():
		var one: Eaten = meal.eaten[i]
		if one.thrown == null and left <= FLIES - i * NEXT:
			_spit(act, meal, one)
		if one.thrown != null:
			if left > -SLACK:
				one.thrown.move(act.age)
		elif has_status(one.id, AbilityEffect.Status.STUNNED):
			var lump := Rect2(one.at, Vector2.ZERO).grow(LUMP_HALF)
			drawer.world().character(one.id).loans.carry_off(lump)


## One too big for it shudders as the loops press it, or all the while it is shaken, and slime
## flies.
func _worry(act: ClassDrawer.Act, meal: Meal, delta: float) -> void:
	if not meal.is_used or meal.swallows or act.age >= minf(meal.lands, meal.goes):
		return
	if not drawer.standing(act.target):
		return
	if not meal.holds and drawer.rng().randf() < SHEDS * delta:
		_throw_bits(_teeth_of(meal), 1, 0.0)
	if not meal.holds or _pressed(meal, act.age - meal.bites) > 0.0:
		var by: float = SHUDDERS if int(act.age * 30.0) % 2 == 0 else -SHUDDERS
		drawer.world().character(act.target).loans.move_figure(Vector2(by, 0.0))


## Where its teeth are in the one it has bitten into.
static func _teeth_of(meal: Meal) -> Vector2:
	return meal.maw.head + TEETH_AT * Vector2(meal.maw.way, 1.0)


## Finds where the jaws will close, as those it aims at stand now: over the further of two, or at
## the side of one too big for them.
func _aim(act: ClassDrawer.Act, meal: Meal) -> void:
	var aimed: int = act.target
	if not drawer.standing(aimed):
		return
	if drawer.world().guardians.has(aimed):
		var body: Rect2 = drawer.faces.body_of(aimed)
		meal.there = Vector2(body.position.x if act.facing > 0.0 else body.end.x, 0.0)
		meal.there.y = body.get_center().y
	else:
		for enemy: Combatant in enemies():
			if would_reach(meal.another, act.source, act.target, enemy.id):
				if (drawer.place_of(enemy.id).x - drawer.place_of(aimed).x) * act.facing > 0.0:
					aimed = enemy.id
		meal.there = seen_middle(aimed) - Vector2(SHORT * act.facing, 0.0)
	meal.there.y = minf(meal.there.y, foot_row(aimed) + 1.0 - OVER_FLOOR)


## Whoever is in it flies out of its mouth, at the nearest of the others the blow will reach.
func _spit(act: ClassDrawer.Act, meal: Meal, one: Eaten) -> void:
	one.thrown = CharmerThrown.new(drawer, one.id, one.stood)
	one.thrown.from = one.at
	one.thrown.leaves = act.age
	one.thrown.lands = meal.lands
	one.thrown.due = meal.lands
	var near: float = INF
	for enemy: Combatant in enemies():
		if _is_in(meal, enemy.id):
			continue
		if would_reach(meal.blow, act.source, act.target, enemy.id):
			var to: Vector2 = drawer.place_of(enemy.id) - one.stood
			if absf(to.x) < near:
				near = absf(to.x)
				one.thrown.to = to
	_throw_bits(one.at, BITS.y, act.facing)


static func _is_in(meal: Meal, id: int) -> bool:
	for one: Eaten in meal.eaten:
		if one.id == id:
			return true
	return false


## The snake is needed elsewhere, or nobody holds it any more: it draws back onto the hood, and
## coughs up whoever is in it.
func _cough_up(act: ClassDrawer.Act, meal: Meal) -> void:
	if meal.goes < INF:
		return
	meal.goes = act.age
	meal.left_at = meal.maw.head
	meal.left_as = Vector2(meal.maw.grown, meal.grip.wound)
	act.end_tick = -1
	act.life = act.age + HURRIES
	for one: Eaten in meal.eaten:
		act.life = maxf(act.life, meal.lands + SLACK)
		if one.thrown != null:
			continue
		one.thrown = CharmerThrown.new(drawer, one.id, one.stood)
		one.thrown.from = one.at
		one.thrown.leaves = act.age
		one.thrown.lands = minf(act.age + COUGHS, meal.lands)
		one.thrown.due = meal.lands
		_throw_bits(one.at, BITS.x, act.facing)


## Bits of slime that fly from [param at], to the side [param way], or to all with 0.
func _throw_bits(at: Vector2, many: int, way: float) -> void:
	var dice: RandomNumberGenerator = drawer.rng()
	for i: int in many:
		var out := Vector2(dice.randf_range(-1.0, 1.0), -dice.randf_range(0.2, 1.0))
		if way != 0.0:
			out = Vector2(way * dice.randf_range(0.4, 1.4), -dice.randf_range(0.0, 0.8))
		var colour: Color = tone().hot if i % 3 == 0 else tone().colour
		drawer.spark(at, out * FAST, colour, BIT_LIFE, 3.0 * FAST)


# --- The snake --------------------------------------------------------------------


func _draw_meal(act: ClassDrawer.Act, meal: Meal) -> void:
	_top.clear()
	_eyes.clear()
	snake.clear()
	meal.grip.is_behind = false
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite != null and act.age < meal.goes + HURRIES:
		_lay_snake(act, meal, sprite)
	snake.shine_over.draw_on(drawer)
	if not meal.grip.is_behind:
		_top.draw_on(drawer)
	_eyes.draw_on(drawer)
	for one: Eaten in meal.eaten:
		if one.thrown != null and one.thrown.is_slime() and act.age < meal.lands:
			_draw_slime(one.thrown.at(act.age).round())


## Lays the snake as it is now, with what is in it.
func _lay_snake(act: ClassDrawer.Act, meal: Meal, sprite: CharacterSprite) -> void:
	var maw: CharmerMaw = meal.maw
	var companion: CharmerCompanion = CharmerNeck.on(sprite)
	var links: PackedVector2Array = companion.links() if companion != null else NO_LINKS
	snake.floor_at = drawer.floor_row() - 1.0
	snake.run = -roundf(RUNS * act.age)
	_move_head(act, meal, sprite)
	var gone: float = 0.0
	if meal.holds:
		snake.shines = _shining(act, meal, meal.grip.long)
		gone = _wind(act, meal)
	maw.follow(neck.on_hood(sprite), links)
	snake.thick = Vector2.ONE * lerpf(CharmerMaw.THICK.x, CharmerMaw.THICK.y, maw.grown)
	snake.shines = _shining(act, meal, gone)
	maw.lay(snake, gone)
	_lay_lumps(act, meal)
	if gone == 0.0:
		maw.lay_head(snake, _top, meal.open)


## Moves its head to where it is now: out to the bite, home, forward as it spits, and home again.
func _move_head(act: ClassDrawer.Act, meal: Meal, sprite: CharacterSprite) -> void:
	var maw: CharmerMaw = meal.maw
	var small: Vector2 = neck.rests_at(sprite)
	if act.age >= meal.goes:
		var home: float = minf((act.age - meal.goes) / HURRIES, 1.0)
		maw.head = meal.left_at.lerp(small, smoothstep(0.0, 1.0, home))
		maw.grown = meal.left_as.x * (1.0 - home)
		meal.open = 0.0
		return
	maw.way = act.facing
	var since: float = act.age - meal.bites
	var left: float = meal.lands - act.age
	if since < 0.0:
		var grows: float = smoothstep(0.0, GROWS, act.age)
		maw.grown = lerpf(meal.began_as, 1.0, grows)
		var reared: Vector2 = REARED * Vector2(maw.way, 1.0) * smoothstep(0.0, REARS, act.age)
		var up: Vector2 = _rests(small, maw) + reared
		if meal.began_at != Vector2.INF:
			up = meal.began_at.lerp(up, grows)
		var out: float = clampf(1.0 + since / DARTS, 0.0, 1.0)
		maw.head = up.lerp(meal.there, out * out)
		meal.open = minf(clampf((act.age - OPENS_AT) / OPENS, 0.0, 1.0), minf(-since / SNAPS, 1.0))
		return
	maw.grown = 1.0 - smoothstep(0.4, 1.0, -left / SHRINKS)
	var rest: Vector2 = _rests(small, maw)
	if not meal.swallows:
		var lets_go: float = UNWINDS if meal.holds else SNAPS
		var from: Vector2 = meal.grip.begins() if meal.holds else meal.there
		maw.head = from.lerp(rest, smoothstep(lets_go, SHRINKS, -left))
		meal.open = _shake(meal, act.age, left) if left > 0.0 else 0.0
		return
	var spits: Vector2 = rest + SPITTING * Vector2(maw.way, 1.0)
	var bent: float = smoothstep(0.0, 1.0, (BENDS_AT - left) / (BENDS_AT - FLIES))
	bent *= 1.0 - smoothstep(0.0, 1.0, (-left - SLACK) / (SHRINKS - SLACK))
	maw.head = meal.there.lerp(rest, smoothstep(STAYS, HOMES, since)).lerp(spits, bent)
	meal.open = clampf((GAPES_AT - left) / (GAPES_AT - FLIES), 0.0, 1.0)
	meal.open *= clampf(left / SNAPS, 0.0, 1.0)


## Where its nape is at rest, where the small one is at [param small].
static func _rests(small: Vector2, maw: CharmerMaw) -> Vector2:
	return small + RESTING * Vector2(maw.way, 1.0) * maw.grown


## Its head goes to and fro with what it has bitten into; how far its jaws are open.
func _shake(meal: Meal, age: float, left: float) -> float:
	meal.maw.head += SHAKES * Vector2(sin(SHAKEN.x * age), sin(SHAKEN.y * age))
	if left < 2.0 * SNAPS:
		return left / (2.0 * SNAPS)
	return 1.0 if left < 4.0 * SNAPS else HALF_OPEN


## Winds it round the one it holds, or off again; how much of it lies there.
func _wind(act: ClassDrawer.Act, meal: Meal) -> float:
	var grip: CharmerGrip = meal.grip
	if drawer.standing(act.target):
		grip.hold(drawer.faces.body_of(act.target), foot_row(act.target), act.facing)
	var since: float = act.age - meal.bites
	var past: float = act.age - meal.lands
	if act.age >= meal.goes:
		grip.wound = meal.left_as.y * (1.0 - minf((act.age - meal.goes) / HURRIES, 1.0))
	else:
		grip.wound = smoothstep(0.0, WINDS, since) * (1.0 - smoothstep(0.0, UNWINDS, past))
		grip.presses = lerpf(PRESSES.x, PRESSES.y, _pressed(meal, since))
		if past >= 0.0:
			grip.presses = -SPRINGS
	if grip.wound <= 0.0:
		return 0.0
	snake.thick = Vector2.ONE * CharmerGrip.THICK
	grip.lay(snake)
	meal.maw.head = grip.begins()
	snake.lay_big_head(_top, grip.head, grip.looks, 0.0)
	return grip.long


## How hard the lump is squeezed, or the loops press, [param since] seconds after the bite, from 0
## to 1: at every step, for a moment.
static func _pressed(meal: Meal, since: float) -> float:
	for step: float in meal.steps:
		if since > step - SNAPS and since < step + PRESSED:
			return minf((since - step + SNAPS) / SNAPS, 1.0 - (since - step) / PRESSED)
	return 0.0


## Lays what is in it, a lump for each with its eyes, where each has come to by now.
func _lay_lumps(act: ClassDrawer.Act, meal: Meal) -> void:
	var many: int = meal.eaten.size()
	var since: float = act.age - meal.bites
	for i: int in many:
		var one: Eaten = meal.eaten[i]
		if one.thrown != null:
			continue
		var along: float = _along(meal, i, since, meal.lands - act.age)
		var much: float = (LUMP.x if many == 1 else LUMP.y) * smoothstep(0.0, STAYS, since)
		var squeezed: bool = act.age - meal.chewed < SQUEEZED
		one.at = meal.maw.at(along)
		var flat: float = FLAT if squeezed else 1.0
		snake.lay_lump(snake.over, one.at, meal.maw.toward(along), along, much, flat)
		if drawer.standing(one.id) and not squeezed and since > STAYS:
			_lay_eyes(one.at.round())


## The two eyes of one that looks out of the snake at [param at].
func _lay_eyes(at: Vector2) -> void:
	for y: int in range(-1, 3):
		_eyes.run(at + Vector2(-EYES - 1.0, y), int(2.0 * EYES) + 3, drawer.dark)
	_eyes.column(at + Vector2(-EYES, 0.0), 2, Color.WHITE)
	_eyes.column(at + Vector2(EYES, 0.0), 2, Color.WHITE)


## How far behind its head the [param index]th in the snake is, [param since] seconds after the bite
## and [param left] before the blow: down step by step, and up at once.
func _along(meal: Meal, index: int, since: float, left: float) -> float:
	var first: float = THROAT + index * TWO_APART
	var last: float = minf(meal.maw.hangs + DOWN, meal.maw.long)
	last = maxf(last - (meal.eaten.size() - 1 - index) * TWO_APART, first)
	if left < COMES_UP:
		var out: float = FLIES - index * NEXT
		return lerpf(last, 0.0, clampf((COMES_UP - left) / (COMES_UP - out), 0.0, 1.0))
	var begins: float = RESTS
	for step: int in meal.steps.size():
		var ends: float = meal.steps[step]
		if since < ends or step == meal.steps.size() - 1:
			var share: float = (step + smoothstep(begins, ends - SNAPS, since)) / meal.steps.size()
			return lerpf(first, last, share)
		begins = ends + RESTS
	return last


## The stretch of it whose bands shine as its hero mends: from what is in it, or from its head,
## [param gone] pixels before its neck, on to the hood, once a second.
func _shining(act: ClassDrawer.Act, meal: Meal, gone: float) -> Vector2:
	var fills: ClassDrawer.Act = drawer.find(&"fills", act.source)
	if fills == null or act.age >= meal.goes:
		return Vector2(INF, -INF)
	if not has_status(act.source, AbilityEffect.Status.MENDING):
		return Vector2(INF, -INF)
	var hood: float = gone + meal.maw.hangs - ON_HOOD
	var from: float = 0.0
	for i: int in meal.eaten.size():
		var along: float = _along(meal, i, act.age - meal.bites, meal.lands - act.age)
		if i == 0 or absf(along - hood) > absf(from - hood):
			from = along
	var light: float = lerpf(from, hood, fposmod(fills.age, 1.0))
	return Vector2(minf(from, light), maxf(from, light))


## A ball of slime at [param at].
func _draw_slime(at: Vector2) -> void:
	ink.clear()
	for y: int in range(-CharmerThrown.SLIME, CharmerThrown.SLIME + 1):
		var wide: int = roundi(sqrt(CharmerThrown.SLIME * CharmerThrown.SLIME + 1.0 - y * y))
		ink.run(at + Vector2(-wide, y), 2 * wide + 1, tone().colour if absi(y) < 2 else tone().dim)
	ink.run(at + Vector2(-1, -1), 2, tone().hot)
	ink.draw_on(drawer)


# --- Its augments -----------------------------------------------------------------


## Light runs over the stripes of the scarf from its tail to its head, once a second, while nobody
## else shows it.
func _lay_filling(act: ClassDrawer.Act) -> void:
	ink.clear()
	_hung.clear()
	var sprite: CharacterSprite = drawer.world().character(act.source)
	var companion: CharmerCompanion = CharmerNeck.on(sprite)
	if companion == null or companion.taken or companion.headless:
		return
	if has_status(act.source, AbilityEffect.Status.MENDING):
		var out: float = CharmerStripes.length_of(companion) * (1.0 - fposmod(act.age, 1.0))
		_stripes.lay(companion, neck.on_hood(sprite), out, -1.0, tone(), ink, _hung)


## Two rows of tooth marks on the body of whoever bleeds from them, as far apart as it is big, white
## as it hurts.
func _draw_marks(act: ClassDrawer.Act) -> void:
	if not has_status(act.target, AbilityEffect.Status.BLEEDING):
		return
	var body: Rect2 = drawer.faces.body_of(act.target)
	var middle: Vector2 = body.get_center().round()
	var wide: int = 1 if body.size.x < BIG_BODY else 2
	var apart: float = clampf((body.size.x - 4.0) / (TEETH - 1), TEETH_APART.x, TEETH_APART.y)
	var up: float = clampf(roundf(body.size.y * JAW_OPEN), JAW.x, JAW.y)
	var bright: Color = Color.WHITE if fposmod(act.age, 1.0) < HURTS else tone().hot
	ink.clear()
	for tooth: int in TEETH:
		var off: float = (tooth - (TEETH - 1) / 2.0) * apart
		var bent: float = roundf(off * off * BENT / wide)
		var side: float = roundf(off - (wide - 1) / 2.0)
		_lay_tooth(middle + Vector2(side, bent - up), wide, bright)
		_lay_tooth(middle + Vector2(side, up - wide - bent), wide, bright)
	ink.draw_on(drawer)


## The mark of one tooth, [param wide] pixels wide, its upper left corner at [param at].
func _lay_tooth(at: Vector2, wide: int, bright: Color) -> void:
	for down: int in wide:
		ink.run(at + Vector2(0.0, down), wide, bright)
	ink.run(at + Vector2(0.0, wide), wide, tone().colour)
