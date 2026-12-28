class_name ReaperSowAndReap
extends ReaperLook
## Sow and Reap. Light gathers at the blade while it winds up ("hand"), and from the use a handful
## of seeds flies to every enemy ("field"). Corn comes up out of each one's back, stalk by stalk,
## until the swing that cuts it: a line of light runs from the blade through all of it ("cut") and
## the ears fly. Corn on an enemy that falls first falls with it.
##
## Good Year: it stands over their heads, and its ears hang. Crows: one for each enemy drops out of
## the dark and pecks at it ("crows"). Deep Roots: roots run down whoever it holds into the floor.
## Second Crop: shorter corn grows out of the stubble and is cut from the other side. Scarecrow: one
## stands in the middle of the field while they are blind, and shakes at every strike that misses.


## The corn on one enemy. Times are game seconds after the use.
class Bed:
	extends RefCounted
	var id: int = -1
	## When it was sown, when it is to be cut and when it was, and how tall its tallest stalk gets.
	var sown: float = 0.0
	var due: float = 0.0
	var cut: float = INF
	var tall: float = 0.0
	## Where each stalk comes out of the enemy, in the pixels of its body's part, and how far down
	## behind it the stalk goes.
	var roots := PackedVector2Array()
	var deep: int = 0
	## Once it is cut: where each stalk stood in the world, how tall it was, and which way it flies.
	var stood := PackedVector2Array()
	var stems := PackedFloat32Array()
	var way: float = 0.0


## What one use has growing.
class Field:
	extends RefCounted
	var beds: Array[Bed] = []
	## Its ears are heavy, and this many stalks at most stand on one enemy.
	var good: bool = false
	var most: int = 0
	## The cuts: what each does, when it comes, how many have, and the one it swung for last.
	var cuts: Array[AbilityEffect] = []
	var reaps := PackedFloat32Array()
	var reaped: int = 0
	var swung: int = -1
	## The cut that comes next, as its line sets out from the blade.
	var next: ReaperCut
	## Those the roots hold, and until when.
	var held := PackedInt32Array()
	var held_until: float = 0.0
	## The scarecrow: where it stands and how tall, for those who are blind, until when, and when it
	## was last struck at.
	var stands: Vector2 = Vector2.ZERO
	var tall: float = 0.0
	var blind := PackedInt32Array()
	var blind_until: float = 0.0
	var struck_at: float = -INF


## The crows of one use: whom each came for, and when each flew off again.
class Crows:
	extends RefCounted
	var ids := PackedInt32Array()
	var off := PackedFloat32Array()
	## When they peck.
	var pecks := PackedFloat32Array()


const ID: StringName = &"sow_and_reap"
const CROWS: StringName = &"crows"
const DEEP_ROOTS: StringName = &"deep_roots"
const SECOND_CROP: StringName = &"second_crop"
const SCARECROW: StringName = &"scarecrow"
## The lights that gather at the blade as it winds up, how far off they begin, and their turns a
## second.
const HANDFUL: int = 5
const GATHERS_FROM: float = 9.0
const GATHERS_TURN: float = 1.3
## The seeds: how many for an enemy, how long each flies, how long after the one before, how high,
## and where from: before the Reaper's feet, and over them.
const SEEDS: int = 3
const FLIES: float = 0.3
const SEED_AFTER: float = 0.03
const FLIES_HIGH: float = 13.0
const HAND: Vector2 = Vector2(13.0, -17.0)
## The corn: a stalk for so many pixels of a body's width, the fewest and the most, and the share of
## its half width they stand in. Where so many enemies stand together, each has the fewest.
const STALK_WIDE: float = 6.0
const STALKS := Vector2i(3, 7)
const CROWD: int = 4
const BED_WIDE: float = 0.72
## A back is lower toward its ends, by this share of the body's height. A stalk goes down behind it
## as far as this share, so that whatever shape the body has, the stalk comes out from behind it.
const BACK_FALLS: float = 0.3
const DEEP: float = 0.5
## The part of an enemy's sheet that it grows on.
const BODY: NodePath = ^"Mirror/Rig/body"
## How tall a stalk gets, in a good year, and a second crop's share of that; and the shares of it
## that the stalks beside each other reach.
const TALL: float = 16.0
const TALL_GOOD: float = 28.0
const SECOND_TALL: float = 0.62
const UNEVEN: Array[float] = [0.8, 1.0, 0.88, 0.74, 0.94]
## The seconds a stalk takes to grow, how long after the one beside it, and before the cut by which
## the ears are ripe, and how long they take.
const STALK_AFTER: float = 0.13
const GROWN_BEFORE: float = 0.22
const RIPENS: float = 0.5
## A second crop comes up so long after the first is cut.
const AGAIN_AFTER: float = 0.3
## How far a stalk sways at its tip, and how fast; and how much of its top is lit as it grows.
const SWAYS: float = 1.8
const SWAY_PACE: float = 2.2
const SHOOT: int = 3
## What is left of a stalk on the enemy, for so long after the cut.
const STUBBLE: int = 3
const STUBBLE_STAYS: float = 0.45
## An ear that was cut: how fast it flies along the cut and up, how it falls, how fast it turns
## over, how long it is and the straw behind it, and its seconds; it thins out from this share of
## them on.
const EAR_ALONG := Vector2(18.0, 74.0)
const EAR_UP := Vector2(50.0, 105.0)
const EAR_FALLS: float = 240.0
const EAR_TURNS: float = 7.0
const EAR_LONG: float = 6.0
const STRAW: float = 4.0
const EAR_FLIES: float = 0.85
const EAR_THINS: float = 0.62
## How far off its shoulder the blade goes in the swing that cuts it.
const RADIUS: float = 25.0
## The sparks an enemy's corn throws off as it is cut.
const CHAFF: int = 2
## The roots: how far out on the enemy they begin, how far down it, how long they take to the floor
## and when they set out, and how far they run along it.
const ROOTS_OUT: float = 0.6
const ROOTS_DOWN: float = 0.45
const ROOTS_FROM: float = 0.18
const ROOTS_GROW: float = 0.2
const ROOTS_ALONG: int = 4
## The crows: how far to the side of the middle and how high over an enemy one hangs between two
## pecks, from where it drops and for how long, how long it has its beak in, how it flies off, and
## for how long.
const PERCH: float = 5.0
const HANGS: float = 9.0
const DROPS_FROM: Vector2 = Vector2(-26.0, -52.0)
const DROPS: float = 0.42
const PECKS: float = 0.1
const FLAPS: float = 0.09
const OFF: Vector2 = Vector2(58.0, -86.0)
const OFF_FOR: float = 0.6
## The scarecrow: the least it stands, how much it stands over whoever is beside it, how long it
## takes out of the floor and back, and how long and how fast it shakes.
const LEAST_TALL: float = 34.0
const OVER_THEM: float = 13.0
const RISES: float = 0.16
const RISES_FROM: float = 0.2
const SHAKES: float = 0.36
const SHAKE_PACE: float = 18.0
## A gap between two enemies that it has room in.
const GAP: float = 14.0

## An ear, and a heavy one, by the pixel its stem ends in.
const EAR: Array[String] = [".w.", ".O.", "oOo", "Ooo", "oOo", "ooO", ".o."]
const HEAVY_EAR: Array[String] = [
	"..ooO..", ".oOooO.", ".o.oOoo", ".o..ooO", ".o..Ooo", ".o...oO", ".o....w"
]
## A crow with its wings up, with its wings down, and with its beak in something, by its beak.
const CROW_UP: Array[String] = [
	"..oo........",
	"..##oo......",
	"...###o.....",
	"....###.....",
	"o...####oo..",
	"oo######w#OO",
	".o#######...",
	"...####.....",
]
const CROW_DOWN: Array[String] = [
	"......o.....",
	"o....o#oo...",
	"oo######w#OO",
	".o#######...",
	"..#####.....",
	".###o.......",
	".oo.........",
]
const CROW_PECKS: Array[String] = [
	".oo.........",
	"o##o........",
	".o###oo.....",
	"...#####o...",
	"....#####...",
	"......##w#..",
	".......##OO.",
	"..........O.",
]
## The scarecrow over its pole, by the pole's top.
const FIGURE: Array[String] = [
	".........ooo.........",
	".......oo###oo.......",
	"......o#######o......",
	"......#########o.....",
	".....###########.....",
	".....##o#o#o#o##.....",
	".....###O###O###.....",
	".....##o#o#o#o##.....",
	".....###########.....",
	"......#########......",
	".......O##O##O.......",
	"O..ooooooooooooooo..O",
	".O#################O.",
	"OO#################OO",
	"O..##..#######..##..O",
	"...#...#######...#...",
	".......#######.......",
	".......##.####.......",
	".......#..###........",
	"..........##.........",
]

var _swung: ReaperSmear = ReaperSmear.of(RADIUS)
var _ear: Array[Vector4i] = stamp(EAR, Vector2i(1, 0))
var _heavy_ear: Array[Vector4i] = stamp(HEAVY_EAR, Vector2i(1, 0))
var _crow_up: Array[Vector4i] = stamp(CROW_UP, Vector2i(11, 5))
var _crow_down: Array[Vector4i] = stamp(CROW_DOWN, Vector2i(11, 2))
var _crow_pecks: Array[Vector4i] = stamp(CROW_PECKS, Vector2i(10, 7))
var _figure: Array[Vector4i] = stamp(FIGURE, Vector2i(10, FIGURE.size()))


func started(event: SimEvent, _ability: AbilityDef) -> void:
	drawer.begin(&"hand", event, windup_of(event) + SLACK)


func used(event: SimEvent, ability: AbilityDef) -> void:
	var going: ClassDrawer.Act = drawer.find(&"hand", event.source_id)
	if going != null:
		going.life = 0.0
	var field: Field = _field_of(ability)
	var act: ClassDrawer.Act = drawer.begin(&"field", event, field.reaps[-1] + EAR_FLIES)
	var sown_on: PackedInt32Array = _would_cut(act, field.cuts[0])
	field.most = STALKS.y if sown_on.size() < CROWD else STALKS.x
	for id: int in sown_on:
		_sow(field, id, 0.0, field.reaps[0], 1.0)
	drawer.keep(act, field)
	drawer.figures.take(act)
	if field.blind_until > 0.0:
		_plant(field, act.facing)
	var pecks: AbilityEffect = DrawerEffects.added_by(ability, CROWS)
	if pecks != null:
		var crows := Crows.new()
		for i: int in maxi(pecks.repeats, 1):
			crows.pecks.append(pecks.delay + i * pecks.every)
		for bed: Bed in field.beds:
			crows.ids.append(bed.id)
			crows.off.append(INF)
		drawer.keep(drawer.begin(&"crows", event, crows.pecks[-1] + OFF_FOR), crows)


## What [param ability] has growing, as its user holds it.
func _field_of(ability: AbilityDef) -> Field:
	var field := Field.new()
	field.good = is_stronger(ability)
	field.cuts.append(DrawerEffects.own_later(ability, AbilityEffect.Does.DAMAGE))
	var second: AbilityEffect = DrawerEffects.added_by(ability, SECOND_CROP)
	if second != null:
		field.cuts.append(second)
	for cut: AbilityEffect in field.cuts:
		field.reaps.append(cut.delay)
	var fools: AbilityEffect = DrawerEffects.added_by(ability, SCARECROW)
	if fools != null:
		field.blind_until = fools.seconds
	return field


func status(event: SimEvent) -> void:
	var act: ClassDrawer.Act = drawer.find(&"field", event.source_id)
	if act == null:
		return
	var field := drawer.shape_of(act) as Field
	var until: float = act.age + float(event.amount) / Simulation.TICKS_PER_SECOND
	if event.status == AbilityEffect.Status.STUNNED:
		field.held.append(event.target_id)
		field.held_until = until
	elif event.status == AbilityEffect.Status.BLINDED:
		field.blind.append(event.target_id)


func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if augment == CROWS:
		_peck(event)
	elif effect.does == AbilityEffect.Does.DAMAGE:
		_cut_them(event, augment == SECOND_CROP)


## A strike that hit nobody went at the scarecrow, if whoever struck is blind for it.
func heard(event: SimEvent) -> void:
	for act: ClassDrawer.Act in drawer.acts():
		if event.flag or act.look != &"field":
			continue
		var field := drawer.shape_of(act) as Field
		var here: bool = field.tall > 0.0 and act.age < field.blind_until
		if here and field.blind.has(event.source_id):
			field.struck_at = act.age
			var at: Vector2 = field.stands - Vector2(0.0, field.tall * 0.6)
			for side: float in [-1.0, 1.0]:
				var flies := Vector2(side * drawer.rng().randf_range(20.0, 50.0), -45.0)
				drawer.spark(at, flies, tone().hot, 0.4, 170.0)


func ending(act: ClassDrawer.Act) -> void:
	if act.look == &"field":
		act.life = minf(act.life, act.age + EAR_FLIES)
		(drawer.shape_of(act) as Field).blind_until = act.age
	elif act.look == &"crows":
		act.life = minf(act.life, act.age + OFF_FOR)
		_send_off(drawer.shape_of(act) as Crows, act.age)


func tick(act: ClassDrawer.Act, _delta: float) -> void:
	if act.look == &"field":
		_tend(act, drawer.shape_of(act) as Field)
	elif act.look == &"crows":
		var crows := drawer.shape_of(act) as Crows
		for i: int in crows.ids.size():
			if crows.off[i] == INF and not drawer.standing(crows.ids[i]):
				crows.off[i] = act.age


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"hand":
			_draw_handful(act)
		&"field":
			_draw_field(act, drawer.shape_of(act) as Field)
		&"crows":
			_draw_crows(act, drawer.shape_of(act) as Crows)
		&"cut":
			(drawer.shape_of(act) as ReaperCut).draw(self, act.age)


func draw_behind(act: ClassDrawer.Act, canvas: DrawerCanvas) -> void:
	if act.look != &"field":
		return
	var field := drawer.shape_of(act) as Field
	for bed: Bed in field.beds:
		_draw_bed(canvas, field, bed, act.age)
	if field.tall > 0.0:
		_draw_scarecrow(canvas, field, act.age)


# --- What grows ------------------------------------------------------------------


## Everyone that [param cut], of the use [param act] shows, would land on if it came now: they are
## whom the corn grows on.
func _would_cut(act: ClassDrawer.Act, cut: AbilityEffect) -> PackedInt32Array:
	var found := PackedInt32Array()
	var battle: Battle = drawer.world().simulation.expedition.battle
	var reaper: Combatant = battle.combatant(act.source) if battle != null else null
	if reaper == null:
		return found
	var target: Combatant = battle.combatant(act.target)
	for monster: Combatant in battle.monsters:
		var lands: bool = BattleAbilities.lands_on(battle, reaper, cut, target, monster, target.x)
		if lands and drawer.world().character(monster.id) != null:
			found.append(monster.id)
	return found


## Corn is sown on fighter [param id] at [param sown], to be cut at [param due], and gets
## [param share] as tall as this field has it: a stalk for every few pixels of its back.
func _sow(field: Field, id: int, sown: float, due: float, share: float) -> void:
	var bed := Bed.new()
	bed.id = id
	bed.sown = sown
	bed.due = due
	bed.tall = (TALL_GOOD if field.good else TALL) * share
	var body := drawer.world().character(id).get_node(BODY) as Sprite2D
	var box := Rect2(SpriteBounds.opaque(body.texture as AtlasTexture))
	var stalks: int = clampi(roundi(box.size.x / STALK_WIDE), STALKS.x, field.most)
	for i: int in stalks:
		var out: float = lerpf(-BED_WIDE, BED_WIDE, float(i) / (stalks - 1))
		var root := Vector2(box.get_center().x + out * box.size.x * 0.5, box.position.y)
		root.y += out * out * BACK_FALLS * box.size.y
		bed.roots.append(root)
	bed.deep = roundi(box.size.y * DEEP)
	field.beds.append(bed)


## Where stalk [param index] of [param bed] comes out of its enemy, whose body is drawn as
## [param placed] has it ([method _placed]).
static func _root_of(bed: Bed, index: int, placed: Transform2D) -> Vector2:
	return (placed * (bed.roots[index] - Vector2(0.5, 0.5))).round()


## How tall stalk [param index] of [param bed] is at [param now], in pixels over its enemy's back.
func _tall_at(bed: Bed, index: int, now: float) -> float:
	var begins: float = bed.sown + FLIES + index * STALK_AFTER
	var share: float = clampf((now - begins) / (bed.due - GROWN_BEFORE - begins), 0.0, 1.0)
	return bed.tall * UNEVEN[(index + bed.id) % UNEVEN.size()] * DrawerMath.ease_out(share)


## Corn whose enemy has fallen falls; and before each cut the scythe is drawn back, and a line of
## light sets out from it.
func _tend(act: ClassDrawer.Act, field: Field) -> void:
	for bed: Bed in field.beds:
		if bed.cut == INF and not drawer.standing(bed.id):
			_fell_bed(bed, act.age, act.facing)
	if field.reaped >= field.reaps.size():
		return
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite == null:
		return
	# The strike in between is one from where it stands: from further off it would not be back.
	sprite.loans.squeeze(Vector2.ONE)
	var until: float = field.reaps[field.reaped] - act.age
	if until < DRAWN_BACK and field.swung < field.reaped:
		field.swung = field.reaped
		swing(sprite, until)
	if until < SMEAR_FROM and field.next == null:
		var again: bool = field.reaped > 0
		var those: PackedInt32Array = _would_cut(act, field.cuts[field.reaped])
		field.next = ReaperCut.through(self, act, those, 0.0, again)


## All the landing [param event] reached has its corn cut, [param again] for the second time.
func _cut_them(event: SimEvent, again: bool) -> void:
	var stays: ClassDrawer.Act = drawer.find(&"field", event.source_id)
	var act: ClassDrawer.Act = drawer.begin(&"cut", event, ReaperCut.LASTS)
	var those: Reached = those_reached()
	var whole: ClassDrawer.Act = stays if stays != null else act
	var cut: ReaperCut = ReaperCut.through(self, whole, those.ids, 0.0, again)
	cut.those = those
	drawer.keep(act, cut)
	var way: float = signf(cut.to.x - cut.from.x)
	for i: int in those.ids.size() * CHAFF:
		var at: Vector2 = those.at[i % those.ids.size()] - Vector2(0.0, 10.0)
		var flies := Vector2(way * drawer.rng().randf_range(10.0, 80.0), 0.0)
		flies.y = -drawer.rng().randf_range(40.0, 90.0)
		drawer.spark(at, flies, spark_colours()[i % 4], 0.6, 190.0, 0.3)
	if stays == null:
		return
	var field := drawer.shape_of(stays) as Field
	field.reaped += 1
	field.next = null
	field.most = STALKS.y if those.ids.size() < CROWD else STALKS.x
	for bed: Bed in field.beds.duplicate():
		if bed.cut < INF or not those.ids.has(bed.id):
			continue
		_fell_bed(bed, stays.age, way)
		if field.reaped < field.reaps.size() and drawer.standing(bed.id):
			var sown: float = stays.age + AGAIN_AFTER - FLIES
			_sow(field, bed.id, sown, field.reaps[field.reaped], SECOND_TALL)


## [param bed] is cut at [param now], and its ears fly [param way].
func _fell_bed(bed: Bed, now: float, way: float) -> void:
	bed.cut = now
	bed.way = way
	var sprite: CharacterSprite = drawer.world().character(bed.id)
	var placed: Transform2D = _placed(sprite, BODY) if sprite != null else Transform2D.IDENTITY
	for i: int in bed.roots.size():
		bed.stood.append(_root_of(bed, i, placed))
		bed.stems.append(_tall_at(bed, i, now) if sprite != null else 0.0)


# --- How it is painted ------------------------------------------------------------


## The lights that close in on the blade while it winds up.
func _draw_handful(act: ClassDrawer.Act) -> void:
	var sprite: CharacterSprite = drawer.world().character(act.source)
	if sprite == null:
		return
	var share: float = clampf(act.age / maxf(act.life - SLACK, 0.01), 0.0, 1.0)
	var tip: Vector2 = on_blade(sprite, 1.0)
	for i: int in HANDFUL:
		var turned: float = TAU * (act.age * GATHERS_TURN + float(i) / HANDFUL)
		var off: float = GATHERS_FROM * (1.0 - share) + 1.0
		drawer.px(tip + Vector2.from_angle(turned) * off, tone().hot if i % 2 else Color.WHITE)


func _draw_field(act: ClassDrawer.Act, field: Field) -> void:
	for bed: Bed in field.beds:
		if bed.cut < INF:
			_draw_cut_bed(field, bed, act.age - bed.cut)
		elif bed.sown <= 0.0 and act.age < FLIES + SEEDS * SEED_AFTER:
			_draw_seeds(act, bed)
	if act.age < field.held_until:
		for id: int in field.held:
			if drawer.standing(id) and has_status(id, AbilityEffect.Status.STUNNED):
				_draw_roots(id, act.age)
	var sprite: CharacterSprite = drawer.figures.of(act)
	if sprite != null and field.swung >= 0:
		draw_smear(sprite, _swung, act.age - field.reaps[0])
	if field.next != null:
		_draw_setting_out(act, field)


## The line of the next cut on its way: from the blade to the first of them as the cut comes.
func _draw_setting_out(act: ClassDrawer.Act, field: Field) -> void:
	var cut: ReaperCut = field.next
	var first: float = 1.0
	for bed: Bed in field.beds:
		if bed.cut == INF and drawer.standing(bed.id):
			var at: float = drawer.world().character(bed.id).position.x
			first = minf(first, (at - cut.from.x) / (cut.to.x - cut.from.x))
	var share: float = 1.0 - (field.reaps[field.reaped] - act.age) / SMEAR_FROM
	cut.draw_line(self, 0.0, clampf(share, 0.0, 1.0) * first)


## The seeds on their way to [param bed], each with a tail of light.
func _draw_seeds(act: ClassDrawer.Act, bed: Bed) -> void:
	if not drawer.standing(bed.id):
		return
	var hand: Vector2 = act.from + HAND * Vector2(act.facing, 1.0)
	var placed: Transform2D = _placed(drawer.world().character(bed.id), BODY)
	for i: int in SEEDS:
		var to: Vector2 = _root_of(bed, i * (bed.roots.size() - 1) / (SEEDS - 1), placed)
		for tail: int in 3:
			var share: float = (act.age - i * SEED_AFTER) / FLIES - tail * 0.05
			if share <= 0.0 or share >= 1.0:
				continue
			var at: Vector2 = hand.lerp(to, share)
			at.y -= 4.0 * (FLIES_HIGH + (bed.id + i) % 3 * 3.0) * share * (1.0 - share)
			drawer.px(at, _inks[4 - tail])


## The corn on one enemy, behind it: it grows out of its back, and stubble is left of it.
func _draw_bed(canvas: DrawerCanvas, field: Field, bed: Bed, now: float) -> void:
	if not drawer.standing(bed.id) or now >= bed.cut + STUBBLE_STAYS:
		return
	var placed: Transform2D = _placed(drawer.world().character(bed.id), BODY)
	var ripe: float = clampf((now - bed.due + GROWN_BEFORE + RIPENS) / RIPENS, 0.0, 1.0)
	for i: int in bed.roots.size():
		var root: Vector2 = _root_of(bed, i, placed)
		if bed.cut < INF:
			if bed.stems[i] > STUBBLE:
				_draw_stem(canvas, root, bed.deep, STUBBLE, 0.0)
			continue
		var tall: float = _tall_at(bed, i, now)
		if tall < 1.0:
			continue
		var sway: float = sin(now * SWAY_PACE + i * 1.3 + bed.id) * SWAYS * tall / TALL
		var ear: Array[Vector4i] = _heavy_ear if field.good else _ear
		var rows: int = floori(ripe * EAR.size())
		_draw_stem(canvas, root, bed.deep, roundi(tall) - rows, sway)
		var top := root - Vector2(-roundf(sway), roundf(tall))
		if rows > 0:
			draw_stamp(canvas, ear, top, i % 2 == 1, top.y + rows)
		else:
			canvas.px_rect(Rect2i(Vector2i(top), Vector2i(1, SHOOT)), tone().hot)


## A stem from [param deep] pixels under [param root] to [param tall] over it, its tip
## [param sway] pixels aside, and two leaves on it.
func _draw_stem(canvas: DrawerCanvas, root: Vector2, deep: int, tall: int, sway: float) -> void:
	var colour: Color = tone().colour
	var place := Vector2i(root)
	var under: int = roundi(drawer.floor_row())
	var low: int = mini(place.y + deep, under - 1)
	var lanes: int = absi(roundi(sway))
	for lane: int in lanes + 1:
		# It bends by the square of its height: so far up it is on this lane.
		var up: int = tall if lane == lanes else ceili(tall * sqrt((lane + 0.5) / absf(sway))) - 1
		var x: int = place.x + lane * signi(roundi(sway))
		canvas.px_rect(Rect2i(x, place.y - up, 1, low - place.y + up + 1), colour)
		low = place.y - up - 1
	if tall < STUBBLE * 3:
		return
	for leaf: int in 2:
		var side: int = -1 if leaf == 0 else 1
		var at := place - Vector2i(-side, roundi(tall * (0.3 + 0.25 * leaf)))
		canvas.px_rect(Rect2i(at, Vector2i.ONE), colour)
		canvas.px_rect(Rect2i(at + Vector2i(side, -1), Vector2i.ONE), colour)


## The ears and stems of [param bed], [param since] seconds after it was cut: they fly the way the
## cut went, turning over, and thin out.
func _draw_cut_bed(field: Field, bed: Bed, since: float) -> void:
	if since >= EAR_FLIES:
		return
	var under: float = drawer.floor_row() - 1.0
	var thins: bool = since > EAR_FLIES * EAR_THINS
	for i: int in bed.stood.size():
		if bed.stems[i] <= STUBBLE:
			continue
		var each: float = fposmod((i + bed.id) * 0.618, 1.0)
		var speed := Vector2(
			bed.way * lerpf(EAR_ALONG.x, EAR_ALONG.y, each),
			-lerpf(EAR_UP.x, EAR_UP.y, fposmod(each * 7.0, 1.0))
		)
		var at: Vector2 = bed.stood[i] - Vector2(0.0, bed.stems[i] - EAR_LONG * 0.5)
		at += speed * since + Vector2(0.0, 0.5 * EAR_FALLS * since * since)
		var turned: float = -PI * 0.5 + bed.way * EAR_TURNS * since * (0.7 + each)
		if at.y >= under:
			at.y = under
			turned = 0.0
		_draw_ear(at, Vector2.from_angle(turned), field.good, thins)


## An ear in the air with its middle at [param at], its tip toward [param way] and its straw behind:
## a [param heavy] one is thicker. It has every other pixel left once it [param thins].
func _draw_ear(at: Vector2, way: Vector2, heavy: bool, thins: bool) -> void:
	var along: Vector2 = way * EAR_LONG * 0.5
	var beside: Vector2 = way.orthogonal().round()
	var on: int = 1 if thins else 0
	drawer.line(at - along * 0.6 + beside, at + along * 0.6 + beside, tone().colour, on, on)
	drawer.line(at - along * 0.6 - beside, at + along * 0.6 - beside, tone().colour, on, on, 1)
	if heavy and not thins:
		drawer.line(at - along * 0.3 + beside * 2.0, at + along * 0.3 + beside * 2.0, tone().hot)
	drawer.line(at - along, at + along, tone().hot, on, 1)
	drawer.line(at - along, at - along - way * STRAW, tone().colour, on, 1)


## The roots that hold fighter [param id]: down over it from its sides, and into the floor.
func _draw_roots(id: int, now: float) -> void:
	var share: float = clampf((now - ROOTS_FROM) / ROOTS_GROW, 0.0, 1.0)
	if share <= 0.0:
		return
	var sprite: CharacterSprite = drawer.world().character(id)
	var body: Rect2 = SpriteBounds.body_rect(sprite)
	var under: int = roundi(drawer.floor_row())
	var from: int = roundi(body.position.y + body.size.y * ROOTS_DOWN)
	var tip: int = roundi(lerpf(from, under, share))
	var middle: int = roundi(sprite.position.x)
	var colour: Color = tone().colour
	for side: int in [-1, 1]:
		var out: int = roundi(body.size.x * 0.5 * ROOTS_OUT)
		var x: int = middle + side * out
		var y: int = from
		while y < tip:
			var long: int = mini(3, tip - y)
			drawer.px_rect(Rect2i(x, y, 1, long), colour)
			y += long
			x += side if (y - from) % 2 == 0 else 0
		drawer.px_rect(Rect2i(x, tip - 1, 1, 1), tone().hot if share < 1.0 else colour)
		if share >= 1.0:
			var left: int = x if side > 0 else x - ROOTS_ALONG
			drawer.px_rect(Rect2i(left, under - 1, ROOTS_ALONG + 1, 1), colour)
			drawer.px_rect(Rect2i(x + side * ROOTS_ALONG, under, 1, 2), tone().dim)
			drawer.px_rect(Rect2i(x + side, under, 1, 3), tone().dim)


# --- The crows and the scarecrow ----------------------------------------------------


## The beaks go in: a grain flies from each.
func _peck(event: SimEvent) -> void:
	if drawer.find(&"crows", event.source_id) == null:
		var crows := Crows.new()
		crows.pecks.append(0.0)
		for i: int in drawer.reached_count():
			crows.ids.append(drawer.reached(i))
			crows.off.append(INF)
		drawer.keep(drawer.begin(&"crows", event, OFF_FOR), crows)
	for i: int in drawer.reached_count():
		var id: int = drawer.reached(i)
		var side: float = -1.0 if id % 2 == 0 else 1.0
		var flies := Vector2(side * drawer.rng().randf_range(15.0, 45.0), -60.0)
		drawer.spark(_beak_on(id), flies, tone().hot, 0.4, 210.0)


## The crows of [param crows] fly off at [param now], those that have not yet.
static func _send_off(crows: Crows, now: float) -> void:
	for i: int in crows.off.size():
		crows.off[i] = minf(crows.off[i], now)


## Where the crow that came for fighter [param id] has its beak as it pecks.
func _beak_on(id: int) -> Vector2:
	var sprite: CharacterSprite = drawer.world().character(id)
	if sprite == null:
		return Vector2(0.0, drawer.floor_row())
	var side: float = -1.0 if id % 2 == 0 else 1.0
	var top: float = SpriteBounds.body_rect(sprite).position.y
	return Vector2(sprite.position.x - side * PERCH, top + 2.0).round()


func _draw_crows(act: ClassDrawer.Act, crows: Crows) -> void:
	for i: int in crows.ids.size():
		var id: int = crows.ids[i]
		var faces: float = -1.0 if id % 2 == 0 else 1.0
		var beak: Vector2 = _beak_on(id)
		var goes: float = minf(crows.off[i], crows.pecks[-1] + PECKS)
		if act.age >= goes:
			_draw_leaving(beak, faces, act.age - goes, i)
			continue
		var next: int = 0
		while next < crows.pecks.size() - 1 and act.age >= crows.pecks[next] + PECKS:
			next += 1
		_draw_crow(beak, faces, act.age - crows.pecks[next], next == 0, i)


## The crow with its beak at [param beak] as it pecks, [param since] seconds after that peck: it
## drops to its [param first], and rises and falls on its wings between two.
func _draw_crow(beak: Vector2, faces: float, since: float, first: bool, index: int) -> void:
	var mirrored: bool = faces < 0.0
	if since >= 0.0 or since > -PECKS * 0.5:
		draw_stamp(drawer, _crow_pecks, beak, mirrored)
		return
	var hangs := Vector2(-faces, -HANGS)
	if first:
		var left: float = clampf(-since / DROPS + index % 3 * 0.12, 0.0, 1.0)
		if left >= 1.0:
			return
		hangs += DROPS_FROM * Vector2(faces, 1.0) * left * left
		draw_stamp(drawer, _crow_up, beak + hangs, mirrored)
		return
	var up: bool = fposmod(-since, FLAPS * 2.0) < FLAPS
	hangs.y += 0.0 if up else -3.0
	draw_stamp(drawer, _crow_up if up else _crow_down, beak + hangs, mirrored)


## A crow that flies off, [param since] seconds after it left [param beak].
func _draw_leaving(beak: Vector2, faces: float, since: float, index: int) -> void:
	if since >= OFF_FOR:
		return
	var off: Vector2 = OFF * Vector2(faces, 1.0) * since * (1.0 + index % 3 * 0.2)
	var up: bool = fposmod(since, FLAPS * 2.0) < FLAPS
	draw_stamp(drawer, _crow_up if up else _crow_down, beak + off - Vector2(0, 3), faces < 0.0)


## Puts the scarecrow of [param field] in the middle of them: in the gap nearest to it that has
## room, else behind the ones there, and over whoever is beside it. In a crowd with no such gap
## nobody would see what they strike at: it is in the clear past the last of them, the way the
## Reaper is [param facing]; and before one enemy alone.
func _plant(field: Field, facing: float) -> void:
	var spans := PackedVector3Array()
	for bed: Bed in field.beds:
		var body: Rect2 = SpriteBounds.body_rect(drawer.world().character(bed.id))
		spans.append(Vector3(body.position.x, body.end.x, body.size.y))
	if spans.is_empty():
		return
	spans.sort()
	var ends := Vector2(spans[0].x, spans[-1].y)
	var middle: float = (ends.x + ends.y) * 0.5
	var at: float = INF
	for i: int in spans.size() - 1:
		var gap := Vector2(spans[i].y, spans[i + 1].x)
		var here: float = (gap.x + gap.y) * 0.5
		if gap.y - gap.x >= GAP and absf(here - middle) < absf(at - middle):
			at = here
	field.tall = LEAST_TALL
	if at == INF and (spans.size() == 1 or spans.size() >= CROWD):
		var side: float = facing if spans.size() > 1 else -facing
		at = (ends.y if side > 0.0 else ends.x) + side * GAP
	else:
		at = middle if at == INF else at
		for span: Vector3 in spans:
			if at > span.x - GAP and at < span.y + GAP:
				field.tall = maxf(field.tall, span.z + OVER_THEM)
	field.stands = Vector2(roundf(at), drawer.floor_row())


## The scarecrow on its pole, behind them: out of the floor, back into it as they see again, and
## shaking when it is struck at.
func _draw_scarecrow(canvas: DrawerCanvas, field: Field, now: float) -> void:
	var risen: float = clampf((now - RISES_FROM) / RISES, 0.0, 1.0)
	risen = minf(risen, clampf((field.blind_until - now) / RISES, 0.0, 1.0))
	if risen <= 0.0:
		return
	var at: Vector2 = field.stands - Vector2(0.0, roundf(field.tall * risen))
	var since: float = now - field.struck_at
	if since < SHAKES:
		at.x += 2.0 if int(since * SHAKE_PACE) % 2 == 0 else -1.0
	var under: int = roundi(drawer.floor_row())
	var pole := Rect2i(Vector2i(at) + Vector2i(0, FIGURE.size()), Vector2i(1, 0))
	pole.size.y = under - pole.position.y
	canvas.px_rect(pole, tone().dim)
	pole.position.x -= 1
	canvas.px_rect(pole, drawer.dark)
	draw_stamp(canvas, _figure, at + Vector2(0.0, FIGURE.size()), false, under)
