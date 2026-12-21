class_name DraughtDef
extends ContentDef
## A draught: a boon to the whole party, poured from the camp's store ([method Draughts.pour]),
## that raises one stat's multiplier ([method Upgrades.set_boon]) for a while and then runs out.
## One .tres file per draught under res://data/draughts.

## The stats a draught may raise.
const STATS: Array[UpgradeDef.Stat] = [
	UpgradeDef.Stat.DAMAGE, UpgradeDef.Stat.HEALTH, UpgradeDef.Stat.GOLD, UpgradeDef.Stat.XP
]

@export var id: StringName
@export var display_name: String
@export var order: int  # its place among the draughts, lowest first
## The stat it raises: one of [constant STATS].
@export var stat: UpgradeDef.Stat
## What it adds to the stat's factor: the ranks' sum is multiplied by [code]1 + amount[/code].
@export var amount: float
## How long it runs, in game minutes.
@export var game_minutes: int
## The material ([MaterialDef]) it is poured from.
@export var material: StringName
## How many of [member material] a pour takes from the store.
@export var price: int


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## How long it runs, in ticks.
func ticks() -> int:
	return game_minutes * 60 * Simulation.TICKS_PER_SECOND


## One line per problem; empty when the draught is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(id, display_name)
	if not STATS.has(stat):
		problems.append("stat %d is not damage, health, gold or XP" % stat)
	if amount <= 0.0:
		problems.append("amount %s is not above 0: a draught raises its stat" % amount)
	if game_minutes < 1:
		problems.append("game_minutes %d is below 1: a draught runs a while" % game_minutes)
	if Content.material(material) == null:
		problems.append("material: unknown material '%s'" % material)
	if price < 1:
		problems.append("price %d is below 1: a draught costs something" % price)
	return problems
