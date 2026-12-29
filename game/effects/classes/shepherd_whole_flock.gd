class_name ShepherdWholeFlock
extends ShepherdLook
## The Whole Flock ("flock", one act from the wind-up until the last of it is gone). A dozen sheep
## run in from behind the party, every other one behind the figures, between the allies' feet and
## over every enemy, and out at the far side ([ShepherdHerd]). The allies hop as they are healed,
## the enemies are thrown up at each blow ([ShepherdTrampled]), and dust and flecks of wool hang
## after them.
##
## The Dog: it runs along, once round the enemies, and lies down behind them for as long as they
## are slow ([ShepherdDog]). The Ram: it is before the others, head down, and all the enemies jump
## as it butts the first. Wool Everywhere: tufts settle on each ally and stay for as long as the
## shield does. Stragglers: three more, one going the wrong way first. Where's the Lamb?: it runs
## after them, between the feet of the strongest, and down that one goes.


## All there is of one use. Times are the act's ages.
class Flock:
	extends Kept
	var is_used: bool = false
	var herd := ShepherdHerd.new()
	var dog: ShepherdDog
	## The enemies it runs over, by id, and those of them that the dog has made slow.
	var trampled: Dictionary[int, ShepherdTrampled] = {}
	var slowed: Dictionary[int, bool] = {}
	## When each ally hopped last, and from when to when each has wool on.
	var hops: Dictionary[int, float] = {}
	var wool: Dictionary[int, Vector2] = {}
	## When the ram's butt runs through the enemies.
	var butted: float = INF
	## The lamb's errand, when it trips somebody up, and what finds whom.
	var errand: ShepherdErrand
	var trips: float = INF
	var tripped: AbilityEffect
	## Where it ran into those feet, and when.
	var bumped := Vector2(0.0, INF)
	## What there is still to shed of dust and of flecks.
	var owed: Vector2 = Vector2.ZERO
	## How far back there is floor for them to come from, as the herd counts it.
	var floor_from: float = -INF


const ID: StringName = &"whole_flock"
const THE_DOG: StringName = &"the_dog"
const THE_RAM: StringName = &"the_ram"
const WOOL_EVERYWHERE: StringName = &"wool_everywhere"
const STRAGGLERS: StringName = &"stragglers"
const WHERES_THE_LAMB: StringName = &"wheres_the_lamb"
## Seconds past its time that a wind-up waits for its use.
const LATE: float = 0.15
## How far behind the last of the party the first of them comes from, and behind their hero when
## the game skipped the use.
const BEHIND: float = 30.0
const BESIDE: float = 10.0
## How far behind the place of the last of the party its figure may still be as a fight begins, and
## the flock behind that.
const RUNS_IN: float = 96.0
## How high an ally hops as they run past its feet, and for how long; the tufts that fly up from
## there, how fast and from how high over the floor.
const HOPS: float = 4.0
const HOP: float = 0.24
const FLUFF: int = 2
const FLUFF_FAST: float = 42.0
const FLUFF_AT: float = 6.0
## How much dust and how many flecks of wool they shed in a second; how fast that flies up and
## back, how it falls and how long it lasts.
const SHEDS: Vector2 = Vector2(34, 16)
const DUST_UP: Vector2 = Vector2(8, 34)
const DUST_LAST: Vector2 = Vector2(0.3, 0.6)
const DUST_FALLS: float = 70.0
const FLECKS_UP: Vector2 = Vector2(6, 24)
const FLECKS_LAST: Vector2 = Vector2(0.7, 1.1)
const FLECKS_FALL: float = 20.0
const BACK: float = 16.0
## The ram's butt along the floor: for how long.
const WAVE: float = 0.25
## The lamb: how long before it trips one up it sets off, how far past that one it goes and how
## long it takes for that, and for how long it looks back.
const SETS_OFF: float = 1.05
const RUNS_PAST: float = 18.0
const PASSES: float = 0.14
const LOOKS_BACK: float = 0.35
## The tufts it loses between those feet, how fast and how high over the floor; and the thud of
## whoever goes down: how far along the floor and for how long.
const BUMPS: int = 7
const BUMPS_FAST: float = 60.0
const BUMPS_AT: float = 6.0
const THUD: float = 20.0
const THUDS: float = 0.22
## The wool on an ally: where each tuft of it lies, from the middle of its eyes and from its feet,
## the seconds it takes to come down, one after another, from how high, and what flies off as it
## goes.
const ON_HEAD: Vector2 = Vector2(-1, -6)
const ON_SHOULDERS: Array[Vector2] = [Vector2(-6, -17), Vector2(6, -17)]
const SETTLES: float = 0.35
const APART: float = 0.08
const FROM: float = 22.0
const TUFTS: int = 2
const TUFTS_FAST: float = 30.0

## What those behind the figures are drawn in.
var _behind := PackedColorArray()


func dress() -> void:
	super()
	_behind = [drawer.dark, lines.dim, lines.dim, lines.colour, lines.hot]


func started(event: SimEvent, ability: AbilityDef) -> void:
	_begin(drawer.begin(&"flock", event, ability.windup + LATE), ability, ability.windup, true)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = _of_last_use(event.source_id, false)
	if act == null:
		act = drawer.begin(&"flock", event, INF)
		act.age = ability.windup
		_begin(act, ability, ability.windup, true)
	act.life = INF
	var flock := drawer.shape_of(act) as Flock
	flock.is_used = true
	_set_times(flock, ability, act.age)
	if flock.tripped != null:
		flock.errand = ShepherdErrand.lent(self, act)
	if flock.errand != null:
		flock.errand.earliest = flock.trips - SETS_OFF
		flock.errand.stop(flock.trips, flock.trips)
		var past: ShepherdErrand.Stop = flock.errand.stop(
			flock.trips + PASSES, flock.trips + PASSES + LOOKS_BACK
		)
		past.looks = -flock.herd.way


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = _of_last_use(event.source_id, true)
	if act == null:
		act = _pick_up(event)
	var flock := drawer.shape_of(act) as Flock
	match augment:
		ID, STRAGGLERS:
			if effect.does == AbilityEffect.Does.HEAL:
				for i: int in drawer.reached_count():
					flock.hops[drawer.reached(i)] = act.age
			else:
				_trample(act, flock)
		THE_RAM:
			flock.butted = act.age
			_trample(act, flock)
		THE_DOG:
			for i: int in drawer.reached_count():
				flock.slowed[drawer.reached(i)] = true
		WOOL_EVERYWHERE:
			for i: int in drawer.reached_count():
				flock.wool[drawer.reached(i)] = Vector2(act.age, act.age + effect.seconds)
		WHERES_THE_LAMB:
			if effect.does == AbilityEffect.Does.DAMAGE:
				flock.bumped = Vector2(drawer.reached_at(0).x, act.age)
				_trample(act, flock)
			else:
				var down: ShepherdTrampled = _trampled(flock, drawer.reached(0))
				down.down = Vector2(act.age, act.age + effect.seconds)


func status_ended(event: SimEvent) -> void:
	for act: ClassDrawer.Act in drawer._acts:
		var flock: Flock = drawer.shape_of(act) as Flock
		if flock == null or act.source != event.source_id:
			continue
		match event.status:
			AbilityEffect.Status.SHIELDED:
				if flock.wool.has(event.target_id):
					var on: Vector2 = flock.wool[event.target_id]
					flock.wool[event.target_id].y = minf(on.y, act.age)
			AbilityEffect.Status.SLOWED:
				flock.slowed.erase(event.target_id)
			AbilityEffect.Status.STUNNED:
				if flock.trampled.has(event.target_id):
					flock.trampled[event.target_id].wakes(act.age)


func ending(act: ClassDrawer.Act) -> void:
	super(act)
	var flock := drawer.shape_of(act) as Flock
	flock.herd.ended = flock.ended
	flock.slowed.clear()
	flock.trampled.clear()
	for id: int in flock.wool:
		flock.wool[id].y = minf(flock.wool[id].y, act.age)


# --- A use, from its beginning -------------------------------------------------------


## The act of the newest use of the Shepherd with [param id], or, unless [param is_used], of a
## wind-up whose use has not come; null for none.
func _of_last_use(id: int, is_used: bool) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.find(&"flock", id)
	if act == null or (drawer.shape_of(act) as Flock).is_used != is_used:
		return null
	return act


## [param act] shows a use of [param ability] that comes at the age [param use]: from where they
## run in, which is behind the party unless [param is_whole] says no, and how.
func _begin(act: ClassDrawer.Act, ability: AbilityDef, use: float, is_whole: bool) -> Flock:
	var flock := Flock.new()
	var herd: ShepherdHerd = flock.herd
	herd.way = 1.0 if act.facing >= 0.0 else -1.0
	herd.row = drawer.floor_row()
	var stands: float = act.from.x * herd.way
	herd.party = Vector2(stands, stands)
	herd.near = stands
	herd.far = stands
	drawer.keep(act, flock)
	if drawer.figures.holder(act.source) == null:
		drawer.figures.take(act)
	flock.floor_from = _floor_behind(act, herd.way)
	_set_times(flock, ability, use)
	_follow(act, flock, INF)
	if not is_whole:
		herd.set_out(drawer.ground.on_it(act.from.x - BESIDE * herd.way) * herd.way)
	if DrawerEffects.added_by(ability, THE_DOG) != null:
		flock.dog = ShepherdDog.new(herd, herd.comes)
	return flock


## Works out when everything is to happen, for a use at [param use] of the act's age.
func _set_times(flock: Flock, ability: AbilityDef, use: float) -> void:
	var blow: AbilityEffect = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	flock.herd.comes = use + blow.delay
	var ram: AbilityEffect = DrawerEffects.added_by(ability, THE_RAM)
	if ram != null:
		flock.herd.butts = use + ram.delay
	var late: AbilityEffect = DrawerEffects.added_by(ability, STRAGGLERS)
	if late != null:
		flock.herd.late = Vector2.ONE * (use + late.delay) + Vector2(0.0, late.every)
	flock.tripped = DrawerEffects.added_by(ability, WHERES_THE_LAMB)
	if flock.tripped != null:
		flock.trips = use + flock.tripped.delay


## A use that the game skipped, as old as it is by [param event], one of its landings: they come
## from beside their hero, and the lamb stays with it.
func _pick_up(event: SimEvent) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"flock", event, INF)
	var ability: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	act.facing = facing_of(event.source_id)
	act.from = feet_of(event.source_id, act.from)
	_begin(act, ability, ability.windup, false).is_used = true
	act.age = ability.windup + since_use(event)
	return act


func _trampled(flock: Flock, id: int) -> ShepherdTrampled:
	if not flock.trampled.has(id):
		flock.trampled[id] = ShepherdTrampled.new(self, id)
	return flock.trampled[id]


# --- What lands ----------------------------------------------------------------------


## Whoever the landing being handed on reached is thrown up, and wool flies.
func _trample(act: ClassDrawer.Act, flock: Flock) -> void:
	_have_wool_fly()
	for i: int in drawer.reached_count():
		_trampled(flock, drawer.reached(i)).throw_up(act.age)


# --- Each frame ----------------------------------------------------------------------


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var flock := drawer.shape_of(act) as Flock
	_follow(act, flock, delta)
	if flock.herd.ended == INF:
		_shed(act, flock, delta)
	for id: int in flock.trampled:
		flock.trampled[id].hold(act)
	for id: int in flock.hops:
		var up: float = there_and_back((act.age - flock.hops[id]) / HOP)
		if up > 0.0:
			tip_back(act, id, 0.0, Vector2.ONE, Vector2(0.0, -roundf(HOPS * up)))
	if flock.errand != null and act.age >= flock.errand.earliest:
		_send_the_lamb(act, flock, delta)
	if flock.dog != null:
		_see_to_the_dog(act, flock)
	if flock.is_used and _is_over(act, flock):
		act.life = act.age


## Follows the two ends of the party for [param delta] seconds, and those of the enemies as they
## will stand by the time the first of the flock is there. The flock waits behind the last of the
## party until it sets off: as a fight begins the figures still run in.
func _follow(act: ClassDrawer.Act, flock: Flock, delta: float) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var herd: ShepherdHerd = flock.herd
	if battle == null or herd.ended < INF:
		return
	var last: float = INF
	var party := Vector2(INF, -INF)
	for hero: Combatant in battle.heroes:
		if hero.is_alive():
			var stands: float = feet_of(hero.id, act.from).x * herd.way
			party = _reaching(party, stands, 0.0)
			last = minf(last, minf(stands, hero.x * World.TILE * herd.way))
	var foes := Vector2(INF, -INF)
	var soon: float = maxf(herd.comes - act.age, 0.0)
	for monster: Combatant in battle.monsters:
		if monster.is_alive():
			var goes: float = drawer.ground.walk_of(monster, battle, soon)
			var stands: float = (feet_of(monster.id, act.at).x + goes) * herd.way
			foes = _reaching(foes, stands, _trampled(flock, monster.id).wide)
	if party.x < INF:
		herd.between(party, delta)
	if foes.x < INF:
		herd.over(foes.x, foes.y, act.age, delta)
	if last < INF and herd.waits(act.age):
		herd.set_out(maxf(last - BEHIND, flock.floor_from))


## How far back there is floor behind the place that the fight has the last of the party at, for
## what comes the way [param way], counted along that.
func _floor_behind(act: ClassDrawer.Act, way: float) -> float:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var last: float = act.from.x * way
	for hero: Combatant in battle.heroes if battle != null else ([] as Array[Combatant]):
		if hero.is_alive():
			last = minf(last, hero.x * World.TILE * way)
	return drawer.ground.behind(last * way, way, RUNS_IN) * way


## The two ends of [param ends] and of one that reaches [param wide] to either side of [param at].
static func _reaching(ends: Vector2, at: float, wide: float) -> Vector2:
	return Vector2(minf(ends.x, at - wide), maxf(ends.y, at + wide))


## Dust and flecks of wool behind those that run before the figures.
func _shed(act: ClassDrawer.Act, flock: Flock, delta: float) -> void:
	var herd: ShepherdHerd = flock.herd
	var rng: RandomNumberGenerator = drawer.rng()
	flock.owed += SHEDS * delta
	for kind: int in 2:
		while flock.owed[kind] >= 1.0:
			flock.owed[kind] -= 1.0
			var index: int = rng.randi_range(0, ShepherdHerd.ALL - 1)
			if not herd.is_here(index, act.age):
				continue
			var at: Vector2 = herd.feet(index, act.age) - Vector2(herd.way * 6.0, 0.0)
			var back: float = -herd.way * rng.randf_range(0.0, BACK)
			if kind == 0:
				var up: float = -rng.randf_range(DUST_UP.x, DUST_UP.y)
				var life: float = rng.randf_range(DUST_LAST.x, DUST_LAST.y)
				at.y = herd.row - 1.0
				drawer.spark(at, Vector2(back, up), lines.dim, life, DUST_FALLS)
			else:
				var up: float = -rng.randf_range(FLECKS_UP.x, FLECKS_UP.y)
				var life: float = rng.randf_range(FLECKS_LAST.x, FLECKS_LAST.y)
				at.y -= 8.0
				drawer.spark(at, Vector2(back, up), lines.hot, life, FLECKS_FALL)


## The lamb runs to whoever is the strongest by now, between its feet and past it.
func _send_the_lamb(act: ClassDrawer.Act, flock: Flock, delta: float) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	var user: Combatant = battle.combatant(act.source) if battle != null else null
	if user != null and act.age < flock.trips:
		var found: Combatant = BattleAbilities.one_found(battle, user, flock.tripped, user)
		if found != null:
			var stands: float = feet_of(found.id).x
			flock.errand.stops[0].x = stands
			var past: float = stands + RUNS_PAST * flock.herd.way
			flock.errand.stops[1].x = drawer.ground.on_it(past)
	if not flock.errand.go_on(drawer, act, delta):
		flock.errand = null


## It is off once nobody it has made slow is slow any more.
func _see_to_the_dog(act: ClassDrawer.Act, flock: Flock) -> void:
	flock.dog.tick(act.age)
	if flock.dog.goes < INF or (act.age < flock.dog.comes + LATE and flock.herd.ended == INF):
		return
	for id: int in flock.slowed:
		if drawer.standing(id):
			return
	flock.dog.goes = act.age


## Whether nothing of it is to be seen any more, nor to come.
func _is_over(act: ClassDrawer.Act, flock: Flock) -> bool:
	if act.age < flock.herd.last() or flock.errand != null:
		return false
	if flock.dog != null and not flock.dog.is_gone(act.age):
		return false
	for id: int in flock.wool:
		if act.age < flock.wool[id].y + ShepherdTufts.LAST:
			return false
	for id: int in flock.trampled:
		if not flock.trampled[id].is_up(act.age) and drawer.standing(id):
			return false
	return true


# --- Drawing -------------------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var flock := drawer.shape_of(act) as Flock
	if flock.dog != null and flock.dog.is_behind(act.age):
		flock.dog.draw(canvas, act.age, _behind)
	flock.herd.draw(canvas, act.age, true, _behind, act.salt)


func draw(act: ClassDrawer.Act) -> void:
	var flock := drawer.shape_of(act) as Flock
	for id: int in flock.wool:
		_draw_wool(act, flock.wool[id], id)
	if act.age >= flock.butted and act.age < flock.butted + WAVE:
		var herd: ShepherdHerd = flock.herd
		var middle: float = (herd.near + herd.far) * 0.5 * herd.way
		var half: float = (herd.far - herd.near) * 0.5 + ShepherdHerd.PAST
		DrawerEffects.floor_wave(drawer, middle, act.age - flock.butted, WAVE, half, lines)
	for id: int in flock.hops:
		if drawer.standing(id):
			var at: Vector2 = feet_of(id) - Vector2(0.0, FLUFF_AT)
			_draw_tufts(act, at, flock.hops[id], FLUFF, FLUFF_FAST, id)
	flock.herd.draw(drawer, act.age, false, paints, act.salt)
	if flock.dog != null and not flock.dog.is_behind(act.age):
		flock.dog.draw(drawer, act.age, paints)
	if flock.bumped.y < INF:
		_draw_the_trip(act, flock)


## Tufts fly up between the feet the lamb has run into, and whoever had them hits the floor.
func _draw_the_trip(act: ClassDrawer.Act, flock: Flock) -> void:
	var since: float = act.age - flock.bumped.y
	var at := Vector2(flock.bumped.x, drawer.floor_row() - BUMPS_AT)
	_draw_tufts(act, at, flock.bumped.y, BUMPS, BUMPS_FAST, 3)
	since -= ShepherdTrampled.FALLS
	if since < 0.0 or since >= THUDS:
		return
	for id: int in flock.trampled:
		if flock.trampled[id].falls():
			DrawerEffects.floor_wave(drawer, at.x, since, THUDS, THUD, lines)


## The wool left behind comes down on ally [param id] and lies on its head and its shoulders for as
## long as [param on] says, and flies off then.
func _draw_wool(act: ClassDrawer.Act, on: Vector2, id: int) -> void:
	if not is_seen(id) or not drawer.standing(id):
		return
	var eyes: Rect2 = eyes_of(id)
	var place: Vector2 = (eyes.get_center() if eyes.has_area() else FACE) + ON_HEAD
	var shoulders: Vector2 = feet_of(id) + shift_of(id)
	for i: int in ON_SHOULDERS.size() + 1:
		var at: Vector2 = on_head(id, place, shoulders)
		if i > 0:
			at = shoulders + ON_SHOULDERS[i - 1]
		if act.age >= on.y:
			_draw_tufts(act, at, on.y, TUFTS, TUFTS_FAST, id * 3 + i)
			continue
		var comes: float = (act.age - on.x - i * APART) / SETTLES
		if comes < 0.0:
			continue
		var high: float = 1.0 - minf(comes, 1.0)
		at += Vector2(3.0 * sin(high * 5.0 + i), -FROM * high)
		var stamp: ShepherdStamp = ShepherdPictures.puff if i == 0 else ShepherdPictures.tuft
		stamp.draw(drawer, at, paints, -1.0 if i % 2 == 0 else 1.0)
