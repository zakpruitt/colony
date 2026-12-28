class_name ShellbackSlick
extends ShellbackLook
## Slick. While it winds up it pours slime, which runs out along the floor under everybody the use
## will slow ("pour"). From the use on that lies there as a film with lights and slow bubbles in it
## ("film"), and that act has what becomes of those on it as well ([class Footing]): they lose their
## footing as they are slowed. The Shellback slides back on it, then in, its shell first, shoves
## them all as the blow lands, and slides home ("slide", its way a [ShellbackSliding]).
##
## Stuck Fast: thick strings hold the nearest by its feet, which it tries to lift. Bubbles: three
## waves of them rise out of the film and burst on whoever they reach. Slippery: their feet slide to
## and fro under them. Second Coat: another film runs out over the first, bright at its front, and
## ends in a splash. Cool Slime: the film runs back under the party's feet too, and pale drops rise
## from it whenever it mends somebody.


## The film of one use. Times are the act's ages, places pixels.
class Film:
	extends RefCounted
	## Game seconds it was poured for before the use: its lights run on from there.
	var poured: float = 0.0
	## Where its hero stood, where it ends ahead of that and behind it, and how much further ahead
	## the shove takes it.
	var start: float = 0.0
	var ahead: float = 0.0
	var behind: float = 0.0
	var pushed: float = 0.0
	## When the shove lands, and when each of its two ways dries up.
	var shove: float = INF
	var dries: float = 0.0
	var dries_behind: float = 0.0
	## The effect that has bubbles burst, when each wave of them does, and when the second film is
	## all the way out.
	var bubbles: AbilityEffect
	var bursts := PackedFloat32Array()
	var second: float = INF
	## The last landing: whom it reached, when, and which it was.
	var those: Reached
	var struck: float = -INF
	var struck_by: StringName = &""
	var each: Dictionary[int, Footing] = {}


## How one on the film stands, each since or until when.
class Footing:
	extends RefCounted
	var lost: float = -INF
	var hops: float = -INF
	## Strings hold on to it until then, by the floor there.
	var stuck: float = -INF
	var by: float = 0.0
	var slides: float = -INF


const ID: StringName = &"slick"
const STUCK_FAST: StringName = &"stuck_fast"
const BUBBLES: StringName = &"bubbles"
const SECOND_COAT: StringName = &"second_coat"
const COOL_SLIME: StringName = &"cool_slime"
## How far behind its feet the film begins, and its rows of bumps.
const TAIL: float = 8.0
const ROWS: int = 2
## Seconds it takes to run back under the party, to be taken on by the shove, and to dry up.
const RUNS_BACK: float = 0.4
const TAKEN_ON: float = 0.3
const DRIES: float = 0.7
## As it pours: how low and wide the Shellback sits, how far it leans back, in radians, and the
## drops that fly out ahead of it a second.
const SITS := Vector2(1.12, 0.87)
const LEANS_BACK: float = 0.1
const POURS: float = 70.0
## As it slides: how much longer and lower it is at full pace; its shell, how big it is then, where
## its middle is from the feet at first (ahead, up), and how much further ahead it is held out; how
## far behind its own place it is at the least as it shoves; the drops behind it a second; and the
## seconds of the arc at the shove.
const STRETCHES := Vector2(1.14, 0.88)
const HELD_OUT: float = 8.5
const HELD := Vector2(6.0, 11.0)
const LEAST: float = 12.0
const SPRAYS: float = 60.0
const FLASH: float = 0.18
## One that loses its footing: for how long, how far its feet shoot out, in pixels, and how far over
## a small one tips, in radians.
const LOSES: float = 0.45
const SHOOTS: float = 5.0
const TIPS: float = 0.5
## And as it is shoved: for how long, and how high a small one hops.
const HOP: float = 0.3
const HOPS: float = 7.0
## One that sticks: seconds from one try to lift its feet to the next, how high it gets them, and
## how much it stretches for it. One that floats is pulled down so near to the floor. Taken so far
## from where the strings hold on it tears loose, and they hold on anew.
const TRIES: float = 0.5
const LIFTS: float = 6.0
const STRETCHED := Vector2(0.9, 1.2)
const NEAR: float = 7.0
const TEARS: float = 8.0
## One whose feet slide: seconds of one slide to and fro, how far, in how many seconds it begins,
## and how long the streak is that they leave.
const SLIDES: float = 0.7
const SLID: float = 4.0
const BEGINS: float = 0.3
const STREAK: float = 7.0
## A bubble rises for so long before it bursts; the two at each enemy: how far aside and how far
## over its middle each gets, how much later the second is, and how big they are in the end; the
## seconds of a burst, how far it goes, and the drops it throws.
const RISES: float = 0.5
const ENDS: Array[Vector2] = [Vector2(5, -3), Vector2(-5, 2)]
const LATER: float = 0.1
const SIZES: Array[int] = [4, 3]
const POPS: float = 0.2
const POP_WIDE: float = 4.0
const POP_DROPS: int = 2
## The front of the second film: the seconds it takes to run out, and the drops it throws up a
## second.
const RUNS: float = 0.4
const FRONT_DROPS: float = 45.0
## The crest of the shove; the splash: its seconds; its arms about one it strikes: how many, from
## one side over the top to the other, in degrees from straight up, how far out they begin and end,
## and how far they sink; how high the slime leaps from the floor under it; the drops it throws.
const SHOVES: float = 0.35
const SHOVED: float = 6.0
const SPLASH: float = 0.4
const ARMS: int = 5
const ARMS_TO: float = 115.0
const ARMS_FROM := Vector2(2.0, 9.0)
const ARMS_OUT := Vector2(7.0, 13.0)
const ARMS_SINK: float = 7.0
const LEAPS: float = 9.0
const SPLASH_DROPS: int = 4
## The drops that rise as it mends somebody: how many, how far each way, how fast and how long.
const RISING: int = 3
const RISING_WIDE: float = 7.0
const RISING_UP: float = 30.0
const RISING_LIFE: float = 0.7


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"pour", event, ability.windup + SLACK)
	act.reach = ability.effects[0].radius * World.TILE
	drawer.figures.take(act)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"film", event, 0.0)
	var film: Film = _lay_out(act, ability)
	var pour: ClassDrawer.Act = drawer.find(&"pour", event.source_id)
	if pour != null:
		film.poured = pour.age
		pour.life = 0.0

	var sliding := ShellbackSliding.new()
	var slide: ClassDrawer.Act = close(&"slide", event, sliding)
	slide.reach = act.reach
	sliding.way = act.facing
	sliding.shove = film.shove
	sliding.pushed = film.pushed
	sliding.home = act.from.x
	sliding.goal = _place_to_shove(slide, sliding)


## The film of [param ability] about the hero of [param act], which shows it from the use on: where
## it lies and what comes of it when.
func _lay_out(act: ClassDrawer.Act, ability: AbilityDef) -> Film:
	var film := Film.new()
	var slow: AbilityEffect = ability.effects[0]
	act.reach = slow.radius * World.TILE
	film.start = act.from.x
	film.ahead = _on_the_floor(film.start + act.reach * act.facing)
	film.behind = film.start
	film.dries = slow.seconds
	film.shove = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE).delay
	film.pushed = DrawerEffects.own_later(ability, AbilityEffect.Does.PUSH).push_tiles * World.TILE

	film.bubbles = DrawerEffects.added_by(ability, BUBBLES)
	for i: int in film.bubbles.repeats if film.bubbles != null else 0:
		film.bursts.append(film.bubbles.delay + i * film.bubbles.every)
	var again: AbilityEffect = DrawerEffects.added_by(ability, SECOND_COAT)
	if again != null:
		film.second = again.delay
		film.dries = again.delay + again.seconds
	var cools: AbilityEffect = DrawerEffects.added_by(ability, COOL_SLIME)
	if cools != null:
		film.behind = _on_the_floor(_last_of_all(act) - TAIL * act.facing)
		film.dries_behind = cools.seconds
	act.life = maxf(film.dries, film.dries_behind) + DRIES
	drawer.keep(act, film)
	return film


## Those whom the use slows, holds and has slip. The film lies ready for them.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"film", event.source_id)
	var sprite: CharacterSprite = drawer.world().character(event.target_id)
	if act == null or sprite == null or event.target_id < Expedition.FIRST_MONSTER_ID:
		return
	var one: Footing = _footing_of(drawer.shape_of(act) as Film, event.target_id)
	var until: float = act.age + float(event.amount) / Simulation.TICKS_PER_SECOND
	match event.status:
		AbilityEffect.Status.SLOWED:
			one.lost = act.age
		AbilityEffect.Status.STUNNED:
			one.stuck = until
			one.by = sprite.position.x
		AbilityEffect.Status.BLINDED:
			one.slides = until


## One whose use the game skipped finds the film as it would lie by then.
func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"film", event.source_id)
	if act == null:
		act = drawer.begin(&"film", event, 0.0)
		_lay_out(act, drawer.world().class_drawers.held_by(event.source_id, ID))
		act.age = effect.delay
	var film := drawer.shape_of(act) as Film
	act.life = maxf(act.life, act.age + SPLASH)
	if effect.does == AbilityEffect.Does.DAMAGE:
		film.those = those_reached()
		film.struck = act.age
		film.struck_by = augment
	for i: int in drawer.reached_count():
		var one: Footing = _footing_of(film, drawer.reached(i))
		if effect.does == AbilityEffect.Does.STATUS:
			one.lost = act.age
		elif augment == ID:
			one.hops = act.age
		elif augment == BUBBLES:
			_throw_up(drawer.reached_at(i, true), POP_DROPS)
		else:
			_throw_up(Vector2(drawer.reached_at(i).x, drawer.floor_row() - 2.0), SPLASH_DROPS)


## A status of its that was shaken off, or ended before its time.
func status_ended(event: SimEvent) -> void:
	for act: ClassDrawer.Act in drawer.acts():
		var film: Film = drawer.shape_of(act) as Film
		if film == null or act.source != event.source_id or not film.each.has(event.target_id):
			continue
		var one: Footing = film.each[event.target_id]
		match event.status:
			AbilityEffect.Status.STUNNED:
				one.stuck = minf(one.stuck, act.age)
			AbilityEffect.Status.BLINDED:
				one.slides = minf(one.slides, act.age)


## Pale drops rise out of the film under one that it mends.
func mended(event: SimEvent) -> void:
	var sprite: CharacterSprite = drawer.world().character(event.target_id)
	if sprite == null:
		return
	for i: int in RISING:
		var aside: float = lerpf(-RISING_WIDE, RISING_WIDE, (i + 0.5) / RISING)
		drawer.spark(
			Vector2(sprite.position.x + aside, drawer.floor_row() - 2.0),
			Vector2(0.0, -RISING_UP - 8.0 * (i % 2)),
			Color.WHITE if i % 2 == 1 else tone().hot,
			RISING_LIFE
		)


func ending(act: ClassDrawer.Act) -> void:
	if act.look != &"film":
		act.end_tick = 0
		return
	var film := drawer.shape_of(act) as Film
	film.dries = minf(film.dries, act.age)
	film.dries_behind = minf(film.dries_behind, act.age)
	film.each.clear()
	film.bursts.clear()
	film.second = INF
	act.life = act.age + DRIES


func tick(act: ClassDrawer.Act, delta: float) -> void:
	match act.look:
		&"pour":
			_pour(act, delta)
		&"film":
			var film := drawer.shape_of(act) as Film
			_move_those(act, film)
			_drip(act, film, delta)
		&"slide":
			_slide(act, drawer.shape_of(act) as ShellbackSliding, delta)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"pour":
			var out: float = act.reach * DrawerMath.ease_out(_wound(act))
			_lay(act, act.from.x - TAIL * act.facing, act.from.x + out * act.facing, act.age, 0.0)
		&"film":
			_draw_film(act, drawer.shape_of(act) as Film)
		&"slide":
			_draw_slide(act, drawer.shape_of(act) as ShellbackSliding)


# --- The film ----------------------------------------------------------------------


## [param x], or the end of the floor the fight is on if that is nearer.
func _on_the_floor(x: float) -> float:
	var room: LabyrinthChamber = drawer.world().simulation.expedition.chamber()
	if room == null:
		return x
	var columns: Vector2i = room.floor_columns()
	return clampf(x, columns.x * World.TILE, (columns.y + 1.0) * World.TILE)


## Where the ally furthest behind the Shellback of [param act] stands, or that itself.
func _last_of_all(act: ClassDrawer.Act) -> float:
	var last: float = act.from.x * act.facing
	for hero: Hero in drawer.world().simulation.party.heroes:
		if drawer.standing(hero.id):
			last = minf(last, drawer.world().character(hero.id).position.x * act.facing)
	return last * act.facing


static func _footing_of(film: Film, id: int) -> Footing:
	if not film.each.has(id):
		film.each[id] = Footing.new()
	return film.each[id]


## A film between two places, with its lights and bumps, and bubbles while it is wet.
func _lay(act: ClassDrawer.Act, from: float, to: float, clock: float, dry: float) -> void:
	ShellbackSlime.film(drawer, tone(), from, to, clock, dry, ROWS)
	if dry <= 0.0 and act.look == &"film":
		ShellbackSlime.simmer(drawer, tone(), from, to, clock)


func _draw_film(act: ClassDrawer.Act, film: Film) -> void:
	var clock: float = act.age + film.poured
	var way: float = act.facing
	if film.behind != film.start:
		var back: float = DrawerMath.ease_out(act.age / RUNS_BACK)
		var dry_behind: float = clampf((act.age - film.dries_behind) / DRIES, 0.0, 1.0)
		_lay(act, film.start, lerpf(film.start, film.behind, back), clock, dry_behind)
	var on: float = film.pushed * DrawerMath.ease_out((act.age - film.shove) / TAKEN_ON)
	var end: float = _on_the_floor(film.ahead + on * way)
	if film.dries > 0.0:
		var dry: float = clampf((act.age - film.dries) / DRIES, 0.0, 1.0)
		_lay(act, film.start - TAIL * way, end, clock, dry)
	_draw_second(act, film, end)
	for id: int in film.each:
		if drawer.standing(id):
			_draw_footing(id, film.each[id], act.age)
	for burst: float in film.bursts:
		if act.age >= burst - RISES and act.age < burst:
			_draw_rising(act, film.bubbles, burst - act.age)
	_draw_landing(act, film)


## The second film runs out over the first, bright at its front.
func _draw_second(act: ClassDrawer.Act, film: Film, end: float) -> void:
	var share: float = (act.age - film.second + RUNS) / RUNS
	if share <= 0.0 or share >= 1.5:
		return
	var way: float = act.facing
	var gone: float = act.reach * share
	var front: float = film.start + minf(gone, absf(end - film.start)) * way
	var row: int = roundi(drawer.floor_row()) - 1
	var from: int = roundi(minf(film.start, front))
	drawer.px_rect(Rect2i(from, row, absi(roundi(front) - roundi(film.start)), 1), tone().hot)
	var tall: float = minf(share * 4.0, 1.0) * minf((1.5 - share) * 4.0, 1.0)
	ShellbackSlime.breaker(drawer, tone(), front, roundi(way), tall, roundi(gone))


## Drops fly up from the front of the second film.
func _drip(act: ClassDrawer.Act, film: Film, delta: float) -> void:
	var share: float = (act.age - film.second + RUNS) / RUNS
	if share <= 0.0 or share >= 1.0 or drawer.rng().randf() > FRONT_DROPS * delta:
		return
	var front := Vector2(film.start + act.reach * share * act.facing, drawer.floor_row() - 8.0)
	var way := Vector2(60.0 * act.facing, -drawer.rng().randf_range(30.0, 70.0))
	drawer.spark(front, way, spark_colours()[drawer.rng().randi() % 4], DROP_LIFE, DROP_FALLS)


## What the last landing did to those it reached.
func _draw_landing(act: ClassDrawer.Act, film: Film) -> void:
	var since: float = act.age - film.struck
	if film.those == null or since >= SPLASH:
		return
	if film.struck_by == ID:
		draw_strokes(film.those, film.start, since)
	if film.struck_by == ID and since < SHOVES:
		var share: float = DrawerMath.ease_out(since / SHOVES)
		var far: float = film.start + (act.reach + film.pushed) * act.facing
		var near: float = struck_at(film.those, 0).x
		var front: float = _on_the_floor(lerpf(near, far, share))
		var tall: float = SHOVED * minf((1.0 - since / SHOVES) * 2.0, 1.0)
		ShellbackSlime.crest(drawer, tone(), front, roundi(act.facing), tall)
	for i: int in film.those.ids.size():
		if film.struck_by == BUBBLES:
			_draw_pops(struck_at(film.those, i), since)
		elif film.struck_by == SECOND_COAT:
			_draw_splash(struck_at(film.those, i), since / SPLASH)


## The bubbles that have just burst about [param at].
func _draw_pops(at: Vector2, since: float) -> void:
	if since >= POPS:
		return
	var share: float = since / POPS
	for i: int in ENDS.size():
		var inner: float = SIZES[i] * 0.7 + POP_WIDE * share
		for ray: int in 4:
			var way: Vector2 = Vector2.from_angle(TAU * (ray + 0.5) / 4.0)
			var from: Vector2 = at + ENDS[i] + way * inner
			drawer.line(from, from + way * 2.0, Color.WHITE if share < 0.5 else tone().hot)


## Slime bursts about one struck at [param at], [param share] of the way through its time, in arms
## that fly apart and sink, a drop at the end of each, and leaps from the floor under it.
func _draw_splash(at: Vector2, share: float) -> void:
	var out: float = DrawerMath.ease_out(share)
	var sunk := Vector2(0.0, ARMS_SINK * share * share)
	var drop: Color = Color.WHITE if share < 0.4 else tone().hot
	for i: int in ARMS:
		var way: Vector2 = Vector2.UP.rotated(
			deg_to_rad(lerpf(-ARMS_TO, ARMS_TO, i / (ARMS - 1.0)))
		)
		var from: Vector2 = at + way * lerpf(ARMS_FROM.x, ARMS_FROM.y, out) + sunk * 0.3
		var to: Vector2 = at + way * lerpf(ARMS_OUT.x, ARMS_OUT.y, out) + sunk
		if share < 0.7:
			drawer.line(from, to, tone().colour if share > 0.3 else tone().hot)
		drawer.px_rect(Rect2i(Vector2i(to.round()), Vector2i(2, 2)), drop)
	var row: float = drawer.floor_row() - 1.0
	var high: float = LEAPS * sin(PI * share)
	for side: int in [-1, 1] if high >= 2.0 else []:
		var foot := Vector2(at.x + side * 5.0, row)
		var top := Vector2(foot.x + side * 4.0, row - high)
		drawer.line(foot, Vector2(foot.x + side, row - high * 0.7), tone().colour)
		drawer.line(Vector2(foot.x + side, row - high * 0.7), top, tone().hot)


## Bubbles rise out of the film about each enemy that [param effect], which has them burst
## [param left] seconds from now, would reach where it stands.
func _draw_rising(act: ClassDrawer.Act, effect: AbilityEffect, left: float) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var user: Combatant = battle.combatant(act.source) if battle != null else null
	if user == null:
		return
	var aimed: Combatant = battle.combatant(act.target)
	for monster: Combatant in battle.monsters:
		if not drawer.standing(monster.id):
			continue
		if not BattleAbilities.lands_on(battle, user, effect, aimed, monster, user.x):
			continue
		var middle: Vector2 = drawer.middle_of(monster.id)
		for i: int in ENDS.size():
			var share: float = 1.0 - (left + (1 - i) * LATER) / RISES
			if share <= 0.0:
				continue
			var end: Vector2 = middle + ENDS[i]
			var at := Vector2(end.x + 2.0 * sin(7.0 * share + i), drawer.floor_row() - 2.0)
			at.y = lerpf(at.y, end.y, share)
			ShellbackSlime.bubble(drawer, tone(), at, ceilf(SIZES[i] * share))


## Throws [param count] drops up from [param at].
func _throw_up(at: Vector2, count: int) -> void:
	for i: int in count:
		var side: float = lerpf(-1.0, 1.0, (i + 0.5) / count)
		var way := Vector2(side * 55.0, -60.0 - 25.0 * (i % 2))
		drawer.spark(at, way, spark_colours()[i % 4], DROP_LIFE, DROP_FALLS, DROP_BOUNCES)


# --- Those on it -------------------------------------------------------------------


## Draws each of them as it stands on it: tipped over as it loses its footing or is shoved, its feet
## in strings, or sliding under it.
func _move_those(act: ClassDrawer.Act, film: Film) -> void:
	for id: int in film.each:
		var sprite: CharacterSprite = drawer.world().character(id)
		if sprite == null or sprite.is_dead():
			continue
		var one: Footing = film.each[id]
		var light: float = lightness(sprite)
		var hop: float = light * there_and_back((act.age - one.hops) / HOP)
		if hop > 0.0:
			one.by = sprite.position.x
			sprite.loans.move_figure(Vector2(0.0, -HOPS * hop), TIPS * hop)
			continue
		if act.age < one.stuck:
			_pull(sprite, one, act.age)
			continue
		var lost: float = there_and_back((act.age - one.lost) / LOSES)
		if lost > 0.0:
			var out := Vector2(SHOOTS * lost * sprite.seat.facing, 0.0)
			sprite.loans.move_figure(out, TIPS * light * lost)
			continue
		var slid: float = _slid_of(id, one, act.age)
		if slid != 0.0:
			var tall: float = maxf(SpriteBounds.body_rect(sprite).size.y, SLID * 2.0)
			var turned: float = asin(slid / tall) * sprite.seat.facing
			sprite.loans.move_figure(Vector2(slid, 0.0), turned)


## [param sprite] tries to lift its feet out of the slime, pulled down to it if it floats.
func _pull(sprite: CharacterSprite, one: Footing, age: float) -> void:
	if absf(sprite.position.x - one.by) > TEARS:
		one.by = sprite.position.x
	var down: float = maxf(_over_floor(sprite) - NEAR, 0.0)
	var lifted: float = _lifted(age)
	sprite.loans.move_figure(Vector2(one.by - sprite.position.x, down - LIFTS * lifted))
	sprite.loans.squeeze(Vector2.ONE.lerp(STRETCHED, lifted))


## How far over the floor the lowest of [param sprite]'s figure is where it stands.
func _over_floor(sprite: CharacterSprite) -> float:
	return maxf(drawer.floor_row() - SpriteBounds.body_rect(sprite).end.y, 0.0)


## How far one that sticks has its feet up at [param age], from 0 to 1.
static func _lifted(age: float) -> float:
	return sin(PI * fposmod(age, TRIES) / TRIES)


## How far the feet of fighter [param id] have slid at [param age], in pixels: one way and back.
static func _slid_of(id: int, one: Footing, age: float) -> float:
	if age >= one.slides:
		return 0.0
	var begun: float = clampf((age - one.lost - LOSES) / BEGINS, 0.0, 1.0)
	return SLID * begun * sin(TAU * age / SLIDES + id * 1.7)


## The slime about the feet of fighter [param id].
func _draw_footing(id: int, one: Footing, age: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var over: float = _over_floor(sprite)
	if age < one.stuck:
		if age >= one.hops + HOP:
			var up: float = minf(over, NEAR) + LIFTS * _lifted(age)
			ShellbackSlime.ropes(drawer, tone(), Vector2(one.by, drawer.floor_row() - up), one.by)
		return
	var slid: float = _slid_of(id, one, age)
	if slid == 0.0 or over > NEAR:
		return
	var before: float = _slid_of(id, one, age - 0.05)
	var long: int = roundi(STREAK * absf(slid - before) / (TAU * SLID * 0.05 / SLIDES))
	var row: int = roundi(drawer.floor_row()) - 2
	var half: float = minf(SpriteBounds.body_rect(sprite).size.x * 0.5, SMALL) - 2.0
	for side: float in [-1.0, 1.0]:
		var foot: int = roundi(sprite.position.x + slid + side * half)
		var from: int = foot - long if slid > before else foot
		drawer.px_rect(Rect2i(from, row, long, 1), tone().hot)
		drawer.px_rect(Rect2i(foot, row - 1, 1, 2), Color.WHITE)


# --- The Shellback ------------------------------------------------------------------


## It sits down into the slime it pours, and drops of it fly out ahead.
func _pour(act: ClassDrawer.Act, delta: float) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null:
		return
	var share: float = DrawerMath.ease_out(_wound(act) * 2.0)
	sprite.loans.squeeze(Vector2.ONE.lerp(SITS, share))
	sprite.loans.move_figure(Vector2(0.0, -minf(sprite.moves.shift.y, 0.0)), LEANS_BACK * share)
	var random: RandomNumberGenerator = drawer.rng()
	if random.randf() < POURS * delta:
		drawer.spark(
			Vector2(
				act.from.x + random.randf_range(4.0, 12.0) * act.facing, drawer.floor_row() - 3.0
			),
			Vector2(random.randf_range(40.0, 150.0) * act.facing, -random.randf_range(8.0, 34.0)),
			spark_colours()[random.randi() % 4],
			DROP_LIFE,
			DROP_FALLS,
			DROP_BOUNCES
		)


## Slides it back, in and home, its shell held out ahead of it; and lets go of it when it is home or
## no longer this act's.
func _slide(act: ClassDrawer.Act, sliding: ShellbackSliding, delta: float) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	var shell: ShellbackShell = sliding.shell
	if sprite == null or act.age >= sliding.at_home():
		act.life = 0.0
		if sprite == null and sliding.is_under_way(act.age):
			throw_drops(shell.middle, 6, 40.0, 30.0)
		return
	sliding.home = ShellbackFigure.feet_of(sprite).x
	shell.kept = drawer.kept_by(act.source)
	if act.age < sliding.shove:
		sliding.aim(_place_to_shove(act, sliding), delta)
	if not sliding.is_under_way(act.age):
		shell.middle = ShellbackFigure.on_arm(sprite)
		return
	sprite.hold_pose(ShellbackFigure.BARE)
	if sprite.companion != null:
		sprite.companion.take()
	var by := Vector2(sliding.place(act.age) - sliding.home, 0.0)
	sprite.loans.squeeze(Vector2.ONE.lerp(STRETCHES, sliding.thrust(act.age)))
	sprite.loans.move_figure(by, sliding.lean(act.age))
	_hold_out(act, sliding, sprite)
	_spray(act, sliding, delta)


## Its shell is in the hand of [param sprite] where that stands now, which is further on by the time
## it is drawn if the fight walks it.
func _hold_out(act: ClassDrawer.Act, sliding: ShellbackSliding, sprite: CharacterSprite) -> void:
	var shell: ShellbackShell = sliding.shell
	var grown: float = sliding.grown(act.age)
	shell.radius = lerpf(ShellbackShell.ON_ARM, HELD_OUT, grown)
	var ahead: float = (HELD.x + AHEAD * sliding.thrust(act.age)) * act.facing
	var x: float = ShellbackFigure.feet_of(sprite).x + sliding.place(act.age) - sliding.home
	var up: float = lerpf(HELD.y, 1.0 + shell.radius, grown)
	shell.middle = Vector2(x + ahead, drawer.floor_row() - up)


## Where its feet are as its shell touches the nearest enemy, but no further off than the slime.
func _place_to_shove(act: ClassDrawer.Act, sliding: ShellbackSliding) -> float:
	var nearest: float = act.from.x * act.facing + act.reach
	var battle: Battle = drawer.world().simulation.expedition.battle
	for monster: Combatant in battle.monsters if battle != null else []:
		if drawer.standing(monster.id):
			var sprite: CharacterSprite = drawer.world().character(monster.id)
			var box: Rect2i = SpriteBounds.box_of(sprite)
			var side: int = -box.position.x if sprite.seat.facing == act.facing else box.end.x
			nearest = minf(nearest, sprite.position.x * act.facing - side)
	var out: float = HELD.x + AHEAD + HELD_OUT
	return maxf(nearest - out, sliding.home * act.facing - LEAST) * act.facing


## Slime flies up behind it as it comes in, and to both sides as it shoves.
func _spray(act: ClassDrawer.Act, sliding: ShellbackSliding, delta: float) -> void:
	var random: RandomNumberGenerator = drawer.rng()
	if (
		act.age < sliding.shove
		and sliding.thrust(act.age) > 0.0
		and random.randf() < SPRAYS * delta
	):
		var tail := Vector2(sliding.place(act.age) - 6.0 * act.facing, drawer.floor_row() - 3.0)
		var back := Vector2(
			-random.randf_range(20.0, 80.0) * act.facing, -random.randf_range(20.0, 50.0)
		)
		drawer.spark(tail, back, tone().colour, DROP_LIFE, DROP_FALLS, DROP_BOUNCES)
	if act.age >= sliding.shove and act.age - delta < sliding.shove:
		throw_drops(sliding.shell.middle, 8, 60.0, 30.0)


func _draw_slide(act: ClassDrawer.Act, sliding: ShellbackSliding) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null or not sliding.is_under_way(act.age):
		return
	_hold_out(act, sliding, sprite)
	var since: float = act.age - sliding.shove
	var shoves: bool = since >= 0.0 and since < FLASH * 0.5
	sliding.shell.paint(drawer, tone(), Color.WHITE if shoves else tone().dim)
	draw_impact(sliding.shell.middle, sliding.shell.radius, act.facing, since / FLASH)
