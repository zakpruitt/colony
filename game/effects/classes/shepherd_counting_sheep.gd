class_name ShepherdCountingSheep
extends ShepherdLook
## Counting Sheep ("count", one act from the wind-up until the last of it is gone). A small fence
## comes up before the party while it winds up. One sheep after another leaps over everybody's head
## and the fence, over that on the tick it heals, with its number there and a few flecks of wool
## coming down on everybody healed. The enemies' heads go up and down with them, then they sink
## with a small z ([ShepherdSleeper]).
##
## Four, Five: two more. Heavy Eyelids: a bigger z, and heads that hang for as long as the mark is
## on. Sweet Dreams: a small cloud with a sheep in it over everybody who mends. Black Sheep: the
## last one is black, and goes on from over the fence onto an enemy. Lost Count: a number with a
## question mark, then neighbours scuffle, and one alone boxes its own ears.


## All there is of one use. Times are the act's ages.
class Count:
	extends Kept
	var is_used: bool = false
	## The middle of the fence on the floor, and which way the sheep go.
	var fence: Vector2
	var way: float
	## When each sheep is over the fence, where each of those that have set off yet did, and when
	## the last, if that is the black one, lands.
	var beats := PackedFloat32Array()
	var sets_off := PackedFloat32Array()
	var lands: float = INF
	## When they fall asleep, and when they are to hit each other.
	var sleeps: float = INF
	var wakes: float = INF
	var sleepers: Dictionary[int, ShepherdSleeper] = {}
	## Everybody who mends, by id: from when to when, and in which row the cloud is.
	var dreams: Dictionary[int, Vector3] = {}
	## Where the black one came down, and since when.
	var struck: Vector2 = Vector2.ZERO
	var struck_at: float = INF
	## Since when neighbours scuffle, and the middle between each two of them.
	var scuffles: float = INF
	var between := PackedVector2Array()


const ID: StringName = &"counting_sheep"
const FOUR_FIVE: StringName = &"four_five"
const HEAVY_EYELIDS: StringName = &"heavy_eyelids"
const SWEET_DREAMS: StringName = &"sweet_dreams"
const BLACK_SHEEP: StringName = &"black_sheep"
const LOST_COUNT: StringName = &"lost_count"
## Seconds past its time that a wind-up waits for its use, and the black one for its enemy.
const LATE: float = 0.15
## The fence: its middle is halfway from the foremost of the party to the nearest enemy, but so far
## from it at least and at most; how tall its posts are and how far apart, how far its rails go past
## them, on which rows over the floor they are, the seconds a post takes and how much later the next
## one comes, and how long it stays after the last sheep.
const BEFORE: Vector2 = Vector2(13, 18)
const TALL: float = 12.0
const APART: int = 6
const OVER_THE_POSTS: int = 3
const RAILS: PackedInt32Array = [9, 5]
const POST: float = 0.12
const POSTS: float = 0.08
const STAYS: float = 0.4
## How far behind the last of the party a sheep sets off, and how far its run-up is; the seconds
## before it is over the fence at which it does and at which it leaps, and those after that in which
## it comes down; how far behind the fence it does; and how high the leap is, and how flat on top
## (the more the flatter), for it to clear the first head and the last.
const BEHIND: float = 30.0
const RUN_UP: float = 5.0
const RUNS: float = 0.9
const LEAPS: float = 0.76
const COMES_DOWN: float = 0.1
const BEYOND: float = 14.0
const LEAPS_OVER: float = 38.0
const FLAT: float = 3.4
## The seconds before and after a sheep is over the fence in which the enemies look up and down.
const COUNTS: float = 0.25
## How high over the two the black one goes on its way to the enemy, and how high over its feet it
## comes down on that at most.
const DIVES_OVER: float = 26.0
const ON_IT: float = 24.0
## The tufts a sheep leaves as it lands and is gone, and how fast; and the flecks that come down on
## everybody healed.
const TUFTS: int = 6
const TUFTS_FAST: float = 55.0
const FLECKS: int = 2
const FLECKS_FAST: Vector2 = Vector2(4, 14)
const FLECKS_LAST: Vector2 = Vector2(0.4, 0.7)
const FLECKS_FALL: float = 26.0
## The numbers: how far over the floor their middle is, the seconds one is there and jumps out at
## first, and by how much; and how long before the scuffle the wrong one comes.
const SAID_AT: float = 43.0
const SAID: float = 0.6
const JUMPS: float = 0.1
const JUMPS_BY: float = 0.5
const ASKS: float = 0.35
## The clouds: how far over the floor the lower row is and the next over it, how they bob, the
## seconds they take to come and to go, and for how long they are bright: they hang where the
## numbers and the names of the fight rise, which have to be read over them.
const DREAMT_AT: float = 47.0
const ROW: float = 10.0
const BOBS: float = 2.4
const COMES: float = 0.15
const BRIGHT: float = 0.45
## A scuffle: its seconds, how fast its dust rolls, how high over the floor its middle is and how
## far that shakes; and how often the gloves in it come out somewhere else, and how far out.
const SCUFFLES: float = 0.5
const ROLLS: float = 14.0
const SCUFFLE_AT: float = 8.0
const SHAKES: float = 1.5
const PUNCHES: float = 0.1
const REACHES: Vector2 = Vector2(11, 6)

## What the black one is drawn in, and a cloud that hangs there ([constant ShepherdStamp.PAINTS]).
var _black := PackedColorArray()
var _calm := PackedColorArray()


func dress() -> void:
	super()
	_black = [drawer.dark, drawer.dark, lines.dim, lines.dim, Color.WHITE]
	_calm = [drawer.dark, lines.dim, lines.dim, lines.dim, lines.dim]


func started(event: SimEvent, ability: AbilityDef) -> void:
	_begin(drawer.begin(&"count", event, ability.windup + LATE), ability, ability.windup)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = _of_last_use(event.source_id, false)
	if act == null:
		act = drawer.begin(&"count", event, INF)
		act.age = ability.windup
		_begin(act, ability, ability.windup)
	act.life = INF
	var count := drawer.shape_of(act) as Count
	count.is_used = true
	_set_times(count, ability, act.age)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = _of_last_use(event.source_id, true)
	if act == null:
		act = _pick_up(event)
	var count := drawer.shape_of(act) as Count
	match augment:
		ID, FOUR_FIVE, HEAVY_EYELIDS:
			if effect.does == AbilityEffect.Does.HEAL:
				_shed()
			else:
				_put_to_sleep(act, count, effect)
		SWEET_DREAMS:
			_send_dreams(act, count, effect.seconds)
		BLACK_SHEEP:
			var under: ShepherdSleeper = _sleeper(count, drawer.reached(0))
			under.struck = act.age
			count.struck_at = act.age
			count.struck = under.on_it(ON_IT)
		LOST_COUNT:
			_have_them_scuffle(act, count)


func status_ended(event: SimEvent) -> void:
	for act: ClassDrawer.Act in drawer._acts:
		var count: Count = drawer.shape_of(act) as Count
		if count == null or act.source != event.source_id:
			continue
		if event.status == AbilityEffect.Status.MENDING and count.dreams.has(event.target_id):
			count.dreams[event.target_id].y = minf(count.dreams[event.target_id].y, act.age)
		elif count.sleepers.has(event.target_id):
			count.sleepers[event.target_id].wakes(event.status, act.age)


func ending(act: ClassDrawer.Act) -> void:
	super(act)
	var count := drawer.shape_of(act) as Count
	for id: int in count.dreams:
		count.dreams[id].y = minf(count.dreams[id].y, act.age)
	count.sleepers.clear()


# --- A use, from its beginning -------------------------------------------------------


## The act of the newest use of the Shepherd with [param id], or, unless [param is_used], of a
## wind-up whose use has not come; null for none.
func _of_last_use(id: int, is_used: bool) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.find(&"count", id)
	if act == null or (drawer.shape_of(act) as Count).is_used != is_used:
		return null
	return act


## [param act] shows a use of [param ability] that comes at the age [param use]: the fence stands
## before where the party is as the last of them jumps, whoever is still on the way there now.
func _begin(act: ClassDrawer.Act, ability: AbilityDef, use: float) -> Count:
	var count := Count.new()
	drawer.keep(act, count)
	_set_times(count, ability, use)
	var front: Vector2 = drawer.ground.front_in(maxf(count.beats[-1] - act.age, 0.0), act)
	count.way = 1.0 if front.y >= front.x else -1.0
	var before: float = clampf(absf(front.y - front.x) * 0.5, BEFORE.x, BEFORE.y)
	count.fence.x = drawer.ground.on_it(front.x + before * count.way)
	count.fence.y = drawer.floor_row()
	return count


## Behind the last of the party as they are drawn now, from where a sheep sets off.
func _behind_them(act: ClassDrawer.Act, way: float) -> float:
	var last: float = feet_of(act.source, act.from).x * way
	var battle: Battle = drawer.world().simulation.expedition.battle
	for hero: Combatant in battle.heroes if battle != null else []:
		if hero.is_alive():
			last = minf(last, feet_of(hero.id, act.from).x * way)
	return drawer.ground.behind(last * way, way, BEHIND)


## Works out when everything is to happen, for a use at [param use] of the act's age.
func _set_times(count: Count, ability: AbilityDef, use: float) -> void:
	count.beats.clear()
	var jump: AbilityEffect = DrawerEffects.own_later(ability, AbilityEffect.Does.HEAL)
	var more: AbilityEffect = DrawerEffects.added_by(ability, FOUR_FIVE)
	for i: int in jump.repeats:
		count.beats.append(use + jump.delay + i * jump.every)
	for i: int in more.repeats if more != null else 0:
		count.beats.append(use + more.delay + i * more.every)
	var black: AbilityEffect = DrawerEffects.added_by(ability, BLACK_SHEEP)
	count.lands = use + black.delay if black != null else INF
	count.sleeps = use + DrawerEffects.own_later(ability, AbilityEffect.Does.STATUS).delay
	var cross: AbilityEffect = DrawerEffects.added_by(ability, LOST_COUNT)
	count.wakes = use + cross.delay if cross != null else INF


## A use that the game skipped, as old as it is by [param event], one of its landings.
func _pick_up(event: SimEvent) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"count", event, INF)
	var ability: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	act.facing = facing_of(event.source_id)
	act.age = ability.windup + since_use(event)
	_begin(act, ability, ability.windup).is_used = true
	return act


func _sleeper(count: Count, id: int) -> ShepherdSleeper:
	if not count.sleepers.has(id):
		count.sleepers[id] = ShepherdSleeper.new(self, id)
	return count.sleepers[id]


# --- What lands ----------------------------------------------------------------------


## A few flecks of wool come down on everybody whom the landing being handed on healed.
func _shed() -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	for i: int in drawer.reached_count():
		var over: Vector2 = drawer.head_of(drawer.reached(i)) - Vector2(0.0, 4.0)
		for fleck: int in FLECKS:
			var flung: Vector2 = Vector2.from_angle(rng.randf_range(-PI, 0.0))
			flung *= rng.randf_range(FLECKS_FAST.x, FLECKS_FAST.y)
			var spot := over + Vector2(rng.randf_range(-6.0, 6.0), 0.0)
			var life: float = rng.randf_range(FLECKS_LAST.x, FLECKS_LAST.y)
			drawer.spark(spot, flung, tone().hot, life, FLECKS_FALL)


## Those whom the landing being handed on reached sleep, or, by [param effect], are drowsy.
func _put_to_sleep(act: ClassDrawer.Act, count: Count, effect: AbilityEffect) -> void:
	for i: int in drawer.reached_count():
		var one: ShepherdSleeper = _sleeper(count, drawer.reached(i))
		if effect.status == AbilityEffect.Status.STUNNED:
			one.asleep = Vector2(act.age, INF)
		else:
			one.drowsy = Vector2(act.age, INF)


## A cloud over everybody whom the landing being handed on reached, the next one's a row higher.
func _send_dreams(act: ClassDrawer.Act, count: Count, seconds: float) -> void:
	for i: int in drawer.reached_count():
		var before: int = 0
		for other: int in drawer.reached_count():
			before += int(drawer.reached_at(other).x < drawer.reached_at(i).x)
		count.dreams[drawer.reached(i)] = Vector3(act.age, act.age + seconds, before % 2)


## Those whom the landing being handed on reached hit their neighbours, and one alone itself.
func _have_them_scuffle(act: ClassDrawer.Act, count: Count) -> void:
	_have_wool_fly()
	count.scuffles = act.age
	count.between.clear()
	for i: int in drawer.reached_count():
		var at: Vector2 = drawer.reached_at(i)
		var one: ShepherdSleeper = _sleeper(count, drawer.reached(i))
		one.cross = act.age
		one.hits = 0.0
		var nearest: float = INF
		var next: float = INF
		for other: int in drawer.reached_count():
			var way: float = drawer.reached_at(other).x - at.x
			if other == i:
				continue
			if absf(way) < absf(nearest):
				nearest = way
				one.hits = 1.0 if way >= 0.0 else -1.0
			if way > 0.0 or (way == 0.0 and other > i):
				next = minf(next, way)
		if next < INF:
			count.between.append(at + Vector2(next * 0.5, 0.0))


# --- Each frame ----------------------------------------------------------------------


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var count := drawer.shape_of(act) as Count
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null and count.ended == INF:
		var looks_up: float = _looks_up(count, act.age)
		for monster: Combatant in battle.monsters:
			if monster.is_alive():
				_sleeper(count, monster.id).hold(act, looks_up)
	while count.sets_off.size() < count.beats.size():
		if act.age < count.beats[count.sets_off.size()] - RUNS:
			break
		count.sets_off.append(_behind_them(act, count.way))
	if count.struck_at == INF and count.lands < INF:
		var nearest: int = nearest_to(act.source)
		if nearest >= 0:
			count.struck = _sleeper(count, nearest).on_it(ON_IT)
		if act.age >= count.lands + LATE:
			count.struck_at = act.age
	if count.is_used and _is_over(act, count):
		act.life = act.age


## How far up the enemies look at [param age], from 0 to 1: highest as a sheep is over the fence.
static func _looks_up(count: Count, age: float) -> float:
	for beat: float in count.beats:
		var off: float = absf(age - beat) / COUNTS
		if off < 1.0:
			return 0.5 + 0.5 * cos(PI * off)
	return 0.0


## Whether nothing of it is to be seen any more, nor to come.
func _is_over(act: ClassDrawer.Act, count: Count) -> bool:
	var last: float = minf(count.beats[-1], count.ended) + COMES_DOWN + ShepherdTufts.LAST
	if count.lands < INF:
		last = maxf(last, minf(count.lands + LATE, count.ended) + ShepherdTufts.LAST)
	if count.scuffles < INF:
		last = maxf(last, count.scuffles + SCUFFLES)
	for id: int in count.dreams:
		last = maxf(last, count.dreams[id].y + COMES)
	if act.age < last:
		return false
	for id: int in count.sleepers:
		if not count.sleepers[id].is_awake(act.age):
			return false
	return true


# --- Drawing -------------------------------------------------------------------------


func draw(act: ClassDrawer.Act) -> void:
	var count := drawer.shape_of(act) as Count
	_draw_fence(act, count)
	for id: int in count.dreams:
		_draw_dream(act, count.dreams[id], id)
	for id: int in count.sleepers:
		if drawer.standing(id):
			count.sleepers[id].draw(act.age)
	for i: int in count.beats.size():
		_draw_sheep(act, count, i)
	if act.age >= count.scuffles and act.age < count.scuffles + SCUFFLES:
		for i: int in count.between.size():
			_draw_scuffle(act, count, i)
	_draw_number(act, count)


## The posts come up one after another with the rails between them, and go down again as nothing is
## to jump over them any more.
func _draw_fence(act: ClassDrawer.Act, count: Count) -> void:
	var goes: float = count.beats[-1] + STAYS
	if count.wakes < INF:
		goes = maxf(goes, count.wakes)
	goes = minf(goes, count.ended)
	var left: int = roundi(count.fence.x) - APART
	var row: int = roundi(count.fence.y)
	var up: float = 1.0
	for post: int in 3:
		up = (act.age - post * POSTS) / POST
		up = minf(up, (goes + (2 - post) * POSTS + POST - act.age) / POST)
		var tall: int = roundi(TALL * clampf(up, 0.0, 1.0))
		if tall > 0:
			var x: int = left + post * APART
			drawer.px_rect(Rect2i(x, row - tall, 1, tall), lines.colour)
			drawer.px_rect(Rect2i(x, row - tall, 1, mini(tall, 2)), lines.hot)
	if up < 1.0:
		return
	var wide: int = APART * 2 + 1 + OVER_THE_POSTS * 2
	for i: int in RAILS.size():
		var colour: Color = lines.hot if i == 0 else lines.colour
		drawer.px_rect(Rect2i(left - OVER_THE_POSTS, row - RAILS[i], wide, 1), colour)


## Where the feet of sheep [param index] are at [param age], and in z how it holds its legs, 0
## gathered and 1 stretched, or -1 when it is not there.
func _sheep_at(count: Count, index: int, age: float) -> Vector3:
	var since: float = age - count.beats[index]
	var goes_on: bool = index == count.beats.size() - 1 and count.lands < INF
	var is_out: bool = index < count.sets_off.size() and since >= -RUNS
	if not is_out or age >= count.struck_at or (since >= COMES_DOWN and not goes_on):
		return Vector3(0, 0, -1)
	var leaps: float = count.sets_off[index] + RUN_UP * count.way
	var low: float = count.fence.y - 1.0
	if since < -LEAPS:
		var run: float = (since + RUNS) / (RUNS - LEAPS)
		var runs: float = lerpf(count.sets_off[index], leaps, run)
		return Vector3(runs, low - 3.0 * there_and_back(run), 0)
	var x: float = lerpf(leaps, count.fence.x, minf((since + LEAPS) / LEAPS, 1.0))
	if since > 0.0 and not goes_on:
		x += BEYOND * count.way * since / COMES_DOWN
	var gone: float = (x - leaps) / (count.fence.x + BEYOND * count.way - leaps)
	var high: float = LEAPS_OVER * (1.0 - absf(gone * 2.0 - 1.0) ** FLAT)
	if since < 0.0 or not goes_on:
		return Vector3(x, low - high, float(gone < 0.85))
	var dives: float = minf(since / maxf(count.lands - count.beats[index], 0.01), 1.0)
	var down: Vector2 = Vector2(x, low - high).lerp(count.struck, dives)
	return Vector3(down.x, down.y - DIVES_OVER * sin(PI * dives), float(dives < 0.8))


func _draw_sheep(act: ClassDrawer.Act, count: Count, index: int) -> void:
	var is_black: bool = index == count.beats.size() - 1 and count.lands < INF
	var worn: PackedColorArray = _black if is_black else paints
	var goes: float = count.struck_at if is_black else count.beats[index] + COMES_DOWN
	if count.ended < goes and _sheep_at(count, index, count.ended).z < 0.0:
		return
	goes = minf(goes, count.ended)
	var since: float = act.age - goes
	if since >= 0.0:
		var gone: Vector3 = _sheep_at(count, index, goes - 0.001)
		var middle := Vector2(gone.x, gone.y - 5.0)
		var most: float = count.ended + GOES_BY - goes
		var salt: int = act.salt + index
		ShepherdTufts.draw(
			drawer, worn, middle, since, TUFTS, TUFTS_FAST, salt, 0.0, Vector2.ZERO, most
		)
		return
	var at: Vector3 = _sheep_at(count, index, act.age)
	if at.z < 0.0:
		return
	var grown: float = clampf((act.age - count.beats[index] + RUNS) / 0.08, 0.5, 1.0)
	ShepherdPictures.sheep[int(at.z)].draw(
		drawer, Vector2(at.x, at.y), worn, count.way, Vector2.ONE * grown
	)


## The number of the sheep that is over the fence, or, before they hit each other, the next one
## with a question mark.
func _draw_number(act: ClassDrawer.Act, count: Count) -> void:
	if act.age >= count.ended:
		return
	var said: int = 0
	var since: float = INF
	for beat: float in count.beats:
		if act.age >= beat:
			said += 1
			since = act.age - beat
	var asks: float = act.age - (count.wakes - ASKS)
	if asks >= 0.0:
		since = asks
	if said == 0 or since >= SAID:
		return
	var pops: Vector2 = Vector2.ONE * (1.0 + JUMPS_BY * maxf(1.0 - since / JUMPS, 0.0))
	var at: Vector2 = count.fence - Vector2(0.0, SAID_AT)
	if asks < 0.0:
		ShepherdPictures.numbers[said].draw(drawer, at, paints, 1.0, pops)
		return
	at.x += roundf(sin(asks * 40.0))
	ShepherdPictures.numbers[said + 1].draw(drawer, at - Vector2(4, 0), paints, 1.0, pops)
	ShepherdPictures.numbers[0].draw(drawer, at + Vector2(5, 0), paints, 1.0, pops)


## A small cloud with a sheep in it over ally [param id], who mends as [param dream] says.
func _draw_dream(act: ClassDrawer.Act, dream: Vector3, id: int) -> void:
	var since: float = act.age - dream.x
	if act.age >= dream.y + COMES or not is_seen(id) or not drawer.standing(id):
		return
	var comes: float = minf(since / COMES, (dream.y + COMES - act.age) / COMES)
	var beat: float = fposmod(since, 1.0)
	var shape: Vector2 = Vector2.ONE * clampf(comes, 0.4, 1.0)
	if since >= 1.0 and beat < COMES:
		shape *= 1.0 + 0.15 * there_and_back(beat / COMES)
	var up: float = DREAMT_AT + ROW * dream.z + roundf(sin(since * BOBS + id))
	var worn: PackedColorArray = paints if since < BRIGHT else _calm
	ShepherdPictures.dream.draw(drawer, feet_of(id) - Vector2(0.0, up), worn, 1.0, shape)


## Dust rolls between two that hit each other, and a glove comes out of it now here, now there.
func _draw_scuffle(act: ClassDrawer.Act, count: Count, index: int) -> void:
	var since: float = act.age - count.scuffles
	var frame: int = int(since * ROLLS) + index
	var grown: float = clampf(minf(since, SCUFFLES - since) / 0.08, 0.3, 1.0)
	var middle: Vector2 = count.between[index] - Vector2(0.0, SCUFFLE_AT)
	middle.x += SHAKES * sin(since * 60.0)
	for side: int in [-1, 1]:
		var punch: int = int(since / PUNCHES) * 2 + index * 7 + side
		var turned: float = (ShepherdTufts.share(act.salt, punch) - 0.7) * PI * 0.6
		var out: Vector2 = Vector2(cos(turned) * side, sin(turned)) * REACHES * grown
		ShepherdPictures.fist.draw(drawer, middle + out, paints, side)
	var way: float = 1.0 if frame % 4 < 2 else -1.0
	ShepherdPictures.scuffle[frame % 2].draw(drawer, middle, paints, way, Vector2.ONE * grown)
