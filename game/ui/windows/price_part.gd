class_name PricePart
extends RefCounted
## One resource of an upgrade's price as its buy button ([PriceButton]) shows it: which, whether
## the party holds enough of it, and the number beside its icon. Held or paid for by the swap it
## says the amount asked ([code]8[/code]); lacking, what is held of it ([code]3/8[/code]).

## HELD: the party has enough. COVERED: it has not, but the Trade Post's swap pays the rest.
## LACKING: it has not, and nothing does.
enum State { HELD, COVERED, LACKING }

## From this many on an amount is told in whole thousands ("42k"); from [constant TENTHS_FROM] in
## thousands and tenths ("1.2k").
const THOUSANDS_FROM: int = 10_000
const TENTHS_FROM: int = 1000

var id: StringName
var state: State
var words: String
## The UI pixels [member words] ink.
var words_wide: float


func _init(resource: StringName, stands: State, held: int, asked: int) -> void:
	id = resource
	state = stands
	words = short(asked, true)
	if state == State.LACKING:
		words = "%s/%s" % [short(held, false), words]
	words_wide = UiText.width(words) - UiText.SPACING


## The resources of a price of [param needed] of [param def]'s own resource, or of every one, in
## the purse's order; empty for a price in gold alone. [param covered] says whether the party holds
## or can swap for all of it ([method Upgrades.has_resource_for]).
static func of_price(def: UpgradeDef, needed: int, party: Party, covered: bool) -> Array[PricePart]:
	var parts: Array[PricePart] = []
	if needed <= 0:
		return parts
	for resource: StringName in Content.resource_ids():
		if asks(def, resource):
			var held: int = party.resource(resource)
			parts.append(PricePart.new(resource, state_of(held, needed, covered), held, needed))
	return parts


## True when a price of [param def] asks resource [param resource].
static func asks(def: UpgradeDef, resource: StringName) -> bool:
	return def.every_resource or def.resource == resource


static func state_of(held: int, asked: int, covered: bool) -> State:
	if held >= asked:
		return State.HELD
	return State.COVERED if covered else State.LACKING


## [param count] as a part tells it: whole below [constant TENTHS_FROM], then to a tenth of a
## thousand, and from [constant THOUSANDS_FROM] to a whole one, up or down. What is asked goes up
## and what is held down, so a part that is short never reads as enough.
static func rounded(count: int, up: bool) -> int:
	var unit: int = 1
	if count >= THOUSANDS_FROM:
		unit = 1000
	elif count >= TENTHS_FROM:
		unit = 100
	return (count + unit - 1 if up else count) / unit * unit


## [param count] [method rounded], in words: [code]950[/code], [code]1.2k[/code],
## [code]42k[/code].
static func short(count: int, up: bool) -> String:
	var told: int = rounded(count, up)
	if told < THOUSANDS_FROM:
		return UiFormat.short_count(told, up, TENTHS_FROM)
	return "%dk" % (told / 1000)
