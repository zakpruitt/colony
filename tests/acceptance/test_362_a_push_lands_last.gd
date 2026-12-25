extends "res://tests/unit/ability_kit_test_base.gd"
## Acceptance tests for specs/362-a-push-lands-last/spec.md: a push lands after what lands with it,
## and a class with an effect that can do nothing is refused.

const GUARD: StringName = &"ember_guard"
const SKYFALL: StringName = &"skyfall"
const HERO: int = 1
const NEAR: int = 11
const BESIDE: int = 12
const FURTHER: int = 13
## Where the hero stands, with room for a throw on either side.
const PLACE: float = 5.0


func after_each() -> void:
	FourAbilityClass.take_out()
	super()


func after_all() -> void:
	FourAbilityClass.take_out()
	super()


# --- Helpers -------------------------------------------------------------------


## The game's ability [param id] with its augments [param taken], written in that order.
func _augmented_in_order(id: StringName, taken: Array[StringName]) -> AbilityDef:
	var sound: AbilityDef = Content.ability(id)
	var ability: AbilityDef = sound.duplicate() as AbilityDef
	var order: Array[AugmentDef] = []
	for augment_id: StringName in taken:
		order.append(sound.augment(augment_id))
	ability.augments = order
	return ability.augmented(taken)


## A battle of a hero at [constant PLACE] with [param ability], against a still foe at each of
## [param places], their ids from [constant NEAR] on.
func _staged(ability: AbilityDef, places: Array[float]) -> Battle:
	var foes: Array = []
	for i: int in places.size():
		foes.append(_dummy(NEAR + i))
	var battle: Battle = _battle([_give(_hero(HERO, STILL), [ability])], foes)
	battle.heroes[0].x = PLACE
	for i: int in places.size():
		battle.monsters[i].x = places[i]
	return battle


func _foes_at(battle: Battle) -> Array[float]:
	var places: Array[float] = []
	for foe: Combatant in battle.monsters:
		places.append(snappedf(foe.x, 0.001))
	return places


## The ids of those [param status] was put on in [param events].
func _bearers(events: Array[SimEvent], status: AbilityEffect.Status) -> Array[int]:
	var ids: Array[int] = []
	for event: SimEvent in _of(events, SimEvent.Kind.STATUS_BEGAN):
		if event.status == status:
			ids.append(event.target_id)
	return ids


## A Guard with [param taken], written in that order, burns and weakens both foes near it and then
## throws them, and leaves the one further off alone.
func _check_guard(taken: Array[StringName]) -> void:
	var battle: Battle = _staged(_augmented_in_order(GUARD, taken), [6.5, 4.0, 8.0])
	var events: Array[SimEvent] = _landing(_run(battle, 6), GUARD)
	var both: Array[int] = [NEAR, BESIDE]
	assert_eq(_targets(_of(events, SimEvent.Kind.HIT)), both, "scorched: %s" % [taken])
	assert_eq(_bearers(events, AbilityEffect.Status.BURNING), both, "alight: %s" % [taken])
	assert_eq(_bearers(events, AbilityEffect.Status.WEAKENED), both, "softer: %s" % [taken])
	assert_eq(_foes_at(battle), [8.0, 2.5, 8.0] as Array[float], "thrown: %s" % [taken])


## The made-up class, sound, whose first ability a test then changes.
func _sound_class() -> HeroClassDef:
	var made: HeroClassDef = FourAbilityClass.put()
	assert_eq(made.validate(), PackedStringArray(), "the made-up class is sound")
	return made


## [param made] is refused with one line, which holds [param words].
func _assert_refused(made: HeroClassDef, words: Array[String]) -> void:
	var problems: PackedStringArray = made.validate()
	assert_eq(problems.size(), 1, "%s: one line of %s" % [words, problems])
	for word: String in words:
		assert_string_contains("\n".join(problems), word)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_guard_burns_and_weakens_and_then_throws() -> void:
	_check_guard([&"bash_back", &"kindle", &"stagger"])


func test_r1_whatever_order_the_augments_are_written_in() -> void:
	_check_guard([&"stagger", &"kindle", &"bash_back"])
	_check_guard([&"kindle", &"bash_back", &"stagger"])


func test_r1_skyfalls_shockwave_follows_the_same_rule() -> void:
	var in_data: Array[StringName] = [
		&"crater", &"flame_columns", &"heavy_landing", &"afterburn", &"shockwave"
	]
	var push_first: Array[StringName] = [
		&"shockwave", &"crater", &"flame_columns", &"heavy_landing", &"afterburn"
	]
	for taken: Array[StringName] in [in_data, push_first]:
		var battle: Battle = _staged(_augmented_in_order(SKYFALL, taken), [6.0, 7.5, 8.8])
		var events: Array[SimEvent] = _run(battle, 20)
		var landing: Array[SimEvent] = _landing(events, SKYFALL)
		var ring: Array[int] = [NEAR, BESIDE]
		assert_eq(_targets(_of(landing, SimEvent.Kind.HIT)), ring, "crushed: %s" % [taken])
		assert_eq(_bearers(landing, AbilityEffect.Status.STUNNED), [NEAR], "stunned")
		assert_eq(_bearers(landing, AbilityEffect.Status.SLOWED), ring, "slowed")
		assert_eq(_bearers(landing, AbilityEffect.Status.BURNING), ring, "alight")
		assert_eq(_foes_at(battle), [7.5, 9.0, 10.3] as Array[float], "all three thrown")
		var columns: Array[SimEvent] = _of(events, SimEvent.Kind.EFFECT_LANDED)
		assert_eq(columns.size(), 2, "both columns rise")
		for column: SimEvent in columns:
			assert_almost_eq(column.x, 6.0, 0.001, "where it landed: %s" % [taken])
			var hit: Array[int] = []
			for event: SimEvent in _of(events, SimEvent.Kind.HIT, HERO):
				if event.tick == column.tick and event.amount == 12:
					hit.append(event.target_id)
			assert_eq(hit, ring, "and reach those still over it: %s" % [taken])


func test_r1_a_push_that_waits_lands_after_what_waited_with_it() -> void:
	var late: Dictionary = {"radius": 2.0, "delay": 0.5}
	var push: AbilityEffect = _fx("PUSH", "ENEMIES", late.merged({"push_tiles": 1.5}))
	var slow: AbilityEffect = _st("SLOWED", 3.0, 1.5, "ENEMIES", late)
	var battle: Battle = _staged(_action(&"late", [push, slow], {"aim": "SELF"}), [6.5, 4.0])
	var events: Array[SimEvent] = _run(battle, 12)
	var landed: Array[int] = _effects_landed(events)
	assert_eq(landed, [1, 0] as Array[int], "the slow, then the push, each by its own index")
	assert_eq(_bearers(events, AbilityEffect.Status.SLOWED), [NEAR, BESIDE], "both slowed")
	assert_eq(_foes_at(battle), [8.0, 2.5] as Array[float], "and both thrown")


## The index of the effect of each landing in [param events], all on one tick.
func _effects_landed(events: Array[SimEvent]) -> Array[int]:
	var landed: Array[SimEvent] = _of(events, SimEvent.Kind.EFFECT_LANDED)
	for event: SimEvent in landed:
		assert_eq(event.tick, landed[0].tick, "on the same tick")
	return _targets(landed)


# --- R2 ------------------------------------------------------------------------


func test_r2_an_augment_that_widens_nothing_is_refused() -> void:
	var made: HeroClassDef = _sound_class()
	var ability: AbilityDef = Content.ability(FourAbilityClass.FIRST)
	ability.augments[1].widens = 1.0
	_assert_refused(made, ["test_strike.b", "widens"])
	for lands: String in ["TARGET", "SELF", "NEAREST_ENEMY"]:
		var does: String = "HEAL" if lands == "SELF" else "DAMAGE"
		ability.effects[0] = _fx(does, lands, BY_HEALTH.merged({"radius": 1.0}))
		_assert_refused(made, ["test_strike.b", "widens"])
	ability.effects[0].lands = AbilityEffect.Lands.AROUND_TARGET
	ability.effects[0].radius = 1.0
	assert_eq(made.validate(), PackedStringArray(), "a radius to widen")


func test_r2_a_status_that_ends_before_it_pays_is_refused() -> void:
	var made: HeroClassDef = _sound_class()
	var ability: AbilityDef = Content.ability(FourAbilityClass.FIRST)
	for kind: String in ["BURNING", "BLEEDING", "MENDING", "CHILLED"]:
		var lands: String = "SELF" if kind == "MENDING" else "TARGET"
		var brief: AbilityEffect = _st(kind, 0.9, 0.5, lands, BY_DAMAGE)
		ability.augments[0].adds = [brief]
		_assert_refused(made, ["test_strike.a", kind.to_lower(), "0.9"])
		brief.seconds = 1.0
		assert_eq(made.validate(), PackedStringArray(), "%s for a second pays once" % kind)
	ability.augments[0].adds = [_st("SLOWED", 0.9, 1.5, "TARGET")]
	assert_eq(made.validate(), PackedStringArray(), "a slow does not pay by the second")
	ability.effects.append(_st("BURNING", 0.9, 0.5, "TARGET", BY_DAMAGE))
	_assert_refused(made, ["test_strike", "effects[1]", "burning"])


func test_r2_healing_power_a_class_has_none_of_is_refused() -> void:
	var made: HeroClassDef = _sound_class()
	assert_eq(made.heal_power, 0, "it has no healing power")
	var ability: AbilityDef = Content.ability(FourAbilityClass.FIRST)
	var measured: Array[AbilityEffect] = [
		_fx("DAMAGE", "TARGET", {"damage_from_healing": true}),
		_fx("HEAL", "SELF"),
		_st("SHIELDED", 3.0, 0.5, "SELF"),
		_st("BLEEDING", 3.0, 0.5, "TARGET"),
	]
	for effect: AbilityEffect in measured:
		made.heal_power = 0
		ability.augments[0].adds = [effect]
		_assert_refused(made, ["test_strike.a", "healing power"])
		made.heal_power = 1
		assert_eq(made.validate(), PackedStringArray(), "a class that heals may")
	made.heal_power = 0
	var others: Array[AbilityEffect] = [
		_fx("HEAL", "SELF", BY_HEALTH), _st("STUNNED", 1.0, 0.0, "TARGET")
	]
	ability.augments[0].adds = others
	assert_eq(made.validate(), PackedStringArray(), "neither is measured by healing power")


func test_r2_the_games_own_classes_pass() -> void:
	assert_gt(Content.hero_class_ids().size(), 0)
	for id: StringName in Content.hero_class_ids():
		assert_eq(Content.hero_class(id).validate(), PackedStringArray(), "%s" % id)
