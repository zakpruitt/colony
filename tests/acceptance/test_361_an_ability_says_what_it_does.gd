extends HeroWindowFixture
## Acceptance tests for specs/361-an-ability-says-what-it-does/spec.md, one per requirement it can
## test (R3, the wiki's numbers, is read against the data).

## What each of the six augments says, by its node.
const SAID: Dictionary[StringName, String] = {
	&"star_lance.piercing_light": "The light bursts on the target and those beside it.",
	&"judgment.wider_light": "The light strikes the target again and those beside it.",
	&"orbit_darts.scatter": "The darts hit the target again and those beside it.",
	&"earworm.singalong": "The target and those near it hear the tune and are hurt.",
	&"crescendo.resonance": "The last wave also hurts the target and those near it.",
	&"pinprick.shared_pain": "The hard pin hurts the target again and enemies near it.",
}
const LEVEL: int = 24
const HARDY: int = 1_000_000
## Ticks a staged cast is watched: past its last landing, short of any cooldown.
const WATCHED: int = 45
const FIRST_FOE: int = 11
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
## Where the row's marks of augments begin, in UI pixels from the slot's right edge.
const MARKS: float = 55.0

var _changed: AbilityDef


func after_each() -> void:
	if _changed != null:
		_put_content(Content.Kind.ABILITIES, _changed.id, _changed)
		_changed = null
	mouse_move(Vector2(-1000, -1000))
	await _frames()
	super()


# --- Helpers -------------------------------------------------------------------


## The class whose ability [param ability_id] is.
func _class_with(ability_id: StringName) -> StringName:
	for class_id: StringName in Content.hero_class_ids():
		if Content.hero_class(class_id).abilities.has(ability_id):
			return class_id
	fail_test("no class has %s" % ability_id)
	return &""


## A hero of [param class_id] whose blows never crit and whose plain strikes never come.
func _caster(class_id: StringName) -> Combatant:
	var made: Combatant = Combatant.from_hero(Content.hero_class(class_id), LEVEL, 1)
	made.crit_chance = 0.0
	made.attack_interval = LIMIT_TICKS
	return made


## One cast of [param ability] by a hero of [param class_id] at two still, unarmored goblins that
## stand together: the damage to the one it aimed at, then to the one beside it.
func _hurt_by(class_id: StringName, ability: AbilityDef) -> Array[int]:
	var user: Combatant = _caster(class_id)
	user.abilities = [ability]
	var foes: Array[Combatant] = []
	for i: int in 2:
		var foe: Combatant = Combatant.from_monster(Content.monster(&"goblin"), 4, FIRST_FOE + i)
		foe.max_health = HARDY
		foe.health = HARDY
		foe.armor = 0
		foe.move_speed = 0.0
		foe.windup_ticks = LIMIT_TICKS
		foes.append(foe)
	var battle := Battle.new([user], foes, 0.0, 16.0, true, SimRng.new(7))
	user.x = 6.0
	foes[0].x = 8.0
	foes[1].x = 8.6
	var events: Array[SimEvent] = []
	for i: int in WATCHED:
		battle.step()
		events.append_array(battle.drain_events())
	var used: Array[SimEvent] = _of_kind(events, SimEvent.Kind.ABILITY_USED)
	assert_eq(used.size(), 1, "setup: %s is used once" % ability.id)
	var hurt: Array[int] = [0, 0]
	if used.is_empty():
		return hurt
	for hit: SimEvent in _of_kind(events, SimEvent.Kind.HIT):
		hurt[0 if hit.target_id == used[0].target_id else 1] += hit.amount
	return hurt


## All the damage augment [param augment] promises one fighter in reach of it, from a hero of
## [param class_id].
func _promised(class_id: StringName, augment: AugmentDef) -> int:
	var user: Combatant = _caster(class_id)
	var sum: int = 0
	for effect: AbilityEffect in augment.adds:
		var healing: bool = effect.damage_from == AbilityEffect.Scale.FIGHTER_HEALING
		var from: int = user.heal_power if healing else user.damage
		sum += roundi(from * effect.multiplier) * maxi(effect.repeats, 1)
	return sum


## The id of the hero of [param class_id] in [param sim]'s party, put there if there is none.
func _id_of(sim: Simulation, class_id: StringName) -> int:
	var hero: Hero = hero_of(sim.party, class_id)
	return hero.id if hero != null else stand_in(sim.party, class_id).id


## How much harder [param ability]'s target is hurt for being marked by it: 1 where it marks nobody.
func _marked_by(ability: AbilityDef) -> float:
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.STATUS:
			if effect.status == AbilityEffect.Status.MARKED:
				return effect.amount
	return 1.0


## How much harder [param augment] of [param ability] hits for the might the ability has given its
## user by then: 1 where it gives none.
func _mighty_by(ability: AbilityDef, augment: AugmentDef) -> float:
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.STATUS and effect.delay <= augment.adds[0].delay:
			if effect.status == AbilityEffect.Status.MIGHTY:
				return effect.amount
	return 1.0


# --- R1 ------------------------------------------------------------------------


func test_r1_six_augments_name_the_target() -> void:
	for node: StringName in SAID:
		assert_eq(AbilityTree.augment_of(node).description, SAID[node], String(node))


func test_r1_the_target_is_hurt_as_they_say() -> void:
	for node: StringName in SAID:
		var id: StringName = AbilityTree.ability_of(node)
		var class_id: StringName = _class_with(id)
		var ability: AbilityDef = Content.ability(id)
		var augment: AugmentDef = AbilityTree.augment_of(node)
		var held: Array[StringName] = []
		if augment.needs != &"":
			held.append(augment.needs)
		var plain: Array[int] = _hurt_by(class_id, ability.augmented(held))
		held.append(augment.id)
		var more: Array[int] = _hurt_by(class_id, ability.augmented(held))
		var promised: int = roundi(_promised(class_id, augment) * _mighty_by(ability, augment))
		assert_gt(promised, 0, "%s: setup: it does damage" % node)
		assert_gt(plain[0], 0, "%s: setup: the ability alone hurts its target" % node)
		assert_eq(plain[1], 0, "%s: setup: and nobody beside it" % node)
		# Shared Pain needs Voodoo Mark, which marks the target alone.
		var on_target: int = roundi(promised * _marked_by(ability.augmented(held)))
		assert_eq(more[0] - plain[0], on_target, "%s: the target takes it too" % node)
		assert_eq(more[1], promised, "%s: as the one beside it does" % node)


func test_r1_each_fits_its_card_in_the_small_room() -> void:
	for node: StringName in SAID:
		var sim := Simulation.new(1)
		var id: int = _id_of(sim, _class_with(AbilityTree.ability_of(node)))
		var main: Main = _main_of(sim)
		var hero: Hero = main.simulation.party.hero(id)
		var shown: HeroWindow = await _opened(main, hero, HeroWindow.Page.TALENTS)
		var on_page: AbilityNode = shown.abilities.node(node)
		shown.scroll.ensure_control_visible(on_page)
		await _frames()
		mouse_move(main.ui.ui_to_world(on_page.get_global_rect().get_center()))
		var tip: UiTip = main.ui.tip
		tip.advance(UiTip.DELAY + 0.1)
		assert_true(tip.card_shown(), "%s: its card" % node)
		assert_eq(tip.card_body.text.replace("\n", " "), SAID[node], "%s: whole" % node)
		var card: Rect2 = tip.get_global_rect()
		assert_true(card.encloses(_text_rect(tip.card_body)), "%s: inside its card" % node)
		var room := Rect2(Vector2.ZERO, Vector2(ROOM_SMALL))
		assert_true(room.encloses(card), "%s: the card inside the room" % node)
		main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_a_cooldown_is_called_one() -> void:
	assert_eq(
		HeroAbilitiesTab.kind_text(&"star_lance"), "Action, 4 s cooldown", "as the spec has it"
	)
	for room: Vector2i in ROOMS:
		for class_id: StringName in Content.hero_class_ids():
			var sim := Simulation.new(1)
			var id: int = _id_of(sim, class_id)
			raise(sim.party.hero(id), 60)
			sim.party.hero(id).set_talents(AbilityTree.nodes(Content.hero_class(class_id)))
			var main: Main = _main_of(sim, room)
			var hero: Hero = main.simulation.party.hero(id)
			var shown: HeroWindow = await _opened(main, hero, HeroWindow.Page.HERO)
			for i: int in hero.def().abilities.size():
				var ability: AbilityDef = Content.ability(hero.def().abilities[i])
				var what: String = "%s, %s" % [room, ability.id]
				var seconds: String = HeroWindow.tiles(GamePace.real(ability.cooldown))
				var row: Label = shown.hero_page.actions._times[i]
				assert_eq(row.text, "%s s cooldown" % seconds, "%s: the row" % what)
				var slot: Rect2 = shown.hero_page.actions.buttons[i].get_global_rect()
				assert_lt(_ink_rect(row).end.x, slot.end.x - MARKS, "%s: clear of its marks" % what)
				var kind: String = HeroAbilitiesTab.kind_text(ability.id)
				assert_eq(kind, "Action, %s s cooldown" % seconds, "%s: the page" % what)
			main.free()


func test_r2_a_passive_is_still_passive() -> void:
	_changed = Content.ability(&"star_lance")
	var passive: AbilityDef = _changed.duplicate()
	passive.kind = AbilityDef.Kind.PASSIVE
	_put_content(Content.Kind.ABILITIES, passive.id, passive)
	assert_eq(HeroAbilitiesTab.kind_text(passive.id), "Passive", "the page")
	var simulation := Simulation.new(1)
	stand_in(simulation.party, &"mage")
	var main: Main = _main_of(simulation)
	var mage: Hero = _hero(main, &"mage")
	var shown: HeroWindow = await _opened(main, mage, HeroWindow.Page.HERO)
	assert_eq(shown.hero_page.actions._times[0].text, "Passive", "the row")


# --- R4 ------------------------------------------------------------------------


func test_r4_slip_away_dodges_ordinary_strikes() -> void:
	assert_eq(
		AbilityTree.augment_of(&"shadowstep.slip_away").description,
		"Afterwards the Rogue dodges half of ordinary strikes for a while."
	)


# --- R5 ------------------------------------------------------------------------


func test_r5_a_card_says_what_a_double_click_adds() -> void:
	var main: Main = _main()
	var knight: Hero = main.simulation.party.heroes[0]
	raise(knight, 2)
	var shown: HeroWindow = await _opened(main, knight, HeroWindow.Page.TALENTS)
	var node: AbilityNode = shown.abilities.node(&"cinder_cleave.wide_arc")
	shown.scroll.ensure_control_visible(node)
	await _frames()
	mouse_move(main.ui.ui_to_world(node.get_global_rect().get_center()))
	var tip: UiTip = main.ui.tip
	tip.advance(UiTip.DELAY + 0.1)
	assert_true(tip.card_shown(), "its card")
	assert_eq(tip.card_stand.text, "Click to learn", "a click asks")
	assert_eq(tip.card_note.text, "Double-click to learn at once", "a double click does not")
	assert_true(tip.card_note.visible, "shown")
	var card: Rect2 = tip.get_global_rect()
	assert_true(card.encloses(_text_rect(tip.card_note)), "inside its card")
	assert_true(Rect2(Vector2.ZERO, Vector2(ROOM_SMALL)).encloses(card), "the card in the room")
