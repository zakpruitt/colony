extends "res://tests/support/hud_fixture.gd"
## Acceptance tests for specs/188-one-look-one-drawer/spec.md (R1's fingerprints are spec 175's
## test, R6 is spec 160's; R4 and R5 are shown by the rule's test in tools/tests/; R7 is read).
##
## Each test builds a World with its CombatEffects (no HUD) on a seeded simulation stepped into a
## real fight whose monsters cannot fall, and tells a drawer its events by hand, stamped with the
## simulation's tick. A look that notes what it is told stands in for an ability's own.

const SEED: int = 188
const FIGHT_LIMIT: int = 20_000
## A fighter the world shows no picture of.
const UNSEEN: int = 9_999
const CLEAVE: StringName = &"cinder_cleave"
## Backswing's effect among Cinder Cleave's, as a hero holding every node has them.
const BACKSWING: int = 3
const WITH_A_BOOK: Array[StringName] = [
	&"bard", &"cleric", &"mage", &"ranger", &"rogue", &"tinker", &"witch_doctor"
]

var _hero: int = -1


class RangerSpy:
	extends RangerLook
	var told: Array[String] = []

	func started(_event: SimEvent, _ability: AbilityDef) -> void:
		told.append("started")

	func status(_event: SimEvent) -> void:
		told.append("status")

	func ending(_act: ClassDrawer.Act) -> void:
		told.append("ending")


class RogueSpy:
	extends RogueLook
	var told: Array[String] = []

	func started(_event: SimEvent, _ability: AbilityDef) -> void:
		told.append("started")

	func status(_event: SimEvent) -> void:
		told.append("status")


class TinkerSpy:
	extends TinkerLook
	var told: Array[String] = []

	func struck(_event: SimEvent) -> void:
		told.append("struck")


class ClericSpy:
	extends ClericLook
	var told: Array[String] = []

	func laid(_event: SimEvent) -> void:
		told.append("laid")

	func status_ended(_event: SimEvent) -> void:
		told.append("status_ended")


class MageSpy:
	extends MageLook
	var told: Array[String] = []

	func started(_event: SimEvent, _ability: AbilityDef) -> void:
		told.append("started")

	func struck(_event: SimEvent) -> void:
		told.append("struck")

	func status(_event: SimEvent) -> void:
		told.append("status")

	func laid(_event: SimEvent) -> void:
		told.append("laid")

	func status_ended(_event: SimEvent) -> void:
		told.append("status_ended")

	func ending(_act: ClassDrawer.Act) -> void:
		told.append("ending")


class BardSpy:
	extends BardLook
	var told: Array[String] = []

	func laid(_event: SimEvent) -> void:
		told.append("laid")

	func status_ended(_event: SimEvent) -> void:
		told.append("status_ended")


## A look that notes what it is handed, and begins an act at the use so it has one to draw.
class Seen:
	extends AbilityLook
	var by: ClassDrawer
	var told: Array[String] = []
	var reached: int = 0

	func used(event: SimEvent, _ability: AbilityDef) -> void:
		told.append("used")
		by.begin(&"seen", event, 5.0)

	func landed(_event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
		told.append("landed %s" % augment)
		reached = by.reached_count()

	func struck(_event: SimEvent) -> void:
		told.append("struck")

	func tick(_act: ClassDrawer.Act, _delta: float) -> void:
		if not told.has("tick"):
			told.append("tick")

	func draw(_act: ClassDrawer.Act) -> void:
		if not told.has("draw"):
			told.append("draw")


## A drawer of the Knight's made with one look, for Cinder Cleave.
class OneLook:
	extends ClassDrawer
	var seen := Seen.new()

	func _init() -> void:
		seen.by = self
		add_look(CLEAVE, seen)

	func class_id() -> StringName:
		return &"knight"


func before_each() -> void:
	_sim = Simulation.new(SEED)
	_hero = _sim.party.heroes[0].id
	_build_world()
	_frame_ticks = 0
	_frame_parts = [_fx.advance]
	_frame(0)
	step_until(_sim, _fighting, FIGHT_LIMIT)
	for monster: Combatant in _sim.expedition.battle.monsters:
		monster.max_health = 1_000_000
		monster.health = monster.max_health
	_frame(0)
	_frame(1)


# --- Helpers -------------------------------------------------------------------


func _drawer_of(class_id: StringName) -> ClassDrawer:
	return _world.class_drawers.drawer(class_id)


## An event of [param kind] and [param ability] from [param source], now.
func _told_now(kind: SimEvent.Kind, ability: StringName, source: int, target: int = -1) -> SimEvent:
	var event := SimEvent.new(kind, _sim.tick, source, target)
	event.ability_id = ability
	return event


func _first_monster() -> int:
	return _sim.expedition.battle.monsters[0].id


## Tells the world [param events] and shows a frame.
func _tell_world(events: Array[SimEvent]) -> void:
	_sim._events.append_array(events)
	_frame(0)


# --- R1 ------------------------------------------------------------------------


func test_r1_each_difference_is_kept() -> void:
	assert_not_null(_world.character(_hero), "the hero is shown")
	assert_null(_world.character(UNSEEN), "and the unseen fighter is not")
	_check_the_books()
	_check_setup()
	_check_the_bards_notes()
	_check_the_fights_end()
	_check_clear()
	_check_wind_ups()
	_check_blows()
	_check_events()


## The book's slack and whole-side landings, and the three books that ask a fighter's middle.
func _check_the_books() -> void:
	var slack: Dictionary[StringName, float] = {
		&"bard": LandingBook.ANYWHERE,
		&"cleric": LandingBook.ANYWHERE,
		&"mage": LandingBook.ANYWHERE,
		&"witch_doctor": LandingBook.ANYWHERE,
		&"ranger": RangerDrawer.REACH_SLACK,
		&"rogue": RogueDrawer.REACH_SLACK,
		&"tinker": TinkerDrawer.REACH_SLACK,
	}
	var asking: Array[StringName] = [&"bard", &"cleric", &"witch_doctor"]
	for class_id: StringName in WITH_A_BOOK:
		var book: LandingBook = _drawer_of(class_id).get(&"_book")
		assert_not_null(book, "%s: a book" % class_id)
		if book == null:
			continue
		assert_eq(book._slack, slack[class_id], "%s: its book's slack" % class_id)
		var whole: Array[AbilityEffect.Lands] = []
		if class_id == &"tinker":
			whole = TinkerDrawer.WHOLE_SIDE
		assert_eq(book._whole_side, whole, "%s: its whole-side landings" % class_id)
		var asks: bool = book.middle_of.is_valid()
		assert_eq(asks, asking.has(class_id), "%s: whether its book asks middles" % class_id)
		if asks:
			var middle: Vector2 = book.middle_of.call(_hero)
			var own: Vector2 = _drawer_of(class_id).call(&"middle_of", _hero)
			assert_eq(middle, own, "%s: its drawer's own" % class_id)


## The Tinker's table of augments is filled as it is set up; another's on the first ask.
func _check_setup() -> void:
	var tinker: TinkerDrawer = autofree(TinkerDrawer.new())
	tinker.setup(_world)
	assert_false(tinker._later.is_empty(), "the Tinker's table is filled at setup")
	var mage: MageDrawer = autofree(MageDrawer.new())
	mage.setup(_world)
	assert_true(mage._later.is_empty(), "the Mage's is not")


## The Bard advances its notes and redraws for them, and clears them.
func _check_the_bards_notes() -> void:
	var bard: BardDrawer = _drawer_of(&"bard") as BardDrawer
	bard.clear()
	bard.notes().throw(Vector2(100, 100), Vector2(0, -10), 5.0, 0.0)
	var before: int = bard.redraws
	var at: Vector2 = bard.notes().place(0)
	bard.advance(0.5, false)
	assert_ne(bard.notes().place(0), at, "the Bard's notes move as it advances")
	assert_gt(bard.redraws, before, "and it redraws for them")
	bard.clear()
	assert_eq(bard.notes().count(), 0, "the Bard's notes are cleared with it")


## Whom the fight's end is told to, the lob in the air, and the heights the Tinker keeps.
func _check_the_fights_end() -> void:
	var ranger: RangerDrawer = _drawer_of(&"ranger") as RangerDrawer
	var arrows := RangerSpy.new(ranger)
	ranger.clear()
	ranger._looks[RangerLongshot.ID] = arrows
	var used: SimEvent = _told_now(SimEvent.Kind.ABILITY_USED, RangerLongshot.ID, _hero)
	ranger.begin(&"plain", used, 5.0)
	ranger.fight_over()
	assert_does_not_have(arrows.told, "ending", "a Ranger's act with no end tick is not told")
	var waits: ClassDrawer.Act = ranger.begin(&"waits", used, 5.0)
	waits.end_tick = _sim.tick + 100
	ranger.fight_over()
	assert_eq(arrows.told.count("ending"), 1, "one that waits on the fight is")
	ranger.clear()

	var mage: MageDrawer = _drawer_of(&"mage") as MageDrawer
	var stars := MageSpy.new(mage)
	mage.clear()
	mage._looks[MageLance.ID] = stars
	mage.begin(&"plain", _told_now(SimEvent.Kind.ABILITY_USED, MageLance.ID, _hero), 5.0)
	var wind: ClassDrawer.Act = mage.begin(
		&"wind", _told_now(SimEvent.Kind.ABILITY_STARTED, MageLance.ID, _hero), 5.0
	)
	mage.height_of(_hero)
	assert_true(mage._heights.has(_hero), "a height is kept")
	mage.fight_over()
	assert_eq(stars.told.count("ending"), 2, "another's every act is told")
	assert_does_not_have(mage.acts(), wind, "a wind-up's act ends with the fight")
	assert_false(mage._heights.has(_hero), "and the heights are let go")
	mage.clear()

	var tinker: TinkerDrawer = _drawer_of(&"tinker") as TinkerDrawer
	tinker.clear()
	var lob: ClassDrawer.Act = tinker.begin(
		&"lob", _told_now(SimEvent.Kind.ABILITY_STARTED, TinkerLob.ID, _hero), 5.0
	)
	var other: ClassDrawer.Act = tinker.begin(
		&"other", _told_now(SimEvent.Kind.ABILITY_STARTED, TinkerScan.ID, _hero + 1), 5.0
	)
	tinker.height_of(_hero)
	tinker.fight_over()
	assert_has(tinker.acts(), lob, "the Tinker's lob in the air outlives the fight's end")
	assert_does_not_have(tinker.acts(), other, "another wind-up's act of its does not")
	assert_true(tinker._heights.has(_hero), "the Tinker keeps its heights past the fight")
	tinker.clear()


## What a clearing lets go of.
func _check_clear() -> void:
	var tinker: TinkerDrawer = _drawer_of(&"tinker") as TinkerDrawer
	tinker.middle_of(_hero)
	assert_true(tinker._middles.has(_hero), "the Tinker keeps where a fighter's middle was")
	tinker.clear()
	assert_true(tinker._middles.is_empty(), "and lets go of it as it is cleared")
	assert_true(tinker._heights.is_empty(), "its heights too")


## Whose look hears a wind-up.
func _check_wind_ups() -> void:
	var ranger: RangerDrawer = _drawer_of(&"ranger") as RangerDrawer
	var arrows := RangerSpy.new(ranger)
	ranger._looks[RangerLongshot.ID] = arrows
	var ability: AbilityDef = Content.ability(RangerLongshot.ID)
	ranger._started(_told_now(SimEvent.Kind.ABILITY_STARTED, RangerLongshot.ID, UNSEEN), ability)
	assert_eq(arrows.told.count("started"), 1, "a Ranger's wind-up with no sprite reaches it")

	var mage: MageDrawer = _drawer_of(&"mage") as MageDrawer
	var stars := MageSpy.new(mage)
	mage._looks[MageLance.ID] = stars
	ability = Content.ability(MageLance.ID)
	mage._started(_told_now(SimEvent.Kind.ABILITY_STARTED, MageLance.ID, UNSEEN), ability)
	assert_eq(stars.told.count("started"), 0, "another's does not")
	mage._started(_told_now(SimEvent.Kind.ABILITY_STARTED, MageLance.ID, _hero), ability)
	assert_eq(stars.told.count("started"), 1, "one with a sprite does")

	var rogue: RogueDrawer = _drawer_of(&"rogue") as RogueDrawer
	var cuts := RogueSpy.new(rogue)
	rogue._looks[RogueFangs.ID] = cuts
	ability = Content.ability(RogueFangs.ID)
	rogue._started(_told_now(SimEvent.Kind.ABILITY_STARTED, RogueFangs.ID, _hero), ability)
	assert_eq(cuts.told.count("started"), 0, "the Rogue's looks hear of no wind-up")


## Whose look hears a credited blow.
func _check_blows() -> void:
	var tinker: TinkerDrawer = _drawer_of(&"tinker") as TinkerDrawer
	var gadget := TinkerSpy.new(tinker)
	tinker._looks[TinkerLob.ID] = gadget
	tinker._struck(_told_now(SimEvent.Kind.HIT, &"", _hero, _first_monster()), TinkerLob.ID)
	assert_eq(gadget.told.count("struck"), 0, "the Tinker's looks hear of no blow")
	var mage: MageDrawer = _drawer_of(&"mage") as MageDrawer
	var stars := MageSpy.new(mage)
	mage._looks[MageLance.ID] = stars
	mage._struck(_told_now(SimEvent.Kind.HIT, &"", _hero, _first_monster()), MageLance.ID)
	assert_eq(stars.told.count("struck"), 1, "another's do")


## What each drawer does with the world's events.
func _check_events() -> void:
	var ranger: RangerDrawer = _drawer_of(&"ranger") as RangerDrawer
	var arrows := RangerSpy.new(ranger)
	ranger._looks[RangerLongshot.ID] = arrows
	ranger._on_sim_event(_told_now(SimEvent.Kind.STATUS_BEGAN, RangerLongshot.ID, _hero, _hero))
	assert_eq(arrows.told.count("status"), 0, "the Ranger's only tells its book")

	var rogue: RogueDrawer = _drawer_of(&"rogue") as RogueDrawer
	var cuts := RogueSpy.new(rogue)
	rogue._looks[RogueFangs.ID] = cuts
	rogue._on_sim_event(_told_now(SimEvent.Kind.STATUS_BEGAN, RogueFangs.ID, _hero, _hero))
	assert_eq(cuts.told.count("status"), 1, "another's tells a look of a status outside a landing")
	rogue._on_sim_event(_told_now(SimEvent.Kind.STATUS_BEGAN, RogueFangs.ID, UNSEEN, _hero))
	assert_eq(cuts.told.count("status"), 1, "(not one from a fighter with no sprite)")

	var cleric: ClericDrawer = _drawer_of(&"cleric") as ClericDrawer
	var light := ClericSpy.new(cleric)
	cleric._looks[ClericJudgment.ID] = light
	cleric._on_sim_event(_told_now(SimEvent.Kind.EFFECT_LAID, ClericJudgment.ID, _hero))
	cleric._on_sim_event(_told_now(SimEvent.Kind.EFFECT_LAID, ClericJudgment.ID, UNSEEN))
	assert_eq(light.told.count("laid"), 1, "a Cleric's look hears EFFECT_LAID from a user shown")
	cleric._on_sim_event(_told_now(SimEvent.Kind.STATUS_ENDED, ClericJudgment.ID, UNSEEN, _hero))
	assert_eq(light.told.count("status_ended"), 1, "and STATUS_ENDED")

	var mage: MageDrawer = _drawer_of(&"mage") as MageDrawer
	var stars := MageSpy.new(mage)
	mage._looks[MageLance.ID] = stars
	mage._on_sim_event(_told_now(SimEvent.Kind.EFFECT_LAID, MageLance.ID, _hero))
	mage._on_sim_event(_told_now(SimEvent.Kind.STATUS_ENDED, MageLance.ID, _hero, _hero))
	assert_eq(stars.told, ["laid", "status_ended"] as Array[String], "a Mage's hears both too")

	var bard: BardDrawer = _drawer_of(&"bard") as BardDrawer
	var song := BardSpy.new(bard)
	bard._looks[BardBallad.ID] = song
	bard._on_sim_event(_told_now(SimEvent.Kind.EFFECT_LAID, BardBallad.ID, _hero))
	bard._on_sim_event(_told_now(SimEvent.Kind.STATUS_ENDED, BardBallad.ID, _hero, _hero))
	assert_eq(song.told, ["laid", "status_ended"] as Array[String], "and every other class's")

	var tinker: TinkerDrawer = _drawer_of(&"tinker") as TinkerDrawer
	tinker.middle_of(_hero)
	tinker._on_sim_event(_told_now(SimEvent.Kind.ENCOUNTER_STARTED, &"", -1))
	assert_true(tinker._heights.is_empty(), "the Tinker lets go of its heights as a fight starts")
	assert_true(tinker._middles.is_empty(), "and of where the fallen stood")
	var ended := SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick - 7, -1, -1)
	tinker._on_sim_event(ended)
	assert_eq(tinker.ended_on, _sim.tick - 7, "and keeps the tick a fight ended on")


# --- R2 ------------------------------------------------------------------------


func test_r2_every_look_is_an_ability_look() -> void:
	var looks: int = 0
	for class_id: StringName in Content.hero_class_ids():
		var drawer: ClassDrawer = _drawer_of(class_id)
		var abilities: Array[StringName] = Content.hero_class(class_id).abilities
		assert_eq(abilities.size(), 4, "%s has four abilities" % class_id)
		for ability: StringName in abilities:
			var look: RefCounted = drawer._looks.get(ability)
			assert_true(
				look is AbilityLook, "%s: %s's look is an AbilityLook" % [class_id, ability]
			)
			assert_ne(look, drawer._no_look, "%s: %s has a look of its own" % [class_id, ability])
			looks += 1 if look is AbilityLook else 0
		assert_eq(drawer.abilities(), abilities, "%s: it draws its class's four" % class_id)
	assert_eq(looks, 32, "32 looks in all")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_drawer_draws_what_it_was_given() -> void:
	var knight: int = -1
	for hero: Hero in _sim.party.heroes:
		if hero.class_id == &"knight":
			knight = hero.id
	_sim.party.hero(knight).set_talents(_every_node(&"knight"))
	var made := OneLook.new()
	_world.class_drawers.put(made)
	# A drawer's book hears each event before ClassDrawers hands the drawer its landing: one put
	# in late listens after it, so ClassDrawers is made to listen again, last.
	var telling: Callable = _world.class_drawers._on_sim_event
	var kinds: Array[SimEvent.Kind] = _world.listeners.kinds_of(telling)
	_world.listeners.stop(telling)
	_world.listeners.hear(telling, kinds)
	assert_eq(made.abilities(), [CLEAVE] as Array[StringName], "it draws what it was given")
	assert_true(_world.class_drawers.takes(CLEAVE), "and takes it")
	assert_false(_world.class_drawers.takes(&"skyfall"), "and nothing else of its class")
	_tell_world([SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick, -1, -1)])
	var monster: int = _first_monster()
	_tell_world(
		[
			_told_now(SimEvent.Kind.ABILITY_USED, CLEAVE, knight, monster),
			SimEvent.new(SimEvent.Kind.HIT, _sim.tick, knight, monster, 5),
		]
	)
	var landing: SimEvent = _effect_landed(
		_sim, knight, CLEAVE, BACKSWING, _sim.expedition.battle.monsters[0].x
	)
	landing.radius = 1.5
	var told: Array[SimEvent] = [landing]
	for foe: Combatant in _sim.expedition.battle.monsters:
		told.append(SimEvent.new(SimEvent.Kind.HIT, _sim.tick, knight, foe.id, 5))
	_tell_world(told)
	_frame(0)
	made.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var seen: Seen = made.seen
	for word: String in ["used", "struck", "landed backswing", "tick", "draw"]:
		assert_has(seen.told, word, "its look is handed: %s (told %s)" % [word, seen.told])
	assert_gt(seen.reached, 0, "whom the landing reached is asked of the drawer")
	assert_eq(made.acts().size(), 1, "and the act its look began shows")

	var none := TakingNothing.new(&"knight")
	_world.class_drawers.put(none)
	assert_eq(none.abilities().size(), 0, "TakingNothing takes none")
	assert_false(_world.class_drawers.takes(CLEAVE), "so nothing takes Cinder Cleave")
	_tell_world([_told_now(SimEvent.Kind.ABILITY_USED, CLEAVE, knight, monster)])
	assert_eq(none.acts().size(), 0, "and it draws nothing")
