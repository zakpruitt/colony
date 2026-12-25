extends MainFixture
## Acceptance tests for specs/360-the-pets-tab-in-real-seconds/spec.md, one per requirement.
## R5 (the wiki) is docs/wiki/monsters.html; R6 is the tests of the specs before it.

const GLOOP: StringName = &"gloop"
const WICK: StringName = &"wick"
const SINGE: StringName = &"singe"
## Each hero's damage in a staged fight: enough that a share of it loses nothing to rounding.
const DAMAGE: int = 1000

# --- Helpers -------------------------------------------------------------------


## [param game_seconds] of the simulation as the tab says them: real, to a tenth, a whole number
## without its point.
static func _real_words(game_seconds: float) -> String:
	return ("%.1f" % GamePace.real(game_seconds)).trim_suffix(".0") + " s"


## The Camp of [param main] open on its Pets tab, laid out.
func _pets_tab(main: Main) -> PetsTab:
	main.ui.windows.open_window(ShopWindow.ID)
	main.hud.shop.set_page(ShopWindow.Page.PETS)
	_frame(main, 0)
	await _frames()
	return main.hud.shop.pets


static func _pets_tip(main: Main, control: Control) -> String:
	return main.hud.shop.tip.text_for(control)


## The events of a fight with pet [param pet] from its start to just before the pet's second use,
## against one monster too tough to fall.
func _first_use(pet: StringName) -> Array[SimEvent]:
	var heroes: Array[Combatant] = []
	for id: int in [1, 2]:
		var hero := Combatant.from_hero(Content.hero_class(&"knight"), 1, id)
		hero.damage = DAMAGE
		heroes.append(hero)
	var tough: MonsterDef = make_monster_def({"max_health": 100_000_000, "damage": 1})
	var monsters: Array[Combatant] = [Combatant.from_monster(tough, 1, Expedition.FIRST_MONSTER_ID)]
	var battle := Battle.new(heroes, monsters, 0.0, 12.0, true, SimRng.new(5), pet)
	var def: PetDef = Content.pet(pet)
	var events: Array[SimEvent] = []
	for i: int in ticks_in(def.at_start + def.every) - 1:
		battle.step()
		events.append_array(battle.drain_events())
	return events


# --- R1 ------------------------------------------------------------------------


func test_r1_a_pets_times_are_real_seconds() -> void:
	assert_eq(
		PetRow.does_text(Content.pet(GLOOP)),
		"Slows a monster 50%% for %s, every %s" % [_real_words(4.0), _real_words(8.0)],
		"Gloop"
	)
	assert_eq(
		PetRow.does_text(Content.pet(WICK)),
		"Heals a hero 8%% of its health, every %s" % _real_words(8.0),
		"Wick"
	)
	assert_eq(
		PetRow.does_text(Content.pet(SINGE)),
		(
			"Burns for 180%% of a hero's damage over %s, every %s"
			% [_real_words(3.0), _real_words(6.0)]
		),
		"Singe"
	)
	var def: PetDef = Content.pet(WICK)
	var every: float = def.every
	def.every = 11.0
	var changed: String = PetRow.does_text(def)
	def.every = every
	assert_string_ends_with(changed, "every %s" % _real_words(11.0))


# --- R2 ------------------------------------------------------------------------


func test_r2_a_burn_is_said_as_what_it_pays() -> void:
	var effect: AbilityEffect = Content.pet(SINGE).effect
	var seconds: float = effect.seconds
	# Its own length, and one that ends between two of its hits.
	for lasting: float in [seconds, 2.5]:
		effect.seconds = lasting
		var line: String = PetRow.does_text(Content.pet(SINGE))
		var events: Array[SimEvent] = _first_use(SINGE)
		effect.seconds = seconds
		var paid: int = 0
		for hit: SimEvent in _of_kind(events, SimEvent.Kind.HIT, PetDef.COMBATANT_ID):
			paid += hit.amount
		var share: int = roundi(100.0 * paid / DAMAGE)
		if lasting == seconds:
			assert_eq(share, 180, "today's burn pays 180% of a hero's damage")
		assert_string_starts_with(
			line, "Burns for %d%% of a hero's damage over %s," % [share, _real_words(lasting)]
		)
	var mend := PetDef.new()
	mend.every = 6.0
	mend.effect = AbilityEffect.new()
	mend.effect.does = AbilityEffect.Does.STATUS
	mend.effect.status = AbilityEffect.Status.MENDING
	mend.effect.scale = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
	mend.effect.amount = 0.05
	mend.effect.seconds = 3.0
	assert_eq(
		PetRow.does_text(mend),
		"Mends for 15%% of its health over %s, every %s" % [_real_words(3.0), _real_words(6.0)],
		"a mend is said the same way"
	)


# --- R3 ------------------------------------------------------------------------


func test_r3_take_along_names_whom_it_replaces() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	sim.pets.restore([GLOOP, WICK] as Array[StringName], &"")
	var tab: PetsTab = await _pets_tab(main)
	var button: UiButton = tab.row_of(WICK).button
	assert_null(sim.expedition.battle, "(no fight)")
	assert_eq(_pets_tip(main, button), "Take Wick down with the party.", "none going")
	sim.pets.restore([GLOOP, WICK] as Array[StringName], GLOOP)
	assert_eq(
		_pets_tip(main, button), "Take Wick down with the party, in place of Gloop.", "Gloop going"
	)
	# In a fight, which keeps the pet it began with, it says when as well as whom.
	var fighting: bool = step_until(
		sim, func() -> bool: return sim.expedition.battle != null, ticks_in(600.0)
	)
	assert_true(fighting, "(a fight began)")
	var tip: String = _pets_tip(main, button)
	assert_string_starts_with(tip, "Take Wick down with the party, in place of Gloop.")
	assert_string_contains(tip, "helps from the next fight on")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_pet_not_found_says_how_once_the_party_can() -> void:
	var main: Main = _main(ROOM_LARGE)
	var travel: AreaTravel = main.simulation.expedition.travel
	var tab: PetsTab = await _pets_tab(main)
	var row: PetRow = tab.row_of(WICK)
	assert_false(travel.is_open(&"old_crypt"), "(the Old Crypt is closed)")
	assert_eq(row.line_label.text, "Something small lives in the Old Crypt", "closed")
	assert_false(_pets_tip(main, row).contains("1 in"), "closed: the tooltip gives no odds")
	assert_true(travel.is_open(&"mossy_hollow"), "(Mossy Hollow is open)")
	assert_eq(tab.row_of(GLOOP).line_label.text, "A rare drop in Mossy Hollow", "open")
	travel.open[&"old_crypt"] = true
	_frame(main, 0)
	assert_eq(row.line_label.text, "A rare drop in the Old Crypt", "opened while the tab shows")
	assert_eq(
		_pets_tip(main, row),
		"A rare drop in the Old Crypt.\nWraith: 1 in 1,000\nBone Lord: 1 in 15",
		"the tooltip keeps which monsters and how rarely"
	)
	assert_eq(row.name_label.text, PetRow.HIDDEN_NAME, "still not named")
