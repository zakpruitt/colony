class_name LamplighterPassTheFlame
extends LamplighterLook
## Pass the Flame. The flame in the lamp grows as it winds up, and two leave it, to be there as the
## ability is used: one goes over to the enemy, the other hops onto what the nearest ally holds, and
## from that one to the next until all four burn. An ember on whoever is keen or burns by it says so
## at once; the flame that comes to it makes it blaze. It burns on what they hold for as long as
## they are keen by it, dies down before it is out, and each of their blows leaves sparks ("flame").
##
## Hotter and Hotter: the flames on what they hold are twice as tall. Keep It Going: as it dies down
## it goes round a second time. Warm Hands: motes go up from the hands of whoever mends by it.
## Jumping Flame: it hops along the enemies as it did along the party. Last Throw: each ally in turn
## throws what is left of its flame, to be at the nearest enemy as a blow lands ("burst").


## Who has been passed the flame, and when. Times are the act's age.
class Passed:
	extends RefCounted
	## When the ability is used: until it is, when it is due.
	var used: float = 0.0
	## The allies it goes to and the enemies, in the order it does.
	var allies: Array[int] = []
	var enemies: Array[int] = []
	## Whose weapon burns, whose hands are warm and which enemy burns, each till when.
	var lit := Lent.new()
	var warm := Lent.new()
	var burned := Lent.new()
	var all: Array[Lent] = [lit, warm, burned]
	## How tall it is on what they hold, and when it goes round a second time.
	var tall: int = TALL
	var again: float = INF
	## What is thrown at the end, when each throw lands, and how many have.
	var thrown: AbilityEffect
	var lands := PackedFloat32Array()
	var landed: int = 0
	## Where those flames are, as last drawn, that have an enemy to come to or have only just left
	## the lamp.
	var aloft := PackedVector2Array()


const ID: StringName = &"pass_the_flame"
const HOTTER_AND_HOTTER: StringName = &"hotter_and_hotter"
const KEEP_IT_GOING: StringName = &"keep_it_going"
const LAST_THROW: StringName = &"last_throw"
## The act of a wind-up outlives a use that is late by this.
const SLACK: float = 0.1
## A flame on a weapon is so many rows tall, and hotter so many. On an enemy; on how many of an
## enemy's seats it stands; and the ember of one that it has yet to come to.
const TALL: int = 4
const HOTTER: int = 8
const ON_ENEMY: int = 5
const ENEMY_FLAMES: int = 3
const EMBER: int = 2
## In the lamp: how tall it grows, and by how many seconds before the use.
const LAMP_TALL: int = 9
const GROWN_BY: float = 0.2
## A hop: its seconds along the party and along the enemies, how high it goes; and the first one,
## over to the enemy.
const HOP: float = 0.18
const JUMP: float = 0.14
const HOP_HIGH: float = 12.0
const OVER_IN: float = 0.28
const OVER_HIGH: float = 18.0
## As a flame comes to a weapon it blazes up to so many times as tall, for so many seconds, and a
## ring opens for as long as the last.
const BLAZES: float = 1.8
const BLAZE: float = 0.22
const RINGS: float = 0.2
## Seconds in which it dies down, and to which share of its height.
const DIES_IN: float = 0.8
const LEAST: float = 0.3
## Motes from warm hands: how many, how high they go and in how many seconds.
const MOTES: int = 4
const MOTE_UP: float = 15.0
const MOTE_LIFE: float = 0.9
## A throw: its seconds in the air, how high it goes, and the seconds of the burst it ends in.
const FLIES: float = 0.36
const FLIES_HIGH: float = 16.0
const BURSTS: float = 0.24
const BURST_SPARKS: int = 3
## The sparks of a blow with a weapon that burns, and how fast they fly.
const BLOW_SPARKS: int = 2
const SPARKS_FAST: float = 60.0

## Where flames stand on an enemy in this frame.
var _seats := PackedVector2Array()


func started(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.begin(&"flame", event, ability.windup + SLACK)
	var passed := Passed.new()
	passed.used = ability.windup
	passed.allies = _along(event.source_id, _allies_of(event.source_id))
	drawer.keep(act, passed)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = drawer.find(&"flame", event.source_id)
	if act == null:
		act = drawer.begin(&"flame", event, 0.0)
		drawer.keep(act, Passed.new())
	var passed: Passed = drawer.shape_of(act)
	passed.used = act.age
	passed.allies = _along(event.source_id, _allies_of(event.source_id))
	act.target = event.target_id
	act.life = act.age + ability.effects[0].seconds
	if DrawerEffects.added_by(ability, HOTTER_AND_HOTTER) != null:
		passed.tall = HOTTER
	if DrawerEffects.added_by(ability, KEEP_IT_GOING) != null:
		passed.again = act.life
	passed.thrown = DrawerEffects.added_by(ability, LAST_THROW)
	for i: int in passed.thrown.repeats if passed.thrown != null else 0:
		passed.lands.append(act.age + passed.thrown.delay + i * passed.thrown.every)


func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"flame", event.source_id)
	if act == null:
		return
	var passed: Passed = drawer.shape_of(act)
	var until: float = act.age + float(event.amount) / Simulation.TICKS_PER_SECOND
	match event.status:
		AbilityEffect.Status.KEEN:
			passed.lit.lend(event.target_id, until)
		AbilityEffect.Status.MENDING:
			passed.warm.lend(event.target_id, until)
		AbilityEffect.Status.BURNING:
			passed.burned.lend(event.target_id, until)
			passed.enemies = _along(event.target_id, passed.burned.until.keys(), act.target)
	act.life = maxf(act.life, until)


func landed(event: SimEvent, _effect: AbilityEffect, _augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"flame", event.source_id)
	var passed: Passed = drawer.shape_of(act) as Passed if act != null else null
	if passed != null:
		passed.landed += 1
		passed.aloft = passed.aloft.slice(1)  # the first of them has come
	var burst: ClassDrawer.Act = drawer.begin(&"burst", event, BURSTS)
	burst.at = drawer.reached_at(0, true)
	throw_sparks(burst.at, BURST_SPARKS, SPARKS_FAST)


## A blow with a weapon that burns leaves sparks, where the light of Lit Ground throws none.
func heard(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HIT or event.status >= 0:
		return
	if event.flag and drawer.lit_ground.is_lit(event.source_id):
		return
	for act: ClassDrawer.Act in drawer._acts:
		var passed: Passed = drawer.shape_of(act) as Passed
		if passed != null and passed.lit.has(event.source_id, act.age):
			throw_sparks(drawer.middle_of(event.target_id), BLOW_SPARKS, SPARKS_FAST)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	var passed: Passed = drawer.shape_of(act) as Passed
	if passed != null:
		for lent: Lent in passed.all:
			lent.leave_the_fallen(drawer)


func dropped(act: ClassDrawer.Act) -> bool:
	go_out((drawer.shape_of(act) as Passed).aloft)
	return super(act)


## The fight is over: what burns dies down, and what is on its way to an enemy goes out in the air.
## What has been thrown is not lit again.
func ending(act: ClassDrawer.Act) -> void:
	var passed: Passed = drawer.shape_of(act) as Passed
	if passed == null:
		return
	var gone: float = act.age + GOES_OUT
	for id: int in passed.lit.until:
		if _height(act, passed, id) < 0.0:
			passed.lit.until[id] = 0.0
	for lent: Lent in passed.all:
		lent.end(gone)
	go_out(passed.aloft)
	passed.aloft.clear()
	passed.again = INF
	passed.lands.clear()
	act.life = minf(act.life, gone)


# --- Whom it goes to ----------------------------------------------------------


## The others of the party that stand.
func _allies_of(id: int) -> Array[int]:
	var found: Array[int] = []
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle != null:
		for hero: Combatant in battle.heroes:
			if hero.id != id and drawer.standing(hero.id):
				found.append(hero.id)
	return found


## [param among] in the order the flame goes along them from fighter [param from]: always to the
## nearest that it has not been to; first to [param first], if that is one of them.
func _along(from: int, among: Array[int], first: int = -1) -> Array[int]:
	var left: Array[int] = among.duplicate()
	var order: Array[int] = []
	var at: float = feet_of(from).x
	while not left.is_empty():
		var next: int = left[0]
		for id: int in left:
			if absf(feet_of(id).x - at) < absf(feet_of(next).x - at):
				next = id
		if order.is_empty() and left.has(first):
			next = first
		left.erase(next)
		order.append(next)
		at = feet_of(next).x
	return order


## Where the flame on what fighter [param id] holds is highest: of the Lamplighter of [param act],
## the lamp.
func held_by(act: ClassDrawer.Act, id: int) -> Vector2:
	if id == act.source:
		return lamp_of(act)
	var sprite: CharacterSprite = drawer.world().character(id)
	var held: LamplighterWeapons = null
	if sprite != null:
		held = LamplighterWeapons.of(sprite.look.drawn_sheet)
	if held == null or held.flames.is_empty():
		return drawer.middle_of(id)
	return LamplighterSpots.spot(held.to_world(sprite), held.flames[0])


## Where the flame on enemy [param id] is highest.
func _top_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return drawer.middle_of(id)
	return LamplighterBody.of(sprite.look.drawn_sheet).top_of(sprite)


# --- What is seen -------------------------------------------------------------


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"burst":
		LamplighterFlame.burst(drawer, tone(), act.at, act.age / act.life, act.salt)
		return
	var passed: Passed = drawer.shape_of(act)
	var beat: int = int(act.age * FLICKERS)
	var since: float = act.age - passed.used
	passed.aloft.clear()
	if since < 0.0:
		_draw_leaving(act, passed, since, beat)
		return
	for id: int in passed.warm.until:
		if wears(passed.warm, id, act.age):
			_draw_warmth(act, id)
	_draw_enemies(act, passed, since, beat)
	_draw_party(act, passed, passed.used, beat)
	if act.age > passed.again:
		_draw_party(act, passed, passed.again + HOP, beat)
	for id: int in passed.lit.until:
		if wears(passed.lit, id, act.age):
			_draw_burning(act, passed, id, beat)
	for i: int in passed.lands.size():
		var left: float = passed.lands[i] - act.age
		if i >= passed.landed and left > 0.0 and left < FLIES:
			_draw_throw(act, passed, i, 1.0 - left / FLIES, beat)


## The flame in the lamp grows, and two leave it: [param till] the use, below 0.
func _draw_leaving(act: ClassDrawer.Act, passed: Passed, till: float, beat: int) -> void:
	var lamp: Vector2 = lamp_of(act)
	var grown: float = clampf(1.0 + (till + GROWN_BY) / (passed.used - GROWN_BY), 0.0, 1.0)
	LamplighterFlame.stand(drawer, tone(), lamp, roundi(LAMP_TALL * grown), beat)
	if till > -OVER_IN:
		var to: Vector2 = drawer.middle_of(act.target)
		_fly(passed, lamp, to, 1.0 + till / OVER_IN, OVER_HIGH, beat)
	if till > -HOP and not passed.allies.is_empty():
		_fly(passed, lamp, held_by(act, passed.allies[0]), 1.0 + till / HOP, HOP_HIGH, beat)


## A flame on its way from [param from] to [param to], [param gone] of it behind it, which goes out
## in the air if it has nobody to go to any more.
func _fly(passed: Passed, from: Vector2, to: Vector2, gone: float, high: float, beat: int) -> void:
	passed.aloft.append(over(from, to, gone, high))
	LamplighterFlame.hop(drawer, tone(), from, to, gone, high, beat)


## The flame on its way round the party, on what the first holds at the age [param begins].
func _draw_party(act: ClassDrawer.Act, passed: Passed, begins: float, beat: int) -> void:
	var from: int = act.source
	for index: int in passed.allies.size():
		var id: int = passed.allies[index]
		if not drawer.standing(id):
			continue
		var since: float = act.age - begins - index * HOP
		if since > -HOP and since < 0.0 and drawer.standing(from):
			var to: Vector2 = held_by(act, id)
			var gone: float = 1.0 + since / HOP
			LamplighterFlame.hop(drawer, tone(), held_by(act, from), to, gone, HOP_HIGH, beat)
		elif since >= 0.0 and since < RINGS:
			LamplighterFlame.arrive(drawer, lines.colour, held_by(act, id), since / RINGS)
		from = id


## How tall the flame is on what fighter [param id] holds, as a share: 0, an ember, until it has
## come to it, blazing as it does, and less as it dies down; below 0 once it is thrown, till it
## comes round again.
func _height(act: ClassDrawer.Act, passed: Passed, id: int) -> float:
	var hops: int = passed.allies.find(id)
	var came: float = passed.used + maxi(hops, 0) * HOP
	var left: float = passed.lit.until[id] - act.age
	if passed.again < INF:
		var relit: float = passed.again + (hops + 1) * HOP
		if act.age >= relit:
			came = relit
		elif _has_thrown(act, passed, id):
			return -1.0
		else:
			left = passed.again - act.age
	var since: float = act.age - came
	if since < 0.0:
		return 0.0
	var blaze: float = maxf(1.0 - since / BLAZE, 0.0)
	return lerpf(1.0, BLAZES, blaze) * clampf(left / DIES_IN, LEAST, 1.0)


## What fighter [param id] holds burns: a flame on each of its places, or in the lamp.
func _draw_burning(act: ClassDrawer.Act, passed: Passed, id: int, beat: int) -> void:
	var tall: float = _height(act, passed, id) * passed.tall
	if tall < 0.0:
		return
	if id == act.source:
		LamplighterFlame.stand(drawer, tone(), lamp_of(act), roundi(tall), beat)
		return
	var sprite: CharacterSprite = drawer.world().character(id)
	var held: LamplighterWeapons = LamplighterWeapons.of(sprite.look.drawn_sheet)
	if held.flames.is_empty():
		return
	var placed: Transform2D = held.to_world(sprite)
	for index: int in held.flames.size():
		var at: Vector2 = LamplighterSpots.spot(placed, held.flames[index])
		var lick: int = (beat + index * 2) % 3 - 1 if tall > 2.0 else 0
		LamplighterFlame.stand(drawer, tone(), at, roundi(tall) + lick, beat + index)


## The flame on its way along the enemies, from the one it was sent to, and those that burn: with an
## ember in the middle until it has come to them, and then all over.
func _draw_enemies(act: ClassDrawer.Act, passed: Passed, since: float, beat: int) -> void:
	for index: int in passed.enemies.size():
		var id: int = passed.enemies[index]
		if not wears(passed.burned, id, act.age):
			continue
		var middle: Vector2 = drawer.middle_of(id)
		var came: float = since - index * JUMP
		if came < 0.0:
			LamplighterFlame.stand(drawer, tone(), middle, EMBER, beat)
			if came > -JUMP:
				var from: Vector2 = _top_of(passed.enemies[index - 1])
				_fly(passed, from, middle, 1.0 + came / JUMP, HOP_HIGH, beat)
			continue
		if came < RINGS:
			LamplighterFlame.arrive(drawer, lines.colour, middle, came / RINGS)
		var left: float = passed.burned.until[id] - act.age
		_draw_on_enemy(id, ON_ENEMY * clampf(left / DIES_IN, LEAST, 1.0), beat)


## Flames [param tall] rows high stand on enemy [param id].
func _draw_on_enemy(id: int, tall: float, beat: int) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var body: LamplighterBody = LamplighterBody.of(sprite.look.drawn_sheet)
	_seats.resize(body.seats.size())
	body.bring_to_world(sprite, body.seats, _seats)
	for index: int in mini(ENEMY_FLAMES, _seats.size()):
		var lick: int = (beat + index * 2) % 3 - 1 if tall > 2.0 else 0
		LamplighterFlame.stand(drawer, tone(), _seats[index], roundi(tall) + lick, beat + index)


## Motes go up from the hands of fighter [param id].
func _draw_warmth(act: ClassDrawer.Act, id: int) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var hand: Vector2 = LamplighterWeapons.of(sprite.look.drawn_sheet).hand_of(sprite)
	for i: int in MOTES:
		var turn: float = act.age / MOTE_LIFE + float(i) / MOTES
		var share: float = fposmod(turn, 1.0)
		var place: float = chance(act.salt + int(turn) + id * 13, i) - 0.5
		var at: Vector2 = hand + Vector2(place * 7.0 + sin(turn * TAU) * 1.5, -share * MOTE_UP)
		var colour: Color = tone().hot if share < 0.4 else tone().colour
		if share < 0.55:
			drawer.px_rect(Rect2i(Vector2i(at.round()), Vector2i(2, 2)), colour)
		else:
			drawer.px(at, colour if share < 0.8 else tone().dim)


## The [param index]th of the flames thrown, [param share] of its way from the next who still
## stands to the enemy its blow lands on.
func _draw_throw(act: ClassDrawer.Act, passed: Passed, index: int, share: float, beat: int) -> void:
	var foe: int = one_found(passed.thrown, act.source, act.target)
	var by: int = _thrower(act, passed, index)
	if foe < 0 or by < 0:
		return
	_fly(passed, held_by(act, by), drawer.middle_of(foe), share, FLIES_HIGH, beat)


## Who throws the [param index]th: those who stand take turns, the nearest ally first and the
## Lamplighter last.
func _thrower(act: ClassDrawer.Act, passed: Passed, index: int) -> int:
	var standing: int = 1 if drawer.standing(act.source) else 0
	for id: int in passed.allies:
		standing += 1 if drawer.standing(id) else 0
	if standing == 0:
		return -1
	var turn: int = index % standing
	for id: int in passed.allies:
		if drawer.standing(id):
			if turn == 0:
				return id
			turn -= 1
	return act.source


## True once the flame on what fighter [param id] holds is thrown.
func _has_thrown(act: ClassDrawer.Act, passed: Passed, id: int) -> bool:
	for index: int in passed.lands.size():
		if act.age >= passed.lands[index] - FLIES and _thrower(act, passed, index) == id:
			return true
	return false
