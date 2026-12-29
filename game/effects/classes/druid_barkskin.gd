class_name DruidBarkskin
extends DruidLook
## Barkskin. Plates of bark come at the ally from all round as the Druid winds up ("coming") and
## slam shut on the use, from its feet up ("bark", [class Coats]). Each blow that the bark takes
## knocks a chip off it ([DruidBark]), whoever the blow is from; once its shield is used up the last
## layer stays on. In the end it flies apart, and a green light runs up the ally.
##
## Sap: bright drops run down inside it. Splinters: it flies at the enemies as shards. Shelter: one
## plate stands in front of each other ally. Evergreen: thin plates with leaves on them close again.
## Heartwood: the rings of a tree run outwards through it.


## The coats one use has grown, and what comes of them at which age of its act.
class Coats:
	extends RefCounted
	## The one on the use's own target, then those of the others and the one that grows back.
	var worn: Array[DruidBark] = []
	## When it bursts, and on whom the light runs from when.
	var ends: float = 0.0
	var lit_at: float = INF
	var lit_on: int = -1
	## When the one that grows back falls to pieces.
	var falls: float = INF
	var has_sap: bool = false
	var has_rings: bool = false
	## Splinters as its hero holds it, the enemies its shards are for, and when they left.
	var splinters: AbilityEffect
	var shards_to := PackedInt32Array()
	var shards_from: float = INF


const ID: StringName = &"barkskin"
const SAP: StringName = &"sap"
const SPLINTERS: StringName = &"splinters"
const EVERGREEN: StringName = &"evergreen"
const HEARTWOOD: StringName = &"heartwood"
## A coat whose end nobody told of bursts so long after it.
const LATE: float = 0.12
## The act is kept for so long after its last coat is due to end, or a fight has.
const AFTER: float = 1.0
## The ring as it flies apart: its seconds and its size, at first and at most.
const BLASTS: float = 0.45
const BLASTS_WIDE := Vector2(14.0, 38.0)
## The light that runs up the ally: its seconds, how high it goes, how wide it is, and how many rows
## glow under its edge.
const RUNS: float = 0.4
const RUNS_HIGH: float = 34.0
const RUNS_WIDE: int = 8
const RUNS_ROWS: int = 7
## The drops of sap: how many, how many times a second each runs down, and where on the inside of
## the plates, in degrees from straight ahead.
const DROPS: int = 6
const DROPS_A_SECOND: float = 1.0
const DROPS_FROM: float = -100.0
const DROPS_TO: float = 75.0
## The rings of the heartwood: how many, how many of them come a second, and their size, at first
## and at most. They are bright only on their way through the plates.
const RINGS: int = 3
const RINGS_A_SECOND: float = 0.9
const RINGS_FROM := Vector2(3.0, 6.0)
const RINGS_TO := Vector2(19.0, 22.0)
## The crumbs that fly at each blow it takes.
const CRUMBS: int = 4
## The shards: seconds on their way, those they are stuck in the enemy, or in one that falls to
## them, how many are for each, and how long.
const FLIES: float = 0.2
const STICKS: float = 0.35
const STICKS_IN_THE_FALLEN: float = 0.12
const SHARDS: int = 3
const SHARD_LONG: float = 7.0
## How far apart they are over an enemy, at most, and of its height.
const SHARDS_APART: float = 14.0
const SHARDS_ON: float = 0.7


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	DruidBark.make_ready()


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = begin(&"coming", event, ability.windup + SLACK)
	var coats := Coats.new()
	coats.ends = INF
	_put_on(coats, DruidBark.new(event.target_id, ability.windup), 0)
	drawer.keep(act, coats)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var coming: ClassDrawer.Act = drawer.find(&"coming", event.source_id)
	if coming != null:
		coming.life = 0.0
	var act: ClassDrawer.Act = begin(&"bark", event, 0.0)
	_lay_out(act, ability, event.target_id)


## What a use of [param ability] on ally [param bearer] has grown, shown by [param act].
func _lay_out(act: ClassDrawer.Act, ability: AbilityDef, bearer: int) -> Coats:
	var coats := Coats.new()
	coats.ends = DrawerEffects.own_later(ability, AbilityEffect.Does.HEAL).delay
	coats.has_sap = DrawerEffects.added_by(ability, SAP) != null
	coats.has_rings = DrawerEffects.added_by(ability, HEARTWOOD) != null
	coats.splinters = DrawerEffects.added_by(ability, SPLINTERS)
	_put_on(coats, DruidBark.new(bearer, 0.0), act.salt)
	var again: AbilityEffect = DrawerEffects.added_by(ability, EVERGREEN)
	act.life = AFTER + (coats.ends if again == null else again.delay + again.seconds)
	drawer.keep(act, coats)
	return coats


## Adds [param coat] to [param coats], where its bearer is now.
func _put_on(coats: Coats, coat: DruidBark, salt: int) -> void:
	coat.salt = salt
	coat.at = body_of(coat.bearer)
	coats.worn.append(coat)


## Another ally the use shields has a plate of its own.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"bark", event.source_id)
	if act == null or event.status != AbilityEffect.Status.SHIELDED:
		return
	var coats := drawer.shape_of(act) as Coats
	for coat: DruidBark in coats.worn:
		if coat.bearer == event.target_id:
			return
	var plate := DruidBark.new(event.target_id, act.age, true, true)
	_put_on(coats, plate, act.salt + 11 * (coats.worn.size() + 1))


## A blow that a shield took, on somebody who wears bark of the newest use that has some on it. Bark
## that is used up is no shield any more: some other took the blow, and that leaves it as it is.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.MISSED or not event.flag:
		return
	var act: ClassDrawer.Act = _newest_on(event.target_id)
	if act == null or _coat_on(act, event.target_id).is_worn():
		return
	var bearer: CharacterSprite = drawer.world().character(event.target_id)
	var from: CharacterSprite = drawer.world().character(event.source_id)
	var ahead: bool = true
	if from != null and bearer != null:
		ahead = (from.position.x - bearer.position.x) * act.facing >= 0.0
	var coat: DruidBark = _coat_on(act, event.target_id)
	coat.strike(act.age, ahead)
	var side: float = act.facing * (1.0 if ahead else -1.0)
	for i: int in CRUMBS:
		var way := Vector2(
			side * drawer.rng().randf_range(20.0, 70.0), -drawer.rng().randf_range(10.0, 60.0)
		)
		var at: Vector2 = coat.at + Vector2(side * 12.0, drawer.rng().randf_range(-6.0, 4.0))
		drawer.spark(at, way, inks[2 + i % 2], 0.45, 260.0, 0.3)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"bark", event.source_id)
	if act == null or (drawer.shape_of(act) as Coats).falls < INF:
		act = _late(event, effect)
	var coats := drawer.shape_of(act) as Coats
	match augment:
		ID:
			coats.worn[0].burst(act.age)
			coats.lit_at = act.age
			coats.lit_on = drawer.reached(0)
		SPLINTERS:
			coats.worn[0].burst(act.age)
			coats.shards_to = those_reached()
			coats.shards_from = minf(coats.shards_from, act.age - FLIES)
			coats.splinters = null
		EVERGREEN:
			_put_on(coats, DruidBark.new(drawer.reached(0), act.age, true), act.salt + 5)
			coats.falls = act.age + effect.seconds


## One whose use the game skipped finds the bark closed, on whom the use was, or on the Druid when
## nothing tells that any more.
func _late(event: SimEvent, effect: AbilityEffect) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = begin(&"bark", event, 0.0)
	var held: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	var bearer: int = still_on(event.source_id, ID)
	if effect.lands == AbilityEffect.Lands.TARGET:
		bearer = drawer.reached(0)
	act.target = bearer if bearer >= 0 else event.source_id
	act.age = age_of_use(event, effect)
	_lay_out(act, held, act.target)
	return act


## Nothing more comes of it: every coat falls to pieces, and shards that have not landed yet do not.
func ending(act: ClassDrawer.Act) -> void:
	if act.look != &"bark":
		act.end_tick = 0
		return
	var coats := drawer.shape_of(act) as Coats
	if coats.splinters != null:
		coats.shards_to.clear()
	coats.splinters = null
	for coat: DruidBark in coats.worn:
		coat.crumble(act.age)
	act.life = minf(act.life, act.age + AFTER)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look != &"bark":
		return
	var coats := drawer.shape_of(act) as Coats
	var fighting: Battle = drawer.world().simulation.expedition.battle
	for i: int in coats.worn.size():
		var coat: DruidBark = coats.worn[i]
		var bearer: Combatant = fighting.combatant(coat.bearer) if fighting != null else null
		if bearer != null and not bearer.has_status(AbilityEffect.Status.SHIELDED):
			_goes_without(coat, act.age)
		if not drawer.standing(coat.bearer) and (i > 0 or coats.splinters == null):
			coat.crumble(act.age)
		if coat.is_one and act.age >= coats.ends:
			coat.crumble(act.age)
		elif coat.is_thin and act.age >= coats.falls:
			coat.crumble(act.age)
	_send_shards(act, coats)
	if act.age >= coats.ends + LATE:
		coats.worn[0].burst(act.age)


## The shield [param coat] was is used up, at [param age]: one plate alone is done, any other has
## its last layer left.
func _goes_without(coat: DruidBark, age: float) -> void:
	if coat.is_worn() or coat.bursts < INF or age < coat.closes + SLACK:
		return
	coat.wear_thin(age)
	if coat.is_one:
		coat.crumble(age)


## Just before it bursts its plates leave for the enemies, to be there as it does.
func _send_shards(act: ClassDrawer.Act, coats: Coats) -> void:
	var due: bool = act.age >= coats.ends - FLIES and act.age < coats.ends
	if coats.splinters == null or not due or coats.shards_from < INF:
		return
	coats.shards_from = act.age
	coats.shards_to = all_found(act, coats.splinters)
	if not coats.shards_to.is_empty():
		coats.worn[0].burst(act.age)


# --- Who has which ------------------------------------------------------------


## The newest act that has a coat on fighter [param id]; null for none.
func _newest_on(id: int) -> ClassDrawer.Act:
	var found: ClassDrawer.Act = null
	for act: ClassDrawer.Act in drawer.showing():
		if act.look == &"bark" and _coat_on(act, id) != null:
			found = act
	return found


## The coat that [param act] has on fighter [param id] and that is still whole; null for none.
func _coat_on(act: ClassDrawer.Act, id: int) -> DruidBark:
	var coats := drawer.shape_of(act) as Coats
	for i: int in range(coats.worn.size() - 1, -1, -1):
		var coat: DruidBark = coats.worn[i]
		if coat.bearer == id and coat.bursts == INF and coat.crumbles == INF:
			return coat
	return null


# --- How it looks -------------------------------------------------------------


func draw(act: ClassDrawer.Act) -> void:
	var coats := drawer.shape_of(act) as Coats
	var left: bool = act.facing < 0.0
	for coat: DruidBark in coats.worn:
		var is_worn: bool = drawer.standing(coat.bearer)
		if is_worn:
			coat.at = body_of(coat.bearer)
		if act.look == &"bark" and coat.bursts == INF and coat.crumbles == INF:
			if _newest_on(coat.bearer) != act:
				continue  # a newer use has grown its own there
			if is_worn and coat == coats.worn[0]:
				_draw_rings(coats, coat, act.age)
				_draw_sap(coats, coat, act.age, left)
		coat.paint(self, act.age, left)
	if act.look == &"bark":
		paint_ring(coats.worn[0].at, (act.age - coats.worn[0].bursts) / BLASTS, BLASTS_WIDE)
		_draw_light(coats, act.age)
		_draw_shards(act, coats)


## Heartwood: rings that come from the middle and go out through the plates.
func _draw_rings(coats: Coats, coat: DruidBark, age: float) -> void:
	if not coats.has_rings:
		return
	for i: int in RINGS:
		var share: float = fmod(age * RINGS_A_SECOND / RINGS + float(i) / RINGS, 1.0)
		var size: Vector2 = RINGS_FROM.lerp(RINGS_TO, share)
		var deep: float = size.x - DruidBark.HOLLOW.x
		var ink: Color = inks[2 if deep >= 0.0 and deep < DruidBark.THICK else 1]
		var dashed: Vector3 = DrawerCanvas.dashes(size, 5, 2, age * 0.4 + i)
		drawer.ring(coat.at, size, ink, dashed, DrawerCanvas.RING_POINTS, drawer.floor_row())


## Sap: drops that run down both sides inside the plates, and are at its feet with each heal.
func _draw_sap(coats: Coats, coat: DruidBark, age: float, left: bool) -> void:
	if not coats.has_sap:
		return
	for i: int in DROPS:
		var share: float = fmod(age * DROPS_A_SECOND + float(i / 2) / DROPS * 2.0, 1.0)
		var turn: float = deg_to_rad(lerpf(DROPS_FROM, DROPS_TO, share * share))
		var way := Vector2(cos(turn), sin(turn))
		if (i % 2 == 1) != left:
			way.x = -way.x
		var at: Vector2 = coat.at + way * (DruidBark.HOLLOW - Vector2.ONE)
		drawer.px_rect(Rect2i(Vector2i(at.round()) - Vector2i(0, 3), Vector2i(1, 3)), inks[2])
		drawer.px(at, inks[4])


## The light that runs from the feet of the one it was on up over its head.
func _draw_light(coats: Coats, age: float) -> void:
	var share: float = (age - coats.lit_at) / RUNS
	if share < 0.0 or share >= 1.0 or not drawer.standing(coats.lit_on):
		return
	var middle: int = roundi(body_of(coats.lit_on).x)
	var edge: int = roundi(drawer.floor_row() - 1.0 - share * RUNS_HIGH)
	for row: int in RUNS_ROWS:
		var y: int = edge + row
		if y >= drawer.floor_row():
			break
		var half: int = RUNS_WIDE - (1 if row == 0 else 0)
		var there: float = 1.0 - float(row) / RUNS_ROWS
		for x: int in range(middle - half, middle + half + 1):
			if HeroCompanion.dither(x, y) < there:
				var ink: Color = inks[3 if row == 0 else 2 if row < 4 else 1]
				drawer.px_rect(Rect2i(x, y, 1, 1), ink)


## Splinters: shards on their way to each enemy, there as it bursts, and stuck in it for a moment.
func _draw_shards(act: ClassDrawer.Act, coats: Coats) -> void:
	var since: float = act.age - coats.shards_from
	if since < 0.0 or since >= FLIES + STICKS:
		return
	var from: Vector2 = coats.worn[0].at
	for i: int in coats.shards_to.size():
		var id: int = coats.shards_to[i]
		var sprite: CharacterSprite = drawer.world().character(id)
		var sticks: float = STICKS if drawer.standing(id) else STICKS_IN_THE_FALLEN
		if sprite == null or since >= FLIES + sticks:
			continue
		var apart: float = minf(SHARDS_ON * SpriteBounds.box_of(sprite).size.y, SHARDS_APART)
		for shard: int in SHARDS:
			var high: float = (chance(act.salt + shard, i) - 0.5) * apart
			var to: Vector2 = body_of(id) + Vector2((shard - 1) * 3.0, high)
			var start: Vector2 = (
				from + (to - from).normalized() * 14.0 + Vector2(0.0, (shard - 1) * 8.0)
			)
			var share: float = clampf(since / FLIES, 0.0, 1.0)
			var way: Vector2 = (to - start).normalized()
			var tip: Vector2 = start.lerp(to, share * share)
			var tail: Vector2 = tip - way * SHARD_LONG
			if since < FLIES:
				drawer.line(tail - way * SHARD_LONG, tail, inks[1])
			elif chance(act.salt, shard + 8 * i) < (since - FLIES) / sticks:
				continue
			drawer.line(tail, tip, inks[2])
			drawer.line(tip - way * 2.0, tip, inks[4] if since < FLIES + 0.06 else inks[3])
