class_name MageLook
extends RefCounted
## The look of one of the Mage's abilities: what [MageDrawer] hands the ability's events and acts
## to. It begins a few acts a use through [member drawer], works out once as each begins
## whatever of its shape does not change (kept with [method MageDrawer.keep]), and draws them
## with the drawer's runs.

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3
## Seconds a four-pointed flash's arms take to shrink away.
const FLASH_LIFE: float = 0.35

var drawer: MageDrawer


func _init(by: MageDrawer) -> void:
	drawer = by


## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its effects that come later has landed and reached [param count] fighters, their ids
## [method MageDrawer.reached] from [param first] on: [param augment] is the id of the augment
## that adds [param effect], or the ability's own id for one of its own.
func landed(
	_event: SimEvent, _effect: AbilityEffect, _augment: StringName, _first: int, _count: int
) -> void:
	pass


## A blow or heal ([param event]) was credited to the ability.
func struck(_event: SimEvent) -> void:
	pass


## A status of the ability's ([param event], a STATUS_BEGAN from its user) began, outside a later
## landing.
func status(_event: SimEvent) -> void:
	pass


## A later effect of the ability was laid ([param event], an EFFECT_LAID from its user, its
## [code]x[/code] where it will land).
func laid(_event: SimEvent) -> void:
	pass


## A status of the ability's ended ([param event], a STATUS_ENDED).
func status_ended(_event: SimEvent) -> void:
	pass


## [param act] has aged by [param delta] game seconds.
func tick(_act: ClassDrawer.Act, _delta: float) -> void:
	pass


## The fight is over. An act that waits on it is let end with it (its end tick set to 0 or above);
## one under way is let play out (its end tick -1, its life to when it is done).
func ending(_act: ClassDrawer.Act) -> void:
	pass


## Draws [param act] as it is at its age.
func draw(_act: ClassDrawer.Act) -> void:
	pass


## The colours of the class.
func tone() -> DeepglowTone:
	return drawer.tone()


## Lets [param act] play out to its age [param done] rather than wait on the fight; with nothing
## left to play, it ends with the fight.
static func play_out(act: ClassDrawer.Act, done: float) -> void:
	if act.age < done:
		act.end_tick = -1
		act.life = done
	else:
		act.end_tick = 0


## The tick of the last landing of [param effect], laid at tick [param from].
static func last_landing(effect: AbilityEffect, from: int) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay)
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return from + wait + (maxi(effect.repeats, 1) - 1) * every


## The effect [param augment_id] adds as [param ability] (as its user holds it) has it, or null
## when it is not held.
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


## The ability's own effect that comes later and does [param does], as held, or null.
static func own_later(ability: AbilityDef, does: AbilityEffect.Does) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	for i: int in mini(plain.effects.size(), ability.effects.size()):
		var effect: AbilityEffect = ability.effects[i]
		if effect.does == does and effect.comes_later():
			return effect
	return null


## A four-pointed flash [param since] seconds old at [param at], its arms [param long] pixels at
## first, shrinking over [constant FLASH_LIFE].
func flash_at(at: Vector2, since: float, long: float) -> void:
	if since < 0.0 or since >= FLASH_LIFE:
		return
	var share: float = since / FLASH_LIFE
	var arm: float = 1.0 + (long - 1.0) * (1.0 - share)
	drawer.flash(at, arm, arm * 0.45, tone().colour, 3 if share < 0.35 else 1)


## Eases [param share] (0 to 1) out.
static func ease_out(share: float) -> float:
	var left: float = 1.0 - clampf(share, 0.0, 1.0)
	return 1.0 - left * left


## The effects an augmented ability holds may be copies (a widened radius): the same effect is
## one with the same delay, repeats, does and status.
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
