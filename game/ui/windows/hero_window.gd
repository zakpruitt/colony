class_name HeroWindow
extends UiWindow
## One hero's window: the hero's sheet as a window on the UI layer, one per place in the line
## and one for the bench, any of them open at once, so two heroes can be read side by side.
## [HeroWindows] makes them and opens them; the window's id is [code]hero_<n>[/code], n the place
## in the line from 0, or [constant HeroWindows.BENCH_ID]. [method show_hero] makes it another
## hero's, keeping its place on the screen and its tab.
##
## The title bar carries the class's name in bold, in the class's colour while the window is in
## front and [code]soft[/code] behind; the name is written nowhere else. Under it a header always
## shows, as the hero's frame does: the class portrait at its own size in a 28x28 box; right of
## it the role in [code]soft[/code] and what the hero is doing now in [code]bone[/code]
## ([code]At Camp[/code] for a benched hero, whose health shows full), and [code]Level N[/code]
## at the right in plain [code]bone[/code]; under them health and experience share a row, each a
## caption and its numbers over a line: health a 6-pixel line of the class's colour that trails
## and glints ([HeroReadout]), experience a 2-pixel [code]soft[/code] one. The portrait is the
## class the hero looks like ([method HeroClassDef.look]). Under the header the one row of tabs,
## each opening one [enum Page]: Stats ([HeroStatsTab]), Talents ([HeroAbilitiesTab]) and Skills
## ([HeroSkillsTab]); their keys are told in the tabs' and the close button's tooltips. A gold
## [UiBadge] on the Talents tab counts the hero's unspent talent and paragon points, and one on
## the Skills tab the microskills it learned since its Skills tab was last open. Each window
## keeps its own tab.
##
## Every value is read from the simulation at each [method advance], so nothing goes stale across
## a level up, a command or a crowded frame. It is laid out by hand ([WindowText]), the same size
## on every tab and for every hero, so windows line up when compared. In a room too short for its
## tallest tab (960x540), [HeroWindows] makes it shorter and the tabs' content scrolls inside it
## ([member scroll]); the Talents tab's top row (its points, the reset, its question and answers)
## stands above what scrolls, so it always shows. The window is as tall as its tallest tab needs,
## with [constant FOOT] pixels under the last row of the tallest column of the tree.

## The window's tabs, in order.
enum Page { STATS, TALENTS, SKILLS }

## The tab names, in [enum Page] order.
const TAB_NAMES: Array[String] = ["Stats", "Talents", "Skills"]
## The width of the window's content, in UI pixels: two windows fit side by side in 1280 of room.
const WIDTH: float = 600.0
## The portrait's box, as on the hero's frame, the portrait's own size, and the left edge of the
## header's words beside it.
const PORTRAIT_BOX: Rect2 = Rect2(0, 0, 28, 28)
const PORTRAIT_SIZE: Vector2 = Vector2(16, 16)
const TEXT_X: float = 36.0
## The header's lines: the role, what it does and the level; the health and XP numbers; and their
## lines under them.
const ROLE_Y: float = 0.0
const NUMBERS_Y: float = 14.0
const BARS_Y: float = 28.0
const HEALTH_BAR_HEIGHT: float = 6.0
const XP_BAR_HEIGHT: float = 2.0
## UI pixels between two things on a line, and between the health half and the XP half.
const GAP: float = 12.0
## The row of tabs, the space between tabs (room for a badge on a tab's corner), the line under
## the row, and the top of a tab's content.
const TABS_Y: float = 42.0
const TAB_GAP: float = 16.0
const TAB_LINE_Y: float = TABS_Y + UiTheme.BUTTON_HEIGHT + 3.0
const PAGE_Y: float = TAB_LINE_Y + 6.0
## The room a scroll bar takes at the right of the tabs' content, when it scrolls.
const SCROLL_ROOM: float = 12.0
## UI pixels from the last row of the tree's tallest column to the window's edge, and the part of
## them the window's own margin and border give.
const FOOT: float = 8.0
const FRAME_FOOT: float = UiTheme.WINDOW_PAD + 1.0
## What each tab's tooltip says it holds; its keys follow.
const TAB_TIPS: Array[String] = [
	"What the hero can do, and what raises it.",
	"The hero's talent tree and paragon points.",
	"The small skills that open quests.",
]
## The role of each class, in one word.
const ROLE_WORDS: Dictionary[HeroClassDef.Role, String] = {
	HeroClassDef.Role.TANK: "Tank",
	HeroClassDef.Role.MELEE: "Striker",
	HeroClassDef.Role.RANGED: "Caster",
	HeroClassDef.Role.HEALER: "Healer",
}
## What a benched hero is doing.
const BENCH_WORDS: String = "At Camp"
## What a hero is doing in each expedition state (fighting is worked out from the battle).
const DOING_WORDS: Dictionary[Expedition.State, String] = {
	Expedition.State.TRAVELLING: "Walking",
	Expedition.State.RESTING: "Resting",
	Expedition.State.CLIMBING: "Moving on",
	Expedition.State.REVIVING: "Recovering",
}
## What a hero who has fallen is doing: the one state word that blinks.
const DOWN_WORDS: String = "Down"

## The hero this window is for.
var hero_id: int = -1
## The open tab (or the one that will be open when the window next opens), one of [enum Page].
var pages: UiChoice
## The window's words and numbers, and their colours.
var readout: HeroReadout
## The hero's class portrait, at its own size; a skull while the hero is down.
var portrait: TextureRect
## The class's name: the title bar's.
var class_label: Label
## The tab buttons, in [enum Page] order; the open tab's is lit.
var tab_buttons: Array[UiButton] = []
## The badges on the Talents and Skills tabs.
var talents_tag: UiBadge
var skills_tag: UiBadge
## The three tabs' contents.
var stats: HeroStatsTab
## The Talents tab, and [member points], its top row and paragon medallions.
var abilities: HeroAbilitiesTab
var points: TalentPoints
var skills: HeroSkillsTab
## How many times the header's portrait box and bars have been drawn. Tests read it.
var body_draws: int = 0
## What the last draw of the body gave [UiBar] to paint: the health bar's box then the
## experience line's, and each one's colour. Tests read them.
var bars_drawn: Array[Rect2] = []
var bar_colours: PackedColorArray = []
## Holds the tabs' content under the tab row; it scrolls when the window is shorter than the
## tallest tab needs.
var scroll: ScrollContainer

var _simulation: Simulation
var _tip: UiTip
var _holder: Control
var _body: Control
var _pages: Array[Control] = []
var _icons: PixelSheet
## How many microskills the hero had when its Skills tab was last open (or the window was made).
var _skills_seen: int = 0
var _values: Dictionary[StringName, Label] = {}
var _health: EasedValue = EasedValue.new(HeroFrameView.EASE_SECONDS)
var _xp: EasedValue = EasedValue.new(HeroFrameView.EASE_SECONDS)
var _down: bool = false
## The share of its health the line heads for, as last read; below 0 before the first read.
var _health_goal: float = -1.0
var _xp_goal: float = 0.0
## The part of the class's icon sheet the portrait shows.
var _portrait_part: StringName = &""
## What the header was last worded from, and the bars' values when last drawn.
var _shown: ShownValues = ShownValues.new()
var _drawn_health: float = -1.0
var _drawn_xp: float = -1.0
var _drawn_down: bool = false
## The trail and the glint the header was last drawn with, and whether that was the dim half of a
## low hero's blink.
var _drawn_trail: float = -1.0
var _drawn_glint: float = -1.0
var _drawn_dim: bool = false
## True while the window is the front one.
var _front: bool = false
## The name of the hero's colour: its class's.
var _tint: StringName = UiColours.BONE
## The name of the colour health lost trails in: the class's dim ([method HeroReadout.dim_of]).
var _trail_tint: StringName = UiColours.SOFT
## The hero's level when its microskills were last counted, and the count.
var _learned_at: int = -1
var _learned: int = 0


## The window of the [param place]th place in the line (from 0; -1 for the bench), showing
## [param hero]; [param tip] gives its controls their tooltips (may be null).
func _init(simulation: Simulation, hero: Hero, place: int, tip: UiTip) -> void:
	var body := Control.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	super(HeroWindows.id_for(place), hero.def().display_name, body)
	on_bar = false
	class_label = title_label
	close_tip = (
		"Close (%s or %s)\n%s next hero"
		% [KeyBook.label(&"close_hero"), KeyBook.label(&"close"), KeyBook.label(&"next_hero")]
	)
	var tabs: Array[int] = []
	tabs.assign(Page.values())
	pages = UiChoice.new(tabs)
	pages.picked.connect(_on_page_picked)
	readout = HeroReadout.new(self)
	_simulation = simulation
	_tip = tip
	_body = body
	hero_id = hero.id
	_tint = ClassTint.of(hero)
	_trail_tint = HeroReadout.dim_of(_tint)
	_icons = PixelSheet.load_sheet(HudFrame.ICONS_PATH)
	_skills_seen = hero.microskills().size()
	_build_header()
	_build_tabs(tip)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.position = Vector2(0, PAGE_Y)
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(scroll)
	_holder = Control.new()
	_holder.name = "Pages"
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(_holder)
	_build_pages(hero)
	set_body_height(body_height())
	body.draw.connect(_draw_body)
	open_changed.connect(_on_open_changed)
	_show_page()
	advance(0.0)


## Makes the window [param hero]'s: its title, header and tabs show that hero from now on, on the
## tab it had open, at the height it had, where it was. [HeroWindows] calls it when another hero
## stands at the window's place, or is asked for on the bench.
func show_hero(hero: Hero) -> void:
	hero_id = hero.id
	_tint = ClassTint.of(hero)
	_trail_tint = HeroReadout.dim_of(_tint)
	title = hero.def().display_name
	show_front(_front)
	_skills_seen = hero.microskills().size()
	_learned_at = -1
	_portrait_part = &""
	_shown = ShownValues.new()
	for page_box: Control in _pages:
		_holder.remove_child(page_box)
		page_box.queue_free()
	_body.remove_child(points.top_row)
	points.top_row.queue_free()
	_pages.clear()
	_build_pages(hero)
	set_body_height(_body.size.y)
	_show_page()
	advance(0.0)
	readout.snap_health(_health_goal)
	_xp.snap(_xp_goal)
	_body.queue_redraw()


## Shows the window in front or behind, as every window does, and its title in the class's colour
## in front, [code]soft[/code] behind.
func show_front(in_front: bool) -> void:
	super(in_front)
	_front = in_front
	WindowText.set_colour(title_label, _tint if in_front else UiColours.SOFT)


## The three tabs of [param hero], under the tab row; the Talents tab's top row stands above what
## scrolls, so a question always shows.
func _build_pages(hero: Hero) -> void:
	stats = HeroStatsTab.new(_simulation, hero.id, WIDTH)
	abilities = HeroAbilitiesTab.new(_simulation, hero.id, WIDTH, _tip)
	points = abilities.points
	skills = HeroSkillsTab.new(_simulation, hero.id, WIDTH)
	for page_box: Control in [stats, abilities, skills]:
		_holder.add_child(page_box)
		_pages.append(page_box)
	var row: Control = points.top_row
	abilities.remove_child(row)
	row.position = Vector2(0, PAGE_Y)
	_body.add_child(row)


## The height the content needs on its tallest tab: the Talents tab down to the foot of its tree,
## or of the hero's paragon medallions while they show, with [constant FOOT] pixels under it.
func body_height() -> float:
	var tallest: float = 0.0
	for page_box: Control in _pages:
		var tall: float = page_box.size.y
		if page_box == abilities:
			var hero: Hero = _hero()
			tall = abilities.base_height()
			if hero != null:
				tall = points.height_for(hero, tall)
			tall += FOOT - FRAME_FOOT
		tallest = maxf(tallest, tall)
	return PAGE_Y + tallest


## Makes the content [param height] UI pixels tall on every tab (so every hero's window is the
## same size), and the window as big as it then needs. Shorter than [method body_height], the
## tabs' content scrolls, with room at the right for the scroll bar.
func set_body_height(height: float) -> void:
	var short: bool = height < body_height() - 0.5
	var wide: float = WIDTH + (SCROLL_ROOM if short else 0.0)
	_body.custom_minimum_size = Vector2(wide, height)
	_body.size = _body.custom_minimum_size
	_lay_out_scroll()
	reset_size()
	fit_size()
	settle()


## True when the tabs' content is shorter than the open tab needs, so it scrolls.
func scrolls() -> bool:
	return _holder.custom_minimum_size.y > scroll.size.y + 0.5


## The window's height less its content's: the title bar and the margins.
func chrome_height() -> float:
	return size.y - _body.size.y


## Lays the window's frame out now (its title bar and margins are containers, which would
## otherwise wait for the next frame), so what it shows is where it is drawn at once.
func settle() -> void:
	var queue: Array[Node] = [self]
	while not queue.is_empty():
		var each: Node = queue.pop_front()
		if each is Container:
			each.notification(Container.NOTIFICATION_SORT_CHILDREN)
		queue.append_array(each.get_children())


## Brings the header and the open tab up to date with the hero and eases the bars, wording and
## drawing only what has changed. [HeroWindows] calls it every frame for every open window; tests
## call it.
func advance(delta: float) -> void:
	var hero: Hero = _hero()
	if hero == null:
		return
	var fighter: Combatant = _fighter(hero)
	var benched: bool = _is_benched(hero)
	var max_health: int = fighter.max_health if fighter != null else hero.max_health()
	var health: int = fighter.health if fighter != null else hero.health
	if benched:
		health = max_health
	_down = health <= 0 or (fighter != null and not fighter.is_alive())
	var was: float = _health_goal
	_health_goal = clampf(float(health) / float(maxi(max_health, 1)), 0.0, 1.0)
	_xp_goal = HeroFrameView.xp_progress(hero)
	readout.follow_health(was, _health_goal, delta)
	_xp.advance(_xp_goal, delta)
	_shown.begin()
	_shown.see(hero.level)
	_shown.see(hero.xp)
	_shown.see(health)
	_shown.see(max_health)
	_shown.see(_down)
	_shown.see(hero.talents_changed)
	_shown.see(_simulation.expedition.state)
	_shown.see(benched)
	_shown.see(fighter.target_id if fighter != null else -1)
	if _shown.changed():
		_show_header(hero, fighter, health, max_health)
	_refresh_page(delta)
	_refresh_tags(hero, delta)
	var part: StringName = &"skull" if _down else hero.def().look()
	if part != _portrait_part:
		_portrait_part = part
		portrait.texture = _icons.part(part) if _down else HeroPortrait.of(part)
	_blink()
	var dim: bool = readout.is_low() and FramePiece.blink_dim()
	var still: bool = _health.value == _drawn_health and _xp.value == _drawn_xp
	var trail: float = readout.trail()
	var glint: float = readout.glint_place()
	if not still or _down != _drawn_down or dim != _drawn_dim:
		_redraw_body(dim, trail, glint)
	elif trail != _drawn_trail or glint != _drawn_glint:
		_redraw_body(dim, trail, glint)


## Draws the header again, noting what it is drawn from.
func _redraw_body(dim: bool, trail: float, glint: float) -> void:
	_drawn_health = _health.value
	_drawn_xp = _xp.value
	_drawn_down = _down
	_drawn_dim = dim
	_drawn_trail = trail
	_drawn_glint = glint
	_body.queue_redraw()


## The colour that changes with no word changing: the state word of a hero down blinking.
func _blink() -> void:
	var doing: Label = _values[&"activity"]
	var dim: bool = doing.text == DOWN_WORDS and FramePiece.blink_dim()
	WindowText.set_colour(doing, UiColours.FAINT if dim else UiColours.BONE)


## Shows the chosen tab: its button is lit and only its content is shown, at its top.
func _on_page_picked() -> void:
	_show_page()
	_refresh_page(0.0)  # a hidden tab is not kept up to date: it is right the moment it shows
	var hero: Hero = _hero()
	if hero != null:
		_refresh_tags(hero)


## True when tab [param which] carries its tag: Talents when the hero has a talent or paragon
## point to spend, Skills when it learned a microskill since its Skills tab was last open.
func page_marked(which: Page) -> bool:
	match which:
		Page.TALENTS:
			return talents_tag.count > 0
		Page.SKILLS:
			return skills_tag.count > 0
	return false


## Puts one of the hero's paragon points into paragon stat [param index] (0-based), if the window
## is open on its Talents tab and the hero has a point; otherwise does nothing. The number keys
## call it on the front hero window.
func train_row(index: int) -> void:
	if is_open() and pages.chosen() == Page.TALENTS:
		points.spend_paragon(index)


## The talent and paragon points [param hero] has to spend (its frame's marker and its Talents
## tab's tag count them).
static func unspent(hero: Hero) -> int:
	return hero.talent_points() + hero.paragon.points()


## A distance in tiles as words: whole numbers without a decimal (7), others with one (6.5).
static func tiles(distance: float) -> String:
	if is_equal_approx(distance, roundf(distance)):
		return str(roundi(distance))
	return "%.1f" % distance


# --- Reading the simulation ------------------------------------------------------


func _hero() -> Hero:
	return _simulation.party.hero(hero_id) if _simulation != null else null


## True when [param hero] is on the bench, not going down.
func _is_benched(hero: Hero) -> bool:
	return _simulation.party.bench.has(hero)


## The hero's fighter in the battle under way, or null outside a fight.
func _fighter(hero: Hero) -> Combatant:
	var expedition: Expedition = _simulation.expedition
	if expedition.state != Expedition.State.FIGHTING or expedition.battle == null:
		return null
	if _is_benched(hero):
		return null
	return expedition.battle.combatant(hero.id)


# --- Building and laying out -----------------------------------------------------


func _build_header() -> void:
	portrait = TextureRect.new()
	portrait.name = "Portrait"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.size = PORTRAIT_SIZE
	portrait.position = PORTRAIT_BOX.position + ((PORTRAIT_BOX.size - PORTRAIT_SIZE) / 2.0).floor()
	_body.add_child(portrait)
	_add_line(&"level", UiColours.BONE, Vector2(0, ROLE_Y))
	_add_line(&"role", UiColours.SOFT, Vector2(TEXT_X, ROLE_Y))
	_add_line(&"activity", UiColours.BONE, Vector2(0, ROLE_Y))
	var health_caption: Label = WindowText.label("HealthCaption", "Health", UiColours.SOFT)
	health_caption.position = Vector2(TEXT_X, NUMBERS_Y)
	_body.add_child(health_caption)
	var xp_caption: Label = WindowText.label("XpCaption", "XP", UiColours.SOFT)
	xp_caption.position = Vector2(_half(), NUMBERS_Y)
	_body.add_child(xp_caption)
	_add_line(&"health", UiColours.BONE, Vector2(0, NUMBERS_Y))
	_add_line(&"most", UiColours.FAINT, Vector2(0, NUMBERS_Y))
	_add_line(&"xp", UiColours.SOFT, Vector2(0, NUMBERS_Y))


## The tab row: a button per tab, each telling its keys in its tooltip, and the two badges pinned
## to their tabs' corners.
func _build_tabs(tip: UiTip) -> void:
	var x: float = 0.0
	for i: int in TAB_NAMES.size():
		var tab: UiButton = WindowText.button("%sTab" % TAB_NAMES[i], TAB_NAMES[i])
		tab.position = Vector2(x, TABS_Y)
		tab.pressed.connect(pages.choose.bind(i))
		_body.add_child(tab)
		tab_buttons.append(tab)
		x += tab.size.x + TAB_GAP
		if tip != null:
			tip.attach(tab, "%s\n%s change tab" % [TAB_TIPS[i], KeyBook.label(&"tabs")])
	talents_tag = UiBadge.new()
	talents_tag.name = "TalentsTag"
	skills_tag = UiBadge.new()
	skills_tag.name = "SkillsTag"
	for tag: UiBadge in [talents_tag, skills_tag]:
		_body.add_child(tag)


func _add_line(key: StringName, colour: StringName, at: Vector2) -> void:
	var made: Label = WindowText.label(String(key).capitalize().replace(" ", ""), "", colour)
	made.position = at
	_body.add_child(made)
	_values[key] = made


## Words the header: the role, the level, the numbers and what the hero does.
func _show_header(hero: Hero, fighter: Combatant, health: int, max_health: int) -> void:
	var role: String = ROLE_WORDS.get(hero.def().role, "")
	_set_line(&"role", role)
	_set_line(&"level", "Level %d" % hero.level)
	_set_line(&"health", UiFormat.group_thousands(maxi(health, 0)))
	_set_line(&"most", " / %s" % UiFormat.group_thousands(max_health))
	_set_line(&"xp", HeroReadout.xp_words(hero))
	_set_line(&"activity", readout.activity(fighter))
	_lay_out_header()


## Brings the open tab up to date and runs its animations on by [param delta] seconds; the
## hidden two do nothing.
func _refresh_page(delta: float) -> void:
	match pages.chosen():
		Page.STATS:
			stats.refresh()
		Page.TALENTS:
			abilities.refresh(delta)
		Page.SKILLS:
			skills.refresh()
	_fit_holder()


func _set_line(key: StringName, text: String) -> void:
	WindowText.set_text(_values[key], text)


## Where the XP half of the numbers line starts.
func _half() -> float:
	return floorf(TEXT_X + (WIDTH - TEXT_X) / 2.0 + GAP / 2.0)


## Right-aligns the level and each number, and puts what the hero does after its role.
func _lay_out_header() -> void:
	var level: Label = _values[&"level"]
	level.position.x = WIDTH - level.size.x
	var role: Label = _values[&"role"]
	_values[&"activity"].position.x = TEXT_X + role.size.x + (GAP if role.size.x > 0 else 0.0)
	var most: Label = _values[&"most"]
	most.position.x = _half() - GAP - most.size.x
	var health: Label = _values[&"health"]
	health.position.x = most.position.x - health.size.x
	var xp: Label = _values[&"xp"]
	xp.position.x = WIDTH - xp.size.x


## Shows only the open tab's content and lights its button.
func _show_page() -> void:
	for i: int in _pages.size():
		_pages[i].visible = i == pages.chosen()
	for i: int in tab_buttons.size():
		tab_buttons[i].lit = i == pages.chosen()
	if scroll != null:
		_lay_out_scroll()
		scroll.scroll_vertical = 0


## Puts what scrolls under the tab row, or under the Talents tab's top row on that tab, down to the
## content's bottom.
func _lay_out_scroll() -> void:
	var on_talents: bool = pages.chosen() == Page.TALENTS
	var above: float = TalentPoints.ROW_HEIGHT if on_talents else 0.0
	points.top_row.visible = on_talents
	abilities.position = Vector2(0, -TalentPoints.ROW_HEIGHT)  # its own top row is above
	scroll.position = Vector2(0, PAGE_Y + above)
	scroll.custom_minimum_size = Vector2(_body.size.x, maxf(_body.size.y - scroll.position.y, 0.0))
	scroll.size = scroll.custom_minimum_size
	_fit_holder()


## Sizes the scrolled holder to the open tab, so the scroll bar reaches its end and no further.
func _fit_holder() -> void:
	var page: int = pages.chosen()
	var shown: Control = _pages[page] if page < _pages.size() else null
	var tall: float = shown.size.y if shown != null else 0.0
	if shown == abilities:
		tall += FOOT - FRAME_FOOT - TalentPoints.ROW_HEIGHT
	if _holder.custom_minimum_size != Vector2(WIDTH, tall):
		_holder.custom_minimum_size = Vector2(WIDTH, tall)
	if _holder.size != _holder.custom_minimum_size:
		_holder.size = _holder.custom_minimum_size


## Brings the two badges up to date with [param hero] (counting what the open Skills tab shows as
## seen), pins each to its tab's top right corner and runs a shown one's pulse on by
## [param delta] seconds.
func _refresh_tags(hero: Hero, delta: float = 0.0) -> void:
	if hero.level != _learned_at:  # the microskills change only with the level
		_learned_at = hero.level
		_learned = hero.microskills().size()
	var learned: int = _learned
	if pages.chosen() == Page.SKILLS and is_open():
		_skills_seen = learned
	_pin(talents_tag, HeroWindow.unspent(hero), tab_buttons[Page.TALENTS], delta)
	_pin(skills_tag, maxi(learned - _skills_seen, 0), tab_buttons[Page.SKILLS], delta)


## Shows [param count] on [param tag] while above 0, on the top right corner of [param tab], its
## pulse run on by [param delta] seconds.
static func _pin(tag: UiBadge, count: int, tab: UiButton, delta: float) -> void:
	tag.count = count
	var shown: bool = count > 0
	if tag.visible != shown:
		tag.visible = shown
	var at: Vector2 = Vector2(tab.position.x + tab.size.x - 6.0, tab.position.y - 6.0)
	if tag.position != at:
		tag.position = at
	if shown:
		tag.advance(delta)


## The portrait's box as on the hero's frame, the line under the tabs, the health line in the
## class's colour with the health lost trailing behind it, and the experience line beside it.
func _draw_body() -> void:
	body_draws += 1
	_paint(PORTRAIT_BOX, readout.portrait_edge())
	_paint(PORTRAIT_BOX.grow(-1.0), UiColours.colour(UiColours.MID))
	_paint(Rect2(0, TAB_LINE_Y, WIDTH, 1), UiColours.colour(UiColours.EDGE))
	var health: Color = readout.health_colour()
	var filled: float = 0.0 if _down else _health.value
	var tube := Rect2(TEXT_X, BARS_Y, _half() - GAP - TEXT_X, HEALTH_BAR_HEIGHT)
	UiBar.draw_bar(_body, tube, filled, health, health, health, readout.glint_place())
	var lost: float = roundf(tube.size.x * readout.trail())
	var kept: float = roundf(tube.size.x * filled)
	if filled > 0.0:
		kept = maxf(kept, 1.0)
	if lost > kept:
		_paint(
			Rect2(tube.position.x + kept, BARS_Y, lost - kept, tube.size.y),
			UiColours.colour(_trail_tint)
		)
	var soft: Color = UiColours.colour(UiColours.SOFT)
	var thin := Rect2(_half(), BARS_Y, WIDTH - _half(), XP_BAR_HEIGHT)
	UiBar.draw_bar(_body, thin, _xp.value, soft, soft, soft)
	bars_drawn.assign([tube, thin])
	bar_colours = PackedColorArray([health, soft])


## Paints [param rect] in [param colour] on the header, noted while [UiBar] records, so a test
## reads every stroke of it.
func _paint(rect: Rect2, colour: Color) -> void:
	_body.draw_rect(rect, colour)
	if UiBar.recording:
		UiBar.painted.append(rect)
		UiBar.painted_colours.append(colour)


## A window just opened: laid out at once, every line read now and the bars at their values,
## not easing from where they were when it closed.
func _on_open_changed(_window: UiWindow) -> void:
	if not is_open():
		return
	settle()
	advance(0.0)
	readout.snap_health(_health_goal)
	_xp.snap(_xp_goal)
	_body.queue_redraw()
