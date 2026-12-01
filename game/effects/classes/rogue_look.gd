class_name RogueLook
extends RefCounted
## The look of one of the Rogue's abilities: what [RogueDrawer] hands the ability's events and
## acts to. It begins a few acts a use through [member drawer], works out once as each begins
## whatever of its shape does not change (kept with [method RogueDrawer.keep]), and draws them
## with the drawer's px functions.

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3

var drawer: RogueDrawer


func _init(by: RogueDrawer) -> void:
	drawer = by


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its effects that come later has landed and reached someone, fighter [param reached]
## first: [param augment] is the id of the augment that adds [param effect], or the ability's own
## id for one of its own. [param felled] is true if the landing's events tell of the fighter it
## reached first dying.
func landed(
	_event: SimEvent, _effect: AbilityEffect, _augment: StringName, _reached: int, _felled: bool
) -> void:
	pass


## A blow or heal ([param event]) was credited to the ability.
func struck(_event: SimEvent) -> void:
	pass


## A status of the ability's ([param event], a STATUS_BEGAN from its user) began, outside a later
## landing.
func status(_event: SimEvent) -> void:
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


## The tick of the last landing of [param effect], laid at tick [param from].
static func last_landing(effect: AbilityEffect, from: int) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay)
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return from + wait + (maxi(effect.repeats, 1) - 1) * every


## The first effect [param augment_id] adds, if [param ability] (as its user holds it) has it;
## null otherwise.
static func added_by(ability: AbilityDef, augment_id: StringName) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	for augment: AugmentDef in plain.augments:
		if augment.id == augment_id and not augment.adds.is_empty():
			return augment.adds[0] if ability.effects.has(augment.adds[0]) else null
	return null
