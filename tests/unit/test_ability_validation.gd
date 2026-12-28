extends ColonyTest
## Unit tests for spec 050's AbilityDef and AbilityEffect validation, beyond the cases R1 shows.


func _effect(does: AbilityEffect.Does, lands: AbilityEffect.Lands) -> AbilityEffect:
	var effect := AbilityEffect.new()
	effect.does = does
	effect.lands = lands
	return effect


func _status(kind: AbilityEffect.Status, amount: float) -> AbilityEffect:
	var effect: AbilityEffect = _effect(AbilityEffect.Does.STATUS, AbilityEffect.Lands.SELF)
	effect.status = kind
	effect.seconds = 1.0
	effect.amount = amount
	return effect


func _ability(kind: AbilityDef.Kind, effect: AbilityEffect) -> AbilityDef:
	var ability := AbilityDef.new()
	ability.id = &"unit"
	ability.display_name = "Unit"
	ability.description = "A test."
	ability.move = &"flourish"
	ability.kind = kind
	ability.anywhere = true
	ability.effects.append(effect)
	return ability


func test_each_status_amount_must_do_something() -> void:
	var good: Dictionary = {
		AbilityEffect.Status.STUNNED: 0.0,
		AbilityEffect.Status.SHIELDED: 0.2,
		AbilityEffect.Status.BURNING: 0.2,
		AbilityEffect.Status.BLEEDING: 0.2,
		AbilityEffect.Status.MENDING: 0.2,
		AbilityEffect.Status.HASTED: 0.8,
		AbilityEffect.Status.SLOWED: 1.5,
		AbilityEffect.Status.MIGHTY: 1.5,
		AbilityEffect.Status.WEAKENED: 0.8,
		AbilityEffect.Status.MARKED: 1.5,
		AbilityEffect.Status.NIMBLE: 0.3,
		AbilityEffect.Status.KEEN: 1.0,
		AbilityEffect.Status.BLINDED: 0.5,
		AbilityEffect.Status.STOPPED: 1.0,
	}
	var bad: Dictionary = {
		AbilityEffect.Status.SHIELDED: 0.0,
		AbilityEffect.Status.BURNING: -1.0,
		AbilityEffect.Status.HASTED: 1.0,
		AbilityEffect.Status.SLOWED: 0.9,
		AbilityEffect.Status.MIGHTY: 1.0,
		AbilityEffect.Status.WEAKENED: 0.0,
		AbilityEffect.Status.MARKED: 1.0,
		AbilityEffect.Status.NIMBLE: 1.5,
		AbilityEffect.Status.KEEN: 1.1,
		AbilityEffect.Status.BLINDED: 0.0,
		AbilityEffect.Status.STOPPED: 0.9,
	}
	for kind: int in good:
		var amount: float = good[kind]
		var effect: AbilityEffect = _status(kind as AbilityEffect.Status, amount)
		assert_eq(effect.validate(), PackedStringArray(), "%d at %s" % [kind, amount])
	for kind: int in bad:
		var amount: float = bad[kind]
		var effect: AbilityEffect = _status(kind as AbilityEffect.Status, amount)
		assert_eq(effect.validate().size(), 1, "%d at %s" % [kind, amount])


func test_effect_numbers() -> void:
	var heal: AbilityEffect = _effect(AbilityEffect.Does.HEAL, AbilityEffect.Lands.SELF)
	assert_eq(heal.validate(), PackedStringArray())
	heal.scale = AbilityEffect.Scale.FIGHTER_DAMAGE
	assert_eq(heal.validate().size(), 1, "a heal is not a multiple of damage")
	var push: AbilityEffect = _effect(AbilityEffect.Does.PUSH, AbilityEffect.Lands.TARGET)
	assert_eq(push.validate().size(), 1, "a push of no tiles")
	var hit: AbilityEffect = _effect(AbilityEffect.Does.DAMAGE, AbilityEffect.Lands.TARGET)
	hit.life_steal = 1.5
	hit.low_health_below = 0.3
	assert_eq(hit.validate().size(), 2, "too much life steal; a low-health bonus of nothing")
	hit.radius = -1.0
	assert_eq(hit.validate().size(), 3)


func test_sides_by_trigger() -> void:
	var revive: AbilityEffect = _effect(AbilityEffect.Does.REVIVE, AbilityEffect.Lands.TARGET)
	revive.revive_share = 0.5
	var guardian: AbilityDef = _ability(AbilityDef.Kind.PASSIVE, revive)
	guardian.trigger = AbilityDef.Trigger.ALLY_DIES
	assert_eq(guardian.validate(), PackedStringArray(), "a fallen ally can be revived")
	guardian.trigger = AbilityDef.Trigger.KILLS
	assert_eq(guardian.validate().size(), 1, "a killed enemy cannot")

	var explode: AbilityEffect = _effect(
		AbilityEffect.Does.DAMAGE, AbilityEffect.Lands.AROUND_TARGET
	)
	explode.radius = 2.0
	var on_kill: AbilityDef = _ability(AbilityDef.Kind.PASSIVE, explode)
	on_kill.trigger = AbilityDef.Trigger.KILLS
	assert_eq(on_kill.validate(), PackedStringArray(), "around the dead is fine")
	on_kill.trigger = AbilityDef.Trigger.FIGHT_STARTS
	assert_eq(on_kill.validate().size(), 1, "around the fighter itself hurts its side")

	var bless: AbilityDef = _ability(
		AbilityDef.Kind.ACTION, _status(AbilityEffect.Status.MIGHTY, 1.5)
	)
	bless.effects[0].lands = AbilityEffect.Lands.TARGET
	bless.aim = AbilityDef.Aim.WEAKEST_ALLY
	assert_eq(bless.validate(), PackedStringArray(), "a buff on an ally")
	bless.aim = AbilityDef.Aim.WEAKEST_ENEMY
	assert_eq(bless.validate().size(), 1, "a buff on an enemy")


func test_action_and_passive_numbers() -> void:
	var hit: AbilityEffect = _effect(AbilityEffect.Does.DAMAGE, AbilityEffect.Lands.TARGET)
	var action: AbilityDef = _ability(AbilityDef.Kind.ACTION, hit)
	action.cooldown = -1.0
	action.condition = AbilityDef.Condition.ENEMIES_AT_LEAST
	assert_eq(action.validate().size(), 2, "a negative cooldown; at least 0 enemies")
	action.cooldown = 0.0
	action.condition = AbilityDef.Condition.SELF_BELOW
	action.condition_share = 1.5
	assert_eq(action.validate().size(), 1, "a share above 1")
	action.condition = AbilityDef.Condition.KEPT_AT_LEAST
	for share: float in [-0.1, 0.0, 1.5]:
		action.condition_share = share
		assert_eq(action.validate().size(), 1, "to have kept %s of its health" % share)
	action.condition_share = 0.1
	assert_eq(action.validate(), PackedStringArray(), "to have kept a tenth of it")
	var passive: AbilityDef = _ability(
		AbilityDef.Kind.PASSIVE, _status(AbilityEffect.Status.MIGHTY, 1.5)
	)
	passive.trigger = AbilityDef.Trigger.FALLS_BELOW
	passive.trigger_share = 1.0
	assert_eq(passive.validate().size(), 1, "it can never fall below all its health")


func test_the_amended_rules() -> void:
	var hit: AbilityEffect = _effect(AbilityEffect.Does.DAMAGE, AbilityEffect.Lands.TARGET)
	var action: AbilityDef = _ability(AbilityDef.Kind.ACTION, hit)
	action.condition = AbilityDef.Condition.ENEMY_WITHIN
	assert_eq(action.validate().size(), 1, "an enemy within no tiles")
	action.condition_tiles = 1.5
	assert_eq(action.validate(), PackedStringArray())
	action.condition = AbilityDef.Condition.TARGET_BELOW
	assert_eq(action.validate().size(), 1, "a target below no share")

	var swing: AbilityEffect = _effect(AbilityEffect.Does.DAMAGE, AbilityEffect.Lands.TARGET)
	swing.on_strike = true
	var passive: AbilityDef = _ability(AbilityDef.Kind.PASSIVE, swing)
	passive.trigger = AbilityDef.Trigger.LANDS_HIT
	assert_eq(passive.validate(), PackedStringArray(), "a strike multiplied")
	assert_true(passive.boosts_strike())
	passive.trigger = AbilityDef.Trigger.KILLS
	assert_eq(passive.validate().size(), 2, "no strike to multiply; and the target is dead")
	passive.trigger = AbilityDef.Trigger.EVERY_NTH_STRIKE
	passive.trigger_every = 2
	swing.lands = AbilityEffect.Lands.ENEMIES
	assert_eq(passive.validate().size(), 1, "a multiplied strike lands on its target")

	var stun: AbilityEffect = _status(AbilityEffect.Status.STUNNED, 0.0)
	stun.lands = AbilityEffect.Lands.NEAREST_ENEMY
	var ambush: AbilityDef = _ability(AbilityDef.Kind.PASSIVE, stun)
	assert_eq(ambush.validate(), PackedStringArray(), "a stun on the nearest enemy")
	ambush.effects[0] = _status(AbilityEffect.Status.UNTOUCHABLE, 0.0)
	ambush.effects[0].lands = AbilityEffect.Lands.NEAREST_ENEMY
	assert_eq(ambush.validate().size(), 1, "making the nearest enemy untouchable helps it")


## An action aimed by [param aim] whose one effect does [param does] to whom [param lands] says.
func _aimed(
	aim: AbilityDef.Aim, does: AbilityEffect.Does, lands: AbilityEffect.Lands
) -> AbilityDef:
	var action: AbilityDef = _ability(AbilityDef.Kind.ACTION, _effect(does, lands))
	action.aim = aim
	return action


## That [param def] has the one problem [param says], or none for an empty one.
func _assert_told(def: Resource, says: String, what: String) -> void:
	var problems: PackedStringArray = def.call("validate")
	assert_eq(problems.size(), 0 if says.is_empty() else 1, "%s: %s" % [what, problems])
	if not says.is_empty():
		assert_string_contains("\n".join(problems), says)


func test_a_blow_again_or_undone_is_an_allys() -> void:
	const ALLY := AbilityDef.Aim.DAMAGE_ALLY
	const ENEMY := AbilityDef.Aim.STRONGEST_ENEMY
	const L := AbilityEffect.Lands
	for does: AbilityEffect.Does in [AbilityEffect.Does.REPEAT, AbilityEffect.Does.UNDO]:
		var what: String = AbilityEffect.Does.find_key(does)
		for lands: AbilityEffect.Lands in [L.TARGET, L.SELF, L.ALLIES, L.ANOTHER]:
			_assert_told(_aimed(ALLY, does, lands), "", "%s on an ally" % what)
		for lands: AbilityEffect.Lands in [L.TARGET, L.ANOTHER, L.ENEMIES, L.STRONGEST_ENEMY]:
			_assert_told(_aimed(ENEMY, does, lands), "it helps the enemy", "%s on an enemy" % what)
		var nothing: AbilityDef = _aimed(ALLY, does, L.TARGET)
		nothing.effects[0].multiplier = 0.0
		_assert_told(nothing, "is not positive", "%s of nothing" % what)


func test_whom_an_effect_may_land_on() -> void:
	const HURTS := AbilityEffect.Does.DAMAGE
	const STRIKER := AbilityEffect.Lands.ITS_STRIKER
	const L := AbilityEffect.Lands
	for aim: AbilityDef.Aim in [AbilityDef.Aim.WEAKEST_ALLY, AbilityDef.Aim.SELF]:
		_assert_told(_aimed(aim, HURTS, STRIKER), "", "who struck an ally")
	_assert_told(
		_aimed(AbilityDef.Aim.NEAREST_ENEMY, HURTS, STRIKER), "aimed at an ally", "who struck a foe"
	)
	var avenges: AbilityDef = _ability(AbilityDef.Kind.PASSIVE, _effect(HURTS, STRIKER))
	avenges.trigger = AbilityDef.Trigger.FALLS_BELOW
	avenges.trigger_share = 0.5
	_assert_told(avenges, "aimed at an ally", "a passive's")
	var gift: AbilityDef = _aimed(AbilityDef.Aim.SELF, AbilityEffect.Does.HEAL, STRIKER)
	_assert_told(gift, "it helps the enemy", "a heal for who struck")
	for aim: AbilityDef.Aim in [AbilityDef.Aim.NEAREST_ENEMY, AbilityDef.Aim.SELF]:
		_assert_told(_aimed(aim, HURTS, L.STRONGEST_ENEMY), "", "the strongest enemy")
	_assert_told(_aimed(AbilityDef.Aim.NEAREST_ENEMY, HURTS, L.ANOTHER), "", "another enemy")
	_assert_told(
		_aimed(AbilityDef.Aim.SELF, HURTS, L.ANOTHER), "the fighter's own side", "another ally"
	)
	var stands: AbilityDef = _aimed(
		AbilityDef.Aim.WEAKEST_ALLY, AbilityEffect.Does.REVIVE, L.ANOTHER
	)
	stands.effects[0].revive_share = 0.5
	_assert_told(stands, "never find a fallen ally", "another is a living one")


func test_what_a_blow_may_say() -> void:
	const L := AbilityEffect.Lands
	const D := AbilityEffect.Does
	const S := AbilityEffect.Scale
	for by: AbilityEffect.Scale in [S.FIGHTER_DAMAGE, S.FIGHTER_HEALING, S.KEPT]:
		var measured: AbilityDef = _aimed(AbilityDef.Aim.NEAREST_ENEMY, D.DAMAGE, L.TARGET)
		measured.effects[0].damage_from = by
		_assert_told(measured, "", "a blow by %s" % S.find_key(by))
	var blow: AbilityEffect = _effect(D.DAMAGE, L.TARGET)
	blow.damage_from = S.RECEIVER_MAX_HEALTH
	_assert_told(blow, "damage_from", "a blow by the receiver's health")
	# Each field on an effect that does something else.
	var set_to: Dictionary[String, int] = {
		"damage_from": S.FIGHTER_HEALING, "critical": true, "best": true
	}
	for does: AbilityEffect.Does in [D.HEAL, D.UNDO]:
		for field: String in set_to:
			var other: AbilityEffect = _effect(does, L.SELF)
			other.set(field, set_to[field])
			_assert_told(other, field, "%s on %s" % [field, D.find_key(does)])
	blow = _effect(D.DAMAGE, L.TARGET)
	blow.best = true
	_assert_told(blow, "best", "a blow's best")
	var again: AbilityEffect = _effect(D.REPEAT, L.SELF)
	again.best = true
	_assert_told(again, "", "the best blow again")

	var sure: AbilityDef = _aimed(AbilityDef.Aim.NEAREST_ENEMY, D.DAMAGE, L.TARGET)
	sure.effects[0].critical = true
	_assert_told(sure, "", "an action's critical blow")
	sure.kind = AbilityDef.Kind.PASSIVE
	sure.trigger = AbilityDef.Trigger.LANDS_HIT
	_assert_told(sure, "only an action's", "a passive's")


func test_only_a_hero_keeps_damage() -> void:
	const L := AbilityEffect.Lands
	const D := AbilityEffect.Does
	var shell: AbilityEffect = _status(AbilityEffect.Status.SHIELDED, 1.0)
	var heal: AbilityEffect = _effect(D.HEAL, L.SELF)
	var blow: AbilityEffect = _effect(D.DAMAGE, L.NEAREST_ENEMY)
	for effect: AbilityEffect in [shell, heal]:
		effect.scale = AbilityEffect.Scale.KEPT
	blow.damage_from = AbilityEffect.Scale.KEPT
	for effect: AbilityEffect in [shell, heal, blow]:
		var ability: AbilityDef = _ability(AbilityDef.Kind.ACTION, effect)
		ability.aim = AbilityDef.Aim.SELF
		_assert_told(ability, "", "a hero's")
		ability.id = Content.monster_ability_ids()[0]
		_assert_told(ability, "a hero's alone", "a monster's")
		var pet: PetDef = Content.pet(Content.pet_ids()[0]).duplicate()
		pet.effect = effect
		_assert_told(pet, "a hero's alone", "a pet's")
	# A status that is not in points is measured by nothing.
	var might: AbilityEffect = _status(AbilityEffect.Status.MIGHTY, 1.5)
	might.scale = AbilityEffect.Scale.KEPT
	_assert_told(might, "", "might has no measure")


## [param ability] with a tree whose first augment is [param first], the others fine.
func _with_tree(ability: AbilityDef, first: AugmentDef) -> AbilityDef:
	ability.augments = [first]
	for i: int in range(1, AbilityDef.AUGMENTS):
		var other := AugmentDef.new()
		other.widens = 1.0
		ability.augments.append(other)
	for i: int in AbilityDef.AUGMENTS:
		ability.augments[i].id = StringName("node_%d" % i)
		ability.augments[i].display_name = "Node"
		ability.augments[i].description = "A test."
	return ability


func test_an_augment_changes_something() -> void:
	const L := AbilityEffect.Lands
	const D := AbilityEffect.Does
	var stronger := AugmentDef.new()
	stronger.strengthens = 0.5
	var weaker := AugmentDef.new()
	weaker.strengthens = -0.5
	var sharper := AugmentDef.new()
	sharper.crits = true
	const FOES := AbilityDef.Aim.NEAREST_ENEMY
	const ALLY := AbilityDef.Aim.WEAKEST_ALLY
	var blow: AbilityDef = _aimed(FOES, D.DAMAGE, L.TARGET)
	_assert_told(_with_tree(blow, AugmentDef.new()), "changes nothing", "an empty one")
	_assert_told(_with_tree(blow, stronger), "", "a blow stronger")
	_assert_told(_with_tree(blow, sharper), "", "a blow sharper")
	_assert_told(_with_tree(blow, weaker), "negative", "a blow weaker")
	for does: AbilityEffect.Does in [D.HEAL, D.REPEAT]:
		var helps: AbilityDef = _aimed(ALLY, does, L.TARGET)
		_assert_told(_with_tree(helps, stronger), "", "%s stronger" % D.find_key(does))
		_assert_told(_with_tree(helps, sharper), "crits", "%s sharper" % D.find_key(does))
	_assert_told(_with_tree(_aimed(ALLY, D.UNDO, L.TARGET), stronger), "strengthens", "no blow")
	blow.effects[0].critical = true
	_assert_told(_with_tree(blow, sharper), "crits", "critical already")
	var passive: AbilityDef = _ability(AbilityDef.Kind.PASSIVE, _effect(D.DAMAGE, L.TARGET))
	passive.trigger = AbilityDef.Trigger.LANDS_HIT
	_assert_told(_with_tree(passive, stronger), "", "a passive stronger")
	_assert_told(_with_tree(passive, sharper), "crits", "a passive sharper")
	# What another augment adds is not the ability's own.
	var guard: AbilityDef = _ability(
		AbilityDef.Kind.ACTION, _status(AbilityEffect.Status.SHIELDED, 0.2)
	)
	guard.aim = AbilityDef.Aim.SELF
	_with_tree(guard, sharper)
	guard.augments[1].adds = [_effect(D.DAMAGE, L.NEAREST_ENEMY)]
	_assert_told(guard, "crits", "with a blow of another augment's")
