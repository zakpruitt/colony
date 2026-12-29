class_name EnforcerHatTrick
extends EnforcerLook
## Hat Trick. A goal comes up behind the enemies ([EnforcerGoal]), and the puck goes into it three
## times, each through whoever is nearest then: before each the stick's line turns to that one. At
## the third everybody throws their hats, and it rains them ([EnforcerRain]) while the Enforcer has
## its stick up. A use is one act from its wind-up on, and all that it shows is in its
## [class Trick].
##
## Overtime: the three lamps on the goal go out, and for a fourth one big one comes on. More Hats:
## there are more lots of them, and those hats are twice as big. Spare Hat: one comes down on the
## head of everyone of its side. Goal Horn: wide rings come out of the goal. Nice Assist: a light
## flies from the net to the weapon of everyone of its side.


## One use of it. Times are ages of its act, places the world's pixels.
class Trick:
	extends RefCounted
	## The ability as its hero held it, and the blows that are goals.
	var held: AbilityDef
	var goals: Array[AbilityEffect] = []
	var stick: EnforcerStick
	var way := EnforcerWay.new()
	var goal := EnforcerGoal.new()
	var rain: EnforcerRain
	## How many of the stick's shots the puck has gone off for, and when each is in the net.
	var sent: int = 0
	var ins := PackedFloat32Array()
	## The one that the use was for. Whom the next goal is for, where its line is on that one by
	## now, and since when it is that one.
	var first: int = -1
	var target: int = -1
	var aim: Vector2 = Vector2.ZERO
	var picked: float = -INF
	## The column of the one that the last shot went through: past it the puck is behind them all.
	var through: float = INF
	## How far the Enforcer has slid from its place, the way it faces.
	var slid: float = 0.0
	## The last goal's blow: whom it struck, where and when, and how hard it was; and those that are
	## thrown up by one.
	var struck: int = -1
	var struck_at: Vector2 = Vector2.ZERO
	var when: float = -INF
	var hard: float = 1.0
	var thrown: Dictionary[int, EnforcerThrown] = {}
	## When the horn went, and whom it stunned; when a light flew to its side, and to whom.
	var horn: float = INF
	var heard: Reached
	var assist: float = INF
	var helped: Reached

	## Which of its goals [param effect] is; -1 for none of them.
	func goal_of(effect: AbilityEffect) -> int:
		for i: int in goals.size():
			if is_equal_approx(goals[i].delay, effect.delay):
				return i
		return -1

	## Whether the puck is out, or waits under the stick for one more shot, at [param now].
	func is_on(now: float) -> bool:
		return sent < stick.shots.size() or now < way.ends()


const ID: StringName = &"hat_trick"
const OVERTIME: StringName = &"overtime"
const MORE_HATS: StringName = &"more_hats"
const SPARE_HAT: StringName = &"spare_hat"
const GOAL_HORN: StringName = &"goal_horn"
const NICE_ASSIST: StringName = &"nice_assist"
const TRICK: StringName = &"trick"
## For each goal: how hard it is, the seconds it winds up for, how far from its place it shoots
## from, where in the net it goes in (behind the post, over the ice), and how high and far on it
## throws the one it goes through, how often round and for how long.
const HARD: Array[float] = [0.7, 1.0, 1.5, 2.0]
const WINDS: Array[float] = [0.4, 0.26, 0.36, 0.32]
const SPOTS: Array[float] = [0.0, 9.0, -5.0, 0.0]
const INTO: Array[Vector2] = [Vector2(17, 3), Vector2(13, 17), Vector2(16, 9), Vector2(15, 12)]
const THROWS: Array[Vector2] = [Vector2(2, 5), Vector2(4, 9), Vector2(10, 16), Vector2(13, 24)]
const ROUND: Array[float] = [0.0, 0.0, TAU, TAU]
const THROWN_FOR: Array[float] = [0.22, 0.28, 0.42, 0.5]
## Seconds the puck takes from the stick to the one it is for; its least pace from there into the
## net; the seconds it drops in there; and how it comes back over their heads.
const OUT: float = 0.09
const PACE: float = 700.0
const DROPS: float = 0.07
const BACK_FOR: float = 0.42
const BACK_UP: float = 36.0
const EARLY: float = 0.03
## How fast it slides from one spot to the next, and how fast its line turns to another enemy.
const SLIDES: float = 50.0
const TURNS: float = 900.0
## The line of a shot is there so soon after its wind-up began; how many of its pixels are lit and
## how many dark, and how fast they run along it. A ring closes round the one it turns to.
const LINE_FROM: float = 0.06
const LIT: int = 2
const UNLIT: int = 3
const RUNS: float = 30.0
const PICKS: float = 0.16
## What is seen of a goal's blow: lines that go on the way the puck went, for so long.
const KNOCK: float = 0.16
const KNOCKS: Array[float] = [-0.55, 0.0, 0.55]
## Once its last shot is gone it has its stick up: from when on, how it waves it, how it hops.
const JOY: float = 0.32
const WAVE: float = 0.22
const WAVES: float = 9.0
const HOPS: float = 3.0
## The lamps go out so long before the fourth goal.
const LAMPS_OUT: float = 0.3
## The hats go down into the ice with the goal, by so many pixels.
const SINKS_BY: float = 9.0
## What the word stands over the floor, and off the post.
const WORD := Vector2(8.0, -42.0)
const CHIPS: float = 7.0
const ICE_FROM: float = 8.0
## The rings of the horn: how many, seconds from one to the next, how long each goes on and how far,
## how far to each side of the way to them it is seen, and how many pieces it is made of.
const RINGS: int = 4
const RING_EVERY: float = 0.09
const RING_FOR: float = 0.5
const RING_FROM: float = 12.0
const RING_WIDE: float = 150.0
const RING_ASIDE: float = 0.6
const RING_PIECES: int = 14
## The light that flies to a weapon: its seconds, how high its way is, and how much of that is
## behind it; and how long the weapon shines.
const FLIES: float = 0.3
const FLIES_UP: float = 26.0
const TAIL: int = 7
const TAIL_PIECE: float = 0.05
const SHINES: float = 0.28
const WEAPON: StringName = &"weapon"
const NOTHING := Vector2i(-1, -1)

## The middle of what is held in each sheet that has been read, by the sheet; [constant NOTHING] in
## one with no weapon.
static var _held: Dictionary[PixelSheet, Vector2i] = {}

var _inks := PackedColorArray()


## Reads what the hats and the lights ask of the sheets of hero [param sprite], in each of its
## poses, but what is known already: a fight waits for no sheet to be read in the middle of it.
static func learn(sprite: CharacterSprite) -> void:
	if sprite == null or sprite.look.drawn_sheet == null:
		return
	SpriteBounds.box_of(sprite)
	HeroHat.crown_of(sprite.look.sheet_path)
	_middle_of_what_is_held(sprite.look.drawn_sheet)
	if sprite.look.pose.is_empty():
		var poses: Dictionary[StringName, PixelSheet] = HeroPoses.of(
			sprite.look.hero_class, sprite.look.drawn_sheet
		)
		for pose: StringName in poses:
			_middle_of_what_is_held(poses[pose])


## The pixel of [param sheet] in the middle of the weapon it has, read now if it is not known.
static func _middle_of_what_is_held(sheet: PixelSheet) -> Vector2i:
	if not _held.has(sheet):
		var held: bool = sheet.has_part(WEAPON)
		_held[sheet] = SpriteBounds.opaque(sheet.part(WEAPON)).get_center() if held else NOTHING
	return _held[sheet]


func dress() -> void:
	super()
	EnforcerHats.make(drawer.dark)
	_inks = EnforcerStamp.inks_of(tone(), drawer.dark)
	EnforcerStamp.dress(_inks)


# --- What it is told ----------------------------------------------------------------


func started(event: SimEvent, ability: AbilityDef) -> void:
	_begin(wind_up(TRICK, event, ability), ability, event.target_id)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = use(TRICK, event, INF)
	if drawer.shape_of(act) == null:
		_begin(act, ability, event.target_id)
	(drawer.shape_of(act) as Trick).stick.lean_anew()


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var act: ClassDrawer.Act = drawer.find(TRICK, event.source_id)
	if act == null:
		act = _begin_late(event, effect)
	var trick := drawer.shape_of(act) as Trick
	match augment:
		SPARE_HAT:
			trick.rain.stay(those_reached().ids, act.age, effect.seconds)
		GOAL_HORN:
			trick.horn = act.age
			trick.heard = those_reached()
		NICE_ASSIST:
			trick.assist = act.age
			trick.helped = those_reached()
		_:
			var goal: int = trick.goal_of(effect)
			if goal >= 0:
				_strike(act, trick, goal)
			else:
				trick.rain.come_down(those_reached().ids, act.age, augment == MORE_HATS)


## The fight is over: the puck comes to the end of the way it is on, the hats in the air come down,
## and the goal goes.
func ending(act: ClassDrawer.Act) -> void:
	var trick := drawer.shape_of(act) as Trick
	trick.stick.shots.resize(trick.sent)
	trick.way.cut(act.age)
	trick.rain.stop(act.age)
	trick.goal.goes = maxf(trick.way.ends(), trick.rain.goes)
	act.life = trick.goal.goes + EnforcerGoal.SINKS


# --- What it comes to ---------------------------------------------------------------


## What [param act] shows of a use of [param ability] on fighter [param target], from its wind-up
## on: the goal, the shots the stick takes, and the hats to come.
func _begin(act: ClassDrawer.Act, ability: AbilityDef, target: int) -> void:
	var trick := Trick.new()
	drawer.keep(act, trick)
	trick.held = ability
	var own: Array[AbilityEffect] = ability.effects
	trick.goals = [own[0], own[1], own[2]]
	var fourth: AbilityEffect = DrawerEffects.added_by(ability, OVERTIME)
	if fourth != null:
		trick.goals.append(fourth)
		trick.goal.out = fourth.delay - LAMPS_OUT
	trick.goal.x = end_of_rink(act, EnforcerGoal.DEEP + 2.0)
	trick.goal.way = act.facing
	trick.goal.row = drawer.floor_row()
	trick.goal.rose = act.age
	trick.way.stick = feet_of(act).x + EnforcerPuck.LIES.x * act.facing
	trick.way.come_home(act.age)
	trick.stick = EnforcerStick.new(self)
	for i: int in trick.goals.size():
		var hits: float = trick.goals[i].delay - OUT
		trick.stick.shoot(act.age if i == 0 else hits - WINDS[i], hits, HARD[i])
	trick.rain = EnforcerRain.new(self, act.salt)
	trick.rain.rain(own[3], false, own[2].delay)
	var more: AbilityEffect = DrawerEffects.added_by(ability, MORE_HATS)
	if more != null:
		trick.rain.rain(more, true)
	var spare: AbilityEffect = DrawerEffects.added_by(ability, SPARE_HAT)
	if spare != null:
		trick.rain.spare(spare.delay)
	trick.first = target
	trick.target = target
	trick.aim = drawer.middle_of(target)


## The act of a use that the game skipped, as old as it is by now ([param event], a landing of its
## [param effect]): the goal is there, and what has gone in is in.
func _begin_late(event: SimEvent, effect: AbilityEffect) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(TRICK, event, INF)
	act.age = age_of_use(event, effect)
	var ability: AbilityDef = drawer.world().class_drawers.held_by(event.source_id, ID)
	_begin(act, ability, drawer.reached(0))
	var trick := drawer.shape_of(act) as Trick
	trick.goal.rose = -INF
	trick.rain.skip(act.age)
	_send(act, trick)
	for i: int in trick.ins.size():
		if trick.ins[i] <= act.age:
			trick.goal.score(trick.ins[i])
	return act


## The puck goes off for each shot of [param trick] whose time has come: through the one it is for,
## into the net, and back over their heads.
func _send(act: ClassDrawer.Act, trick: Trick) -> void:
	while trick.sent < trick.stick.shots.size() and act.age >= trick.stick.shots[trick.sent].hits:
		var shot: EnforcerStick.Shot = trick.stick.shots[trick.sent]
		var blow: float = trick.goals[trick.sent].delay
		var net: Vector2 = _net(trick, trick.sent)
		trick.through = trick.aim.x
		trick.way.come_home(shot.hits)
		var up: float = drawer.floor_row() + EnforcerPuck.LIES.y - trick.aim.y
		trick.way.go(blow, trick.aim.x, maxf(up, 1.0))
		var pace: float = absf(trick.aim.x - trick.way.stick) / OUT
		var goes_in: float = blow + absf(net.x - trick.aim.x) / maxf(pace, PACE)
		trick.way.go(goes_in, net.x, net.y)
		trick.ins.append(goes_in)
		trick.way.go(goes_in + DROPS, net.x - 2.0 * act.facing)
		trick.sent += 1
		var back: float = goes_in + DROPS + BACK_FOR
		if trick.sent < trick.stick.shots.size():
			back = maxf(trick.stick.shots[trick.sent].hits - EARLY, goes_in + DROPS)
		trick.way.come_home(back, BACK_UP)


## Where in the net the [param index]th goes: its column, and how many pixels over the ice.
static func _net(trick: Trick, index: int) -> Vector2:
	return Vector2(trick.goal.x + trick.goal.way * INTO[index].x, INTO[index].y)


## Goal [param index] has struck the one it reached.
func _strike(act: ClassDrawer.Act, trick: Trick, index: int) -> void:
	trick.struck = drawer.reached(0)
	trick.struck_at = drawer.reached_at(0, true)
	trick.when = act.age
	trick.hard = HARD[index]
	var up := EnforcerThrown.new(act.age, THROWN_FOR[index], THROWS[index].y, ROUND[index])
	up.along = THROWS[index].x * act.facing
	trick.thrown[trick.struck] = up


# --- As it goes on ------------------------------------------------------------------


func tick(act: ClassDrawer.Act, delta: float) -> void:
	var trick := drawer.shape_of(act) as Trick
	var now: float = act.age
	_take_aim(act, trick, delta)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null:
		_play(act, trick, sprite, delta)
	trick.way.stick = feet_of(act).x + (EnforcerPuck.LIES.x + trick.slid) * act.facing
	_send(act, trick)
	for shot: EnforcerStick.Shot in trick.stick.shots:
		if passed(act, shot.hits, delta):
			var off := Vector2(trick.way.stick, drawer.floor_row() - 2.0)
			EnforcerIce.chip(drawer, off, roundi(CHIPS * shot.hard), act.facing, tone())
	for goes_in: float in trick.ins:
		if passed(act, goes_in, delta):
			_score(act, trick)
	_throw_them(act, trick)
	trick.rain.advance(now)
	_squash_them(trick, now)
	if act.life == INF:
		_look_to_its_end(act, trick)
	if now < trick.goal.goes:
		var far: float = trick.goal.x + EnforcerGoal.DEEP * act.facing
		drawer.ask_ice(feet_of(act).x + ICE_FROM * act.facing, far)


## Whom the next shot would land on now, and its line turns to that one.
func _take_aim(act: ClassDrawer.Act, trick: Trick, delta: float) -> void:
	var battle: Battle = drawer.world().simulation.expedition.battle
	if battle == null or trick.sent >= trick.goals.size():
		return
	var user: Combatant = battle.combatant(act.source)
	if user == null:
		return
	var goal: AbilityEffect = trick.goals[trick.sent]
	var first: Combatant = battle.combatant(trick.first)
	var found: Combatant = BattleAbilities.one_found(battle, user, goal, first)
	if found == null or not found.is_alive():
		return
	if found.id != trick.target:
		trick.target = found.id
		trick.picked = act.age
	var to: Vector2 = drawer.middle_of(trick.target)
	trick.aim = trick.aim.move_toward(to, TURNS * delta)


## Has its figure take the shots and slide from spot to spot, and then put its stick up.
func _play(act: ClassDrawer.Act, trick: Trick, sprite: CharacterSprite, delta: float) -> void:
	var now: float = act.age
	var spot: float = SPOTS[trick.sent] if trick.sent < trick.goals.size() else 0.0
	if trick.sent > 0 and now < trick.stick.shots[trick.sent - 1].hits + 0.1:
		spot = trick.slid  # it goes through with the last one first
	trick.slid = move_toward(trick.slid, spot, SLIDES * delta)
	var high: float = 0.0
	var is_free: bool = not is_busy(act)
	if trick.is_on(now):
		EnforcerStick.take_puck(sprite)
	if is_free and _has_its_stick_up(act, trick):
		var joy: float = trick.stick.shots[-1].hits + JOY
		high = roundf(HOPS * absf(sin((now - joy) * WAVES * 0.75)))
		sprite.hold_pose(&"up")
		EnforcerStick.turn(sprite, 0.0, WAVE * sin((now - joy) * WAVES))
	elif is_free:
		trick.stick.swing(sprite, trick.held.move, now)
	if trick.slid != 0.0 or high != 0.0:
		sprite.loans.move_figure(Vector2(roundf(trick.slid) * act.facing, -high))


## Whether its last shot is gone, and it holds its stick up while the hats come down.
static func _has_its_stick_up(act: ClassDrawer.Act, trick: Trick) -> bool:
	return act.age >= trick.stick.shots[-1].hits + JOY and act.age < trick.rain.goes


func _score(act: ClassDrawer.Act, trick: Trick) -> void:
	trick.goal.score(act.age)
	var net: Vector2 = _net(trick, trick.goal.lit.size() - 1 if act.age < trick.goal.big else 3)
	var row: float = drawer.floor_row()
	var at := Vector2(net.x, row - 2.0 - net.y)
	EnforcerIce.chip(drawer, at, roundi(CHIPS * trick.hard), -act.facing, tone())
	var over := Vector2(trick.goal.x + WORD.x * act.facing, row + WORD.y)
	SmallWord.say(drawer.world(), "GOAL", over, act.source)


## Has those that a goal went through thrown up.
func _throw_them(act: ClassDrawer.Act, trick: Trick) -> void:
	var now: float = act.age
	trick.rain.flung.clear()
	for id: int in trick.thrown:
		var one: EnforcerThrown = trick.thrown[id]
		var gone: float = one.share(now)
		if gone <= 0.0 or gone >= 1.0 or not drawer.standing(id):
			continue
		var aside: float = one.along * there_and_back(gone)
		EnforcerThrown.throw_up(drawer, id, one.height(now), aside, one.turns * gone)
		trick.rain.flung[id] = EnforcerThrown.way_of(drawer, id, one.height(now), aside)


## Has those that a hat has just come down on squashed.
func _squash_them(trick: Trick, now: float) -> void:
	for id: int in trick.rain.hit:
		var hit: float = trick.rain.struck(id, now)
		if hit <= 0.0 or not drawer.standing(id):
			continue
		if drawer.world().guardians.has(id):
			EnforcerThrown.throw_up(drawer, id, EnforcerThrown.SHUDDERS * hit)
		else:
			drawer.world().character(id).loans.squeeze(Vector2.ONE + EnforcerRain.SQUASH * hit)


## The goal goes once the last hat has lain there for a while, or as another of its hero's
## abilities begins; and the act is over once nothing is left of it.
func _look_to_its_end(act: ClassDrawer.Act, trick: Trick) -> void:
	var now: float = act.age
	var holder: ClassDrawer.Act = drawer.figures.holder(act.source)
	if trick.goal.goes == INF and not trick.is_on(now):
		if now >= trick.rain.goes or (holder != null and holder != act):
			trick.goal.goes = now
	if now > trick.goal.goes + EnforcerGoal.SINKS and trick.rain.is_over(now):
		act.life = 0.0


# --- What is seen of it -------------------------------------------------------------


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	var trick := drawer.shape_of(act) as Trick
	trick.goal.paint(canvas, act.age, _inks)
	var gone: float = clampf((act.age - trick.rain.goes) / EnforcerGoal.SINKS, 0.0, 1.0)
	if gone < 1.0:
		trick.rain.paint_lying(canvas, roundf(SINKS_BY * gone), _inks)
	_draw_line(act, trick, canvas)
	_draw_puck(act, trick, canvas, true)


func draw(act: ClassDrawer.Act) -> void:
	var trick := drawer.shape_of(act) as Trick
	var sprite: CharacterSprite = drawer.figures.of(act)
	_draw_puck(act, trick, drawer, false)
	var swings: bool = sprite != null and not is_busy(act)
	var home := Vector2(trick.way.stick, drawer.floor_row() + EnforcerPuck.LIES.y)
	trick.stick.paint(sprite if swings else null, home, act.facing, act.age)
	if swings and _has_its_stick_up(act, trick):
		trick.stick.paint_edge(sprite, EnforcerStick.SHAFT_UP, act.facing)
	_draw_knock(act, trick)
	if act.age >= trick.horn:
		_draw_horn(trick, act.age - trick.horn)
	if act.age >= trick.assist:
		_draw_assist(trick, act.age - trick.assist)
	trick.rain.paint(drawer, act.age, _inks)


## The line of the next shot, while the stick winds up for it: from the puck to the one it is for
## and on into the net, and a ring that closes round one it has just turned to.
func _draw_line(act: ClassDrawer.Act, trick: Trick, canvas: DrawerCanvas) -> void:
	if trick.sent >= trick.stick.shots.size() or act.life != INF:
		return
	var shot: EnforcerStick.Shot = trick.stick.shots[trick.sent]
	if act.age < shot.winds + LINE_FROM or drawer.figures.of(act) == null:
		return
	var ice: float = drawer.floor_row() + EnforcerPuck.LIES.y
	var net: Vector2 = _net(trick, trick.sent)
	var runs: int = -roundi(act.age * RUNS)
	canvas.line(Vector2(trick.way.stick, ice), trick.aim, lines.colour, LIT, UNLIT, runs)
	canvas.line(trick.aim, Vector2(net.x, ice - net.y), lines.dim, LIT, UNLIT, runs)
	var share: float = (act.age - trick.picked) / PICKS
	if share < 1.0:
		var wide: float = roundf(lerpf(13.0, 6.0, share))
		canvas.ring(trick.aim, Vector2(wide, wide), lines.colour)


## The puck, in front of all of them as far as the one it goes through, and [param behind] them past
## that one.
func _draw_puck(act: ClassDrawer.Act, trick: Trick, canvas: DrawerCanvas, behind: bool) -> void:
	var sprite: CharacterSprite = drawer.figures.of(act)
	var now: float = act.age
	if not trick.is_on(now) or (sprite == null and trick.way.is_home(now)):
		return
	var ice: float = drawer.floor_row() + EnforcerPuck.LIES.y
	var seen := Vector2(-INF, trick.through)
	if behind == (act.facing > 0.0):
		seen = Vector2(trick.through, INF)
	var comes_back: bool = not trick.ins.is_empty() and now > trick.ins[-1] + DROPS
	EnforcerPuck.paint_streak(canvas, trick.way, now, ice, lines, seen, comes_back)
	var at: Vector2 = EnforcerPuck.on_way(trick.way, now, ice)
	if at.x >= seen.x and at.x < seen.y:
		EnforcerPuck.paint(canvas, at, tone())


## Lines at the one that the last goal went through, going on into the net.
func _draw_knock(act: ClassDrawer.Act, trick: Trick) -> void:
	var share: float = (act.age - trick.when) / KNOCK
	if share < 0.0 or share >= 1.0:
		return
	var at: Vector2 = trick.struck_at
	if drawer.standing(trick.struck):
		at = drawer.middle_of(trick.struck)
	var lit: Color = tone().hot if share < 0.5 else lines.colour
	for aside: float in KNOCKS:
		var way := Vector2(act.facing * cos(aside), sin(aside)) * trick.hard
		drawer.line(at + way * (3.0 + 8.0 * share), at + way * (7.0 + 8.0 * share), lit)


## The rings of the horn, out of the goal and over those it is for, [param since] it went.
func _draw_horn(trick: Trick, since: float) -> void:
	var from: Vector2 = trick.goal.mouth()
	for i: int in RINGS:
		var share: float = (since - i * RING_EVERY) / RING_FOR
		if share <= 0.0 or share >= 1.0:
			continue
		var wide: float = lerpf(RING_FROM, RING_WIDE, DrawerMath.ease_out(share))
		var lit: Color = (
			tone().hot if share < 0.25 else (lines.colour if share < 0.6 else lines.dim)
		)
		var last: Vector2 = Vector2.INF
		for piece: int in RING_PIECES + 1:
			var angle: float = lerpf(-RING_ASIDE, RING_ASIDE, float(piece) / RING_PIECES)
			var at: Vector2 = from + Vector2(-trick.goal.way * cos(angle), sin(angle)) * wide
			if last != Vector2.INF and maxf(at.y, last.y) < drawer.floor_row():
				drawer.line(last, at, lit)
			last = at


## A light on its way from the net to the weapon of each of its side, [param since] the goal, and
## the weapon shines as it gets there.
func _draw_assist(trick: Trick, since: float) -> void:
	if since >= FLIES + SHINES:
		return
	var from: Vector2 = trick.goal.mouth()
	for id: int in trick.helped.ids:
		if not drawer.standing(id):
			continue
		var to: Vector2 = _weapon_of(id)
		if since >= FLIES:
			var long: float = roundf(6.0 * (1.0 - (since - FLIES) / SHINES))
			drawer.line(to - Vector2(long, 0.0), to + Vector2(long, 0.0), tone().hot)
			drawer.line(to - Vector2(0.0, long), to + Vector2(0.0, long), tone().hot)
			drawer.px(to, Color.WHITE)
			continue
		var last: Vector2 = _flies(from, to, since / FLIES)
		for i: int in TAIL:
			var share: float = since / FLIES - (i + 1) * TAIL_PIECE
			if share <= 0.0:
				break
			var at: Vector2 = _flies(from, to, share)
			drawer.line(last, at, Color.WHITE if i < 1 else (tone().hot if i < 4 else lines.colour))
			last = at


static func _flies(from: Vector2, to: Vector2, share: float) -> Vector2:
	return from.lerp(to, share) - Vector2(0.0, 4.0 * FLIES_UP * share * (1.0 - share))


## The middle of the weapon of fighter [param id] as it is drawn now; its own where it has none.
func _weapon_of(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	var sheet: PixelSheet = sprite.look.drawn_sheet
	var middle: Vector2i = _middle_of_what_is_held(sheet) if sheet != null else NOTHING
	if middle == NOTHING:
		return drawer.middle_of(id)
	return on_figure(sprite, EnforcerStick.WEAPON, middle)
