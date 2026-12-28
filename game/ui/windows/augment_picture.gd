class_name AugmentPicture
extends RefCounted
## Which picture stands for an augment on a talent tree ([HeroAbilitiesTab]) and its card: a
## picture of the augment's own id when one is drawn in the augments' sheet or a class's sheet
## (never one of an upgrade, a microskill, a paragon stat or an artifact that shares its id),
## else the picture of what its first added effect does (assets/sprites/ui/pictures_augments.px):
## damage to one, the same repeating, damage landing round a place or a side, the same repeating,
## a heal, a push, a revive, a blow again, a blow undone and each status. One that adds no effect
## has the picture of what it changes of its ability's own: a last blow that is critical, else
## effects that are stronger, else a wider reach.

## The pictures of the kinds that are not a status.
## The sheet of the kinds' pictures, and the name a class's own sheet has.
const SHEET: String = "res://assets/sprites/ui/pictures_augments.png"
const CLASS_SHEET: String = "res://assets/sprites/ui/pictures_%s.png"
const STRIKE: StringName = &"augment_strike"
const STRIKES: StringName = &"augment_strikes"
const BURST: StringName = &"augment_burst"
const BURSTS: StringName = &"augment_bursts"
const HEAL: StringName = &"augment_heal"
const PUSH: StringName = &"augment_push"
const REVIVE: StringName = &"augment_revive"
const REPEAT: StringName = &"augment_repeat"
const UNDO: StringName = &"augment_undo"
const CRITS: StringName = &"augment_crits"
const STRENGTHENS: StringName = &"augment_strengthens"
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
	AbilityEffect.Status.KEEN: &"augment_keen",
	AbilityEffect.Status.BLINDED: &"augment_blinded",
	AbilityEffect.Status.STOPPED: &"augment_stopped",
}

## The ids of the pictures an augment may take for its own, read once.
static var _own: Dictionary[StringName, bool] = {}
static var _read: bool = false


## The id of the picture that stands for [param augment]: its own, or its kind's.
static func of(augment: AugmentDef) -> StringName:
	if augment == null:
		return WIDER
	if _owned().has(augment.id):
		return augment.id
	if augment.adds.is_empty() or augment.adds[0] == null:
		return _of_its_change(augment)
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
		AbilityEffect.Does.REPEAT:
			return REPEAT
		AbilityEffect.Does.UNDO:
			return UNDO
	return STATUSES.get(first.status, WIDER)


## The picture of what [param augment], which adds nothing, changes of its ability's own effects.
static func _of_its_change(augment: AugmentDef) -> StringName:
	if augment.crits:
		return CRITS
	return STRENGTHENS if augment.strengthens > 0.0 else WIDER


## The ids of the pictures drawn in the augments' sheet and in each class's sheet.
static func _owned() -> Dictionary[StringName, bool]:
	if _read:
		return _own
	_read = true
	var paths: Array[String] = [SHEET]
	for class_id: StringName in Content.hero_class_ids():
		paths.append(CLASS_SHEET % class_id)
	for path: String in paths:
		if not UiIcon.SHEETS.has(path):
			continue
		var sheet: PixelSheet = PixelSheet.load_sheet(path)
		if sheet == null:
			continue
		for part: String in sheet.part_names:
			_own[StringName(part)] = true
	return _own
