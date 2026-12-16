class_name DrawerEffects
extends RefCounted
## What the class drawers' looks ask of an ability's effects: when an effect that comes later
## lands for the last time, and which of the effects a hero holds an augment added or the ability
## has of its own; and a wave along the floor. Static functions only.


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
## one with the same delay, repeats, does, status and landing.
static func _same(a: AbilityEffect, b: AbilityEffect) -> bool:
	if a == b:
		return true
	return (
		a.delay == b.delay
		and a.repeats == b.repeats
		and a.does == b.does
		and a.status == b.status
		and a.lands == b.lands
	)


## A wave along the floor of [param drawer], in [param worn]'s colours (a look's own) or else the
## class's, from [param x] out to
## [param half] pixels each way, [param since] seconds into its [param life]: two short bands on
## the floor's top row running out to their ends, shortening as they go, the class colour over
## their outer ends. Outside its life it reads nothing.
static func floor_wave(
	drawer: ClassDrawer,
	x: float,
	since: float,
	life: float,
	half: float,
	worn: DeepglowTone = null,
) -> void:
	if since < 0.0 or since >= life:
		return
	var share: float = since / life
	var reach: int = roundi(half * DrawerMath.ease_out(share))
	var band: int = maxi(roundi(half * 0.3 * (1.0 - share)), 1) + 1
	var row: int = roundi(ClassDrawer.floor_of(drawer)) - 1
	var tone: DeepglowTone = worn if worn != null else drawer.tone()
	var mid: int = roundi(x)
	var from: int = maxi(reach - band, 0)
	var edge: int = mini(3, reach - from)
	drawer.px_rect(Rect2i(mid + from, row, reach - from + 1, 1), tone.hot)
	drawer.px_rect(Rect2i(mid - reach, row, reach - from + 1, 1), tone.hot)
	drawer.px_rect(Rect2i(mid + reach - edge, row - 1, edge + 1, 1), tone.colour)
	drawer.px_rect(Rect2i(mid - reach, row - 1, edge + 1, 1), tone.colour)
