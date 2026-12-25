class_name RogueStep
extends RogueLook
## Shadowstep. At the use the Rogue goes up in smoke, a dozen dim puffs rising where it stands; a
## red streak runs along the floor from it to just behind the target, the far side from the Rogue,
## and smoke rises there ("step"). At the stab a dim shape of the Rogue stands in that smoke for a
## moment, a black slash with a hot edge crosses the target from behind (none if the fight is
## crowded as it lands, [method RogueLook.held_back]), a short hot line enters it and drops spray
## out of its front ("stab"). The Rogue's figure is not moved or hidden.
##
## Cull lands as a second, longer stab line, white-hot if the target died of it. Twist the Knife
## turns the line a quarter and sprays drops again. Smoke Bomb spreads smoke low across its
## radius round the target, hanging [constant BOMB_LIFE] ("haze"). With Slip Away thin smoke
## trails off the Rogue for as long as its dodge lasts ("trail").
##
## Smoke Bomb's smoke and the trail wait on the fight; the step and the stab play out.


## The smoke and the streak of one step.
class Smoke:
	extends RefCounted
	## Each puff's start (x, y), rise in pixels a second, and the act's age it starts at.
	var puffs := PackedVector4Array()
	var weakened := PackedInt32Array()
	## Each puff's seconds.
	var lives := PackedFloat32Array()
	## The streak's start and end on the floor (x).
	var streak_from: float = 0.0
	var streak_to: float = 0.0


## The lines of one stab.
class Stab:
	extends BlackLanding
	## The act's age at Cull's line (-1 for none), and whether the target died of it.
	var culled: float = -1.0
	var white: bool = false
	var first_damage: int = 0
	var heavy: bool = false
	## The act's age as the knife turned (-1 for not yet).
	var turned: float = -1.0
	var bleeding: bool = false
	## True for the ability's own stab, which the dim shape and the slash come with: a knife turned
	## in a target whose stab is gone brings neither.
	var own: bool = false
	## Where the dim shape stands (x), on the floor.
	var shade_x: float = 0.0


const ID: StringName = &"shadowstep"
## Puffs at the Rogue, and behind the target; their longest seconds; the share of those they are
## the class colour before going dim; how far they spread.
const PUFFS_HERE: int = 12
const PUFFS_THERE: int = 8
const PUFF_LIFE: float = 0.9
const PUFF_RED: float = 0.25
const PUFF_SPREAD: float = 6.0
## Pixels behind the target the streak ends; seconds its head takes to get there; seconds it
## goes out over, pixel by pixel; the length of its hot head.
const BEHIND: float = 12.0
const STREAK_RUN: float = 0.1
const STREAK_LIFE: float = 0.45
const STREAK_HEAD: float = 6.0
## A stab line: its length from behind, how far it comes out in front, its seconds and those
## white; Cull's line's length; drops sprayed.
const STAB_FROM: float = 11.0
const STAB_THROUGH: float = 2.0
const STAB_LIFE: float = 0.35
const STAB_WHITE: float = 0.06
const CULL_FROM: float = 17.0
const STAB_SPRAY: int = 8
## The slash: where it starts, behind the target's middle, and ends, before it (x toward the far
## side); its bow and half depth in pixels; seconds to cross, those it is whole to, and its seconds.
const SLASH_FROM: Vector2 = Vector2(15, -11)
const SLASH_TO: Vector2 = Vector2(-13, 7)
const SLASH_BOW: float = 3.0
const SLASH_DEEP: float = 2.2
const SLASH_RUN: float = 0.09
const SLASH_WHOLE: float = 0.17
const SLASH_LIFE: float = 0.3
## The dim shape: its seconds, those it is whole for, the rows from its feet that are left thin,
## and its rows from the top, facing left, the [code]o[/code] its eyes.
const SHADE_LIFE: float = 0.32
const SHADE_WHOLE: float = 0.18
const SHADE_SOLID: int = 10
const SHADE: Array[String] = [
	"....#.......#....",
	"....##.....##....",
	".....##...##.....",
	".....#######.....",
	"....#########....",
	"....#########....",
	"....#oo#oo###....",
	"....#########....",
	".....#######.....",
	"......#####......",
	"#....########....",
	".##.##########...",
	"..#############..",
	"...##..########..",
	".......#######...",
	"......########...",
	"......#########..",
	"......#########..",
	"......##########.",
	".....#####.#####.",
	".....####..#####.",
	".....####...####.",
	".....###....###..",
	".....###....###..",
	".....###....###..",
	"....####...####..",
]
## Twist the Knife: seconds to turn, and the line's seconds after.
const TURN: float = 0.08
const TWIST_LIFE: float = 0.35
## Smoke Bomb: its seconds, puffs, and their height over the floor.
const BOMB_LIFE: float = 1.5
const BOMB_PUFFS: int = 14
const BOMB_LOW: float = 7.0
## Slip Away: its wisps, their seconds round, their rise and drift behind the Rogue.
const WISPS: int = 6
const WISP_ROUND: float = 0.7
const WISP_RISE: float = 16.0
const WISP_DRIFT: float = 7.0

## The dim shape's runs, worked out once: each a row up from the feet, its first pixel from the
## middle and its length; and those of its eyes.
var _shade: Array[Vector3i] = []
var _shade_eyes: Array[Vector3i] = []


func _init(by: RogueDrawer) -> void:
	super(by)
	for row: int in SHADE.size():
		_shade_runs(row, "#", _shade)
		_shade_runs(row, "o", _shade_eyes)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var target: CharacterSprite = drawer.world().character(event.target_id)
	if target == null:
		return
	var step: ClassDrawer.Act = drawer.begin(&"step", event, STREAK_RUN + PUFF_LIFE)
	var smoke := Smoke.new()
	smoke.streak_from = step.from.x
	smoke.streak_to = roundf(target.position.x + step.facing * BEHIND)
	var tall: float = drawer.height_of(event.source_id)
	_puffs(smoke, PUFFS_HERE, step.from.x, tall, 0.0)
	_puffs(smoke, PUFFS_THERE, smoke.streak_to, drawer.height_of(event.target_id), STREAK_RUN)
	drawer.keep(step, smoke)
	var dodge: AbilityEffect = DrawerEffects.added_by(ability, &"slip_away")
	if dodge != null:
		var trail: ClassDrawer.Act = drawer.begin(&"trail", event, INF)
		trail.end_tick = event.tick + Combatant.seconds_to_ticks(dodge.seconds)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		ID:
			if effect.does == AbilityEffect.Does.DAMAGE:
				var stab: ClassDrawer.Act = _stab(event, drawer.reached(0))
				if stab != null:
					var lines: Stab = drawer.shape_of(stab) as Stab
					lines.own = true
					lines.first_damage = drawer._book.reached_event(0).amount
		&"throat_cut":
			var stab: ClassDrawer.Act = drawer.find(&"stab", event.source_id)
			if stab != null and stab.target == drawer.reached(0):
				var lines: Stab = drawer.shape_of(stab) as Stab
				lines.bleeding = true
				stab.life = maxf(stab.life, 0.65)
		&"cull":
			var stab: ClassDrawer.Act = _stab(event, drawer.reached(0))
			var lines: Stab = drawer.shape_of(stab) as Stab if stab != null else null
			if lines != null:
				lines.culled = stab.age
				lines.white = drawer.reached_felled(0)
				# A low-health Cull can exceed the opening strike. Weight the blade
				# by the blows that landed, including any shield absorption.
				lines.heavy = drawer._book.reached_event(0).amount > lines.first_damage
		&"twist_the_knife":
			var stab: ClassDrawer.Act = drawer.find(&"stab", event.source_id)
			var first: int = drawer.reached(0)
			if stab == null or stab.target != first:
				stab = _stab(event, first)
			var lines: Stab = drawer.shape_of(stab) as Stab if stab != null else null
			if lines != null:
				lines.turned = stab.age
				stab.life = maxf(stab.life, stab.age + TURN + TWIST_LIFE)
				drawer.spray(stab.at, STAB_SPRAY, -stab.facing, tone())
		&"smoke_bomb":
			var haze: ClassDrawer.Act = drawer.begin(&"haze", event, BOMB_LIFE)
			haze.reach = maxf(event.radius, 0.5) * World.TILE
			var smoke := Smoke.new()
			var rng: RandomNumberGenerator = drawer.rng()
			for i: int in drawer.reached_count():
				smoke.weakened.append(drawer.reached(i))
			for i: int in BOMB_PUFFS:
				var x: float = haze.at.x + rng.randf_range(-haze.reach, haze.reach)
				var y: float = haze.at.y - rng.randf_range(2.0, BOMB_LOW)
				smoke.puffs.append(Vector4(x, y, rng.randf_range(-3.0, 3.0), 0.0))
				smoke.lives.append(BOMB_LIFE * rng.randf_range(0.8, 1.0))
			drawer.keep(haze, smoke)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"trail":
		var user: CharacterSprite = drawer.world().character(act.source)
		if user == null or user.is_dead():
			act.end_tick = -1
			act.life = act.age
			return
		act.from = user.position


## Smoke Bomb's hanging smoke and the trail end with the fight.
func ending(act: ClassDrawer.Act) -> void:
	if act.look == &"haze" or act.look == &"trail":
		act.end_tick = 0


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"step":
			var smoke: Smoke = drawer.shape_of(act) as Smoke
			if smoke != null:
				_draw_streak(act, smoke)
				_draw_puffs(act, smoke, true)
				if act.age > STREAK_RUN and act.age < 0.75:
					var back := Vector2(smoke.streak_to, act.at.y - 17)
					if drawer.standing(act.target):
						back = drawer.middle_of(act.target) + Vector2(BEHIND * act.facing, -5)
					for i: int in 3:
						var hood := back + Vector2(i * 2 * act.facing, i * 3 - 3)
						drawer.px_line(hood, hood + Vector2(-8 * act.facing, i), tone().dim)
					drawer.px_line(back, back - Vector2(3 * act.facing, 1), tone().hot)
		&"stab":
			var lines: Stab = drawer.shape_of(act) as Stab
			if lines != null and lines.own:
				_draw_shade(act, lines)
				if act.age < SLASH_LIFE and not held_back(lines):
					_draw_slash(act)
			_draw_stab(act)
		&"haze":
			var smoke: Smoke = drawer.shape_of(act) as Smoke
			if smoke != null and (act.life - act.age > 0.2 or not DrawerMath.blinked(act.age)):
				_draw_puffs(act, smoke, false)
				for id: int in smoke.weakened:
					if drawer.standing(id):
						var at: Vector2 = drawer.middle_of(id) + Vector2(0, 4 * act.age)
						var edge: Color = tone().colour if act.age < 0.8 else tone().dim
						drawer.px_line(at, at + Vector2(-3, 4), edge)
						drawer.px_line(at + Vector2(-3, 0), at + Vector2(0, 3), edge)
						drawer.px_line(at + Vector2(1, -2), at + Vector2(4, -4), edge)
		&"trail":
			_draw_trail(act)


## [param count] puffs of [param smoke] about [param x], up a fighter [param tall] high, from the
## act's age [param since].
func _puffs(smoke: Smoke, count: int, x: float, tall: float, since: float) -> void:
	var rng: RandomNumberGenerator = drawer.rng()
	var floor_y: float = drawer.floor_row()
	for i: int in count:
		var at := Vector2(
			x + rng.randf_range(-PUFF_SPREAD, PUFF_SPREAD),
			floor_y - 3.0 - rng.randf_range(0.0, maxf(tall * 0.8, 8.0))
		)
		smoke.puffs.append(Vector4(at.x, at.y, rng.randf_range(10.0, 24.0), since))
		smoke.lives.append(PUFF_LIFE * rng.randf_range(0.6, 1.0))


## The stab on the fighter [param reached]: the act of the use's stab, begun now if there is none.
func _stab(event: SimEvent, reached: int) -> ClassDrawer.Act:
	if drawer.world().character(reached) == null:
		return null
	var stab: ClassDrawer.Act = drawer.find(&"stab", event.source_id)
	if stab == null or stab.age > STAB_LIFE * 0.5 or stab.target != reached:
		stab = drawer.begin(&"stab", event, STAB_LIFE)
		stab.target = reached
		stab.at = drawer.middle_of(reached)
		var target: CharacterSprite = drawer.world().character(reached)
		if target.position.x != stab.from.x:
			stab.facing = signf(target.position.x - stab.from.x)
		var lines := Stab.new()
		var step: ClassDrawer.Act = drawer.find(&"step", event.source_id)
		var smoke: Smoke = drawer.shape_of(step) as Smoke if step != null else null
		var smoked: bool = smoke != null and step.target == reached
		lines.shade_x = smoke.streak_to if smoked else stab.at.x + stab.facing * BEHIND
		drawer.keep(stab, lines)
	stab.life = maxf(stab.life, stab.age + STAB_LIFE)
	drawer.spray(stab.at, STAB_SPRAY, -stab.facing, tone())
	return stab


## Puffs rising and growing, then shrinking, the class colour at first and then dim; with
## [param rise] they go up, without it they drift low.
func _draw_puffs(act: ClassDrawer.Act, smoke: Smoke, rise: bool) -> void:
	for i: int in smoke.puffs.size():
		var puff: Vector4 = smoke.puffs[i]
		var t: float = act.age - puff.w
		var life: float = smoke.lives[i]
		if t < 0.0 or t >= life:
			continue
		var share: float = t / life
		var at := (
			Vector2(puff.x, puff.y - puff.z * t) if rise else Vector2(puff.x + puff.z * t, puff.y)
		)
		var size: int = 1 if share < 0.2 or share > 0.7 else 2
		if share > 0.9:
			size = 0
		drawer.puff(at, size, tone().colour if share < PUFF_RED else tone().dim)


## The streak along the floor: its head running from the Rogue to behind the target, hot at the
## front, then going out pixel by pixel.
func _draw_streak(act: ClassDrawer.Act, smoke: Smoke) -> void:
	if act.age >= STREAK_LIFE:
		return
	var run: float = clampf(act.age / STREAK_RUN, 0.0, 1.0)
	var going: float = clampf((act.age - STREAK_RUN) / (STREAK_LIFE - STREAK_RUN), 0.0, 1.0)
	var head: float = lerpf(smoke.streak_from, smoke.streak_to, run)
	var y: int = roundi(drawer.floor_row()) - 1
	var left: int = roundi(minf(smoke.streak_from, head))
	var right: int = roundi(maxf(smoke.streak_from, head))
	var cut: float = going * 16.0  # a pixel goes once its place in a steady order of 16 is passed
	var start: int = left
	var hot_run: bool = false
	var open: bool = false
	for x: int in range(left, right + 2):
		var lit: bool = x <= right and float(posmod(x * 7 + y * 13, 16)) >= cut
		var hot: bool = absf(head - x) < STREAK_HEAD
		if open and (not lit or hot != hot_run):
			var colour: Color = tone().hot if hot_run else tone().colour
			drawer.px_rect(Rect2i(start, y, x - start, 1), colour)
			open = false
		if lit and not open:
			start = x
			hot_run = hot
			open = true


## Adds to [param into] the runs of [param mark] in row [param row] of [constant SHADE].
func _shade_runs(row: int, mark: String, into: Array[Vector3i]) -> void:
	var text: String = SHADE[row]
	var from: int = -1
	for x: int in text.length() + 1:
		var lit: bool = x < text.length() and text[x] == mark
		if lit and from < 0:
			from = x
		elif not lit and from >= 0:
			into.append(Vector3i(SHADE.size() - row, from - text.length() / 2, x - from))
			from = -1


## The dim shape of the Rogue in the smoke behind the target, facing it: solid above
## [constant SHADE_SOLID] and every other row below, whole, then going row by row.
func _draw_shade(act: ClassDrawer.Act, lines: Stab) -> void:
	if act.age >= SHADE_LIFE:
		return
	var going: float = clampf((act.age - SHADE_WHOLE) / (SHADE_LIFE - SHADE_WHOLE), 0.0, 1.0)
	_draw_shade_runs(_shade, lines.shade_x, act.facing, going, tone().dim)
	_draw_shade_runs(_shade_eyes, lines.shade_x, act.facing, going, tone().hot)


func _draw_shade_runs(
	runs: Array[Vector3i], at_x: float, facing: float, going: float, colour: Color
) -> void:
	var x: int = roundi(at_x)
	var floor_y: int = roundi(drawer.floor_row())
	for run: Vector3i in runs:
		if run.x <= SHADE_SOLID and run.x % 2 == 0:
			continue
		if float(posmod(run.x * 7, 16)) < going * 16.0:
			continue  # a row goes once its place in a steady order of 16 is passed
		var left: int = x + run.y if facing > 0.0 else x - run.y - run.z + 1
		drawer.px_rect(Rect2i(left, floor_y - run.x, run.z, 1), colour)


## The slash: black, bowed, hot along the side it leads with, crossing the target from behind and
## then eaten from where it began.
func _draw_slash(act: ClassDrawer.Act) -> void:
	var f := Vector2(act.facing, 1.0)
	var from: Vector2 = act.at + SLASH_FROM * f
	var to: Vector2 = act.at + SLASH_TO * f
	var head: float = DrawerMath.ease_out(act.age / SLASH_RUN)
	var eaten: float = clampf((act.age - SLASH_WHOLE) / (SLASH_LIFE - SLASH_WHOLE), 0.0, 1.0)
	gash(
		from.lerp(to, eaten * eaten),
		from.lerp(to, head),
		SLASH_DEEP * head * (1.0 - eaten * 0.5),
		SLASH_BOW * head,
		tone().hot if eaten < 0.6 else tone().colour,
		tone().dim
	)


## The stab's line into the target from behind, white then hot; Cull's longer line beside it;
## the line turned a quarter by Twist the Knife.
func _draw_stab(act: ClassDrawer.Act) -> void:
	var lines: Stab = drawer.shape_of(act) as Stab
	if lines == null:
		return
	var f: float = act.facing
	var turn: float = 0.0
	if lines.turned >= 0.0:
		turn = clampf((act.age - lines.turned) / TURN, 0.0, 1.0) * PI * 0.5
	var age: float = act.age if lines.turned < 0.0 else act.age - lines.turned
	if age < STAB_LIFE or lines.turned >= 0.0:
		var colour: Color = Color.WHITE if age < STAB_WHITE else tone().hot
		var back := Vector2(f * STAB_FROM, -3.0).rotated(turn * f)
		var front := Vector2(-f * STAB_THROUGH, 1.0).rotated(turn * f)
		drawer.px_line(act.at + back, act.at + front, colour)
		var hilt: Vector2 = act.at + back * 0.7
		var guard: Vector2 = back.orthogonal().normalized() * 3
		drawer.px_line(hilt - guard, hilt + guard, tone().colour)
		drawer.px_line(hilt - guard * 0.5, act.at + front, tone().colour)
	if lines.culled >= 0.0 and act.age - lines.culled < STAB_LIFE:
		var white: bool = lines.white or act.age - lines.culled < STAB_WHITE
		var at: Vector2 = act.at + Vector2(0.0, 3.0)
		var tip: Vector2 = at + Vector2(-f * STAB_THROUGH * 2.0, 1.0)
		drawer.px_line(at + Vector2(f * CULL_FROM, -4.0), tip, Color.WHITE if white else tone().hot)
		var jaw := at + Vector2(f * CULL_FROM, -4.0)
		if lines.heavy:
			drawer.px_line(jaw + Vector2(7 * f, -2), tip - Vector2(f * 6, 2), tone().hot)
			drawer.px_line(jaw + Vector2(7 * f, 1), tip - Vector2(f * 6, -1), tone().colour)
		drawer.px_line(jaw, jaw + Vector2(f * 4, -4), tone().colour)
		drawer.px_line(jaw, jaw + Vector2(f * 4, 4), tone().colour)
	if lines.bleeding:
		var throat := act.at - Vector2(0, 4)
		var edge: float = maxf(0.0, 1.0 - act.age / 0.65)
		drawer.px_line(throat - Vector2(f * 7 * edge, 1), throat + Vector2(f * 6, 0), tone().colour)
		for side: int in [-1, 1]:
			var nick := throat + Vector2(3 * side, 0)
			drawer.px_line(nick, nick + Vector2(-f, 11 * (1 - edge)), tone().colour)


## Thin wisps of smoke rising off the Rogue and drifting behind it.
func _draw_trail(act: ClassDrawer.Act) -> void:
	var f: float = act.facing
	var phase: float = fposmod(act.age / WISP_ROUND, 1.0)
	var eye := act.from + Vector2(-f * (6 + 8 * phase), -15 - 5 * phase)
	drawer.px_line(eye, eye + Vector2(-f * 5, 2), tone().dim)
	drawer.px_line(eye, eye + Vector2(-f * 2, 7), tone().dim)
	drawer.px(eye, tone().colour)
	for i: int in WISPS:
		var share: float = fposmod(act.age / WISP_ROUND + float(i) / WISPS, 1.0)
		var x: float = act.from.x - f * (2.0 + share * WISP_DRIFT) + sin(share * 9.0 + i) * 1.5
		var y: float = act.from.y - 4.0 - (i % 3) * 3.0 - share * WISP_RISE
		drawer.px(Vector2(x, y), tone().colour if share < 0.3 else tone().dim)
		if share < 0.6:
			drawer.px(Vector2(x, y + 1.0), tone().dim)
