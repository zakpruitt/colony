class_name DruidSeedling
extends DruidLook
## Seedling. As it winds up the Druid flicks a seed from its log onto the ally's head ("seed"). From
## the use on a plant stands there ("plant", [class Bed]): it grows with every heal and flowers with
## the last, whose light falls on the one below it ([DruidPlant]).
##
## Two Seeds: another ally gets one as well. Dandelion: they open as clocks, and a parachute floats
## to each ally. Pollen: a cloud leaves the bud, is at the enemies as it opens, and each of them
## sneezes. Blooms Twice: the bare clock closes to a bud and bursts into a flower. Snapdragon: the
## bud has jaws ([DruidJaws]).
##
## One whose bearer falls stands on the floor there for what it has still to do.


## The seeds in the air: whose head each is for, -1 for no second one, and where they left the log.
class Seeds:
	extends RefCounted
	var first: int = -1
	var second: int = -1
	## What finds whom the second is for, and the place that is bound for: it turns in the air when
	## another comes to need it more.
	var finds: AbilityEffect
	var bound: Vector2 = Vector2.INF
	var from: Vector2 = Vector2.INF
	var lands: float = 0.0


## What one use has planted, and what comes of it at which age of its act.
class Bed:
	extends RefCounted
	## The one on the use's own target, then the one Two Seeds adds.
	var plants: Array[DruidPlant] = []
	var opens: float = 0.0
	## When the clock's seeds land, and on whom.
	var floats: float = INF
	var float_to := PackedInt32Array()
	## When the cloud is at the enemies, who they are, and who sneezed and when.
	var pollen: float = INF
	var cloud_to := PackedInt32Array()
	var sneezers := PackedInt32Array()
	var sneezed: float = INF
	var again: float = INF
	var jaws: DruidJaws
	## The effects of Dandelion and Pollen as its hero holds them.
	var dandelion: AbilityEffect
	var cloud: AbilityEffect
	## When the last landing is that needs no bearer; 0 for none.
	var last_alone: float = 0.0
	## When the fight ended: what was to land after that does not.
	var ended: float = INF


const ID: StringName = &"seedling"
const TWO_SEEDS: StringName = &"two_seeds"
const DANDELION: StringName = &"dandelion"
const POLLEN: StringName = &"pollen"
const BLOOMS_TWICE: StringName = &"blooms_twice"
const SNAPDRAGON: StringName = &"snapdragon"
## The part of the Druid that is its log, and the thick end of that on its sheet.
const LOG: NodePath = ^"Mirror/Rig/weapon"
const LOG_END: Vector2 = Vector2(28, 9)
## Seconds of the wind-up before the seed leaves the log; how high it is thrown, and how much higher
## for each pixel it goes; and the pixels that follow it.
const FLICKS: float = 0.06
const THROWN: float = 10.0
const THROWN_FAR: float = 0.12
const TRAIL: int = 5
## The ring as a seed lands and the one as a plant opens: their seconds and their sizes, at first
## and at most.
const LANDS: float = 0.25
const LANDS_WIDE := Vector2(2.0, 9.0)
const BURSTS: float = 0.35
const BURSTS_WIDE := Vector2(5.0, 17.0)
## The light that falls from it as it opens: its seconds, how many drops of it, and how wide.
const FALLS: float = 0.4
const DROPS: int = 6
const DROPS_WIDE: float = 7.0
## So long after a heal was due that has not come a plant grows, or opens, without it.
const LATE: float = 0.12
## The act is kept for so long after its last landing, and after a fight's end: until the last petal
## lies still. What was yet to land then goes out in so many seconds.
const AFTER: float = 1.7
const ENDS: float = 1.0
const GOES_OUT: float = 0.25
## The parachutes: seconds the clock keeps them, how high their way is bowed, at least and at most,
## and how long each stays where it lands.
const HELD: float = 0.1
const FLOATS_HIGH := Vector2(8.0, 16.0)
const SETTLES: float = 0.3
## The cloud: seconds on its way, those it hangs there, its motes at each enemy, how wide it swirls,
## at first and there, and how much later than the one before it each mote leaves.
const DRIFTS: float = 0.8
const HANGS: float = 0.6
const MOTES: int = 16
const SWIRLS := Vector2(3.0, 8.0)
const LAGS: float = 0.012
## A sneeze: seconds of breath drawn before it, those of the sneeze, how far a small one leans back
## and then forward (radians) and jerks (pixels), and the drops.
const BREATH: float = 0.35
const SNEEZE: float = 0.3
const LEANS := Vector2(0.22, 0.4)
const JERKS: float = 3.0
const SPRAY: int = 7
const SPRAYS: float = 60.0

const PARACHUTE: Array[String] = ["W.W.W", ".OWO.", "..o..", "..o..", "..O.."]

static var _parachute: DruidStamp


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	DruidPlant.make_ready()
	DruidJaws.make_ready()
	if _parachute == null:
		_parachute = DruidStamp.new(PackedStringArray(PARACHUTE), Vector2i(2, 4))


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = begin(&"seed", event, ability.windup + SLACK)
	var seeds := Seeds.new()
	seeds.lands = ability.windup
	seeds.first = event.target_id
	seeds.finds = DrawerEffects.added_by(ability, TWO_SEEDS)
	drawer.keep(act, seeds)
	_aim_the_second(act, seeds, 0.0)


## The second of [param seeds] is for the one that its effect would find now.
func _aim_the_second(act: ClassDrawer.Act, seeds: Seeds, delta: float) -> void:
	if seeds.finds == null:
		return
	var is_new: bool = seeds.second < 0
	seeds.second = one_found(act, seeds.finds)
	if seeds.second >= 0:
		var head: Vector2 = crown_of(seeds.second)
		var left: float = seeds.lands - act.age
		seeds.bound = head if is_new else turn_to(seeds.bound, head, left, delta)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = begin(&"plant", event, 0.0)
	_lay_out(act, ability, event.target_id)
	var seed_thrown: ClassDrawer.Act = drawer.find(&"seed", event.source_id)
	if seed_thrown != null:
		seed_thrown.life = 0.0


## What a use of [param ability] on ally [param bearer] has planted, shown by [param act].
func _lay_out(act: ClassDrawer.Act, ability: AbilityDef, bearer: int) -> Bed:
	var bed := Bed.new()
	bed.opens = DrawerEffects.own_later(ability, AbilityEffect.Does.HEAL).delay
	bed.dandelion = DrawerEffects.added_by(ability, DANDELION)
	if bed.dandelion != null:
		bed.floats = bed.dandelion.delay
		bed.last_alone = bed.floats
	bed.cloud = DrawerEffects.added_by(ability, POLLEN)
	if bed.cloud != null:
		bed.pollen = bed.cloud.delay
		bed.last_alone = maxf(bed.last_alone, bed.pollen)
	var bites: AbilityEffect = DrawerEffects.added_by(ability, SNAPDRAGON)
	if bites != null:
		bed.jaws = DruidJaws.new(bites)
		bed.last_alone = maxf(bed.last_alone, bed.jaws.bites[-1])
	act.life = maxf(bed.opens, bed.last_alone) + AFTER
	var twice: AbilityEffect = DrawerEffects.added_by(ability, BLOOMS_TWICE)
	if twice != null:
		bed.again = twice.delay
		act.life = maxf(act.life, bed.again + AFTER)
	drawer.keep(act, bed)
	_plant(act, bed, bearer, ability.effects[0])
	bed.plants[0].due_again = bed.again
	return bed


## A plant of [param bed] comes up on [param bearer], for a [param mending] of it.
func _plant(act: ClassDrawer.Act, bed: Bed, bearer: int, mending: AbilityEffect) -> void:
	var plant := DruidPlant.new()
	plant.bearer = bearer
	plant.of = maxi(roundi(mending.seconds), 1)
	plant.due = bed.opens
	plant.is_clock = bed.floats < INF
	plant.bare = bed.floats
	plant.salt = act.salt + 7 * bed.plants.size()
	plant.root = _root_of(plant)
	bed.plants.append(plant)


## The other ally the use mends has a plant of its own.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"plant", event.source_id)
	if act == null or event.status != AbilityEffect.Status.MENDING:
		return
	var bed := drawer.shape_of(act) as Bed
	if event.target_id == bed.plants[0].bearer or bed.plants.size() > 1:
		return
	var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	_plant(act, bed, event.target_id, held.effects[0])


## A heal of the Druid's mending on one that has a plant: it grows.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HEALED or event.status != AbilityEffect.Status.MENDING:
		return
	var act: ClassDrawer.Act = drawer.find(&"plant", event.source_id)
	if act == null:
		return
	for plant: DruidPlant in (drawer.shape_of(act) as Bed).plants:
		if plant.bearer == event.target_id and plant.opened == INF:
			plant.grow(act.age)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"plant", event.source_id)
	if act == null:
		act = _late(event, effect)
	var bed := drawer.shape_of(act) as Bed
	act.life = maxf(act.life, act.age + AFTER)
	match augment:
		ID, BLOOMS_TWICE:
			bed.plants[0].open(act.age)
		DANDELION:
			bed.float_to = those_reached()
			bed.floats = act.age
		POLLEN:
			bed.sneezers = those_reached()
			bed.sneezed = act.age
		SNAPDRAGON:
			bed.jaws.snap(act.age, body_of(drawer.reached(0)))


## One whose use the game skipped finds what was planted as it would stand by then, on whom the use
## was, or on the Druid when nothing tells that any more.
func _late(event: SimEvent, effect: AbilityEffect) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = begin(&"plant", event, 0.0)
	var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	var bearer: int = still_on(event.source_id, ID)
	if effect.lands == AbilityEffect.Lands.TARGET:
		bearer = drawer.reached(0)
	act.target = bearer if bearer >= 0 else event.source_id
	act.age = age_of_use(event, effect)
	var bed: Bed = _lay_out(act, held, act.target)
	bed.plants[0].steps = mini(floori(act.age), bed.plants[0].of)
	bed.plants[0].stepped = act.age - 1.0
	if act.age > bed.opens + LATE:
		bed.plants[0].open(bed.opens)
	return act


## Nothing more comes of it: its plants wither, and what is still on its way goes out. What has just
## landed is seen to its end.
func ending(act: ClassDrawer.Act) -> void:
	if act.look != &"plant":
		act.end_tick = 0
		return
	var bed := drawer.shape_of(act) as Bed
	bed.ended = act.age
	if bed.jaws != null:
		bed.jaws.stop(act.age)
	for plant: DruidPlant in bed.plants:
		plant.end(act.age)
	act.life = minf(act.life, act.age + ENDS)


func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look != &"plant":
		_aim_the_second(act, drawer.shape_of(act) as Seeds, delta)
		return
	var bed := drawer.shape_of(act) as Bed
	for plant: DruidPlant in bed.plants:
		_tend(plant, bed, act.age, delta)
	if act.age < bed.ended:
		_find_them(act, bed)
	_have_them_sneeze(act, bed)


## Finds whom what leaves the plants now is for.
func _find_them(act: ClassDrawer.Act, bed: Bed) -> void:
	if bed.dandelion != null and bed.float_to.is_empty() and act.age >= bed.opens:
		if act.age < bed.floats:
			bed.float_to = all_found(act, bed.dandelion)
	if bed.cloud != null and bed.cloud_to.is_empty() and act.age >= bed.pollen - DRIFTS:
		if act.age < bed.pollen:
			bed.cloud_to = all_found(act, bed.cloud)
	if bed.jaws != null and bed.jaws.still_aim(act.age):
		_aim(act, bed)


## [param plant] is carried along by its bearer, and opens in its time, its landing told or not. One
## whose bearer fell, and is healed no more, grows on without, and withers once it has nothing left
## to do.
func _tend(plant: DruidPlant, bed: Bed, age: float, delta: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(plant.bearer)
	if drawer.standing(plant.bearer):
		plant.carry(sprite.position.x - plant.stood, delta)
		plant.stood = sprite.position.x
	elif plant != bed.plants[0] or age > bed.last_alone:
		plant.wither(age)
	if plant.opened == INF and age < plant.withers:
		if plant.steps < mini(floori(age - LATE), plant.of):
			plant.grow(age)
		var told: bool = plant == bed.plants[0]  # by its own landing
		if age >= bed.opens + (LATE if told else 0.0):
			plant.open(age)
	plant.shed(age)


func _aim(act: ClassDrawer.Act, bed: Bed) -> void:
	var held: AbilityDef = drawer.world().class_drawers.held_by(act.source, ID)
	var nearest: int = one_found(act, DrawerEffects.added_by(held, SNAPDRAGON))
	bed.jaws.aimed = body_of(nearest) if nearest >= 0 else Vector2.INF


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"seed":
		_draw_seeds(act, drawer.shape_of(act) as Seeds)
		return
	var bed := drawer.shape_of(act) as Bed
	var left: bool = act.facing < 0.0
	for plant: DruidPlant in bed.plants:
		plant.root = _root_of(plant)
		var jawed: bool = bed.jaws != null and plant == bed.plants[0]
		var bites: bool = jawed and act.age >= DruidJaws.GROWN and plant.opened == INF
		paint_ring(plant.root, act.age / LANDS, LANDS_WIDE)
		_draw_burst(plant, act.age, act.age - plant.opened)
		_draw_burst(plant, act.age, act.age - plant.reopened)
		plant.paint(self, act.age, left, bites)
		if jawed and act.age < plant.withers + DruidPlant.WITHERS:
			bed.jaws.paint(self, plant.top(act.age), act.age, left)
		_draw_light(plant, act.age - plant.opened)
		_draw_light(plant, act.age - plant.reopened)
	_draw_parachutes(act, bed)
	_draw_cloud(act, bed)
	_draw_sneezes(act, bed)


## Where [param plant] is rooted: on its bearer's head, or on the floor where that has fallen.
func _root_of(plant: DruidPlant) -> Vector2:
	if drawer.standing(plant.bearer):
		return crown_of(plant.bearer)
	return Vector2(plant.root.x, drawer.floor_row() - 1.0)


# --- The seed ---------------------------------------------------------------------


## Each of [param seeds] sits on the end of the log, then flies in a bow to the head it is for, and
## is there with the use.
func _draw_seeds(act: ClassDrawer.Act, seeds: Seeds) -> void:
	if act.age < FLICKS or seeds.from == Vector2.INF:
		seeds.from = _log_of(act)
	var share: float = clampf((act.age - FLICKS) / (seeds.lands - FLICKS), 0.0, 1.0)
	_draw_seed(seeds.from, crown_of(seeds.first), share)
	if seeds.second >= 0:
		_draw_seed(seeds.from, seeds.bound, share)


func _draw_seed(from: Vector2, to: Vector2, share: float) -> void:
	var high: float = THROWN + THROWN_FAR * absf(to.x - from.x)
	for i: int in range(TRAIL, 0, -1):
		var was: float = share - 0.05 * i
		if was > 0.0:
			drawer.px(over(from, to, was, high), inks[1 if i > 3 else 2])
	var at := Vector2i(over(from, to, share, high).round())
	drawer.px_rect(Rect2i(at - Vector2i.ONE, Vector2i(2, 2)), inks[3])
	drawer.px_rect(Rect2i(at, Vector2i.ONE), inks[4])


## Where the thick end of the log of the Druid of [param act] is.
func _log_of(act: ClassDrawer.Act) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	return on_figure(sprite, LOG, LOG_END) if sprite != null else act.from


# --- On the head ------------------------------------------------------------------


## A ring opens about [param plant], which opened [param since] seconds before [param age].
func _draw_burst(plant: DruidPlant, age: float, since: float) -> void:
	if since >= 0.0 and since < BURSTS:
		paint_ring(plant.top(age) - Vector2(0.0, 3.0), since / BURSTS, BURSTS_WIDE)


## Light falls from the flower, open for [param since] seconds, down the one that has it, as that is
## healed.
func _draw_light(plant: DruidPlant, since: float) -> void:
	if since < 0.0 or since >= FALLS or not drawer.standing(plant.bearer):
		return
	for i: int in DROPS:
		var share: float = (since - 0.03 * (i * 5 % DROPS)) / (FALLS - 0.18)
		if share <= 0.0 or share >= 1.0:
			continue
		var aside: float = lerpf(-DROPS_WIDE, DROPS_WIDE, (i + 0.5) / DROPS)
		var at := Vector2(
			plant.root.x + aside, lerpf(plant.root.y - 8.0, drawer.floor_row() - 3.0, share)
		)
		drawer.px_rect(Rect2i(Vector2i(at.round()), Vector2i(1, 2)), inks[3])
		drawer.px(at + Vector2(0.0, 2.0), inks[4])


# --- What it sends out ------------------------------------------------------------


## How much is left at [param age] of what is to land at [param lands], from 1 down to 0: less than
## all of it only once the fight has ended before that.
static func _left_of(bed: Bed, age: float, lands: float) -> float:
	return 1.0 - clampf((age - bed.ended) / GOES_OUT, 0.0, 1.0) if bed.ended < lands else 1.0


## A parachute floats to each ally from the open clock, and sinks onto its head.
func _draw_parachutes(act: ClassDrawer.Act, bed: Bed) -> void:
	var opened: float = bed.plants[0].opened
	var leaves: float = opened + HELD
	var there: float = _left_of(bed, act.age, bed.floats)
	if there <= 0.0 or act.age < leaves or act.age >= bed.floats + SETTLES:
		return
	var from: Vector2 = bed.plants[0].top(act.age) - Vector2(0.0, 6.0)
	var share: float = clampf((act.age - leaves) / maxf(bed.floats - leaves, 0.001), 0.0, 1.0)
	for i: int in bed.float_to.size():
		if not drawer.standing(bed.float_to[i]):
			continue
		var to: Vector2 = crown_of(bed.float_to[i])
		var high: float = lerpf(FLOATS_HIGH.x, FLOATS_HIGH.y, chance(act.salt, i))
		var sways := Vector2(sin(act.age * 9.0 + i * 2.0) * 2.0 * (1.0 - share), 0.0)
		_parachute.paint(drawer, inks, over(from, to, share, high) + sways, false, there)
		paint_ring(to, (act.age - bed.floats) / SETTLES, LANDS_WIDE)


## A cloud leaves the bud, a swarm of motes for each enemy, and hangs about their heads.
func _draw_cloud(act: ClassDrawer.Act, bed: Bed) -> void:
	var since: float = act.age - bed.pollen + DRIFTS
	var there: float = _left_of(bed, act.age, minf(bed.pollen, bed.sneezed))
	if since < 0.0 or since >= DRIFTS + HANGS:
		return
	var from: Vector2 = bed.plants[0].top(act.age) - Vector2(0.0, 3.0)
	for i: int in bed.cloud_to.size():
		if not drawer.standing(bed.cloud_to[i]):
			continue
		var to: Vector2 = _face_of(bed.cloud_to[i])
		for mote: int in MOTES:
			var share: float = clampf((since - LAGS * mote) / (DRIFTS - LAGS * MOTES), 0.0, 1.0)
			var left: float = DRIFTS + HANGS * (0.4 + 0.6 * chance(act.salt, mote)) - since
			if share <= 0.0 or left <= 0.0 or float(mote) / MOTES >= there:
				continue
			var turn: float = act.age * 4.0 + mote * 2.4 + i
			var wide: float = lerpf(SWIRLS.x, SWIRLS.y, share) * (0.5 + 0.5 * chance(mote, i))
			var at: Vector2 = over(from, to, share * share * (3.0 - 2.0 * share), 6.0)
			at += Vector2(cos(turn) * wide, sin(turn) * wide * 0.6)
			var size := Vector2i(2, 2 if mote % 3 == 0 else 1) if mote % 2 == 0 else Vector2i.ONE
			drawer.px_rect(Rect2i(Vector2i(at.round()), size), inks[3 if mote % 4 == 1 else 2])


## They draw breath as the cloud comes, and sneeze: they jerk toward the party, a big one less.
func _have_them_sneeze(act: ClassDrawer.Act, bed: Bed) -> void:
	var breath: float = clampf((act.age - bed.pollen + BREATH) / BREATH, 0.0, 1.0)
	var since: float = act.age - bed.sneezed
	if breath <= 0.0 or since >= SNEEZE:
		return
	if bed.sneezed == INF and act.age >= minf(bed.pollen + LATE, bed.ended):
		return
	for id: int in bed.cloud_to if bed.sneezed == INF else bed.sneezers:
		if not drawer.standing(id):
			continue
		var much: float = lightness(id)
		var sprite: CharacterSprite = drawer.world().character(id)
		if since < 0.0:
			sprite.loans.move_figure(Vector2.ZERO, LEANS.x * breath * much)
			continue
		var jerks: float = sin(PI * minf(since / SNEEZE + 0.25, 1.0)) * much
		sprite.loans.move_figure(Vector2(sprite.seat.facing * JERKS * jerks, 0.0), -LEANS.y * jerks)


## Drops fly from the nose of each that has just sneezed.
func _draw_sneezes(act: ClassDrawer.Act, bed: Bed) -> void:
	var since: float = act.age - bed.sneezed
	if since < 0.0 or since >= SNEEZE:
		return
	for id: int in bed.sneezers:
		if not drawer.standing(id):
			continue
		var from: Vector2 = _face_of(id)
		var looks: int = drawer.world().character(id).seat.facing
		for i: int in SPRAY:
			var fast: float = SPRAYS * (0.5 + 0.5 * chance(id, i))
			var way: Vector2 = Vector2.from_angle(lerpf(-0.45, 0.6, float(i) / (SPRAY - 1)))
			var at: Vector2 = from + Vector2(looks * way.x, way.y) * (4.0 + fast * since)
			drawer.px(at + Vector2(0.0, 40.0 * since * since), inks[4 if i % 2 == 0 else 3])


## Where the face of enemy [param id] is, on the side it looks to.
func _face_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	var out: float = minf(SpriteBounds.half_width(sprite) * 0.5, 8.0)
	return body_of(id) + Vector2(sprite.seat.facing * out, -3.0)
