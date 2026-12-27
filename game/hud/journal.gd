class_name Journal
extends Node
## The party's journal: the last [constant CAPACITY] notable happenings as plain
## sentences stamped with the game time, newest first.
##
## It listens to [signal World.sim_event] and writes a line for a new deepest depth, a depth turning
## stable, a level up, a wipe (and the depth the party falls back to), a guardian that beat it, a
## guardian slain, an upgrade bought, a microskill learned, a skill's rank reached, a quest done
## (with its reward), passed by or sprung (with the microskill it needed), a gate opened or passed
## for want of its microskill and what a cache paid ([SidePathWords]), a class's artifact found, a
## hero recruited and a hero gone down in another's place, a pet found
## ([method PetsTab.journal_line]), a champion slain ([method champion_line]), an order changed, a
## talent point gained, a node taken, and the first of each resource gathered, each upgrade a
## guardian slain opens, once, each rank of an area's mastery gained ([method mastery_line]), and a
## gathering trip collected, its tale and what it gave ([method _collected_sentence]): the tale and
## the find are kept as the hero comes back, since the simulation forgets them as it gives them. One
## called home before it had gathered anything is told as it ends. Also a draught poured and run out
## ([DraughtWords]), and a request of the notice board done and one handed in ([RequestWords]),
## whose gold, fresh, glints at the purse. A benched hero's level up is written at most once a real
## minute ([constant BENCH_SECONDS]), at the level it stands at (one reward may raise it several),
## and its talent points and microskills not at all, so a bench at the Drill Yard cannot fill the
## journal. The newest line shows in the ticker just above the party frames for
## [constant TICKER_SECONDS], then fades through quieter colours and goes; events too old to animate
## ([method World.is_recent]) are written but not shown there. The list of lines is on the UI layer:
## the Journal window ([kbd]J[/kbd]) is a [JournalView] of this journal, told by [signal written];
## the ticker is there too ([Ticker]), from [method ticker_text] and [method ticker_colour].
##
## A level every hero going down gains on one tick is one line ([method party_line]): the lines
## already written for it, a hero's level and its talent point, are taken back as the last of the
## heroes gains it ([Rise]).
##
## The lines outlive the game's closing and a sleep: [method to_save] gives them as plain values and
## [method restore] takes them back as kept lines, those from [method older_from] on, which the
## window shows as an older day's. The time away between is one line ([method write_away], in
## [AwayLine]'s words).
##
## A line has a colour by what it tells ([method tone_of], [constant TONES]): gold for a gain,
## [code]soft[/code] for a loss or a miss, whose words say so, [code]bone[/code] for any other.
##
## The node draws nothing. It moves only in [method advance], so a test can step it exactly.


## A hero's class named in a line: the word and the UI colour it shows in.
class Named:
	extends RefCounted
	var word: String
	var tint: StringName


## What a hero back from a trip tells once it is collected: its tale ([TaleDef] id) and its find
## ([FindDef] id) and what that is worth.
class Back:
	extends RefCounted
	var tale: StringName
	var find: StringName
	var amount: int


## The levels the heroes going down have gained on the newest tick any did.
class Rise:
	extends RefCounted
	var _tick: int = -1
	## How many of the heroes have gained each level, by level.
	var _risen: Dictionary[int, int] = {}

	## Counts one of [param heroes] heroes going down gaining [param level] on [param tick]; true
	## when that makes them all.
	func gained(tick: int, level: int, heroes: int) -> bool:
		if tick != _tick:
			_tick = tick
			_risen.clear()
		_risen[level] = _risen.get(level, 0) + 1
		return _risen[level] == heroes

	## True when all of [param heroes] heroes have gained [param level] on [param tick].
	func is_whole(tick: int, level: int, heroes: int) -> bool:
		return tick == _tick and _risen.get(level, 0) >= heroes


## Emitted after a line is written.
signal written
## Emitted when the ticker's line or its colour has changed: a line shown, or one fading.
signal ticker_changed

## Lines kept, newest first.
const CAPACITY: int = 50
## Older lines held past those, unseen, to come back when newer ones are taken back.
const HELD: int = 32
## What a line about no hero's level has for one ([member _levels]).
const NO_LEVEL: Vector2i = Vector2i(-1, -1)
## Seconds the newest line shows in the ticker at full strength.
const TICKER_SECONDS: float = 4.0
## Then its text steps down through these colours, each for FADE_STEP seconds, and it goes.
const FADE_COLOURS: Array[StringName] = [UiColours.BONE, UiColours.SOFT, UiColours.FAINT]
const FADE_STEP: float = 0.2
## What stands before a quest's name for each [enum QuestDef.Size] ([method sized]).
const SIZE_WORDS: Array[String] = ["", "fine ", "grand "]
## The fewest real seconds between two lines of one benched hero's.
const BENCH_SECONDS: float = 60.0
## The keys of a saved line ([method to_save]), and the colours one may have.
const TIME_KEY: String = "time"
const WORDS_KEY: String = "words"
const TONE_KEY: String = "tone"
const LINE_TONES: Array[StringName] = [UiColours.GOLD, UiColours.SOFT, UiColours.BONE]
## The colour of the line each kind of event writes: gold for a gain, [code]soft[/code] for a
## loss or a miss; a kind with no row writes in [code]bone[/code].
const TONES: Dictionary[SimEvent.Kind, StringName] = {
	SimEvent.Kind.DEPTH_CHANGED: UiColours.GOLD,
	SimEvent.Kind.STABLE_DEPTH_REACHED: UiColours.GOLD,
	SimEvent.Kind.AREA_OPENED: UiColours.GOLD,
	SimEvent.Kind.LEVEL_UP: UiColours.GOLD,
	SimEvent.Kind.GUARDIAN_SLAIN: UiColours.GOLD,
	SimEvent.Kind.MICROSKILL_LEARNED: UiColours.GOLD,
	SimEvent.Kind.SKILL_RANKED: UiColours.GOLD,
	SimEvent.Kind.QUEST_DONE: UiColours.GOLD,
	SimEvent.Kind.RESOURCE_GAINED: UiColours.GOLD,
	SimEvent.Kind.TALENT_POINT_GAINED: UiColours.GOLD,
	SimEvent.Kind.ARTIFACT_FOUND: UiColours.GOLD,
	SimEvent.Kind.HERO_RECRUITED: UiColours.GOLD,
	SimEvent.Kind.MASTERY_GAINED: UiColours.GOLD,
	SimEvent.Kind.PET_FOUND: UiColours.GOLD,
	SimEvent.Kind.CHAMPION_SLAIN: UiColours.GOLD,
	SimEvent.Kind.TRIP_ENDED: UiColours.SOFT,
	SimEvent.Kind.TRIP_COLLECTED: UiColours.GOLD,
	SimEvent.Kind.DRAUGHT_POURED: UiColours.GOLD,
	SimEvent.Kind.DRAUGHT_SPENT: UiColours.SOFT,
	SimEvent.Kind.REQUEST_DONE: UiColours.GOLD,
	SimEvent.Kind.REQUEST_PAID: UiColours.GOLD,
	SimEvent.Kind.TRADER_CAME: UiColours.GOLD,
	SimEvent.Kind.TRADER_LEFT: UiColours.SOFT,
	SimEvent.Kind.TRADE_DONE: UiColours.GOLD,
	SimEvent.Kind.PARTY_WIPED: UiColours.SOFT,
	SimEvent.Kind.QUEST_MISSED: UiColours.SOFT,
	SimEvent.Kind.GATE_SEALED: UiColours.SOFT,
	SimEvent.Kind.WARY_BEGAN: UiColours.SOFT,
}

## The note after a defeat, whose first line is a wipe's line here; null for a line of the
## journal's own. The [Hud] hands it over once it is made.
var defeat_note: DefeatNote
## Lines written since the journal began, not those [method restore] brought: also those since
## pushed out by newer ones, and not those taken back.
var fresh: int = 0

var _simulation: Simulation
var _world: World
## Lines as written, newest first: the game time, the sentence and its colour.
var _times: Array[String] = []
var _sentences: Array[String] = []
var _tones: Array[StringName] = []
## The class each line names first, null for a line that names none.
var _named: Array[Named] = []
## The tick and the level of each line about a level a hero going down gained, or its talent point.
var _levels: Array[Vector2i] = []
var _rise: Rise = Rise.new()
## The ticker's line, and seconds since it was written.
var _ticker_line: String = ""
var _ticker_age: float = INF
## The line and colour the ticker was last told of.
var _told_text: String = ""
var _told_colour: StringName = &""
## What the journal knows of the party, kept in step with the events.
var _depth: int = 1
var _deepest: int = 1
## The area the events are in, kept from AREA_CHANGED in event order, and each other
## area's furthest stage.
var _area: StringName = &""
var _deepest_in: Dictionary[StringName, int] = {}
## Resources the party has held, as heard: the first of each is written.
var _gathered: Dictionary[StringName, bool] = {}
## The upgrades open as the journal began or told of since, by id: each is told of once.
var _told_open: Dictionary[StringName, bool] = {}
## What each opened cache paid, read from the gains that follow it.
var _caches: CacheReader = CacheReader.new()
## The tick of each benched hero's last line, by hero id.
var _bench_told: Dictionary[int, int] = {}
## Each hero back from a trip, by hero id: its tale and what it found, kept from the moment it is
## back, as the simulation forgets both as it gives the haul.
var _backs: Dictionary[int, Back] = {}


func _init() -> void:
	name = "Journal"


## Call once, before the first advance. [param world] may be null (nothing is written then).
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	_world = world
	_depth = simulation.expedition.depth
	_deepest = simulation.expedition.deepest_depth
	_area = simulation.expedition.place
	for id: StringName in Content.area_ids():
		_deepest_in[id] = simulation.expedition.travel.progress_of(id).y
	for id: StringName in Content.resource_ids():
		if simulation.camp.has_gathered(id):
			_gathered[id] = true
	for id: StringName in Content.upgrade_ids():
		if simulation.upgrades.is_open(id):
			_told_open[id] = true
	for hero: Hero in simulation.party.bench:
		_remember_back(hero.id)
	if world != null:
		world.listeners.hear(_on_sim_event)
	advance(0.0)


## Runs the ticker on by [param delta] seconds. Called every frame by the HUD; tests call it.
func advance(delta: float) -> void:
	if _simulation == null:
		return
	_depth = _simulation.expedition.depth
	_ticker_age += delta
	_tell_ticker()


## Every line kept, newest first, each the game time then the sentence: [code]12:04  Mage
## reached level 4[/code].
func lines() -> Array[String]:
	var all: Array[String] = []
	for i: int in count():
		all.append("%s  %s" % [_times[i], _sentences[i]])
	return all


## The game time, the sentence and the UI colour of line [param index] (0 is the newest).
func time_of(index: int) -> String:
	return _times[index]


func sentence_of(index: int) -> String:
	return _sentences[index]


func tone_of(index: int) -> StringName:
	return _tones[index]


## The hero class line [param index] names first, or null when it names none.
func name_of(index: int) -> Named:
	return _named[index]


## How many lines are kept.
func count() -> int:
	return mini(_sentences.size(), CAPACITY)


## Where the kept lines begin, those of before the game was opened (or slept): each line from
## this index on is one. [method count] when there is none.
func older_from() -> int:
	return mini(fresh, count())


## Every line as plain values for the save file, newest first.
func to_save() -> Array:
	var saved: Array = []
	for i: int in count():
		var line: Dictionary = {
			TIME_KEY: _times[i], WORDS_KEY: _sentences[i], TONE_KEY: String(_tones[i])
		}
		saved.append(line)
	return saved


## Shows the lines of [param saved] ([method to_save]'s) as kept ones, in place of any there are,
## without a word in the ticker. A line that is not well formed is left out, and anything but an
## Array is an empty journal.
func restore(saved: Variant) -> void:
	_times.clear()
	_sentences.clear()
	_tones.clear()
	_named.clear()
	_levels.clear()
	fresh = 0
	if saved is Array:
		for line: Variant in saved:
			if count() < CAPACITY and _is_line(line):
				var kept: Dictionary = line
				var tone: String = kept[TONE_KEY]
				_times.append(kept[TIME_KEY])
				_sentences.append(kept[WORDS_KEY])
				_tones.append(StringName(tone))
				_named.append(_name_in(_sentences[-1]))
				_levels.append(NO_LEVEL)
	written.emit()


## Writes the line for the time away [param report] tells of, without showing it in the ticker.
func write_away(report: AwayReport) -> void:
	_keep(AwayLine.words(report), _simulation.tick, UiColours.BONE)
	written.emit()


## The sentence in the ticker, or "" when nothing is showing.
func ticker_text() -> String:
	var fade: float = _ticker_age - TICKER_SECONDS
	return _ticker_line if fade < FADE_STEP * FADE_COLOURS.size() else ""


## The ticker's text colour now: bone while fresh, then each of [constant FADE_COLOURS].
func ticker_colour() -> StringName:
	var fade: float = _ticker_age - TICKER_SECONDS
	if fade < 0.0 or ticker_text().is_empty():
		return UiColours.BONE
	return FADE_COLOURS[clampi(floori(fade / FADE_STEP), 0, FADE_COLOURS.size() - 1)]


## Writes [param sentence] as a line now, without showing it in the ticker: the goals tracker's
## line for a finished goal, which the tracker itself celebrates.
func write(sentence: String) -> void:
	if _simulation == null or sentence.is_empty():
		return
	_keep(sentence, _simulation.tick, UiColours.GOLD)
	written.emit()


## Writes [param sentence] as a line now and shows it in the ticker: the ladder's warning for a
## dangerous target.
func announce(sentence: String) -> void:
	if _simulation == null or sentence.is_empty():
		return
	_keep(sentence, _simulation.tick, UiColours.BONE)
	written.emit()
	_ticker_line = sentence
	_ticker_age = 0.0
	_tell_ticker()


## The real time [param tick] ticks of play last, as m:ss, or h:mm:ss from an hour on.
static func clock(tick: int) -> String:
	return UiFormat.stamp(GamePace.real_of_ticks(tick))


# --- Writing -------------------------------------------------------------------


## Tells the ticker's listeners when its line or its colour is not what they were last told.
func _tell_ticker() -> void:
	var text: String = ticker_text()
	var colour: StringName = ticker_colour()
	if text == _told_text and colour == _told_colour:
		return
	_told_text = text
	_told_colour = colour
	ticker_changed.emit()


func _on_sim_event(event: SimEvent) -> void:
	# A cache's line follows the last of its gains, whatever line that gain has of its own.
	var pay: CacheReader.Pay = _caches.heard(event)
	var late: bool = pay != null and pay.tick != event.tick
	if late:
		_note(SidePathWords.cache(pay), pay.tick, event, UiColours.GOLD)
	var tone: StringName = TONES.get(event.kind, UiColours.BONE)
	var sentence: String = _sentence(event)
	_note(sentence, event.tick, event, tone)
	if not sentence.is_empty():
		_levels[0] = _level_told(event)
	if pay != null and not late:
		_note(SidePathWords.cache(pay), pay.tick, event, UiColours.GOLD)
	if event.kind == SimEvent.Kind.GUARDIAN_SLAIN:
		_tell_opened(event)


## Writes a line for each upgrade that waited for the guardian of the area the events are in
## and is open now, unless told before, in its own words ([member UpgradeDef.opened_line]).
func _tell_opened(event: SimEvent) -> void:
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		if _told_open.has(id) or def.opened_by != _area or not _simulation.upgrades.is_open(id):
			continue
		_told_open[id] = true
		_note(def.opened_line, event.tick, event, UiColours.GOLD)


## Keeps [param sentence] as the newest line, of [param tick], in the UI colour [param tone].
func _keep(sentence: String, tick: int, tone: StringName) -> void:
	_times.push_front(clock(tick))
	_sentences.push_front(sentence)
	_tones.push_front(tone)
	_named.push_front(_name_in(sentence))
	_levels.push_front(NO_LEVEL)
	fresh += 1
	var most: int = CAPACITY + HELD
	if _sentences.size() > most:
		_named.resize(most)
		_times.resize(most)
		_sentences.resize(most)
		_tones.resize(most)
		_levels.resize(most)


## Takes back every line about [param level] (its tick and the level), as if never written.
func _take_back(level: Vector2i) -> void:
	for i: int in range(mini(fresh, _levels.size()) - 1, -1, -1):
		if _levels[i] != level:
			continue
		_times.remove_at(i)
		_sentences.remove_at(i)
		_tones.remove_at(i)
		_named.remove_at(i)
		_levels.remove_at(i)
		fresh -= 1


## True when [param line] is a line as [method to_save] gives one.
static func _is_line(line: Variant) -> bool:
	if not line is Dictionary:
		return false
	var saved: Dictionary = line
	for key: String in [TIME_KEY, WORDS_KEY, TONE_KEY]:
		if not saved.get(key) is String or saved[key] == "":
			return false
	var tone: String = saved[TONE_KEY]
	return LINE_TONES.has(StringName(tone))


func _name_in(sentence: String) -> Named:
	var found: Array = ClassTint.named_in(sentence)
	if found.is_empty():
		return null
	var named_here := Named.new()
	named_here.word = found[1]
	named_here.tint = found[2]
	return named_here


## Writes [param sentence] (unless it is "") as a line of [param tick] in the UI colour
## [param tone], and shows it in the ticker if [param event], which brought it, is fresh enough
## to show.
func _note(sentence: String, tick: int, event: SimEvent, tone: StringName) -> void:
	if sentence.is_empty():
		return
	_keep(sentence, tick, tone)
	if _world == null or _world.may_animate(event):
		_ticker_line = sentence
		_ticker_age = 0.0
		_tell_ticker()
	written.emit()


## The sentence for [param event], or "" for an event the journal does not write.
func _sentence(event: SimEvent) -> String:
	var sentence: String = ""
	match event.kind:
		SimEvent.Kind.DEPTH_CHANGED:
			_depth = event.amount
			if event.amount > _deepest:
				_deepest = event.amount
				sentence = "Reached %s, the furthest yet" % _place(event.amount)
		SimEvent.Kind.STABLE_DEPTH_REACHED:
			sentence = "%s is now stable" % _place(event.amount)
		SimEvent.Kind.AREA_CHANGED:
			# Each area has its own furthest stage.
			var arrived: StringName = AreaNews.area_at(event.amount)
			_deepest_in[_area] = _deepest
			_area = arrived
			# The party arrives no deeper than it has been (stage 1 of a new area), so the
			# arrival is not a new deepest.
			var been: int = _deepest_in.get(arrived, 0)
			_deepest = maxi(been, 1)
			sentence = "Arrived in %s" % PlaceText.area_name(arrived)
		SimEvent.Kind.AREA_OPENED:
			sentence = "%s is open" % PlaceText.area_name(AreaNews.area_at(event.amount))
		SimEvent.Kind.LEVEL_UP:
			var hero: Hero = _simulation.party.hero(event.target_id)
			if _quiet_on_bench(hero, event):
				return ""
			var who: String = hero.def().display_name if hero != null else "A hero"
			var level: int = event.amount
			var heroes: Array[Hero] = _simulation.party.heroes
			if heroes.has(hero) and _rise.gained(event.tick, level, heroes.size()):
				_take_back(Vector2i(event.tick, level))
				return party_line(level)
			if hero != null and _simulation.party.bench.has(hero):
				level = maxi(level, hero.level)
			sentence = "%s reached level %d" % [who, level]
		SimEvent.Kind.PARTY_WIPED:
			# The defeat note's first line, what beat the party and where, then where it falls
			# back to.
			if defeat_note != null:
				return defeat_note.journal_line(event)
			var safe: int = _simulation.expedition.last_stable_depth
			var back_to: int = Arrival.stage_after(_depth, safe, false)
			var how: String = "Ran out of time" if event.flag else "Wiped"
			sentence = "%s on %s, falling back to %s" % [how, _place(_depth), _place(back_to)]
			if back_to == _depth:
				sentence = "%s on %s, regrouping there" % [how, _place(_depth)]
		SimEvent.Kind.GUARDIAN_SLAIN:
			sentence = "Slew the %s on %s" % [_guardian(event.amount), _place(event.amount)]
		SimEvent.Kind.WARY_BEGAN:
			sentence = (
				"Wary of the %s, the party grows before it goes back" % _guardian(event.amount)
			)
		SimEvent.Kind.UPGRADE_BOUGHT:
			# The event is the same whether the player or auto-buy bought it.
			var ids: Array[StringName] = Content.upgrade_ids()
			if event.source_id >= 0 and event.source_id < ids.size():
				var upgrade: UpgradeDef = Content.upgrade(ids[event.source_id])
				sentence = "Bought %s, rank %d" % [upgrade.display_name, event.amount]
		SimEvent.Kind.MICROSKILL_LEARNED:
			var learner: Hero = _simulation.party.hero(event.source_id)
			var skill: MicroskillDef = _microskill(event.target_id)
			if learner != null and skill != null and not _quiet_on_bench(learner, event):
				sentence = "%s learned %s" % [learner.def().display_name, skill.display_name]
		SimEvent.Kind.SKILL_RANKED:
			var ranked: MicroskillDef = _microskill(event.target_id)
			if ranked != null:
				sentence = SkillGoals.reached(ranked.id, event.amount)
		SimEvent.Kind.QUEST_DONE, SimEvent.Kind.QUEST_MISSED:
			sentence = _quest_sentence(event)
		SimEvent.Kind.GATE_OPENED, SimEvent.Kind.GATE_SEALED:
			sentence = _gate_sentence(event)
		SimEvent.Kind.ORDER_CHANGED:
			sentence = _order_sentence(event)
		SimEvent.Kind.RESOURCE_GAINED:
			sentence = _resource_sentence(event)
		SimEvent.Kind.TALENT_POINT_GAINED, SimEvent.Kind.TALENT_TAKEN:
			sentence = _talent_sentence(event)
		SimEvent.Kind.ARTIFACT_FOUND, SimEvent.Kind.HERO_RECRUITED, SimEvent.Kind.HERO_FIELDED:
			sentence = _roster_sentence(event)
		SimEvent.Kind.MASTERY_GAINED:
			var mastered: StringName = AreaNews.area_at(event.target_id)
			sentence = mastery_line(mastered, event.amount) if mastered != &"" else ""
		SimEvent.Kind.PET_FOUND:
			var pet: StringName = PetsTab.pet_of(event)
			var dropper: StringName = PetsTab.dropper_of(event)
			if not pet.is_empty() and not dropper.is_empty():
				sentence = PetsTab.journal_line(pet, dropper)
		SimEvent.Kind.CHAMPION_SLAIN:
			sentence = champion_line(event.amount)
		SimEvent.Kind.TRIP_ENDED:
			_remember_back(event.source_id)
			if event.flag and event.amount == 0:
				sentence = _empty_handed(event.source_id)
		SimEvent.Kind.TRIP_COLLECTED:
			sentence = _collected_sentence(event)
		SimEvent.Kind.TRIP_FIND:
			_glint(event)
		SimEvent.Kind.DRAUGHT_POURED, SimEvent.Kind.DRAUGHT_SPENT:
			var draught: DraughtDef = DraughtWords.of_event(event)
			if draught != null:
				var poured: bool = event.kind == SimEvent.Kind.DRAUGHT_POURED
				sentence = (
					DraughtWords.poured_line(draught)
					if poured
					else DraughtWords.spent_line(draught)
				)
		SimEvent.Kind.REQUEST_DONE, SimEvent.Kind.REQUEST_PAID:
			sentence = _request_sentence(event)
		SimEvent.Kind.TRADER_CAME, SimEvent.Kind.TRADER_LEFT, SimEvent.Kind.TRADE_DONE:
			sentence = TradeWords.line(event)
	return sentence


## The line for a request of the board done, or handed in, whose gold then glints at the purse
## as a coin landing does; "" for an event that names no request.
func _request_sentence(event: SimEvent) -> String:
	var def: RequestDef = RequestWords.of_index(event.target_id)
	if def == null:
		return ""
	if event.kind == SimEvent.Kind.REQUEST_PAID:
		_purse_landed(event)
		return RequestWords.paid_line(def, event.amount)
	var requests: Requests = _simulation.requests
	var area: StringName = (
		requests.area_at(event.source_id) if requests.request_at(event.source_id) == def.id else &""
	)
	return RequestWords.done_line(def, area)


## Keeps hero [param hero_id]'s tale and find while it is back from a trip; nothing otherwise.
func _remember_back(hero_id: int) -> void:
	var gathering: Gathering = _simulation.gathering
	if gathering.state_of(hero_id) != Gathering.State.BACK:
		return
	var back := Back.new()
	back.tale = gathering.tale_of(hero_id)
	back.find = gathering.find_of(hero_id)
	back.amount = gathering.find_amount_of(hero_id)
	_backs[hero_id] = back


## The line for hero [param hero_id] called home before it had gathered anything: [code]The Ranger
## came home empty-handed[/code]; "" for no hero.
func _empty_handed(hero_id: int) -> String:
	var hero: Hero = _simulation.party.hero(hero_id)
	if hero == null:
		return ""
	return "%s came home empty-handed" % UiFormat.capital(TripTale.who(hero.def()))


## The line for a trip collected: its tale, then what was given ([code]The Ranger sang the clay
## hounds to sleep and dug in peace. +18 clay, +240 gold[/code]); with no tale, [code]The Ranger
## is back: +18 clay[/code].
func _collected_sentence(event: SimEvent) -> String:
	var hero: Hero = _simulation.party.hero(event.source_id)
	var back: Back = _backs.get(event.source_id)
	_backs.erase(event.source_id)
	var ids: Array[StringName] = Content.resource_ids()
	if hero == null or event.target_id < 0 or event.target_id >= ids.size():
		return ""
	var given: PackedStringArray = [
		"+%d %s" % [event.amount, ResourceIcon.named(ids[event.target_id], event.amount)]
	]
	var tale: String = ""
	if back != null:
		tale = TripTale.told(back.tale, hero.def())
		var more: String = TripTale.find_part(_simulation, back.find, back.amount)
		if not more.is_empty():
			given.append("+" + more)
	if tale.is_empty():
		return "%s is back: %s" % [UiFormat.capital(TripTale.who(hero.def())), ", ".join(given)]
	return "%s %s" % [tale, ", ".join(given)]


## A find's gold, fresh, glints at the purse as a coin landing does. The journal stands in the
## [Hud], whose purse it is.
func _glint(event: SimEvent) -> void:
	var finds: Array[StringName] = Content.find_ids()
	if event.target_id < 0 or event.target_id >= finds.size():
		return
	if Content.find(finds[event.target_id]).kind != FindDef.Kind.GOLD:
		return
	_purse_landed(event)


## Gold of [param event], fresh, glints at the purse.
func _purse_landed(event: SimEvent) -> void:
	var hud: Hud = get_parent() as Hud
	if hud != null and hud.purse != null and (_world == null or _world.may_animate(event)):
		hud.purse.landed()


## The line for a champion slain whose kind is [param kind_index] in [method Content.monster_ids]:
## [code]The party slew a champion Ghoul[/code]; "" for no kind.
static func champion_line(kind_index: int) -> String:
	var kinds: Array[StringName] = Content.monster_ids()
	if kind_index < 0 or kind_index >= kinds.size():
		return ""
	return "The party slew a champion %s" % Content.monster(kinds[kind_index]).display_name


## The line for [param level] gained by every hero going down at once: [code]The party reached
## level 7: a talent point each[/code], or without the point for a level that pays none.
static func party_line(level: int) -> String:
	var line: String = "The party reached level %d" % level
	return line + ": a talent point each" if TalentRules.level_pays(level) else line


## What a rank of [param area]'s mastery gained says: [code]Mossy Hollow mastered to rank 3:
## +12% gold and resources there[/code]. The away report says it in the same words.
static func mastery_line(area: StringName, rank: int) -> String:
	var percent: int = roundi(AreaMastery.SHARE * 100.0 * rank)
	return (
		"%s mastered to rank %d: +%d%% gold and resources there"
		% [PlaceText.area_name(area), rank, percent]
	)


## The sentence for a class's artifact found ([code]Found a Ranger's Whistle: a Ranger waits at
## camp[/code]), a hero recruited ([code]The Ranger joins the colony[/code]) or a hero gone down in
## another's place ([code]The Ranger goes down in the Knight's place[/code]); "" when the event
## names no class or hero.
func _roster_sentence(event: SimEvent) -> String:
	if event.kind == SimEvent.Kind.ARTIFACT_FOUND:
		var ids: Array[StringName] = Content.hero_class_ids()
		var found: HeroClassDef = null
		if event.target_id >= 0 and event.target_id < ids.size():
			found = Content.hero_class(ids[event.target_id])
		if found == null:
			return ""
		var named: String = UiFormat.with_article(found.display_name)
		return "Found a %s: %s waits at Camp" % [found.artifact_name, named]
	var hero: Hero = _simulation.party.hero(event.source_id)
	if hero == null:
		return ""
	if event.kind == SimEvent.Kind.HERO_RECRUITED:
		return "The %s joins the colony" % hero.def().display_name
	var left: Hero = _simulation.party.hero(event.target_id)
	if left == null:
		return ""
	return "The %s goes down in the %s's place" % [hero.def().display_name, left.def().display_name]


## The sentence for the first of a resource the party gathers: "First glowcaps, from
## Mossy Hollow"; "" for any after it.
func _resource_sentence(event: SimEvent) -> String:
	var ids: Array[StringName] = Content.resource_ids()
	if event.target_id < 0 or event.target_id >= ids.size():
		return ""
	var id: StringName = ids[event.target_id]
	if _gathered.has(id):
		return ""
	_gathered[id] = true
	var from: String = PlaceText.area_name(Content.area_of_resource(id))
	return "First %s, from %s" % [ResourceIcon.plural(id), from]


## The sentence for a talent point gained ([code]The Knight has a talent point to spend[/code])
## or a node taken ([method _node_sentence]), read from the event alone.
func _talent_sentence(event: SimEvent) -> String:
	var hero: Hero = _simulation.party.hero(event.source_id)
	if hero == null:
		return ""
	var who: String = hero.def().display_name
	if event.kind == SimEvent.Kind.TALENT_POINT_GAINED:
		if _quiet_on_bench(hero, event):
			return ""
		var heroes: Array[Hero] = _simulation.party.heroes
		if heroes.has(hero) and _rise.is_whole(event.tick, event.amount, heroes.size()):
			return ""  # the party's line promised it
		return "The %s has a talent point to spend" % who
	return _node_sentence(who, event.ability_id)


## The sentence for node [param node_id] taken by the hero [param who] names, for a class of four
## abilities: [code]The Ranger learns Pounce[/code] for an ability, [code]The Ranger learns Rend,
## for Pounce[/code] for an augment; "" for a node that is neither.
static func _node_sentence(who: String, node_id: StringName) -> String:
	if Content.ability(node_id) != null:
		return "The %s learns %s" % [who, HeroAbilitiesTab.node_name(node_id)]
	if AbilityTree.augment_of(node_id) == null:
		return ""
	var ability: String = HeroAbilitiesTab.node_name(AbilityTree.ability_of(node_id))
	return "The %s learns %s, for %s" % [who, HeroAbilitiesTab.node_name(node_id), ability]


## The sentence for an order changed: "Ordered a Bold pace", "Ordered to hold at
## guardians", "Orders: side paths, press on", or "".
func _order_sentence(event: SimEvent) -> String:
	if event.target_id == PartyOrders.PACE and event.amount in Expedition.Pace.values():
		return "Ordered a %s pace" % OrdersPanel.PACE_NAMES[event.amount]
	var side: bool = event.target_id == PartyOrders.SIDE_PATHS
	if side and event.amount in Expedition.SidePaths.values():
		return "Orders: side paths, %s" % OrdersPanel.SIDE_PATH_NAMES[event.amount].to_lower()
	if event.target_id != PartyOrders.GUARDIANS:
		return ""
	match event.amount:
		Expedition.GuardianOrder.CHALLENGE:
			return "Ordered to challenge guardians"
		Expedition.GuardianOrder.HOLD:
			return "Ordered to hold at guardians"
	return ""


## [param quest_name] after the word for its size, [param grade] (a [enum QuestDef.Size]):
## [code]grand Locked Chest[/code]; alone for a plain one.
static func sized(quest_name: String, grade: int) -> String:
	return SIZE_WORDS[grade] + quest_name


## The sentence for a quest done, passed by or sprung, with its size when it is not plain
## ([code]Grand chest opened: 1,200 gold[/code]) and no word of an XP nobody is given, or "".
func _quest_sentence(event: SimEvent) -> String:
	var ids: Array[StringName] = Content.quest_ids()
	if event.target_id < 0 or event.target_id >= ids.size():
		return ""
	var quest: QuestDef = Content.quest(ids[event.target_id])
	if event.kind == SimEvent.Kind.QUEST_DONE:
		var done: String = QuestProps.DONE_WORDS.get(quest.id, quest.display_name)
		if event.grade > 0:
			done = UiFormat.capital(sized(UiFormat.lower_first(done), event.grade))
		var given: String = UiFormat.group_thousands(event.amount)
		if quest.reward == QuestDef.Reward.XP:
			if event.amount <= 0 or not _anyone_learns():
				return done
			return "%s: %s XP each" % [done, given]
		return "%s: %s gold" % [done, given]
	var skill: MicroskillDef = _microskill(event.amount)
	var named: String = sized(quest.display_name, event.grade)
	var needs: String = skill.display_name if skill != null else "?"
	if event.flag:
		return "Sprang a %s: needs %s" % [named, needs]
	return "Passed a %s: needs %s" % [named, needs]


## Whether XP does any hero going down some good: false once all are at the level cap, where a
## quest's event still tells what it is worth but nobody is given it.
func _anyone_learns() -> bool:
	for hero: Hero in _simulation.party.heroes:
		if not hero.at_cap():
			return true
	return false


## The sentence for a gate opened ([code]The Rogue picked a lock[/code]) or passed with nobody
## able to open it ([code]A rune seal: needs a Runereader[/code]), or "".
func _gate_sentence(event: SimEvent) -> String:
	var gate: GateDef = SidePathWords.gate_at(event.target_id)
	if gate == null:
		return ""
	if event.kind == SimEvent.Kind.GATE_SEALED:
		return SidePathWords.sealed(gate)
	var hero: Hero = _simulation.party.hero(event.source_id)
	return SidePathWords.opened(hero.def().display_name, gate) if hero != null else ""


## True when [param event] about [param hero] goes unwritten because the hero is benched: its
## level up within [constant BENCH_SECONDS] of its last line, and any talent point or microskill.
## False for a hero going down.
func _quiet_on_bench(hero: Hero, event: SimEvent) -> bool:
	if hero == null or not _simulation.party.bench.has(hero):
		return false
	if event.kind != SimEvent.Kind.LEVEL_UP:
		return true
	var since: int = event.tick - _bench_told.get(hero.id, event.tick)
	if _bench_told.has(hero.id) and GamePace.real_of_ticks(since) < BENCH_SECONDS:
		return true
	_bench_told[hero.id] = event.tick
	return false


## The tick and the level [param event] tells of when it is a level a hero going down gained or the
## talent point it paid; [constant NO_LEVEL] for any other.
func _level_told(event: SimEvent) -> Vector2i:
	var hero_id: int = -1
	if event.kind == SimEvent.Kind.LEVEL_UP:
		hero_id = event.target_id
	elif event.kind == SimEvent.Kind.TALENT_POINT_GAINED:
		hero_id = event.source_id
	for hero: Hero in _simulation.party.heroes:
		if hero.id == hero_id:
			return Vector2i(event.tick, event.amount)
	return NO_LEVEL


func _microskill(index: int) -> MicroskillDef:
	var ids: Array[StringName] = Content.microskill_ids()
	return Content.microskill(ids[index]) if index >= 0 and index < ids.size() else null


## The name of the guardian of [param stage] in the area the events are in.
func _guardian(stage: int) -> String:
	var def: MonsterDef = Content.monster(EncounterRoll.guardian_at(Content.area(_area), stage))
	return def.display_name if def != null else "guardian"


## [param stage] of the area the events are in, as the screen names it.
func _place(stage: int) -> String:
	return PlaceText.of(_area, stage)
