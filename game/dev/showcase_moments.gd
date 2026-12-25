class_name ShowcaseMoments
extends RefCounted
## How each of the [Showcase]'s moments begins and how it is known to have been seen, as its row
## in [constant Showcase.ROWS] names them (&"x" in the row calls [code]_begin_x[/code] or
## [code]_watch_x[/code] here, or in [ShowcaseClassMoments] where that has it), and the cuts they
## make: stepping the simulation to a fight, a depth, an area, the way on or a quest at once. A
## cut that places the party gives it a distance along its stage's course and the way it travels
## along it, never a world column. The showcase hands it its [Main].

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
	&"quest_grand": &"locked_chest",
	&"two_clerics": &"hurt_wanderer",
	&"quest_missed": &"locked_chest",
	&"tripwire_sprung": &"tripwire",
	&"microskill_learned": &"rune_stone",
}
const QUEST_DEPTH: int = 2
## The level of the heroes in the quest moments (each has then learned its skill), and the
## deepest depth searched for a quest.
const QUEST_LEVEL: int = 6
const QUEST_SEARCH: int = 40
## Seconds of a quest's work the showcase lets run once the work begins.
const QUEST_WORK_LEFT: float = 4.0
## The moments in which every hero can do every quest; in the others the rogue cannot.
const QUESTS_DONE: Array[StringName] = [
	&"quest_chest", &"quest_door", &"quest_stone", &"quest_wire", &"quest_grand", &"two_clerics"
]
## The most visits looked ahead for a grand quest: one in some thousand is a grand chest.
const GRAND_VISITS: int = 40000
## The rogue's id, and the level it learns its microskill at.
const ROGUE: int = 2
## The hero that falls in the camp moment's fight (the mage) and gets up at the camp.
const FALLS: int = 3
const FIRST_SKILL_LEVEL: int = 2
## How many tiles of course before a quest's chamber the party is put, at most: the find comes
## at once, and the whole walk in is seen.
const QUEST_APPROACH: float = 0.1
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
## The map closes on a journey with this many ticks of it left.
const MAP_UNTIL_TICKS: int = 80
## The gold the shop moment gives the party, enough for a few ranks.
const SHOP_GOLD: int = 300
## The upgrade the shop moment buys, and the rank it reaches, a milestone with a banner.
const SHOP_UPGRADE: StringName = &"sharp_blades"
const SHOP_RANK: int = 5
## The glow's moment: the made-up Deepglow figure, the heroes' level and the stage of the fight,
## the knight it stands beside and how many pixels behind it.
const GLOW_FIGURE: String = "res://assets/sprites/dev/deepglow_figure.png"
const GLOW_LEVEL: int = 14
const GLOW_STAGE: int = 2
const GLOW_KNIGHT: int = 1
const GLOW_BEHIND: float = 12.0

## The later effects' moment: the Knight and the ability it uses, the augments it holds (a hit
## that lands later, a patch), and the monsters its fight needs and how many times their health
## they are given, so the patch lands on both.
const LATER_HERO: int = 1
const LATER: StringName = &"cinder_cleave"
const LATER_AUGMENTS: Array[StringName] = [&"backswing", &"scorched_floor"]
const LATER_MONSTERS: int = 2
const LATER_TOUGHER: int = 20

## The seconds the four wear their colourways at least, before they are taken off.
const COLOURWAYS_WORN: float = 4.0
## The Looks moment: the colourway the first hero tries on, and the seconds into the moment it is
## pointed at, armed and bought.
const LOOKS_COLOURWAY: StringName = &"knight_verdigris"
const LOOKS_DUE: Array[float] = [0.4, 1.4, 2.4]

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
## The camp moment: true once the fallen hero has been seen rising with the camp up.
var _rose: bool = false
## The four areas' moment: the area being shown (an index into the areas), and those seen.
var _area_turn: int = -1
var _areas_seen: Dictionary[StringName, bool] = {}
## The class moments, which begin and are watched there.
var _classes := ShowcaseClassMoments.new()
## The two clerics' moment: true once both stand at their spots (and the work was hurried), and
## the heroes a "QUEST!" has been seen over.
var _both_at_work: bool = false
var _called_out: Dictionary[int, bool] = {}
## The glow's moment: the made-up figure while it stands in the world, else null.
var _figure: CharacterSprite
## The later effects' moment: the battle its hero was given the made-up ability in, else null.
var _later_battle: Battle
## The colourways' moment: what each class was put in (a colourway, and a hat in [member _hats]),
## and the heroes seen using an ability.
var _dressed: Dictionary[StringName, StringName] = {}
var _hats: Dictionary[StringName, StringName] = {}
var _used: Dictionary[int, bool] = {}
## The Looks moment: the hero whose page shows, and how far its steps have gone.
var _looks_hero: int = -1
var _looks_step: int = 0


## Begins moment [param current] as its row's [param how] says (&"" for nothing to do).
func begin(how: StringName, current: StringName) -> void:
	_moment = current
	_classes.clear()
	if how == &"":
		return
	var named: String = "_begin_%s" % how
	if _classes.has_method(named):
		_classes.call(named, self, current)
	else:
		call(named, current)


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
	var named: String = "_watch_%s" % how
	if _classes.has_method(named):
		_classes.seen = false
		_classes.call(named, self, current, event)
		_seen = _classes.seen
	else:
		call(named, event)
	return _seen


# --- How each moment begins ---------------------------------------------------


func _begin_level_up(_current: StringName) -> void:
	# The front hero is one XP short of its next level: the next kill pays for it.
	var hero: Hero = main.simulation.party.heroes[0]
	hero.xp = Hero.xp_for_level(hero.level + 1) - 1


func _begin_camp_rise(_current: StringName) -> void:
	_rose = false


func _begin_climb_down(_current: StringName) -> void:
	settle_now()
	cut_to_depth(CLIMB_DEPTH, CLIMB_DEPTH + 1)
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
	cut_to_depth(BAND_STAGE, BAND_STAGE)
	cut_to_fight()


func _begin_guardian(_current: StringName) -> void:
	settle_now()
	_cut_to_area(AreaTravel.first_area())
	for hero: Hero in main.simulation.party.heroes:
		_set_level(hero, GUARDIAN_LEVEL)
	cut_to_depth(GUARDIAN_DEPTH, GUARDIAN_DEPTH + 1)
	_cut_to_guardian()


func _begin_quest(current: StringName) -> void:
	var sim: Simulation = main.simulation
	_both_at_work = false
	_called_out.clear()
	settle_now()
	_classes.stand_up(main, &"cleric" if current == &"two_clerics" else &"")
	for hero: Hero in sim.party.heroes:
		_set_level(hero, QUEST_LEVEL)
	var rogue: Hero = sim.party.hero(ROGUE)
	# No starting class has a natural eye for traps: the rogue is given it to disarm one.
	rogue.skill = &"trapspotter" if current == &"quest_wire" else rogue.def().natural_skill()
	if current not in QUESTS_DONE:
		# Nobody else picks locks: at level 1, neither does the rogue.
		_set_level(rogue, 1)
	if current == &"microskill_learned":
		# One XP short of level 2, and Lockpicker: the rune stone's XP pays for it.
		rogue.xp = Hero.xp_for_level(FIRST_SKILL_LEVEL) - 1
	_cut_to_quest(QUEST_OF[current])


## The party a few steps short of the widest room of its stage that it has not stood in, so the
## most torches catch.
func _begin_room(_current: StringName) -> void:
	settle_now()
	var sim: Simulation = main.simulation
	sim.set_auto_push(false)
	cut_to_depth(sim.expedition.depth, sim.expedition.depth)
	settle_now()
	var rooms: Array[LabyrinthChamber] = sim.labyrinth.level(sim.expedition.depth).chambers
	var widest: LabyrinthChamber = rooms[1]
	for room: LabyrinthChamber in rooms.slice(1):
		if room.rect.size.x > widest.rect.size.x:
			widest = room
	stand_before(widest.index, ROOM_APPROACH)


## The party a few steps short of the first room of a stage near the surface that holds
## monsters: it clears the room, and is held a step outside it until the room has refilled.
func _begin_refill(_current: StringName) -> void:
	settle_now()
	var sim: Simulation = main.simulation
	sim.set_auto_push(false)
	cut_to_depth(REFILL_STAGE, REFILL_STAGE)
	settle_now()
	_refill_room = 1
	while (
		_refill_room < sim.labyrinth.level(REFILL_STAGE).chambers.size() - 2
		and not sim.expedition.chambers.is_populated(REFILL_STAGE, _refill_room)
	):
		_refill_room += 1
	_room_lit = false
	_held_at = -1.0
	stand_before(_refill_room, ROOM_APPROACH)


## A side path: the party a few steps short of one, able to open its gate (the rogue if nobody
## else is), or, for the sealed gate's moment, those who would learn its skill at level 1.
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
			var held: bool = false
			for hero: Hero in sim.party.heroes:
				hero.skill = hero.def().natural_skill()
				var learns: bool = hero.skill == gate.microskill
				held = held or learns
				_set_level(hero, 1 if sealed and learns else GATE_LEVEL)
			if not held and not sealed:
				sim.set_skill(ROGUE, gate.microskill)
			sim.set_auto_push(false)
			cut_to_depth(depth, depth)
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


## The Knight's window on its Looks page, the party holding a colourway's price.
func _begin_looks(_current: StringName) -> void:
	settle_now()
	var sim: Simulation = main.simulation
	_looks_hero = -1
	_looks_step = 0
	for hero: Hero in sim.party.heroes:
		if sim.wardrobe.fits(hero.class_id, LOOKS_COLOURWAY):
			_looks_hero = hero.id
	if _looks_hero < 0:
		return
	sim.party.gold = maxi(sim.party.gold, Content.cosmetic(LOOKS_COLOURWAY).price)
	main.hud.hero_windows.open(_looks_hero, HeroWindow.Page.LOOKS)


## The Looks moment's page, or null.
func looks_page() -> HeroLooksPage:
	var shown: HeroWindow = main.hud.hero_windows.window_of(_looks_hero)
	return shown.looks_page if shown != null else null


## Takes the colourway off and closes the window.
func end_looks() -> void:
	var hero: Hero = main.simulation.party.hero(_looks_hero)
	if hero != null:
		main.simulation.wardrobe.take_off(hero.class_id, LOOKS_COLOURWAY)
	main.hud.hero_windows.close_all()
	_looks_hero = -1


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


## A fight in the dark with the made-up Deepglow figure standing behind the knight.
func _begin_glow(_current: StringName) -> void:
	end_glow()
	settle_now()
	_cut_to_area(AreaTravel.first_area())
	for hero: Hero in main.simulation.party.heroes:
		_set_level(hero, GLOW_LEVEL)
		if hero.class_id == &"mage":  # its spells: its four abilities
			hero.set_talents(hero.def().abilities.slice(1))
	cut_to_depth(GLOW_STAGE, GLOW_STAGE)
	cut_to_fight()
	_figure = CharacterSprite.create(GLOW_FIGURE)
	main.world.get_node("Characters").add_child(_figure)
	_place_figure()


## Takes the made-up figure out of the world, and the mage's spells for the moment.
func end_glow() -> void:
	for hero: Hero in main.simulation.party.heroes:
		if hero.class_id == &"mage":
			hero.set_talents([])
	if _figure == null:
		return
	_figure.get_parent().remove_child(_figure)
	_figure.queue_free()
	_figure = null


## A fight of at least two monsters, in which the Knight, holding Cinder Cleave's Backswing and
## Scorched Floor from before the fight, uses it: a patch burns the floor and a hit lands later.
func _begin_later(_current: StringName) -> void:
	settle_now()
	var hero: Hero = main.simulation.party.hero(LATER_HERO)
	if hero != null:
		var held: Array[StringName] = []
		for augment: StringName in LATER_AUGMENTS:
			held.append(AbilityTree.node_of(LATER, augment))
		hero.set_talents(held)
	cut_to_fight()
	_later_battle = null


## A fight in which each of the four wears the first colourway that fits its class and a hat of
## its own, holding its class's abilities.
func _begin_colourways(_current: StringName) -> void:
	settle_now()
	var sim: Simulation = main.simulation
	_dressed.clear()
	_used.clear()
	var hats: Array[StringName] = HeroHat.ids()
	for hero: Hero in sim.party.heroes:
		_set_level(hero, GLOW_LEVEL)
		hero.set_talents(hero.def().abilities.slice(1))
		for id: StringName in Content.cosmetic_ids():
			var def: CosmeticDef = Content.cosmetic(id)
			if def.kind != CosmeticDef.Kind.COLOURWAY or not def.fits(hero.class_id):
				continue
			if not sim.wardrobe.owns(id):
				sim.party.gold += def.price
				sim.wardrobe.buy(id)
			sim.wardrobe.wear(hero.class_id, id)
			_dressed[hero.class_id] = id
			break
		var hat: StringName = hats[sim.party.heroes.find(hero) % hats.size()]
		sim.party.gold += 0 if sim.wardrobe.owns(hat) else Content.cosmetic(hat).price
		sim.wardrobe.buy(hat)
		sim.wardrobe.wear(hero.class_id, hat)
		_hats[hero.class_id] = hat
	cut_to_fight()


## Takes the colourways and hats off, if still worn, and the abilities back.
func end_colourways() -> void:
	for class_id: StringName in _dressed:
		main.simulation.wardrobe.take_off(class_id, _dressed[class_id])
	for class_id: StringName in _hats:
		main.simulation.wardrobe.take_off(class_id, _hats[class_id])
	_dressed.clear()
	_hats.clear()
	for hero: Hero in main.simulation.party.heroes:
		hero.set_talents([])


## Takes the Knight's augments back.
func end_later_effects() -> void:
	var hero: Hero = main.simulation.party.hero(LATER_HERO)
	if hero != null:
		hero.set_talents([])
	_later_battle = null


## The report after time away, as a window over the game.
func _begin_away_report(_current: StringName) -> void:
	settle_now()
	main.away_window = main.ui.show_away(_away_report(), main.simulation.party, main.looks)


# --- How each moment is seen --------------------------------------------------


func _watch_travelling(event: SimEvent) -> void:
	var expedition: Expedition = main.simulation.expedition
	if event == null and expedition.state == Expedition.State.TRAVELLING:
		if expedition.chamber() == null:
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
	_seen = _rose and sprite != null and sprite.seat.shown() >= 1.0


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
	run.work.hurry(left)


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
		var props: QuestProps = main.world.quest_props
		_seen = props.reveal.mark_at(props.party_chamber()) != null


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


## The page's steps as the moment goes on: the colourway tried on, armed, then bought and worn,
## which is the moment seen.
func _watch_looks(event: SimEvent) -> void:
	if event != null:
		_seen = _seen or event.kind == SimEvent.Kind.COSMETIC_WORN
		return
	var page: HeroLooksPage = looks_page()
	if page == null:
		return
	if _looks_step >= LOOKS_DUE.size() or _moment_time < LOOKS_DUE[_looks_step]:
		return
	if _looks_step == 0:
		page.try_on(LOOKS_COLOURWAY)
	else:
		page.press(LOOKS_COLOURWAY)
	_looks_step += 1


func _watch_area_map(event: SimEvent) -> void:
	if event == null and main.hud.area_map.is_open():
		_seen = true


## On the way, the map shows where to and how long, then closes on the passage the party walks;
## the arrival is the moment.
func _watch_journey(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.AREA_CHANGED:
		_seen = true
	var journeying: bool = main.simulation.expedition.state == Expedition.State.JOURNEYING
	if event == null and journeying and not _map_on_the_way:
		_map_on_the_way = true
		main.hud.area_map.open()
	elif event == null and journeying and main.hud.area_map.is_open():
		if main.simulation.expedition.travel.arrive_tick - main.simulation.tick < MAP_UNTIL_TICKS:
			main.hud.area_map.close()


func _watch_four_areas(event: SimEvent) -> void:
	if event == null:
		_show_areas()


## The glow's moment: the figure keeps behind the knight, and is seen once the mage casts.
func _watch_glow(event: SimEvent) -> void:
	_place_figure()
	if event == null or event.kind != SimEvent.Kind.ABILITY_USED:
		return
	var hero: Hero = main.simulation.party.hero(event.source_id)
	_seen = hero != null and hero.class_id == &"mage" and main.world.may_animate(event)


## Stands the made-up figure behind the knight, facing as it does.
func _place_figure() -> void:
	var knight: CharacterSprite = main.world.character(GLOW_KNIGHT)
	if _figure == null or knight == null:
		return
	var facing: int = 1 if (knight.get_node("Mirror") as Node2D).scale.x > 0.0 else -1
	_figure.set_facing(facing)
	_figure.position = knight.position - Vector2(facing * GLOW_BEHIND, 0.0)


## The colourways' moment: seen once every hero has been seen using an ability and they have
## worn their colourways [constant COLOURWAYS_WORN] seconds, when the colourways are taken off.
func _watch_colourways(event: SimEvent) -> void:
	if event != null and event.kind == SimEvent.Kind.ABILITY_USED:
		var hero: Hero = main.simulation.party.hero(event.source_id)
		if hero != null and main.world.may_animate(event):
			_used[hero.id] = true
	if _used.size() < main.simulation.party.heroes.size() or _moment_time < COLOURWAYS_WORN:
		return
	for class_id: StringName in _dressed:
		main.simulation.wardrobe.take_off(class_id, _dressed[class_id])
	_dressed.clear()
	_seen = true


## The later effects' moment: seen once a landing of Scorched Floor is heard while the Knight's
## drawer holds a scorch that lasts as long as the patch.
func _watch_later(event: SimEvent) -> void:
	_give_later()
	if event == null or event.kind != SimEvent.Kind.EFFECT_LANDED or event.ability_id != LATER:
		return
	if event.target_id != _scorch_index() or not main.world.may_animate(event):
		return
	var drawer: ClassDrawer = main.world.class_drawers.drawer(&"knight")
	for act: ClassDrawer.Act in drawer.acts():
		if act.look == &"scorch" and act.source == LATER_HERO and act.end_tick >= 0:
			_seen = true


## The index of Scorched Floor's effect among Cinder Cleave's as the Knight holds it: the last,
## as augments add their effects in the ability's order.
static func _scorch_index() -> int:
	return Content.ability(LATER).augmented(LATER_AUGMENTS).effects.size() - 1


## Makes the Knight's Cinder Cleave ready now, once a fight; a fight of too few monsters, or one
## begun before the Knight held its augments, is ended and the next one taken.
func _give_later() -> void:
	var battle: Battle = main.simulation.expedition.battle
	if battle == null or battle == _later_battle:
		return
	if battle.monsters.size() < LATER_MONSTERS:
		settle_now()
		cut_to_fight()
		return
	var fighter: Combatant = battle.combatant(LATER_HERO)
	if fighter == null or not fighter.is_alive():
		return
	var held: AbilityDef = null
	for ability: AbilityDef in fighter.abilities:
		held = ability if ability.id == LATER else held
	if held == null or held.effects.size() <= _scorch_index():
		settle_now()
		cut_to_fight()
		return
	_later_battle = battle
	for monster: Combatant in battle.monsters:
		monster.max_health *= LATER_TOUGHER
		monster.health = monster.max_health
	fighter.action_ready_tick[LATER] = battle.tick


func _watch_away_report(event: SimEvent) -> void:
	if event == null and is_instance_valid(main.away_window) and main.away_window.is_open():
		_seen = true


# --- Cuts ----------------------------------------------------------------------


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
func cut_to_depth(depth: int, target: int) -> void:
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
	stand_before(ChamberRules.way_on_room(line), GUARDIAN_APPROACH)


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
					sim.expedition.chambers.quest_in(depth, room.index) == quest
					and not (along_floor and by_ladder)
				):
					found = room
					break
			if found == null:
				continue
			sim.set_auto_push(false)
			cut_to_depth(depth, depth)
			settle_now()
			if sim.expedition.chambers.quest_in(depth, found.index) != quest:
				continue
			if _moment == &"quest_grand":
				_bring_grand(depth, found.index, quest)
			stand_before(found.index, QUEST_APPROACH)
			return


## Puts that chamber on its next visit whose quest is [param quest] and grand.
func _bring_grand(depth: int, index: int, quest: StringName) -> void:
	var held: Chambers = main.simulation.expedition.chambers
	var room: ChamberState = held.kept(depth, index)
	held._records[Vector2i(depth, index)] = room
	room.cleared_tick = -1
	room.missed = false
	for visit: int in range(room.visit, room.visit + GRAND_VISITS):
		room.visit = visit
		if held.quest_size(depth, index) == QuestDef.Size.GRAND:
			if held.quest_in(depth, index) == quest:
				return


## Stands the party [param back] tiles of course before chamber [param index] of its stage,
## nearer if that would be inside another chamber, travelling on along the course: it walks in
## from the side the course comes from, off a tunnel or a ladder.
func stand_before(index: int, back: float) -> void:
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
		cut_to_depth(1, 1)
	var expedition: Expedition = main.simulation.expedition
	if expedition.state != Expedition.State.JOURNEYING:
		_areas_seen[expedition.place] = true


## Sends the party to area [param id] and steps the simulation (ending fights and rests on the way)
## until it has arrived, everything there fresh; the world shows it as after a long frame.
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
			sim.expedition.chambers._records.clear()
			sim.expedition._side._opened.clear()
			return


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
	report.deepest_guardian = e.chambers.guardian_of(Expedition.GUARDIAN_EVERY)
	report.quests_done = 3
	for hero: Hero in main.simulation.party.heroes:
		report.levels_gained[hero.id] = 2
	return report


func _set_level(hero: Hero, level: int) -> void:
	hero.level = level
	hero.xp = Hero.xp_for_level(level)
	hero.health = hero.max_health()
