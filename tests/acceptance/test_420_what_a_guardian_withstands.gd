extends StillFightFixture
## Acceptance tests for specs/420-what-a-guardian-withstands/spec.md. How strong each guardian is
## (R3, R4) is held by tools/tests/runs/test_parties.py, and the hours (R5) are told in
## docs/balance.md.

const STUNNED := AbilityEffect.Status.STUNNED
const STOPPED := AbilityEffect.Status.STOPPED
const FIRST: int = QuietFightFixture.USER
const SECOND: int = QuietFightFixture.FRIEND
const FOE: int = QuietFightFixture.FOE
const FURY: float = 0.3
const NOTHING: Array[String] = []
## The ticks of the five seconds for which a guardian shakes off the next stuns.
const SHAKES_OFF: int = 50
## Levels past the one a guardian first stands at.
const DEEPER: Array[int] = [0, 5, 15]
## When the pictures of a cast are taken: game seconds after its stun has landed.
const LOOKS_AT: Array[float] = [0.05, 0.25, 0.5, 0.95]
## The augments that show more than their stun, whether it takes or not: High Noon's rays are white,
## the staff of an Earworm stands until Dizzy's tick, and Tail End's tail sweeps along the floor.
const SHOWS_ANYWAY: Array[StringName] = [&"high_noon", &"dizzy", &"tail_end"]

## Makes the fights nobody watches; it is asked for nothing else, so it is never run as a test.
var _kit: QuietFightFixture
## The place of the stun among the effects of the ability being used, and whether what is told of it
## is kept from the drawers.
var _stun_index: int = -1
var _untold: bool = false


## Only the test of the looks needs the game on screen, and builds it itself.
func before_each() -> void:
	_kit = QuietFightFixture.new()
	autofree(_kit)
	_untold = false


# --- R1: the rule ----------------------------------------------------------------


## A quiet fight of two heroes and one monster, a guardian with a [param fury] above 0.
func _quiet_with(fury: float) -> Battle:
	var battle: Battle = _kit._quiet()
	battle.monsters[0].fury = fury
	return battle


## Fighter [param by] puts [param kind] on fighter [param on] now.
func _put_status(battle: Battle, by: int, kind: String, seconds: float, on: int = FOE) -> void:
	var effect: AbilityEffect = _kit._st(kind, seconds, 0.5, "TARGET", _kit.BY_HEALTH)
	_kit._give_status(battle, by, on, effect)


## What [param battle] tells of statuses in its next [param ticks], and has told since it was last
## asked.
func _statuses(battle: Battle, ticks: int) -> Array[String]:
	var kinds: Array[SimEvent.Kind] = [SimEvent.Kind.STATUS_BEGAN, SimEvent.Kind.STATUS_ENDED]
	return event_lines(_of_kinds(run_battle(battle, ticks), kinds))


## As [method _statuses] tells it: [param kind] from fighter [param by] on [constant FOE] for
## [param ticks] from tick [param at], or with 0 its end.
func _status_line(at: int, by: int, kind: AbilityEffect.Status, ticks: int = 0) -> String:
	var what: String = "BEGAN" if ticks > 0 else "ENDED"
	return "STATUS_%s %d %d %d %d false given status %d" % [what, at, by, FOE, ticks, kind]


func test_r1_a_guardian_shakes_off_stuns() -> void:
	# One takes hold for two seconds. Another during it, though it would last longer, is not told
	# and changes nothing.
	var battle: Battle = _quiet_with(FURY)
	var foe: Combatant = battle.monsters[0]
	_put_status(battle, FIRST, "STUNNED", 2.0)
	assert_eq(_statuses(battle, 5), [_status_line(1, FIRST, STUNNED, 20)], "the first")
	_put_status(battle, SECOND, "STUNNED", 4.0)
	var on: CombatStatus = foe.status(STUNNED)
	assert_eq([on.source_id, on.end_tick], [FIRST, 21], "still the first's, and as long")
	assert_eq(_statuses(battle, 15), [_status_line(21, FIRST, STUNNED)], "it ends as the first's")
	# From its end until 4.9 seconds after it none does, however often it is tried.
	for after: int in SHAKES_OFF:
		assert_eq(battle.tick, 21 + after, "setup: the ticks counted")
		_put_status(battle, SECOND, "STUNNED", 1.0)
		if foe.is_held():
			fail_test("%d ticks after it ended a stun takes hold" % after)
			break
		assert_eq(_statuses(battle, 1), NOTHING, "nothing is told, %d ticks after" % after)
	# One exactly five seconds after it does, for its full time, and those after that do not.
	assert_eq(battle.tick, 21 + SHAKES_OFF, "setup: the tick")
	_put_status(battle, SECOND, "STUNNED", 3.0)
	var held: Array[String] = [
		_status_line(71, SECOND, STUNNED, 30), _status_line(101, SECOND, STUNNED)
	]
	assert_eq(_statuses(battle, 30), held, "the next one holds it as ever")
	_put_status(battle, FIRST, "STUNNED", 1.0)
	assert_eq(_statuses(battle, 1), NOTHING, "and it shakes off the one after that")
	_check_two_at_once(1.0, 3.0)
	_check_two_at_once(3.0, 1.0)
	_check_two_at_once(2.0, 2.0)
	_check_those_beside_it()
	_check_what_else_it_is_hit_with()
	_check_the_stopped_clock()
	_check_everyone_else()
	_check_the_games_own()


## Two stuns of [param first] and [param second] seconds that land on one tick are one, and the
## longest holds: two heroes' or one ability's. The second is told only if it lasts longer, the five
## seconds count from the end of the longest, and a longer one a tick later is shaken off.
func _check_two_at_once(first: float, second: float) -> void:
	var what: String = "%s seconds, then %s on the same tick" % [first, second]
	var battle: Battle = _quiet_with(FURY)
	var foe: Combatant = battle.monsters[0]
	var told: Array[String] = [_status_line(1, FIRST, STUNNED, ticks_in(first))]
	if second > first:
		told.append(_status_line(1, SECOND, STUNNED, ticks_in(second)))
	_put_status(battle, FIRST, "STUNNED", first)
	_put_status(battle, SECOND, "STUNNED", second)
	assert_eq(_statuses(battle, 1), told, "%s: told" % what)
	_put_status(battle, SECOND, "STUNNED", 9.0)
	var ends: int = 1 + ticks_in(maxf(first, second))
	var over: Array[String] = [_status_line(ends, FIRST, STUNNED)]
	assert_eq(_statuses(battle, ends - 2), over, "%s: held as long as the longest" % what)
	run_battle(battle, SHAKES_OFF - 1)
	_put_status(battle, SECOND, "STUNNED", 1.0)
	assert_false(foe.is_held(), "%s: 4.9 seconds after its end" % what)
	run_battle(battle, 1)
	_put_status(battle, SECOND, "STUNNED", 1.0)
	assert_true(foe.is_held(), "%s: 5 seconds after its end" % what)
	# The same from one ability: its own, and the one an augment adds.
	var both: Array[AbilityEffect] = [
		_kit._st("STUNNED", first, 0.0, "TARGET"), _kit._st("STUNNED", second, 0.0, "TARGET")
	]
	battle = _quiet_with(FURY)
	var lines: Array[String] = _kit._told_by(battle, SECOND, _kit._action(&"both", both), FOE)
	assert_eq(lines.size(), 1 + told.size(), "%s, of one ability: told" % what)
	assert_eq(battle.monsters[0].status(STUNNED).end_tick, ends, "%s: and as long" % what)


## One stun over a guardian that shakes stuns off and the two monsters beside it: they are held, and
## nothing is told of the guardian.
func _check_those_beside_it() -> void:
	var battle: Battle = _kit._quiet(2, 3)
	battle.monsters[0].fury = FURY
	_put_status(battle, FIRST, "STUNNED", 1.0)
	run_battle(battle, 12)
	var wave: AbilityDef = _kit._action(&"wave", [_kit._st("STUNNED", 2.0, 0.0, "ENEMIES")])
	assert_eq(
		_kit._told_by(battle, SECOND, wave, FOE),
		[
			"ABILITY_USED 13 2 11 0 false wave",
			"STATUS_BEGAN 13 2 12 20 false wave status %d" % STUNNED,
			"STATUS_BEGAN 13 2 13 20 false wave status %d" % STUNNED,
		],
		"the two beside it are stunned"
	)
	var held: Array = battle.monsters.map(func(c: Combatant) -> bool: return c.is_held())
	assert_eq(held, [false, true, true], "and it is not")


## An action that hurts, stuns now, stuns later, slows and pushes, on a guardian that shakes stuns
## off while it winds up a blow: all but the stuns happens, and the blow falls when it is due.
func _check_what_else_it_is_hit_with() -> void:
	var slam: AbilityDef = (
		_kit
		. _action(
			&"slam",
			[
				_kit._fx("DAMAGE", "TARGET"),
				_kit._st("STUNNED", 1.0, 0.0, "TARGET"),
				_kit._st("STUNNED", 1.0, 0.0, "TARGET", {"delay": 0.5}),
				_kit._st("SLOWED", 1.0, 1.5, "TARGET"),
				_kit._fx("PUSH", "TARGET", {"push_tiles": 1.0}),
			]
		)
	)
	var battle: Battle = _quiet_with(FURY)
	var foe: Combatant = battle.monsters[0]
	_put_status(battle, FIRST, "STUNNED", 0.1)
	run_battle(battle, 3)
	assert_eq([foe.is_held(), foe.state], [false, Combatant.State.WINDUP], "setup: it winds up")
	foe.strike_tick = 24
	assert_eq(
		_kit._told_by(battle, SECOND, slam, FOE),
		[
			"ABILITY_USED 4 2 11 0 false slam",
			"HIT 4 2 11 10 false slam",
			"EFFECT_LAID 4 2 2 5 false slam at 9.000 within 0.000",
			"STATUS_BEGAN 4 2 11 10 false slam status %d" % AbilityEffect.Status.SLOWED,
		],
		"nobody is told to have stunned it"
	)
	assert_eq(
		event_lines(run_battle(battle, 5)),
		["EFFECT_LANDED 9 2 2 0 false slam at 10.000 within 0.000"],
		"nor later"
	)
	var shots: Array[SimEvent] = _of_kind(
		run_battle(battle, 20), SimEvent.Kind.PROJECTILE_LAUNCHED, FOE
	)
	assert_eq(_ticks_of(shots), [24] as Array[int], "its blow is not lost")
	for kind: String in AbilityEffect.Status.keys():
		foe.statuses.clear()
		_put_status(battle, SECOND, kind, 1.0)
		var takes: bool = foe.statuses.size() == 1
		assert_eq(takes, kind != "STUNNED", "%s: whether it takes hold" % kind)


## A stopped clock takes hold of a guardian at any time: during a stun and while it shakes stuns
## off. A stun begins beneath one, and is shaken off beneath one, as anywhere else.
func _check_the_stopped_clock() -> void:
	var battle: Battle = _quiet_with(FURY)
	_put_status(battle, FIRST, "STUNNED", 1.0)
	assert_eq(
		_statuses(battle, 2), [_status_line(1, FIRST, STUNNED, 10)], "setup: stunned to tick 11"
	)
	_put_status(battle, SECOND, "STOPPED", 0.5)
	var stopped: Array[String] = [
		_status_line(3, SECOND, STOPPED, 5), _status_line(8, SECOND, STOPPED)
	]
	assert_eq(_statuses(battle, 5), stopped, "stopped during a stun")
	assert_eq(_statuses(battle, 3), [_status_line(11, FIRST, STUNNED)], "setup: the stun ends")
	_put_status(battle, SECOND, "STOPPED", 0.5)
	_put_status(battle, FIRST, "STUNNED", 1.0)
	stopped = [_status_line(11, SECOND, STOPPED, 5), _status_line(16, SECOND, STOPPED)]
	assert_eq(_statuses(battle, 5), stopped, "stopped while it shakes stuns off")
	run_battle(battle, SHAKES_OFF)
	_put_status(battle, SECOND, "STOPPED", 0.5)
	_put_status(battle, FIRST, "STUNNED", 1.0)
	var both: Array[String] = [
		_status_line(66, SECOND, STOPPED, 5),
		_status_line(66, FIRST, STUNNED, 10),
		_status_line(71, SECOND, STOPPED),
		_status_line(76, FIRST, STUNNED),
	]
	assert_eq(_statuses(battle, 10), both, "a stun begins beneath it")


## An ordinary monster, a champion and a hero are stunned over and over: one during another makes
## it last as long as the later of the two, and one takes hold on the very tick another ends.
func _check_everyone_else() -> void:
	for who: String in ["monster", "champion", "hero"]:
		var battle: Battle = _quiet_with(0.0)
		battle.monsters[0].champion = who == "champion"
		var id: int = FIRST if who == "hero" else FOE
		var by: int = FOE if who == "hero" else SECOND
		_put_status(battle, by, "STUNNED", 1.0, id)
		run_battle(battle, 5)
		_put_status(battle, by, "STUNNED", 1.0, id)
		var bearer: Combatant = battle.combatant(id)
		assert_eq(bearer.status(STUNNED).end_tick, 16, "%s: held for longer" % who)
		assert_eq(_statuses(battle, 10).size(), 2, "%s: told, and the end" % who)
		for again: int in 3:
			assert_false(bearer.is_held(), "%s: free again" % who)
			_put_status(battle, by, "STUNNED", 1.0, id)
			assert_true(bearer.is_held(), "%s: stunned at once" % who)
			assert_eq(_statuses(battle, 10).size(), 2, "%s: told, and the end" % who)


## In the game each area's guardian, and no other monster, is one; and in its fight with the heroes
## a new game starts with, no two stuns come closer than five seconds.
func _check_the_games_own() -> void:
	for id: StringName in Content.monster_ids():
		var def: MonsterDef = Content.monster(id)
		var made: Combatant = Combatant.from_monster(def, def.base_level, FOE)
		assert_eq(made.is_guardian(), def.guardian, "%s: a guardian or not" % id)
	var gaps: Array[int] = []
	for area_id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(area_id)
		var camp: Upgrades = PartyStand.camp_at(area_id)
		var fights := GuardianFights.new(area, camp, 1)
		var four: Array[Hero] = PartyStand.party(Party.STARTING_CLASSES, area.guardian_level, camp)
		var battle: Battle = fights.begin(1, four)
		var guardian: Combatant = battle.monsters[0]
		assert_true(guardian.is_guardian(), "setup: %s's guardian" % area_id)
		var over: int = -1
		for event: SimEvent in run_battle(battle):
			if event.target_id != guardian.id or event.status != STUNNED:
				continue
			if event.kind == SimEvent.Kind.STATUS_BEGAN and over >= 0:
				gaps.append(event.tick - over)
			elif event.kind == SimEvent.Kind.STATUS_ENDED:
				over = event.tick
	assert_gt(gaps.size(), 5, "setup: they stun it again and again")
	var sooner: Array[int] = gaps.filter(func(gap: int) -> bool: return gap < SHAKES_OFF)
	assert_eq(sooner, [] as Array[int], "and never sooner than that")


# --- R1: what shows --------------------------------------------------------------


## The drawers hear [param event], unless it tells of the stun and [member _untold] keeps that from
## them.
func _tell_drawers(event: SimEvent) -> void:
	var of_stun: bool = false
	match event.kind:
		SimEvent.Kind.STATUS_BEGAN, SimEvent.Kind.STATUS_ENDED:
			of_stun = event.status == STUNNED
		SimEvent.Kind.EFFECT_LAID, SimEvent.Kind.EFFECT_LANDED:
			of_stun = event.target_id == _stun_index
	if not (_untold and of_stun):
		super(event)


## The place among [param ability]'s effects of the one that stuns, or -1.
static func _stun_of(ability: AbilityDef) -> int:
	for i: int in ability.effects.size():
		var effect: AbilityEffect = ability.effects[i]
		if effect.does == AbilityEffect.Does.STATUS and effect.status == STUNNED:
			return i
	return -1


## What a hero holds of [param ability] for each stun it can have: nothing for its own, and for an
## augment's that augment, after those it needs.
static func _stuns_of(ability: AbilityDef) -> Array[Array]:
	var found: Array[Array] = []
	if _stun_of(ability) >= 0:
		found.append([] as Array[StringName])
		return found
	for augment: AugmentDef in ability.augments:
		if _stun_of(ability.augmented([augment.id])) < 0:
			continue
		var held: Array[StringName] = [augment.id]
		while ability.augment(held[0]).needs != &"":
			held.push_front(ability.augment(held[0]).needs)
		found.append(held)
	return found


## Puts [param class_id]'s hero, holding [param held] of [param ability], before five monsters that
## stand still; with [param shaken] they are guardians who were stunned a moment ago.
func _face_five(class_id: StringName, ability: StringName, held: Array, shaken: bool) -> void:
	var augments: Array[StringName] = []
	augments.assign(held)
	_face_off(class_id, ability, false, augments)
	for monster: Combatant in _battle.monsters:
		if shaken:
			monster.fury = FURY
			_put_status(_battle, _user.id, "STUNNED", 0.1, monster.id)
	_play_on(0.3)
	assert_false(_aim.is_held(), "setup: that stun is over")
	_drawer.rng().seed = 41


## What the drawer of [param class_id]'s hero and the sparks draw as it uses [param ability],
## holding [param held] of it, among five monsters that stand still: at each of
## [constant LOOKS_AT] after [param delay] seconds. With [param shaken] the five are guardians who
## were stunned a moment ago.
func _pictures(
	class_id: StringName, ability: StringName, held: Array, delay: float, shaken: bool
) -> Array[Dictionary]:
	_face_five(class_id, ability, held, shaken)
	_use_now(ability)
	_play_on(delay)
	var pictures: Array[Dictionary] = []
	var at: float = 0.0
	for moment: float in LOOKS_AT:
		_play_on(moment - at)
		at = moment
		_drawer.queue_redraw()
		_sparks.queue_redraw()
		await _frames()
		pictures.append(_drawer.recorded.merged(_sparks.recorded))
	return pictures


func test_r1_no_look_shows_a_stun_that_did_not_take() -> void:
	super.before_each()
	var tried: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		for id: StringName in Content.hero_class(class_id).abilities:
			for held: Array in _stuns_of(Content.ability(id)):
				var used: AbilityDef = Content.ability(id).augmented(held)
				var stun: int = _stun_of(used)
				var delay: float = used.effects[stun].delay
				var what: StringName = id if held.is_empty() else held.back()
				tried.append(what)
				var shaken: Array[Dictionary] = await _pictures(class_id, id, held, delay, true)
				assert_gt(shaken[0].size(), 0, "setup: %s shows" % id)
				# The ability without that augment; or, where more than the stun shows, with nothing
				# of the stun told.
				var alone: bool = not held.is_empty() and what not in SHOWS_ANYWAY
				_stun_index = stun
				_untold = not alone
				var rest: Array = held.slice(0, -1) if alone else held
				var without: Array[Dictionary] = await _pictures(class_id, id, rest, delay, true)
				_untold = false
				for i: int in LOOKS_AT.size():
					if shaken[i] != without[i]:
						fail_test("%s, %s: a stun shows at %s" % [id, what, LOOKS_AT[i]])
				if held.is_empty():
					continue  # only the stars over its head tell of an ability's own
				var stunned: Array[Dictionary] = await _pictures(class_id, id, held, delay, false)
				assert_ne(stunned, without, "setup: %s shows on whom it does stun" % what)
	assert_gt(tried.size(), 10, "the stuns of today: %s" % ", ".join(tried))


## Plays [param seconds] of the game and says which looks were cut short: gone in one frame, still
## waiting for a landing (one that waits has no life of its own), before their ending had begun.
func _cut_short(seconds: float) -> Array[StringName]:
	var cut: Array[StringName] = []
	var showing: Array[ClassDrawer.Act] = []
	for frame: int in roundi(seconds / FRAME):
		_play_on(FRAME)
		for act: ClassDrawer.Act in showing:
			if act.life == INF and not _drawer.acts().has(act):
				cut.append(act.look)
		showing = _drawer.acts()
	assert_eq(showing.size(), 0, "setup: all of them are over")
	return cut


## A look that waits for the last of its ability's landings ends on that tick, whether or not the
## stun that lands then took hold.
func test_r1_a_looks_ending_does_not_wait_for_a_stun_to_take() -> void:
	super.before_each()
	for class_id: StringName in Content.hero_class_ids():
		for id: StringName in Content.hero_class(class_id).abilities:
			for held: Array in _stuns_of(Content.ability(id)):
				_face_five(class_id, id, held, true)
				_use_now(id)
				assert_gt(_drawer.acts().size(), 0, "setup: %s shows" % id)
				# The longest is the Charmer's Big Softy: its loops lie round the party for 5 s, or
				# 6 with one more, then draw together.
				var cut: Array[StringName] = _cut_short(7.0)
				var how: String = "%s with %s: gone in one frame, with no ending" % [id, held]
				assert_eq(cut, [] as Array[StringName], how)


## An Earworm whose tune ends with Dizzy, on a guardian that shakes it off: on Dizzy's tick the
## staff pulls back, the halo stands at the target's feet and the notes are thrown, as when it is
## stunned. No ring and no spin are drawn, as nothing reached it.
func test_r1_an_earworm_ends_with_dizzy_shaken_off() -> void:
	super.before_each()
	var held: Array[StringName] = [&"off_beat", &"dizzy"]
	var due: float = Content.ability(&"earworm").augmented(held).effects.back().delay
	for shaken: bool in [false, true]:
		var what: String = "shaken off" if shaken else "taken"
		_face_five(&"bard", &"earworm", held, shaken)
		_use_now(&"earworm")
		var act: ClassDrawer.Act = _drawer.acts()[0]
		var staff := _drawer.shape_of(act) as BardEarworm.Staff
		var notes: BardNotes = (_drawer as BardDrawer).notes()
		_play_on(due - 0.05)
		assert_eq(staff.pulled, INF, "%s: the staff stands until then" % what)
		var rings: int = staff.rings
		var spins: int = staff.pulses.size()
		var flying: int = notes.count()
		_play_on(0.05)
		assert_eq(_aim.is_held(), not shaken, "setup: %s" % what)
		assert_almost_eq(staff.pulled, act.age, FRAME, "%s: it pulls back on Dizzy's tick" % what)
		assert_almost_eq(staff.halo_since, act.age, FRAME, "%s: a halo opens" % what)
		assert_almost_eq(staff.halo_at.x, _world.character(_aim.id).position.x, 0.5, "at its feet")
		assert_gte(notes.count(), flying + BardEarworm.END_NOTES, "%s: notes are thrown" % what)
		assert_eq(staff.rings - rings, 0 if shaken else 1, "%s: rings under it" % what)
		assert_eq(staff.pulses.size() - spins, 0 if shaken else 1, "%s: spins round it" % what)
		var lasts: float = maxf(DrawerEffects.HALO_LIFE, BardEarworm.RING_LIFE)
		_play_on(lasts - 0.05)
		assert_true(_drawer.acts().has(act), "%s: it plays out" % what)
		_play_on(0.1)
		assert_false(_drawer.acts().has(act), "%s: and is gone" % what)


# --- R2 --------------------------------------------------------------------------


func test_r2_a_later_guardian_hits_less_hard() -> void:
	for area_id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(area_id)
		for id: StringName in area.monsters + [area.guardian]:
			var def: MonsterDef = Content.monster(id)
			var level: int = def.base_level
			if def.guardian:
				assert_eq(
					level, area.level_at(area.guardian_stage), "%s: where it first stands" % id
				)
			for deeper: int in DEEPER:
				var what: String = "%s, %d levels on" % [id, deeper]
				var met: Combatant = Combatant.from_monster(def, level + deeper, FOE)
				var by: float = pow(1.08 if def.guardian else 1.12, deeper)
				assert_eq(met.damage, roundi(def.damage * by), "%s: its damage" % what)
				var health: int = roundi(def.max_health * pow(1.12, deeper))
				assert_eq(met.max_health, health, "%s: its health" % what)


# --- R6 --------------------------------------------------------------------------


func test_r6_the_tip_of_its_bar_says_so() -> void:
	_make_hud(Simulation.new(420))
	before_guardian(_sim, Expedition.GUARDIAN_EVERY)
	assert_true(_step_until(_hud.boss_bar.is_showing), "setup: in its fight")
	# The rule's five seconds as the clock on the wall has them, like every time on screen.
	var line: String = "It shakes off stuns for 3.3 s after each one."
	var said: PackedStringArray = _hud.frame_tip.text_for(_hud.boss_bar).split("\n")
	assert_eq(said[-1], line, "under what a guardian is, and its fury")
	assert_eq(said.size(), 3, "a line of its own")
