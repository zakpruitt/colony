class_name CharacterMoves
extends RefCounted
## The moves a character performs for its abilities, made in code from the parts it
## already has: no drawn frames. A [CharacterSprite] owns one, advances it and lays what it works
## out ([member shift], [member turn], [member scale], [member turns]) over the rest of its pose.
##
## A move is timed around its blow: it has a lead (the seconds until the blow falls, the action's
## wind-up) and a recovery after it ([constant RECOVER], at most 0.4 s). Before the blow it draws
## back, rises or gathers; on the blow it strikes, lands or thrusts; after it, it settles back to
## rest, so that when it ends nothing of it is left. A move with a lead plays in the main slot and
## replaces the one there; a move with none (a passive firing, a hop) plays in the second slot,
## over whatever the character is doing.
##
## Each move is one function here, `_pose_<name>`, and one row of [constant RECOVER]: adding a move
## is adding those two (and its name to [constant AbilityDef.MOVES], for an ability's move).
## A work pose (a hero at a quest) is a row of [constant LOOPS] instead: it has no blow, plays in
## the main slot and goes round and round until it is stopped or replaced, counting each turn in
## [member cycles].
## Squash and stretch: a body is a little taller in the air and shorter and wider when it lands.

## Seconds of recovery after the blow, per move; [constant HOP] and [constant CHEER] are the
## view's own, played for a kill or crit and after a fight won, and so are [constant GATHER], a
## guardian winding its move up, and [constant KNOCK], a hero thrown up by a blow on the floor.
const RECOVER: Dictionary[StringName, float] = {
	&"leap": 0.32,
	&"spin": 0.3,
	&"dash": 0.3,
	&"heavy_swing": 0.4,
	&"throw": 0.3,
	&"brace": 0.4,
	&"shout": 0.4,
	&"cast": 0.3,
	&"channel": 0.35,
	&"prayer": 0.4,
	&"flourish": 0.35,
	&"hop": 0.28,
	&"cheer": 0.5,
	&"gather": 0.35,
	&"knock": 0.36,
}
## Seconds of one cycle of each work pose ([member QuestDef.work_move]): one stroke of the work.
const LOOPS: Dictionary[StringName, float] = {
	&"kneel_work": 0.8,
	&"push": 0.8,
	&"read": 0.8,
	&"tend": 0.8,
}
## Seconds a work pose takes to come in from rest.
const LOOP_EASE_IN: float = 0.2
## How far a kneeling body goes down, as a share of its height (squashed about its feet).
const KNEEL_DROP: float = 0.18
const HOP: StringName = &"hop"
const CHEER: StringName = &"cheer"
const GATHER: StringName = &"gather"
const KNOCK: StringName = &"knock"

## Pixels: how high a leap goes, how far forward it may come down, how far a dash gathers back
## and how far forward it streaks, how high a cast and a channel lift, a hop and a cheer rise.
const LEAP_HEIGHT: float = 12.0
const LEAP_FORWARD: float = 8.0
const DASH_BACK: float = 8.0
const DASH_FORWARD: float = 10.0
const CAST_LIFT: float = 4.0
const CHANNEL_LIFT: float = 6.0
const SPIN_HOP: float = 3.0
const HOP_HEIGHT: float = 5.0
const CHEER_HEIGHT: float = 6.0
const KNOCK_HEIGHT: float = 9.0
## How much a gathering body swells, a share of its size, how far it leans back, in radians, and
## from what share of its lead on it shudders.
const GATHER_SWELL: float = 0.14
const GATHER_LEAN: float = 0.09
const GATHER_SHUDDERS: float = 0.6
## The share of a lead spent on the strike itself at its end (a swing, a throw, a thrust).
const STRIKE_SHARE: float = 0.25
## Pixels from the feet to the toes and heels: a body turned lifts by this times the turn's sine,
## so leaning never puts a foot through the floor.
const FOOT_REACH: float = 8.0

## What the moves add to the pose now: the body's shift (x toward its facing), its turn, its scale
## (a multiplier) and each part's turn, in radians. Nothing (zero, one, empty) at rest.
var shift: Vector2 = Vector2.ZERO
var turn: float = 0.0
var scale: Vector2 = Vector2.ONE
var turns: Dictionary[StringName, float] = {}
## How many main moves have reached their blow, ever: a test sees a blow fall by this.
var impacts: int = 0
## How many cycles of a work pose have begun, ever (its first as it starts): a stroke each.
var cycles: int = 0
## Seconds [method land] last brought a blow forward (0 when the move reached its blow by itself):
## a move timed to its wind-up needs at most a tick of it.
var brought_forward: float = 0.0

var _main: Slot
var _over: Slot
## The main move whose blow fell last, for [method landed_move].
var _landed: StringName = &""


## One move playing: its name, its seconds so far, its lead and recovery, and the room it has.
class Slot:
	var move: StringName
	var time: float = 0.0
	var lead: float = 0.0
	var recover: float = 0.0
	var room: float = INF
	var landed: bool = false
	## Seconds a cycle of a work pose takes; 0 for a move with a blow.
	var loop: float = 0.0
	## Its `_pose_<move>` function, found once as it starts.
	var pose: Callable

	## How far through the lead it is, 0 to 1 (1 once the blow has fallen, or with no lead).
	func before() -> float:
		return clampf(time / lead, 0.0, 1.0) if lead > 0.0 else 1.0

	## How far through the recovery it is, 0 before the blow to 1 at its end.
	func after() -> float:
		if time < lead:
			return 0.0
		return clampf((time - lead) / recover, 0.0, 1.0) if recover > 0.0 else 1.0

	## True before the blow.
	func early() -> bool:
		return time < lead


## Starts [param move] with its blow [param lead] seconds from now, going at most [param room]
## pixels toward its target, its recovery shortened by [param pace] game seconds a second.
func play(
	move: StringName, lead: float, room: float, pace: float, ability: StringName = &""
) -> void:
	if LOOPS.has(move):
		_main = Slot.new()
		_main.move = move
		_main.pose = Callable(self, "_pose_" + String(move))
		_main.loop = LOOPS[move]
		_main.landed = true
		cycles += 1
		pose()
		return
	if not RECOVER.has(move):
		push_error("CharacterMoves: no move %s" % move)
		return
	var slot := Slot.new()
	slot.move = move
	# Keep the move's lead, interrupt rules and recovery even when the weapon
	# needs a different grip or the blow leaves in a different direction.
	match ability:
		&"longshot", &"skyward_volley":
			slot.pose = _bow_release
		&"ballad", &"bassline":
			slot.pose = _downbeat
		&"pinprick":
			slot.pose = _jab
		_:
			slot.pose = Callable(self, "_pose_" + String(move))
	slot.lead = maxf(lead, 0.0)
	slot.recover = RECOVER[move] / maxf(pace, 1.0)
	slot.room = maxf(room, 0.0)
	if slot.lead > 0.0:
		_main = slot
	else:
		slot.landed = true
		_over = slot
	pose()


## Brings the main move's blow forward to now, if it has not fallen yet: the simulation has
## just landed it (frames and ticks drift a little apart; a fight's last blow comes with its end).
func land() -> void:
	if _main == null or _main.landed:
		return
	brought_forward = _main.lead - _main.time
	_main.time = _main.lead
	_main.landed = true
	impacts += 1
	_landed = _main.move
	pose()


## Ends every move at once: nothing of any is left in the pose.
func stop() -> void:
	_main = null
	_over = null
	pose()


## Moves every move on by [param delta] seconds; one past its recovery ends.
func advance(delta: float) -> void:
	if _main != null and _main.loop > 0.0:
		var turned: int = floori(_main.time / _main.loop)
		_main.time += delta
		cycles += floori(_main.time / _main.loop) - turned
	elif _main != null:
		_main.time += delta
		if not _main.landed and _main.time >= _main.lead:
			_main.landed = true
			brought_forward = 0.0
			impacts += 1
			_landed = _main.move
		if _main.time >= _main.lead + _main.recover:
			_main = null
	if _over != null:
		_over.time += delta
		if _over.time >= _over.lead + _over.recover:
			_over = null
	pose()


## Works out what the moves add to the pose now, into [member shift], [member turn],
## [member scale] and [member turns].
func pose() -> void:
	shift = Vector2.ZERO
	turn = 0.0
	scale = Vector2.ONE
	turns.clear()
	if _main != null:
		_main.pose.call(_main)
	if _over != null:
		_over.pose.call(_over)
	if turn != 0.0:
		shift.y -= absf(sin(turn)) * FOOT_REACH


## The main move playing (an ability's, or a cheer), or &"" when none is.
func playing() -> StringName:
	return _main.move if _main != null else &""


## Every move playing: the main one first, then the one over it.
func names() -> Array[StringName]:
	var found: Array[StringName] = []
	for slot: Slot in [_main, _over]:
		if slot != null:
			found.append(slot.move)
	return found


## The main move whose blow fell most recently.
func landed_move() -> StringName:
	return _landed


## True while any move plays.
func is_moving() -> bool:
	return _main != null or _over != null


## True when the moves add nothing to the pose.
func at_rest() -> bool:
	return shift == Vector2.ZERO and turn == 0.0 and scale == Vector2.ONE and turns.is_empty()


# --- Moves ---------------------------------------------------------------------
# Each takes its slot and adds to the pose with _add. Angles: a part's turn below zero lifts the
# arm forward and up (a weapon held up turns back over the shoulder); above zero it chops forward
# and down. The body's x is toward its facing; y below zero is up.


## The bow stays level for Longshot and tilts skyward for the arcing volley.
func _bow_release(slot: Slot) -> void:
	var high: bool = slot.move == &"channel"
	var draw: float = smoothstep(0.0, 0.8, slot.before())
	var snap: float = smoothstep(0.87, 1.0, slot.before())
	var v: float = slot.after()
	var hold: float = 1.0 - smoothstep(0.18, 1.0, v)
	var pull: float = draw * (1.0 - snap)
	var kick: float = snap * (1.0 - smoothstep(0.0, 0.55, v))
	var up: float = draw * hold if high else 0.0
	_add_body(
		Vector2(-3.0 * pull - 1.5 * kick, -2.0 * up),
		-0.11 * pull - 0.14 * up,
		_squash(0.07 * pull - 0.05 * kick)
	)
	_add_turn(&"arm", -0.32 * pull - 0.75 * up + 0.16 * kick)
	_add_turn(&"weapon", 0.42 * pull - 0.35 * up - 0.29 * kick)
	_add_turn(&"head", 0.16 * pull - 0.18 * up)


## The wrist sweeps across the strings as the body comes down on the beat.
func _downbeat(slot: Slot) -> void:
	var weight: float = 1.0 if slot.move == &"heavy_swing" else 0.65
	var lift: float = sin(PI * slot.before())
	var beat: float = smoothstep(0.67, 1.0, slot.before()) * _envelope(slot, 0.08)
	var arm: float = beat - lift
	_add_body(
		Vector2(arm * weight, -lift * 4.0),
		arm * 0.14,
		_squash((beat * 0.18 - lift * 0.08) * weight)
	)
	_add_turn(&"arm", arm * weight)
	_add_turn(&"weapon", -0.55 * arm * weight)
	_add_turn(&"head", arm * 0.28)


## Draw the pin up, pitch forward and pull the hand clear of the doll.
func _jab(slot: Slot) -> void:
	var snap: float = smoothstep(0.7, 1.0, slot.before())
	var pull: float = _ease_out(slot.before()) * (1.0 - snap)
	var jab: float = snap * (1.0 - smoothstep(0.12, 0.85, slot.after()))
	_add_body(Vector2(2.0 * (jab - pull), 0), 0.16 * (jab - pull), _squash(0.1 * jab))
	_add_turn(&"arm", -1.35 * pull + 0.85 * jab)
	_add_turn(&"weapon", -0.55 * pull + 0.42 * jab)
	_add_turn(&"head", 0.2 * jab)


## Jumps in an arc and comes down on the blow, in front of its target.
func _pose_leap(slot: Slot) -> void:
	var forward: float = minf(slot.room, LEAP_FORWARD)
	if slot.early():
		var u: float = slot.before()
		if u < 0.3:
			var g: float = _ease_out(u / 0.3)
			_add(Vector2(-2.0 * g, 0.0), 0.0, _squash(0.15 * g), {&"arm": -0.6 * g})
			return
		var s: float = (u - 0.3) / 0.7
		var air: float = sin(PI * s)
		var chop: float = smoothstep(0.75, 1.0, s)
		_add(
			Vector2(lerpf(-2.0, forward, s), -LEAP_HEIGHT * air),
			0.15 * s,
			_stretch(0.14 * air),
			{
				&"arm": lerpf(-1.8, 1.2, chop),
				&"weapon": lerpf(-0.6, 0.3, chop),
				&"head": -0.15 * air
			}
		)
		return
	var v: float = slot.after()
	var k: float = 1.0 - smoothstep(0.0, 1.0, v)
	var landing: float = (1.0 - v) * (1.0 - v)
	_add(
		Vector2(forward * k, 0.0),
		0.15 * k,
		_squash(0.22 * landing),
		{&"arm": 1.2 * k, &"weapon": 0.3 * k}
	)


## Turns right round with the weapon out, a little off the floor.
func _pose_spin(slot: Slot) -> void:
	if slot.early():
		var u: float = slot.before()
		if u < 0.25:
			var g: float = _ease_out(u / 0.25)
			_add(Vector2.ZERO, -0.12 * g, _squash(0.1 * g), {&"arm": -0.6 * g})
			return
		var s: float = (u - 0.25) / 0.75
		_add(
			Vector2(0.0, -SPIN_HOP * sin(PI * s)),
			0.0,
			Vector2(cos(TAU * s), 1.0 + 0.06 * sin(PI * s)),
			{&"arm": -1.3, &"weapon": 0.4}
		)
		return
	var v: float = slot.after()
	var k: float = 1.0 - smoothstep(0.0, 1.0, v)
	_add(
		Vector2.ZERO,
		0.08 * k,
		_squash(0.14 * (1.0 - v) * (1.0 - v)),
		{&"arm": -1.3 * k, &"weapon": 0.4 * k}
	)


## Gathers back, then streaks to its target and back.
func _pose_dash(slot: Slot) -> void:
	var forward: float = minf(slot.room, DASH_FORWARD)
	if slot.early():
		var u: float = slot.before()
		if u < 0.55:
			var g: float = _ease_out(u / 0.55)
			_add(Vector2(-DASH_BACK * g, 0.0), -0.08 * g, _squash(0.13 * g), {&"arm": -1.0 * g})
			return
		var s: float = (u - 0.55) / 0.45
		var e: float = s * s
		var streak: float = 0.25 * sin(PI * s)
		_add(
			Vector2(lerpf(-DASH_BACK, forward, e), 0.0),
			0.2 * s,
			Vector2(1.0 + streak, 1.0 - 0.5 * streak),
			{&"arm": lerpf(-1.0, 1.1, e), &"weapon": 0.3 * e}
		)
		return
	var v: float = slot.after()
	var k: float = 1.0 - smoothstep(0.0, 1.0, v)
	_add(
		Vector2(forward * k, 0.0),
		0.2 * k,
		_squash(0.12 * (1.0 - v) * (1.0 - v)),
		{&"arm": 1.1 * k, &"weapon": 0.3 * k}
	)


## A long draw back over the whole wind-up, then a big follow-through, held.
func _pose_heavy_swing(slot: Slot) -> void:
	var step: float = minf(slot.room, 4.0)
	var drawn: Dictionary[StringName, float] = {&"arm": -2.0, &"weapon": -0.7, &"head": -0.2}
	var through: Dictionary[StringName, float] = {&"arm": 1.2, &"weapon": 0.3, &"head": 0.15}
	_strike(
		slot,
		Vector2(-3.0, 0.0),
		-0.15,
		_stretch(0.1),
		drawn,
		Vector2(step, 0.0),
		0.22,
		_squash(0.15),
		through,
		0.35
	)


## The arm back over the shoulder, then a whip forward that lets go.
func _pose_throw(slot: Slot) -> void:
	var drawn: Dictionary[StringName, float] = {&"arm": -2.2, &"weapon": -0.4, &"head": -0.1}
	var through: Dictionary[StringName, float] = {&"arm": 1.1, &"weapon": 0.2, &"head": 0.1}
	_strike(
		slot,
		Vector2(-2.0, 0.0),
		-0.12,
		_stretch(0.07),
		drawn,
		Vector2(minf(slot.room, 2.0), 0.0),
		0.15,
		_squash(0.08),
		through,
		0.2
	)


## Crouches behind the shield, holds, and stands.
func _pose_brace(slot: Slot) -> void:
	var k: float = _envelope(slot, 0.4)
	_add(
		Vector2(-1.5 * k, 0.0),
		0.1 * k,
		_squash(0.15 * k),
		{&"head": 0.25 * k, &"arm": 0.6 * k, &"weapon": -0.3 * k}
	)


## Rears back with its weapon up, then lunges into the shout, puffed up.
func _pose_shout(slot: Slot) -> void:
	var drawn: Dictionary[StringName, float] = {&"arm": -1.6, &"head": -0.4}
	var through: Dictionary[StringName, float] = {&"arm": -1.2, &"weapon": 0.4, &"head": 0.2}
	_strike(
		slot,
		Vector2(-1.5, -1.0),
		-0.2,
		_stretch(0.08),
		drawn,
		Vector2(1.0, 0.0),
		0.12,
		Vector2(1.18, 1.1),
		through,
		0.4
	)


## Staff raised, the body lifts a little off the floor; then a thrust as it lands.
func _pose_cast(slot: Slot) -> void:
	_lift_and_thrust(slot, CAST_LIFT, {&"arm": -1.6, &"weapon": 0.5}, 0.0)


## Arms up and held, lifted higher and trembling; then a thrust down as it lands.
func _pose_channel(slot: Slot) -> void:
	_lift_and_thrust(slot, CHANNEL_LIFT, {&"arm": -2.6, &"weapon": 1.0, &"head": -0.3}, 0.6)


## Head bowed, then arms raised, lifted a little; held, then lowered.
func _pose_prayer(slot: Slot) -> void:
	var bowed: Dictionary[StringName, float] = {&"head": 0.5, &"arm": 0.5}
	var raised: Dictionary[StringName, float] = {&"head": -0.35, &"arm": -2.4, &"weapon": 0.7}
	if slot.early():
		var u: float = slot.before()
		var bow: float = _ease_out(minf(u / 0.45, 1.0))
		var lift: float = smoothstep(0.5, 1.0, u)
		var parts: Dictionary[StringName, float] = {}
		for key: StringName in [&"head", &"arm", &"weapon"]:
			parts[key] = lerpf(_part(bowed, key) * bow, _part(raised, key), lift)
		_add(
			Vector2(0.0, -3.0 * lift),
			lerpf(0.12 * bow, -0.05, lift),
			_squash(lerpf(0.06 * bow, -0.08, lift)),
			parts
		)
		return
	var k: float = _envelope(slot, 0.3)
	_add(Vector2(0.0, -3.0 * k), -0.05 * k, _stretch(0.08 * k), _times(raised, k))


## A short hop and a flick of the weapon, over whatever the character is doing.
func _pose_flourish(slot: Slot) -> void:
	var v: float = slot.after() if not slot.early() else 0.0
	var air: float = sin(PI * v)
	_add(
		Vector2(0.0, -HOP_HEIGHT * air),
		0.0,
		_bounce(v),
		{&"weapon": -0.8 * air, &"head": -0.1 * air}
	)


## A small hop of joy: a kill, a crit.
func _pose_hop(slot: Slot) -> void:
	var v: float = slot.after()
	_add(Vector2(0.0, -HOP_HEIGHT * sin(PI * v)), 0.0, _bounce(v), {})


## Swells and leans back over its lead, shuddering toward the end, and pitches forward on the blow.
func _pose_gather(slot: Slot) -> void:
	if slot.early():
		var u: float = slot.before()
		var k: float = 0.35 * _ease_out(u * 3.0) + 0.65 * u * u
		var shudder: float = 0.0
		if u > GATHER_SHUDDERS:
			shudder = signf(sin(slot.time * 70.0)) * (0.5 if u < 0.85 else 1.0)
		_add_body(Vector2(shudder, 0.0), -GATHER_LEAN * k, Vector2.ONE * (1.0 + GATHER_SWELL * k))
		return
	var left: float = 1.0 - smoothstep(0.0, 1.0, slot.after())
	_add_body(Vector2(3.0 * left, 0.0), 0.08 * left, _squash(0.16 * left))


## Thrown up off the floor, tipped back, and down again with a squash.
func _pose_knock(slot: Slot) -> void:
	var v: float = slot.after()
	var air: float = sin(PI * minf(v / 0.8, 1.0))
	_add_body(Vector2(-2.0 * air, -KNOCK_HEIGHT * air), -0.22 * air, _bounce(v))


## After a fight won: still until its turn (its lead), then a hop with the weapon raised.
func _pose_cheer(slot: Slot) -> void:
	if slot.early():
		return
	var v: float = slot.after()
	var air: float = sin(PI * v)
	var up: float = sin(PI * minf(v * 1.4, 1.0))
	_add(
		Vector2(0.0, -CHEER_HEIGHT * air),
		0.0,
		_bounce(v),
		{&"arm": -2.2 * up, &"weapon": 0.6 * up, &"head": -0.2 * up}
	)


## Down on one knee at the prop, head bowed, the hands working quickly at it.
func _pose_kneel_work(slot: Slot) -> void:
	var k: float = _loop_in(slot)
	var fiddle: float = sin(TAU * 2.0 * _loop_phase(slot))
	_add_body(Vector2(1.0 * k, 0.0), 0.06 * k, Vector2(1.0 + 0.08 * k, 1.0 - KNEEL_DROP * k))
	_add_turn(&"head", (0.4 + 0.06 * fiddle) * k)
	_add_turn(&"arm", (0.75 + 0.35 * fiddle) * k)
	_add_turn(&"weapon", -0.5 * k)


## A shoulder into the prop: a shove early in each cycle, a recoil, and the lean building again.
func _pose_push(slot: Slot) -> void:
	var k: float = _loop_in(slot)
	var p: float = _loop_phase(slot)
	var shove: float = _ease_out(p / 0.2) * (1.0 - smoothstep(0.2, 0.75, p))
	_add_body(
		Vector2((1.0 + 2.0 * shove) * k, 0.0),
		(0.14 + 0.12 * shove) * k,
		Vector2.ONE.lerp(_squash(0.08), shove * k)
	)
	_add_turn(&"arm", (-0.5 - 0.3 * shove) * k)
	_add_turn(&"head", (0.15 + 0.1 * shove) * k)
	_add_turn(&"weapon", 0.4 * k)


## Upright, one hand raised toward the prop, swaying slowly over two cycles.
func _pose_read(slot: Slot) -> void:
	var k: float = _loop_in(slot)
	var sway: float = sin(PI * slot.time / slot.loop)
	var hand: float = sin(TAU * _loop_phase(slot))
	_add_body(Vector2.ZERO, 0.03 * sway * k, Vector2.ONE)
	_add_turn(&"arm", (-1.3 + 0.12 * hand) * k)
	_add_turn(&"head", (-0.15 + 0.05 * sway) * k)
	_add_turn(&"weapon", 0.4 * k)


## Kneeling, leaning in over the one tended, the hands moving gently.
func _pose_tend(slot: Slot) -> void:
	var k: float = _loop_in(slot)
	var hands: float = sin(TAU * 2.0 * _loop_phase(slot))
	_add_body(Vector2(1.5 * k, 0.0), 0.16 * k, Vector2(1.0 + 0.06 * k, 1.0 - KNEEL_DROP * k))
	_add_turn(&"head", 0.45 * k)
	_add_turn(&"arm", (0.5 + 0.4 * hands) * k)
	_add_turn(&"weapon", 0.6 * k)


# --- Shapes shared by moves --------------------------------------------------


## How far into its cycle a work pose is, 0 to 1.
static func _loop_phase(slot: Slot) -> float:
	return fposmod(slot.time, slot.loop) / slot.loop


## How strongly a work pose shows: easing in from rest over LOOP_EASE_IN, then whole.
static func _loop_in(slot: Slot) -> float:
	return _ease_out(slot.time / LOOP_EASE_IN)


## A strike: from rest to the drawn pose over the lead, to the follow-through in its last
## [constant STRIKE_SHARE], held for [param hold] of the recovery and settled back after.
func _strike(
	slot: Slot,
	back: Vector2,
	back_turn: float,
	back_scale: Vector2,
	drawn: Dictionary[StringName, float],
	forward: Vector2,
	forward_turn: float,
	forward_scale: Vector2,
	through: Dictionary[StringName, float],
	hold: float
) -> void:
	if slot.early():
		var u: float = slot.before()
		var g: float = _ease_out(minf(u / (1.0 - STRIKE_SHARE), 1.0))
		var s: float = smoothstep(1.0 - STRIKE_SHARE, 1.0, u)
		var parts: Dictionary[StringName, float] = {}
		for key: StringName in _keys(drawn, through):
			var sweep: float = s * s if key == &"weapon" else s
			parts[key] = lerpf(_part(drawn, key) * g, _part(through, key), sweep)
		_add(
			(back * g).lerp(forward, s),
			lerpf(back_turn * g, forward_turn, s),
			Vector2.ONE.lerp(back_scale, g).lerp(forward_scale, s),
			parts
		)
		return
	var k: float = _envelope(slot, hold)
	var follow: float = sin(PI * minf(slot.after() / hold, 1.0))
	_add(forward * k, forward_turn * k, Vector2.ONE.lerp(forward_scale, k), _times(through, k))
	_add_turn(&"weapon", 0.3 * follow)
	_add_turn(&"head", -0.1 * follow)


## A spell: lifting [param lift] pixels with the arms as [param raised] over the lead (trembling by
## [param tremble] pixels), then a thrust forward that lands on the blow, and a settle.
func _lift_and_thrust(
	slot: Slot, lift: float, raised: Dictionary[StringName, float], tremble: float
) -> void:
	var thrust: Dictionary[StringName, float] = {&"arm": 0.9, &"weapon": 0.2, &"head": 0.1}
	if slot.early():
		var u: float = slot.before()
		var g: float = _ease_out(minf(u / (1.0 - STRIKE_SHARE), 1.0))
		var s: float = maxf(u - (1.0 - STRIKE_SHARE), 0.0) / STRIKE_SHARE
		var shake: float = tremble * g * sin(slot.time * TAU * 11.0) * (1.0 - s)
		var parts: Dictionary[StringName, float] = {}
		for key: StringName in _keys(raised, thrust):
			parts[key] = lerpf(_part(raised, key) * g, _part(thrust, key), _ease_out(s))
		_add(
			Vector2(1.5 * s + shake, -lift * g * (1.0 - s * s)),
			0.08 * s,
			Vector2.ONE.lerp(_stretch(0.08), g * (1.0 - s)),
			parts
		)
		return
	var v: float = slot.after()
	var k: float = 1.0 - smoothstep(0.0, 1.0, v)
	_add(Vector2(1.5 * k, 0.0), 0.08 * k, _squash(0.15 * (1.0 - v) * (1.0 - v)), _times(thrust, k))


## How strongly a held pose shows after the blow: whole until [param hold] of the recovery, then
## easing to nothing. With no lead the pose comes in over the first quarter first.
func _envelope(slot: Slot, hold: float) -> float:
	if slot.early():
		return _ease_out(slot.before())
	var v: float = slot.after()
	var rise: float = 1.0
	if slot.lead <= 0.0:
		rise = _ease_out(minf(v / 0.25, 1.0))
	if v < hold:
		return rise
	return rise * (1.0 - smoothstep(0.0, 1.0, (v - hold) / (1.0 - hold)))


## A hop's shape at [param v] of it: stretched going up, squashed as it lands.
static func _bounce(v: float) -> Vector2:
	if v > 0.8:
		return _squash(0.12 * sin(PI * (v - 0.8) / 0.2))
	return _stretch(0.1 * sin(PI * v / 0.8))


## Shorter and wider by [param amount] (a share of its size).
static func _squash(amount: float) -> Vector2:
	return Vector2(1.0 + amount, 1.0 - amount)


## Taller and narrower by [param amount].
static func _stretch(amount: float) -> Vector2:
	return Vector2(1.0 - 0.6 * amount, 1.0 + amount)


static func _ease_out(u: float) -> float:
	var clamped: float = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - clamped) * (1.0 - clamped)


static func _part(parts: Dictionary[StringName, float], key: StringName) -> float:
	return parts[key] if parts.has(key) else 0.0


static func _times(parts: Dictionary[StringName, float], k: float) -> Dictionary[StringName, float]:
	var scaled: Dictionary[StringName, float] = {}
	for key: StringName in parts:
		scaled[key] = parts[key] * k
	return scaled


static func _keys(
	a: Dictionary[StringName, float], b: Dictionary[StringName, float]
) -> Array[StringName]:
	var keys: Array[StringName] = []
	for key: StringName in a.keys() + b.keys():
		if not keys.has(key):
			keys.append(key)
	return keys


func _add(
	by: Vector2, radians: float, times: Vector2, parts: Dictionary[StringName, float]
) -> void:
	_add_body(by, radians, times)
	for key: StringName in parts:
		_add_turn(key, parts[key])


## Adds to the body's shift, turn and scale, building nothing: what a work pose calls each frame.
func _add_body(by: Vector2, radians: float, times: Vector2) -> void:
	shift += by
	turn += radians
	scale *= times


## Adds [param radians] to part [param key]'s turn; nothing for none.
func _add_turn(key: StringName, radians: float) -> void:
	if radians != 0.0:
		turns[key] = _part(turns, key) + radians
