class_name RogueLook
extends AbilityLook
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


## The colours of the class.
func tone() -> DeepglowTone:
	return drawer.tone()


## The first effect [param augment_id] adds, as the augment has it, if [param ability] (as its
## user holds it) holds that very effect; null otherwise, a widened copy too. Unlike
## [method DrawerEffects.added_by], which answers the held copy, a widened one included.
static func added_unchanged(ability: AbilityDef, augment_id: StringName) -> AbilityEffect:
	var plain: AbilityDef = Content.ability(ability.id)
	if plain == null:
		return null
	for augment: AugmentDef in plain.augments:
		if augment.id == augment_id and not augment.adds.is_empty():
			return augment.adds[0] if ability.effects.has(augment.adds[0]) else null
	return null
