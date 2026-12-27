class_name AbilityCredit
extends RefCounted
## The line the tally counts a blow or a heal under, by what its event says dealt it
## ([member SimEvent.ability_id], [member SimEvent.status]): a key for it, and the key's name on
## screen. From the same events it keeps the statuses on every fighter.

## The names of ordinary strikes and heals, as the tally shows them.
const STRIKES: String = "Strikes"
const HEALS: String = "Heals"
## The name, and the key, of what a hero's buffs added to the blows of others ([BuffCredit]).
const BUFFS: String = "Buffs"

## The statuses on every fighter, kept from the events observed.
var statuses: StatusBook = StatusBook.new()

## The last HIT, HEALED or MISSED observed; null before the first.
var _blow: SimEvent


## Reads [param event]: what it says of statuses, and a blow, a heal or a miss for [method key].
func observe(event: SimEvent) -> void:
	statuses.observe(event)
	match event.kind:
		SimEvent.Kind.HIT, SimEvent.Kind.HEALED, SimEvent.Kind.MISSED:
			_blow = event


## A key for what the last blow or heal was, the same for every blow of that kind: an ability's
## id, whenever it landed, "status:<kind>", or "" for an ordinary strike or heal.
func key() -> String:
	if _blow == null:
		return ""
	return "status:%d" % _blow.status if _blow.status >= 0 else String(_blow.ability_id)


## The name the screen gives [param credit_key] (see [method key]); [param healing] chooses the
## name of an ordinary heal over a strike's.
static func name_of(credit_key: String, healing: bool) -> String:
	if credit_key.is_empty():
		return HEALS if healing else STRIKES
	if credit_key == BUFFS:
		return BUFFS
	if credit_key.begins_with("status:"):
		return ShownStatus.status_name(int(credit_key.get_slice(":", 1)))
	var ability: AbilityDef = ability_of(StringName(credit_key))
	return ability.display_name if ability != null else credit_key


## The ability [param id] names in the data; null for none.
static func ability_of(id: StringName) -> AbilityDef:
	return Content.ability(id)
