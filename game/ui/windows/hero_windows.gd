class_name HeroWindows
extends Node
## The hero windows: one [HeroWindow] per place in the line, each a window on the UI layer
## registered with [UiWindows] as [code]hero_<n>[/code] (n the place, from 0), so they move,
## layer, close on [kbd]Esc[/kbd] and are remembered like any other window, and any of them can be
## open at once to compare heroes. Each shows the hero now at its place: when the four going down
## change, a window keeps its place on the screen and its tab and shows the hero come in.
##
## A benched hero has one window, [constant BENCH_ID], a hero window in every way, which shows the
## benched hero asked for last ([method open_hero]); it is made the first time one is asked for
## (or as the game starts, when the bench has heroes), and closes when its hero goes down. It
## neither counts toward nor takes the places below: it has its own, the cascade's next after
## the last place window's. The settings file keeps which hero it showed: left open, it opens
## again on that hero, or stays closed when that hero is not on the bench.
##
## A click on a hero's frame opens or closes its window ([method toggle]); [kbd]Tab[/kbd] opens the
## next hero's window and brings it to the front ([method open_next]); [kbd]Shift+Tab[/kbd] closes
## the front one ([WindowKeys]); Tab goes round the four going down only. Those keys,
## and [kbd]Q[/kbd], [kbd]E[/kbd] and [kbd]1[/kbd] to [kbd]3[/kbd], act on a hero window only
## while it is the front window of all ([method top]); the [Hud] passes them on.
##
## Every window is three quarters of the room wide ([method HeroWindow.width_in]), laid out again
## as the room changes. Places go by what is open, not by which hero: a window never dragged
## takes, as it opens, the first free place of a short list ([member _places]), free meaning no
## other undragged open hero window holds it. The list is worked out as a window opens or closes,
## from the frame as it stands ([method UiRoot.window_area]): the first centred in the room's
## width with its top at the area's top, each after it set down by [constant CASCADE] and right,
## the group moved left as far as the last of those open needs to end inside the room; the
## undragged open windows move with it. One open alone is as tall as its tallest tab, up to the
## whole area; with more, all are made short enough that the cascade stays clear of the foot
## (the ticker's line, the button bar and the frames), and their tabs' content scrolls.

## Emitted when a hero window opens or closes, or another comes to the front.
signal changed
## Emitted when hero [param hero_id]'s window opens.
signal opened(hero_id: int)

## The start of every hero window's id.
const PREFIX: String = "hero_"
## The window of a benched hero.
const BENCH_ID: StringName = &"hero_bench"
## How far each window of a cascade is set from the one before: down by more than a title bar's
## height, so each title shows whole; less sideways when the room is too narrow for that.
const CASCADE: Vector2 = Vector2(64, 28)
## Every this many ranks of a paragon stat gets a banner.
const PARAGON_BANNER_EVERY: int = 10
## The events that change a hero's stats while its Hero tab shows: a level (the hero's own), an
## upgrade (every hero's). A paragon point is spent on the Talents tab, so never seen from Hero.
const STAT_KINDS: Array[SimEvent.Kind] = [SimEvent.Kind.LEVEL_UP, SimEvent.Kind.UPGRADE_BOUGHT]

var _ui: UiRoot
var _simulation: Simulation
var _tip: UiTip
## What each hero wears, handed to every window made.
var _looks: HeroLooks
## The window of each place in the line, in order.
var _field: Array[HeroWindow] = []
## The bench's window, or null until a benched hero's is first asked for.
var _bench: HeroWindow
## Every window: the field's, then the bench's once it is made.
var _all: Array[HeroWindow] = []
## The content height every window needs to show its tallest tab whole.
var _tallest: float = 0.0
## The places an undragged hero window can take, in the order they are taken, for this room.
var _places: Array[Vector2] = []
## The place each open, undragged hero window holds (an index into [member _places]).
var _place_of: Dictionary[HeroWindow, int] = {}


func _init() -> void:
	name = "HeroWindows"


## The window id of the window of the [param place]th place in the line, from 0
## ([code]&"hero_0"[/code]); [constant BENCH_ID] for a place below 0.
static func id_for(place: int) -> StringName:
	return StringName(PREFIX + str(place)) if place >= 0 else BENCH_ID


## Call once, after the layer's windows exist: makes a window per hero of [param simulation],
## each the same size, and registers it with [param ui]'s windows. [param tip] gives the windows'
## controls their tooltips (may be null). The windows hear [param world]'s events (none with null).
func setup(simulation: Simulation, ui: UiRoot, tip: UiTip, world: World = null) -> void:
	_simulation = simulation
	_ui = ui
	_tip = tip
	_looks = world.looks if world != null else null
	if world != null:
		(
			world
			. listeners
			. hear(
				_on_sim_event,
				[
					SimEvent.Kind.HERO_FIELDED,
					SimEvent.Kind.TALENT_TAKEN,
					SimEvent.Kind.PARAGON_SPENT,
					SimEvent.Kind.MICROSKILL_LEARNED,
					SimEvent.Kind.LEVEL_UP,
					SimEvent.Kind.UPGRADE_BOUGHT,
					SimEvent.Kind.COSMETIC_BOUGHT,
				]
			)
		)
	var heroes: Array[Hero] = simulation.party.heroes
	for i: int in heroes.size():
		var made := HeroWindow.new(simulation, heroes[i], i, tip, _width())
		made.looks = _looks
		_field.append(made)
		_all.append(made)
		_tallest = maxf(_tallest, made.body_height())
	for made: HeroWindow in _field:
		_register(made)
	if not simulation.party.bench.is_empty():
		_make_bench(simulation.party.bench[0])
	place_defaults()
	for made: HeroWindow in _all:
		made.place_at(made.default_place, Vector2(ui.room()))
	ui.windows.changed.connect(_on_windows_changed)


## Registers [param made] with the layer's windows, as tall as every other.
func _register(made: HeroWindow) -> void:
	made.set_body_height(_tallest)  # every hero's window the same size, to compare
	_ui.windows.register(made)
	made.settle()
	made.open_changed.connect(_on_open_changed.bind(made))
	made.moved.connect(_on_moved.bind(made))


## Makes the bench's window, showing [param hero].
func _make_bench(hero: Hero) -> void:
	_bench = HeroWindow.new(_simulation, hero, -1, _tip, _width())
	_bench.looks = _looks
	_all.append(_bench)
	if _bench.body_height() > _tallest:
		_tallest = _bench.body_height()
		_set_heights(_tallest)
	_ui.windows.showing[BENCH_ID] = func() -> int: return _bench.hero_id
	_ui.windows.bring_back[BENCH_ID] = _bring_back
	_register(_bench)


## Works out each hero window's width and height for the room the layer has now and the places
## they take (see the class description); an open window keeps the place it holds.
func place_defaults() -> void:
	if _ui == null or _all.is_empty():
		return
	if _all[0].content_width != _width():
		_tallest = 0.0
		for made: HeroWindow in _all:
			made.set_width(_width())
			_tallest = maxf(_tallest, made.body_height())
	_fit_heights()
	_lay_places()


## The width of a hero window's content in the layer's room.
func _width() -> float:
	return HeroWindow.width_in(Vector2(_ui.room()))


## Makes every hero window as tall as its tallest tab, or short enough that the cascade of the
## windows open stays above the foot; their tabs' content then scrolls. True when that made them
## taller.
func _fit_heights() -> bool:
	var steps: int = maxi(_open_count(), 1) - 1
	var room_for: float = _ui.window_area().size.y - CASCADE.y * steps - _all[0].chrome_height()
	var height: float = clampf(room_for, 0.0, _tallest)
	var was: float = _all[0].size.y - _all[0].chrome_height()
	_set_heights(height)
	return height > was + 0.5


## How many hero windows are open.
func _open_count() -> int:
	var count: int = 0
	for shown: HeroWindow in _all:
		if shown.is_open():
			count += 1
	return count


## The highest place an open, undragged hero window holds, counting each about to take one as
## taking the next; -1 for none.
func _last_held() -> int:
	var last: int = -1
	for shown: HeroWindow in _place_of:
		if shown.is_open() and not shown.placed:
			last = maxi(last, _place_of[shown])
	for shown: HeroWindow in _field:
		if shown.is_open() and not shown.placed and not _place_of.has(shown):
			last += 1
	return last


## Works out the places of [member _places] from the frame as it stands now: the first centred
## in the room's width at the area's top, each after it set down and right, the group moved left
## as far as the last place held needs to end inside the room.
func _lay_places() -> void:
	var area: Rect2 = _ui.window_area()
	var room: float = float(_ui.room().x)
	var window_size: Vector2 = _all[0].size
	var steps: int = maxi(_field.size() - 1, 0)
	var sideways: float = (room - window_size.x) / maxf(steps, 1)
	var step := Vector2(floorf(clampf(sideways, 0.0, CASCADE.x)), CASCADE.y)
	var last: float = step.x * clampi(_last_held(), 0, steps)
	var centred: float = floorf((room - window_size.x) / 2.0)
	var first := Vector2(maxf(minf(centred, room - window_size.x - last), 0.0), area.position.y)
	_places.clear()
	for k: int in _field.size():
		var place: Vector2 = first + step * k
		place.y = maxf(minf(place.y, area.end.y - window_size.y), area.position.y)
		_places.append(place)
	for made: HeroWindow in _field:
		made.default_place = _places[_place_of.get(made, 0)].round()
	if _bench != null:
		# Its own place, which no place window counts or takes: the cascade's next.
		var place: Vector2 = first + step * _field.size()
		place.x = maxf(minf(place.x, room - window_size.x), 0.0)
		place.y = maxf(minf(place.y, area.end.y - window_size.y), area.position.y)
		_bench.default_place = place.round()


## Makes every hero window's content [param height] UI pixels tall.
func _set_heights(height: float) -> void:
	for made: HeroWindow in _all:
		made.set_body_height(height)


## Brings every open window up to date with the simulation. The HUD calls it every frame.
func advance(delta: float) -> void:
	var taller: float = _tallest
	for shown: HeroWindow in _all:
		if shown.is_open():
			shown.advance(delta)
			taller = maxf(taller, shown.body_height())
	if taller > _tallest + 0.5:  # a hero's paragon medallions came: every window grows to them
		_tallest = taller
		place_defaults()


## The window showing hero [param hero_id], or null.
func window_of(hero_id: int) -> HeroWindow:
	for shown: HeroWindow in _all:
		if shown.hero_id == hero_id:
			return shown
	return null


## Opens hero [param hero_id]'s window and brings it to the front: its place's window when it is
## going down, else the bench window showing it. Does nothing for an id not in the colony.
func open_hero(hero_id: int) -> void:
	for hero: Hero in _simulation.party.bench:
		if hero.id != hero_id:
			continue
		if _bench == null:
			_make_bench(hero)
			place_defaults()
			_bench.place_at(_bench.default_place, Vector2(_ui.room()))
		elif _bench.hero_id != hero_id:
			_bench.show_hero(hero)
			_ui.windows.save()
	open(hero_id)


## Has the bench's window show benched hero [param hero_id]; false when it is not on the bench.
func _bring_back(hero_id: int) -> bool:
	if not _benched(hero_id):
		return false
	if _bench.hero_id != hero_id:
		_bench.show_hero(_simulation.party.hero(hero_id))
	return true


## Each window shows the hero now at its place, and the bench's closes once its hero goes down.
func _follow_party() -> void:
	var heroes: Array[Hero] = _simulation.party.heroes
	for i: int in mini(heroes.size(), _field.size()):
		if _field[i].hero_id != heroes[i].id:
			_field[i].show_hero(heroes[i])
	if _bench != null and _bench.is_open() and not _benched(_bench.hero_id):
		_bench.close()
	changed.emit()


func _benched(hero_id: int) -> bool:
	for hero: Hero in _simulation.party.bench:
		if hero.id == hero_id:
			return true
	return false


## Opens hero [param hero_id]'s window in front of every other, on tab [param page] if given
## (one of [enum HeroWindow.Page]), else on the tab it had.
func open(hero_id: int, page: int = -1) -> void:
	var shown: HeroWindow = window_of(hero_id)
	if shown == null:
		return
	if page >= 0:
		shown.pages.choose(page)
	_ui.windows.open_window(shown.window_id)
	shown.advance(0.0)
	changed.emit()


## Opens hero [param hero_id]'s window, or closes it if it is open.
func toggle(hero_id: int) -> void:
	if is_open(hero_id):
		window_of(hero_id).close()
	else:
		open(hero_id)


## Opens the window of the hero after the front hero window's (the first hero's when none is
## open), wrapping, and brings it to the front, whatever window is in front; the others stay as
## they are (Tab with the shop or the tally in front still steps through the heroes).
func open_next() -> void:
	if _field.is_empty():
		return
	var shown: HeroWindow = front()
	var index: int = _field.find(shown) if shown != null else -1
	open(_field[(index + 1) % _field.size()].hero_id)


## Closes every hero window.
func close_all() -> void:
	for shown: HeroWindow in _all:
		shown.close()


## The front window of all (any open window, not only hero windows) when it is a hero window,
## else null: the keys reach a hero window only then.
func top() -> HeroWindow:
	return (_ui.windows.front() if _ui != null else null) as HeroWindow


## The open hero window in front of every other hero window, or null when none is open.
func front() -> HeroWindow:
	var order: Array[UiWindow] = _ui.windows.order() if _ui != null else []
	for index: int in range(order.size() - 1, -1, -1):
		var shown: HeroWindow = order[index] as HeroWindow
		if shown != null and shown.is_open():
			return shown
	return null


## True while hero [param hero_id]'s window is open; with -1, while any hero window is.
func is_open(hero_id: int = -1) -> bool:
	if hero_id < 0:
		return not open_ids().is_empty()
	var shown: HeroWindow = window_of(hero_id)
	return shown != null and shown.is_open()


## The heroes whose windows are open, in the party's order, then the benched hero's.
func open_ids() -> Array[int]:
	var made: Array[int] = []
	for shown: HeroWindow in _all:
		if shown.is_open():
			made.append(shown.hero_id)
	return made


## Marks a gain the world just reported, through the layer's [UiMoment]: a node taken bursts on
## its open tab and a banner names it ([method _on_node_taken]); a paragon point spent flashes its
## cell and bursts the medallion on the open tab, with a banner every tenth rank; a microskill
## learned gets a banner, and a burst of its slot and a flash of its name on its card while the
## hero's window is open on Hero (at camp no banner, and the burst makes no sound); a level or an
## upgrade flashes the stat values it changed on an open Hero tab; a cosmetic a Looks page bought
## bursts its row there. Nothing starts for an event that may not animate: the windows show the end
## state all the same.
func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.HERO_FIELDED:
		_follow_party()
		return
	var moment: UiMoment = _ui.moment if _ui != null else null
	if moment == null:
		return
	if event.kind == SimEvent.Kind.COSMETIC_BOUGHT:
		for shown: HeroWindow in _all:
			shown.looks_page.bought(event, moment)
		return
	match event.kind:
		SimEvent.Kind.TALENT_TAKEN:
			_on_taken(event, moment)
		SimEvent.Kind.PARAGON_SPENT:
			_on_paragon(event, moment)
		SimEvent.Kind.MICROSKILL_LEARNED:
			_on_microskill(event, moment)
	if event.kind in STAT_KINDS and moment.may_start(event):
		_flash_stats(event)


## The tooltip of a hero's frame, the one place it is built: [code]Click for details[/code], after
## the hero's statuses with their seconds left, [param statuses], when it has any.
static func frame_tip(statuses: String = "") -> String:
	if statuses.is_empty():
		return HeroFrameView.CLICK_TIP
	return "%s. %s" % [statuses, HeroFrameView.CLICK_TIP]


func _on_taken(event: SimEvent, moment: UiMoment) -> void:
	var hero: Hero = _simulation.party.hero(event.source_id)
	if hero != null:
		_on_node_taken(hero, event, moment)


## A node of a class of four abilities taken: on the hero's open tab it bursts, and a banner
## names it ([code]Tinker learned Cluster[/code]) with the first sentence of what it does,
## under its ability's picture.
func _on_node_taken(hero: Hero, event: SimEvent, moment: UiMoment) -> void:
	var augment: AugmentDef = AbilityTree.augment_of(event.ability_id)
	var ability: AbilityDef = Content.ability(event.ability_id)
	if augment == null and ability == null:
		return
	var shown: HeroWindow = _showing(event.source_id, HeroWindow.Page.TALENTS)
	if shown != null and shown.abilities != null and moment.may_start(event):
		shown.advance(0.0)  # the node shown taken before it bursts
		var node: AbilityNode = shown.abilities.node(event.ability_id)
		if node != null:
			moment.burst(node, event)
	var said: String = augment.description if augment != null else ability.description
	var headline: String = (
		"%s learned %s" % [hero.def().display_name, HeroAbilitiesTab.node_name(event.ability_id)]
	)
	var picture: StringName = AbilityTree.ability_of(event.ability_id)
	moment.announce(picture, headline, first_sentence(said), event)


func _on_paragon(event: SimEvent, moment: UiMoment) -> void:
	var hero: Hero = _simulation.party.hero(event.source_id)
	var ids: Array[StringName] = Content.training_ids()
	if hero == null or event.target_id < 0 or event.target_id >= ids.size():
		return
	var shown: HeroWindow = window_of(event.source_id)
	var cells: int = shown.points.paragon_cells.size() if shown != null else 0
	if event.target_id < cells and moment.may_start(event):
		var cell: ParagonCell = shown.points.paragon_cells[event.target_id]
		cell.start_flash()  # whatever the window shows: the point may land after a tab is changed
		if shown.is_open() and shown.pages.chosen() == HeroWindow.Page.TALENTS:
			shown.advance(0.0)  # the count up before it bursts
			moment.burst(cell.medallion, event)
	var rank: int = event.amount
	if rank > 0 and rank % PARAGON_BANNER_EVERY == 0:
		var def: TrainingDef = Content.training(ids[event.target_id])
		var headline: String = (
			"%s: %s %d, %s"
			% [hero.def().display_name, def.display_name, rank, ParagonCell.total_text(def, rank)]
		)
		moment.announce(def.id, headline, "%s for every point." % def.description, event)


func _on_microskill(event: SimEvent, moment: UiMoment) -> void:
	var hero: Hero = _simulation.party.hero(event.source_id)
	var ids: Array[StringName] = Content.microskill_ids()
	if hero == null or event.target_id < 0 or event.target_id >= ids.size():
		return
	var skill: MicroskillDef = Content.microskill(ids[event.target_id])
	var at_camp: bool = _benched(hero.id)
	var shown: HeroWindow = _showing(event.source_id, HeroWindow.Page.HERO)
	if shown != null and moment.may_start(event):
		shown.advance(0.0)
		if shown.skills.cards[0].skill == skill:
			moment.burst(shown.skills.slot_of(skill.id), event, at_camp)
		shown.hero_page.flash_skill(skill)
	if at_camp:
		return
	var headline: String = "%s learned %s" % [hero.def().display_name, skill.display_name]
	moment.announce(skill.id, headline, _sentence(skill.description), event)


## Flashes the stat values [param event] changed on each hero window open on its Hero tab: the
## hero's own for a level, every hero's for an upgrade.
func _flash_stats(event: SimEvent) -> void:
	for shown: HeroWindow in _all:
		var everyone: bool = event.kind == SimEvent.Kind.UPGRADE_BOUGHT
		if (everyone or shown.hero_id == event.target_id) and shown == _showing(shown.hero_id):
			shown.hero_page.flash_stats()


## Hero [param hero_id]'s window when it is open on tab [param page], else null.
func _showing(hero_id: int, page: HeroWindow.Page = HeroWindow.Page.HERO) -> HeroWindow:
	var shown: HeroWindow = window_of(hero_id)
	if shown == null or not shown.is_open() or shown.pages.chosen() != page:
		return null
	return shown


## The first sentence of [param text]: up to the first full stop followed by a space, or all of it.
static func first_sentence(text: String) -> String:
	var at: int = text.find(". ")
	return text if at < 0 else text.left(at + 1)


## [param text] as a sentence: its first letter capital, a full stop at its end.
static func _sentence(text: String) -> String:
	if text.is_empty():
		return ""
	var made: String = UiFormat.capital(text)
	return made if made.ends_with(".") else made + "."


## A hero window opened or closed: one never dragged takes the first free place as it opens.
func _on_open_changed(_window: UiWindow, shown: HeroWindow) -> void:
	if shown.is_open():
		_fit_heights()
		_lay_places()  # from the frame as it stands as the window opens
		if not shown.placed:
			_take_place(shown)
		_move_held(shown)
		opened.emit(shown.hero_id)
	else:
		if not shown.is_closing():  # one closing keeps its place until it is gone
			_place_of.erase(shown)
		_fit_heights()
		_close_up()
	changed.emit()


## Puts every open, undragged hero window but [param skip] at the place it holds, as worked out
## now: the group moves as a whole as its count changes.
func _move_held(skip: HeroWindow) -> void:
	for shown: HeroWindow in _field:
		if shown != skip and shown.is_open() and not shown.placed and _place_of.has(shown):
			shown.place_at(shown.default_place, Vector2(_ui.room()))
	if _bench != null and _bench != skip and _bench.is_open() and not _bench.placed:
		_bench.place_at(_bench.default_place, Vector2(_ui.room()))


## After a close, the open hero windows never dragged take the first places again in the order
## they held them, so their cascade stays whole, in the room and above the foot.
func _close_up() -> void:
	var holding: Array[HeroWindow] = []
	for shown: HeroWindow in _field:
		if shown.is_open() and not shown.placed and _place_of.has(shown):
			holding.append(shown)
	holding.sort_custom(
		func(a: HeroWindow, b: HeroWindow) -> bool: return _place_of[a] < _place_of[b]
	)
	for index: int in holding.size():
		_place_of[holding[index]] = index
	_lay_places()  # for the places now held
	_move_held(null)


## A hero window was dragged: it holds no place of the list any more.
func _on_moved(_window: UiWindow, shown: HeroWindow) -> void:
	_place_of.erase(shown)


## The windows changed (one came to the front, or every place was reset): an open window never
## dragged that holds no place takes one.
func _on_windows_changed() -> void:
	for shown: HeroWindow in _field:
		if shown.is_open() and not shown.placed and not _place_of.has(shown):
			_take_place(shown)
	changed.emit()


## Puts [param shown] at the first place no other open, undragged hero window holds.
func _take_place(shown: HeroWindow) -> void:
	if shown == _bench:
		shown.place_at(shown.default_place, Vector2(_ui.room()))
		return  # the bench window has a place of its own
	if _places.is_empty():
		return
	var held: Array[int] = []
	for other: HeroWindow in _place_of:
		if other != shown and (other.is_open() or other.is_closing()):
			held.append(_place_of[other])
	var index: int = 0
	while held.has(index) and index < _places.size() - 1:
		index += 1
	_place_of[shown] = index
	shown.default_place = _places[index].round()
	shown.place_at(shown.default_place, Vector2(_ui.room()))
