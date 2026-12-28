extends Showcase
## One thing for the wiki to show, staged so a picture or a clip of it can be taken: a hero
## striking, an ability landing, a monster's blow, or one of the game's moments. It is a
## [Showcase] with its caption hidden, so everything on screen is the game's own, and it steps
## the simulation by the frame's time, so a clip of it is the same on any machine.
##
## `python tools/wiki_media.py` writes a scene for each picture and clip that sets [member kind],
## [member subject] and [member detail], and runs `dev.py clip` on it. A fight is staged in
## [method _ready], before the first frame: whoever is to act is held still (its next strike put
## far off) and let go [constant LEAD] seconds in, and held again once it has acted, so a clip
## starts and ends at rest.
##
## With [member probe] it runs with no window, prints the second everything was at rest again
## and where on screen the fighters stood, and quits: `wiki_media.py --probe` reads that to say
## how long a clip should be and what to crop.

## The step the staging is played at before the first frame.
const STEP: float = 1.0 / 30.0
## Seconds at rest before the one watched acts.
const LEAD: float = 0.5
## Seconds a staged fight is played before the first frame, so everyone stands in place.
const SETTLE_SECONDS: float = 4.0
## A probe gives up after this long, and a wait for the game to reach a state after this long.
const PROBE_SECONDS: float = 12.0
const WAIT_SECONDS: float = 40.0
## The stage a hero's fight is on, the heroes' level, and the monsters it lands its blows on.
const HERO_STAGE: int = 2
const HERO_LEVEL: int = 14
const TARGETS: Array[StringName] = [&"goblin", &"spider"]
## The stage a monster is met on in its area (a guardian on its own stage).
const MONSTER_STAGE: int = 3
## The ids of the monsters a staged fight holds.
const FOE_ID: int = 9_000_000
## How many times their health the fighters of a staged fight have: nobody falls.
const STURDIER: int = 200
## A held fighter's next strike is this many ticks off.
const FAR_OFF: int = 1_000_000
## How far from the hero the nearest monster stands, in tiles, at most, and the monsters apart.
const FAR: float = 4.0
const APART: float = 1.25
## How far off a monster starts before it walks up, in tiles.
const WALK_UP: float = 2.0
## The blows a hero lands before it is held again; a monster lands one.
const BLOWS: int = 2
## The whole party's fight: the fewest monsters, how many times their health they have, and the
## seconds it is fought for before everyone is held again.
const PARTY_MONSTERS: int = 3
const PARTY_STURDIER: int = 100
const FIGHT_SECONDS: float = 4.0
const CRIT_SECONDS: float = 2.0
## Seconds the game goes on after the thing a moment shows, before it is stopped where it stands.
const AFTER: float = 2.0
## The same after a quest: the party still in its room, the payout going on round it.
const QUEST_AFTER: float = 0.9
## The class recruited, one already at camp beside it, and the seconds into their clips a click is
## made.
const RECRUIT: StringName = &"tinker"
const AT_CAMP: StringName = &"mage"
const CLICK: float = 0.8
const LEARN: float = 1.8
## When the one recruited is asked to go down, the banner of its joining read.
const ASK_DOWN: float = 3.0
## When the mouse comes to rest on an ability and leaves it, the window long open.
const HOVER: float = 1.2
const HOVER_ENDS: float = 3.8

## What plays. A fight of one hero: &"strike" (the hero of class [member subject] strikes twice),
## &"effect" (it strikes twice wearing the cosmetic [member detail]: an effect or a skin),
## &"ability" (it uses
## [member detail]), &"skin" (it uses [member detail] wearing that ability's skin),
## &"monster" (the monster [member subject] walks up to a
## Knight and lands a blow; a guardian is met in its own chamber). The party of four: &"fight",
## &"crit", &"level_up", &"rest", &"wipe", &"guardian_arrival", &"guardian_death", &"climb",
## &"quest", &"journey", &"guardian_move" (the guardian that has the ability [member detail]
## winds it up and lands it, the party standing). A window: &"upgrade", &"recruit",
## &"talent", &"map", &"looks" (a Knight's Looks page, a colourway tried on and a buy of it armed),
## &"hero" (a Knight's Hero
## page, the mouse resting on Skyfall). The game as a new one plays,
## [member detail] seconds in: &"play".
@export var kind: StringName = &""
@export var subject: StringName = &""
@export var detail: StringName = &""
## True to hide the UI layer, for a clip cropped to the fight.
@export var bare: bool = false
@export var probe: bool = false

## Seconds since the first frame.
var _clock: float = 0.0
## True once the staging is over and the first frame is due.
var _staged: bool = false
## The fighters held still, by id, and whether one not named here is held as well.
var _held: Dictionary[int, bool] = {}
var _hold_everyone: bool = false
## The fighter watched, and how many blows it has begun and abilities it has used.
var _actor: int = -1
var _begun: int = 0
var _used: int = 0
## True once the one watched has been let go, and once it has acted and is held again.
var _let_go: bool = false
var _acted: bool = false
## A monster's own pace and reach, while it is kept from walking up.
var _pace: float = 0.0
var _reach: float = 0.0
## What a moment still has to do, each with the second it is due, soonest first.
var _cues: Array[Array] = []
## A probe: the second it went quiet (-1 before), and the screen box the fighters have stood in.
var _quiet_at: float = -1.0
var _box: Rect2 = Rect2()
## True while the simulation is stopped, the picture still moving.
var _stopped: bool = false


func _ready() -> void:
	captions_hidden = true
	super._ready()
	set_process(not probe)
	main.ui.visible = not bare
	main.hud_layer.visible = not bare
	_stage()
	if probe:
		_probe()


func advance(delta: float) -> void:
	_hold()
	_direct()
	if _stopped:
		elapsed += delta
		main.world.sync(delta)
		main.effects.advance(delta)
	else:
		super.advance(delta)
	_clock += delta
	_measure()


func _on_sim_event(event: SimEvent) -> void:
	super._on_sim_event(event)
	if _staged:
		_hear(event)
	if event.source_id != _actor:
		return
	if event.kind == SimEvent.Kind.ATTACK_STARTED:
		_begun += 1
	elif event.kind == SimEvent.Kind.ABILITY_USED:
		_used += 1


## The moments that end on an event: the game goes on a little, then stands where it is.
func _hear(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.QUEST_STARTED:
			if kind == &"quest":
				_moments._hurry_work()
		SimEvent.Kind.QUEST_DONE:
			if kind == &"quest":
				_at(_clock + QUEST_AFTER, _stop)
		SimEvent.Kind.LEVEL_UP, SimEvent.Kind.GUARDIAN_SLAIN:
			if kind in [&"level_up", &"guardian_death"]:
				_at(_clock + AFTER, _stop)
		SimEvent.Kind.PARTY_REVIVED:
			_at(_clock + 1.0, _stop)


func _stop() -> void:
	_stopped = true


# --- Staging -------------------------------------------------------------------


func _stage() -> void:
	_leave_the_moments()
	match kind:
		&"strike", &"ability", &"effect", &"skin":
			_stage_hero()
			_play(SETTLE_SECONDS)
		&"monster":
			_stage_monster()
			_play(SETTLE_SECONDS)
		&"fight", &"crit", &"level_up":
			_stage_party_fight()
		&"rest":
			_stage_rest()
		&"wipe":
			_moments.cuts.settle_now()
			_play(1.0)
			_at(LEAD, _wipe)
		&"guardian_arrival", &"guardian_death":
			_stage_guardian()
		&"guardian_move":
			_stage_guardian_move()
		&"climb":
			_moments.begin(&"climb_down", &"climb_down")
		&"journey":
			_moments.cuts.settle_now()
			main.simulation.expedition.travel.open[&"claypits"] = true
			main.simulation.set_destination(&"claypits", 1)
			_wait_for(_travelling)
		&"quest":
			_moments.begin(&"quest", &"quest_grand")  # from its find to the last of its payout
		&"upgrade":
			_stage_upgrade()
		&"recruit":
			_stage_recruit()
		&"talent":
			_moments.begin(&"trees", &"ability_trees")
			_play(1.0)
			_at(CLICK, _click_node)
			_at(LEARN, _learn_node)
		&"hero":
			_stage_hero_page()
		&"map":
			_moments.begin(&"area_map", &"area_map")
			_play(1.0)
		&"looks":
			_moments.begin(&"looks", &"looks")
			_play(1.0)
			_at(CLICK, _try_on_look)
			_at(LEARN, _arm_look)
		&"play":
			_play(String(detail).to_float())
	_staged = true
	_clock = 0.0


## The showcase's pass is over before it began: nothing of it steers the game.
func _leave_the_moments() -> void:
	moment_index = ROWS.size()
	done = true


## Plays [param seconds] before the first frame.
func _play(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		advance(STEP)


## Plays before the first frame until [param reached] says so.
func _wait_for(reached: Callable) -> void:
	for i: int in roundi(WAIT_SECONDS / STEP):
		if reached.call():
			return
		advance(STEP)


## [param what] is done [param seconds] into the clip.
func _at(seconds: float, what: Callable) -> void:
	_cues.append([seconds, what])
	_cues.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## A party of one hero of [param class_id], standing where the party stood.
func _party_of(class_id: StringName, level: int) -> Hero:
	var party: Party = main.simulation.party
	var made := Hero.new(1, Content.hero_class(class_id))
	made.upgrades = party.upgrades
	_moments.cuts.set_level(made, level)
	var one: Array[Hero] = [made]
	party.heroes.assign(one)
	if main.world.character(made.id) != null:
		main.world.cast.remove(made.id)
	return made


## A fight of the party against [param ids], in the room the party is cut to; the monsters stand
## still [param gap] tiles ahead of the first hero, and nobody can fall.
func _fight(ids: Array[StringName], gap: float) -> Battle:
	var sim: Simulation = main.simulation
	var run: Expedition = sim.expedition
	_moments.cuts.cut_to_fight()
	var room: LabyrinthChamber = sim.labyrinth.level(run.depth).chambers[run._battle_key.y]
	var level: int = Content.area(run.place).level_at(run.depth)
	var foes: Array[Combatant] = []
	for i: int in ids.size():
		foes.append(Combatant.from_monster(Content.monster(ids[i]), level, FOE_ID + i))
	var fill: ChamberState = run.chambers._records[run._battle_key]
	fill.monsters.assign(foes)
	var heroes: Array[Combatant] = []
	for hero: Hero in sim.party.heroes:
		heroes.append(hero.combatant())
	var forward: int = PartyPlaces.world_facing(run)
	var floor_columns: Vector2 = room.floor_columns()
	run.battle = Battle.new(
		heroes, foes, floor_columns.x, floor_columns.y, forward > 0, run._rng.fork("wiki")
	)
	var front: float = heroes[0].x
	for i: int in foes.size():
		var foe: Combatant = foes[i]
		foe.x = clampf(front + forward * (gap + i * APART), floor_columns.x, floor_columns.y)
		_stand_still(foe)
	for fighter: Combatant in run.battle.fighters():
		fighter.max_health *= STURDIER
		fighter.health = fighter.max_health
		_held[fighter.id] = true
	return run.battle


## [param fighter] neither walks nor needs to: it reaches everyone from where it stands.
func _stand_still(fighter: Combatant) -> void:
	fighter.move_speed = 0.0
	fighter.attack_range = 100.0


func _stage_hero() -> void:
	_moments.cuts.settle_now()
	_moments.cuts.cut_to_area(AreaTravel.first_area())
	var hero: Hero = _party_of(subject, HERO_LEVEL)
	hero.set_talents([])
	_moments.cuts.cut_to_depth(HERO_STAGE, HERO_STAGE)
	var battle: Battle = _fight(TARGETS, minf(hero.def().attack_range, FAR))
	for foe: Combatant in battle.monsters:
		foe.abilities = []  # One with a trick would walk on the spot to bring it into reach.
	var fighter: Combatant = battle.heroes[0]
	_actor = fighter.id
	if kind == &"effect":
		var sim: Simulation = main.simulation
		sim.party.gold += 0 if sim.wardrobe.owns(detail) else Content.cosmetic(detail).price
		sim.wardrobe.buy(detail)
		sim.wardrobe.wear(subject, detail)
	if kind == &"skin":
		_wear_skin(main.simulation, subject, detail)
	if kind in [&"strike", &"effect"]:
		fighter.abilities = []
		return
	var ability: AbilityDef = Content.ability(detail)
	fighter.abilities = [ability]
	fighter.action_ready_tick = {ability.id: 0}
	if ability.condition in [AbilityDef.Condition.ALLY_BELOW, AbilityDef.Condition.SELF_BELOW]:
		fighter.health = roundi(fighter.max_health * ability.condition_share * 0.5)


## Has the colony own and class [param class_id] wear the skin of its ability [param ability_id].
static func _wear_skin(sim: Simulation, class_id: StringName, ability_id: StringName) -> void:
	for id: StringName in Content.cosmetic_ids():
		var def: CosmeticDef = Content.cosmetic(id)
		if def.kind != CosmeticDef.Kind.ABILITY_SKIN or def.ability != ability_id:
			continue
		sim.party.gold += 0 if sim.wardrobe.owns(id) else def.price
		sim.wardrobe.buy(id)
		sim.wardrobe.wear(class_id, id)


func _stage_monster() -> void:
	var def: MonsterDef = Content.monster(subject)
	var area: StringName = _area_of(subject)
	_moments.cuts.settle_now()
	_moments.cuts.cut_to_area(area)
	_party_of(&"knight", HERO_LEVEL)
	var stage: int = Content.area(area).guardian_stage if def.guardian else MONSTER_STAGE
	_moments.cuts.cut_to_depth(stage, stage)
	if def.guardian:
		_moments.cuts.cut_to_guardian()
	var battle: Battle = _fight([subject], WALK_UP + def.attack_range)
	var hero: Combatant = battle.heroes[0]
	hero.abilities = []
	_stand_still(hero)
	var foe: Combatant = battle.monsters[0]
	_actor = foe.id
	_pace = def.move_speed
	_reach = def.attack_range


## The area [param monster] lives in or guards.
static func _area_of(monster: StringName) -> StringName:
	for id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(id)
		if area.guardian == monster or area.monsters.has(monster):
			return id
	return AreaTravel.first_area()


## The party of four in a fight of at least [constant PARTY_MONSTERS] monsters on Mossy Hollow,
## each hero holding every node of its tree, everyone held still.
func _party_fight(sturdier: int) -> Battle:
	var sim: Simulation = main.simulation
	_moments.cuts.settle_now()
	_moments.cuts.cut_to_area(AreaTravel.first_area())
	for hero: Hero in sim.party.heroes:
		_moments.cuts.set_level(hero, AbilityTree.last_paying_level())
		hero.set_talents(AbilityTree.nodes(hero.def()))
	_moments.cuts.cut_to_depth(HERO_STAGE, HERO_STAGE)
	_moments.cuts.cut_to_fight()
	for i: int in 30:
		var met: Battle = sim.expedition.battle
		if met != null and met.monsters.size() >= PARTY_MONSTERS:
			break
		_moments.cuts.settle_now()
		_moments.cuts.cut_to_fight()
	var battle: Battle = sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health *= sturdier
		monster.health = monster.max_health
	_hold_all(true)
	return battle


func _stage_party_fight() -> void:
	var battle: Battle = _party_fight(1 if kind == &"level_up" else PARTY_STURDIER)
	_play(SETTLE_SECONDS)
	match kind:
		&"fight":
			_at(LEAD, _hold_all.bind(false))
			_at(LEAD + FIGHT_SECONDS, _hold_all.bind(true))
		&"crit":
			_at(LEAD, _crit)
			_at(LEAD + CRIT_SECONDS, _hold_all.bind(true))
		&"level_up":
			var first: Hero = main.simulation.party.heroes[0]
			first.xp = Hero.xp_for_level(first.level + 1) - 1
			for monster: Combatant in battle.monsters:
				monster.health = 1
			_at(LEAD, _hold_all.bind(false))


## Every hero's next strike is a crit, and only the heroes strike.
func _crit() -> void:
	var battle: Battle = main.simulation.expedition.battle
	for fighter: Combatant in battle.heroes:
		fighter.crit_chance = 1.0
		fighter.abilities = []
		_held[fighter.id] = false
		fighter.ready_tick = battle.tick


## A fight won with the heroes hurt: the camp goes up as the first frame is taken.
func _stage_rest() -> void:
	var battle: Battle = _party_fight(1)
	_hold_all(false)
	for fighter: Combatant in battle.heroes:
		fighter.health = maxi(1, fighter.max_health * 3 / 10)
	for monster: Combatant in battle.monsters:
		monster.health = 1
	_wait_for(_resting)


func _resting() -> bool:
	return main.simulation.expedition.state == Expedition.State.RESTING


func _travelling() -> bool:
	return main.simulation.expedition.state == Expedition.State.JOURNEYING


func _wipe() -> void:
	for hero: Hero in main.simulation.party.heroes:
		hero.health = 0


## The party a step outside the first guardian's chamber; for its death, in the fight, held.
func _stage_guardian() -> void:
	_hold_everyone = true
	_moments.begin(&"guardian", &"guardian_fight")
	if kind == &"guardian_arrival":
		return
	# The party stays on the guardian's stage once it is beaten, so its banner is seen.
	main.simulation.set_auto_push(false)
	main.simulation.set_target_depth(main.simulation.expedition.depth)
	_wait_for(_guardian_met)
	_play(SETTLE_SECONDS)
	_at(LEAD, _fell_guardian)


## The party before the guardian that has [member detail], everyone at their places and holding
## their blows; the guardian begins its move once the clip has.
func _stage_guardian_move() -> void:
	_hold_everyone = true
	_guardians.begin(_moments, detail)
	_wait_for(_guardian_met)
	_play(SETTLE_SECONDS)
	var battle: Battle = main.simulation.expedition.battle
	for hero: Combatant in battle.heroes:
		for ability: AbilityDef in hero.abilities:
			hero.action_ready_tick[ability.id] = battle.tick + FAR_OFF
	_play(SETTLE_SECONDS)
	_at(LEAD, _wind_move_up)


func _wind_move_up() -> void:
	var guardian: Combatant = GuardianSpacing.fighting_guardian(main.simulation)
	var now: int = main.simulation.expedition.battle.tick
	_held[guardian.id] = false
	guardian.ready_tick = now
	guardian.action_ready_tick[detail] = now


func _guardian_met() -> bool:
	return GuardianSpacing.fighting_guardian(main.simulation) != null


func _fell_guardian() -> void:
	_hold_everyone = false
	_hold_all(false)
	var guardian: Combatant = GuardianSpacing.fighting_guardian(main.simulation)
	guardian.health = 1
	_held[guardian.id] = true


## The Camp window on its Upgrades tab, a fifth rank about to be bought.
func _stage_upgrade() -> void:
	var sim: Simulation = main.simulation
	var upgrade: StringName = ShowcaseMoments.SHOP_UPGRADE
	_moments.cuts.settle_now()
	sim.party.gold = ShowcaseMoments.SHOP_GOLD
	sim.upgrades.set_rank(upgrade, ShowcaseMoments.SHOP_RANK - 1)
	sim.party.set_resource(Content.upgrade(upgrade).resource, sim.upgrades.resource_cost(upgrade))
	main.hud.shop.set_page(ShopWindow.Page.UPGRADES)
	main.hud.shop.open()
	_play(1.0)
	_at(CLICK, main.hud.shop.buy_row.bind(0))


## The Camp window on its Heroes tab, a hero at camp and another found with its price payable: it is
## recruited, then asked to go down.
func _stage_recruit() -> void:
	var sim: Simulation = main.simulation
	var def: HeroClassDef = Content.hero_class(RECRUIT)
	_moments.cuts.settle_now()
	var at_camp := Hero.new(sim.party.heroes.size() + 1, Content.hero_class(AT_CAMP))
	at_camp.upgrades = sim.party.upgrades
	at_camp.health = at_camp.max_health()
	sim.party.bench.append(at_camp)
	sim.party.artifacts.append_array([AT_CAMP, RECRUIT])
	sim.party.gold = def.recruit_gold * 2
	sim.party.set_resource(def.recruit_resource, def.recruit_resource_count * 2)
	main.hud.shop.set_page(ShopWindow.Page.HEROES)
	main.hud.shop.open()
	_play(1.0)
	_at(CLICK, sim.roster.recruit.bind(RECRUIT))
	_at(ASK_DOWN, _ask_recruit_down)


func _ask_recruit_down() -> void:
	for card: RosterCard in main.hud.shop.heroes.bench_cards:
		if card.class_id == RECRUIT:
			card.swap_button.pressed.emit()


## The Knight's window on its Hero tab, every node learned but Cinder Cleave's last augment; the
## mouse comes to rest on Skyfall and leaves.
func _stage_hero_page() -> void:
	_moments.cuts.settle_now()
	var hero: Hero = main.simulation.party.heroes[0]
	_moments.cuts.set_level(hero, AbilityTree.last_paying_level())
	var held: Array[StringName] = AbilityTree.nodes(hero.def())
	var cleave: AbilityDef = Content.ability(hero.def().abilities[0])
	var last: AugmentDef = cleave.augments.back()
	held.erase(AbilityTree.node_of(cleave.id, last.id))
	hero.set_talents(held)
	main.hud.hero_windows.open(hero.id, HeroWindow.Page.HERO)
	_play(1.0)
	var shown: HeroWindow = main.hud.hero_windows.window_of(hero.id)
	var skyfall: UiButton = shown.hero_page.actions.buttons[1]
	_at(HOVER, skyfall.mouse_entered.emit)
	_at(HOVER_ENDS, skyfall.mouse_exited.emit)


func _talents_tab() -> HeroAbilitiesTab:
	return ShowcaseClassMoments.trees_tab(main)


func _click_node() -> void:
	_talents_tab().press_node(ShowcaseClassMoments.TREES_NODE)


func _learn_node() -> void:
	_talents_tab().confirm()


func _try_on_look() -> void:
	_moments.looks_page().try_on(ShowcaseMoments.LOOKS_COLOURWAY)


func _arm_look() -> void:
	_moments.looks_page().press(ShowcaseMoments.LOOKS_COLOURWAY)


# --- Directing -----------------------------------------------------------------


## Holds every fighter of the fight, or lets them all go.
func _hold_all(held: bool) -> void:
	var battle: Battle = main.simulation.expedition.battle
	if battle == null:
		return
	for fighter: Combatant in battle.fighters():
		_held[fighter.id] = held
		if not held:
			fighter.ready_tick = battle.tick


## Keeps every held fighter from starting a strike or an action.
func _hold() -> void:
	var battle: Battle = main.simulation.expedition.battle
	if battle == null:
		return
	for fighter: Combatant in battle.fighters():
		if _held.get(fighter.id, _hold_everyone):
			fighter.ready_tick = battle.tick + FAR_OFF


## Does what is due, lets the one watched go once the clip has begun, and holds it again once it
## has acted.
func _direct() -> void:
	if not _staged:
		return
	while not _cues.is_empty() and _clock >= _cues[0][0]:
		var what: Callable = _cues.pop_front()[1]
		what.call()
	var battle: Battle = main.simulation.expedition.battle
	if battle == null or _actor < 0:
		return
	var fighter: Combatant = battle.combatant(_actor)
	if not _let_go and _clock >= LEAD:
		_let_go = true
		_held[_actor] = false
		fighter.ready_tick = battle.tick
		if kind == &"monster":
			fighter.move_speed = _pace
			fighter.attack_range = _reach
	elif _let_go and not _acted:
		match kind:
			&"strike", &"effect":
				_acted = _begun >= BLOWS
			&"monster":
				_acted = _begun >= 1
			_:
				_acted = _used >= 1
		_held[_actor] = _acted


## True when nothing is left of what was done: no status, nothing in the air, nobody mid-move.
func _at_rest() -> bool:
	var world: World = main.world
	var battle: Battle = main.simulation.expedition.battle
	if battle != null:
		if not battle.echoes.is_empty() or not battle._projectiles.is_empty():
			return false
		for fighter: Combatant in battle.fighters():
			var busy: bool = fighter.state in [Combatant.State.WINDUP, Combatant.State.MOVING]
			if busy or not fighter.statuses.is_empty():
				return false
			var sprite: CharacterSprite = world.character(fighter.id)
			if sprite != null and not sprite.moves.names().is_empty():
				return false
	if world.fx.count() > 0 or not world.bolts.flying.is_empty():
		return false
	for drawer: ClassDrawer in world.class_drawers._list:
		if not drawer.acts().is_empty() or drawer.sparks() > 0:
			return false
	return true


## A probe's reading: when it went quiet, and the box the fighters have stood in on screen.
func _measure() -> void:
	if not probe:
		return
	var battle: Battle = main.simulation.expedition.battle
	if battle != null:
		var camera: WorldCamera = main.world.camera
		var view: Vector2 = Vector2(UiRoot.WORLD_SIZE)
		for fighter: Combatant in battle.fighters():
			var sprite: CharacterSprite = main.world.character(fighter.id)
			if sprite == null:
				continue
			var at: Vector2 = (sprite.position - camera.position) * camera.zoom + view / 2.0
			_box = Rect2(at, Vector2.ZERO) if _box == Rect2() else _box.expand(at)
	if _acted and _quiet_at < 0.0 and _at_rest():
		_quiet_at = _clock


func _probe() -> void:
	while _quiet_at < 0.0 and _clock < PROBE_SECONDS:
		advance(STEP)
	var box: Array[int] = [
		roundi(_box.position.x), roundi(_box.position.y), roundi(_box.end.x), roundi(_box.end.y)
	]
	print("[wiki] %s" % JSON.stringify({"quiet": snappedf(_quiet_at, 0.01), "box": box}))
	get_tree().quit()
