class_name Battle
extends RefCounted
## One fight on a chamber floor, played tick by tick.
##
## Each [method step] is one tick: projectiles due this tick land first, then
## every living combatant acts once, heroes first, each side in the order it
## was given. Everything that happens is recorded as a [SimEvent] stamped with
## the battle tick (the first step is tick 1).
##
## The heroes win once no monster stands, though the last of them fell on that very tick. A fight
## nobody has won by [constant MAX_TICKS] ends as the monsters' win, whoever still stands. Nothing
## hurries it before that but a guardian's fury ([constant FURY_SECONDS]).
##
## Two things happen without an event, and the view must not wait for one:
## [br]- When the battle ends, wind-ups still pending, projectiles still in
## flight, effects still waiting to land ([BattleEchoes]) and blows waiting on
## a stopped fighter are dropped.
## [br]- When a target dies, every wind-up aimed at it is cancelled at once.
##
## Abilities follow [BattleAbilities] and statuses [BattleStatuses].

enum Result { ONGOING, HEROES_WON, MONSTERS_WON }
## What dealt some damage: an ordinary strike, an action, a passive or a status.
enum Via { STRIKE, ACTION, PASSIVE, STATUS }

const MAX_TICKS: int = 3000
## Each time this many seconds of the fight have passed, a guardian's fury rises
## ([method Combatant.enrage]).
const FURY_SECONDS: float = 10.0
const _PROJECTILE_SPEED: float = 12.0  # tiles per second
const MELEE_REACH: float = 1.5  # strikes at or under this range land at once
## A damage or heal roll is the base value times a number in this range.
const _ROLL_MIN: float = 0.85
const _ROLL_MAX: float = 1.15
## Slack for comparing positions that were reached by adding up float steps.
const EPSILON: float = 0.0001
const MIN_SPACING: float = 0.6  # tiles between two standing combatants of one side

var tick: int = 0
## The two sides. [member aim] holds these very lists, so they are never reassigned.
var heroes: Array[Combatant]
var monsters: Array[Combatant]
## The effects waiting to land again, in the order they were laid ([BattleEchoes]).
var echoes: Array[BattleEchoes.Echo] = []
## Whom each fighter aims at.
var aim: BattleAim
## The pet that came down with the heroes, or null: no fighter ([BattlePet]).
var pet: BattlePet

var _left: float
var _right: float
var _rng: SimRng
## 1.0 if the heroes face right (toward larger x), -1.0 if they face left.
var _hero_forward: float = 1.0
## Set by [method _station]: true if the place it found is short of the combatant's usual
## striking distance only because standing allies are in the way, so it may strike from there.
var _held_back: bool = false
var _result: Result = Result.ONGOING
var _by_id: Dictionary[int, Combatant] = {}
var _events: Array[SimEvent] = []
var _projectiles: Array[BattleProjectile] = []
## The heroes, then the monsters: the order everyone acts in.
var _fighters: Array[Combatant] = []


## heroes_from_left: true if the heroes enter at `left` and face right. [param pet_id] is the
## pet that comes with the heroes, a [PetDef] id, or &"" for none.
func _init(
	heroes_in: Array[Combatant],
	monsters_in: Array[Combatant],
	left: float,
	right: float,
	heroes_from_left: bool,
	rng: SimRng,
	pet_id: StringName = &""
) -> void:
	heroes = heroes_in.duplicate()
	monsters = monsters_in.duplicate()
	aim = BattleAim.new(heroes, monsters)
	_left = minf(left, right)
	_right = maxf(left, right)
	_rng = rng
	var everyone: Array[Combatant] = heroes + monsters
	everyone.make_read_only()
	_fighters = everyone
	for c: Combatant in _fighters:
		if _by_id.has(c.id):
			push_error("Battle: duplicate combatant id %d; the battle is over" % c.id)
			_result = Result.MONSTERS_WON
			return
		_by_id[c.id] = c
	for c: Combatant in _fighters:
		c.target_id = -1
		c.strike_tick = -1
		c.ready_tick = 0
		c.state = Combatant.State.IDLE if c.health > 0 else Combatant.State.DEAD
		c.reset_abilities()
	_line_up(heroes_from_left)
	if pet_id != &"" and Content.pet(pet_id) != null:
		pet = BattlePet.new(Content.pet(pet_id), heroes, _hero_forward)
		# Answered as a combatant, so what it leaves credits it; in neither side's list.
		_by_id[PetDef.COMBATANT_ID] = pet.fighter
	_check_end()


## Advances the fight by one tick. Does nothing once the battle is over.
func step() -> void:
	if _result != Result.ONGOING:
		return
	tick += 1
	if tick == 1:
		BattleAbilities.fight_starts(self)
	_raise_fury()
	BattleStatuses.pulse(self)
	if not echoes.is_empty():
		BattleEchoes.pulse(self)
	_land_projectiles()
	if pet != null:
		pet.act(self)
	for c: Combatant in _fighters:
		if c.is_alive():
			_act(c)
	_check_end()
	if _result == Result.ONGOING and tick >= MAX_TICKS:
		_result = Result.MONSTERS_WON
	if _result != Result.ONGOING:
		end()


## Ends every status (STATUS_ENDED) and drops every effect still waiting to land. The battle does
## this as it ends.
func end() -> void:
	BattleEchoes.clear(self)
	for c: Combatant in _fighters:
		BattleStatuses.clear(self, c)


## The ticks that an ordinary strike of [param striker]'s flies to [param struck] from where the two
## stand: 0 for a blow, which lands as its wind-up ends.
static func flight_of(striker: Combatant, struck: Combatant) -> int:
	if striker.team != struck.team and striker.attack_range <= MELEE_REACH:
		return 0
	return Combatant.seconds_to_ticks(absf(struck.x - striker.x) / _PROJECTILE_SPEED)


## Who has won, or ONGOING.
func result() -> Result:
	return _result


## The combatant with this id, or null.
func combatant(id: int) -> Combatant:
	return _by_id.get(id, null)


## Everyone in the fight, the heroes then the monsters: the order they act in. The battle's own
## list; read it, never change it.
func fighters() -> Array[Combatant]:
	return _fighters


## The events recorded since the last call, oldest first.
func drain_events() -> Array[SimEvent]:
	var drained: Array[SimEvent] = _events
	_events = []
	return drained


## Records an event stamped with this tick and returns it, for the combat rules.
func record(
	kind: SimEvent.Kind, source: int, target: int = -1, amount: int = 0, flag: bool = false
) -> SimEvent:
	var event := SimEvent.new(kind, tick, source, target, amount, flag)
	_events.append(event)
	return event


## [param c] used [param ability] on [param target]: an ABILITY_USED event, counted in
## [member Combatant.uses].
func record_use(c: Combatant, target: Combatant, ability: AbilityDef) -> void:
	var so_far: int = c.uses.get(ability.id, 0)
	c.uses[ability.id] = so_far + 1
	record(SimEvent.Kind.ABILITY_USED, c.id, target.id).ability_id = ability.id


## True with [param probability], rolled on the battle's own stream.
func roll_chance(probability: float) -> bool:
	return _rng.chance(probability)


## [param source] deals [param target] a blow of [param dealt] damage, landed as
## [method land_blow] does, and returns the damage that got through. [param chain] is how many
## passives deep it is (see [method BattleAbilities.fire]). What dealt it, as its events say:
## [param by] ([member SimEvent.ability_id]), [param status] and [param later]; an ordinary strike
## leaves the three out.
func deal(
	source: Combatant,
	target: Combatant,
	dealt: int,
	crit: bool,
	via: Via,
	chain: int = 0,
	by: StringName = &"",
	status: int = -1,
	later: bool = false
) -> int:
	var blow := Blow.new(source, target, via, dealt)
	blow.critical = crit
	blow.chain = chain
	blow.by = by
	blow.status = status
	blow.later = later
	return land_blow(source, target, blow)


## [param blow], of [param source]'s, lands on [param target]: a shield absorbs what it can (a
## MISSED event, flagged), the rest is a HIT, both fighters remember it ([FightMemory]), and the
## passives it sets off answer. Returns the damage that got through. Nothing lands on the dead, or
## on the untouchable. On one that is stopped it waits (BLOW_WAITS) and does nothing else, until
## [method BattleStatuses.end] lands it here as that status ends.
func land_blow(source: Combatant, target: Combatant, blow: Blow) -> int:
	if not target.is_alive() or aim.untouchable(source, target):
		return 0
	if target.has_status(AbilityEffect.Status.STOPPED):
		target.memory.hold(blow)
		_tell_blow(SimEvent.Kind.BLOW_WAITS, blow, blow.amount, blow.critical)
		return 0
	var through: int = blow.amount
	var shield: CombatStatus = target.status(AbilityEffect.Status.SHIELDED)
	if shield != null and roundi(shield.amount) > 0:
		var absorbed: int = mini(through, roundi(shield.amount))
		shield.amount -= absorbed
		through -= absorbed
		_tell_blow(SimEvent.Kind.MISSED, blow, absorbed, true)
		if shield.amount < 0.5:
			BattleStatuses.end(self, target, AbilityEffect.Status.SHIELDED)
	blow.took = mini(through, target.health)
	source.memory.dealt(blow)
	target.memory.suffered(blow, target.max_health)
	if through <= 0:
		return 0
	var before: float = target.health_fraction()
	target.health -= blow.took
	_tell_blow(SimEvent.Kind.HIT, blow, through, blow.critical)
	var left: float = target.health_fraction()
	if target.health == 0:
		_die(target)
	BattleAbilities.after_damage(self, source, target, before, left, blow)
	return through


## [param source] heals [param target] by up to [param amount], never past its maximum; the
## dead are not healed. What healed it is told as [method deal] tells what dealt a blow.
func heal(
	source: Combatant,
	target: Combatant,
	amount: int,
	by: StringName = &"",
	status: int = -1,
	later: bool = false
) -> void:
	if not target.is_alive():
		return
	var healed: int = maxi(mini(amount, target.max_health - target.health), 0)
	target.health += healed
	_say_what(record(SimEvent.Kind.HEALED, source.id, target.id, healed), by, status, later)


## Moves [param target] [param tiles] away from [param source], inside the room. One that comes to
## the wall takes the first free place from it forward, as one that backs away against it does
## ([method _station]), but none nearer to [param source] than it stands. Those of its side who
## stand no further off than it keep no place there: of several shoved at once the farthest goes
## first ([method BattleAbilities.land]), and they are still to come.
func push(source: Combatant, target: Combatant, tiles: float) -> void:
	var forward: float = signf(source.x - target.x)
	if forward == 0.0:
		forward = -_hero_forward if source.team == Combatant.Team.HEROES else _hero_forward
	var stood: float = target.x * forward
	var place: float = stood - tiles
	var wall: float = minf(_left * forward, _right * forward)
	if place < wall + EPSILON:
		place = minf(_first_free(target, wall, forward, stood, true), stood)
	target.x = clampf(place * forward, _left, _right)


## [param source] stands the fallen [param target] up with [param share] of its health, which an
## ability does at most once in a fight ([method BattleAbilities.lands_on]).
func revive(source: Combatant, target: Combatant, share: float) -> void:
	if target.is_alive():
		return
	target.memory.stood_up = true
	target.health = clampi(roundi(target.max_health * share), 1, target.max_health)
	target.state = Combatant.State.IDLE
	target.target_id = -1
	target.strike_tick = -1
	target.ready_tick = tick
	target.pending_action = null
	record(SimEvent.Kind.REVIVED, source.id, target.id, target.health)


## Records that [param blow] did what [param kind] says, for [param amount], what dealt it and what
## else an event says of a blow.
func _tell_blow(kind: SimEvent.Kind, blow: Blow, amount: int, flag: bool) -> void:
	var told: SimEvent = record(kind, blow.source_id, blow.target_id, amount, flag)
	_say_what(told, blow.by, blow.status, blow.later)
	told.keen = blow.keen
	told.again = blow.again
	told.waited = blow.waited


## Has [param event], a blow, a heal or a miss, say what dealt it.
static func _say_what(event: SimEvent, by: StringName, status: int, later: bool) -> void:
	event.ability_id = by
	event.status = status
	event.later = later


func _line_up(heroes_from_left: bool) -> void:
	var toward_monsters: float = 1.0 if heroes_from_left else -1.0
	_hero_forward = toward_monsters
	var entry: float = _left if heroes_from_left else _right
	var far: float = _right if heroes_from_left else _left
	var middle: float = (_left + _right) / 2.0

	# Front of the formation first: TANK, DAMAGE, SUPPORT, HEALER, keeping the
	# given order within a role. sort_custom is not stable, so the index breaks ties.
	var order: Array[int] = []
	for i: int in heroes.size():
		order.append(i)
	order.sort_custom(
		func(a: int, b: int) -> bool:
			if heroes[a].role != heroes[b].role:
				return heroes[a].role < heroes[b].role
			return a < b
	)
	var count: int = order.size()
	for rank: int in count:
		var hero: Combatant = heroes[order[rank]]
		hero.x = clampf(entry + toward_monsters * (count - 1 - rank), _left, _right)

	for i: int in monsters.size():
		var share: float = (i + 0.5) / monsters.size()
		monsters[i].x = clampf(middle + (far - middle) * share, _left, _right)


## Raises the fury of each monster that has one, on the ticks it rises: before anyone acts, so what
## lands on that tick is as heavy already.
func _raise_fury() -> void:
	var every: int = Combatant.seconds_to_ticks(FURY_SECONDS)
	if tick % every != 0:
		return
	for c: Combatant in monsters:
		if c.is_guardian() and c.is_alive():
			c.enrage(tick / every)
			record(SimEvent.Kind.FURY_ROSE, c.id, -1, c.rises)


## Lands every projectile due this tick, in the order they were launched, and keeps the rest in
## that order. One whose target has died lands on nobody.
func _land_projectiles() -> void:
	var count: int = _projectiles.size()
	var kept: int = 0
	for i: int in count:
		var shot: BattleProjectile = _projectiles[i]
		if shot.land_tick > tick:
			_projectiles[kept] = shot
			kept += 1
			continue
		var target: Combatant = combatant(shot.target_id)
		if target != null and target.is_alive():
			_apply(shot.source, target, shot.is_heal)
	# Nothing launches while projectiles land, so the list still holds only those counted.
	_projectiles.resize(kept)


func _act(c: Combatant) -> void:
	if c.is_held():
		# It does nothing, and loses the wind-up it was in.
		c.state = Combatant.State.IDLE
		c.pending_action = null
		return
	if c.state == Combatant.State.WINDUP:
		var aimed: Combatant = combatant(c.target_id)
		if aimed != null and aimed.is_alive():
			if tick >= c.strike_tick:
				if c.pending_action != null:
					_use(c, aimed)
				else:
					_strike(c, aimed)
			return
		# The target died during the wind-up: the strike is lost.
		c.state = Combatant.State.IDLE
		c.pending_action = null

	# Asked once a tick: one whose strikes mend, with an ally to heal, uses no action aimed at an
	# enemy, and strikes at that ally.
	var hurt: Combatant = aim.hurt_ally(c) if c.strikes_mend else null
	if not c.abilities.is_empty() and _try_action(c, hurt != null):
		return
	var target: Combatant = hurt if hurt != null else aim.nearest_enemy(c)
	if target == null:
		c.state = Combatant.State.IDLE
		c.target_id = -1
		return
	c.target_id = target.id
	if not _strikes_from_here(c, target, c.attack_range):
		if not _take_place(c, target, c.attack_range):
			c.state = Combatant.State.MOVING
			return
	if tick < c.ready_tick:
		c.state = Combatant.State.IDLE
		return
	c.state = Combatant.State.WINDUP
	c.pending_action = null
	c.strike_tick = tick + c.windup_ticks
	record(SimEvent.Kind.ATTACK_STARTED, c.id, target.id, c.windup_ticks)


## Starts, or walks toward, the action [param c] would use now ([method BattleAbilities.choose];
## none aimed at an enemy when [param heal_first]). False if it has none, and then it strikes as
## usual.
func _try_action(c: Combatant, heal_first: bool) -> bool:
	var chosen: BattleAbilities.Choice = BattleAbilities.choose(self, c, heal_first)
	if chosen == null:
		c.chasing = &""
		return false
	var action: AbilityDef = chosen.action
	var target: Combatant = chosen.target
	c.target_id = target.id
	c.chasing = &""
	if not action.anywhere and action.aim != AbilityDef.Aim.SELF:
		# It keeps to this target until the action starts, so a choice that changes as it walks
		# (the furthest enemy, say) does not turn it back and forth.
		c.chasing = action.id
		if not _strikes_from_here(c, target, action.reach):
			if not _take_place(c, target, action.reach):
				c.state = Combatant.State.MOVING
				return true
	if tick < c.ready_tick:
		c.state = Combatant.State.IDLE
		return true
	c.chasing = &""
	c.state = Combatant.State.WINDUP
	c.pending_action = action
	var windup: int = Combatant.seconds_to_ticks(action.windup)
	c.strike_tick = tick + windup
	record(SimEvent.Kind.ABILITY_STARTED, c.id, target.id, windup).ability_id = action.id
	return true


## The action [param c] wound up lands on [param target]; it is ready again after its cooldown.
func _use(c: Combatant, target: Combatant) -> void:
	var action: AbilityDef = c.pending_action
	c.pending_action = null
	c.state = Combatant.State.IDLE
	c.ready_tick = tick + c.take_wait()
	c.action_ready_tick[action.id] = tick + Combatant.seconds_to_ticks(action.cooldown, 0)
	c.swung_since_action = false
	c.used.erase(action.id)
	c.used.append(action.id)
	BattleAbilities.use(self, c, action, target)


## True if [param c], a melee fighter already in the fight and standing with room around it,
## can reach [param target] (within [param reach]) over the shoulders of its side: it strikes
## from where it stands rather than stepping into a gap, so standing room never costs it a blow.
func _strikes_from_here(c: Combatant, target: Combatant, reach: float) -> bool:
	if reach > MELEE_REACH or c.state == Combatant.State.MOVING or c.ready_tick == 0:
		return false
	var allies: Array[Combatant] = aim.allies_of(c)
	var spacing: float = _spacing(allies)
	for ally: Combatant in allies:
		var standing: bool = ally != c and ally.is_alive() and ally.state != Combatant.State.MOVING
		if standing and absf(ally.x - c.x) < spacing - EPSILON:
			return false
	# The deepest a line of this side could ever hold it back, the fallen included.
	var deepest: float = reach + MIN_SPACING * (allies.size() - 1)
	return absf(target.x - c.x) <= deepest + EPSILON


## Walks [param c] toward its place within [param reach] of [param target] and returns true
## once it stands where it may strike from: in range, or held back there by standing allies.
func _take_place(c: Combatant, target: Combatant, reach: float) -> bool:
	var forward: float = signf(target.x - c.x)
	if forward == 0.0:
		forward = _hero_forward if c.team == Combatant.Team.HEROES else -_hero_forward
	var in_range: bool = absf(target.x - c.x) <= reach + EPSILON
	var goal: float = c.x if in_range else target.x - forward * reach
	var station: float = _station(c, goal, forward)
	if absf(station - c.x) > EPSILON:
		_walk_to(c, station)
		if absf(station - c.x) > EPSILON:
			return false
	in_range = absf(target.x - c.x) <= reach + EPSILON
	return in_range or _held_back


## Where [param c] should stand this tick: [param goal], or behind it if allies are in the way.
##
## Positions are measured as progress [param forward] (toward the target). A standing ally
## within the spacing of the place pushes it back behind that ally; a hero never gets in front of
## a hero of a more forward role (then earlier in the party) attacking the same target. Sets
## [member _held_back]: true when standing allies alone kept [param c] short of [param goal].
func _station(c: Combatant, goal: float, forward: float) -> float:
	var allies: Array[Combatant] = aim.allies_of(c)
	var spacing: float = _spacing(allies)
	var place: float = goal * forward
	var bound_by_mover: bool = false
	var pushed: bool = true
	while pushed:
		pushed = false
		for ally: Combatant in allies:
			if ally == c or not ally.is_alive():
				continue
			var at: float = ally.x * forward
			var standing: bool = ally.state != Combatant.State.MOVING
			var blocks: bool = standing and absf(at - place) < spacing - EPSILON
			var leads: bool = _leads(ally, c) and at - spacing < place - EPSILON
			if blocks or leads:
				place = at - spacing
				bound_by_mover = not standing
				pushed = true
	var low: float = minf(_left * forward, _right * forward)
	var high: float = maxf(_left * forward, _right * forward)
	if place < low - EPSILON:
		# Against the back wall: take the first free place from the wall forward.
		place = _first_free(c, low, forward, INF, false)
	place = clampf(place, low, high)
	_held_back = place < goal * forward - EPSILON and not bound_by_mover
	return place * forward


## The first place from [param wall] forward that is clear by the spacing of each ally of
## [param c]'s who keeps one, all as progress [param forward]: those who stand nearer to the wall
## than [param before], and with [param walking] those who walk there too.
func _first_free(c: Combatant, wall: float, forward: float, before: float, walking: bool) -> float:
	var allies: Array[Combatant] = aim.allies_of(c)
	var spacing: float = _spacing(allies)
	var place: float = wall
	var blocked: bool = true
	while blocked:
		blocked = false
		for ally: Combatant in allies:
			var at: float = ally.x * forward
			if ally == c or not ally.is_alive() or at >= before:
				continue
			if not walking and ally.state == Combatant.State.MOVING:
				continue
			if absf(at - place) < spacing - EPSILON:
				place = at + spacing
				blocked = true
	return place


## The spacing one side keeps: MIN_SPACING, or less if its living members cannot fit the span.
func _spacing(side: Array[Combatant]) -> float:
	var alive: int = 0
	for c: Combatant in side:
		if c.is_alive():
			alive += 1
	if alive > 1 and MIN_SPACING * (alive - 1) > _right - _left:
		return (_right - _left) / (alive - 1)
	return MIN_SPACING


## True if hero [param ally] stands in front of hero [param c]: both attack the same enemy
## and the ally's role is further forward (tank, damage, support, healer), or the same and earlier.
func _leads(ally: Combatant, c: Combatant) -> bool:
	if c.team != Combatant.Team.HEROES or ally.target_id != c.target_id:
		return false
	var target: Combatant = combatant(c.target_id)
	if target == null or target.team == c.team:
		return false
	if ally.role != c.role:
		return ally.role < c.role
	return heroes.find(ally) < heroes.find(c)


## Walks toward [param place] at the combatant's speed, stopping exactly on it.
func _walk_to(c: Combatant, place: float) -> void:
	var stride: float = c.move_speed / Simulation.TICKS_PER_SECOND
	if absf(place - c.x) <= stride:
		c.x = place
	else:
		c.x += signf(place - c.x) * stride
	c.x = clampf(c.x, _left, _right)


func _strike(c: Combatant, target: Combatant) -> void:
	c.swung_since_action = true
	c.state = Combatant.State.IDLE
	c.ready_tick = tick + c.take_wait()
	var is_heal: bool = c.team == target.team
	var flight: int = flight_of(c, target)
	if flight == 0:
		_apply(c, target, false)
		return
	_projectiles.append(BattleProjectile.new(c, target.id, tick + flight, is_heal))
	record(SimEvent.Kind.PROJECTILE_LAUNCHED, c.id, target.id, flight, is_heal)


func _apply(source: Combatant, target: Combatant, is_heal: bool) -> void:
	if not is_heal:
		source.strikes += 1
		# A strike that does not land (on the untouchable, dodged or blind) sets nothing off.
		if aim.untouchable(source, target) or _misses(source, target):
			record(SimEvent.Kind.MISSED, source.id, target.id)
			return
	var roll: float = _ROLL_MIN + _rng.next_float() * (_ROLL_MAX - _ROLL_MIN)
	if is_heal:
		heal(source, target, roundi(source.heal_power * roll))
		return
	var blow := Blow.new(source, target, Via.STRIKE)
	blow.critical = _rng.chance(source.crit_chance)
	BattleAbilities.sharpen(self, source, blow, source.crit_chance)
	# One that waits on the stopped sets nothing off either, now or as it lands.
	var waits: bool = target.has_status(AbilityEffect.Status.STOPPED)
	# Passives that multiply this strike, rather than add a hit of their own.
	var boosts: Array[AbilityDef] = BattleAbilities.strike_boosts(self, source, target)
	var boost: float = 1.0
	var steal: float = 0.0
	for ability: AbilityDef in boosts:
		record_use(source, target, ability)
		blow.by = ability.id
		for effect: AbilityEffect in ability.effects:
			if effect.on_strike:
				boost *= effect.multiplier
				steal += effect.life_steal
	var sharp: float = Blow.CRITICAL if blow.critical else 1.0
	var raw: float = source.damage * roll * sharp * source.dealt_multiplier()
	raw = (raw * boost - target.armor) * target.taken_multiplier()
	blow.amount = maxi(1, roundi(raw))
	var dealt: int = land_blow(source, target, blow)
	if waits:
		return
	if steal > 0.0 and dealt > 0 and source.is_alive():
		heal(source, source, roundi(dealt * steal), blow.by)
	for ability: AbilityDef in boosts:
		BattleAbilities.use(self, source, ability, target, false)
	BattleAbilities.fire(self, source, AbilityDef.Trigger.EVERY_NTH_STRIKE, target)


## True if [param source]'s ordinary strike at the enemy [param target] does not land: it is dodged
## (nimble), or its striker does not see (blinded). Each is rolled only where it is in play.
func _misses(source: Combatant, target: Combatant) -> bool:
	var dodge: CombatStatus = target.status(AbilityEffect.Status.NIMBLE)
	if dodge != null and _rng.chance(dodge.amount):
		return true
	var blind: CombatStatus = source.status(AbilityEffect.Status.BLINDED)
	return blind != null and _rng.chance(blind.amount)


func _die(dead: Combatant) -> void:
	dead.state = Combatant.State.DEAD
	dead.target_id = -1
	dead.pending_action = null
	record(SimEvent.Kind.DIED, dead.id)
	BattleStatuses.clear(self, dead)
	_lose_aim(dead)


## Nobody keeps aiming at the dead [param gone]: a wind-up on it is lost at once.
func _lose_aim(gone: Combatant) -> void:
	for c: Combatant in _fighters:
		if c.is_alive() and c.target_id == gone.id:
			c.target_id = -1
			if c.state == Combatant.State.WINDUP:
				c.state = Combatant.State.IDLE
				c.pending_action = null


## The monsters are asked of first: a last hero who falls with the last of them has won.
func _check_end() -> void:
	if not _any_alive(monsters):
		_result = Result.HEROES_WON
	elif not _any_alive(heroes):
		_result = Result.MONSTERS_WON


func _any_alive(side: Array[Combatant]) -> bool:
	for c: Combatant in side:
		if c.is_alive():
			return true
	return false
