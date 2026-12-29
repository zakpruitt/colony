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
## For how a move is drawn the same fight stands wide apart ([method _stand_apart]), and
## [method _check_it_lets_go] holds that whatever cuts a move short, its hero is whole again. Of a
## move whose use the game skipped, [method _check_what_lands_unannounced] holds that the rest is
## where it belongs; and [method _check_a_win_in_its_middle] that a blow which wins the fight is
## seen, and that nothing of the move goes at once or stays. [method _check_its_moment] holds that
## the showcase plays all four.
##
## What lives beside the hero moves on with every frame, as in the game: its companion, its blinks.

## Ticks in which a strike begun and a bolt in the air have come down.
const LAST_BLOWS: int = 20
## An ability is over once nothing has waited to land and no status been on anyone for so many
## ticks; none lasts longer than the second number.
const OVER_AFTER: int = 10
const LONGEST: int = 300
## Where its allies stand behind the hero while what is drawn is looked at, in tiles, in the order
## of their roles.
const BEHIND_IT: Array[float] = [2.0, 3.5, 5.0]
## The ticks a party that has won is watched for as it walks on, and how many of them something of a
## move may still be on its way out.
const WALKS_ON: int = 40
const GOES_OUT_BY: int = 12
## The ticks a landing whose use was skipped is watched for, and how many pixels behind its hero
## nothing of it is.
const LANDS_FOR: int = 3
const BEHIND: int = 40
## A seed whose party walks to the right and meets five within 200 ticks, for a check that takes
## many fights; and how many frames a tick is shown in there, once there is something to see.
const SOON: int = 387
const COARSE: int = 3
## What is seen of a move once the fight is won, in those frames and in pixels: the share of it that
## is there yet at once, how soon after that a blow which won it is looked for, what goes in one
## frame without being missed, in how many frames the rest has gone by half at least, or blinked,
## and for how many nothing stands still; and the tiles round the room a burst may go out into.
const THERE_YET: float = 0.25
const A_MOMENT: int = 2
const SPECK: int = 24
const GOES_IN: int = 4
const BLINKS_IN: int = 8
const STANDS_STILL: int = 15
const ROUND_THE_ROOM: int = 4
## The effects that strike somebody.
const STRIKES: Array[AbilityEffect.Does] = [
	AbilityEffect.Does.DAMAGE, AbilityEffect.Does.REPEAT, AbilityEffect.Does.UNDO
]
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
## How a table of [method _check_cards] says at once what is so of enemy 1, enemy 2 and enemy 3.
const EVERY_ENEMY: String = "every enemy"

## Where the enemies stand while what is drawn is looked at, in tiles from the hero: the first
## alone within 2 of it, and none near enough to another for what is drawn at both to meet. A
## script may set its own.
var _apart: Array[float] = [1.9, 4.0, 6.0]
## The looks that are gone in the very frame in which a fight is won: what lies on the enemies, who
## fall, and what stood in for the hero's figure, which is back. A script names its own.
var _gone_with_the_fight: Array[StringName] = []


## The party of the script's seed walks to the right, which is where the calm fight has the enemies.
## The last fight's world goes first: for as long as it is in the tree each real frame plays it too.
func _fight(augments: Array[StringName] = [], hurt: bool = false) -> void:
	if is_instance_valid(_world):
		_world.free()
		_fx.free()
	super(augments, hurt)
	_frame_parts.append(_live_on)
	var way: int = PartyPlaces.world_facing(_sim.expedition)
	assert_eq(way, 1, "a seed whose party walks right, and not %d" % _fight_seed)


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
## a tile from the tank, the third the strongest. Each side has the first of the other for its
## target, and so faces it.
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
		hero.target_id = _battle.monsters[0].id
	for i: int in _battle.monsters.size():
		var foe: Combatant = _battle.monsters[i]
		foe.max_health = ENDLESS * (2 if i == 2 else 1)
		foe.health = foe.max_health if i < 3 else 0
		foe.state = Combatant.State.IDLE if i < 3 else Combatant.State.DEAD
		foe.x = middle + i
		foe.target_id = _battle.heroes[0].id
		foe.attack_range = Battle.MELEE_REACH
	_fighter().damage = 10
	_fighter().heal_power = mini(_fighter().heal_power, 10)


## The calm fight made ready for [param ability], the hero a tile before the middle of the room, the
## enemies [param apart] tiles ahead of it and its allies [constant BEHIND_IT]. A room may hold no
## more than 5 tiles behind it and 6 ahead: whoever is put further off comes back to the wall.
func _stand_apart(ability: StringName, apart: Array[float] = _apart) -> void:
	_calm()
	_make_ready(ability)
	_fighter().x = _sim.expedition.chamber().rect.get_center().x - 1.0
	for i: int in 3:
		_battle.monsters[i].x = _fighter().x + apart[i]
	var place: int = 0
	for hero: Combatant in _battle.heroes:
		if hero.id != _user:
			hero.x = _fighter().x - BEHIND_IT[place]
			place += 1
	_frame(0)
	for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
		_world.character(fighter.id).position.x = fighter.x * World.TILE


## Plays the calm fight, wide apart, to [param after] ticks after a use of [param ability].
func _play_a_move(ability: StringName, after: int) -> void:
	_stand_apart(ability)
	var began: int = _cast(ability, SimEvent.Kind.ABILITY_STARTED).tick
	_end_tick()
	var windup: int = Combatant.seconds_to_ticks(Content.ability(ability).windup)
	_play_to(began + windup + after)


## Everybody in the calm fight stands as far from the other end of the room, and all face about.
func _turn_about() -> void:
	var middle: float = _sim.expedition.chamber().rect.get_center().x
	for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
		fighter.x = 2.0 * middle - fighter.x
		_world.character(fighter.id).position.x = fighter.x * World.TILE
	_frame(0)


## The game skips the stretch in which the hero uses [param ability], which is over a tick or two
## later. The tick of the use.
func _skip_its_use(ability: StringName) -> int:
	var windup: int = Combatant.seconds_to_ticks(Content.ability(ability).windup)
	var stretch: int = maxi(windup + 2, World.STALL_TICKS + 1)
	_end_tick()
	_let(ability)
	_fighter().ready_tick = _battle.tick + stretch - windup - 1
	var from: int = _heard.size()
	_frame(stretch)
	_hush()
	var used: SimEvent = _heard_since(from, ability, SimEvent.Kind.ABILITY_USED)
	assert_not_null(used, "%s is used in the stretch" % ability)
	assert_eq(_drawer().acts().size(), 0, "%s: of which nothing is seen" % ability)
	return used.tick if used != null else _sim.tick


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


## The lines of [param of], what is said of every enemy told of each. Of such lines that follow each
## other and begin alike all come for enemy 1 first, then all for enemy 2, as in a fight.
static func _lines(of: Array) -> Array[String]:
	var lines: Array[String] = []
	var at: int = 0
	while at < of.size():
		var first: String = of[at]
		var begins: String = first.get_slice(EVERY_ENEMY, 0) + EVERY_ENEMY
		var until: int = at + 1
		while until < of.size() and (of[until] as String).begins_with(begins):
			until += 1
		for i: int in 3 if first.contains(EVERY_ENEMY) else 1:
			for line: String in of.slice(at, until):
				lines.append(line.replace(EVERY_ENEMY, "enemy %d" % (i + 1)))
		at = until
	return lines


# --- What is drawn ---------------------------------------------------------------


## The colours of whatever the class draws but black.
func _any() -> Array[Color]:
	return [_tone().dim, _tone().colour, _tone().hot, Color.WHITE]


## And but white.
func _warm() -> Array[Color]:
	return [_tone().dim, _tone().colour, _tone().hot]


## Of [param drawn], the pixels in [param box] of one of [param colours].
static func _only(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color]
) -> Dictionary[Vector2i, Color]:
	var found: Dictionary[Vector2i, Color] = {}
	for place: Vector2i in drawn:
		if box.has_point(place) and colours.has(drawn[place]):
			found[place] = drawn[place]
	return found


## What the drawer has in this frame, as [method _snap] has it, but for what lies behind the
## figures. All of it here: a class that draws behind them leaves that out.
func _over_figures() -> Dictionary[Vector2i, Color]:
	return await _snap()


## What the drawer has over the figures in this frame lies on each fighter of [param reached], of
## whom there is one at least, and on no enemy else, the floor's lowest five rows left out.
func _check_seen_at(reached: Array[int], what: String) -> void:
	assert_gt(reached.size(), 0, "%s: somebody is reached" % what)
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	var over := Rect2i(-100_000, -100_000, 200_000, 100_000 + _floor_row() - 5)
	for i: int in 3:
		var id: int = _battle.monsters[i].id
		var seen: bool = _lit(drawn, _about(id, 7).intersection(over)) > 0
		assert_eq(seen, reached.has(id), "%s, at enemy %d" % [what, i + 1])


## The box of pixels [param sprite]'s figure covers, from where it stands; what hovers beside it
## (the drone) is none of it.
static func _box_over(sprite: CharacterSprite) -> Rect2i:
	var box := Rect2i()
	var home: Node2D = sprite.get_parent() as Node2D
	for pixel: Vector2i in Pictures.covered_by(sprite, home, HeroLife.DRONE):
		var spot := Rect2i(pixel - Vector2i(sprite.position), Vector2i.ONE)
		box = box.merge(spot) if box.has_area() else spot
	return box


## True while the hero's figure is drawn.
func _is_out() -> bool:
	return (_world.character(_user).get_node(^"Mirror") as Node2D).visible


## True while it is the hero's own: drawn whole and in no pose, where it stands, or as its own
## strike has it, which gives way to an ability that has any of it.
func _is_itself() -> bool:
	var strike: HeroStrike = _world.bolts.strike_of(_class)
	if strike != null and strike.stage != HeroStrike.Stage.REST:
		return true
	var sprite: CharacterSprite = _world.character(_user)
	var stands: bool = _off_its_place() == Vector2.ZERO
	return _is_out() and stands and sprite.look.pose == &"" and sprite.loans.squeezed == Vector2.ONE


## How far, in pixels, the figure of fighter [param id] (-1: the hero) is drawn from where that
## stands.
func _off_its_place(id: int = -1) -> Vector2:
	var sprite: CharacterSprite = _world.character(_user if id == -1 else id)
	var figure := sprite.get_node(^"Mirror") as Node2D
	return figure.position - Vector2(0.0 if figure.scale.x > 0.0 else 1.0, 0.0)


## All in the calm fight whose figures are drawn over their places.
func _thrown() -> Array[int]:
	var found: Array[int] = []
	for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
		if (_world.character(fighter.id).get_node(^"Mirror") as Node2D).position.y < -1.0:
			found.append(fighter.id)
	return found


# --- It lets go ------------------------------------------------------------------


## However the hero's [param ability] is cut short, at each of [param moments] (ticks after its use,
## below 0 in its wind-up), the hero has all its parts again at once; [param another] is what it
## begins instead. The fight is won in the end, in the middle of one more: a second later nothing of
## that is left, nor of one that began or was used on the very tick a fight was won in.
func _check_it_lets_go(ability: StringName, moments: Array, another: StringName) -> void:
	var ways: Dictionary[String, Callable] = {
		"stunned": _stunned,
		"fallen": _fell.bind(_user),
		"begins another": _begins.bind(another),
		"the fight is over": _hear_the_end,
		"a stretch is skipped": _frame.bind(World.STALL_TICKS + 1),
	}
	for after: int in moments:
		for way: String in ways:
			if after < 0 and way == "begins another":
				continue  # it winds one up at a time
			_play_a_move(ability, after)
			ways[way].call()
			# Another ability has had it for a frame.
			var slack: float = 0.05 if way == "begins another" else 0.0
			_check_it_is_whole("%s, at %d: %s" % [ability, after, way], slack)
			_play_tick()  # what is out of it plays on, and a script error there fails the test
			_let_it_be()
	var middle: int = moments[1]
	_play_a_move(ability, middle)
	_fell_all()
	var late: Array[SimEvent.Kind] = [SimEvent.Kind.ABILITY_STARTED, SimEvent.Kind.ABILITY_USED]
	for i: int in WALKS_ON:
		_play_tick()
		if _battle == null:
			_check_it_is_whole("%s: walking on, %d" % [ability, i])
		if (i + 1) % GOES_OUT_BY == 0:
			assert_eq(_drawer().acts().size(), 0, "%s: gone %d ticks after" % [ability, i])
			if not late.is_empty():
				_tell_late(ability, late.pop_front() as SimEvent.Kind)


## The hero's last [param kind] event of [param ability] is told once more, with the fight won on
## that very tick: by the time it is told there is no fight any more.
func _tell_late(ability: StringName, kind: SimEvent.Kind) -> void:
	assert_null(_battle, "%s: (no other fight has begun)" % ability)
	var told: SimEvent = _heard_since(0, ability, kind)
	told.tick = _sim.tick
	_hear([told, SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick, -1, -1, 0, true)])


## With the use of the hero's [param ability] in a stretch the game skipped, each blow of it that
## comes later is seen at those it reaches, and none of it behind the hero, whichever way the fight
## goes.
func _check_what_lands_unannounced(ability: StringName) -> void:
	for way: int in [1, -1]:
		_stand_apart(ability)
		if way < 0:
			_turn_about()
		var used: int = _skip_its_use(ability)
		var feet: int = roundi(_feet_of(_user).x) - way * BEHIND
		var behind := Rect2i(feet - (100_000 if way > 0 else 0), -100_000, 100_000, 200_000)
		for lands: int in _blows_to_come(ability, used):
			var what: String = "%s, unannounced, facing %d, %d" % [ability, way, lands - used]
			_play_into(lands)
			await _check_seen_at(_named_at(lands), what)
			for after: int in LANDS_FOR:
				_play_to(lands + after)
				assert_eq(_lit(await _snap(), behind), 0, "%s: none of it behind" % what)
		_let_it_be()


## The ticks in which the hero's [param ability], used at tick [param used], has still to strike
## somebody, in turn.
func _blows_to_come(ability: StringName, used: int) -> Array[int]:
	var ticks: Array[int] = []
	for effect: AbilityEffect in _as_held(ability).effects:
		if effect.comes_later() and effect.does in STRIKES:
			for blow: int in maxi(effect.repeats, 1):
				var lands: int = _tick_of(effect, used, blow)
				if not ticks.has(lands):
					ticks.append(lands)
	ticks.sort()
	return ticks


## In the hero's moment of the showcase each of its four abilities is used.
func _check_its_moment() -> void:
	const SCENE: String = "res://game/dev/showcase.tscn"
	var showcase: Showcase = (load(SCENE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var moment := StringName(_class + Showcase.CLASS_MOMENT)
	showcase.skip_to(moment)
	assert_eq(showcase.moment(), moment, "setup: it has one")
	while showcase.moment() == moment:
		showcase.advance(STEP)
	assert_true(showcase.evidence.get(moment, false) as bool, "each of its four is used")


## The hero's figure is drawn where it stands, upright and as big as it is, in no pose, its
## companion beside it. With [param slack] it may be that share smaller, as many radians over, and a
## pixel from its place for every twentieth of it.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	var sprite: CharacterSprite = _world.character(_user)
	assert_true(_is_out(), "%s: it is drawn" % what)
	var size: Vector2 = sprite.loans.squeezed
	assert_almost_eq(size, Vector2.ONE, Vector2.ONE * slack, "%s: as big as it is" % what)
	var off: Vector2 = _off_its_place()
	assert_almost_eq(off, Vector2.ZERO, Vector2.ONE * slack * 20.0, "%s: at its place" % what)
	var over: float = (sprite.get_node(^"Mirror") as Node2D).rotation
	assert_almost_eq(over, 0.0, slack, "%s: upright" % what)
	assert_eq(sprite.look.pose, &"", "%s: in no pose" % what)
	var alone: bool = sprite.companion != null and sprite.companion.taken
	assert_false(alone, "%s: with its companion" % what)


## [param who], or the hero, is stunned for [param seconds].
func _stunned(who: Combatant = null, seconds: float = 0.2) -> void:
	_under(AbilityEffect.Status.STUNNED, who if who != null else _fighter(), seconds)
	_play_tick()


## [param who] is under status [param kind] for [param seconds], from an ally of the hero's: one
## that can't be touched is out of the enemies' reach.
func _under(kind: AbilityEffect.Status, who: Combatant, seconds: float) -> void:
	var effect := AbilityEffect.new()
	effect.does = AbilityEffect.Does.STATUS
	effect.status = kind
	effect.seconds = seconds
	var ally: Combatant = _battle.heroes[1 if _battle.heroes[0].id == _user else 0]
	BattleStatuses.apply(_battle, ally, who, effect, &"")


func _begins(ability: StringName) -> void:
	_make_ready(ability)
	_cast(ability, SimEvent.Kind.ABILITY_STARTED)


## The fight goes on as if nothing had been: the hero stands, and nothing is under way.
func _let_it_be() -> void:
	if _world.character(_user).is_dead():
		_fighter().health = _fighter().max_health
		_fighter().state = Combatant.State.IDLE
		_hear([SimEvent.new(SimEvent.Kind.REVIVED, _sim.tick, _user, _user)])
	_battle.echoes.clear()
	_drawer().clear()
	_play_to(_sim.tick + LAST_BLOWS)


# --- The fight is won ---------------------------------------------------------------


## However the fight is won while the hero's [param ability], with all that can be taken, goes on, a
## blow of it that wins it is seen, and what is seen from then on goes: nothing of it from one frame
## to the next, nothing of it is left standing, and nothing shoots off to nowhere because nobody is
## there any more. The fight is won by each blow of its own, and by another in the tick before each
## landing; with nothing to come after the use, a second after that.
func _check_a_win_in_its_middle(ability: StringName) -> void:
	var its_own_seed: int = _fight_seed
	_fight_seed = SOON
	var landings: Dictionary[int, Array] = _landings_of(ability)
	for after: int in landings:
		var by_another: int = 0
		if after > 0:
			by_another = await _check_it_goes(ability, after, [])
		if not landings[after].is_empty():
			var by_it: int = await _check_it_goes(ability, after, landings[after])
			assert_gt(by_it, by_another, "%s: its blow at %d is seen" % [ability, after])
	_fight_seed = its_own_seed


## The ticks after a use of the hero's [param ability] in which something of it lands, the use's own
## among them if it strikes, each with the ids of those it strikes.
func _landings_of(ability: StringName) -> Dictionary[int, Array]:
	_fight_unseen(ability)
	var from: int = _heard.size()
	var used: int = _cast(ability).tick
	_play_to(used + 1)
	while not _battle.echoes.is_empty():
		_play_tick()
	var found: Dictionary[int, Array] = {}
	for event: SimEvent in _heard.slice(from):
		var its: bool = event.source_id == _user and event.ability_id == ability
		var lands: bool = event.kind in [SimEvent.Kind.HIT, SimEvent.Kind.EFFECT_LANDED]
		if its and lands and event.status < 0:
			var those: Array = found.get_or_add(event.tick - used, [])
			if event.kind == SimEvent.Kind.HIT and not those.has(event.target_id):
				those.append(event.target_id)
	if found.keys().all(func(after: int) -> bool: return after == 0):
		found[Simulation.TICKS_PER_SECOND] = []
	return found


## A fight in which the hero has all that can be taken, wide apart and ready for [param ability]. It
## is not looked at yet: each tick of it is a frame, and what was under way is over.
func _fight_unseen(ability: StringName) -> void:
	_tick_frames = 1
	_settle_ticks = 1
	_fight(_five_of_each())
	_battle.echoes.clear()
	_stand_apart(ability)


## Such a fight, looked at from here on, in [constant COARSE] frames a tick: one to be won.
func _fight_to_win(ability: StringName) -> void:
	_fight_unseen(ability)
	_tick_frames = COARSE
	_frame_seconds = GAME_STEP * GAME_STEPS_PER_TICK / COARSE


## The fight is won [param after] ticks after a use of the hero's [param ability], by the blow of it
## that comes then and strikes those of [param by], or without anybody there by another before it
## comes. How many pixels and sparks of it are seen a moment after.
func _check_it_goes(ability: StringName, after: int, by: Array) -> int:
	_fight_to_win(ability)
	var began: SimEvent = _cast(ability, SimEvent.Kind.ABILITY_STARTED)
	_play_to(began.tick + began.amount + after - 1)
	var near: Rect2i = _sim.expedition.chamber().rect.grow(ROUND_THE_ROOM)
	var shown: Dictionary[ClassDrawer.Act, Array] = {}
	var before: int = 0
	if after > 0:  # until the use it is the wind-up's, which is over with that whoever wins
		before = _look_at_each_act(shown, await _each_act_alone())
	for monster: Combatant in _battle.monsters.slice(0, 3):
		if by.has(monster.id):
			monster.health = 1
		else:
			_battle._die(monster)
	var what: String = (
		"%s, won at %d by %s" % [ability, after, "another" if by.is_empty() else "it"]
	)
	var seen: int = 0
	for frame: int in GOES_OUT_BY * _tick_frames:
		_play_frames()
		var pixels: int = _look_at_each_act(shown, await _each_act_alone())
		if frame == 0:
			assert_gte(pixels, floori(before * THERE_YET), "%s: most is there yet" % what)
		elif frame == A_MOMENT:
			seen = pixels + _drawer().sparks()
		if _drawer().acts().is_empty():
			break
	assert_null(_battle, "%s: (it is won)" % what)
	assert_eq(_drawer().acts().size(), 0, "%s: all of it goes" % what)
	for act: ClassDrawer.Act in shown:
		_check_its_last_frames(shown[act], "%s: %s" % [what, act.look])
		var out: int = 0
		for picture: Dictionary in shown[act]:
			for place: Vector2i in picture:
				out += 0 if near.has_point(place / World.TILE) else 1
		assert_eq(out, 0, "%s: %s shoots off nowhere" % [what, act.look])
	return seen


## Adds the picture each act has in [param now] to those it has had in [param shown], but for those
## that are gone with the fight. The pixels of all of them.
func _look_at_each_act(
	shown: Dictionary[ClassDrawer.Act, Array], now: Dictionary[ClassDrawer.Act, Dictionary]
) -> int:
	var pixels: int = 0
	for act: ClassDrawer.Act in now:
		if not _gone_with_the_fight.has(act.look):
			(shown.get_or_add(act, []) as Array).append(now[act])
			pixels += now[act].size()
	return pixels


## [param pictures] of one act, frame by frame as the fight is won, are of something that goes.
func _check_its_last_frames(pictures: Array, what: String) -> void:
	var sizes: Array[int] = []
	var still: int = 0
	for i: int in pictures.size():
		sizes.append((pictures[i] as Dictionary).size())
		var as_before: bool = i > 0 and sizes[i] > SPECK and pictures[i] == pictures[i - 1]
		still = still + 1 if as_before else 0
		if still == STANDS_STILL:
			fail_test("%s stands still: %s" % [what, sizes])
	while not sizes.is_empty() and sizes[-1] == 0:
		sizes.pop_back()
	if sizes.is_empty():
		return
	var lately: int = sizes.slice(-GOES_IN).max()
	var blinks: bool = sizes[0] > 0 and sizes.slice(-BLINKS_IN).has(0)
	var goes: bool = sizes[-1] <= SPECK or sizes[-1] * 2 <= lately
	assert_true(goes or blinks, "%s is not gone from one frame to the next: %s" % [what, sizes])


## What each act of the drawer's shows in this frame, painted alone: its pixels by place, those
## behind the figures with them.
func _each_act_alone() -> Dictionary[ClassDrawer.Act, Dictionary]:
	var drawer: ClassDrawer = _drawer()
	var found: Dictionary[ClassDrawer.Act, Dictionary] = {}
	var paint := func() -> void:
		drawer.recording = true
		for act: ClassDrawer.Act in drawer.acts():
			drawer.recorded = {}
			drawer._draw_act(act)
			if act.shown_by.has_method(&"draw_behind"):
				act.shown_by.call(&"draw_behind", act, drawer)
			found[act] = drawer.recorded
		drawer.recorded = {}
	drawer.draw.connect(paint, CONNECT_ONE_SHOT)
	drawer.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return found
