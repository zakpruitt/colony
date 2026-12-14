class_name AugmentPicture
extends RefCounted
## Which picture stands for an augment on a talent tree ([HeroAbilitiesTab]) and its card: a
## picture of the augment's own id in [UiIcon]'s sheets when one is drawn, else the picture of what
## its first added effect does (assets/sprites/ui/pictures_augments.px): damage to one, the same
## repeating, damage landing round a place or a side, the same repeating, a heal, a push, a revive,
## each status, and one for an augment that adds no effect (it widens its ability).

## The pictures of the kinds that are not a status.
const STRIKE: StringName = &"augment_strike"
const STRIKES: StringName = &"augment_strikes"
const BURST: StringName = &"augment_burst"
const BURSTS: StringName = &"augment_bursts"
const HEAL: StringName = &"augment_heal"
const PUSH: StringName = &"augment_push"
const REVIVE: StringName = &"augment_revive"
const WIDER: StringName = &"augment_wider"
## Where a hit lands that makes it a burst rather than a strike.
const SPREAD: Array[AbilityEffect.Lands] = [
	AbilityEffect.Lands.AROUND_TARGET,
	AbilityEffect.Lands.ALLIES,
	AbilityEffect.Lands.ENEMIES,
	AbilityEffect.Lands.GROUND,
]
## The picture of each status an augment leaves.
const STATUSES: Dictionary[AbilityEffect.Status, StringName] = {
	AbilityEffect.Status.STUNNED: &"augment_stunned",
	AbilityEffect.Status.TAUNTING: &"augment_taunting",
	AbilityEffect.Status.SHIELDED: &"augment_shielded",
	AbilityEffect.Status.BURNING: &"augment_burning",
	AbilityEffect.Status.BLEEDING: &"augment_bleeding",
	AbilityEffect.Status.MENDING: &"augment_mending",
	AbilityEffect.Status.HASTED: &"augment_hasted",
	AbilityEffect.Status.SLOWED: &"augment_slowed",
	AbilityEffect.Status.MIGHTY: &"augment_mighty",
	AbilityEffect.Status.WEAKENED: &"augment_weakened",
	AbilityEffect.Status.MARKED: &"augment_marked",
	AbilityEffect.Status.NIMBLE: &"augment_nimble",
	AbilityEffect.Status.UNTOUCHABLE: &"augment_untouchable",
	AbilityEffect.Status.CHILLED: &"augment_chilled",
}


## The id of the picture that stands for [param augment]: its own, or its kind's.
static func of(augment: AugmentDef) -> StringName:
	if augment == null:
		return WIDER
	if UiIcon.has_picture(augment.id):
		return augment.id
	if augment.adds.is_empty() or augment.adds[0] == null:
		return WIDER
	var first: AbilityEffect = augment.adds[0]
	match first.does:
		AbilityEffect.Does.DAMAGE:
			var many: bool = first.repeats > 1
			if SPREAD.has(first.lands):
				return BURSTS if many else BURST
			return STRIKES if many else STRIKE
		AbilityEffect.Does.HEAL:
			return HEAL
		AbilityEffect.Does.PUSH:
			return PUSH
		AbilityEffect.Does.REVIVE:
			return REVIVE
	return STATUSES.get(first.status, WIDER)
