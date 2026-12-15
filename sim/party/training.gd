class_name Training
extends RefCounted
## The heroes' training commands: taking a talent node, spending paragon points and a fresh
## start. A field of [Simulation] with its own queue, as [Roster] is: a command waits for the next
## step, which applies them in the order asked.

## A fresh start costs this much gold per level of the hero.
const _RESET_GOLD_PER_LEVEL: int = 100

var _party: Party
var _expedition: Expedition
## The commands asked for and not yet applied, in order.
var _asked: Array[Asked] = []
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


## One command waiting for the step.
class Asked:
	enum Kind { TAKE, PARAGON, RESET }

	var kind: Kind
	var hero_id: int
	## The node, for [constant Kind.TAKE].
	var ability_id: StringName
	## The stat, and how many points at most, for [constant Kind.PARAGON].
	var stat: TrainingDef.Stat
	var count: int = 1

	func _init(
		kind_in: Kind,
		hero: int,
		node: StringName = &"",
		stat_in: TrainingDef.Stat = TrainingDef.Stat.POWER
	) -> void:
		kind = kind_in
		hero_id = hero
		ability_id = node
		stat = stat_in


func _init(party: Party, expedition: Expedition) -> void:
	_party = party
	_expedition = expedition
	_none.make_read_only()


## Asks hero [param hero_id] to spend a talent point on node [param ability_id] at the next step.
## It is taken then if the hero has an unspent point and the node is open in its tree
## ([method Hero.can_take]), with [constant SimEvent.Kind.TALENT_TAKEN]; the hero fights with it
## from its next fight on. Otherwise nothing happens.
func take_talent(hero_id: int, ability_id: StringName) -> void:
	_asked.append(Asked.new(Asked.Kind.TAKE, hero_id, ability_id))


## Asks hero [param hero_id] to put [param count] paragon points into [param stat] at the next
## step: as many as it has, up to [param count], with one
## [constant SimEvent.Kind.PARAGON_SPENT] if any went in; a hero in a fight fights on with the
## new numbers. With none, nothing happens.
func spend_paragon(hero_id: int, stat: TrainingDef.Stat, count: int = 1) -> void:
	var asked := Asked.new(Asked.Kind.PARAGON, hero_id, &"", stat)
	asked.count = count
	_asked.append(asked)


## Asks for a fresh start for hero [param hero_id] at the next step: for
## [method reset_price] in gold, every node it took is given back as an unspent
## talent point, with [constant SimEvent.Kind.TALENTS_RESET].
## Paragon points stay. Nothing happens during a fight, without the gold, or with no node taken.
func reset_talents(hero_id: int) -> void:
	_asked.append(Asked.new(Asked.Kind.RESET, hero_id))


## The gold a fresh start for [param hero] costs.
static func reset_price(hero: Hero) -> int:
	return _RESET_GOLD_PER_LEVEL * hero.level


## Called by [method Simulation.step] after the camp's purchases: applies the commands asked for,
## in order. Returns the events, stamped [param tick]; on a step with nothing asked, a shared
## read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	if _asked.is_empty():
		return _none
	var events: Array[SimEvent] = []
	var asked: Array[Asked] = _asked
	_asked = []
	for entry: Asked in asked:
		var hero: Hero = _party.hero(entry.hero_id)
		if hero == null:
			continue
		match entry.kind:
			Asked.Kind.TAKE:
				_take(hero, entry.ability_id, tick, events)
			Asked.Kind.PARAGON:
				_paragon(hero, entry, tick, events)
			Asked.Kind.RESET:
				_reset(hero, tick, events)
	return events


func _take(hero: Hero, ability_id: StringName, tick: int, events: Array[SimEvent]) -> void:
	if not hero.take_talent(ability_id):
		return
	var event := SimEvent.new(SimEvent.Kind.TALENT_TAKEN, tick, hero.id, -1, hero.talent_points())
	event.ability_id = ability_id
	events.append(event)


## Puts the paragon points of [param hero] that [param entry] asks for into its stat. A hero in a
## fight fights on with the new numbers; more maximum health leaves the health it has as it is.
func _paragon(hero: Hero, entry: Asked, tick: int, events: Array[SimEvent]) -> void:
	var stat: TrainingDef.Stat = entry.stat
	if hero.paragon.spend(stat, entry.count) <= 0:
		return
	var fight: Battle = _expedition.battle
	var fighter: Combatant = fight.combatant(hero.id) if fight != null else null
	if fighter != null:
		var grown: Combatant = hero.combatant()
		fighter.max_health = grown.max_health
		fighter.damage = grown.damage
		fighter.heal_power = grown.heal_power
		fighter.attack_interval_ticks = grown.attack_interval_ticks
	var position: int = Content.training_ids().find(TalentRules.stat_def(stat).id)
	var rank: int = hero.paragon.rank(stat)
	events.append(SimEvent.new(SimEvent.Kind.PARAGON_SPENT, tick, hero.id, position, rank))


func _reset(hero: Hero, tick: int, events: Array[SimEvent]) -> void:
	var price: int = reset_price(hero)
	if _expedition.battle != null or hero.talents().is_empty() or price > _party.gold:
		return
	_party.gold -= price
	hero.reset_talents()
	events.append(SimEvent.new(SimEvent.Kind.TALENTS_RESET, tick, hero.id, -1, price))
