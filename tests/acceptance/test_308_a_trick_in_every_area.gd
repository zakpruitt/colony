extends MainFixture
## Acceptance tests for specs/308-a-trick-in-every-area/spec.md, one per requirement.
## R3 is in tools/tests/godot/test_328_the_game_by_the_hour.py; R5 is the reviewer's.

const TRICKS: Dictionary[StringName, StringName] = {
	&"spider": &"web",
	&"ogre": &"club_sweep",
	&"wraith": &"wither",
	&"fire_imp": &"ember_spit",
}
## The status each trick leaves, by R1's table; the Ogre's leaves none.
const LEAVES: Dictionary[StringName, AbilityEffect.Status] = {
	&"web": AbilityEffect.Status.SLOWED,
	&"wither": AbilityEffect.Status.WEAKENED,
	&"ember_spit": AbilityEffect.Status.BURNING,
}
## The one monster of a held fight.
const MONSTER_ID: int = Expedition.FIRST_MONSTER_ID
const FIGHT_SECONDS: float = 30.0
## The areas with stages none of the four live on, and the last such stage. Ember Deep has none:
## its Fire imps are there from the first.
const WITHOUT: Dictionary[StringName, int] = {&"mossy_hollow": 1, &"claypits": 2, &"old_crypt": 2}
## The state hash of [method _run_without], every 2,000 ticks, before a monster had a trick.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const HASHES: Dictionary[StringName, Array] = {
	&"mossy_hollow": [680860590, 3433538193, 3317075186],
	&"claypits": [3054771361, 1583807679, 2217913959],
	&"old_crypt": [821119055, 2203416222, 3470444048],
}

# --- Helpers -------------------------------------------------------------------


## A fight of the four starting classes, unable to fall and with no abilities of their own, against
## one [param monster] that cannot fall either; a [param champion] one if asked.
func _trick_fight(monster: StringName, champion: bool = false) -> Battle:
	var def: MonsterDef = Content.monster(monster)
	var heroes: Array[Combatant] = []
	for class_id: StringName in Party.STARTING_CLASSES:
		heroes.append(
			Combatant.from_hero(Content.hero_class(class_id), def.base_level, heroes.size() + 1)
		)
	var alone: Array[Combatant] = [Combatant.from_monster(def, def.base_level, MONSTER_ID)]
	if champion:
		var area: AreaDef = Content.area(Content.area_ids()[0])
		for seed_value: int in 4000:
			Champions.crown(alone, area, Champions.FROM_STAGE, SimRng.new(seed_value))
			if alone[0].champion:
				break
		assert_true(alone[0].champion, "setup: the %s is crowned" % monster)
	for fighter: Combatant in heroes + alone:
		fighter.max_health = 10_000_000
		fighter.health = fighter.max_health
	return Battle.new(heroes, alone, 0.0, 17.0, true, SimRng.new(308).fork("battle"))


## The state hash every 2,000 ticks of a party of [param area] held on the stages without any of
## the four, each fight checked for them.
func _run_without(area: StringName) -> Array:
	var sim := Simulation.new(308)
	raise_party(sim, Content.area(area).base_level + 6)
	sim.set_auto_push(false)
	sim.expedition.travel.open[area] = true
	if area == sim.expedition.area:
		sim.set_target_depth(WITHOUT[area])
	else:
		sim.set_destination(area, WITHOUT[area])
	var hashes: Array = []
	var fights: int = 0
	for i: int in 6000:
		sim.step()
		for event: SimEvent in sim.drain_events():
			if event.kind == SimEvent.Kind.ENCOUNTER_STARTED and sim.expedition.place == area:
				fights += 1
		if sim.expedition.battle != null:
			for monster: Combatant in sim.expedition.battle.monsters:
				if TRICKS.has(monster.def_id):
					fail_test("a %s is met in %s" % [monster.def_id, area])
					return hashes
		if i % 2000 == 1999:
			hashes.append(sim.state_hash())
	assert_gt(fights, 5, "%s: the party fights there" % area)
	return hashes


# --- R1 ------------------------------------------------------------------------


func test_r1_four_monsters_have_a_trick() -> void:
	for monster: StringName in Content.monster_ids():
		var def: MonsterDef = Content.monster(monster)
		var wanted: Array[StringName] = []
		if TRICKS.has(monster):
			wanted.append(TRICKS[monster])
		if not def.guardian:
			assert_eq(def.abilities, wanted, "%s: its trick, or none" % monster)

	for monster: StringName in TRICKS:
		var id: StringName = TRICKS[monster]
		var ability: AbilityDef = Content.ability(id)
		assert_not_null(ability, "%s is found" % id)
		if ability == null:
			continue
		assert_eq(ability.validate(), PackedStringArray(), "%s is valid" % id)
		assert_eq(ability.resource_path, "res://data/monster_abilities/%s.tres" % id)
		assert_false(ability.ready_at_start, "%s is not ready as a fight starts" % id)
		if id == &"club_sweep":
			assert_almost_eq(ability.windup, 1.0, 0.25, "the sweep winds up about a second")
		var battle: Battle = _trick_fight(monster)
		var uses: int = 0
		var burned: int = 0
		var many: int = 0
		for i: int in ticks_in(FIGHT_SECONDS):
			battle.step()
			var events: Array[SimEvent] = battle.drain_events()
			for e: SimEvent in _of_kind(events, SimEvent.Kind.ABILITY_STARTED, MONSTER_ID):
				assert_gte(e.tick, ticks_in(maxf(ability.cooldown, 1.0)), "%s: not at once" % id)
				assert_eq(e.amount, ticks_in(ability.windup), "%s: its wind-up" % id)
			var used: Array[SimEvent] = _of_kind(events, SimEvent.Kind.ABILITY_USED, MONSTER_ID)
			if not used.is_empty():
				uses += 1
				many = maxi(many, _check_trick(battle, ability, used[0], events))
			elif id == &"ember_spit":
				for hit: SimEvent in _of_kind(events, SimEvent.Kind.HIT, MONSTER_ID):
					var bearer: Combatant = battle.combatant(hit.target_id)
					if bearer.has_status(AbilityEffect.Status.BURNING):
						burned += 1
		assert_gte(uses, 3, "%s is used again and again" % id)
		if id == &"club_sweep":
			assert_gt(many, 1, "the sweep hits more than one")
		if id == &"ember_spit":
			assert_gt(burned, 5, "the ember burns")


## Checks whom [param ability], used by the monster in the tick of [param events], hit and left its
## status on, and for how long. Returns how many heroes it hit.
func _check_trick(
	battle: Battle, ability: AbilityDef, used: SimEvent, events: Array[SimEvent]
) -> int:
	var id: StringName = ability.id
	var effect: AbilityEffect = ability.effects[0]
	var hit: Array[int] = []
	for e: SimEvent in _of_kind(events, SimEvent.Kind.HIT, MONSTER_ID):
		hit.append(e.target_id)
	var began: Array[SimEvent] = _of_kind(events, SimEvent.Kind.STATUS_BEGAN, MONSTER_ID)
	assert_eq(used.ability_id, id, "it is %s" % id)
	assert_eq(battle.combatant(used.target_id).team, Combatant.Team.HEROES, "%s: at a hero" % id)
	if LEAVES.has(id):
		assert_eq(began.size(), 1, "%s: on its target alone" % id)
		if began.size() == 1:
			assert_eq(began[0].target_id, used.target_id, "%s: on its target" % id)
			assert_eq(began[0].status, LEAVES[id], "%s: its status" % id)
			assert_eq(began[0].amount, ticks_in(effect.seconds), "%s: its length" % id)
			assert_gte(effect.seconds, 2.0, "%s: for some seconds" % id)
		return hit.size()
	var near: Array[int] = []
	for hero: Combatant in battle.heroes:
		if absf(hero.x - battle.monsters[0].x) <= effect.radius + Battle.EPSILON:
			near.append(hero.id)
	assert_lt(near.size(), battle.heroes.size(), "a hero stands clear of the sweep")
	assert_eq(hit, near, "the sweep hits every hero within its reach")
	assert_eq(began.size(), 0, "and leaves nothing on them")
	return hit.size()


# --- R2 ------------------------------------------------------------------------


func test_r2_a_trick_is_told() -> void:
	for monster: StringName in TRICKS:
		var id: StringName = TRICKS[monster]
		var kinds: Array[SimEvent.Kind] = []
		var battle: Battle = _trick_fight(monster, monster == &"ogre")
		for i: int in ticks_in(FIGHT_SECONDS):
			battle.step()
			for e: SimEvent in battle.drain_events():
				if e.source_id == MONSTER_ID and e.ability_id == id and not kinds.has(e.kind):
					kinds.append(e.kind)
		var wanted: Array[SimEvent.Kind] = [
			SimEvent.Kind.ABILITY_STARTED, SimEvent.Kind.ABILITY_USED
		]
		if LEAVES.has(id):
			wanted.append_array([SimEvent.Kind.STATUS_BEGAN, SimEvent.Kind.STATUS_ENDED])
		assert_eq(kinds.slice(0, wanted.size()), wanted, "%s: told in this order" % id)

	_check_web_on_screen()


## In a Main, a Spider's Web: its name over it, and the slowed mark on its target's frame.
func _check_web_on_screen() -> void:
	var sim := Simulation.new(308)
	raise_party(sim, 3)
	sim.set_auto_push(false)
	var main: Main = _main_of(sim)
	var run: Expedition = main.simulation.expedition
	main.simulation.set_auto_push(false)
	main.simulation.set_target_depth(2)
	var spider_here: Callable = func() -> bool: return _spider_of(run.battle) != null
	if not step_until(main.simulation, spider_here, LIMIT_TICKS_10_MIN):
		return
	var parts: Array[StringName] = [&"effects", &"hud", &"milestones", &"moment"]
	var named: bool = false
	var webbed: int = -1
	var marked: bool = false
	for i: int in ticks_in(20.0):
		var battle: Battle = run.battle
		var spider: Combatant = _spider_of(battle)
		if spider == null or marked:
			break
		# The fight is held until the web has landed: nobody falls.
		for fighter: Combatant in battle.fighters():
			fighter.max_health = 10_000_000
			fighter.health = fighter.max_health
		_frame(main, 1, 1.0 / Simulation.TICKS_PER_SECOND, parts)
		main.world.ambience.advance(1.0 / Simulation.TICKS_PER_SECOND)
		for node: Node in main.world.fx.nodes(&"ability_name"):
			var text: FxText = node as FxText
			var over: Combatant = battle.combatant(text.follow_id)
			var by_spider: bool = over != null and over.def_id == &"spider"
			named = named or (by_spider and text.text == "Web")
		for hero: Combatant in battle.heroes:
			if hero.has_status(AbilityEffect.Status.SLOWED):
				webbed = hero.id
		for frame: HeroFrameView in _frames_of(main):
			if frame.hero_id == webbed:
				marked = frame.status_icons.kinds.has(AbilityEffect.Status.SLOWED)
	assert_true(named, "Web's name shows over the Spider")
	assert_true(marked, "its target's frame shows it slowed")


## The first living Spider of [param battle], or null.
static func _spider_of(battle: Battle) -> Combatant:
	if battle != null:
		for monster: Combatant in battle.monsters:
			if monster.def_id == &"spider" and monster.is_alive():
				return monster
	return null


## The party's frames on [param main]'s UI layer.
static func _frames_of(main: Main) -> Array[HeroFrameView]:
	var found: Array[HeroFrameView] = []
	for node: Node in main.find_children("*", "HeroFrameView", true, false):
		found.append(node as HeroFrameView)
	return found


# --- R4 ------------------------------------------------------------------------


func test_r4_nothing_else_changes() -> void:
	for area: StringName in WITHOUT:
		assert_eq(_run_without(area), HASHES[area], "%s without the four is as it was" % area)
