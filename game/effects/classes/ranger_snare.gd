class_name RangerSnare
extends RangerLook
## Thornsnare ("vines"). At the use four to six vines climb out of the floor round the target,
## wavering as they grow to its shoulder over [constant GROW], and hold it; their tips bloom, a hot
## pixel with a dim cross, a moment before its later landing; at that landing the thorns bite
## inward (short hot lines from each vine toward the target) and the vines sink over
## [constant SINK].
##
## With Spreading Roots the vines stand across the wider radius held. With Second Bloom they stay
## through the first bite and bloom and bite again at its landing. Briar Patch stands low briars
## across its radius for as long as its patch lasts ("briar"), biting at each landing. Healing
## Blossom opens a bloom over each living ally ("blossom"), a leaf drifting up from it.
##
## A thornsnare waits on the fight until its last bite, then sinks and plays out.


## The vines of one thornsnare.
class Vines:
	extends RefCounted
	## Each vine's x, height, how far its tip leans toward the target, and how soon before a bite its
	## tip blooms.
	var vines := PackedVector4Array()
	## The ages its thorns are due to bite at, the second -1 for none.
	var due := Vector2(-1.0, -1.0)
	## The act's age at the last bite heard.
	var bitten: float = -INF
	## Bites still to come.
	var left: int = 0
	var marks := PackedVector2Array()


## The briars of one patch.
class Briars:
	extends RefCounted
	## Each briar's x, whether it is tall (1 or 0), and its lean.
	var briars := PackedVector3Array()
	## The act's age at the last landing.
	var bitten: float = -INF


## The blooms over the allies.
class Blooms:
	extends RefCounted
	## Over each ally's head.
	var over := PackedVector2Array()


const ID: StringName = &"thornsnare"
## Pixels from the target that the vines round it stand at.
const ROUND: Array[float] = [-7.0, 5.0, -3.0, 8.0, 1.0, -10.0]
## The fewest and most vines.
const FEWEST: int = 4
const MOST: int = 6
## A fighter's shoulder, as a share of its picture's height (over a floating monster's hover); the
## shortest vine against it.
const SHOULDER: float = 0.7
const SHORTEST: float = 0.75
## Seconds to grow and to sink.
const GROW: float = 0.4
const SINK: float = 0.3
## Seconds before a bite its tips start to bloom (the soonest and the latest), and to open.
const BLOOM_SOONEST: float = 0.5
const BLOOM_LATEST: float = 0.35
const BLOOM_OPEN: float = 0.2
## A bite's seconds, and the pixels between its thorns up a vine.
const BITE_LIFE: float = 0.16
const BITE_STEP: int = 3
## Briars: pixels apart, and a landing's seconds biting.
const BRIAR_STEP: int = 4
const BRIAR_BITE: float = 0.22
## A blossom's seconds, and how far its leaf rises a second.
const BLOSSOM_LIFE: float = 0.9
const BLOSSOM_RISE: float = 14.0
## How a vine wavers: its sway in pixels, and the share of its way to the target its tip leans.
const SWAY: float = 1.2
const BEND: float = 0.7


func started(event: SimEvent, ability: AbilityDef) -> void:
	if drawer.standing(event.target_id):
		var sprout := drawer.begin(&"seed", event, ability.windup)
		sprout.reach = ability.effects[0].radius * World.TILE


func status(event: SimEvent) -> void:
	var held := drawer.find(&"vines", event.source_id)
	if (
		event.status == AbilityEffect.Status.MARKED
		and held != null
		and drawer.standing(event.target_id)
	):
		var vines := drawer.shape_of(held) as Vines
		vines.marks.append(drawer.middle_of(event.target_id))


func used(event: SimEvent, ability: AbilityDef) -> void:
	var target: CharacterSprite = drawer.world().character(event.target_id)
	if target == null or ability.effects.is_empty():
		return
	var held: ClassDrawer.Act = drawer.begin(&"vines", event, INF)
	held.at = Vector2(target.position.x, drawer.floor_row())
	var vines := Vines.new()
	for effect: AbilityEffect in ability.effects:
		if _is_bite(effect):
			if vines.due.x < 0.0:
				vines.due.x = effect.delay
			elif vines.due.y < 0.0:
				vines.due.y = effect.delay
			vines.left += 1
	var root: float = ability.effects[0].radius
	var wide: bool = root > Content.ability(ID).effects[0].radius + 0.01
	var rng: RandomNumberGenerator = drawer.rng()
	var count: int = rng.randi_range(FEWEST, MOST)
	var shoulder: float = drawer.height_of(event.target_id) * SHOULDER + SpriteBounds.hover(target)
	for i: int in count:
		var x: float = held.at.x + ROUND[i % ROUND.size()]
		if wide:
			x = held.at.x + ((i + 0.5) / count * 2.0 - 1.0) * root * World.TILE * 0.9
		x = roundf(x)
		var tall: float = floorf(shoulder * rng.randf_range(SHORTEST, 1.0))
		var soon: float = rng.randf_range(BLOOM_LATEST, BLOOM_SOONEST)
		var lean: float = clampf((held.at.x - x) * BEND, -World.TILE * 0.5, World.TILE * 0.5)
		vines.vines.append(Vector4(x, tall, lean, soon))
	drawer.keep(held, vines)
	var last_bite: float = maxf(vines.due.x, vines.due.y)
	if last_bite >= 0.0:
		held.end_tick = event.tick + Combatant.seconds_to_ticks(last_bite) + PAST_LAST
	else:
		held.life = GROW + SINK + 1.0
	var patch: AbilityEffect = RangerLook.patch_of(ability)
	if patch != null:
		var briar: ClassDrawer.Act = drawer.begin(&"briar", event, INF)
		briar.at = held.at
		briar.reach = maxf(patch.radius, 0.5) * World.TILE
		briar.end_tick = DrawerEffects.last_landing(patch, event.tick) + RangerLook.PAST_LAST
		drawer.keep(briar, _briars(briar))


func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		ID, &"second_bloom":
			var held: ClassDrawer.Act = drawer.find(&"vines", event.source_id)
			var vines: Vines = drawer.shape_of(held) as Vines if held != null else null
			if vines == null or held.end_tick < 0:
				return
			vines.bitten = held.age
			vines.left -= 1
			if augment == &"second_bloom" or vines.left <= 0:
				held.end_tick = -1
				held.life = held.age + SINK
		&"briar_patch":
			var briar: ClassDrawer.Act = drawer.find(&"briar", event.source_id)
			var briars: Briars = drawer.shape_of(briar) as Briars if briar != null else null
			if briars != null:
				briars.bitten = briar.age
		&"healing_blossom":
			var blossom: ClassDrawer.Act = drawer.begin(&"blossom", event, BLOSSOM_LIFE)
			var blooms := Blooms.new()
			for hero: Hero in drawer.world().simulation.party.heroes:
				var sprite: CharacterSprite = drawer.world().character(hero.id)
				if sprite != null and not sprite.is_dead():
					blooms.over.append(bloom_over(hero.id))
			drawer.keep(blossom, blooms)


## Vines whose thorns bit just as the fight ended (the bite that ended it) sink and play out.
func ending(act: ClassDrawer.Act) -> void:
	var vines: Vines = drawer.shape_of(act) as Vines
	if act.look == &"vines" and vines != null and act.age - vines.bitten < BITE_LIFE:
		act.end_tick = -1
		act.life = act.age + SINK


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"seed":
			var share := act.age / act.life
			for side: float in [-1.0, 1.0]:
				var bud := act.at + Vector2(side * act.reach * (1.0 - share), -2)
				drawer.px_line(bud, bud + Vector2(side * 4, 0), tone().dim)
				drawer.leaf(bud, side > 0.0, tone().hot, tone())
		&"vines":
			var vines: Vines = drawer.shape_of(act) as Vines
			if vines != null:
				if act.age < 0.85:
					for at: Vector2 in vines.marks:
						_draw_briar_mark(at, act.age)
				for i: int in vines.vines.size():
					_draw_vine(act, vines, vines.vines[i], i)
		&"briar":
			_draw_briars(act)
		&"blossom":
			var blooms: Blooms = drawer.shape_of(act) as Blooms
			if blooms != null and (act.age < act.life * 0.8 or not DrawerMath.blinked(act.age)):
				for over: Vector2 in blooms.over:
					_draw_blossom(act.age, over)


## True for an effect that is one bite of the thorns: once, on the floor, hurting.
static func _is_bite(effect: AbilityEffect) -> bool:
	return (
		effect.lands == AbilityEffect.Lands.GROUND
		and effect.does == AbilityEffect.Does.DAMAGE
		and effect.repeats == 1
	)


## The briars across [param briar]'s reach: each one's height and lean.
func _briars(briar: ClassDrawer.Act) -> Briars:
	var made := Briars.new()
	var rng: RandomNumberGenerator = drawer.rng()
	var right: int = roundi(briar.at.x + briar.reach)
	var i: int = 0
	for x: int in range(roundi(briar.at.x - briar.reach), right + 1, BRIAR_STEP):
		i += 1
		made.briars.append(
			Vector3(x, 1.0 if rng.randf() < 0.5 else 0.0, 1.0 if i % 2 == 0 else -1.0)
		)
	return made


## How tall the thornsnare's vines stand now against their full height: growing, held, then sinking.
static func _grown(act: ClassDrawer.Act) -> float:
	var grown: float = 1.0 - pow(1.0 - clampf(act.age / GROW, 0.0, 1.0), 2.0)
	if act.end_tick < 0:
		grown *= clampf((act.life - act.age) / SINK, 0.0, 1.0)
	return grown


## How far open a bloom is at [param age] that opens [param soon] before a bite at [param bite]
## (none below 0), until the bite is over.
static func _opened(age: float, bite: float, soon: float) -> float:
	if bite <= 0.0 or age < bite - soon or age >= bite + BITE_LIFE:
		return 0.0
	return clampf((age - bite + soon) / BLOOM_OPEN, 0.0, 1.0)


## The x of [param vine] (of [param act], the [param index]th) [param y] pixels up, at
## [param height] tall.
static func _vine_x(
	act: ClassDrawer.Act, vine: Vector4, index: int, y: int, height: float
) -> float:
	var sway: float = sin(y * 0.6 + index * 2.0 + act.age * 2.5) * SWAY * (y / height)
	var up: float = y / height
	return vine.x + roundf(vine.z * up * up) + roundf(sway)


## A vine wavering up out of the floor toward its target, leaves on its stem, a bloom at its tip
## before a bite and thorns biting toward the target at one.
func _draw_vine(act: ClassDrawer.Act, vines: Vines, vine: Vector4, index: int) -> void:
	var height: float = vine.y * _grown(act)
	if height < 1.0:
		return
	var floor_y: float = roundf(act.at.y) - 1.0
	var tall: int = ceili(height)
	for y: int in tall:
		var x: float = _vine_x(act, vine, index, y, height)
		drawer.px(Vector2(x, floor_y - y), tone().colour)
		if y % 4 == 2:
			var side: float = 1.0 if y % 8 < 4 else -1.0
			var bud := Vector2(x + side, floor_y - y)
			drawer.px(bud, tone().dim)
			drawer.px(bud + Vector2(side, -1), tone().colour)
	var bite: float = act.age - vines.bitten
	if bite < BITE_LIFE:
		var white: bool = bite < BITE_LIFE * 0.4
		for y: int in range(BITE_STEP, tall - 1, BITE_STEP):
			var side: float = signf(vine.z) if vine.z != 0.0 else (1.0 if y % 2 == 1 else -1.0)
			var x: float = _vine_x(act, vine, index, y, height)
			drawer.px(Vector2(x + side, floor_y - y), Color.WHITE if white else tone().hot)
			drawer.px(Vector2(x + side * 2.0, floor_y - y), tone().hot)
	var bloom: float = maxf(
		_opened(act.age, vines.due.x, vine.w), _opened(act.age, vines.due.y, vine.w)
	)
	if bloom <= 0.0:
		return
	var tip := Vector2(_vine_x(act, vine, index, tall - 1, height), floor_y - tall + 1)
	drawer.px(tip, tone().hot)
	if vines.left == 1 and vines.due.y > 0.0:
		for side: float in [-1.0, 1.0]:
			drawer.px_line(tip, tip + Vector2(3 * side * bloom, -2 * bloom), tone().colour)
	if bloom > 0.4:
		drawer.px(tip + Vector2.LEFT, tone().dim)
		drawer.px(tip + Vector2.RIGHT, tone().dim)
		drawer.px(tip + Vector2.UP, tone().dim)


## Low briars across the reach; at a landing, biting, their thorns hot.
func _draw_briars(act: ClassDrawer.Act) -> void:
	var briars: Briars = drawer.shape_of(act) as Briars
	if briars == null:
		return
	var floor_y: float = roundf(act.at.y) - 1.0
	var bite: float = act.age - briars.bitten
	var tip: Color = Color.WHITE if bite < BRIAR_BITE * 0.3 else tone().hot
	for i: int in briars.briars.size():
		var briar: Vector3 = briars.briars[i]
		var x: float = briar.x
		var lean: float = briar.z
		drawer.px(Vector2(x, floor_y), tone().dim)
		drawer.px(Vector2(x - lean, floor_y - 1.0), tone().dim)
		if bite < BRIAR_BITE:
			drawer.px(Vector2(x + lean, floor_y - 1.0 - briar.y), tip)
			drawer.px_line(
				Vector2(x + lean, floor_y - 2.0 - briar.y),
				Vector2(
					x + lean * 2.0, floor_y - 2.0 - briar.y - 4.0 * sin(PI * bite / BRIAR_BITE)
				),
				tone().hot
			)
			continue
		drawer.px(Vector2(x + lean, floor_y - 1.0), tone().colour)
		if briar.y > 0.0:
			drawer.px(Vector2(x + lean, floor_y - 2.0), tone().dim)


## A bloom opening over an ally, [param age] seconds old, at [param at], a leaf drifting up.
func _draw_blossom(age: float, at: Vector2) -> void:
	var opened: float = clampf(age / BLOOM_OPEN, 0.0, 1.0)
	drawer.px(at, tone().hot)
	if opened > 0.4:
		drawer.px(at + Vector2.LEFT, tone().dim)
		drawer.px(at + Vector2.RIGHT, tone().dim)
		drawer.px(at + Vector2.UP, tone().dim)
		drawer.px(at + Vector2.DOWN, tone().dim)
	for i: int in 5:
		var petal := Vector2.UP.rotated(TAU * i / 5.0 + age * 1.8)
		drawer.px_line(at + petal, at + petal * 3.5 * opened, tone().colour)
	drawer.px(at, tone().hot)
	if opened >= 1.0:
		drawer.px(at + Vector2(-1, -1), tone().colour)
		drawer.px(at + Vector2(1, -1), tone().colour)
	var leaf := Vector2(at.x + sin(age * 5.0) * 2.0, at.y - 2.0 - age * BLOSSOM_RISE)
	drawer.leaf(leaf, cos(age * 5.0) > 0.0, tone().colour, tone())


## Where the blossom's bloom over ally [param id] opens: just over its head, hat and all.
func bloom_over(id: int) -> Vector2:
	return drawer.head_of(id) - Vector2(0.0, 3.0)


func _draw_briar_mark(at: Vector2, age: float) -> void:
	var width := 11.0 - DrawerMath.ease_out(minf(age * 3.0, 1.0)) * 6.0
	for side: float in [-1.0, 1.0]:
		var barb := at + Vector2(side * width, 0.0)
		for turn: float in [-1.0, 1.0]:
			drawer.px_line(barb, barb + Vector2(side * 4, turn * 4), tone().colour)
		drawer.px_line(barb, barb - Vector2(side * 2, 0), tone().hot)
