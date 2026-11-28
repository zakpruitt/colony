class_name ShowcaseMoments
extends RefCounted
## How each of the [Showcase]'s moments begins and how it is known to have been seen, as its row
## in [constant Showcase.ROWS] names them (&"x" in the row calls [code]_begin_x[/code] or
## [code]_watch_x[/code] here), and the cuts they make: stepping the simulation to a fight, a
## depth, an area, the way on or a quest at once. A cut that places the party gives it a
## distance along its stage's course and the way it travels along it, never a world column. The
## showcase hands it its [Main].

## The areas of the band fights (one in each area after the first, each its own look), and the
## stage each is fought on there.
const BAND_AREAS: Dictionary[StringName, StringName] = {
	&"clay_fight": &"claypits", &"stone_fight": &"old_crypt", &"deep_fight": &"ember_deep"
}
const BAND_STAGE: int = 3
## Seconds each area is shown in the four areas' moment, and the heroes' level there.
const AREA_SECONDS: float = 1.0
const AREA_LEVEL: int = 20
## The hero level used in a band's fight, so it lasts long enough to watch.
const BAND_LEVELS: Dictionary[StringName, int] = {
	&"clay_fight": 8, &"stone_fight": 13, &"deep_fight": 18
}
## The depth of the guardian's fight (the first guardian's), and the heroes' level there: strong
## enough to stand, not to end it before it has been seen.
const GUARDIAN_DEPTH: int = Expedition.GUARDIAN_EVERY
const GUARDIAN_LEVEL: int = 10
## Seconds the guardian's fight is watched before the guardian is made to fall.
const GUARDIAN_WATCH: float = 3.2
## The quest each quest moment walks into, and the depth its search starts from.
const QUEST_OF: Dictionary[StringName, StringName] = {
	&"quest_chest": &"locked_chest",
	&"quest_door": &"stuck_door",
	&"quest_stone": &"rune_stone",
	&"quest_wire": &"tripwire",
	&"two_clerics": &"hurt_wanderer",
	&"quest_missed": &"locked_chest",
	&"tripwire_sprung": &"tripwire",
	&"microskill_learned": &"rune_stone",
}
const QUEST_DEPTH: int = 2
## The level of the heroes in the quest moments (all four can then do every quest), and the
## deepest depth searched for a quest.
const QUEST_LEVEL: int = 6
const QUEST_SEARCH: int = 40
## Seconds of a quest's work the showcase lets run once the work begins.
const QUEST_WORK_LEFT: float = 4.0
## The moments in which every hero can do every quest; in the others the rogue cannot.
const QUESTS_DONE: Array[StringName] = [
	&"quest_chest", &"quest_door", &"quest_stone", &"quest_wire", &"two_clerics"
]
## The rogue's id, and the level of its first microskill.
const ROGUE: int = 2
## The hero a stand-in takes the place of (the mage): a second cleric while two clerics mend a
## wanderer, and in a class's moment a hero of a class the party does not start with.
const STAND_IN: int = 3
## The beasts the Ranger's moment waits to see arrive and strike, by their summons' ids.
const BEASTS: Array[StringName] = [&"field_mouse", &"hedgehog", &"hawk", &"old_badger"]
## The hero that falls in the camp moment's fight (the mage) and gets up at the camp.
const FALLS: int = 3
const FIRST_SKILL_LEVEL: int = 2
## How many tiles of course before a quest's chamber the party is put, at most, so the walk in
## shows.
const QUEST_APPROACH: float = 3.0
## How many tiles of course before the room that lights the party is put.
const ROOM_APPROACH: float = 2.0
## The stage a room is seen to refill on: the first, whose rooms refill soonest.
const REFILL_STAGE: int = 1
## The side path moments: the stage their search starts from, the heroes' level (every
## microskill learned), and how many tiles of course short of where the path leaves the party is
## put.
const GATE_DEPTH: int = 2
const GATE_LEVEL: int = 12
const GATE_APPROACH: float = 2.5
## The gate a level-1 rogue learns to open within a fight or two: not the one to show sealed.
const SOON_OPENED: StringName = &"locked_gate"
## How many tiles of course outside a guardian's chamber the party is put.
const GUARDIAN_APPROACH: float = 1.0
## The depth the climbs happen from (down to the next and back up).
const CLIMB_DEPTH: int = 2
## How many tiles of course short of the way on the cut to a climb stops, so the walk to the
## doorway shows.
const WAY_ON_APPROACH: float = 4.0
## The most ticks stepped at once to cut to the next fight.
const CUT_TICKS: int = 1200
## The area the map moments open and the journey goes to.
const NEW_AREA: StringName = &"claypits"
## The gold the shop moment gives the party, enough for a few ranks.
const SHOP_GOLD: int = 300
## The upgrade the shop moment buys, and the rank it reaches, a milestone with a banner.
const SHOP_UPGRADE: StringName = &"sharp_blades"
const SHOP_RANK: int = 5
## In a class's moment: the heroes' level, how many different moves
## the class's hero's abilities make (an action's among them) before its moment is seen, and the
## stage of the fight.
const CLASS_LEVEL: int = 14
const CLASS_MOVES_SEEN: int = 2
const CLASS_STAGE: int = 2
## The tree's moment: the knight's level (five talent points: three held, one for Whirlwind and
## one for the capstone), and seconds between one step and the next (long enough to see each
## burst, short enough for test_018's limit).
const TREE_LEVEL: int = 10
const TREE_STEP: float = 0.6
## The path whose capstone the knight learns there, and the rank that opens it.
const TREE_PATH: int = 0
const TREE_RANK: int = 9

## What the front hero says in the chat bubble's moment, and for how long.
const BUBBLE_LINE: String = "Keep close, everyone. Something moves up ahead."
const BUBBLE_SECONDS: float = 3.0

## The game the showcase runs.
var main: Main

## The moment being started or watched, and, while it is watched, the seconds it has shown and
## those since it was seen (-1 before).
var _moment: StringName = &""
var _moment_time: float = 0.0
var _since: float = -1.0
## Set by a watch once its moment has been seen.
var _seen: bool = false
## The room that is to refill, and whether it has been lit.
var _refill_room: int = 1
var _room_lit: bool = false
## Where along the course the party is held once it has left that room; -1 before.
var _held_at: float = -1.0
## True once the journey's map has been opened on the way.
var _map_on_the_way: bool = false
## The tree's moment: the clicks made so far, the moment's time when the path ranked up (-1
## before), whether the capstone has been taken, and the bursts seen just before its click.
var _tree_clicks: int = 0
var _ranked_at: float = -1.0
var _mastered: bool = false
var _bursts_before: int = 0
## A class's moment: the moves of the abilities its hero has used so far, and whether
## one was an action.
var _moves_used: Dictionary[StringName, bool] = {}
var _actions_used: bool = false
## The camp moment: true once the fallen hero has been seen rising with the camp up.
var _rose: bool = false
## The four areas' moment: the area being shown (an index into the areas), and those seen.
var _area_turn: int = -1
var _areas_seen: Dictionary[StringName, bool] = {}
## The hero a stand-in stands in for, while it does; null otherwise.
var _stood_down: Hero = null
## The beasts' moment: the summons seen to arrive (their ids to their kinds), and the kinds seen
## striking.
var _beasts_came: Dictionary[int, StringName] = {}
var _beasts_struck: Dictionary[StringName, bool] = {}
## The two clerics' moment: true once both stand at their spots (and the work was hurried), and
## the heroes a "QUEST!" has been seen over.
var _both_at_work: bool = false
var _called_out: Dictionary[int, bool] = {}


## Begins moment [param current] as its row's [param how] says (&"" for nothing to do).
func begin(how: StringName, current: StringName) -> void:
	_moment = current
	_moves_used.clear()
	_actions_used = false
	_beasts_came.clear()
	_beasts_struck.clear()
	if how != &"":
		call("_begin_%s" % how, current)


## True once moment [param current], watched as its row's [param how] says, has been seen: told
## of [param event], or with null of the frame's state. [param moment_time] is the seconds it has
## shown, [param since_seen] those since it was seen (-1 before).
func watch(
	how: StringName, current: StringName, event: SimEvent, moment_time: float, since_seen: float
) -> bool:
	_moment = current
	_moment_time = moment_time
	_since = since_seen
	_seen = false
	var started: bool = event != null and event.kind == SimEvent.Kind.QUEST_STARTED
	if started and QUEST_OF.has(current) and current != &"two_clerics":
		_hurry_work()
	call("_watch_%s" % how, event)
	return _seen


# --- How each moment begins ---------------------------------------------------


func _begin_chat_bubble(_current: StringName) -> void:
	_say_ahead()


func _begin_level_up(_current: StringName) -> void:
	# The front hero is one XP short of its next level: the next kill pays for it.
	var hero: Hero = main.simulation.party.heroes[0]
	hero.xp = Hero.xp_for_level(hero.level + 1) - 1


func _begin_camp_rise(_current: StringName) -> void:
	_rose = false


func _begin_climb_down(_current: StringName) -> void:
	settle_now()
	_cut_to_depth(CLIMB_DEPTH, CLIMB_DEPTH + 1)
	_cut_to_way_on()


func _begin_climb_up(_current: StringName) -> void:
	main.simulation.set_target_depth(CLIMB_DEPTH)


func _begin_wipe(_current: StringName) -> void:
	for hero: Hero in main.simulation.party.heroes:
		hero.health = 0


func _begin_depth_stable(_current: StringName) -> void:
	var expedition: Expedition = main.simulation.expedition
	main.simulation.set_auto_push(false)
	expedition.last_stable_depth = expedition.depth - 1
	expedition.stable_seconds = 1.0


func _begin_band(current: StringName) -> void:
	main.simulation.expedition.stable_seconds = 600.0
	settle_now()
	for hero: Hero in main.simulation.party.heroes:
		hero.level = BAND_LEVELS[current]
		hero.health = hero.max_health()
	_cut_to_area(BAND_AREAS[current])
	_cut_to_depth(BAND_STAGE, BAND_STAGE)
	cut_to_fight()


## A class's moment, or the statuses': every hero at CLASS_LEVEL, the class's own hero holding its
## path's five nodes.
func _begin_class(current: StringName) -> void:
	settle_now()
	_cut_to_area(AreaTravel.first_area())
	var class_id: StringName = Showcase.CLASS_MOMENTS.get(current, &"")
	_stand_up(class_id if not Party.STARTING_CLASSES.has(class_id) else &"")
	for hero: Hero in main.simulation.party.heroes:
		_set_level(hero, CLASS_LEVEL)
		hero.set_talents([])
		if Showcase.CLASS_MOMENTS.get(current, &"") == hero.class_id:
			var tree: TalentTreeDef = Content.talent_tree(hero.class_id)
			hero.set_talents(tree.path(Showcase.CLASS_PATHS[hero.class_id]).nodes)
	_cut_to_depth(CLASS_STAGE, CLASS_STAGE)
	cut_to_fight()


func _begin_guardian(_current: StringName) -> void:
	settle_now()
	_cut_to_area(AreaTravel.first_area())
	for hero: Hero in main.simulation.party.heroes:
		_set_level(hero, GUARDIAN_LEVEL)
	_cut_to_depth(GUARDIAN_DEPTH, GUARDIAN_DEPTH + 1)
	_cut_to_guardian()


func _begin_quest(current: StringName) -> void:
	var sim: Simulation = main.simulation
	_both_at_work = false
	_called_out.clear()
	settle_now()
	_stand_up(&"cleric" if current == &"two_clerics" else &"")
	for hero: Hero in sim.party.heroes:
		_set_level(hero, QUEST_LEVEL)
	var rogue: Hero = sim.party.hero(ROGUE)
	if current not in QUESTS_DONE:
		# Nobody else picks locks or spots traps: at level 1, neither does the rogue.
		_set_level(rogue, 1)
	if current == &"microskill_learned":
		# One XP short of level 2, and Lockpicker: the rune stone's XP pays for it.
		rogue.xp = Hero.xp_for_level(FIRST_SKILL_LEVEL) - 1
	_cut_to_quest(QUEST_OF[current])


## A hero of [param class_id] stands in for the mage (a second cleric, so two mend a wanderer;
## the Ranger, in its moment); with &"" the mage is back. The world draws the hero again as its
## class.
func _stand_up(class_id: StringName) -> void:
	var heroes: Array[Hero] = main.simulation.party.heroes
	var at: int = -1
	for i: int in heroes.size():
		if heroes[i].id == STAND_IN:
			at = i
	if at < 0 or heroes[at].class_id == (class_id if class_id != &"" else &"mage"):
		return
	if _stood_down == null:
		_stood_down = heroes[at]
	if class_id == &"":
		heroes[at] = _stood_down
		_stood_down = null
	else:
		var made := Hero.new(STAND_IN, Content.hero_class(class_id))
		made.upgrades = main.simulation.party.upgrades
		heroes[at] = made
	if main.world.character(STAND_IN) != null:
		main.world._remove(STAND_IN)


## The party a few steps short of the widest room of its stage that it has not stood in, so the
## most torches catch.
func _begin_room(_current: StringName) -> void:
	settle_now()
	var sim: Simulation = main.simulation
	sim.set_auto_push(false)
	_cut_to_depth(sim.expedition.depth, sim.expedition.depth)
	settle_now()
	var rooms: Array[LabyrinthChamber] = sim.labyrinth.level(sim.expedition.depth).chambers
	var widest: LabyrinthChamber = rooms[1]
	for room: LabyrinthChamber in rooms.slice(1):
		if room.rect.size.x > widest.rect.size.x:
			widest = room
	_stand_before(widest.index, ROOM_APPROACH)


## The party a few steps short of the first room of a stage near the surface that holds
## monsters: it clears the room, and is held a step outside it until the room has refilled.
func _begin_refill(_current: StringName) -> void:
	settle_now()
	var sim: Simulation = main.simulation
	sim.set_auto_push(false)
	_cut_to_depth(REFILL_STAGE, REFILL_STAGE)
	settle_now()
	_refill_room = 1
	while (
		_refill_room < sim.labyrinth.level(REFILL_STAGE).chambers.size() - 2
		and not sim.expedition.is_populated(REFILL_STAGE, _refill_room)
	):
		_refill_room += 1
	_room_lit = false
	_held_at = -1.0
	_stand_before(_refill_room, ROOM_APPROACH)


## A side path: the party a few steps short of one, able to open its gate, or, for the sealed
## gate's moment, with the heroes who would learn its microskill back at level 1.
func _begin_gate(current: StringName) -> void:
	settle_now()
	var sim: Simulation = main.simulation
	var sealed: bool = current == &"gate_sealed"
	for depth: int in range(GATE_DEPTH, QUEST_SEARCH + 1):
		var paths: Array[SidePath] = sim.labyrinth.level(depth).side_paths
		for index: int in paths.size():
			var gate: GateDef = Content.gate(paths[index].gate)
			var full: bool = SidePathRules.is_full(sim.expedition, depth, index)
			if not full or (sealed and gate.id == SOON_OPENED):
				continue
			for hero: Hero in sim.party.heroes:
				var learns: bool = hero.def().microskills.has(gate.microskill)
				_set_level(hero, 1 if sealed and learns else GATE_LEVEL)
			sim.set_auto_push(false)
			_cut_to_depth(depth, depth)
			settle_now()
			var line: StageCourse = PartyPlaces.course(sim.expedition)
			sim.expedition.x = clampf(paths[index].at - GATE_APPROACH, line.start, line.end)
			sim.expedition.facing = 1
			return


## The side path moments are over: the heroes sent back to level 1 are the others' level again.
func end_gates() -> void:
	settle_now()
	for hero: Hero in main.simulation.party.heroes:
		_set_level(hero, QUEST_LEVEL)


## True while moment [param current] waits for the party to walk to a side path, to its gate or
## on to its cache: the fights on the way are ended at once, and the walk is hurried.
func walks_to_a_gate(current: StringName) -> bool:
	if current not in [&"gate_opened", &"cache_opened", &"gate_sealed"]:
		return false
	var expedition: Expedition = main.simulation.expedition
	if (
		expedition.state == Expedition.State.FIGHTING
		or expedition.state == Expedition.State.RESTING
	):
		settle_now()
	return expedition.state == Expedition.State.TRAVELLING


## The shop's window, gold for a few ranks, and the first row bought: Sharp Blades' fifth rank,
## so the card bursts and a banner drops in.
func _begin_shop(_current: StringName) -> void:
	settle_now()
	var sim: Simulation = main.simulation
	sim.party.gold = SHOP_GOLD
	sim.upgrades.set_rank(SHOP_UPGRADE, SHOP_RANK - 1)
	var bones: StringName = Content.upgrade(SHOP_UPGRADE).resource
	sim.party.set_resource(bones, sim.upgrades.resource_cost(SHOP_UPGRADE))
	main.hud.shop.set_page(ShopWindow.Page.UPGRADES)
	main.hud.shop.open()
	main.hud.shop.buy_row(0)


## The Camp window on its Heroes tab: the four going down, and who waits at camp.
func _begin_camp_heroes(_current: StringName) -> void:
	settle_now()
	main.hud.shop.set_page(ShopWindow.Page.HEROES)
	main.hud.shop.open()


func _begin_area_map(_current: StringName) -> void:
	settle_now()
	main.simulation.expedition.travel.open[NEW_AREA] = true
	main.hud.area_map.open()
	main.hud.area_map.choose(NEW_AREA)


func _begin_journey(_current: StringName) -> void:
	settle_now()
	_map_on_the_way = false
	main.simulation.expedition.travel.open[NEW_AREA] = true  # on its own too, after skip_to
	main.hud.area_map.open()
	main.hud.area_map.choose(NEW_AREA)
	main.hud.area_map.go()


func _begin_four_areas(_current: StringName) -> void:
	settle_now()
	main.simulation.set_auto_push(false)
	for hero: Hero in main.simulation.party.heroes:
		_set_level(hero, AREA_LEVEL)
	_area_turn = -1
	_areas_seen.clear()


## The knight at TREE_LEVEL in a fight, holding its first path down to tier 3, that path one XP
## short of the rank that opens its capstone, and two points to spend: one for a tier-1 node of
## another path, one for the capstone once the fight is won.
func _begin_talent_tree(_current: StringName) -> void:
	settle_now()
	cut_to_fight()
	var knight: Hero = main.simulation.party.heroes[0]
	_set_level(knight, TREE_LEVEL)
	var tree: TalentTreeDef = Content.talent_tree(knight.class_id)
	var held: Array[StringName] = tree.path(TREE_PATH).nodes.slice(0, 2)
	held.append(tree.path(TREE_PATH).nodes[3])
	knight.set_talents(held)
	for path: int in TalentTreeDef.PATH_COUNT:
		knight.ranks.set_xp(path, tree.rank_xp[tree.tier_ranks[1] - 1])  # tier 2 open
	knight.ranks.set_xp(TREE_PATH, tree.rank_xp[TREE_RANK - 1] - 1)
	main.hud.hero_windows.open(knight.id, HeroWindow.Page.TALENTS)
	_tree_clicks = 0
	_ranked_at = -1.0
	_mastered = false


## The report after time away, as a window over the game.
func _begin_away_report(_current: StringName) -> void:
	settle_now()
	main.away_window = main.ui.show_away(_away_report(), main.simulation.party)


# --- How each moment is seen --------------------------------------------------


func _watch_travelling(event: SimEvent) -> void:
	var expedition: Expedition = main.simulation.expedition
	if event == null and expedition.state == Expedition.State.TRAVELLING:
		if expedition.chamber() == null:
			_seen = true


func _watch_chat_bubble(event: SimEvent) -> void:
	var walking: bool = main.simulation.expedition.state == Expedition.State.TRAVELLING
	if event != null or not walking:
		return
	if main.ui.bubbles.line_of(_front()) == "":
		_say_ahead()  # a fight or a stage's crossing took the first away: the walk says it again
	else:
		_seen = true


func _watch_crit(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.HIT and event.flag:
		_seen = true


func _watch_heal(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.HEALED and event.amount > 0:
		_seen = true


## Seen once the camp is up.
func _watch_resting(event: SimEvent) -> void:
	if event == null and main.simulation.expedition.state == Expedition.State.RESTING:
		_seen = main.world.camp.setup_share() >= 1.0


## Seen once the fallen hero has risen with the camp up and sits by the fire.
func _watch_camp_rise(event: SimEvent) -> void:
	var world: World = main.world
	if event != null or main.simulation.expedition.state != Expedition.State.RESTING:
		return
	if world.fallen_party.is_standing(FALLS) and world.camp.setup_share() >= 1.0:
		_rose = true
	var sprite: CharacterSprite = world.character(FALLS)
	_seen = _rose and sprite != null and sprite.shown_sit() >= 1.0


func _watch_climb(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.DEPTH_CHANGED:
		var wanted: int = CLIMB_DEPTH + (1 if _moment == &"climb_down" else 0)
		if event.amount == wanted:
			_seen = true


func _watch_band(event: SimEvent) -> void:
	var expedition: Expedition = main.simulation.expedition
	if (
		event == null
		and expedition.state == Expedition.State.FIGHTING
		and expedition.battle != null
		and expedition.place == BAND_AREAS[_moment]
	):
		_seen = true


func _watch_guardian(event: SimEvent) -> void:
	var guardian: Combatant = GuardianSpacing.fighting_guardian(main.simulation)
	if event == null and guardian != null:
		_seen = true
		if _since >= GUARDIAN_WATCH:
			guardian.health = mini(guardian.health, 1)  # it falls, for its banner


func _watch_class(event: SimEvent) -> void:
	if event == null or event.kind != SimEvent.Kind.ABILITY_USED:
		return
	var ability: AbilityDef = Content.ability(event.ability_id)
	var hero: Hero = main.simulation.party.hero(event.source_id)
	if ability == null or hero == null or not main.world.may_animate(event):
		return
	if hero.class_id == Showcase.CLASS_MOMENTS[_moment]:
		_moves_used[ability.move] = true
		_actions_used = _actions_used or ability.is_action()
		if _actions_used and _moves_used.size() >= CLASS_MOVES_SEEN:
			_seen = true


## The Ranger's moment: seen once each of [constant BEASTS] has arrived and struck.
func _watch_beasts(event: SimEvent) -> void:
	var battle: Battle = main.simulation.expedition.battle
	if event == null or battle == null or not main.world.may_animate(event):
		return
	if event.kind == SimEvent.Kind.SUMMONED:
		var summon: Combatant = battle.combatant(event.target_id)
		if summon != null:
			_beasts_came[summon.id] = summon.def_id
	elif event.kind == SimEvent.Kind.HIT and _beasts_came.has(event.source_id):
		_beasts_struck[_beasts_came[event.source_id]] = true
	_seen = _beasts_struck.size() == BEASTS.size()


func _watch_statuses(event: SimEvent) -> void:
	if event != null:
		return
	var seen: Dictionary[int, bool] = {}
	var marks: StatusMarks = main.effects.ability_effects.marks
	for id: int in marks.book.fighters():
		for kind: int in marks.shown(id):
			seen[kind] = true
	if seen.size() == AbilityEffect.Status.size():
		_seen = true


func _watch_stable(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.STABLE_DEPTH_REACHED:
		_seen = true


func _watch_room(event: SimEvent) -> void:
	if event == null and main.world.ambience.rooms.flares() > 0:
		_seen = true


func _watch_refill(event: SimEvent) -> void:
	var rooms: AmbienceRooms = main.world.ambience.rooms
	if event != null or main.world.shown_stage() != REFILL_STAGE:
		return
	if rooms.is_lit(_refill_room):
		_room_lit = true
	elif _room_lit:
		_seen = true
	var run: Expedition = main.simulation.expedition
	if _room_lit and AmbienceRooms.room_of(run, REFILL_STAGE) != _refill_room:
		# Out of the room: the party marks time there, so the room is in view as it goes black.
		if _held_at < 0.0:
			_held_at = run.x
		run.x = _held_at


## A quest's work, once begun, is left [constant QUEST_WORK_LEFT] seconds to run, so the pass
## shows its end without waiting out the whole of it.
func _hurry_work() -> void:
	var run: Expedition = main.simulation.expedition
	var left: int = Combatant.seconds_to_ticks(QUEST_WORK_LEFT)
	run._work_start -= maxi(run._work_ticks - left, 0)


func _watch_quest_done(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.QUEST_DONE:
		_seen = true


## Seen when the quest is done after two or more worked it, each at its spot, a "QUEST!" having
## popped over each. The work is hurried only once they all stand there, so the last to walk round
## the prop is seen at it.
func _watch_both_mend(event: SimEvent) -> void:
	if event == null and main.effects.quest_effects.callouts_shown() > 0:
		for node: Node2D in main.world.fx.nodes(QuestEffects.CALLOUT_BUDGET):
			_called_out[(node as FxText).follow_id] = true
	if _both_at_work:
		if _called_out.size() >= 2:
			_watch_quest_done(event)
		return
	var stage: QuestStage = main.world.quest_stage
	var workers: Array[int] = stage.workers()
	if workers.size() < 2:
		return
	for id: int in workers:
		var sprite: CharacterSprite = main.world.character(id)
		var spot: Vector2 = stage.goal_for(id, Vector2.INF)
		if sprite == null or sprite.position.distance_to(spot) > QuestProps.ARRIVED:
			return
	_both_at_work = true
	_hurry_work()


func _watch_learned(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.MICROSKILL_LEARNED:
		_seen = true


func _watch_missed(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.QUEST_MISSED and not event.flag:
		_seen = true


func _watch_sprung(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.QUEST_MISSED and event.flag:
		_seen = true


func _watch_shop(event: SimEvent) -> void:
	if event == null or event.kind != SimEvent.Kind.UPGRADE_BOUGHT:
		return
	if main.hud.shop.is_open() and event.amount == SHOP_RANK:
		_seen = true


func _watch_camp_heroes(event: SimEvent) -> void:
	var shop: ShopWindow = main.hud.shop
	if event == null and shop.is_open() and shop.page() == ShopWindow.Page.HEROES:
		_seen = true


func _watch_area_map(event: SimEvent) -> void:
	if event == null and main.hud.area_map.is_open():
		_seen = true


## On the way, the map shows where to and how long; the arrival is the moment.
func _watch_journey(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.AREA_CHANGED:
		_seen = true
	var journeying: bool = main.simulation.expedition.state == Expedition.State.JOURNEYING
	if event == null and journeying and not _map_on_the_way:
		_map_on_the_way = true
		main.hud.area_map.open()


func _watch_four_areas(event: SimEvent) -> void:
	if event == null:
		_show_areas()


## Seen once the capstone was taken, it burst (a burst after its click, not Whirlwind's) and its
## "masters" banner shows or waits its turn.
func _watch_talent_tree(event: SimEvent) -> void:
	var knight: Hero = main.simulation.party.heroes[0]
	var tree: TalentTreeDef = Content.talent_tree(knight.class_id)
	var capstone: StringName = tree.path(TREE_PATH).nodes[TalentTreeDef.PATH_LENGTH - 1]
	if event == null:
		_click_through_tree()
		var moment: UiMoment = main.ui.moment
		var headline: String = (
			"%s masters %s" % [knight.def().display_name, tree.path(TREE_PATH).display_name]
		)
		if _mastered and moment.bursts_seen() > _bursts_before and moment.holds(headline):
			_seen = true
		return
	if event.source_id != knight.id:
		return
	var path_ranked: bool = event.kind == SimEvent.Kind.PATH_RANKED and event.target_id == TREE_PATH
	if path_ranked and event.amount == TREE_RANK:
		_ranked_at = _moment_time
	if event.kind == SimEvent.Kind.TALENT_TAKEN and event.ability_id == capstone:
		_mastered = true


func _watch_away_report(event: SimEvent) -> void:
	if event == null and is_instance_valid(main.away_window) and main.away_window.is_open():
		_seen = true


# --- Cuts ----------------------------------------------------------------------


## The front hero says [constant BUBBLE_LINE].
func _say_ahead() -> void:
	main.world.say(_front(), BUBBLE_LINE, BUBBLE_SECONDS)


func _front() -> int:
	return main.simulation.party.heroes[0].id


## Ends any fight and rest at once, stepping the simulation (the world snaps to the result).
func settle_now() -> void:
	var sim: Simulation = main.simulation
	for i: int in CUT_TICKS:
		var expedition: Expedition = sim.expedition
		if expedition.state == Expedition.State.FIGHTING and expedition.battle != null:
			for monster: Combatant in expedition.battle.monsters:
				if monster.is_alive():
					monster.health = 1
		elif expedition.state == Expedition.State.RESTING:
			for hero: Hero in sim.party.heroes:
				hero.health = hero.max_health()
		else:
			return
		sim.step()


## Stands the party at the arrival point of [param depth], heading for [param target].
func _cut_to_depth(depth: int, target: int) -> void:
	var sim: Simulation = main.simulation
	var expedition: Expedition = sim.expedition
	var deepest: int = maxi(expedition.deepest_depth, depth)
	Arrival.from_save(expedition, sim.tick, depth, deepest, target, false)
	for hero: Hero in sim.party.heroes:
		hero.health = hero.max_health()
	# More ticks at once than the world animates: it puts everything in place.
	for i: int in World.STALL_TICKS + 1:
		sim.step()


## Steps the simulation until the party is in a fight.
func cut_to_fight() -> void:
	var sim: Simulation = main.simulation
	for i: int in CUT_TICKS:
		if sim.expedition.state == Expedition.State.FIGHTING:
			return
		sim.step()


## Steps the simulation (ending any fight on the way at once) until the party is a few tiles of
## course short of the way on from its stage, or leaving by it.
func _cut_to_way_on() -> void:
	var sim: Simulation = main.simulation
	for i: int in CUT_TICKS:
		var expedition: Expedition = sim.expedition
		if expedition.state == Expedition.State.CLIMBING:
			return
		if expedition.state == Expedition.State.TRAVELLING:
			var way_on: float = PartyPlaces.course(expedition).exit
			if absf(expedition.x - way_on) <= WAY_ON_APPROACH:
				return
		settle_now()
		sim.step()


## Puts the party a step outside the chamber of the guardian holding its stage's way on, walking
## in.
func _cut_to_guardian() -> void:
	var line: StageCourse = PartyPlaces.course(main.simulation.expedition)
	_stand_before(ChamberRules.way_on_room(line), GUARDIAN_APPROACH)


## Cuts to the first depth from QUEST_DEPTH holding [param quest] in a chamber (one walked into
## along its floor if there is one), and puts the party a few tiles of course before that
## chamber, walking in.
func _cut_to_quest(quest: StringName) -> void:
	var sim: Simulation = main.simulation
	# A room walked into along its floor first: the party stops in it, in sight of the work.
	for along_floor: bool in [true, false]:
		for depth: int in range(QUEST_DEPTH, QUEST_SEARCH + 1):
			var level: LabyrinthLevel = sim.labyrinth.level(depth)
			var found: LabyrinthChamber = null
			for room: LabyrinthChamber in level.chambers:
				var line: StageCourse = level.course
				var by_ladder: bool = line.on_ladder(line.stretch_of(room.index).x - 1.0)
				if (
					sim.expedition.quest_in(depth, room.index) == quest
					and not (along_floor and by_ladder)
				):
					found = room
					break
			if found == null:
				continue
			sim.set_auto_push(false)
			_cut_to_depth(depth, depth)
			settle_now()
			if sim.expedition.quest_in(depth, found.index) != quest:
				continue
			_stand_before(found.index, QUEST_APPROACH)
			return


## Stands the party [param back] tiles of course before chamber [param index] of its stage,
## nearer if that would be inside another chamber, travelling on along the course: it walks in
## from the side the course comes from, off a tunnel or a ladder.
func _stand_before(index: int, back: float) -> void:
	var expedition: Expedition = main.simulation.expedition
	var line: StageCourse = PartyPlaces.course(expedition)
	var first: float = line.stretch_of(index).x
	var gap: float = back
	while gap > 0.1 and line.chamber_at(first - gap) not in [-1, index]:
		gap -= 0.5
	expedition.x = maxf(first - maxf(gap, 0.1), line.start)
	expedition.facing = 1


## The four areas' moment: each area in turn for AREA_SECONDS, cut to its first stage; seen once
## the party has stood in all four.
func _show_areas() -> void:
	var ids: Array[StringName] = Content.area_ids()
	var turn: int = floori(_moment_time / AREA_SECONDS)
	if turn >= ids.size():
		if _areas_seen.size() == ids.size():
			_seen = true
		return
	if turn != _area_turn:
		_area_turn = turn
		_cut_to_area(ids[turn])
		_cut_to_depth(1, 1)
	var expedition: Expedition = main.simulation.expedition
	if expedition.state != Expedition.State.JOURNEYING:
		_areas_seen[expedition.place] = true


## Sends the party to area [param id] and steps the simulation (ending fights and rests on the way)
## until it has arrived; the world shows the arrival as it would after a long frame.
func _cut_to_area(id: StringName) -> void:
	var sim: Simulation = main.simulation
	if sim.expedition.place == id and sim.expedition.state != Expedition.State.JOURNEYING:
		return
	sim.expedition.travel.open[id] = true
	sim.set_destination(id, 1)
	for i: int in CUT_TICKS:
		settle_now()
		sim.step()
		var there: bool = sim.expedition.place == id
		if there and sim.expedition.state != Expedition.State.JOURNEYING:
			return


## The tree's moment, step by step on the knight's Talents tab: at once, a click on the
## Berserker's tier-1 node; TREE_STEP seconds later the fight's monsters weaken, so it is won and
## the first path ranks up; TREE_STEP seconds after that, a click on that path's capstone.
func _click_through_tree() -> void:
	var knight_id: int = main.simulation.party.heroes[0].id
	var tab: HeroTalentsTab = main.hud.hero_windows.window_of(knight_id).talents
	var tree: TalentTreeDef = Content.talent_tree(main.simulation.party.heroes[0].class_id)
	if _tree_clicks == 0:
		tab.press_node(tree.path(1).nodes[0])
		_tree_clicks = 1
	var battle: Battle = main.simulation.expedition.battle
	if _ranked_at < 0.0 and _moment_time >= TREE_STEP and battle != null:
		for monster: Combatant in battle.monsters:
			if monster.is_alive():
				monster.health = 1
	if _tree_clicks == 1 and _ranked_at >= 0.0 and _moment_time >= _ranked_at + TREE_STEP:
		_bursts_before = main.ui.moment.bursts_seen()  # the capstone's own burst comes after
		tab.press_node(tree.path(TREE_PATH).nodes[TalentTreeDef.PATH_LENGTH - 1])
		_tree_clicks = 2


## An evening's time away to tell of: gold, levels, a guardian, a quest, a microskill.
func _away_report() -> AwayReport:
	var report := AwayReport.new()
	var e: Expedition = main.simulation.expedition
	report.seconds = 3.0 * 3600.0 + 25.0 * 60.0
	report.gold_gained = 12_480
	report.area_before = e.place
	report.area_after = e.place
	report.depth_before = maxi(e.depth - 2, 1)
	report.depth_after = e.depth
	report.kills = 1_342
	report.wipes = 2
	report.guardians_slain = 1
	report.deepest_guardian = e.guardian_of(Expedition.GUARDIAN_EVERY)
	report.quests_done = 3
	for hero: Hero in main.simulation.party.heroes:
		report.levels_gained[hero.id] = 2
	return report


func _set_level(hero: Hero, level: int) -> void:
	hero.level = level
	hero.xp = Hero.xp_for_level(level)
	hero.health = hero.max_health()
