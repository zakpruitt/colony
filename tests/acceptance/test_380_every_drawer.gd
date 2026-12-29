extends DrawnAbilitiesFixture
## Spec 380, R2: what every class's drawer holds, whatever its looks are (R1 of specs 146, 147,
## 151, 153, 156, 158, 162 and 163, what their R10s had in common, and R5 of 129 and 136 to 139):
## it takes the class's four abilities; a use with every node held plays its move, shows a few acts
## at once with no ring of the general effects under it and draws its later landings; and a later
## landing is drawn when it reached someone, as the effect it was when the fight began. A class
## added to [code]data/heroes/[/code] is held to it with no test of its own once it has its four;
## its looks are its own test's.

const SEED: int = 380
## The most acts of one ability showing at once.
const MOST_AT_ONCE: int = 4
## The most sparks one ability may have flying: half of what its drawer keeps, so another's of the
## class beside it ends none of them.
const MOST_SPARKS: int = ClassDrawer.MOST_SPARKS / 2
## Ticks a use is watched for: the last landing of every ability is in by then.
const WATCH_TICKS: int = 85
## The Knight's, whose landings its drawer does not keep in its book: Cinder Cleave's are shown as
## they are told, and Ember Guard's by the status alone.
const NOT_BOOKED: Array[StringName] = [&"cinder_cleave", &"ember_guard"]
## Those whose look gives a wind-up that is lost an end of its own: the moths fly home.
const END_IN_THEIR_WAY: Array[StringName] = [&"moths"]

## How many abilities showed their wind-up and began it again ([method _check_a_lost_wind_up]).
var _seen_twice: int = 0


func before_each() -> void:
	_tick_frames = 1


## The ticks from a use of [param ability], every node of it held, to its last landing.
func _lasts(ability: StringName) -> int:
	var last: int = 0
	for effect: AbilityEffect in _as_held(ability).effects:
		last = maxi(last, DrawerEffects.last_landing(effect, 0))
	return last


## Uses [param ability] and watches it: its hero's move with it, acts of it from the tick of the
## use on, at most [constant MOST_AT_ONCE] at once, its share of the sparks, and a later landing
## drawn; no ring and no heavy particle of the effects an ability has that no drawer takes.
func _check_use(ability: StringName) -> void:
	var what: String = "%s's %s" % [_class, ability]
	var effects: AbilityEffects = _fx.ability_effects
	var body: CharacterSprite = _world.character(_user)
	var moved: bool = false
	var general: int = 0
	var most: int = 0
	var sparks: int = 0
	_make_wanted(ability)
	_shown.clear()
	if _cast(ability) == null:
		return
	assert_gt(_showing(ability), 0, "%s: something shows as it is used" % what)
	assert_lt(_lasts(ability), WATCH_TICKS, "%s is watched to its last landing" % what)
	for i: int in WATCH_TICKS:
		moved = moved or body.moves.playing() == Content.ability(ability).move
		most = maxi(most, _showing(ability))
		sparks = maxi(sparks, _drawer().sparks())
		general += effects.rings().size()
		for particle: FxParticle in effects.all_particles():
			general += 1 if particle.kind == &"heavy" else 0
		_play_tick()
	assert_true(moved, "%s: its hero acts with it" % what)
	assert_lte(most, MOST_AT_ONCE, "%s: acts at once" % what)
	assert_lte(sparks, MOST_SPARKS, "%s: sparks at once" % what)
	assert_eq(general, 0, "%s: no ring and no heavy particle" % what)
	if _lasts(ability) > 0 and not NOT_BOOKED.has(ability):
		assert_gt(_shown.size(), 0, "%s: a later landing of the fight's is drawn" % what)


## How many acts of [param ability] the drawer shows.
func _showing(ability: StringName) -> int:
	var found: int = 0
	for act: ClassDrawer.Act in _drawer().acts():
		found += 1 if act.ability_id == ability else 0
	return found


## Tells the world [param events] and the frame after: how many landings the drawer handed on.
func _handed_on(events: Array[SimEvent]) -> int:
	var from: int = _shown.size()
	_hear(events)
	_hear([])
	return _shown.size() - from


## A later landing ([param index] of [param ability]'s effects) told by hand: alone, before the
## hero's own shot on the monster it is aimed at, before a status of another ability, and with what
## it does to one it reached.
func _check_landing(ability: StringName, index: int) -> void:
	var what: String = "%s's %s, effect %d" % [_class, ability, index]
	_drawer().clear()  # what the landing before began may still shed sparks
	var drawn: int = _drawer().drawn(ability)
	assert_eq(_handed_on([_landing_of(ability, index)]), 0, "%s: with nothing after it" % what)
	var shot: SimEvent = _by_hero(SimEvent.Kind.PROJECTILE_LAUNCHED)
	var blow: SimEvent = _by_hero(SimEvent.Kind.HIT, &"", -2, 5)
	var alone: int = _handed_on([shot, _landing_of(ability, index), blow])
	assert_eq(alone, 0, "%s: with only the hero's own shot after it" % what)
	var other_ability: StringName = _four[(_four.find(ability) + 1) % _four.size()]
	var status: SimEvent = _by_hero(SimEvent.Kind.STATUS_BEGAN, other_ability, -2, 5)
	status.status = AbilityEffect.Status.SLOWED
	alone = _handed_on([_landing_of(ability, index), status])
	assert_eq(alone, 0, "%s: with only another ability's status after it" % what)
	assert_eq(_drawer().drawn(ability), drawn, "%s: so nothing begins" % what)
	assert_eq(_drawer().sparks(), 0, "%s: and no spark flies" % what)
	# One it reached, and the shot landing on another: drawn, on the one it reached.
	var other: int = _foe_ids()[1]
	var told: Array[SimEvent] = [_by_hero(SimEvent.Kind.PROJECTILE_LAUNCHED, &"", other)]
	told.append_array(_reaching(_landing_of(ability, index)))
	told.append(_by_hero(SimEvent.Kind.HIT, &"", other, 5))
	assert_eq(_handed_on(told), 1, "%s: reaching one, it is drawn" % what)
	var reached: Array[int] = _shown.back().reached
	assert_eq(reached, [told[2].target_id] as Array[int], "%s: on that one alone" % what)


func test_r2_a_drawer_takes_its_classs_four_and_draws_each() -> void:
	for class_id: StringName in finished_classes():
		_of_class(class_id, SEED)
		_fight(_every_node(class_id))
		assert_eq(_drawer().abilities(), _four, "%s's drawer takes its four" % class_id)
		for ability: StringName in _four:
			assert_true(_world.class_drawers.takes(ability), "%s is taken" % ability)
			_check_use(ability)


func test_r2_a_landing_is_drawn_when_it_reached_someone() -> void:
	for class_id: StringName in finished_classes():
		_of_class(class_id, SEED)
		_fight(_every_node(class_id))
		for ability: StringName in _four:
			var held: Array[AbilityEffect] = _as_held(ability).effects
			for index: int in held.size():
				if held[index].comes_later() and not NOT_BOOKED.has(ability):
					_check_landing(ability, index)


## With an augment taken since its fight began, a landing is still the effect it was: the later
## one's own, not the one that stands in its place among the ability's effects now.
func test_r2_a_node_taken_mid_fight_changes_no_landing() -> void:
	var tried: int = 0
	for class_id: StringName in finished_classes():
		_of_class(class_id, SEED)
		_fight()
		for ability: StringName in _four:
			var two: Array[AugmentDef] = []
			for each: AugmentDef in Content.ability(ability).augments:
				if not each.adds.is_empty() and each.adds[0].comes_later():
					two.append(each)
			if two.size() < 2 or NOT_BOOKED.has(ability):
				continue
			tried += 1
			var what: String = "%s's %s" % [class_id, two[1].id]
			_hold([two[1].id])
			var told: Array[SimEvent] = _reaching(_landing(ability, two[1].id))
			_sim.party.hero(_user).set_talents(_nodes([two[0].id, two[1].id]))
			_shown.clear()
			assert_eq(_handed_on(told), 1, "%s lands" % what)
			assert_same(_shown[-1].effect, two[1].adds[0], "%s: as the fight began" % what)
			_hear([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])
			assert_eq(_handed_on(told), 1, "%s: told again in a new fight" % what)
			assert_same(_shown[-1].effect, two[0].adds[0], "%s: it is %s's" % [what, two[0].id])
	assert_gt(tried, 0, "abilities with two such augments")


## The hero uses [param ability] and its target falls at once: the [param index]th effect, which
## comes later around it, lands on those beside it, and shows where it fell.
func _check_after_the_fall(ability: StringName, index: int) -> void:
	var effect: AbilityEffect = _as_held(ability).effects[index]
	var what: String = "%s's %s, effect %d" % [_class, ability, index]
	_battle.echoes.clear()  # what the use before still had to land
	_make_wanted(ability)
	_gather_round()  # a move may be laid out by where they stand
	var used: SimEvent = _cast(ability)
	if used == null:
		return
	_play_to(used.tick)
	var target: Combatant = _battle.combatant(used.target_id)
	_gather_round(target)
	target.health = 1
	_battle.deal(_fighter(), target, 1, false, Battle.Via.PASSIVE)
	_shown.clear()
	_play_into(_tick_of(effect, used.tick))
	var mine: Array[Shown] = _shown.filter(
		func(s: Shown) -> bool:
			return s.landing.ability_id == ability and s.landing.target_id == index
	)
	assert_eq(mine.size(), 1, "%s lands, and is drawn" % what)
	if mine.is_empty():
		return
	var place: float = mine[0].landing.x * World.TILE
	assert_almost_eq(place, target.x * World.TILE, 0.5, "%s: where the target fell" % what)
	assert_false(mine[0].reached.has(target.id), "%s: not on the fallen" % what)
	_play_frames(2)
	var reach: float = (effect.radius + 1.0) * World.TILE
	var near: int = 0
	var astray: int = 0
	var from: float = minf(place, _fighter().x * World.TILE) - reach - 3.0 * World.TILE
	var to: float = maxf(place, _fighter().x * World.TILE) + reach + 3.0 * World.TILE
	for pixel: Vector2i in await _snap():
		near += 1 if absf(pixel.x - place) <= reach else 0
		astray += 1 if pixel.x < from or pixel.x > to else 0
	assert_gt(near, 0, "%s: something shows there" % what)
	assert_eq(astray, 0, "%s: and nothing far from the fight" % what)


## Every other living monster stands half a tile past [param one] (null: the first of them), and
## stays there.
func _gather_round(one: Combatant = null) -> void:
	for monster: Combatant in _battle.monsters:
		if not monster.is_alive():
			continue
		if one == null:
			one = monster
		if monster != one:
			monster.move_speed = 0.0
			monster.x = one.x + 0.5
			_world.character(monster.id).position.x = monster.x * World.TILE


func _left_standing() -> int:
	var standing: Array[Combatant] = []
	if _battle != null:
		standing = _battle.monsters.filter(func(c: Combatant) -> bool: return c.is_alive())
	return standing.size()


func test_r2_what_lands_around_the_fallen_is_drawn_there() -> void:
	var tried: int = 0
	for class_id: StringName in finished_classes():
		_of_class(class_id, SEED)
		var before: int = tried
		for ability: StringName in Content.hero_class(class_id).abilities:
			var held: Array[AbilityEffect] = Content.ability(ability).effects.duplicate()
			for each: AugmentDef in Content.ability(ability).augments:
				held.append_array(each.adds)
			for index: int in held.size():
				var around: bool = held[index].lands == AbilityEffect.Lands.AROUND_TARGET
				if not around or not held[index].comes_later() or NOT_BOOKED.has(ability):
					continue
				if tried == before or _left_standing() < 3:
					_fight(_every_node(class_id))
				tried += 1
				await _check_after_the_fall(ability, index)
				_drawer().clear()
	assert_gt(tried, 20, "later effects around a target")


## The hero's first ability with a later landing that hurts comes to its last with one monster left,
## which that kills: the landing is heard once the fight is over, and drawn.
func test_r2_the_landing_that_ends_the_fight_is_drawn() -> void:
	for class_id: StringName in finished_classes():
		_of_class(class_id, SEED)
		_fight()
		for ability: StringName in _four:
			var effect: AbilityEffect = _first_later(Content.ability(ability))
			var hurts: bool = effect != null and effect.does == AbilityEffect.Does.DAMAGE
			if not hurts or NOT_BOOKED.has(ability):
				continue
			var used: SimEvent = _cast(ability)
			_play_to(DrawerEffects.last_landing(effect, used.tick) - 1)
			_last_left(used.target_id)
			_shown.clear()
			_play_tick()
			assert_null(_battle, "%s's %s ends the fight" % [class_id, ability])
			assert_eq(_shown.size(), 1, "%s's %s: and is drawn" % [class_id, ability])
			break


## The hero winds [param ability] up, and a tick later whoever it is aimed at falls. The fight tells
## nobody that the wind-up is lost. With [param again] the hero begins the same again in that very
## tick, if somebody is left for it, and that one alone is seen; without, nothing is.
func _check_a_lost_wind_up(ability: StringName, again: bool) -> void:
	var what: String = "%s's %s, %s" % [_class, ability, "begun again" if again else "lost"]
	_drawer().clear()
	_battle.echoes.clear()
	_fighter().pending_action = null  # the wind-up it was left in
	_fighter().state = Combatant.State.IDLE
	_make_wanted(ability)
	var first: SimEvent = _cast(ability, SimEvent.Kind.ABILITY_STARTED)
	if first == null or first.target_id == _user:
		return
	var alone: Array[StringName] = _under_way(ability)
	var aimed: Combatant = _battle.combatant(first.target_id)
	aimed.health = 1
	_battle.deal(_fighter(), aimed, 1, false, Battle.Via.PASSIVE)
	if again:
		if first.target_id >= Expedition.FIRST_MONSTER_ID:
			_make_wanted(ability)
		_let(ability)
	var from: int = _heard.size()
	_play_tick()
	var next: SimEvent = _heard_since(from, ability, SimEvent.Kind.ABILITY_STARTED)
	var expected: Array[StringName] = []
	if next != null or ability in END_IN_THEIR_WAY:
		expected = alone
	assert_eq(_under_way(ability), expected, "%s: what shows is what shows of one" % what)
	var holder: ClassDrawer.Act = _drawer().figures.holder(_user)
	assert_true(holder == null or _drawer().acts().has(holder), "%s: nor has it the figure" % what)
	_seen_twice += 1 if next != null and not alone.is_empty() else 0


## What the acts of [param ability] are that the drawer shows.
func _under_way(ability: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for act: ClassDrawer.Act in _drawer().acts():
		if act.ability_id == ability:
			found.append(act.look)
	return found


## R9 of specs/410-the-lamplighter/spec.md.
func test_r9_a_wind_up_is_seen_once() -> void:
	_seen_twice = 0
	for class_id: StringName in finished_classes():
		for again: bool in [true, false]:
			_of_class(class_id, SEED)
			_fight(_every_node(class_id))
			for ability: StringName in _four:
				_check_a_lost_wind_up(ability, again)
	assert_gt(_seen_twice, 20, "abilities that show a wind-up and begin again")


## The hero winds [param ability] up. Somebody else's fall ends nothing of that; and once its acts
## are over, as in one long frame, none is told that the wind-up is lost.
func _check_a_wind_up_goes_on(ability: StringName) -> void:
	var what: String = "%s's %s: " % [_class, ability]
	_drawer().clear()
	_make_wanted(ability)
	var begun: SimEvent = _cast(ability, SimEvent.Kind.ABILITY_STARTED)
	if begun == null:
		return
	var alone: Array[StringName] = _under_way(ability)
	for monster: Combatant in _battle.monsters:
		if monster.is_alive() and monster.id != begun.target_id:
			_drawer()._on_sim_event(SimEvent.new(SimEvent.Kind.DIED, _sim.tick, monster.id, -1))
			break
	assert_eq(_under_way(ability), alone, what + "it goes on as somebody else falls")
	_hold_for(Content.ability(ability).windup + 0.5)
	alone = _under_way(ability)
	_drawer().lost(_user)
	if alone.is_empty():
		assert_eq(_under_way(ability), alone, what + "what is over stays over")


## R9 of specs/410-the-lamplighter/spec.md.
func test_r9_a_wind_up_ends_with_its_own_target_alone() -> void:
	for class_id: StringName in finished_classes():
		_of_class(class_id, SEED)
		_fight(_every_node(class_id))
		for ability: StringName in _four:
			_check_a_wind_up_goes_on(ability)
			_fighter().pending_action = null
			_fighter().state = Combatant.State.IDLE
