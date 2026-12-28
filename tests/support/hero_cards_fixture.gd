class_name HeroCardsFixture
extends DrawnAbilitiesFixture
## A test of whether a hero's cards are true: a fight in the drawn world in which nobody does
## anything of itself ([method _calm]), where the hero uses one ability and what somebody watching
## would tell of it, second by second ([method _watched]), is what the test says the card promises
## ([method _check_cards]).
##
## A hero's test has its own say in the methods here that it overrides: what has happened by the
## time an ability is used ([method _make_ready]), what the others do while it goes on
## ([method _strike_into]), and how what happens is worded ([method _worded]).
##
## What lives beside the hero moves on with every frame, as in the game: its companion, its blinks.

## Ticks in which a strike begun and a bolt in the air have come down.
const LAST_BLOWS: int = 20
## An ability is over once nothing has waited to land and no status been on anyone for so many
## ticks; none lasts longer than the second number.
const OVER_AFTER: int = 10
const LONGEST: int = 300
## How the fight's events are told: by whom, to whom, how much.
const SAID: Dictionary[SimEvent.Kind, String] = {
	SimEvent.Kind.HIT: "%s hits %s for %d",
	SimEvent.Kind.HEALED: "%s heals %s by %d",
	SimEvent.Kind.MISSED: "%s misses %s",
	SimEvent.Kind.BLOW_WAITS: "%s's blow on %s waits, %d",
	SimEvent.Kind.REVIVED: "%s stands %s up with %d",
}
## And a blow, or as much of it, that a shield took.
const INTO_A_SHIELD: String = "%s hits %s's shield for %d"


func _fight(augments: Array[StringName] = [], hurt: bool = false) -> void:
	super(augments, hurt)
	_frame_parts.append(_live_on)


## The hero's own life moves on by a frame, after the world as in the game, and by no other.
func _live_on(delta: float) -> void:
	var sprite: CharacterSprite = _world.character(_user)
	if sprite == null:
		return
	var life := sprite.get_node("Mirror/Life") as HeroLife
	life.set_process(false)
	life.advance(delta)


## Each of the hero's four abilities, bare and with its five augments, does what [param seen] says
## of it and nothing else: two lists of lines for each, as [method _watched] tells them.
func _check_cards(seen: Dictionary[StringName, Array]) -> void:
	for taken: int in 2:
		var augments: Array[StringName] = []
		if taken == 1:
			augments = _five_of_each()
		_fight(augments)
		for ability: StringName in _four:
			_calm()
			_make_ready(ability)
			var card: String = "%s, %s" % [ability, "all five taken" if taken == 1 else "bare"]
			assert_eq(_watched(ability), _lines(seen[ability][taken] as Array), card)


## What the card of [param _ability] stands on has happened in the calm fight: somebody is hurt, a
## blow was just struck. Nothing here.
func _make_ready(_ability: StringName) -> void:
	pass


## What the others do while the hero's ability [param _ability] goes on, [param _ticks] after its
## use. Nothing here.
func _strike_into(_ability: StringName, _ticks: int) -> void:
	pass


## How [param event] is told, or "" for one nobody tells of. A status is told by who has it.
func _worded(event: SimEvent) -> String:
	if not SAID.has(event.kind):
		return ""
	var shielded: bool = event.kind == SimEvent.Kind.MISSED and event.flag
	var said: String = INTO_A_SHIELD if shielded else SAID[event.kind]
	var of: Array = [_name_of(event.source_id), _name_of(event.target_id), event.amount]
	return said % of.slice(0, said.count("%"))


## What somebody watching the fight would tell of the hero's [param ability], from its use until
## nothing of it is left, each line led by its second: what is struck, healed and missed as it
## happens, then who is moved and how far away from the heroes, then who has which status, changed
## or no more.
func _watched(ability: StringName) -> Array[String]:
	var told: Array[String] = []
	var had: Dictionary[String, String] = _statuses()
	var stood: Array[float] = _where_all_stand()
	_heard.clear()
	var from: int = _cast(ability).tick
	_hold_still()
	var over: int = 0
	for ticks: int in LONGEST:
		_play_to(from + ticks)
		var lines: Array[String] = []
		for event: SimEvent in _heard:
			if event.tick == from + ticks and _worded(event) != "":
				lines.append(_worded(event))
		var stands: Array[float] = _where_all_stand()
		for i: int in stands.size():
			if not is_equal_approx(stands[i], stood[i]):
				var who: String = _name_of(_battle.fighters()[i].id)
				lines.append("%s is moved %+.1f" % [who, stands[i] - stood[i]])
		stood = stands
		var has: Dictionary[String, String] = _statuses()
		lines.append_array(_changes(had, has))
		had = has
		for line: String in lines:
			told.append("%.1f %s" % [float(ticks) / Simulation.TICKS_PER_SECOND, line])
		over = over + 1 if has.is_empty() and _battle.echoes.is_empty() else 0
		if over > OVER_AFTER:
			return told
		_strike_into(ability, ticks)
	fail_test("%s is over within %d ticks" % [ability, LONGEST])
	return told


## Where everyone in the fight stands, in tiles, in the order of [method Battle.fighters].
func _where_all_stand() -> Array[float]:
	var found: Array[float] = []
	for fighter: Combatant in _battle.fighters():
		found.append(fighter.x)
	return found


## Every status in the fight, as "rogue hasted" and how strong it is.
func _statuses() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for fighter: Combatant in _battle.fighters():
		for kind: int in fighter.statuses:
			var its_name: String = AbilityEffect.Status.find_key(kind)
			var amount: float = fighter.statuses[kind].amount
			found["%s %s" % [_name_of(fighter.id), its_name.to_lower()]] = (
				"" if kind == AbilityEffect.Status.STUNNED else " %.2f" % amount
			)
	return found


## Whom [param has], of [method _statuses], gives what [param had] did not, or no more, in order.
static func _changes(
	had: Dictionary[String, String], has: Dictionary[String, String]
) -> Array[String]:
	var lines: Array[String] = []
	for bearer: String in has:
		if not had.has(bearer) or had[bearer] != has[bearer]:
			lines.append(bearer + has[bearer])
	for bearer: String in had:
		if not has.has(bearer):
			lines.append(bearer + " no more")
	lines.sort()
	return lines


## Fighter [param id] in a line told: a hero by its class, a monster by its place.
func _name_of(id: int) -> String:
	for i: int in _battle.monsters.size():
		if _battle.monsters[i].id == id:
			return "enemy %d" % (i + 1)
	return String(_battle.combatant(id).def_id)


## From here on nobody in the fight does anything of itself, but the hero what it is let
## ([method _cast]); what was done before is forgotten, and everybody is whole. The hero deals 10,
## and heals by 10 if it heals; each hero has 1,000 health and no armour. The heroes stand a tile
## apart in the order of their roles; three enemies stand a tile apart in front of them, the first
## a tile from the tank, the third the strongest.
func _calm() -> void:
	_hold_still()
	_play_to(_sim.tick + LAST_BLOWS)
	_hold_still()  # a strike that has just landed set when its fighter's next is due
	for fighter: Combatant in _battle.fighters():
		fighter.statuses.clear()
		fighter.memory = FightMemory.new()
		fighter.armor = 0
		fighter.crit_chance = 0.0
	var middle: float = _sim.expedition.chamber().rect.get_center().x
	for i: int in _battle.heroes.size():
		var hero: Combatant = _battle.heroes[i]
		hero.max_health = 1000
		hero.health = 1000
		hero.state = Combatant.State.IDLE
		hero.x = middle - 1.0 - i
	for i: int in _battle.monsters.size():
		var foe: Combatant = _battle.monsters[i]
		foe.max_health = ENDLESS * (2 if i == 2 else 1)
		foe.health = foe.max_health if i < 3 else 0
		foe.state = Combatant.State.IDLE if i < 3 else Combatant.State.DEAD
		foe.x = middle + i
		foe.attack_range = Battle.MELEE_REACH
	_fighter().damage = 10
	_fighter().heal_power = mini(_fighter().heal_power, 10)


## Nobody strikes from here on, and nobody walks.
func _hold_still() -> void:
	for fighter: Combatant in _battle.fighters():
		fighter.ready_tick = _battle.tick + NEVER
		fighter.move_speed = 0.0


## [param source] strikes [param target] for [param amount] now.
func _strike(source: Combatant, target: Combatant, amount: int) -> void:
	_battle.deal(source, target, amount, false, Battle.Via.STRIKE)


## A shield of [param points] on [param bearer], from the first hero.
func _shielded(bearer: Combatant, points: int) -> void:
	var shield := AbilityEffect.new()
	shield.does = AbilityEffect.Does.STATUS
	shield.status = AbilityEffect.Status.SHIELDED
	shield.scale = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
	shield.seconds = 60.0
	shield.amount = float(points) / bearer.max_health
	BattleStatuses.apply(_battle, _battle.heroes[0], bearer, shield, &"")


## Every augment of the hero's four abilities.
func _five_of_each() -> Array[StringName]:
	var found: Array[StringName] = []
	for ability: StringName in _four:
		for each: AugmentDef in Content.ability(ability).augments:
			found.append(each.id)
	return found


static func _lines(of: Array) -> Array[String]:
	var lines: Array[String] = []
	lines.assign(of)
	return lines
