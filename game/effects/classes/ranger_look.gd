class_name RangerLook
extends AbilityLook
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


## The colours of the class.
func tone() -> DeepglowTone:
	return drawer.tone()


## The effect among [param ability]'s that lands on the floor again and again (a patch), or null.
static func patch_of(ability: AbilityDef) -> AbilityEffect:
	for effect: AbilityEffect in ability.effects:
		if effect.lands == AbilityEffect.Lands.GROUND and effect.repeats > 1:
			return effect
	return null
