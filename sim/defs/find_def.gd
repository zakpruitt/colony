class_name FindDef
extends ContentDef
## Something a trip that runs its whole length may turn up ([Gathering]), drawn by [member weight]
## among the finds, and given with the trip's haul when it is collected. One .tres file per find
## under res://data/finds.

## What a find gives: gold worth [member amount] average kills of the party's stage; that many
## percent more of the trip's haul; or that many of a workshop's material for every
## [constant MATERIAL_MINUTES] game minutes of the trip, at least 1.
enum Kind { GOLD, HAUL, MATERIAL }

## The game minutes of trip that each [member amount] of a MATERIAL find is given for.
const MATERIAL_MINUTES: int = 180

@export var id: StringName
@export var display_name: String
@export var order: int  # its place among the finds, lowest first
## Its share among the finds: the chance it is the one found is this over all of theirs.
@export var weight: int
@export var kind: Kind
@export var amount: int


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the find is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(id, display_name)
	if weight < 0:
		problems.append("weight %d is below 0" % weight)
	if amount < 1:
		problems.append("amount %d is below 1: a find gives something" % amount)
	return problems


## A find drawn by weight from [param rng], one number drawn; a MATERIAL find counts only when
## [param material_open] (a workshop is built). &"" when every weight is 0.
static func draw(rng: SimRng, material_open: bool) -> StringName:
	var total: int = 0
	for find_id: StringName in Content.find_ids():
		total += Content.find(find_id).weight_now(material_open)
	if total <= 0:
		return &""
	var pick: int = rng.next_int(0, total - 1)
	for find_id: StringName in Content.find_ids():
		pick -= Content.find(find_id).weight_now(material_open)
		if pick < 0:
			return find_id
	return &""


## [member weight], or 0 for a MATERIAL find while no workshop is built.
func weight_now(material_open: bool) -> int:
	if kind == Kind.MATERIAL and not material_open:
		return 0
	return maxi(weight, 0)
