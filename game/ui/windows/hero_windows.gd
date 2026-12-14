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
## neither counts toward nor takes the places below: it has its own, cascaded on the first.
##
## A click on a hero's frame opens or closes its window ([method toggle]); [kbd]Tab[/kbd] opens the
## next hero's window and brings it to the front ([method open_next]); [kbd]Shift+Tab[/kbd] closes
## the front one ([WindowKeys]); Tab goes round the four going down only. Those keys,
## and [kbd]Q[/kbd], [kbd]E[/kbd] and [kbd]1[/kbd] to [kbd]3[/kbd], act on a hero window only
## while it is the front window of all ([method top]); the [Hud] passes them on.
##
## Places go by what is open, not by which hero: a window never dragged takes, as it opens, the
## first free place of a short list ([member _places]), free meaning no other undragged open hero
## window holds it. When the room is wide enough for two windows side by side (1280x720), the list
## is the left column, the right column, then a cascade from the left; so any two heroes compare
## side by side. In a narrower room (960x540) it is a cascade from the top left, each set right of
## the one before and every other one down, so every title shows; there the windows are made short
## enough that two of them stay clear of the frames' line, their tabs' content scrolls, and the
## cascade keeps clear of the button bar.

## Emitted when a hero window opens or closes, or another comes to the front.
signal changed
## Emitted when hero [param hero_id]'s window opens.
signal opened(hero_id: int)

## The start of every hero window's id.
const PREFIX: String = "hero_"
## The window of a benched hero.
const BENCH_ID: StringName = &"hero_bench"
## UI pixels between windows, and between them and the room's edges.
const GAP: float = 8.0
## How far each window of a cascade is set from the one before (less sideways when the room is
## too narrow for that and the button bar).
const CASCADE: Vector2 = Vector2(64, 28)
## Every this many ranks of a paragon stat gets a banner.
const PARAGON_BANNER_EVERY: int = 10

var _ui: UiRoot
var _simulation: Simulation
var _tip: UiTip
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
	if world != null:
		world.listeners.hear(
			_on_sim_event,
			[
				SimEvent.Kind.HERO_FIELDED,
				SimEvent.Kind.TALENT_TAKEN,
				SimEvent.Kind.PARAGON_SPENT,
				SimEvent.Kind.MICROSKILL_LEARNED
			]
		)
	var heroes: Array[Hero] = simulation.party.heroes
	for i: int in heroes.size():
		var made := HeroWindow.new(simulation, heroes[i], i, tip)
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
	_bench = HeroWindow.new(_simulation, hero, -1, _tip)
	_all.append(_bench)
	if _bench.body_height() > _tallest:
		_tallest = _bench.body_height()
		_set_heights(_tallest)
	_register(_bench)


## Works out the places hero windows take for the room the layer has now, and each window's
## height (see the class description); an open window keeps the place it holds.
func place_defaults() -> void:
	if _ui == null or _all.is_empty():
		return
	var room := Vector2(_ui.room())
	var band: float = ceilf(_ui.world_to_ui(Vector2(0, HudFrame.TOP_BAND)).y) + GAP / 2.0
	var frames: float = floorf(_ui.world_to_ui(Vector2(0, _ui.frames_top())).y) - GAP / 2.0
	var bar: Rect2 = _ui.bar.rect_in(_ui.room()).grow(GAP / 2.0) if _ui.bar != null else Rect2()
	_set_heights(_tallest)
	var window_size: Vector2 = _all[0].size
	var left := Rect2(Vector2(GAP, band), window_size)
	var right := Rect2(Vector2(room.x - GAP - window_size.x, band), window_size)
	var side_by_side: bool = (
		room.x >= 2.0 * window_size.x + 3.0 * GAP
		and _clear(left, frames, bar)
		and _clear(right, frames, bar)
	)
	_places.clear()
	if side_by_side:
		_places.append(left.position)
		_places.append(right.position)
		for k: int in range(1, _field.size() - 1):
			# Set right and down from the left one, but never so far down it meets the frames.
			var place: Vector2 = left.position + CASCADE * k
			place.y = maxf(minf(place.y, frames - window_size.y), band)
			_places.append(place)
	else:
		# Two cascaded windows, one set down from the other, clear of the frames' line.
		var chrome: float = _all[0].chrome_height()
		_set_heights(minf(_tallest, frames - band - CASCADE.y - chrome))
		window_size = _all[0].size
		# The last of the cascade ends left of the button bar.
		var limit: float = (bar.position.x if bar.has_area() else room.x - GAP) - window_size.x
		var step: float = minf(CASCADE.x, floorf((limit - GAP) / maxf(_field.size() - 1, 1)))
		for k: int in _field.size():
			_places.append(Vector2(GAP + maxf(step, 0.0) * k, band + CASCADE.y * (k % 2)))
	for made: HeroWindow in _field:
		made.default_place = _places[_place_of.get(made, 0)].round()
	_place_bench(frames)


## The bench window's own place, which no place window counts or takes: set right and down from
## the first place, kept above the frames' line at [param frames].
func _place_bench(frames: float) -> void:
	if _bench == null or _places.is_empty():
		return
	var place: Vector2 = _places[0] + CASCADE
	place.y = maxf(minf(place.y, frames - _bench.size.y), _places[0].y)
	_bench.default_place = place.round()


## True when [param rect] is clear of the frames' line at [param frames] and of [param bar].
static func _clear(rect: Rect2, frames: float, bar: Rect2) -> bool:
	return rect.end.y <= frames and not (bar.has_area() and rect.intersects(bar))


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
	open(hero_id)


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
## its open tab and a banner names it ([method _on_node_taken]); a paragon point spent bursts
## its medallion, with a banner every tenth rank; a microskill learned gets a banner, and a burst on
## its card while the hero's window is open on Skills. Nothing starts for an event that may not
## animate: the windows show the end state all the same.
func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.HERO_FIELDED:
		_follow_party()
		return
	var moment: UiMoment = _ui.moment if _ui != null else null
	if moment == null:
		return
	match event.kind:
		SimEvent.Kind.TALENT_TAKEN:
			_on_taken(event, moment)
		SimEvent.Kind.PARAGON_SPENT:
			_on_paragon(event, moment)
		SimEvent.Kind.MICROSKILL_LEARNED:
			_on_microskill(event, moment)


## Starts the flash of paragon stat [param index] in hero [param hero_id]'s window (a point just
## went in).
func flash_paragon(hero_id: int, index: int) -> void:
	var shown: HeroWindow = window_of(hero_id)
	if shown != null:
		shown.points.flash_paragon(index)


## The tooltip of [param _hero]'s frame, the one place it is built: [code]Click for details[/code],
## after the hero's statuses with their seconds left, [param statuses], when it has any.
static func frame_tip(_hero: Hero, statuses: String = "") -> String:
	if statuses.is_empty():
		return HeroFrameView.CLICK_TIP
	return "%s. %s" % [statuses, HeroFrameView.CLICK_TIP]


func _on_taken(event: SimEvent, moment: UiMoment) -> void:
	var hero: Hero = _simulation.party.hero(event.source_id)
	if hero != null:
		_on_node_taken(hero, event, moment)


## A node of a class of four abilities taken: on the hero's open tab it bursts, and a banner
## names it ([code]Ranger learned Split Shaft[/code]) with the first sentence of what it does,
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
	var shown: HeroWindow = _showing(event.source_id, HeroWindow.Page.TALENTS)
	var cells: int = shown.points.paragon_cells.size() if shown != null else 0
	if event.target_id < cells and moment.may_start(event):
		shown.advance(0.0)  # the count up before it bursts
		moment.burst(shown.points.paragon_cells[event.target_id].medallion, event)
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
	var shown: HeroWindow = _showing(event.source_id, HeroWindow.Page.SKILLS)
	if shown != null and moment.may_start(event):
		shown.advance(0.0)
		for card: HeroSkillsTab.Card in shown.skills.cards:
			if card.skill == skill:
				moment.burst(card.slot, event)
	var headline: String = "%s learned %s" % [hero.def().display_name, skill.display_name]
	moment.announce(skill.id, headline, _sentence(skill.description), event)


## Hero [param hero_id]'s window when it is open on tab [param page], else null.
func _showing(hero_id: int, page: HeroWindow.Page) -> HeroWindow:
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
	var made: String = text.left(1).to_upper() + text.substr(1)
	return made if made.ends_with(".") else made + "."


## A hero window opened or closed: one never dragged takes the first free place as it opens.
func _on_open_changed(_window: UiWindow, shown: HeroWindow) -> void:
	if shown.is_open():
		if not shown.placed:
			_take_place(shown)
		opened.emit(shown.hero_id)
	elif not shown.is_closing():  # one closing keeps its place until it is gone
		_place_of.erase(shown)
	changed.emit()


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
