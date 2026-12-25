class_name TinkerScan
extends TinkerLook
## Scan Beam. At the use a small drone shape (a dark box with a hot eye, drawn here: the Tinker's
## own drone stays where it is) hovers over the target, a thin beam sweeping from it back and
## forth across the target, brackets at the target's four corners, and a progress bar under the
## floor below the target fills from the use to the ability's later landing, the heavy shot
## ("scan"). At that landing the scan lands: the bar flashes white, a thick straight streak
## strikes the target from the drone shape and ones and zeros scatter. The drone shape and the
## brackets stay until the last landing the Tinker holds; the scan goes with its target, the shot
## and the bar's flash of a landing that killed it playing out over where it stood.
##
## Lock On strikes a second thick streak at its landing. Wide Scan brackets every other fighter it
## marked within its radius. Overload opens a square burst across its radius at its landing.
## Readout raises a small bar of ones and zeros over each ally it reaches ("readout"). Weak Point
## splits and lowers the scanner stripe on the weakened fighter.
##
## The scan waits on the fight; a streak begun, a burst and a readout play out.


## What a scan keeps: the seconds from the use to the heavy shot, the act's age at that shot and
## at Lock On's (-INF for none), and the other fighters Wide Scan marked.
class Scan:
	extends TinkerLook.Kept
	var fill: float = 1.0
	var shot: float = -INF
	var locked: float = -INF
	var marked := PackedInt32Array()
	var weak: bool = false
	var reload: bool = false


## The allies a readout rises over, and the ones and zeros of each one's bar.
class Readout:
	extends TinkerLook.Kept
	var over := PackedInt32Array()
	var ones := PackedByteArray()


const ID: StringName = &"scan_beam"
## The drone shape: pixels over the target's head it hovers, and its bob in pixels.
const HOVER: float = 9.0
const BOB: float = 1.5
## The beam: its sweep's pixels either side of the target, and its pace (radians a second).
const SWEEP: float = 8.0
const SWEEP_PACE: float = 8.8
## The bar: pixels from its middle to its ends, its rows under the floor, the seconds it flashes
## white after the shot.
const BAR_HALF: int = 9
const BAR_BELOW: int = 3
const BAR_FLASH: float = 0.3
## Brackets: their arms, and pixels from a fighter's middle to their sides.
const ARM: int = 3
const BRACKET_WIDE: int = 9
## A shot's thick streak: its seconds white and three pixels across, then hot and two.
const SHOT_WHITE: float = 0.06
const SHOT_LIFE: float = 0.16
## Ones and zeros scattered at the shot.
const BITS: int = 10
## Readout: its seconds, the pixels it rises, its digits and the pixels over a fighter's head.
const READOUT_LIFE: float = 0.9
const READOUT_RISE: float = 8.0
const READOUT_DIGITS: int = 3
const READOUT_OVER: float = 6.0
## Tiles: the least reach a burst is drawn across.
const NEAR_TILE: float = 0.5


func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.standing(event.target_id):
		var fly := drawer.begin(&"dispatch", event, ability.windup)
		fly.from = TinkerDrawer.on_figure(fly.from, TinkerDrawer.DRONE, fly.facing)
		fly.at = drawer.head_of(fly.target) + Vector2.UP * HOVER


func used(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.world().character(event.target_id) == null:
		return
	var act: ClassDrawer.Act = drawer.begin(&"scan", event, INF)
	act.end_tick = TinkerLook.last_of(ability, event.tick) + PAST_LAST
	var scan := Scan.new()
	scan.reload = DrawerEffects.added_by(ability, &"lock_on") != null
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.DAMAGE and effect.delay > 0.0:
			scan.fill = effect.delay  # its own heavy shot comes first
			break
	drawer.keep(act, scan)


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	var scan_act: ClassDrawer.Act = drawer.find_of(&"scan", event.source_id, ID)
	match augment:
		&"overload":
			var centre: Vector2 = round_target(scan_act, event)
			var half: float = maxf(event.radius, NEAR_TILE) * World.TILE
			open_square(burst_at(event, centre), centre, half, BITS)
		&"readout":
			var act: ClassDrawer.Act = drawer.begin(&"readout", event, READOUT_LIFE)
			var readout := Readout.new()
			var rng: RandomNumberGenerator = drawer.rng()
			for i: int in drawer.reached_count():
				var id: int = drawer.reached(i)
				if drawer.standing(id):
					readout.over.append(id)
					for k: int in READOUT_DIGITS:
						readout.ones.append(rng.randi() % 2)
			drawer.keep(act, readout)
	var scan: Scan = drawer.shape_of(scan_act) as Scan if scan_act != null else null
	if scan == null:
		return
	match augment:
		ID:
			scan.shot = scan_act.age
			scan.busy = maxf(scan.busy, scan_act.age + SHOT_LIFE)
			flare_for(scan_act, scan, event, BAR_FLASH)
			var centre: Vector2 = drawer.middle_of(scan_act.target)
			var scatter: ClassDrawer.Act = burst_at(event, centre)
			var bits: TinkerBurst = drawer.shape_of(scatter) as TinkerBurst
			if bits != null:
				bits.bits(drawer.rng(), centre, scatter.age, BITS)
				scatter.life = maxf(scatter.life, bits.ends())
			drawer.shower(centre, BITS >> 1, 0.0, tone())
		&"lock_on":
			scan.locked = scan_act.age
			scan.busy = maxf(scan.busy, scan_act.age + SHOT_LIFE)
	seen_last(scan_act, event)


## Wide Scan marked another fighter at the use: brackets round it too.
func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find_of(&"scan", event.source_id, ID)
	var scan: Scan = drawer.shape_of(act) as Scan if act != null else null
	if scan == null:
		return
	if event.status == AbilityEffect.Status.WEAKENED and event.target_id == act.target:
		scan.weak = true
	if (
		event.status != AbilityEffect.Status.MARKED
		or event.target_id == act.target
		or scan.marked.has(event.target_id)
	):
		return
	if event.target_id >= Expedition.FIRST_MONSTER_ID and drawer.standing(event.target_id):
		scan.marked.append(event.target_id)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"scan" and act.end_tick >= 0 and not drawer.standing(act.target):
		target_gone(act)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"dispatch":
			var t := DrawerMath.ease_out(act.age / act.life)
			var eye := act.from.lerp(act.at, t) + Vector2.UP * sin(t * PI) * 14.0
			drawer.px_rect(Rect2i(roundi(eye.x) - 3, roundi(eye.y) - 1, 7, 3), tone().dim)
			drawer.px(eye, tone().hot)
			_rotors(eye, act.age)
		&"scan":
			_draw_scan(act)
		&"readout":
			_draw_readout(act)
		_:
			super(act)


## The drone shape over the target (over where it last stood, once it has died): where its eye is.
func eye_of(act: ClassDrawer.Act) -> Vector2:
	if not drawer.knows(act.target):
		return act.at
	var middle: Vector2 = drawer.middle_of(act.target)
	var over: float = drawer.height_of(act.target) * (1.0 - CombatEffects.IMPACT_HEIGHT) + HOVER
	var bob: float = roundf(sin(act.age * 3.2) * BOB)
	return Vector2(roundf(middle.x), middle.y - roundf(over) + bob)


func _draw_scan(act: ClassDrawer.Act) -> void:
	var scan: Scan = drawer.shape_of(act) as Scan
	if scan == null:
		return
	var target: CharacterSprite = drawer.world().character(act.target)
	if target == null:
		return
	var standing: bool = not target.is_dead()
	var eye: Vector2 = eye_of(act)
	var feet_y: float = drawer.floor_row() - 1.0
	var x: float = roundf(eye.x)
	_rotors(eye, act.age)
	if scan.shot < 0.0 and standing:
		var end := Vector2(roundf(x + sin(act.age * SWEEP_PACE) * SWEEP), feet_y)
		TinkerPaint.line(drawer, eye + Vector2(0, 2), end, tone().hot)
		drawer.px_rect(Rect2i(roundi(end.x) - 2, roundi(feet_y), 5, 1), tone().hot)
	drawer.px_rect(Rect2i(roundi(eye.x) - 3, roundi(eye.y) - 1, 7, 3), tone().dim)
	drawer.px_rect(Rect2i(roundi(eye.x) - 2, roundi(eye.y) - 2, 5, 1), tone().dim)
	drawer.px_rect(Rect2i(roundi(eye.x), roundi(eye.y), 1, 1), tone().hot)
	if standing:
		_brackets(act.target, tone().colour)
		for id: int in scan.marked:
			if drawer.standing(id):
				_brackets(id, tone().dim)
	_draw_bar(act, scan, x)
	var middle: Vector2 = drawer.middle_of(act.target)
	if scan.weak and standing:
		var fall := DrawerMath.ease_out(act.age / scan.fill)
		for side: float in [-1.0, 1.0]:
			var edge := middle + Vector2(side * 8, -3 + 4 * fall)
			var split := middle + Vector2(side * (1 + 3 * fall), 6 * fall)
			TinkerPaint.line(drawer, edge, split, tone().colour, 2)
			drawer.px(split, tone().hot)
	if scan.reload and scan.shot >= 0.0 and scan.locked < 0.0:
		var lock := 10 - roundi(6 * DrawerMath.ease_out((act.age - scan.shot) * 2.0))
		TinkerPaint.outline(drawer, TinkerPaint.square(middle, lock), tone().hot, 3)
	_draw_shot(eye + Vector2(0, 2), middle, act.age - scan.shot)
	_draw_shot(eye + Vector2(0, 2), middle, act.age - scan.locked)


## A thick straight streak from [param from] to [param to], [param age] seconds after its shot.
func _draw_shot(from: Vector2, to: Vector2, age: float) -> void:
	if age < SHOT_WHITE:
		TinkerPaint.line(drawer, from, to, Color.WHITE, 3)
	elif age < SHOT_LIFE:
		TinkerPaint.line(drawer, from, to, tone().hot, 2)


## The bar under the floor below [param x]: a dim frame, filled hot from the use toward the heavy
## shot, white and blinking as the shot lands, then gone.
func _draw_bar(act: ClassDrawer.Act, scan: Scan, x: float) -> void:
	var done: bool = scan.shot >= 0.0
	if done and act.age - scan.shot >= BAR_FLASH:
		return
	if done and int((act.age - scan.shot) * 20.0) % 2 == 1:
		return
	var left: int = roundi(x) - BAR_HALF
	var top: int = roundi(drawer.floor_row()) + BAR_BELOW
	var frame: Color = Color.WHITE if done else tone().dim
	var wide: int = BAR_HALF * 2 + 1
	drawer.px_rect(Rect2i(left, top, wide, 1), frame)
	drawer.px_rect(Rect2i(left, top + 2, wide, 1), frame)
	drawer.px_rect(Rect2i(left, top + 1, 1, 1), frame)
	drawer.px_rect(Rect2i(left + wide - 1, top + 1, 1, 1), frame)
	var inner: int = wide - 2
	var filled: int = inner if done else mini(floori(inner * act.age / scan.fill), inner - 1)
	drawer.px_rect(Rect2i(left + 1, top + 1, filled, 1), Color.WHITE if done else tone().hot)


## Four corner brackets at the corners of fighter [param id]'s picture, in [param colour].
func _brackets(id: int, colour: Color) -> void:
	TinkerPaint.outline(drawer, drawer.box_of(id, BRACKET_WIDE), colour, ARM)


## Over each ally a readout reached, a small bar of ones and zeros rising, blinking out at the
## end.
func _draw_readout(act: ClassDrawer.Act) -> void:
	var readout: Readout = drawer.shape_of(act) as Readout
	if readout == null:
		return
	var share: float = act.age / READOUT_LIFE
	if share > 0.75 and int(act.age * 18.0) % 2 == 1:
		return
	var rise: float = roundf(READOUT_RISE * share)
	for k: int in readout.over.size():
		var id: int = readout.over[k]
		var sprite: CharacterSprite = drawer.world().character(id)
		if sprite == null or sprite.is_dead():
			continue
		var top: float = readout_top(id, rise)
		var left: float = sprite.position.x - READOUT_DIGITS * 2.0
		for side: float in [-1.0, 1.0]:
			var point := Vector2(sprite.position.x, top - 3)
			TinkerPaint.line(drawer, point, point + Vector2(side * 5, 2), tone().colour)
		for i: int in READOUT_DIGITS:
			var one: bool = readout.ones[k * READOUT_DIGITS + i] == 1
			var colour: Color = tone().hot if i == 1 else tone().colour
			TinkerPaint.digit(drawer, Vector2(left + i * 4.0, top), one, colour)


## The top of the readout over ally [param id], risen [param rise] pixels: over its head, hat and
## all.
func readout_top(id: int, rise: float) -> float:
	return drawer.head_of(id).y - READOUT_OVER - rise


func _rotors(eye: Vector2, age: float) -> void:
	for side: float in [-1.0, 1.0]:
		var span := 6.0 + roundf(sin(age * 44.0) * 2.0)
		TinkerPaint.line(
			drawer, eye + Vector2(side * 3, -2), eye + Vector2(side * span, -2), tone().colour
		)
