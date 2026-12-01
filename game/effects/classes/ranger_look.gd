class_name RangerLook
extends RefCounted
## The look of one of the Ranger's abilities: what [RangerDrawer] hands the ability's events and
## acts to. It begins a few acts a use through [member drawer], works out once as each begins
## whatever of its shape does not change (kept with [method RangerDrawer.keep]), and draws them
## with the drawer's px functions.

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3

var drawer: RangerDrawer


func _init(by: RangerDrawer) -> void:
	drawer = by


## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its effects that come later has landed and reached someone, fighter [param reached]
## first: [param augment] is the id of the augment that adds [param effect], or the ability's own
## id for one of its own.
func landed(_event: SimEvent, _effect: AbilityEffect, _augment: StringName, _reached: int) -> void:
	pass


## A blow or heal ([param event]) was credited to the ability.
func struck(_event: SimEvent) -> void:
	pass


## [param act] has aged by [param delta] game seconds.
func tick(_act: ClassDrawer.Act, _delta: float) -> void:
	pass


## The fight is over and [param act], which waits on it, is about to end: what of it is still
## under way may be let play out (its end tick put back to -1).
func ending(_act: ClassDrawer.Act) -> void:
	pass


## Draws [param act] as it is at its age.
func draw(_act: ClassDrawer.Act) -> void:
	pass


## The colours of the class.
func tone() -> DeepglowTone:
	return drawer.tone()


## The effect among [param ability]'s that lands on the floor again and again (a patch), or null.
static func patch_of(ability: AbilityDef) -> AbilityEffect:
	for effect: AbilityEffect in ability.effects:
		if effect.lands == AbilityEffect.Lands.GROUND and effect.repeats > 1:
			return effect
	return null


## The tick of the last landing of [param effect], laid at tick [param from].
static func last_landing(effect: AbilityEffect, from: int) -> int:
	var wait: int = Combatant.seconds_to_ticks(effect.delay)
	var every: int = Combatant.seconds_to_ticks(effect.every)
	return from + wait + (maxi(effect.repeats, 1) - 1) * every
