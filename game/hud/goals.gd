class_name Goals
extends Node
## The goals tracker: the next few things within reach, each a one-line sentence with a thin
## progress bar or a count. It is a signpost only: it gives no rewards and changes no rules. This
## node only decides what the goals say; [GoalsView] draws them on the sharp layer, under the place
## panel.
##
## At an [method advance] after anything they are read from changed ([method _read_from_changed],
## asked after a step or a command: a tick alone reads no goal again) it reads the simulation and
## lists the first [constant MOST] goals that apply, in this order: beating the next guardian (when
## its depth is within [constant GUARDIAN_WITHIN] of the deepest depth and it has never been
## beaten), reaching
## the next depth, spending a hero's talent points, the microskill nearest to being learned (or,
## once the party has passed a gate on its stage for want of one a hero will learn, that one, with
## what it opens), training a hero (spending its paragon points), and buying an upgrade. The next
## thing to build at the Camp ([CampGoal]) stands after the depth once it can be paid for, else
## after the upgrade. Last, as they nearly always apply, come the skill nearest its next rank, once
## every hero going down has learned its own ([method SkillGoals.next_rank]), and the skill the
## party keeps passing quests for ([method SkillGoals.missing]). A shown goal
## that is achieved (the guardian slain, the depth reached, the microskill learned or its rank
## reached) flashes,
## shows a tick for [constant CELEBRATE_SECONDS], writes a line in the journal (but for a rank,
## which the journal tells itself) and emits
## [signal goal_finished]; then the next goal takes its place. A goal achieved in a frame that
## brought old events ([method World.is_recent]: after a stall or time away) is replaced quietly.
##
## [kbd]G[/kbd] hides and shows it; it starts shown. Windows are drawn over it, and none hides
## it. Each line has a tooltip ([method hint], then what a click does, [method action]), and a
## click on a line takes the player where
## the goal is managed ([method press]): the shop, a hero's sheet on a tab, the orders, or the
## depth ladder with the goal's rung flashing. A click opens what the HUD's own buttons open and
## changes nothing in the simulation. It moves only in [method advance], so a test can step it
## exactly.

## A shown goal was achieved, in a recent frame: [param sentence] is its journal line.
signal goal_finished(sentence: String)
## The goals were read again: the view lays itself out.
signal refreshed
## The bar of the goal at [param index] moved on with no word of it changing: the view draws that
## row again and lays nothing out.
signal progressed(index: int)

## The kinds of goal, in the order the tracker prefers them, but a visit to a new area comes first
## and a talent point to spend comes after the depth.
enum Kind { GUARDIAN, DEPTH, MICROSKILL, TRAINING, UPGRADE, VISIT, TALENT, CAMP }

## The most goals shown at once.
const MOST: int = 3
## What a click on a goal of each kind does, for the kinds that open the same place every time.
const CLICKS: Dictionary[Kind, String] = {
	Kind.UPGRADE: "Click to open the Camp.",
	Kind.GUARDIAN: "Click to open the Orders.",  # or, short of talents, a hero's
	Kind.DEPTH: "Click to see it on the ladder.",
	Kind.VISIT: "Click to open the Map.",
	Kind.CAMP: "Click to open it at the Camp.",
}
## Seconds a finished goal shows its tick before the next takes its place.
const CELEBRATE_SECONDS: float = 3.0
## Seconds a finished goal's row flashes, bright half then dim half (as a shop row does).
const FLASH_SECONDS: float = 0.5
## The title the view shows.
const TITLE: String = "Goals"

## How many goals have been made, ever: a frame where nothing the goals are read from changed
## adds none.
static var built: int = 0

## How many times it has looked at everything the goals are read from: only on a frame where the
## first look found something moved.
var readings: int = 0
## The windows on the UI layer (the orders open there) and the hero windows a goal opens; null
## without a UI layer. The [Hud] hands them on as the layer gives them.
var windows: UiWindows
var hero_windows: HeroWindows

var _simulation: Simulation
var _world: World
## Where a goal is written down, and what a click on one opens; each may be null.
var _journal: Journal
var _shop: ShopWindow
var _area_map: AreaMapWindow
var _ladder: StageList
## The goals showing, top first (some may be celebrating).
var _shown: Array[Goal] = []
## Whether the player wants the tracker ([kbd]G[/kbd]).
var _wanted: bool = true
## True once an old event arrives, until the next advance: nothing achieved then is celebrated.
var _stale: bool = false
## True while the tracker is shown (see [method is_shown]).
var _on_screen: bool = true
## The goals about the guardian and the stage ahead, and those about the party's skills.
var _stages: StageGoals
var _skills: SkillGoals
## What the goals were last read from: they are read again only when one of these changes.
var _read_from: ShownValues = ShownValues.new()
## What the first look of the last frame saw: the full reading is made only when one of these moves.
var _first_look: ShownValues = ShownValues.new()
## The cheapest upgrade's price at the last read, or 0: the gold is seen only as paying it or not.
var _cheapest: int = 0


func _init() -> void:
	name = "Goals"


func _unhandled_input(event: InputEvent) -> void:
	if not KeyBook.pressed(event, KEY_G):
		return
	_wanted = not _wanted
	advance(0.0)
	get_viewport().set_input_as_handled()


## Call once, before the first advance. [param world] may be null (nothing is then old). A
## finished goal is written in [param journal]; a click opens [param shop], [param area_map] or
## flashes a rung of [param ladder]; and the map's news brings the goal to visit an area. Each may
## be null.
func setup(
	simulation: Simulation,
	world: World,
	journal: Journal = null,
	shop: ShopWindow = null,
	area_map: AreaMapWindow = null,
	ladder: StageList = null
) -> void:
	_simulation = simulation
	_stages = StageGoals.new(simulation)
	_skills = SkillGoals.new(simulation)
	_world = world
	_journal = journal
	_shop = shop
	_area_map = area_map
	_ladder = ladder
	if world != null:
		world.listeners.hear(_on_sim_event)
	advance(0.0)


## Reads the goals from the simulation, celebrates a shown goal just achieved, runs the
## celebrations on by [param delta] seconds. Called every frame by the HUD; reads nothing again
## while nothing it reads changed, no celebration ends and no old event came. Tests call it.
func advance(delta: float) -> void:
	if _simulation == null:
		return
	if not _read_from_changed() and not _celebration_ends(delta) and not _stale:
		_run_celebrations(delta)
		_follow_count()
		return
	var current: Array[Goal] = applicable()
	var quiet: bool = _stale
	_stale = false
	var keys: Dictionary[String, Goal] = {}
	for goal: Goal in current:
		keys[goal.key] = goal
	# What became of each goal showing: still there, celebrating, just achieved, or gone.
	var celebrating: Dictionary[int, Goal] = {}
	for i: int in _shown.size():
		var goal: Goal = _shown[i]
		if goal.celebrate > 0.0:
			goal.run_on(delta)
			if goal.celebrate > 0.0:
				celebrating[i] = goal
			continue
		if keys.has(goal.key) or quiet or not _achieved(goal):
			continue
		goal.celebrate = CELEBRATE_SECONDS
		goal.flash = FLASH_SECONDS
		goal.progress = 1.0 if goal.progress >= 0.0 else -1.0
		goal.detail = ""
		if not goal.met.is_empty():
			goal.sentence = goal.met
		celebrating[i] = goal
		_finish(goal)
	var shown: Array[Goal] = []
	for goal: Goal in current:
		var taken: bool = false
		for index: int in celebrating:
			taken = taken or celebrating[index].key == goal.key
		if not taken:
			shown.append(goal)
	for index: int in celebrating:
		shown.insert(mini(index, shown.size()), celebrating[index])
	_shown = shown.slice(0, MOST)
	_show()


## The upgrade goal's hint.
static func upgrade_hint() -> String:
	return "Open the Camp (%s) and spend gold on the whole party." % KeyBook.label(ShopWindow.ID)


## True while the tracker is on screen: while it is wanted ([kbd]G[/kbd]).
func is_shown() -> bool:
	return _on_screen


## How many goals are showing.
func count() -> int:
	return _shown.size()


## The goal showing at [param index], top first, or null.
func goal_at(index: int) -> Goal:
	return _shown[index] if index >= 0 and index < _shown.size() else null


## The goal sentences showing, top first.
func lines() -> Array[String]:
	var all: Array[String] = []
	for goal: Goal in _shown:
		all.append(goal.sentence)
	return all


## The progress of the goal at [param index], from 0 to 1, or -1.0 for a goal with no bar (or no
## goal there).
func progress(index: int) -> float:
	if index < 0 or index >= _shown.size():
		return -1.0
	return _shown[index].progress


## The count or detail beside the goal at [param index] ([code]level 6 of about 9[/code], a
## price), or "".
func detail(index: int) -> String:
	if index < 0 or index >= _shown.size():
		return ""
	return _shown[index].detail


## How to get there, in one sentence, for the goal at [param index]; "" for no goal.
func hint(index: int) -> String:
	if index < 0 or index >= _shown.size():
		return ""
	return _shown[index].hint


## True while the goal at [param index] shows its tick (it was just achieved).
func is_finished(index: int) -> bool:
	return index >= 0 and index < _shown.size() and _shown[index].celebrate > 0.0


## Seconds of the goal at [param index]'s flash left; 0 when still.
func flash(index: int) -> float:
	if index < 0 or index >= _shown.size():
		return 0.0
	return _shown[index].flash


## What clicking the line at [param index] does: an upgrade opens the shop at it, training
## opens the sheet of the first hero with paragon points to spend on its Talents tab, a talent
## point opens its hero's sheet on the Talents tab, a
## skill's goal opens its hero's sheet on the Hero tab, a guardian opens the orders (or, when what
## the party lacks is talents, a hero's Talents tab), and a depth
## shows the depth ladder (closing every window that covers any of it) with that depth's rung
## flashing. Each panel opens as its own button opens it. A finished goal, or no goal, does nothing.
func press(index: int) -> void:
	if index < 0 or index >= _shown.size() or _shown[index].celebrate > 0.0:
		return
	var goal: Goal = _shown[index]
	match goal.kind:
		Kind.UPGRADE:
			if _shop != null:
				_shop.open_at(cheapest_upgrade(_simulation))
		Kind.TRAINING:
			var in_training: Hero = trainee(_simulation.party)
			if in_training != null:
				_open_sheet(in_training.id, HeroWindow.Page.TALENTS)
		Kind.MICROSKILL:
			_open_sheet(goal.hero_id, HeroWindow.Page.HERO)
		Kind.TALENT:
			_open_sheet(goal.hero_id, HeroWindow.Page.TALENTS)
		Kind.GUARDIAN:
			if goal.hero_id >= 0:
				_open_sheet(goal.hero_id, HeroWindow.Page.TALENTS)
			elif windows != null:  # the orders are a window on the UI layer
				windows.open_window(UiRoot.ORDERS)
		Kind.DEPTH:
			if _ladder != null:
				if windows != null:
					windows.close_over(_ladder.get_global_rect())
				_ladder.flash(goal.target)
		Kind.VISIT:
			if _area_map != null:
				_area_map.open()
		Kind.CAMP:
			if _shop != null:
				_shop.open()
				_shop.show_work(goal.work)
	advance(0.0)


## What a click on the line at [param index] does, as the tooltip's second sentence
## ([code]Click to open the Camp.[/code]); "" for a finished goal or no goal.
func action(index: int) -> String:
	if index < 0 or index >= _shown.size() or _shown[index].celebrate > 0.0:
		return ""
	var goal: Goal = _shown[index]
	if CLICKS.has(goal.kind) and goal.hero_id < 0:
		return CLICKS[goal.kind]
	var hero: Hero = null
	match goal.kind:
		Kind.TRAINING:
			hero = trainee(_simulation.party)
		Kind.MICROSKILL, Kind.TALENT, Kind.GUARDIAN:
			hero = _simulation.party.hero(goal.hero_id)
	if hero == null:
		return ""
	var page: String = "skills"
	if goal.kind != Kind.MICROSKILL:
		page = "talents"
	return "Click to open the %s's %s." % [hero.def().display_name, page]


## Every goal that applies now, in the tracker's order, read from the simulation.
func applicable() -> Array[Goal]:
	var found: Array[Goal] = []
	if _area_map != null and _area_map.news != null:
		found.append_array(_area_map.news.visit_goals())  # a new area first
	var guardian: Goal = _stages.next_guardian()
	if guardian != null:
		found.append(guardian)
	# Held back from a guardian, the way on is the guardian's goal.
	if not _simulation.expedition.is_holding():
		found.append(_stages.next_stage())
	var camp: Goal = CampGoal.next(_simulation)
	if camp != null and CampGoal.is_payable(camp):
		found.append(camp)
	var talent: Goal = _talent_goal()
	if talent != null:
		found.append(talent)
	var learning: Goal = _skills.learning()
	if learning != null:
		found.append(learning)
	var gold: int = _simulation.party.gold
	var in_training: Hero = trainee(_simulation.party)
	if in_training != null:
		var points: int = in_training.paragon.points()
		found.append(
			Goal.new(
				"train",
				Kind.TRAINING,
				"Train a hero",
				-1.0,
				"%d point%s" % [points, "" if points == 1 else "s"],
				"Click a hero's frame and spend its paragon points on its Talents tab."
			)
		)
	_cheapest = maxi(_simulation.upgrades.cost(cheapest_upgrade(_simulation)), 0)
	if _cheapest > 0 and gold >= _cheapest:
		found.append(
			Goal.new(
				"upgrade",
				Kind.UPGRADE,
				"Buy an upgrade",
				-1.0,
				"%s gold" % UiFormat.group_thousands(_cheapest),
				upgrade_hint()
			)
		)
	if camp != null and not CampGoal.is_payable(camp):
		found.append(camp)
	var rank: Goal = _skills.next_rank() if learning == null else null
	if rank != null:
		found.append(rank)
	var missing: Goal = _skills.missing()
	if missing != null:
		found.append(missing)
	return found


## The upgrade, of either shelf, whose next rank is the cheapest [param simulation]'s shop can sell,
## whatever gold the party has; &"" if it can sell none. One not yet open, or whose resource the
## party lacks and cannot cover with a swap, it cannot.
static func cheapest_upgrade(simulation: Simulation) -> StringName:
	var cheapest: StringName = &""
	var least: int = 0
	for id: StringName in Content.upgrade_ids():
		var price: int = simulation.upgrades.cost(id)
		if not simulation.upgrades.has_resource_for(id, simulation.party):
			continue
		if price > 0 and (cheapest == &"" or price < least):
			cheapest = id
			least = price
	return cheapest


## The first hero of [param party] in formation with a paragon point to spend, or null.
static func trainee(party: Party) -> Hero:
	for hero: Hero in party.heroes:
		if hero.paragon.points() > 0:
			return hero
	return null


# --- Reading the simulation ------------------------------------------------------


## Moves the counting goal's bar on between two reads: its words change once a second, which is
## read; its bar with every tick, which only this follows.
func _follow_count() -> void:
	if not _stages.counts:
		return
	for i: int in _shown.size():
		var goal: Goal = _shown[i]
		if goal.kind != Kind.DEPTH or goal.celebrate > 0.0:
			continue
		var share: float = _stages.push_share(goal.progress)
		if share != goal.progress:
			goal.progress = share
			progressed.emit(i)
		return


## Spending the talent points of the first hero in formation with any:
## [code]Spend the Knight's talent point[/code]; null when no hero has one.
func _talent_goal() -> Goal:
	for hero: Hero in _simulation.party.heroes:
		var points: int = hero.talent_points()
		if points <= 0:
			continue
		var who: String = hero.def().display_name
		var plural: String = "" if points == 1 else "s"
		var goal := Goal.new(
			"talent/%d" % hero.id,
			Kind.TALENT,
			"Spend the %s's talent point%s" % [who, plural],
			-1.0,
			"%d point%s" % [points, plural],
			"Click the %s's frame and take a node on its Talents tab." % who
		)
		goal.hero_id = hero.id
		return goal
	return null


## Opens [param hero_id]'s window on [param page], as a click on the hero's frame and
## then its tab would.
func _open_sheet(hero_id: int, page: HeroWindow.Page) -> void:
	if hero_windows != null:
		hero_windows.open(hero_id, page)


## True when [param goal], gone from the list, was achieved rather than merely dropped.
func _achieved(goal: Goal) -> bool:
	match goal.kind:
		Kind.GUARDIAN:
			return goal.area == _simulation.expedition.place and _stages.is_beaten(goal.target)
		Kind.DEPTH:
			return _simulation.expedition.travel.progress_of(goal.area).y >= goal.target
		Kind.MICROSKILL:
			return _skills.is_gained(goal)
		Kind.VISIT:
			return _area_map != null and _area_map.news.visited.has(goal.area)
		Kind.CAMP:
			return CampGoal.is_done(_simulation, goal)
	return false


## The first look: true when the simulation has stepped, or something else moved, since the last
## look. Taken every frame, so it works nothing out. What belongs here is a plain field that
## something other than a step can change: the tracker's own state, what an event or the map's news
## brought, and what a command or a hand edit sets at once. All else a goal is worded from moves
## only with the tick, and belongs in [method _read_from_changed].
func _may_have_changed() -> bool:
	var e: Expedition = _simulation.expedition
	_first_look.begin()
	_first_look.see(_simulation.tick)
	_first_look.see(_wanted)
	_first_look.see(_skills.changes)
	if _area_map != null and _area_map.news != null:
		_first_look.see(_area_map.news.to_visit.size())
		_first_look.see(_area_map.news.visited.size())
	_first_look.see(e.target_depth)
	_first_look.see(e.auto_push)
	_first_look.see(e.guardian_order)
	_first_look.see(e.depth)
	_first_look.see(e.wariness.seconds_left(_simulation.tick))
	_first_look.see(_simulation.party.gold)
	for hero: Hero in _simulation.party.heroes:
		_first_look.see(hero.skill)
		_first_look.see(hero.xp)
		_first_look.see(hero.talents_changed)
	for id: StringName in Content.microskill_ids():
		_first_look.see(_simulation.party.skills.practice(id))
	for id: StringName in Content.workshop_ids():
		_first_look.see(_simulation.works.level(id))
	for id: StringName in Content.great_work_ids():
		_first_look.see(_simulation.works.stage(id))
	return _first_look.changed()


## The full reading, made only on a frame [method _may_have_changed] says to: true when anything
## the goals are read from has changed since they were last read, which is what the simulation
## holds that a goal's words are made from, and what a command or a test changes between ticks. The
## gold counts only as paying for the cheapest upgrade or not, the count to a push by its whole real
## seconds, what the Camp builds next by the hundredth of its price held, and a guardian by whether
## it still stands in its room.
func _read_from_changed() -> bool:
	if not _may_have_changed():
		return false
	readings += 1
	_read_from.begin()
	_read_from.see(_wanted)
	_read_from.see(_cheapest > 0 and _simulation.party.gold >= _cheapest)
	_stages.show_to(_read_from)
	for hero: Hero in _simulation.party.heroes:
		_read_from.see(hero.id)
		_read_from.see(hero.level)
		_read_from.see(hero.skill)
		_read_from.see(hero.xp)
		_read_from.see(hero.talent_points())
		_read_from.see(hero.paragon.points())
	for id: StringName in Content.resource_ids():
		_read_from.see(_simulation.party.resource(id))
	for id: StringName in Content.upgrade_ids():
		_read_from.see(_simulation.upgrades.rank(id))
		_read_from.see(_simulation.upgrades.is_open(id))
	for id: StringName in CampGoal.ids():
		_read_from.see(CampGoal.reading(_simulation, id))
	if _area_map != null and _area_map.news != null:
		_read_from.see(_area_map.news.to_visit.size())
		_read_from.see(_area_map.news.visited.size())
	_read_from.see(_skills.changes)
	for id: StringName in Content.microskill_ids():
		_read_from.see(_simulation.party.skills.practice(id))
	return _read_from.changed()


## True when a shown goal's tick runs out within [param delta] seconds.
func _celebration_ends(delta: float) -> bool:
	for goal: Goal in _shown:
		if goal.celebrate > 0.0 and goal.celebrate <= delta:
			return true
	return false


## Runs the celebrations on by [param delta] seconds with no goal read again; the view is told
## only when a row's flash changes.
func _run_celebrations(delta: float) -> void:
	var turned: bool = false
	for goal: Goal in _shown:
		if goal.celebrate > 0.0:
			var half: int = goal.flash_half()
			goal.run_on(delta)
			turned = turned or goal.flash_half() != half
	if turned:
		refreshed.emit()


# --- Reacting and showing --------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	if _world != null and not _world.may_animate(event):
		_stale = true
	_skills.observe(event)


## Writes [param goal]'s line in the journal, unless it is a skill's rank, whose own event the
## journal writes, and tells the listeners.
func _finish(goal: Goal) -> void:
	if _journal != null and goal.skill == &"":
		_journal.write(goal.done)
	goal_finished.emit(goal.done)


## Works out whether the tracker shows: whenever it is wanted. Windows, the tally's too, are drawn
## over it.
func _show() -> void:
	_on_screen = _wanted
	refreshed.emit()


## One goal as the tracker shows it: what it says, how far along it is, and how to get there.
class Goal:
	extends RefCounted

	## What makes the goal the same goal from frame to frame.
	var key: String
	var kind: Goals.Kind
	var sentence: String
	## 0 to 1, or -1.0 for a goal with no bar.
	var progress: float
	## The count beside it, or "".
	var detail: String
	## How to get there, in one sentence (its tooltip).
	var hint: String
	## The journal's line once achieved.
	var done: String = ""
	## The sentence once achieved, where the one before would no longer be true; "" to keep that.
	var met: String = ""
	## The depth (a guardian's or the one to reach), the level (a microskill's) or the rank (a
	## skill's) it is about.
	var target: int = 0
	## The area a guardian's or depth's goal is in.
	var area: StringName = &""
	## The workshop or great work a Camp goal is about, or &"".
	var work: StringName = &""
	## The skill a goal of [SkillGoals] is about, or &"".
	var skill: StringName = &""
	## The hero a microskill, a talent or a guardian's goal is about, or -1.
	var hero_id: int = -1
	## Seconds of its tick left once achieved; 0 before.
	var celebrate: float = 0.0
	## Seconds of its flash left once achieved.
	var flash: float = 0.0

	func _init(
		key_in: String,
		kind_in: Goals.Kind,
		sentence_in: String,
		progress_in: float,
		detail_in: String,
		hint_in: String
	) -> void:
		Goals.built += 1
		key = key_in
		kind = kind_in
		sentence = sentence_in
		progress = progress_in
		detail = detail_in
		hint = hint_in

	## Runs its celebration on by [param delta] seconds.
	func run_on(delta: float) -> void:
		celebrate -= delta
		flash = maxf(flash - delta, 0.0)

	## Which half of its flash it is in: 2 bright, 1 dim, 0 still.
	func flash_half() -> int:
		return ceili(flash / (Goals.FLASH_SECONDS / 2.0))
