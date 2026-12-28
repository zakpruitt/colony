class_name Showcase
extends Node
## A development scene that plays the loop's moments on demand, one after another, each labelled on
## screen: travel, a hero saying a line in a chat bubble, a crit, a kill, a heal, a level up, a rest
## at its camp, a hero who fell in a won fight getting up at the camp, going on a stage and back
## (the crossing), a wipe and the revival, a stage becoming stable, a fight in each other area, a
## guardian's fight, each class's hero using its four, every status on a row of fighters (each
## labelled with its statuses), a made-up Deepglow figure glowing beside the knight while the bard's
## songs land, the four in colourways and hats using abilities and taking them off, the Knight's
## Cinder Cleave burning the floor and swinging back later, quests (each of the five done, two
## clerics mending a wanderer while the others sit and watch, one nobody can do, a tripwire sprung
## and a microskill learned), a dark room lighting as the party walks in (the black leaving it), a
## room behind the party refilling and going black, a side path (its gate being opened, its cache
## opening, and a gate nobody can open), the shop and its Heroes tab, a hero's Looks page (a
## colourway tried on, bought and worn), two heroes in Prism and Neon in a fight
## ([ShowcaseEffects]), two heroes casting their first abilities in ability skins beside two in
## their own ([ShowcaseSkins]), the Knight and the Mage in their skins in a fight
## ([ShowcaseFigures]), the area map with two areas
## open and the rest closed, a journey to the Claypits and the arrival there (with the map open on
## the way), the four areas' looks in turn, the report after time away, and the three pets, each
## following the party to a fight and helping there ([ShowcasePets]), and each guardian's move
## ([ShowcaseGuardians]).
##
## It runs a real [Main] (with no save store) and steers its simulation only through the
## simulation's own classes: hero health, level and XP, a combatant's crit chance, the expedition's
## target depth, stable time and place, and [method Arrival.from_save] to cut to another depth.
## The pictures are the game's own. Everything moves in [method advance], so a test can drive a
## pass.
##
## Run it with [code]godot --path . res://game/dev/showcase.tscn[/code].

## Emitted when a moment starts.
signal moment_started(moment: StringName)
## Emitted once, when the last moment is over.
signal finished

## The moments, in order, one row each: its name, what the label says, the seconds it goes on
## showing once seen, how it begins (&"x" calls [ShowcaseMoments]' _begin_x with its name, or
## [ShowcaseClassMoments]' where that has one; &"effects" is [ShowcaseEffects]', &"skins"
## [ShowcaseSkins]', &"figures" [ShowcaseFigures]', &"pets" [ShowcasePets]', &"champion"
## [ShowcaseChampion]'s and &"guardians" [ShowcaseGuardians]'; &"" for nothing), and how it
## is known to have been seen: an event of that kind, or &"x", which calls _watch_x there.
## Each class's own moment is not here: [method rows] has them all.
const ROWS: Array[Array] = [
	[&"travelling", "TRAVELLING IN A TUNNEL", 1.0, &"", &"travelling"],
	[&"chat_bubble", "A CHAT BUBBLE OVER A WALKING HERO", 1.5, &"chat_bubble", &"chat_bubble"],
	[&"crit", "A FIGHT WITH A CRIT", 1.2, &"", &"crit"],
	[&"monster_death", "A MONSTER DIES: COINS AND XP", 1.2, &"", SimEvent.Kind.GOLD_GAINED],
	[&"heal", "THE CLERIC HEALS", 1.2, &"", &"heal"],
	[&"level_up", "A LEVEL UP", 1.2, &"level_up", SimEvent.Kind.LEVEL_UP],
	[&"resting", "RESTING", 1.5, &"", &"resting"],
	[&"camp_rise", "A HERO FALLS AND RISES AT CAMP", 1.5, &"camp_rise", &"camp_rise"],
	[&"climb_down", "ON TO THE NEXT STAGE", 1.0, &"climb_down", &"climb"],
	[&"climb_up", "BACK A STAGE", 1.0, &"climb_up", &"climb"],
	[&"wipe", "THE PARTY IS WIPED", 1.8, &"wipe", SimEvent.Kind.PARTY_WIPED],
	[&"revival", "THE REVIVAL", 1.5, &"", SimEvent.Kind.PARTY_REVIVED],
	[&"depth_stable", "A STAGE BECOMES STABLE", 1.0, &"depth_stable", &"stable"],
	[&"clay_fight", "A FIGHT IN THE CLAYPITS, FOR CLAY", 1.5, &"band", &"band"],
	[&"stone_fight", "A FIGHT IN THE OLD CRYPT, FOR OLD BONES", 1.5, &"band", &"band"],
	[&"deep_fight", "A FIGHT IN EMBER DEEP, FOR EMBERS", 1.5, &"band", &"band"],
	# The fight, then the guardian falls and its banner shows.
	[&"guardian_fight", "A GUARDIAN HOLDS THE WAY ON", 7.0, &"guardian", &"guardian"],
	[&"ability_trees", "THE TINKER'S TALENTS TAB: A NODE TAKEN", 0.6, &"trees", &"trees"],
	[&"statuses", "EVERY STATUS, ON A ROW OF FIGHTERS", 2.0, &"class", &"statuses"],
	[&"glow", "A DEEPGLOW FIGURE GLOWS BESIDE THE KNIGHT", 0.8, &"glow", &"glow"],
	[&"colourways", "FOUR IN COLOURWAYS AND HATS, TAKEN OFF", 1.5, &"colourways", &"colourways"],
	[&"later_effects", "A PATCH BURNS THE FLOOR, A HIT LANDS LATER", 1.4, &"later", &"later"],
	[&"quest_chest", "A QUEST: THE ROGUE PICKS A LOCK", 1.0, &"quest", &"quest_done"],
	[&"quest_door", "A QUEST: THE KNIGHT FORCES A DOOR", 1.0, &"quest", &"quest_done"],
	[&"quest_stone", "A QUEST: THE BARD READS A RUNE STONE", 1.0, &"quest", &"quest_done"],
	[&"quest_wire", "A QUEST: THE ROGUE DISARMS A TRIPWIRE", 1.0, &"quest", &"quest_done"],
	[&"quest_grand", "A GRAND QUEST: A CHEST IN GOLD LIGHT", 2.6, &"quest", &"quest_done"],
	[&"two_clerics", "TWO CLERICS MEND A WANDERER", 1.0, &"quest", &"both_mend"],
	[&"quest_missed", "A QUEST NOBODY CAN DO", 2.5, &"quest", &"missed"],
	[&"tripwire_sprung", "A TRIPWIRE NOBODY SPOTS", 1.0, &"quest", &"sprung"],
	[&"microskill_learned", "THE ROGUE LEARNS A MICROSKILL", 1.0, &"quest", &"learned"],
	[&"room_lit", "A DARK ROOM LIGHTS AS THE PARTY WALKS IN", 1.5, &"room", &"room"],
	[&"room_black", "A ROOM BEHIND REFILLS AND GOES BLACK", 1.5, &"refill", &"refill"],
	[&"gate_opened", "A SIDE PATH: ITS GATE IS OPENED", 0.5, &"gate", SimEvent.Kind.GATE_OPENED],
	[&"cache_opened", "THE CACHE AT ITS END", 1.5, &"", SimEvent.Kind.CACHE_OPENED],
	[&"gate_sealed", "A GATE NOBODY CAN OPEN", 2.0, &"gate", SimEvent.Kind.GATE_SEALED],
	[&"shop", "THE CAMP WINDOW: A FIFTH RANK BOUGHT", 2.5, &"shop", &"shop"],
	[&"camp_heroes", "THE CAMP WINDOW: THE HEROES TAB", 2.0, &"camp_heroes", &"camp_heroes"],
	[&"looks", "LOOKS: A COLOURWAY TRIED ON, BOUGHT, WORN", 2.0, &"looks", &"looks"],
	[&"effects", "PRISM AND NEON IN A FIGHT", 1.0, &"effects", &"effects"],
	[&"ability_skins", "TWO ABILITIES IN SKINS, TWO IN THEIR OWN", 1.0, &"skins", &"skins"],
	[&"figure_skins", "THE KNIGHT AND THE MAGE IN THEIR SKINS", 1.0, &"figures", &"figures"],
	[&"area_map", "THE MAP: WHERE THE PARTY CAN GO", 1.5, &"area_map", &"area_map"],
	[&"journey", "A JOURNEY TO THE CLAYPITS", 1.2, &"journey", &"journey"],
	[&"four_areas", "THE FOUR AREAS", 0.2, &"four_areas", &"four_areas"],
	[&"away_report", "THE AWAY REPORT", 2.0, &"away_report", &"away_report"],
	[&"pets", "THE THREE PETS: FOLLOWING, AT REST, HELPING", 1.0, &"pets", &"pets"],
	[&"royal_slam", "THE SLIME KING'S ROYAL SLAM", 1.3, &"guardians", &"guardians"],
	[&"quake", "THE CLAY COLOSSUS'S QUAKE", 1.3, &"guardians", &"guardians"],
	[&"grave_chill", "THE BONE LORD'S GRAVE CHILL", 1.3, &"guardians", &"guardians"],
	[&"ember_breath", "THE DEEP MAW'S EMBER BREATH", 1.3, &"guardians", &"guardians"],
	[&"champion", "A CHAMPION: MET, FOUGHT AND SLAIN", 2.0, &"champion", &"champion"],
]
## The moments that wait for a fight the party walks to, at WALK_SPEED_UP.
const WALKS_TO_A_FIGHT: Array[StringName] = [
	&"crit", &"monster_death", &"heal", &"level_up", &"resting", &"camp_rise", &"pets"
]
## The caption's place on screen, in the world's pixels: along the bottom, or, where the button
## bar would cover part of that, in the room left of the bar, CAPTION_GAP pixels from it.
const CAPTION_PLACE := Rect2(0, 296, 640, 20)
const CAPTION_GAP: float = 4.0
## A moment whose event has not come after this many seconds is given up (and has no evidence).
const GIVE_UP_SECONDS: float = 20.0
## How much faster than real time the simulation runs while the party walks to its next fight.
const WALK_SPEED_UP: float = 3.0
## How many times their health the monsters of the first fight have.
const TOUGHER: int = 3
## Where the showcase's Main would keep a save: a per-process name under user:// that is only
## ever read (it does not exist), never written. The store is dropped as soon as Main is ready.
const NO_SAVE_PATH: String = "user://showcase_no_save_%d.json"
## The moment the classes' own come after, one for each with its four abilities, in the classes'
## order: its hero, holding every node, uses each of the four. Such a moment's name is the class's
## id and this; its label, of the class's name; and the seconds it goes on once seen.
const CLASSES_AFTER: StringName = &"guardian_fight"
const CLASS_MOMENT: String = "_actions"
const CLASS_LABEL: String = "THE %s'S FOUR ABILITIES"
const CLASS_LINGER: float = 0.8
## How many times their health the monsters of a class's moment have: they last while its hero,
## at the level that pays for every node, uses all four of its abilities on them.
const CLASS_TOUGHER: int = 40
## The same for a moment that shows what heroes wear, so that some of their actions are seen.
const WORN_TOUGHER: int = 6
## In the statuses' moment, the statuses on each hero (by place in the party) and on
## each monster (by place in the fight; the last also takes any left over), the ability each is
## said to come from (&"sample" for one that no ability leaves), and how long each lasts. The fight
## needs this many monsters at least.
const HERO_STATUSES: Array[Array] = [
	[AbilityEffect.Status.SHIELDED],
	[AbilityEffect.Status.UNTOUCHABLE, AbilityEffect.Status.HASTED],
	[AbilityEffect.Status.NIMBLE, AbilityEffect.Status.MIGHTY],
	[AbilityEffect.Status.MENDING, AbilityEffect.Status.KEEN],
]
const MONSTER_STATUSES: Array[Array] = [
	[AbilityEffect.Status.STUNNED, AbilityEffect.Status.BURNING],
	[AbilityEffect.Status.BLEEDING, AbilityEffect.Status.SLOWED],
	[AbilityEffect.Status.WEAKENED, AbilityEffect.Status.BLINDED],
	[AbilityEffect.Status.MARKED, AbilityEffect.Status.STOPPED],
]
const STATUS_FROM: Dictionary[int, StringName] = {
	AbilityEffect.Status.STUNNED: &"skyfall",
	AbilityEffect.Status.SHIELDED: &"ember_guard",
	AbilityEffect.Status.BURNING: &"cinder_cleave",
	AbilityEffect.Status.BLEEDING: &"crossed_fangs",
	AbilityEffect.Status.MENDING: &"mend",
	AbilityEffect.Status.HASTED: &"ballad",
	AbilityEffect.Status.SLOWED: &"eventide_rift",
	AbilityEffect.Status.MIGHTY: &"eventide_rift",
	AbilityEffect.Status.WEAKENED: &"judgment",
	AbilityEffect.Status.MARKED: &"orbit_darts",
	AbilityEffect.Status.NIMBLE: &"shadowstep",
	AbilityEffect.Status.UNTOUCHABLE: &"shadowstep",
	AbilityEffect.Status.KEEN: &"sample",
	AbilityEffect.Status.BLINDED: &"sample",
	AbilityEffect.Status.STOPPED: &"sample",
}
const STATUS_SECONDS: float = 30.0
const STATUS_MONSTERS: int = 3
## What the front hero says in the chat bubble's moment, and for how long.
const BUBBLE_LINE: String = "Keep close, everyone. Something moves up ahead."
const BUBBLE_SECONDS: float = 3.0

## The game, as the main scene builds it.
var main: Main
## The moment showing now (an index into [method table]), or its size once the pass is over.
var moment_index: int = -1
## Per moment: true once the matching state or event was really present in the simulation.
var evidence: Dictionary[StringName, bool] = {}
## Seconds since the pass started.
var elapsed: float = 0.0
## True once every moment has been shown.
var done: bool = false
## True to hide the caption and the labels under the statuses' fighters, so that a clip or a shot
## of a moment shows only the game.
var captions_hidden: bool = false:
	set(value):
		captions_hidden = value
		if _caption != null:
			(_caption.get_parent() as CanvasLayer).visible = not value

## The pass's moments, as [method rows] gave them.
var _rows: Array[Array] = rows()
var _moment_time: float = 0.0
## Seconds since the moment's evidence appeared, or -1 before it does.
var _since_evidence: float = -1.0
## The class whose own moment shows now, or &"" in any other.
var _class_shown: StringName = &""
var _caption: Label
## How each moment begins and is seen.
var _moments := ShowcaseMoments.new()
var _effects := ShowcaseEffects.new()
var _skins := ShowcaseSkins.new()
var _figures := ShowcaseFigures.new()
var _pets := ShowcasePets.new()
var _champion := ShowcaseChampion.new()
var _guardians := ShowcaseGuardians.new()
## Battles already steered in this moment (by its first combatant's id), so a change is made once.
var _steered: Dictionary[int, bool] = {}
## The statuses' moment's labels, one under each fighter bearing a status.
var _status_labels: Array[Label] = []


func _ready() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate() as Main
	main.name = "Main"
	# A store on a file that does not exist makes Main start a new game rather than load the
	# player's; it is dropped before Main could ever write.
	main.save_store = SaveStore.new(NO_SAVE_PATH % OS.get_process_id())
	add_child(main)
	main.save_store = null
	main.driver.set_process(false)
	main.world.set_process(false)
	main.effects.set_process(false)
	main.world.listeners.hear(_on_sim_event)
	_moments.main = main
	var layer := CanvasLayer.new()
	layer.name = "Caption"
	layer.layer = 20
	layer.visible = not captions_hidden
	add_child(layer)
	_caption = PixelText.label("", &"white")
	_caption.add_theme_font_size_override(&"font_size", PixelText.SIZE * 2)
	_caption.add_theme_constant_override(&"shadow_offset_x", 2)
	_caption.add_theme_constant_override(&"shadow_offset_y", 2)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_caption)
	_place_caption()
	_next_moment()


func _process(delta: float) -> void:
	advance(delta)


## Every moment's row, in order, each as [constant ROWS] has them: those, and after
## [constant CLASSES_AFTER] one for each class that has its four abilities.
static func rows() -> Array[Array]:
	var found: Array[Array] = []
	for row: Array in ROWS:
		found.append(row)
		if row[0] != CLASSES_AFTER:
			continue
		for class_id: StringName in Content.hero_class_ids():
			var def: HeroClassDef = Content.hero_class(class_id)
			if def.is_finished():
				var named := StringName(class_id + CLASS_MOMENT)
				var label: String = CLASS_LABEL % def.display_name.to_upper()
				found.append([named, label, CLASS_LINGER, &"class", &"abilities"])
	return found


## The moments' names, in order.
static func names() -> Array[StringName]:
	var found: Array[StringName] = []
	for row: Array in rows():
		found.append(row[0])
	return found


## What the label says during moment [param wanted], or "" for no moment.
static func caption(wanted: StringName) -> String:
	var index: int = names().find(wanted)
	return rows()[index][1] if index >= 0 else ""


## The class whose own moment [param wanted] is, or &"" for any other.
static func class_of(wanted: StringName) -> StringName:
	var class_id := StringName(String(wanted).trim_suffix(CLASS_MOMENT))
	return class_id if class_id != wanted and Content.hero_class(class_id) != null else &""


## Starts the moment [param wanted] now, skipping those before it (for tests and a quick look).
func skip_to(wanted: StringName) -> void:
	var index: int = names().find(wanted)
	if index < 0 or done:
		return
	moment_index = index - 1
	_next_moment()


## The moment showing now, or &"" once the pass is over.
func moment() -> StringName:
	return _row()[0] if not _row().is_empty() else &""


## The row of the moment showing now (see [constant ROWS]), or an empty one.
func _row() -> Array:
	return _rows[moment_index] if moment_index >= 0 and moment_index < _rows.size() else []


## Moves the showcase on by [param delta] seconds: steers the simulation, steps it, and brings
## the world, the effects and the moment up to date. Called every frame; tests call it.
func advance(delta: float) -> void:
	if main == null:
		return
	elapsed += delta
	var speed: float = 1.0
	if _walks_to_a_fight() or _on_a_journey() or _moments.walks_to_a_gate(moment()):
		speed = WALK_SPEED_UP
	_steer()
	main.driver.advance(roundi(delta * speed * 1_000_000.0))
	_watch(null)
	main.world.sync(delta)
	main.effects.advance(delta)
	_label_statuses()
	_place_caption()
	if done:
		return
	_moment_time += delta
	if _since_evidence >= 0.0:
		_since_evidence += delta
	var linger: float = _row()[2]
	if _since_evidence >= linger or _moment_time >= GIVE_UP_SECONDS:
		_end_moment()
		_next_moment()


# --- Moments -------------------------------------------------------------------


func _next_moment() -> void:
	moment_index += 1
	_moment_time = 0.0
	_since_evidence = -1.0
	_steered.clear()
	_class_shown = class_of(moment())
	var row: Array = _row()
	if row.is_empty():
		done = true
		_caption.text = "THE SHOWCASE IS OVER"
		finished.emit()
		return
	_caption.text = "%d/%d  %s" % [moment_index + 1, _rows.size(), row[1]]
	var how: StringName = row[3]
	if how == &"effects":
		_effects.begin(_moments)
	elif how == &"skins":
		_skins.begin(_moments)
	elif how == &"figures":
		_figures.begin(_moments)
	elif how == &"pets":
		_pets.begin(_moments)
	elif how == &"champion":
		_champion.begin(_moments)
	elif how == &"guardians":
		_guardians.begin(_moments, moment())
	elif how == &"chat_bubble":
		_say_ahead()
	else:
		_moments.begin(how, moment())
	moment_started.emit(row[0])


## The front hero says [constant BUBBLE_LINE].
func _say_ahead() -> void:
	var front: int = main.simulation.party.heroes[0].id
	main.world.say(front, BUBBLE_LINE, BUBBLE_SECONDS)


## True with the line over the front hero as it walks. A fight or a stage's crossing takes the
## line away: the walk says it again.
func _said_ahead() -> bool:
	if main.simulation.expedition.state != Expedition.State.TRAVELLING:
		return false
	if main.ui.bubbles.line_of(main.simulation.party.heroes[0].id) == "":
		_say_ahead()
		return false
	return true


func _see() -> void:
	if not evidence.get(moment(), false):
		evidence[moment()] = true
		_since_evidence = 0.0


## Tells the moment showing of [param event], or with null of the frame's state: it is seen once
## its row says so.
func _watch(event: SimEvent) -> void:
	var row: Array = _row()
	if done or row.is_empty():
		return
	if row[4] is int:
		if event != null and event.kind == row[4]:
			_see()
		return
	var how: StringName = row[4]
	var seen: bool = false
	match how:
		&"effects":
			seen = _effects.watch(main, _moment_time)
		&"skins":
			seen = _skins.watch(event)
		&"figures":
			seen = _figures.watch(main, _moment_time)
		&"pets":
			seen = _pets.watch(main, event, _moment_time)
		&"champion":
			seen = _champion.watch(_moments, event, _moment_time)
		&"guardians":
			seen = _guardians.watch(_moments, event, _moment_time)
		&"chat_bubble":
			seen = event == null and _said_ahead()
		_:
			seen = _moments.watch(how, moment(), event, _moment_time, _since_evidence)
	if seen:
		_see()


func _end_moment() -> void:
	var sim: Simulation = main.simulation
	match moment():
		&"crit":
			# Crits were for this moment only: the heroes go back to their own chances.
			var battle: Battle = sim.expedition.battle
			if battle != null:
				for hero: Hero in sim.party.heroes:
					var fighter: Combatant = battle.combatant(hero.id)
					if fighter != null:
						var own: Combatant = Combatant.from_hero(hero.def(), hero.level, hero.id)
						fighter.crit_chance = own.crit_chance
		&"resting", &"camp_rise":
			# The rest has been seen: everyone is whole, and the party moves on.
			for hero: Hero in sim.party.heroes:
				hero.health = hero.max_health()
		&"depth_stable":
			sim.expedition.stable_seconds = 600.0
		&"gate_sealed":
			_moments.end_gates()
		&"shop", &"camp_heroes":
			main.hud.shop.close()
		&"area_map", &"journey":
			main.hud.area_map.close()
		&"statuses":
			for hero: Hero in sim.party.heroes:
				hero.set_talents([])  # the class moments' trees are for those moments only
		&"glow":
			_moments.end_glow()
		&"colourways":
			_moments.end_colourways()
		&"effects":
			_effects.end(main)
		&"ability_skins":
			_skins.end(main)
		&"figure_skins":
			_figures.end(_moments)
		&"looks":
			_moments.end_looks()
		&"later_effects":
			_moments.end_later_effects()
		&"ability_trees":
			main.hud.hero_windows.close_all()
		&"away_report":
			if is_instance_valid(main.away_window):
				main.away_window.close()
		&"pets":
			_pets.end(main)
		&"champion":
			_champion.end(main.world)


## Changes made every frame while a moment waits for its event: in a fight, once per fight.
func _steer() -> void:
	var expedition: Expedition = main.simulation.expedition
	var battle: Battle = expedition.battle
	if done or expedition.state != Expedition.State.FIGHTING or battle == null:
		return
	if evidence.get(moment(), false) or battle.heroes.is_empty():
		return
	var key: int = battle.monsters[0].id if not battle.monsters.is_empty() else 0
	match moment():
		&"crit":
			for fighter: Combatant in battle.heroes:
				fighter.crit_chance = 1.0
			if _steered.has(key):
				return
			_steered[key] = true
			# Tougher monsters: this one fight holds the crit, a death, a heal and a level up.
			for monster: Combatant in battle.monsters:
				monster.max_health = monster.max_health * TOUGHER
				monster.health = monster.max_health
		&"heal":
			if _steered.has(key):
				return
			_steered[key] = true
			_hurt_front(battle)
		_ when (
			_class_shown != &""
			or moment() in [&"colourways", &"effects", &"ability_skins", &"figure_skins"]
		):
			if _steered.has(key):
				return
			_steered[key] = true
			var of_class: bool = _class_shown != &""
			for monster: Combatant in battle.monsters:
				monster.max_health *= CLASS_TOUGHER if of_class else WORN_TOUGHER
				monster.health = monster.max_health
			if of_class:
				_hurt_front(battle)  # someone to mend, for a class that waits for one
		&"statuses":
			if not _steered.has(key):
				_steered[key] = true
				_put_on_statuses(battle)
		&"resting":
			if _steered.has(key):
				return
			_steered[key] = true
			# Hurt the heroes and weaken the monsters: the fight ends soon, and they need a rest.
			for fighter: Combatant in battle.heroes:
				if fighter.is_alive():
					fighter.health = maxi(1, fighter.max_health * 3 / 10)
			for monster: Combatant in battle.monsters:
				if monster.is_alive():
					monster.health = 1
		&"camp_rise":
			# One hero falls; once it lies there, the monsters fall too, and the fight is won.
			var falls: Combatant = battle.combatant(ShowcaseMoments.FALLS)
			if not _steered.has(key) and falls != null:
				_steered[key] = true
				falls.health = 0
				main.simulation.party.hero(ShowcaseMoments.FALLS).health = 0
			elif main.world.fallen_party.is_lying(ShowcaseMoments.FALLS):
				for monster: Combatant in battle.monsters:
					if monster.is_alive():
						monster.health = 1


## The front hero of [param battle] is hurt, so that whoever mends mends it.
static func _hurt_front(battle: Battle) -> void:
	var front: Combatant = battle.heroes[0]
	if front.is_alive():
		front.health = maxi(1, front.max_health * 2 / 5)


func _on_sim_event(event: SimEvent) -> void:
	_watch(event)


## Puts the caption where CAPTION_PLACE, a part of the world's view, says for the room the UI has
## now, its layer starting where the picture does; nothing when it is there.
func _place_caption() -> void:
	var place: Rect2 = CAPTION_PLACE
	var ui: UiRoot = main.ui
	if ui != null and ui.bar != null:
		(_caption.get_parent() as CanvasLayer).offset = ui.ui_to_world(ui.picture().position)
		var bar: Rect2 = ui.bar.get_rect()
		var bar_in_view := Rect2(ui.ui_to_view(bar.position), ui.ui_to_world(bar.size))
		if place.intersects(bar_in_view):
			place.size.x = floorf(bar_in_view.position.x - CAPTION_GAP) - place.position.x
	if _caption.position != place.position or _caption.size != place.size:
		_caption.position = place.position
		_caption.size = place.size


## True while the moment waits for a fight the party is still walking to.
func _walks_to_a_fight() -> bool:
	if done or main.simulation.expedition.state != Expedition.State.TRAVELLING:
		return false
	var current: StringName = moment()
	return current in WALKS_TO_A_FIGHT


## Puts every status on the fight's fighters through the battle's own rules (each with
## its STATUS_BEGAN), for STATUS_SECONDS, and makes the fight harmless and long, so the row stands
## still to be read. A fight with too few monsters is ended and the next one taken.
func _put_on_statuses(battle: Battle) -> void:
	if battle.monsters.size() < STATUS_MONSTERS:
		_moments.cuts.settle_now()
		_moments.cuts.cut_to_fight()
		return
	# Spread out in their order and kept where they stand (each strikes from there, for 1), so
	# every fighter's marks and label can be read.
	var row: Array[Combatant] = battle.heroes + battle.monsters
	row.sort_custom(func(a: Combatant, b: Combatant) -> bool: return a.x < b.x)
	# Evenly between the outermost two, which the fight's bounds already hold.
	var first: float = row[0].x
	var step: float = (row[row.size() - 1].x - first) / maxf(row.size() - 1, 1)
	for i: int in row.size():
		var fighter: Combatant = row[i]
		fighter.x = first + i * step
		fighter.max_health *= 100
		fighter.health = fighter.max_health
		fighter.damage = 1
		fighter.move_speed = 0.0
		fighter.attack_range = 100.0
		fighter.abilities = []
	var left: Array = MONSTER_STATUSES.duplicate()
	for i: int in battle.monsters.size():
		var kinds: Array = []
		if i == battle.monsters.size() - 1:
			for rest: Array in left:
				kinds.append_array(rest)
		elif not left.is_empty():
			kinds = left.pop_front()
		for kind: int in kinds:
			_put_on(battle, battle.heroes[0], battle.monsters[i], kind)
	for i: int in mini(battle.heroes.size(), HERO_STATUSES.size()):
		for kind: int in HERO_STATUSES[i]:
			_put_on(battle, battle.heroes[i], battle.heroes[i], kind)


func _put_on(battle: Battle, source: Combatant, receiver: Combatant, kind: int) -> void:
	var effect := AbilityEffect.new()
	effect.does = AbilityEffect.Does.STATUS
	effect.status = kind as AbilityEffect.Status
	effect.seconds = STATUS_SECONDS
	effect.scale = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
	match kind:
		AbilityEffect.Status.SHIELDED:
			effect.amount = 0.5
		AbilityEffect.Status.BURNING, AbilityEffect.Status.BLEEDING, AbilityEffect.Status.MENDING:
			effect.amount = 0.001
		AbilityEffect.Status.HASTED, AbilityEffect.Status.WEAKENED:
			effect.amount = 0.7
		AbilityEffect.Status.NIMBLE, AbilityEffect.Status.KEEN, AbilityEffect.Status.BLINDED:
			effect.amount = 0.5
		_:
			effect.amount = 1.3
	BattleStatuses.apply(battle, source, receiver, effect, STATUS_FROM[kind])


func _x_of(id: int) -> float:
	var sprite: CharacterSprite = main.world.character(id)
	return sprite.position.x if sprite != null else 0.0


## While the statuses' moment shows, a label under each fighter names its statuses.
func _label_statuses() -> void:
	var marks: StatusMarks = main.effects.ability_effects.marks
	var ids: Array[int] = []
	if moment() == &"statuses":
		ids = marks.book.fighters()
		ids.sort_custom(func(a: int, b: int) -> bool: return _x_of(a) < _x_of(b))
	var camera: WorldCamera = main.world.camera
	var view: Vector2 = camera.get_viewport_rect().size
	var shown: int = 0
	for id: int in ids:
		var sprite: CharacterSprite = main.world.character(id)
		var kinds: Array[int] = marks.shown(id)
		if sprite == null or kinds.is_empty():
			continue
		if shown >= _status_labels.size():
			var made: Label = PixelText.label("", &"white")
			made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_caption.get_parent().add_child(made)
			_status_labels.append(made)
		var label: Label = _status_labels[shown]
		shown += 1
		var said: PackedStringArray = []
		for kind: int in kinds:
			said.append(ShownStatus.status_name(kind))
		label.text = "\n".join(said)
		label.reset_size()
		var feet: Vector2 = (
			(sprite.position - camera.position - camera.offset) * camera.zoom + view / 2.0
		)
		# Every other label a tier lower, so neighbours never run into each other.
		var tier: float = (shown % 2) * 2.0 * (PixelText.SIZE + 1)
		label.position = Vector2(roundf(feet.x - label.size.x / 2.0), roundf(feet.y + 3.0 + tier))
		label.visible = true
	for i: int in range(shown, _status_labels.size()):
		_status_labels[i].visible = false


## True while the journey's moment waits for the party to arrive.
func _on_a_journey() -> bool:
	if done or moment() != &"journey":
		return false
	return main.simulation.expedition.state == Expedition.State.JOURNEYING
