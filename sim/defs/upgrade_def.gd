class_name UpgradeDef
extends ContentDef
## A party-wide upgrade bought with gold, rank by rank, on the Camp's shelf or the Colony's. Each
## rank adds [member per_rank] to one stat's multiplier; the next rank costs
## [code]base_cost * cost_growth ^ rank[/code]. One .tres file per upgrade under
## res://data/upgrades.

## What an upgrade raises. [code]XP[/code] multiplies every XP a hero is given; [code]SWAP[/code]
## takes [member per_rank] a rank off [constant Upgrades.SWAP_RATE] ([method Upgrades.swap_rate]);
## [code]BENCH_XP[/code] is the share of the heroes' XP each benched hero is given too
## ([method Upgrades.bench_share]), [code]FORAGE[/code] the share more of every resource for each
## benched hero ([method Upgrades.forage_bonus]) and [code]AWAY[/code] the real hours of time away
## played back over [constant Upgrades.AWAY_HOURS] ([method Upgrades.away_hours]).
enum Stat { DAMAGE, HEALTH, REST_HEALING, TRAVEL_SPEED, GOLD, XP, SWAP, BENCH_XP, FORAGE, AWAY }
## Which shelf of the Camp window lists it.
enum Shelf { CAMP, COLONY }

@export var id: StringName
@export var display_name: String
@export var description: String  # one short line, e.g. "+5% damage and healing"
@export var order: int  # position in the shop, lowest first
@export var stat: Stat
@export var per_rank: float
@export var base_cost: int
@export var cost_growth: float
@export var max_rank: int
## The resource the later ranks also cost, a [ResourceDef] id; empty when
## [member every_resource] is on.
@export var resource: StringName
## The first rank (counting from 0) that also costs the resource: the ranks before it cost gold
## alone.
@export var resource_from_rank: int = 3
## The resource rank [member resource_from_rank] costs; each later rank costs
## [member resource_growth] times the one before.
@export var resource_base: int
## How much each rank's resource price grows on the one before, above 1: its own rate, apart from
## the gold's [member cost_growth].
@export var resource_growth: float = 1.5
## What the upgrade raises, in a few words for the shop's line of numbers:
## "Damage and healing". A view hint: no rule reads it.
@export var gives: String
@export var shelf: Shelf = Shelf.CAMP
## The area whose guardian, once beaten, opens the upgrade to be bought; empty, open from the
## start.
@export var opened_by: StringName
## The journal's line as the upgrade opens ("Deep Lore can be studied"); needed with
## [member opened_by].
@export var opened_line: String = ""
## True when a rank's resource price ([method resource_cost_at]) is that many of each resource
## there is, [member resource] empty.
@export var every_resource: bool = false


## The price of rank [param rank] + 1, or -1 when [param rank] is the maximum or beyond.
func cost_at(rank: int) -> int:
	if rank < 0 or rank >= max_rank:
		return -1
	return roundi(base_cost * pow(cost_growth, rank))


## The resource the step from rank [param rank] to the next costs: 0 before
## [member resource_from_rank],
## [code]resource_base * resource_growth ^ (rank - resource_from_rank)[/code] from it, and -1
## when [param rank] is the maximum or beyond (as [method cost_at]).
func resource_cost_at(rank: int) -> int:
	if rank < 0 or rank >= max_rank:
		return -1
	if rank < resource_from_rank:
		return 0
	return roundi(resource_base * pow(resource_growth, rank - resource_from_rank))


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the upgrade is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(
		id, display_name, description, "description"
	)
	if gives.is_empty():
		problems.append("gives is empty")
	if per_rank <= 0.0:
		problems.append("per_rank %s is not above 0" % per_rank)
	if base_cost < 1:
		problems.append("base_cost %d is below 1" % base_cost)
	if cost_growth <= 1.0:
		problems.append("cost_growth %s is not above 1" % cost_growth)
	if max_rank < 1:
		problems.append("max_rank %d is below 1" % max_rank)
	if every_resource and resource != &"":
		problems.append("every_resource with resource '%s' named" % resource)
	elif not every_resource and Content.resource_def(resource) == null:
		problems.append("resource: unknown resource '%s'" % resource)
	if opened_by != &"" and Content.area(opened_by) == null:
		problems.append("opened_by: unknown area '%s'" % opened_by)
	if opened_by != &"" and opened_line.is_empty():
		problems.append("opened_by '%s' with no opened_line" % opened_by)
	if resource_from_rank < 0:
		problems.append("resource_from_rank %d is below 0" % resource_from_rank)
	if resource_base < 1:
		problems.append("resource_base %d is below 1" % resource_base)
	if resource_growth <= 1.0:
		problems.append("resource_growth %s is not above 1" % resource_growth)
	return problems
