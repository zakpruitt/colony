extends DarkStageFixture
## Acceptance tests for specs/349-effects-that-follow-the-look/spec.md: an ability's look in one
## tone, the one worn now; push dust at one rate; a stage lit whole that stays lit; and nothing
## walked or drawn while there is nothing to show. R6 is the older tests.

const KNIGHT: StringName = &"knight"
const VERDIGRIS: StringName = &"knight_verdigris"
const WHIRL: StringName = &"whirl_of_coals"
const GUARD: StringName = &"ember_guard"
const SKYFALL: StringName = &"skyfall"
const CLEAVE: StringName = &"cinder_cleave"
## How many classes play in one fight, and the skin of no cosmetic, which puts a tone no class has
## on a look.
const A_PARTY: int = 4
const NOBODYS: StringName = &"nobodys"
## The looks that show whatever is played: each blow on the Shellback runs into its shell.
const ALWAYS_SHOWN: Array[StringName] = [&"give_it_back"]
const FIGHT_LIMIT: int = 20_000
const PHASE_TICKS: int = 110
const TICK_FRAME: float = 1.0 / Simulation.TICKS_PER_SECOND / GamePace.RATE
## Seconds a push's dust falls, and the puffs 60 frames a second make in them.
const DUST_SECONDS: float = 0.35
const PUFFS: int = 21

# --- Helpers -------------------------------------------------------------------


## A world with its effects over a fight of [param classes] (every node held), whose monsters
## cannot fall and barely hurt.
func _held_fight(classes: Array[StringName]) -> Battle:
	_sim = Simulation.new(SEED)
	for i: int in classes.size():
		stand_in(_sim.party, classes[i], i)
	for hero: Hero in _sim.party.heroes:
		raise(hero, 30)
		hero.set_talents(_every_node(hero.class_id))
	_build_world()
	_frame_parts = [_fx.advance]
	_frame(0)
	step_until(_sim, _fighting, FIGHT_LIMIT)
	var battle: Battle = _sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = 1_000_000_000
		monster.health = monster.max_health
		monster.damage = 1
	_frame(0)
	_frame(1)
	return battle


func _knights_look(ability: StringName) -> AbilityLook:
	return _world.class_drawers.drawer(KNIGHT)._looks[ability]


## The colours of the sparks one blow of the knight's [param ability] throws, told by hand at
## tick [param tick].
func _sparks_of_a_blow(ability: StringName, tick: int) -> Dictionary[Color, bool]:
	var drawer: KnightDrawer = _world.class_drawers.drawer(KNIGHT) as KnightDrawer
	var knight: int = hero_of(_sim.party, KNIGHT).id
	var foe: int = _sim.expedition.battle.monsters[0].id
	var held: AbilityDef = Content.ability(ability)
	var use := SimEvent.new(SimEvent.Kind.ABILITY_USED, tick, knight, foe)
	use.ability_id = ability
	var blow := SimEvent.new(SimEvent.Kind.HIT, tick, knight, foe, 5)
	drawer.clear()
	_knights_look(ability).used(use, held)
	if ability == WHIRL:
		(_knights_look(WHIRL) as KnightWhirl).hit(blow, held.effects[0])
	elif ability != SKYFALL:
		_knights_look(ability).struck(blow)
	var found: Dictionary[Color, bool] = {}
	for colour: Color in drawer._spark_colour:
		found[colour] = true
	return found


## A tone no class and no cosmetic has.
static func _tone_of_nobody() -> DeepglowTone:
	var made := DeepglowTone.new()
	made.colour = Color(0.125, 0.5, 0.25)
	made.hot = Color(0.25, 1.0, 0.5)
	made.dim = Color(0.0, 0.25, 0.125)
	return made


## The puffs a monster pushed by a hero's Frost Nova sheds, its dust's seconds stepped at
## [param rate] frames a second.
func _puffs_at(rate: float) -> int:
	var effects: AbilityEffects = _fx.ability_effects
	for i: int in 3:
		_world.fx.advance(1.0)
	assert_eq(effects.particles(&"dust"), 0, "(no dust left from before)")
	var push := SimEvent.new(
		SimEvent.Kind.ABILITY_USED, _sim.tick, hero_of(_sim.party, KNIGHT).id, _monster()
	)
	push.ability_id = &"frost_nova"
	effects._on_sim_event(push)
	for i: int in ceili(DUST_SECONDS * rate) + 1:
		effects.advance(1.0 / rate)
	return effects.particles(&"dust")


## Two real frames, so what the frames played by hand freed is gone before GUT counts orphans.
func after_each() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	super()


# --- R1 ------------------------------------------------------------------------


func test_r1_sparks_take_the_colourway_worn_now() -> void:
	_held_fight([KNIGHT])
	var own: DeepglowTone = HeroLooks.own_tone(KNIGHT)
	var worn: DeepglowTone = Deepglow.of_colourway(VERDIGRIS)
	assert_ne(own.colour, worn.colour, "(two tones)")
	var blows: Array[StringName] = [WHIRL, GUARD, SKYFALL, CLEAVE]
	for ability: StringName in blows:
		var before: Dictionary[Color, bool] = _sparks_of_a_blow(ability, _sim.tick + 1)
		assert_true(before.has(own.colour), "%s: sparks in the Knight's own colour" % ability)
	MainFixture.wear_colourway(_sim, KNIGHT, VERDIGRIS)
	_frame(1)
	for ability: StringName in blows:
		var after: Dictionary[Color, bool] = _sparks_of_a_blow(ability, _sim.tick + 2)
		assert_true(after.has(worn.colour), "%s: sparks in the new colour" % ability)
		assert_true(after.has(worn.hot), "%s: and its hot" % ability)
		assert_false(after.has(own.colour), "%s: none in the old colour" % ability)
		assert_false(after.has(own.hot), "%s: nor its hot" % ability)


# --- R2 ------------------------------------------------------------------------


## Every ability of every finished class, all its nodes held, is played through a fight with its
## look in a tone nobody has: each pixel and each spark is of that tone or of what the class mixes
## from it ([method ClassTable.mixed_colours]), white, or the cut's black. A look is dressed as its
## turn comes, so that one painting in the tone of another yet to come is seen.
func test_r2_a_look_is_one_tone_throughout() -> void:
	var classes: Array[StringName] = finished_classes()
	for first: int in range(0, classes.size(), A_PARTY):
		await _play_in_one_tone(classes.slice(first, first + A_PARTY))


func _play_in_one_tone(classes: Array[StringName]) -> void:
	var battle: Battle = _held_fight(classes)
	var tone: DeepglowTone = _tone_of_nobody()
	var allowed: Array[Color] = [tone.hot, tone.dim, Color.WHITE, Deepglow.colour(&"fill")]
	_world.looks._skin_tones[NOBODYS] = tone
	var all: Dictionary[int, Array] = {}
	for fighter: Combatant in battle.heroes:
		all[fighter.id] = fighter.abilities.duplicate()
		fighter.strikes_mend = false  # one whose do uses nothing on an enemy while anyone is hurt
	for place: int in 4:
		var drawers: Dictionary[StringName, ClassDrawer] = {}
		var its_own: Dictionary[StringName, Array] = {}
		for class_id: StringName in classes:
			var ability: StringName = Content.hero_class(class_id).abilities[place]
			var drawer: ClassDrawer = _world.class_drawers.drawer(class_id)
			drawer.clear()
			drawer.recording = true
			for look: StringName in drawer._looks:
				if look == ability or ALWAYS_SHOWN.has(look):
					_world.looks._wear_skin(class_id, look, NOBODYS)
					drawer._looks[look].dress()
			drawers[ability] = drawer
			its_own[ability] = [tone.colour] + ClassTable.of(class_id).mixed_colours(tone)
			var fighter: Combatant = battle.combatant(hero_of(_sim.party, class_id).id)
			var kept: Array[AbilityDef] = []
			for held: AbilityDef in all[fighter.id]:
				if held.id == ability:
					kept.append(held)
			fighter.health = fighter.max_health / 2  # hurt, so a mending has someone to mend
			fighter.memory.kept = fighter.max_health / 2  # and has kept what it may give back
			fighter.abilities = kept
			fighter.pending_action = null
			fighter.action_ready_tick[ability] = 0
		var strays: Dictionary[StringName, Dictionary] = {}
		var painted: Dictionary[StringName, bool] = {}
		for i: int in PHASE_TICKS:
			_frame(1, TICK_FRAME)
			await get_tree().process_frame
			for ability: StringName in drawers:
				var drawer: ClassDrawer = drawers[ability]
				var seen: Array[Color] = []
				seen.assign(drawer.recorded.values())
				seen.append_array(drawer._spark_colour)
				for colour: Color in seen:
					if its_own[ability].has(colour):
						painted[ability] = true
					elif not allowed.has(colour):
						strays.get_or_add(ability, {})[colour.to_html(false)] = true
		for ability: StringName in drawers:
			assert_true(painted.has(ability), "%s: drawn in its look's colour" % ability)
			var found: Dictionary = strays.get(ability, {})
			assert_eq(found.keys(), [], "%s: and in no other" % ability)
			drawers[ability].recording = false


# --- R3 ------------------------------------------------------------------------


func test_r3_push_dust_falls_at_one_rate() -> void:
	StandInAbilities.install([&"frost_nova"])
	_held_fight([KNIGHT])
	var slow: int = _puffs_at(30.0)
	var even: int = _puffs_at(60.0)
	var quick: int = _puffs_at(144.0)
	assert_between(even, PUFFS - 1, PUFFS + 1, "about %d puffs at 60 frames a second" % PUFFS)
	assert_between(quick, even - 1, even + 1, "as many at 144")
	assert_between(slow, even - 1, even + 1, "and at 30")
	StandInAbilities.remove([&"frost_nova"])


# --- R4 ------------------------------------------------------------------------


func test_r4_a_stage_lit_whole_stays_lit() -> void:
	var found: Vector3i = _widest_room(20)
	_watch_rooms(_arrived(found.x, STAGE, STAGE + 1))
	var rooms: AmbienceRooms = _ambience.rooms
	var lamps: Array[AmbienceProp] = rooms._dressed[STAGE].lamps
	# The room is lit, then forgotten: its torches go out one after another.
	rooms._lit[found.y] = true
	rooms._apply(STAGE)
	rooms._lit.erase(found.y)
	rooms._stagger(found.y, Vector2.ZERO, false)
	assert_gt(rooms.gutters(), 0, "torches still to go out")
	rooms.light_all(true)
	assert_eq(rooms.gutters() + rooms.flares(), 0, "nothing is left catching or going out")
	for i: int in 180:
		rooms.advance(STEP)
	var out: int = 0
	for lamp: AmbienceProp in lamps:
		out += int(not lamp.lit)
	assert_gt(lamps.size(), 3, "(a stage with lamps)")
	assert_eq(out, 0, "every lamp of the stage is lit")


# --- R5 ------------------------------------------------------------------------


## Pins what the one helper answers: over every ability and every choice of its augments, each
## held augment's first effect as the ability holds it, and nothing for one not held.
func test_r5_one_helper_tells_which_effect_an_augment_added() -> void:
	var asked: int = 0
	var wrong: Array[String] = []
	for class_id: StringName in Content.hero_class_ids():
		for id: StringName in Content.hero_class(class_id).abilities:
			var plain: AbilityDef = Content.ability(id)
			for choice: int in 1 << plain.augments.size():
				var taken: Array[StringName] = []
				for i: int in plain.augments.size():
					if choice & (1 << i):
						taken.append(plain.augments[i].id)
				var held: AbilityDef = plain.augmented(taken)
				var at: int = plain.effects.size()
				for augment: AugmentDef in plain.augments:
					var want: AbilityEffect = null
					if taken.has(augment.id) and not augment.adds.is_empty():
						want = held.effects[at]
						at += augment.adds.size()
					asked += 1
					if DrawerEffects.added_by(held, augment.id) != want:
						wrong.append("%s of %s with %s" % [augment.id, id, taken])
	assert_gt(asked, 1000, "every ability with every choice")
	assert_eq(wrong, [] as Array[String], "each is answered right")


func test_r5_nothing_is_walked_or_drawn_with_nothing_to_show() -> void:
	var battle: Battle = _held_fight([KNIGHT])
	var marks: StatusMarks = _fx.ability_effects.marks
	var draws: Array[int] = [0]
	draws_of(marks, draws)
	_world.bolts.clear()
	marks.book._on.clear()
	for i: int in 3:
		_fx.advance(STEP)
		await get_tree().process_frame
	draws[0] = 0
	var walks: int = _fx._trails.walks
	for i: int in 10:
		_fx.advance(STEP)
		await get_tree().process_frame
	assert_eq(draws[0], 0, "no mark, no draw")
	assert_eq(_fx._trails.walks, walks, "no bolt, no walk")
	# A bolt in flight is walked, and leaves its trail; a status is drawn while it lasts, and once
	# more to clear.
	var foe: int = battle.monsters[0].id
	var shooter: int = hero_of(_sim.party, KNIGHT).id
	_world.bolts.launch(
		SimEvent.new(SimEvent.Kind.PROJECTILE_LAUNCHED, _sim.tick, shooter, foe, 30), 0.0
	)
	assert_eq(_world.bolts.flying.size(), 1, "(a bolt flies)")
	var began := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, _sim.tick, shooter, foe, 90)
	began.status = AbilityEffect.Status.MARKED
	marks.book.observe(began)
	for i: int in 4:
		_world.bolts.fly(0.1)
		_fx.advance(STEP)
		await get_tree().process_frame
	assert_eq(_fx._trails.walks, walks + 4, "a bolt in flight is followed each frame")
	assert_gt(_fx.particles().filter(_is_trail).size(), 0, "and leaves its trail")
	assert_eq(draws[0], 4, "a mark is drawn each frame it shows")
	assert_has(marks.drawn(foe), "mark:marked", "over whoever has it")
	_world.bolts.clear()
	marks.book._on.clear()
	for i: int in 6:
		_fx.advance(STEP)
		await get_tree().process_frame
	assert_eq(draws[0], 5, "once more to clear it, and not again")
	assert_eq(marks.drawn(foe), [] as Array[String], "nothing is left of it")
	assert_lte(_fx._trails.walks, walks + 5, "the bolt is forgotten, and not looked for again")
	assert_true(_fx._trails._trail_from.is_empty(), "nothing of it is kept")


static func _is_trail(particle: FxParticle) -> bool:
	return particle.kind == &"trail"
