class_name ReaperHarvestMoon
extends ReaperLook
## Harvest Moon. A full moon comes up behind the fight while it winds up ("moon"). At the use its
## edge comes off, in a ring and some dust, and flies over to the scythe: a blade of light as large
## as the moon, until the swing, which goes through everyone at once ("reap"). A thinner moon stays
## in the sky, and wanes when nothing more is to come of it.
##
## New Moon: it fills up again, and a second edge comes off. Moonstruck: they tip their heads back,
## a small moon in each eye. By Moonlight: pale light falls on each ally from above for as long as
## the moon is up. Lone Wolf: a wolf of moonlight sits in the thin moon and howls, drops off its
## edge, runs along the floor to whoever is the strongest and bites on its tick ("bite"). Cold
## Light: the swing leaves a crescent of light on each it hit, that shines cold as long as they are
## slow ("shine").


## The moon of one use, and what comes of it. Its times are ages of its act.
class Moon:
	extends RefCounted
	## Its middle when it is up, when it is, and how much of its way it had already come.
	var at: Vector2 = Vector2.ZERO
	var up: float = 0.0
	var began: float = 0.0
	## When it was used, when each edge of it is swung, how many of those have come off it, and for
	## how many the scythe has been drawn back.
	var used: float = INF
	var swings := PackedFloat32Array()
	var off: int = 0
	var swung: int = 0
	## When it begins to wane, and how much is missing of it by then ([method _bite_at]).
	var wanes: float = INF
	var had: float = 0.0
	## When the fight was over.
	var over: float = INF
	## Who looks up at it, and until when.
	var struck := PackedInt32Array()
	var struck_until: float = 0.0
	## On whom it shines, and until when.
	var lit := PackedInt32Array()
	var lit_until: float = 0.0
	## What its wolf does, when it bites, where it comes down, and where it is.
	var bite: AbilityEffect
	var bites: float = INF
	var lands: float = INF
	var wolf: Vector2 = Vector2.ZERO


const ID: StringName = &"harvest_moon"
const NEW_MOON: StringName = &"new_moon"
const LONE_WOLF: StringName = &"lone_wolf"
## The moon: how large it is, how high over the floor its middle stands (the lowest rooms are 64
## pixels high) and how far under that it comes up from.
const ROUND: int = 17
const HIGH: float = 44.0
const RISES: float = 30.0
## How many pixels a second it follows the gap between the two sides at most, until it is up.
const DRIFTS: float = 90.0
## Its dark places: where the middle of each is from the moon's own, and how far it reaches.
const CRATERS: Array[Vector4] = [
	Vector4(-6.0, -8.0, 4.6, 3.4),
	Vector4(-1.0, -10.0, 3.6, 2.4),
	Vector4(-10.0, -2.0, 2.6, 3.6),
	Vector4(8.0, -4.0, 3.6, 3.0),
	Vector4(10.0, 0.0, 2.4, 3.0),
	Vector4(-1.0, 1.0, 1.8, 1.6),
	Vector4(-6.0, 9.0, 3.8, 2.4),
	Vector4(-1.0, 11.0, 3.0, 1.8),
	Vector4(7.0, 9.0, 1.8, 1.6),
]
## What is missing of it is a round piece as large: how far off its middle that lies when nothing
## is and when an edge has come off, how far under it then, and how much larger it gets as the moon
## wanes to nothing.
const BITE_OUT: float = 1.95
const BITE_IN: float = 0.55
const BITE_DOWN: float = 0.2
const BITE_GROWS: float = 0.08
## An edge comes off: how long after the use the first does and how long before its swing a later
## one, how long that takes, how long it flies to the scythe, and how high it bows on the way.
const OFF_AFTER: float = 0.04
const OFF_BEFORE: float = 0.37
const COMES_OFF: float = 0.14
const FLIES: float = 0.24
const FLIES_HIGH: float = 8.0
## With another edge to come, how long after a swing the moon begins to fill up, and for how long.
const FILLS_AFTER: float = 0.06
const FILLS: float = 0.4
## How long it stays after the last swing, and how long it takes to wane.
const STAYS: float = 0.3
const WANES: float = 0.34
## The ring as an edge comes off: its seconds, and how far it opens, no further than to the roof of
## most rooms; and the dust that falls.
const RING: float = 0.3
const RING_WIDE: float = 24.0
const DUST: int = 12
## The edge as a blade: how large its round is, where on the scythe's sheet its middle is, how much
## it is turned on it, how thick it is and how much of that is hot and white, and how long after the
## swing it has gone.
const BLADE_ROUND: float = 20.0
const ON_SCYTHE: Vector2 = Vector2(14.0, 10.0)
const TURNED: float = 0.12
const BLADE_THICK: Vector3 = Vector3(7.0, 5.0, 3.0)
const BLADE_GOES := Vector2(0.1, 0.26)
## How far off its shoulder the blade goes at the use, and in the huge swing.
const RADIUS: float = 30.0
const RADIUS_HUGE: float = 42.0
## The huge cut: how far down their bodies its two ends are, how far its middle hangs under them,
## and how many rows thick it is; its wave along the floor, and its sparks for each it hits.
const HUGE_DOWN: float = 0.45
const HUGE_HANGS: float = 16.0
const HUGE_THICK: int = 9
const WAVE: float = 0.4
const WAVE_PAST: float = 24.0
const HUGE_SPARKS: int = 3
## An eye with the moon in it, and a guardian's; how far apart two of them are at least, for each;
## and the height from which one has large ones.
const EYE: Array[String] = [".###.", "##OO#", "#OO##", "#OO##", "##OO#", ".###."]
const EYE_LARGE: Array[String] = [
	"..####..",
	".##OOO#.",
	"##OOO###",
	"#OOO####",
	"#OOO####",
	"##OOO###",
	".##OOO#.",
	"..####..",
]
const EYES_APART := Vector2(5.0, 8.0)
const LARGE_FROM: float = 44.0
## Where the eyes of one are whose sheet names none: how far from the middle of its head, and how
## far down its body, as a share of its height.
const NO_EYES := Vector2(4.0, 0.2)
## The light on an ally: where each ray of it is from the middle and how much lower it begins than
## the highest, how near to the middle they are the brighter, how far the highest is over the head,
## how much of each is frayed, how far up and down its end moves and how fast; how long the light
## takes to come and to go; and how wide it lies on the floor.
const RAYS: Array[Vector2] = [
	Vector2(-8.0, 6.0),
	Vector2(-5.0, 1.0),
	Vector2(-2.0, 4.0),
	Vector2(1.0, 0.0),
	Vector2(4.0, 5.0),
	Vector2(7.0, 2.0),
]
const RAYS_BRIGHT: float = 3.0
const RAY_OVER: float = 17.0
const RAY_FRAYS: float = 9.0
const RAY_MOVES := Vector2(2.0, 1.9)
const RAY_COMES: float = 0.25
const POOL: int = 9
## The wolf: where in the thin moon it sits from its middle, how long after the first edge has come
## off and how long it takes to get up there; how long before the first swing it drops off, how long
## it falls, and how long after that swing it runs; how far before whoever it is after it comes down
## at least, how far before that one's middle its own is when it bites, how long before that it
## leaps, how high, and how long a stride takes.
const SITS := Vector2(-4.0, 13.0)
const SITS_AFTER: float = 0.14
const SITS_IN: float = 0.1
const DROPS_BEFORE: float = 0.22
const DROPS: float = 0.18
const RUNS_AFTER: float = 0.08
const RUNS_LEAST: float = 46.0
const BITES_FROM: float = 9.0
const LEAPS: float = 0.09
const LEAPS_HIGH: float = 9.0
const STRIDE: float = 0.075
## Once the fight is over it runs on, so fast and for so long, and comes down so fast.
const RUNS_ON: float = 150.0
const RUNS_ON_FOR: float = 0.3
const COMES_DOWN: float = 180.0
## Its bite: its seconds, how long its mouth is open yet, and its sparks.
const BITES: float = 0.34
const SNAPS: float = 0.07
const BITE_SPARKS: int = 8
## The crescent a cut leaves on an enemy: how large and how thick it is, how long the light takes
## down it, how long that is, for how many seconds all of it is bright, and in which of
## [constant INKS] then: in the one before it from then on.
const SHINE_ROUND: float = 7.0
const SHINE_THICK: float = 2.4
const SHINE_RUNS: float = 0.9
const SHINE_LONG: float = 2.0
const SHINE_BRIGHT: float = 1.0
const SHINE_INK: int = 2
const WOLF_HOWLS: Array[String] = [
	"..........wO",
	".........OOO",
	".....O..OoO.",
	".....OOOoO..",
	".....OoooO..",
	".....OooO...",
	"....OoooO...",
	"...OooooO...",
	"..OoooooO...",
	"..Oooo.oO...",
	".Ooooo.oO...",
	"OOoooo.oO...",
	"O.OOOO.OOO..",
]
const WOLF_RUNS: Array[String] = [
	"....................O..O....",
	"....................OO.OO...",
	"O..................OOOOOOO..",
	"OO..............OOOOmm#mmOO.",
	".OOO...OOOOOOOOOOmmmmmmmmmOO",
	"..mOOOOOmmmmmmmmmmmmmmmmOOw.",
	"...mmmmmmmmmmmmmmmmmmmOO.w..",
	"....OmmmmmmmmmmmmmmmmO......",
	"...OOmmmOOOOOOmmmmmmO.......",
	"..OOmO.........OmmmOO.......",
	".OmO.............OOmO.......",
	"OOO................OmOO.....",
	"O....................OOO....",
]
const WOLF_GATHERS: Array[String] = [
	"..................O..O......",
	"..................OO.OO.....",
	".................OOOOOOO....",
	"..............OOOOmm#mmOO...",
	".OOO...OOOOOOOOmmmmmmmmmOO..",
	"OOmOOOOOmmmmmmmmmmmmmmOOw...",
	"O..OOmmmmmmmmmmmmmmmOO.w....",
	".....OmmmmmmmmmmmmmmO.......",
	"......OmmmmOOOmmmmmO........",
	".......OOmmO.OmmmOO.........",
	".........OmmOmmOO...........",
	"..........OO.OO.............",
	"...........OO.OO............",
]
## Its head as it bites, the mouth open and shut.
const WOLF_OPEN: Array[String] = [
	".............O....O.......",
	"............OO...OO.......",
	"............OmO.OmO.......",
	"...........OmmOOOmmOO.....",
	".........OOmmmmmmmmmmOO...",
	".......OOmmmmmmm##mmmmmOOO",
	"......OmmmmmmmmmmmmmmmmmmO",
	".....OmmmmmmmmmmmOOOOOOOOO",
	"....OmmmmmmmmmmOOwwOwwOww.",
	"....OmmmmmmmmOO..ww.w..w..",
	"...OmmmmmmmmO....w........",
	"...OmmmmmmmmO.............",
	"...OmmmmmmmmOO..w.........",
	"....OmmmmmmmmmO.ww.w..w...",
	"....OmmmmmmmmmmOwwOwwOw...",
	".....OmmmmmmmmmmOOOOOOOO..",
	"......OOmmmmmmmmmmmmmmO...",
	"........OOOmmmmmmmmOOO....",
	"...........OOOOOOOO.......",
]
const WOLF_SHUT: Array[String] = [
	".............O....O.......",
	"............OO...OO.......",
	"............OmO.OmO.......",
	"...........OmmOOOmmOO.....",
	".........OOmmmmmmmmmmOO...",
	".......OOmmmmmmm##mmmmmOOO",
	"......OmmmmmmmmmmmmmmmmmmO",
	".....OmmmmmmmmmmmOOOOOOOOO",
	"....OmmmmmmmmmmOOwOwwOwwO.",
	"....OmmmmmmmmmO#ww#ww#ww..",
	"....OmmmmmmmmmmOwwOwwOwO..",
	".....OmmmmmmmmmmOOOOOOOO..",
	"......OOmmmmmmmmmmmmmmO...",
	"........OOOmmmmmmmmOOO....",
	"...........OOOOOOOO.......",
]

var _swung: ReaperSmear = ReaperSmear.of(RADIUS)
var _swung_huge: ReaperSmear = ReaperSmear.of(RADIUS_HUGE)
var _disc: Array[Vector4i] = _draw_disc()
var _shine: Array[Vector4i] = _draw_edge(SHINE_ROUND, SHINE_THICK, SHINE_INK)
var _shine_dim: Array[Vector4i] = _draw_edge(SHINE_ROUND, SHINE_THICK, SHINE_INK - 1)
var _eye: Array[Vector4i] = stamp(EYE, Vector2i(2, 3))
var _eye_large: Array[Vector4i] = stamp(EYE_LARGE, Vector2i(3, 4))
var _wolf_howls: Array[Vector4i] = stamp(WOLF_HOWLS, Vector2i(5, WOLF_HOWLS.size()))
var _wolf_runs: Array[Vector4i] = stamp(WOLF_RUNS, Vector2i(14, WOLF_RUNS.size()))
var _wolf_gathers: Array[Vector4i] = stamp(WOLF_GATHERS, Vector2i(14, WOLF_GATHERS.size()))
var _wolf_open: Array[Vector4i] = stamp(WOLF_OPEN, Vector2i(20, 11))
var _wolf_shut: Array[Vector4i] = stamp(WOLF_SHUT, Vector2i(20, 9))


## The moon goes as it does at the end, a tick from now: until then it can be the next wind-up's.
func dropped(act: ClassDrawer.Act) -> bool:
	var moon := drawer.shape_of(act) as Moon
	moon.wanes = minf(moon.wanes, act.age + HANGS_ON)
	act.life = moon.wanes + WANES
	return true


## When whoever it was for fell and it is begun again, the moon that is on its way goes on.
func started(event: SimEvent, _ability: AbilityDef) -> void:
	var before: ClassDrawer.Act = _on_its_way(event.source_id)
	var act: ClassDrawer.Act = _rise(event, windup_of(event))
	if before != null:
		var moon := drawer.shape_of(act) as Moon
		var was := drawer.shape_of(before) as Moon
		moon.at = was.at
		moon.began = _risen(was, before.age)
		before.life = 0.0


func used(event: SimEvent, ability: AbilityDef) -> void:
	var act: ClassDrawer.Act = _on_its_way(event.source_id)
	if act == null:
		act = _rise(event, 0.0)
	var moon := drawer.shape_of(act) as Moon
	moon.at = moon.at.round()
	moon.had = 1.0
	moon.used = act.age
	moon.swings.append(act.age + DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE).delay)
	var second: AbilityEffect = DrawerEffects.added_by(ability, NEW_MOON)
	if second != null:
		moon.swings.append(act.age + second.delay)
	moon.bite = DrawerEffects.added_by(ability, LONE_WOLF)
	if moon.bite != null:
		moon.bites = act.age + moon.bite.delay
	moon.wanes = moon.swings[-1] + STAYS
	act.life = moon.wanes + WANES
	drawer.figures.take(act)


## The moon of [param event]'s use, to be up in [param up] seconds, over the gap.
func _rise(event: SimEvent, up: float) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.begin(&"moon", event, up + SLACK + WANES)
	var moon := Moon.new()
	moon.at = Vector2(_over_the_gap(act, act.at.x), drawer.floor_row() - HIGH)
	moon.up = up
	moon.wanes = up + SLACK
	drawer.keep(act, moon)
	return act


## The moon that the Reaper with [param id] is winding up, or null.
func _on_its_way(id: int) -> ClassDrawer.Act:
	var act: ClassDrawer.Act = drawer.find(&"moon", id)
	if act == null:
		return null
	var moon := drawer.shape_of(act) as Moon
	return act if moon.used == INF and act.age < moon.wanes else null


## The column in the middle between the first of the Reaper's side and the enemy [param act] is
## for, which stands at [param theirs].
func _over_the_gap(act: ClassDrawer.Act, theirs: float) -> float:
	var first: float = act.from.x
	for hero: Hero in drawer.world().simulation.party.heroes:
		if drawer.standing(hero.id):
			var x: float = drawer.world().character(hero.id).position.x
			first = x if (x - first) * act.facing > 0.0 else first
	return roundf((first + theirs) * 0.5)


## The moon of [param act] goes after the gap as the two sides close in, to be over it when it is
## up.
func _drift(act: ClassDrawer.Act, moon: Moon, delta: float) -> void:
	var goal: float = _over_the_gap(act, drawer.world().character(act.target).position.x)
	var share: float = clampf(delta / maxf(moon.up - act.age + delta, 0.001), 0.0, 1.0)
	var most: float = DRIFTS * delta
	moon.at.x += clampf((goal - moon.at.x) * share, -most, most)


func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"moon", event.source_id)
	if act == null:
		return
	var moon := drawer.shape_of(act) as Moon
	var until: float = act.age + float(event.amount) / Simulation.TICKS_PER_SECOND
	if event.status == AbilityEffect.Status.STUNNED:
		moon.struck.append(event.target_id)
		moon.struck_until = until
	elif event.status == AbilityEffect.Status.MIGHTY:
		moon.lit.append(event.target_id)
		moon.lit_until = until
		moon.wanes = maxf(moon.wanes, until)
		act.life = moon.wanes + WANES


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if effect.does == AbilityEffect.Does.STATUS:
		drawer.keep(drawer.begin(&"shine", event, effect.seconds), those_reached())
	elif augment == LONE_WOLF:
		_bite(event)
	else:
		_reap(event)


func ending(act: ClassDrawer.Act) -> void:
	super(act)
	if act.look == &"shine":
		act.life = 0.0
	elif act.look == &"moon":
		_wane(act, drawer.shape_of(act) as Moon)


## Nothing more is to come of [param moon]: it wanes as it is by now, the edge that has come off it
## goes as after its swing, and the light on the allies as at its end.
func _wane(act: ClassDrawer.Act, moon: Moon) -> void:
	if act.age < moon.wanes:
		moon.had = _bite_at(moon, act.age)
		moon.wanes = act.age
		act.life = moon.wanes + WANES
	moon.over = act.age
	moon.swings.resize(moon.off)
	moon.lit_until = minf(moon.lit_until, act.age + RAY_COMES)
	moon.struck_until = act.age


func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look != &"moon":
		return
	var moon := drawer.shape_of(act) as Moon
	if act.age < minf(moon.up, moon.wanes) and drawer.standing(act.target):
		_drift(act, moon, delta)
	lean_back(moon.struck, act.age - moon.used, moon.struck_until - moon.used)
	if moon.off < moon.swings.size() and act.age >= _comes_off(moon, moon.off):
		moon.off += 1
		_throw_dust(moon)
	if act.age >= _drops_at(moon):
		_run_wolf(act, moon, delta)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null or moon.used == INF or act.age > moon.swings[-1] + SMEAR_GONE:
		return
	_keep(sprite)
	if moon.swung < moon.swings.size():
		var until: float = moon.swings[moon.swung] - act.age
		if until < DRAWN_BACK:
			moon.swung += 1
			swing(sprite, until)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"moon":
			_draw_what_comes_of(act, drawer.shape_of(act) as Moon)
		&"reap":
			var cut := drawer.shape_of(act) as ReaperCut
			cut.draw(self, act.age)
			var half: float = absf(cut.to.x - cut.from.x) * 0.5
			var middle: float = (cut.from.x + cut.to.x) * 0.5
			DrawerEffects.floor_wave(drawer, middle, act.age, WAVE, half + WAVE_PAST, tone())
		&"bite":
			var shown: Array[Vector4i] = _wolf_open if act.age < SNAPS else _wolf_shut
			var at: Vector2 = struck_at(drawer.shape_of(act) as Reached, 0)
			if act.age < BITES * 0.6 or not DrawerMath.blinked(act.age):
				draw_stamp(drawer, shown, at, act.facing < 0.0)
		&"shine":
			for id: int in (drawer.shape_of(act) as Reached).ids:
				if has_status(id, AbilityEffect.Status.SLOWED) and drawer.standing(id):
					_draw_shine(drawer.middle_of(id), act.facing, act.age, id * 0.31)


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	if act.look != &"moon":
		return
	var moon := drawer.shape_of(act) as Moon
	var up: float = _risen(moon, act.age)
	var at: Vector2 = moon.at + Vector2(0.0, roundf(RISES * (1.0 - DrawerMath.ease_out(up))))
	_draw_moon(canvas, at, _bite_at(moon, act.age), act.facing, up)
	for i: int in moon.swings.size():
		var since: float = act.age - _comes_off(moon, i)
		if since > 0.0 and since < RING:
			var wide := Vector2.ONE * lerpf(ROUND, RING_WIDE, DrawerMath.ease_out(since / RING))
			var dashed: Vector3 = (
				DrawerCanvas.dashes(wide, 5, 7) if since > RING * 0.4 else Vector3.ZERO
			)
			var all: int = DrawerCanvas.RING_POINTS
			canvas.ring(at, wide, tone().colour, dashed, all, drawer.floor_row())
	if moon.bites < INF and act.age < _drops_at(moon):
		var sits: float = minf(act.age, moon.over) - _comes_off(moon, 0) - SITS_AFTER
		sits = minf(sits, SITS_IN) - maxf(act.age - moon.over, 0.0)
		if sits > 0.0:
			var seat: Vector2 = moon.at + SITS * Vector2(act.facing, 1.0)
			var under: float = seat.y
			seat.y += roundf(WOLF_HOWLS.size() * (1.0 - sits / SITS_IN))
			draw_stamp(canvas, _wolf_howls, seat, act.facing < 0.0, under)
	for id: int in moon.lit:
		var goes: bool = moon.over < INF or has_status(id, AbilityEffect.Status.MIGHTY)
		if act.age < moon.lit_until and goes:
			_draw_light_on(canvas, id, act.age - moon.used, moon.lit_until - act.age)


# --- The moon --------------------------------------------------------------------


## The full moon's pixels in runs, by rows: how far each is from its middle, its row, how long it
## is, and whether it is in a crater (0), on its face (1) or on its rim (2).
static func _draw_disc() -> Array[Vector4i]:
	var runs: Array[Vector4i] = []
	for y: int in range(-ROUND, ROUND + 1):
		var last: int = -1
		for x: int in range(-ROUND, ROUND + 1):
			var far: float = Vector2(x, y).length()
			var kind: int = -1 if far > ROUND + 0.3 else 2 if far > ROUND - 1.2 else 1
			if kind == 1 and _in_crater(x, y):
				kind = 0
			if kind >= 0 and kind == last:
				runs[-1].z += 1
			elif kind >= 0:
				runs.append(Vector4i(x, y, 1, kind))
			last = kind
	return runs


static func _in_crater(x: int, y: int) -> bool:
	for crater: Vector4 in CRATERS:
		var off := Vector2((x - crater.x) / crater.z, (y - crater.y) / crater.w)
		if off.length_squared() <= 1.0:
			return true
	return false


## The moon on [param canvas], its middle at [param at], with [param bite] of an edge gone (1 for
## all of it, 2 for all of the moon) on the side [param facing] is, and [param up] of the way up:
## it gets brighter with that.
func _draw_moon(canvas: DrawerCanvas, at: Vector2, bite: float, facing: float, up: float) -> void:
	if bite >= 2.0:
		return
	var rim: Color = tone().hot
	if up < 0.5:
		rim = tone().dim if up < 0.25 else tone().colour
	var gone: float = clampf(bite - 1.0, 0.0, 1.0)
	var out: float = lerpf(BITE_OUT, BITE_IN, minf(bite, 1.0)) * (1.0 - gone)
	var piece := Vector2(out * facing, BITE_DOWN * minf(bite, 1.0) * (1.0 - gone)) * ROUND
	var wide: float = ROUND * (1.0 + BITE_GROWS * gone)
	var middle := Vector2i(at.round())
	var floor_at: int = roundi(drawer.floor_row())
	var row: int = -ROUND - 1
	var missing := Vector2i.ZERO
	for run: Vector4i in _disc:
		if middle.y + run.y >= floor_at:
			return
		if run.y != row:
			row = run.y
			var half: float = wide * wide - (row - piece.y) * (row - piece.y)
			var reach: float = sqrt(half) if half > 0.0 and bite > 0.0 else 0.0
			missing = Vector2i(roundi(piece.x - reach), roundi(piece.x + reach))
		var end: int = run.x + run.z
		var ink: Color = rim if run.w == 2 else _inks[run.w]
		if missing.x == missing.y:
			canvas.px_rect(Rect2i(middle.x + run.x, middle.y + row, run.z, 1), ink)
			continue
		var before: int = mini(end, missing.x) - run.x
		var after: int = maxi(run.x, missing.y)
		if before > 0:
			canvas.px_rect(Rect2i(middle.x + run.x, middle.y + row, before, 1), ink)
		if after < end:
			canvas.px_rect(Rect2i(middle.x + after, middle.y + row, end - after, 1), ink)


## How much of its way up [param moon] has come at [param age]: 1 when it is up.
static func _risen(moon: Moon, age: float) -> float:
	if moon.up <= 0.0:
		return 1.0
	return lerpf(moon.began, 1.0, clampf(age / moon.up, 0.0, 1.0))


## When edge [param index] of [param moon] comes off it.
static func _comes_off(moon: Moon, index: int) -> float:
	return moon.used + OFF_AFTER if index == 0 else moon.swings[index] - OFF_BEFORE


## How much of [param moon] is missing at [param age]: 0 for nothing, 1 when an edge has come off,
## 2 when it has waned.
static func _bite_at(moon: Moon, age: float) -> float:
	if age >= moon.wanes:
		return lerpf(moon.had, 2.0, clampf((age - moon.wanes) / WANES, 0.0, 1.0))
	var bite: float = 0.0
	for i: int in moon.off:
		bite = DrawerMath.ease_out((age - _comes_off(moon, i)) / COMES_OFF)
		if i + 1 < moon.swings.size():
			var fills: float = clampf((age - moon.swings[i] - FILLS_AFTER) / FILLS, 0.0, 1.0)
			bite -= smoothstep(0.0, 1.0, fills)
	return bite


## What falls from [param moon] as an edge comes off.
func _throw_dust(moon: Moon) -> void:
	for i: int in DUST:
		var off := Vector2(drawer.rng().randf_range(-15.0, 15.0), 0.0)
		off.y = drawer.rng().randf_range(-12.0, 12.0)
		var falls := Vector2(drawer.rng().randf_range(-10.0, 10.0), 0.0)
		falls.y = drawer.rng().randf_range(12.0, 30.0)
		drawer.spark(moon.at + off, falls, spark_colours()[i % 4], 0.8, 30.0)


# --- Its edge ----------------------------------------------------------------------


## What is seen before the figures of all that comes of [param moon]: the edge on its way and on
## the scythe, the small moons, and the wolf.
func _draw_what_comes_of(act: ClassDrawer.Act, moon: Moon) -> void:
	if act.age < moon.struck_until:
		for id: int in moon.struck:
			if has_status(id, AbilityEffect.Status.STUNNED) and drawer.standing(id):
				_draw_small_moons(id, act.facing)
	if moon.lands < INF and not (act.age > moon.over and DrawerMath.blinked(act.age)):
		var strides: bool = fmod(act.age, STRIDE * 2.0) < STRIDE
		var runs: bool = strides and act.age >= minf(moon.swings[0] + RUNS_AFTER, moon.over)
		var falls: bool = act.age < _drops_at(moon) + DROPS
		var shown: Array[Vector4i] = _wolf_runs if runs or falls else _wolf_gathers
		draw_stamp(drawer, shown, moon.wolf, act.facing < 0.0, drawer.floor_row())
	var sprite: CharacterSprite = _drawn_on(act)
	if moon.used == INF or sprite == null:
		return
	draw_smear(sprite, _swung, act.age - moon.used, false, moon.over - moon.used)
	for i: int in moon.swings.size():
		var blow: float = moon.swings[i]
		draw_smear(sprite, _swung_huge, act.age - blow, true, moon.over - blow)
		_draw_edge_of(moon, i, sprite, act)


## Edge [param index] of [param moon] flies over to the scythe of [param sprite], and is its blade
## until it has been swung.
func _draw_edge_of(moon: Moon, index: int, sprite: CharacterSprite, act: ClassDrawer.Act) -> void:
	var since: float = act.age - _comes_off(moon, index)
	var after: float = act.age - minf(moon.swings[index], moon.over)
	if since <= 0.0 or after >= BLADE_GOES.y:
		return
	var scythe := sprite.get_node(SCYTHE) as Sprite2D
	var way: Vector2 = scythe.global_transform.basis_xform(Vector2.UP.rotated(TURNED)).normalized()
	var at: Vector2 = on_figure(sprite, SCYTHE, ON_SCYTHE)
	var large: float = BLADE_ROUND
	if since < FLIES:
		var share: float = smoothstep(0.0, 1.0, since / FLIES)
		var over := Vector2(0.0, -4.0 * FLIES_HIGH * share * (1.0 - share))
		at = moon.at.lerp(at, share) + over
		way = Vector2.from_angle(lerp_angle(0.0 if act.facing > 0.0 else PI, way.angle(), share))
		large = lerpf(ROUND, BLADE_ROUND, share)
	var left: float = 1.0 - clampf(inverse_lerp(BLADE_GOES.x, BLADE_GOES.y, after), 0.0, 1.0)
	for layer: int in 3:
		_draw_crescent(at, large, way, BLADE_THICK[layer] * left, _inks[2 + layer])


## A crescent of a round of [param large] pixels about [param at], bulging [param way] (a pixel
## long) and [param thick] pixels in its middle, none of it under the floor.
func _draw_crescent(at: Vector2, large: float, way: Vector2, thick: float, worn: Color) -> void:
	if thick < 0.5:
		return
	var middle := Vector2i(at.round())
	var under: int = roundi(drawer.floor_row()) - middle.y
	var rows: int = floori(large)
	for y: int in range(-rows, mini(rows, under - 1) + 1):
		var row: Vector4i = _row_of(y, large, way * thick)
		if row.y > row.x:
			drawer.px_rect(Rect2i(middle.x + row.x, middle.y + y, row.y - row.x, 1), worn)
		if row.w > row.z:
			drawer.px_rect(Rect2i(middle.x + row.z + 1, middle.y + y, row.w - row.z, 1), worn)


## Row [param y] of a round of [param large] pixels that lacks one as large, [param off] back from
## its middle: its first column, the first and the last that are missing, and its last.
static func _row_of(y: int, large: float, off: Vector2) -> Vector4i:
	var half: float = sqrt(large * large - y * y)
	var row := Vector4i(roundi(-half), 0, 0, roundi(half))
	var gone: float = large * large - (y + off.y) * (y + off.y)
	row.y = roundi(-off.x - sqrt(gone)) if gone > 0.0 else row.w + 1
	row.z = roundi(-off.x + sqrt(gone)) if gone > 0.0 else row.w
	return row


## Such a crescent that bulges to the right, as a picture ([method stamp]) in ink [param ink].
static func _draw_edge(large: float, thick: float, ink: int) -> Array[Vector4i]:
	var runs: Array[Vector4i] = []
	for y: int in range(-floori(large), floori(large) + 1):
		var row: Vector4i = _row_of(y, large, Vector2(thick, 0.0))
		runs.append(Vector4i(row.x, y, row.y - row.x, ink))
		runs.append(Vector4i(row.z + 1, y, row.w - row.z, ink))
	return runs.filter(func(run: Vector4i) -> bool: return run.z > 0)


## The huge swing lands on all it reached.
func _reap(event: SimEvent) -> void:
	var those: Reached = those_reached()
	var act: ClassDrawer.Act = drawer.begin(&"reap", event, maxf(ReaperCut.LASTS, WAVE))
	var moon: ClassDrawer.Act = drawer.find(&"moon", event.source_id)
	var whole: ClassDrawer.Act = moon if moon != null else act
	var cut: ReaperCut = ReaperCut.through(self, whole, those.ids, HUGE_DOWN)
	cut.those = those
	cut.thick = HUGE_THICK
	cut.bend += HUGE_HANGS
	drawer.keep(act, cut)
	for i: int in those.ids.size() * HUGE_SPARKS:
		var flies := Vector2(act.facing * drawer.rng().randf_range(30.0, 120.0), 0.0)
		flies.y = -drawer.rng().randf_range(20.0, 90.0)
		var at: Vector2 = those.at[i % those.ids.size()]
		drawer.spark(at, flies, spark_colours()[i % 4], 0.5, 200.0, 0.3)


## The crescent of light on whoever it hit, about [param at], [param age] seconds on: a light runs
## down it, over and over, each on its own beat ([param phase]). It is bright at first, then dim:
## a whole row of them would outshine those they are on.
func _draw_shine(at: Vector2, facing: float, age: float, phase: float) -> void:
	var bright: bool = age < SHINE_BRIGHT
	var under: float = drawer.floor_row()
	draw_stamp(drawer, _shine if bright else _shine_dim, at, facing < 0.0, under)
	var share: float = fposmod(age / SHINE_RUNS + phase, 1.0)
	var here: float = lerpf(-SHINE_ROUND * 1.4, SHINE_ROUND * 1.4, share)
	for y: int in range(ceili(here - SHINE_LONG), floori(here + SHINE_LONG) + 1):
		if absi(y) < SHINE_ROUND:
			var x: float = roundf(sqrt(SHINE_ROUND * SHINE_ROUND - y * y)) * facing
			var gleam: Color = Color.WHITE if bright else tone().colour
			drawer.px(at.round() + Vector2(x, y), gleam)


# --- What it does to the others ------------------------------------------------------


## The eyes of fighter [param id] are round and dark, and have the moon in them, its thin side where
## [param facing] is.
func _draw_small_moons(id: int, facing: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	var large: bool = SpriteBounds.body_rect(sprite).size.y >= LARGE_FROM
	var picture: Array[Vector4i] = _eye_large if large else _eye
	var face: ReaperEyes.Face = drawer.eyes.of(sprite)
	if face.boxes.is_empty():
		var head: Vector2 = drawer.head_of(id) + Vector2(0.0, drawer.height_of(id) * NO_EYES.y)
		draw_stamp(drawer, picture, head - Vector2(NO_EYES.x, 0.0), facing < 0.0)
		draw_stamp(drawer, picture, head + Vector2(NO_EYES.x, 0.0), facing < 0.0)
		return
	var off := Vector2.ZERO
	if face.boxes.size() == 2:
		var across: float = _eye_at(sprite, face, 1).x - _eye_at(sprite, face, 0).x
		var lacks: float = (EYES_APART.y if large else EYES_APART.x) - absf(across)
		off.x = maxf(lacks, 0.0) * 0.5 * (1.0 if across > 0.0 else -1.0)
	for i: int in face.boxes.size():
		var at: Vector2 = _eye_at(sprite, face, i) + (off if i > 0 else -off)
		draw_stamp(drawer, picture, at, facing < 0.0)


## The middle of eye [param index] of [param face] on [param sprite] as it is posed now.
func _eye_at(sprite: CharacterSprite, face: ReaperEyes.Face, index: int) -> Vector2:
	var box: Rect2i = face.boxes[index]
	var middle: Vector2 = Vector2(box.position) + Vector2(box.size - Vector2i.ONE) * 0.5
	return on_figure(sprite, face.parts[index], middle)


## Light falls on fighter [param id] from above, behind it: [param since] seconds after it came,
## [param left] before it goes.
func _draw_light_on(canvas: DrawerCanvas, id: int, since: float, left: float) -> void:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null or not drawer.standing(id):
		return
	var ground: float = drawer.floor_row() - 1.0
	var top: float = drawer.head_of(id).y - RAY_OVER
	var come: float = clampf(since / RAY_COMES, 0.0, 1.0)
	var go: float = 1.0 - clampf(left / RAY_COMES, 0.0, 1.0)
	for ray: Vector2 in RAYS:
		var x: float = sprite.position.x + ray.x
		var moves: float = RAY_MOVES.x * sin(since * RAY_MOVES.y + ray.x)
		var from: float = lerpf(top + ray.y + moves, ground, go * go)
		var to: float = lerpf(from, ground, come * come)
		var frays: int = roundi(minf(from + RAY_FRAYS, to))
		var worn: Color = tone().colour if absf(ray.x) < RAYS_BRIGHT else tone().dim
		for y: int in range(roundi(from), frays, 2):
			canvas.px_rect(Rect2i(roundi(x), y, 1, 1), worn)
		canvas.px_rect(Rect2i(roundi(x), frays, 1, roundi(to) - frays + 1), worn)
	if come >= 1.0:
		var wide: int = roundi(POOL * (1.0 - go))
		var middle := Vector2i(roundi(sprite.position.x), roundi(ground))
		canvas.px_rect(Rect2i(middle - Vector2i(wide, 0), Vector2i(wide * 2 + 1, 1)), tone().colour)
		canvas.px_rect(Rect2i(middle - Vector2i(wide / 2, 0), Vector2i(wide + 1, 1)), tone().hot)


# --- The wolf ------------------------------------------------------------------------


## When the wolf of [param moon] drops off it: never without one, or once the fight is over.
static func _drops_at(moon: Moon) -> float:
	if moon.bites == INF or moon.swings.is_empty():
		return INF
	var drops: float = moon.swings[0] - DROPS_BEFORE
	return drops if drops < moon.over else INF


## The wolf falls from the edge of [param moon], waits for the swing, runs along the floor to
## whoever is the strongest now, and leaps, to be there at its bite. Once the fight is over it runs
## on, and is gone before the moon has waned.
func _run_wolf(act: ClassDrawer.Act, moon: Moon, delta: float) -> void:
	if moon.over < INF:
		moon.wolf.x += act.facing * RUNS_ON * delta
		moon.wolf.y = minf(moon.wolf.y + COMES_DOWN * delta, drawer.floor_row())
		if act.age >= moon.over + RUNS_ON_FOR:
			moon.lands = INF
		return
	var prey: int = would_find(act, moon.bite)
	if prey < 0:
		moon.lands = INF
		return
	var goal: float = drawer.middle_of(prey).x - BITES_FROM * act.facing
	var ground: float = drawer.floor_row()
	var from: Vector2 = moon.at + SITS * Vector2(act.facing, 1.0)
	if moon.lands == INF:
		moon.lands = from.x
		if (goal - from.x) * act.facing < RUNS_LEAST:
			moon.lands = goal - RUNS_LEAST * act.facing
	var falls: float = (act.age - _drops_at(moon)) / DROPS
	var left: float = moon.bites - act.age
	if falls < 1.0:
		moon.wolf = Vector2(lerpf(from.x, moon.lands, falls), lerpf(from.y, ground, falls * falls))
		return
	if act.age >= moon.swings[0] + RUNS_AFTER:
		moon.wolf.x += (goal - moon.wolf.x) * clampf(delta / maxf(left + delta, 0.001), 0.0, 1.0)
	else:
		moon.wolf.x = moon.lands
	moon.wolf.y = ground - LEAPS_HIGH * clampf(1.0 - left / LEAPS, 0.0, 1.0)


## The wolf has whoever was the strongest as it landed.
func _bite(event: SimEvent) -> void:
	var those: Reached = those_reached()
	var moon: ClassDrawer.Act = drawer.find(&"moon", event.source_id)
	if moon != null:
		(drawer.shape_of(moon) as Moon).bites = INF
		(drawer.shape_of(moon) as Moon).lands = INF
	drawer.keep(drawer.begin(&"bite", event, BITES), those)
	for i: int in BITE_SPARKS:
		var flies := Vector2(drawer.rng().randf_range(-70.0, 70.0), 0.0)
		flies.y = -drawer.rng().randf_range(30.0, 90.0)
		drawer.spark(those.at[0], flies, spark_colours()[i % 4], 0.45, 210.0, 0.3)
