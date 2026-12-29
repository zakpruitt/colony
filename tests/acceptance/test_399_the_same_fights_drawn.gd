extends MainFixture
## R4 of specs/399-a-blow-says-what-dealt-it/spec.md: every blow and heal shows on the screen as
## what dealt it. Every party, with every node and its abilities' skins on, plays a long fight a
## tick a frame. What the use of an ability deals there and then has a contact on whoever it
## reached, and no other blow makes one; that, and what a status does, is in the colours of the skin
## the ability wears, a later landing's and a strike's in the hero's own. A blow that waited on
## somebody stopped shows as it lands, as what dealt it. And whoever the blow of a push reached
## kicks dust.

const Sparks = preload("res://game/effects/cast_sparks.gd")
## A tick of play, in the real seconds the world moves on by.
const TICK_SECONDS: float = 1.0 / Simulation.TICKS_PER_SECOND / GamePace.RATE
## Ticks a party's long fight is watched for.
const TICKS: int = 400
## The stage the parties of every node fight on: somebody is hurt there, and none of them loses.
const HARD_STAGE: int = 26
## Ticks of them a hero is kept hurt: whoever acts on a hurt ally has its turn before another has
## healed it.
const HURT_FOR: int = 60
## The ability that stops an enemy: a blow on it waits then.
const STOPS: StringName = &"stop_the_clock"

## Of the fight being watched: the last ability each hero used, the contacts new this tick, the
## blows and heals that did not show as they should, and how many of each showed as they should.
var _uses: Dictionary[int, SimEvent] = {}
var _contacts: Vector2i = Vector2i(-1, 0)
var _amiss: Array[String] = []
var _shown_as: Dictionary[String, int] = {}
## By whom it waits on and its number, what dealt each blow that began to wait; and of all the
## fights, what dealt those that have landed.
var _waiting: Dictionary[Vector2i, String] = {}
var _waited: Dictionary[String, bool] = {}
## The heroes' abilities used in the fights so far.
var _played: Dictionary[StringName, bool] = {}


func before_each() -> void:
	super()
	_frame_parts = [&"effects"]


## Notes how [param event], just told by [param main]'s world, shows if it is a hero's blow or heal.
func _note_how_shown(event: SimEvent, main: Main) -> void:
	var hero: Hero = main.simulation.party.hero(event.source_id)
	if hero != null and event.kind == SimEvent.Kind.ABILITY_USED:
		_uses[hero.id] = event
		_played[event.ability_id] = true
	var healing: bool = event.kind == SimEvent.Kind.HEALED
	var waits: bool = event.kind == SimEvent.Kind.BLOW_WAITS
	if hero == null or not (healing or waits or event.kind == SimEvent.Kind.HIT):
		return
	var how: String = "a strike's"
	if event.status >= 0:
		how = "a status's"
	elif event.ability_id != &"":
		var use: SimEvent = _uses[hero.id]
		var now: bool = use.tick == event.tick and use.ability_id == event.ability_id
		# A landing in the tick of its use is the use's own, but not one whose blow waits.
		how = "a use's" if now and not (waits and event.later) else "a later landing's"
	var fresh: int = 0
	var on_target: bool = false
	for flash: Sparks.Flash in main.world.class_drawers._sparks.flashes:
		if flash.age == 0.0:
			fresh += 1
			on_target = on_target or flash.target == event.target_id and flash.healing == healing
	var before: int = _contacts.y if _contacts.x == event.tick else 0
	_contacts = Vector2i(event.tick, fresh)
	var which := Vector2i(event.target_id, event.waited)
	if waits:
		_waiting[which] = how
		if fresh != before:
			_amiss.append("shown as it begins to wait: %s" % event_line(event))
		return
	if event.has_waited():
		how = _waiting[which]
		_waited[how] = true
	var drawer: ClassDrawer = main.world.class_drawers.drawer(hero.class_id)
	var tone: DeepglowTone = drawer.tone()
	if how in ["a use's", "a status's"]:
		tone = drawer._looks[event.ability_id].tone()
	var right: bool = main.effects.ability_effects.hit_colours.of(hero.id).colour == tone.colour
	right = right and (on_target if how == "a use's" else fresh == before)
	how += ", in a skin's colours" if tone != drawer.tone() else ""
	if right:
		_shown_as[how] = _shown_as.get(how, 0) + 1
	else:
		_amiss.append("%s: %s" % [how, event_line(event)])


## Stops every enemy of [param battle] if a hero is winding up an ability that strikes as it is
## used: true if so, and that blow will wait. Of itself none does in these fights.
static func _stop_for_a_use(battle: Battle) -> bool:
	for hero: Combatant in battle.heroes:
		if hero.pending_action == null:
			continue
		for effect: AbilityEffect in hero.pending_action.effects:
			if effect.does != AbilityEffect.Does.DAMAGE or effect.comes_later():
				continue
			for foe: Combatant in battle.monsters:
				BattleStatuses.apply(battle, hero, foe, Content.ability(STOPS).effects[0], STOPS)
			return true
	return false


## The game of a full party of [param four] as its long fight begins, each hero with its ability's
## skin on.
func _long_fight(four: Array) -> Main:
	var classes: Array[StringName] = []
	classes.assign(four)
	var main: Main = _main_of(full_party(classes, HARD_STAGE))
	for id: StringName in Content.cosmetic_ids():
		var skin: CosmeticDef = Content.cosmetic(id)
		if skin.kind == CosmeticDef.Kind.ABILITY_SKIN and classes.has(skin.hero_class):
			wear_colourway(main.simulation, skin.hero_class, id)
	to_a_long_fight(main.simulation)
	_frame(main, 0, TICK_SECONDS)
	return main


func test_r4_a_blow_shows_as_what_dealt_it() -> void:
	var dressed: Array[StringName] = ClassTable.dressed()
	var asked: int = 0
	for four: Array in class_parties():
		var main: Main = _long_fight(four)
		_uses.clear()
		_waiting.clear()
		_amiss.clear()
		_shown_as.clear()
		main.world.sim_event.connect(_note_how_shown.bind(main))
		var battle: Battle = main.simulation.expedition.battle
		battle.heroes[0].memory.kept = battle.heroes[0].max_health / 4  # enough to be given back
		var stopped: bool = false
		for i: int in TICKS:
			if i < HURT_FOR:
				keep_hurt(battle, battle.heroes[1])
			elif not stopped:
				stopped = _stop_for_a_use(battle)
			_frame(main, 1, TICK_SECONDS)
		var what: String = " ".join(four)
		assert_eq(_amiss.slice(0, 5), [] as Array[String], "%s: %d amiss" % [what, _amiss.size()])
		# A strike's, a later landing's, and a use's and a status's in both colours: of four who
		# each have a skin to wear.
		if four.all(dressed.has):
			asked += 1
			assert_eq(_shown_as.size(), 6, "%s: every way a blow shows" % what)
		main.free()
	assert_gt(asked, 0, "setup: a party in skins")
	assert_eq(_waited.size(), 4, "setup: blows of each kind waited, and landed: %s" % _waited)
	assert_eq(_played.size(), 4 * finished_classes().size(), "setup: each ability was used")


## Told by hand, as a foe that a push's blow reached is thrown too, but for one at a wall: in the
## tick an ability that pushes is used, its blow, and two of its fighter's that are not the push's.
func test_r4_whom_a_push_reached_kicks_dust() -> void:
	var main: Main = _long_fight(class_parties()[0])
	_frame(main, 1, TICK_SECONDS)  # the world has caught up with the fight, and shows its events
	var pushes: StringName = &"skyfall"
	var knight: int = hero_of(main.simulation.party, &"knight").id
	var foes: Array[Combatant] = main.simulation.expedition.battle.monsters
	var told: Array[SimEvent] = []
	for place: int in [0, 1, 2, 2]:
		told.append(
			SimEvent.new(SimEvent.Kind.HIT, main.simulation.tick, knight, foes[place].id, 5)
		)
	told[0].kind = SimEvent.Kind.ABILITY_USED
	told[0].ability_id = pushes
	told[1].ability_id = pushes
	told[2].ability_id = pushes
	told[2].status = AbilityEffect.Status.BURNING
	for event: SimEvent in told:
		main.world.sim_event.emit(event)
	var dusty: Array[int] = main.effects.ability_effects._dust.keys()
	assert_eq(
		dusty, [foes[0].id, foes[1].id] as Array[int], "the target, and whom the blow reached"
	)
	main.free()
