class_name CharmerShedSkin
extends CharmerLook
## Shed Skin. While it winds up an outline comes over its figure, from the top down ("splits"). At
## the use the figure hops back out of it, and the skin stands there by itself ("skin"): it shakes
## at every blow struck at it. Then it falls in, and before anybody has understood, the snake shoots
## out along the line and bites whoever is near ("bitten").
##
## Itchy: flakes of it fly at them and sting ("sting"). Good as New: the stripes of the snake shine
## one after another. Spare Skin: a thin outline stays round the figure as long as the shield holds
## ("spare"). Loose Fit: loose folds hang on their arms, and Paper Thin: the skin does not fall in
## but bursts, and a scrap sticks over each face (both "rags").


## What one use has going on. Times are game seconds after it.
class Shed:
	extends RefCounted
	## The ticks of the use and of the bite.
	var used: int = 0
	var bites: int = 0
	var bite: AbilityEffect
	## The effect of the flakes, null without them, and how many times they have stung.
	var itch: AbilityEffect
	var stung: int = 0
	## Whether it bursts, and whether the stripes shine.
	var bursts: bool = false
	var shines: bool = false
	## Where the skin stands, when it falls in, and whether anybody has wondered at that.
	var at: Vector2 = Vector2.ZERO
	var falls: float = INF
	var wondered: bool = false
	## The last blow at it, and which way it leaned from that.
	var struck: float = -INF
	var leaned: float = 1.0
	## Whether the snake shoots out, how far its fangs go, and when it has bitten.
	var strikes: bool = false
	var there: Vector2 = Vector2.ZERO
	var bitten: float = INF


## What hangs on the enemies: who has folds on the arms and since when, and who a scrap over the
## face, from where it flew and since when. Times are of the act.
class Rags:
	extends RefCounted
	var folded := PackedInt32Array()
	var folds: float = INF
	var folds_end: float = 0.0
	var faced := PackedInt32Array()
	var scraps: float = INF
	var scraps_end: float = 0.0
	var from: Vector2 = Vector2.ZERO


const ID: StringName = &"shed_skin"
const SPARE_SKIN: StringName = &"spare_skin"
const ITCHY: StringName = &"itchy"
const GOOD_AS_NEW: StringName = &"good_as_new"
const PAPER_THIN: StringName = &"paper_thin"
## How far the figure steps back out of its skin, in pixels, how high it hops for it, and in how
## many seconds; and those it is back in after the bite.
const BACK: float = 8.0
const HOPS: float = 4.0
const STEP: float = 0.22
const RETURNS: float = 0.24
## Seconds the skin leans for after a blow, how far at first, in radians, and how fast it swings.
const LEANS: float = 0.4
const LEANED: float = 0.17
const LEANING: float = 24.0
## The skin falls in so many seconds before the bite, over so many; and what wonders at it is said
## so far over a head.
const FALLS_EARLY: float = 0.5
const FALLS: float = 0.34
const WONDERS := Vector2(0, -10)
## The snake draws its head back, shoots out, stays in, and is home, each in so many seconds; how
## far it draws back, how far short of whoever it bites its nape stays, and how high it bows.
const DRAWS: float = 0.14
const SHOOTS: float = 0.16
const STAYS: float = 0.08
const HOMES: float = 0.24
const DRAWN := Vector2(-6, 1)
const SHORT: float = 3.0
const BOWS: float = 5.0
## Flakes: how long before they sting they set out, how many at each, how much later the second,
## how high they fly, and how much of the skin is gone with each time.
const FLIES: float = 0.26
const FLAKES: int = 2
const APART: float = 0.05
const HIGH: float = 11.0
const WORN: float = 0.07
## Seconds a sting is seen for, and how long its rays are.
const STINGS: float = 0.18
const RAY: float = 4.0
## When the light sets out along the scarf, how many seconds it takes to its end, and how many more
## all of the stripes are lit.
const LIGHTS: float = 0.2
const SHINES: float = 0.9
const LIT: float = 0.3
## Seconds the second skin takes to come up round the figure and to go to pieces, how far and how
## fast it sways.
const COMES_UP: float = 0.25
const BREAKS: float = 0.25
const SWAYS := Vector2(0.05, 2.2)
## Seconds a scrap takes from the skin to a face.
const STICKS: float = 0.16
## Bits of skin: how many fly off at a blow, as it falls in and as it bursts, how fast, how long
## for, and how fast they fall.
const AT_A_BLOW: int = 3
const FALLING: int = 6
const BURSTING: int = 16
const THROWN: float = 45.0
const BURST: float = 90.0
const BIT_LIFE: float = 0.55
const BIT_FALLS: float = 140.0

var _skin := CharmerSkin.new()
var _spare := CharmerSkin.new()
var _stripes := CharmerStripes.new()
var _under := CharmerInk.new()


func _init(by: CharmerDrawer) -> void:
	super(by)


func dress() -> void:
	super()
	var stage: World = drawer.world()
	if stage != null and stage.looks != null:
		var sheet: PixelSheet = PixelSheet.load_sheet(stage.looks.sheet_of(drawer.class_id()))
		_skin.cut_from(sheet)
		_spare.cut_from(sheet)


func started(event: SimEvent, ability: AbilityDef) -> void:
	drawer.begin(&"splits", event, ability.windup + SLACK)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var splits: ClassDrawer.Act = drawer.find(&"splits", event.source_id)
	if splits != null:
		splits.life = 0.0
	var shed := Shed.new()
	shed.used = event.tick
	shed.bite = DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE)
	shed.bites = DrawerEffects.last_landing(shed.bite, event.tick)
	shed.itch = DrawerEffects.added_by(ability, ITCHY)
	shed.shines = DrawerEffects.added_by(ability, GOOD_AS_NEW) != null
	shed.bursts = DrawerEffects.added_by(ability, PAPER_THIN) != null
	var lands: float = when(shed.bites, shed.used)
	shed.falls = lands - FALLS_EARLY
	var act: ClassDrawer.Act = drawer.begin(&"skin", event, lands + STAYS + HOMES + SLACK)
	shed.at = act.from
	drawer.keep(act, shed)
	drawer.figures.take(act)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(&"skin", event.source_id)
	var shed: Shed = drawer.shape_of(act) as Shed if act != null else null
	match augment:
		ID:
			if shed != null:
				shed.bitten = act.age
			drawer.keep(drawer.begin(&"bitten", event, CharmerJaws.SHUT), those_reached())
		ITCHY:
			if shed != null:
				shed.stung += 1
			drawer.keep(drawer.begin(&"sting", event, STINGS), those_reached())
		SPARE_SKIN:
			drawer.begin(&"spare", event, effect.seconds + BREAKS)
		PAPER_THIN:
			var hung: ClassDrawer.Act = _rags_of(event)
			var rags := drawer.shape_of(hung) as Rags
			rags.faced = those_reached().ids
			rags.scraps = hung.age
			rags.scraps_end = hung.age + effect.seconds
			rags.from = _middle_of_skin(shed.at if shed != null else hung.from)
			hung.life = maxf(hung.life, rags.scraps_end)


## An enemy has loose folds on its arms.
func status(event: SimEvent) -> void:
	if event.status != AbilityEffect.Status.WEAKENED:
		return
	var act: ClassDrawer.Act = _rags_of(event)
	var rags := drawer.shape_of(act) as Rags
	rags.folded.append(event.target_id)
	rags.folds = act.age
	rags.folds_end = act.age + when(event.amount, 0)
	act.life = maxf(act.life, rags.folds_end)


## A blow struck at the Charmer has met its skin, or the shield of the second one.
func heard(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"spare" if event.flag else &"skin", event.target_id)
	if act == null or event.kind != SimEvent.Kind.MISSED:
		return
	if event.flag:
		act.reach = act.age  # when it was struck
		return
	var shed := drawer.shape_of(act) as Shed
	if act.age >= shed.falls:
		return
	shed.struck = act.age
	shed.leaned = act.facing * -1.0
	_place(act, shed)
	_throw_bits(AT_A_BLOW, THROWN)


func ending(act: ClassDrawer.Act) -> void:
	match act.look:
		&"skin":
			var shed := drawer.shape_of(act) as Shed
			shed.falls = minf(shed.falls, act.age)
			shed.bursts = false
			DrawerMath.play_out(act, shed.falls + FALLS)
		&"spare", &"rags":
			act.end_tick = 0


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	match act.look:
		&"skin":
			_tend(act, drawer.shape_of(act) as Shed)
		&"spare":
			if not has_status(act.source, AbilityEffect.Status.SHIELDED):
				act.life = minf(act.life, act.age + BREAKS)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"splits":
			_draw_splitting(act)
		&"skin":
			_draw_skin(act, drawer.shape_of(act) as Shed)
		&"bitten":
			jaws.draw_shut(drawer.shape_of(act) as Reached, act.age)
		&"sting":
			_draw_stings(drawer.shape_of(act) as Reached, act.age / STINGS)
		&"spare":
			_draw_spare(act)
		&"rags":
			_draw_rags(act, drawer.shape_of(act) as Rags)


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	if act.look == &"skin" and _is_lit(act, drawer.shape_of(act) as Shed):
		_under.draw_on(canvas)


# --- The skin ---------------------------------------------------------------------


## The outline comes over the figure from the top down.
func _draw_splitting(act: ClassDrawer.Act) -> void:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite == null:
		return
	_skin.stand(sprite.position, sprite.seat.facing)
	_skin.there = clampf(act.age / (act.life - SLACK), 0.0, 1.0)
	_skin.paint(drawer, tone())


## Has the figure behind its skin, and the snake shoot out over that when it is time.
func _tend(act: ClassDrawer.Act, shed: Shed) -> void:
	if now() >= shed.bites and shed.bitten == INF:
		shed.bitten = act.age  # and nobody was there
	if act.age >= shed.falls and not shed.wondered:
		shed.wondered = true
		var nearest: int = nearest_to(act.source)
		if nearest >= 0:
			SmallWord.say(drawer.world(), "?", drawer.head_of(nearest) + WONDERS, act.source)
		if not shed.bursts:
			_place(act, shed)
			_throw_bits(FALLING, THROWN * 0.5)
	if shed.bursts and shed.bitten < INF:
		shed.bursts = false
		_place(act, shed)
		_throw_bits(BURSTING, BURST)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null:
		return
	var step: float = clampf(act.age / STEP, 0.0, 1.0)
	var out: float = DrawerMath.ease_out(step)
	out -= smoothstep(0.0, 1.0, (act.age - shed.bitten) / RETURNS)
	var by := Vector2(-BACK * out * sprite.seat.facing, -HOPS * sin(PI * step))
	sprite.loans.move_figure(by.round())
	_aim(act, shed)
	if shed.strikes and act.age < shed.bitten + STAYS + HOMES:
		(sprite.companion as CharmerCompanion).take_head()


## Whom the snake shoots out at, as long as it has not bitten yet.
func _aim(act: ClassDrawer.Act, shed: Shed) -> void:
	if act.age < when(shed.bites, shed.used) - SHOOTS - DRAWS or shed.bitten < act.age:
		return
	var aimed: int = furthest_reached(shed.bite, act.source, act.source, act.from.x, act.facing)
	if aimed < 0:
		return
	shed.strikes = true
	shed.there = seen_middle(aimed) - Vector2(SHORT * act.facing, 0.0)


## Where the skin stands: where its hero is in the fight, or where that last stood.
func _place(act: ClassDrawer.Act, shed: Shed) -> void:
	if drawer.standing(act.source):
		shed.at = drawer.world().character(act.source).position
	_skin.stand(shed.at, act.facing)


func _draw_skin(act: ClassDrawer.Act, shed: Shed) -> void:
	_place(act, shed)
	var falls: float = (act.age - shed.falls) / FALLS
	if shed.bursts or falls < 1.0:
		var since: float = act.age - shed.struck
		if since < LEANS:
			_skin.lean = shed.leaned * LEANED * sin(LEANING * since) * (1.0 - since / LEANS)
		_skin.sunk = 0.0 if shed.bursts else clampf(falls, 0.0, 1.0)
		_skin.gone = WORN * shed.stung
		if shed.bursts or shed.bitten == INF:
			_skin.paint(drawer, tone())
	if shed.itch != null:
		_draw_flakes(act, shed)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if _is_lit(act, shed):
		_lay_shine(act, sprite)
	if shed.bitten == INF and act.age > when(shed.bites, shed.used) - CharmerJaws.SNAPS:
		_draw_closing(act, shed)
	if sprite != null and shed.strikes and act.age < shed.bitten + STAYS + HOMES:
		_draw_strike(act, shed, sprite)


## The snake of [param sprite] on its way out over the skin, or home again.
func _draw_strike(act: ClassDrawer.Act, shed: Shed, sprite: CharacterSprite) -> void:
	var rests: Vector2 = rests_at(sprite)
	var way: float = act.facing
	var left: float = when(shed.bites, shed.used) - act.age
	var drawn: float = smoothstep(0.0, 1.0, 1.0 - (left - SHOOTS) / DRAWS)
	var head: Vector2 = rests + DRAWN * Vector2(way, 1.0) * drawn
	var out: float = DrawerMath.ease_out(1.0 - left / SHOOTS) if left < SHOOTS else 0.0
	if shed.bitten < INF:
		out = 1.0 - smoothstep(0.0, 1.0, (act.age - shed.bitten - STAYS) / HOMES)
		head = rests
	var bites: bool = left < SHOOTS and act.age < shed.bitten + STAYS
	stretch(sprite, head.lerp(shed.there, out).round(), way, BOWS * out, bites)


## The jaws that close over everyone the bite is about to reach.
func _draw_closing(act: ClassDrawer.Act, shed: Shed) -> void:
	var open: float = clampf((when(shed.bites, shed.used) - act.age) / CharmerJaws.SNAPS, 0.0, 1.0)
	for enemy: Combatant in enemies():
		if would_reach(shed.bite, act.source, act.source, enemy.id):
			jaws.draw(seen_middle(enemy.id), open, foot_row(enemy.id))


## Whether a light is on the stripes of [param act]'s scarf now.
func _is_lit(act: ClassDrawer.Act, shed: Shed) -> bool:
	return shed.shines and act.age >= LIGHTS and act.age < LIGHTS + SHINES + LIT


## Lays the light that runs along the stripes, and paints what of it is on the hood.
func _lay_shine(act: ClassDrawer.Act, sprite: CharacterSprite) -> void:
	_under.clear()
	ink.clear()
	if sprite != null and not (sprite.companion as CharmerCompanion).headless:
		var companion := sprite.companion as CharmerCompanion
		var out: float = CharmerStripes.length_of(companion) * (act.age - LIGHTS) / SHINES
		_stripes.lay(companion, on_hood(sprite), out, 1.0, tone(), ink, _under)
	ink.draw_on(drawer)


## Throws [param count] bits off the skin as it stands now, at up to [param speed] pixels a second.
func _throw_bits(count: int, speed: float) -> void:
	var dice: RandomNumberGenerator = drawer.rng()
	for i: int in count:
		var from: Vector2 = _skin.on_edge(dice.randi())
		var out := Vector2(from.x - _skin.feet.x, -absf(from.y - _skin.feet.y) * 0.4)
		out = out.normalized() * speed * dice.randf_range(0.4, 1.0)
		var colour: Color = tone().hot if i % 3 == 0 else tone().colour
		drawer.spark(from, out, colour, BIT_LIFE, BIT_FALLS, 0.2)


## Where scraps fly from: the middle of a skin whose feet are at [param feet].
static func _middle_of_skin(feet: Vector2) -> Vector2:
	return feet + Vector2(0.0, -17.0)


# --- Its augments -----------------------------------------------------------------


## The flakes on their way to everyone they are about to sting.
func _draw_flakes(act: ClassDrawer.Act, shed: Shed) -> void:
	if shed.stung >= shed.itch.repeats:
		return
	var due: float = shed.itch.delay + shed.stung * shed.itch.every
	var gone: float = act.age - due + FLIES
	if gone < 0.0 or gone > FLIES + SLACK:
		return
	ink.clear()
	for enemy: Combatant in enemies():
		if not would_reach(shed.itch, act.source, act.source, enemy.id):
			continue
		var to: Vector2 = seen_middle(enemy.id)
		for i: int in FLAKES:
			var share: float = clampf((gone - i * APART) / (FLIES - i * APART), 0.0, 1.0)
			if share <= 0.0:
				continue
			var from: Vector2 = _skin.on_edge(enemy.id * 7 + shed.stung * 5 + i * 11)
			var at: Vector2 = from.lerp(to + Vector2(0.0, 3.0 * i), share)
			at.y -= HIGH * sin(PI * share)
			var turned: bool = int(act.age * 18.0 + i) % 2 == 0
			ink.run(at.round(), 3 if turned else 2, tone().colour)
			ink.run(at.round() + Vector2(1.0, -1.0), 1 if turned else 2, tone().hot)
	ink.draw_on(drawer)


## A star over each that was stung, [param share] of the way through its time.
func _draw_stings(those: Reached, share: float) -> void:
	var near: float = roundf(RAY * share)
	var far: float = roundf(RAY * minf(share * 2.0 + 0.4, 1.0))
	for i: int in those.ids.size():
		var at: Vector2 = struck_at(those, i)
		for way: Vector2 in [Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var colour: Color = Color.WHITE if share < 0.4 else tone().hot
			drawer.line(at + way * near, at + way * far, colour)


## The second skin: it comes up round the figure from the floor, trembles when it is struck, and
## goes to pieces with the shield.
func _draw_spare(act: ClassDrawer.Act) -> void:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite == null or sprite.is_dead():
		return
	_spare.stand(sprite.position + sprite.seat.rig_shift(), sprite.seat.facing)
	_spare.thin = act.age
	_spare.there = clampf(act.age / COMES_UP, 0.0, 1.0)
	_spare.lean = SWAYS.x * sin(SWAYS.y * act.age)
	var since: float = act.age - act.reach
	if act.reach > 0.0 and since < LEANS:
		_spare.lean += LEANED * sin(LEANING * since) * (1.0 - since / LEANS)
	_spare.gone = clampf(1.0 - (act.life - act.age) / BREAKS, 0.0, 1.0)
	_spare.paint(drawer, tone())


## The act that shows what hangs on the enemies of [param event]'s user, begun if there is none.
func _rags_of(event: SimEvent) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.find(&"rags", event.source_id)
	if act == null or (drawer.shape_of(act) as Rags).folds_end < act.age:
		act = drawer.begin(&"rags", event, SLACK)
		drawer.keep(act, Rags.new())
	return act


## The folds and the scraps, each as long as what it does to its bearer lasts.
func _draw_rags(act: ClassDrawer.Act, rags: Rags) -> void:
	ink.clear()
	if act.age < rags.folds_end:
		for id: int in rags.folded:
			if has_status(id, AbilityEffect.Status.WEAKENED) and drawer.standing(id):
				var since: float = act.age - rags.folds
				var eyes: Rect2 = drawer.faces.eyes_of(id)
				var body: Rect2 = drawer.faces.body_of(id)
				CharmerRags.lay_folds(ink, body, eyes, since, tone(), drawer.dark)
	if act.age < rags.scraps_end:
		for id: int in rags.faced:
			if not has_status(id, AbilityEffect.Status.BLINDED) or not drawer.standing(id):
				continue
			var eyes: Rect2 = drawer.faces.eyes_of(id)
			var since: float = act.age - rags.scraps
			var flown: float = clampf(since / STICKS, 0.0, 1.0)
			eyes.position += (rags.from - eyes.get_center()) * (1.0 - flown)
			CharmerRags.lay_scrap(ink, eyes, since, act.salt + id, tone())
	ink.draw_on(drawer)
