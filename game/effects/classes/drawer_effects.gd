class_name DrawerEffects
extends RefCounted
## What the class drawers' looks ask of an ability's effects: when an effect that comes later
## lands for the last time, and which of the effects a hero holds an augment added or the ability
## has of its own; and what looks of more than one class draw: a wave along the floor, a halo.
## Static functions only.

## A halo: its seconds, and its half-width at first and at most (its half-height is half that).
const HALO_LIFE: float = 0.45
const HALO_FROM: float = 4.0
const HALO_MOST: float = 10.0


## The tick of the last landing of [param effect], its ability used at tick [param from]: the
## tick of its last EFFECT_LANDED. As [method BattleEchoes.lay] lays it, an effect with no delay
## lands first in the tick it is laid, one with a delay that many ticks on (at least one).
static func last_landing(effect: AbilityEffect, from: int) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay) if effect.delay > 0.0 else 0
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return from + wait + (maxi(effect.repeats, 1) - 1) * every


## The effect [param augment_id] adds as [param ability] (as its user holds it, widened or not)
## has it, or null when it is not held. The held effects are the ability's own, then each held
## augment's adds in order: an augment is held if the next of them is its first add.
static func added_by(ability: AbilityDef, augment_id: StringName) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	var index: int = plain.effects.size()
	for augment: AugmentDef in plain.augments:
		var held: bool = not augment.adds.is_empty() and index < ability.effects.size()
		held = held and _same(augment.adds[0], ability.effects[index])
		if augment.id == augment_id:
			return ability.effects[index] if held else null
		if held:
			index += augment.adds.size()
	return null


## The ability's own effect that comes later and does [param does], as [param ability] (as its
## user holds it) has it, or null.
static func own_later(ability: AbilityDef, does: AbilityEffect.Does) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	for i: int in mini(plain.effects.size(), ability.effects.size()):
		var effect: AbilityEffect = ability.effects[i]
		if effect.does == does and effect.comes_later():
			return effect
	return null


## The effects an augmented ability holds may be copies (a widened radius): the same effect is
## one with the same delay, repeats, landing and does, and the same status as strong for as long
## (two augments of one ability may put on one status).
static func _same(a: AbilityEffect, b: AbilityEffect) -> bool:
	if a == b:
		return true
	return (
		a.delay == b.delay
		and a.repeats == b.repeats
		and a.lands == b.lands
		and a.does == b.does
		and a.status == b.status
		and a.seconds == b.seconds
		and a.amount == b.amount
	)


## A wave along the floor of [param drawer], in [param worn]'s colours (the look's own), from
## [param x] out to [param half] pixels each way, [param since] seconds into its [param life]: two
## short bands on the floor's top row running out to their ends, shortening as they go, the tone's
## colour over their outer ends. Outside its life it reads nothing.
static func floor_wave(
	drawer: ClassDrawer,
	x: float,
	since: float,
	life: float,
	half: float,
	worn: DeepglowTone,
) -> void:
	if since < 0.0 or since >= life:
		return
	var share: float = since / life
	var reach: int = roundi(half * DrawerMath.ease_out(share))
	var band: int = maxi(roundi(half * 0.3 * (1.0 - share)), 1) + 1
	var row: int = roundi(ClassDrawer.floor_of(drawer)) - 1
	var mid: int = roundi(x)
	var from: int = maxi(reach - band, 0)
	var edge: int = mini(3, reach - from)
	drawer.px_rect(Rect2i(mid + from, row, reach - from + 1, 1), worn.hot)
	drawer.px_rect(Rect2i(mid - reach, row, reach - from + 1, 1), worn.hot)
	drawer.px_rect(Rect2i(mid + reach - edge, row - 1, edge + 1, 1), worn.colour)
	drawer.px_rect(Rect2i(mid - reach, row - 1, edge + 1, 1), worn.colour)


## A halo about [param centre], in [param worn]'s colours (the look's own), [param since] seconds
## into its [constant HALO_LIFE]: a small ring opening out, hot at first, dashed by
## [param dashed] as it goes, none of it on row [param under] or below it
## ([method DrawerCanvas.ring]).
static func halo(
	drawer: ClassDrawer,
	centre: Vector2,
	since: float,
	worn: DeepglowTone,
	dashed: Vector3,
	under: float = INF
) -> void:
	if since < 0.0 or since >= HALO_LIFE:
		return
	var share: float = since / HALO_LIFE
	var wide: float = roundf(lerpf(HALO_FROM, HALO_MOST, DrawerMath.ease_out(share)))
	var radius := Vector2(wide, maxf(roundf(wide * 0.5), 1.0))
	var colour: Color = worn.hot if share < 0.25 else worn.colour
	drawer.ring(
		centre,
		radius,
		colour,
		dashed if share >= 0.6 else Vector3.ZERO,
		DrawerCanvas.RING_POINTS,
		under
	)
