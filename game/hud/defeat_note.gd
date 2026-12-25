class_name DefeatNote
extends Node
## The defeat note: after a wipe, a small panel in the upper middle of the screen says
## what beat the party and where, the plainest true reason when there is one, and offers up to
## [constant MOST] things that would help, each a button one click away. It changes no rule.
##
## It listens to [signal World.sim_event]. Many ticks can arrive in one frame (a stall), so
## the depth and the safe depth of a defeat are never read from the expedition when its events
## arrive, which may be after the revival: they are the expedition's at the end of the last frame
## ([method advance]) moved on by each [code]DEPTH_CHANGED[/code] and
## [code]STABLE_DEPTH_REACHED[/code] since. A lost fight's
## [code]ENCOUNTER_ENDED[/code] names the chamber, whose survivors ([method Chambers.monsters_in],
## a read that changes nothing, of the chamber's own record, which keeps them until the party wins
## there) are the monsters alive when the last hero fell; [code]PARTY_WIPED[/code] then works out
## the first line ([method wipe_line]; [method journal_line] is the journal's), which says whether
## the heroes fell or the fight ran out of time. Only a recent wipe
## ([method World.is_recent]) is told: one from a stall or the time away is not, and leaves a note
## already showing unchanged. The note stays while the heroes are down and stand up
## again ([method FallenParty.is_telling]) and [constant LINGER_SECONDS] after, never counting down
## while the mouse is over it ([method point_at]), and whatever fight starts meanwhile; then its
## text steps down [constant FADE_COLOURS] and it goes. Text never fades by opacity.
##
## The suggestions follow what they are read from (the gold, points to spend, the order), except
## while the mouse is over the note: a click acts on what its button showed. They are worked out
## again only when that has changed, and the note is laid out again only when what it says, or
## where it stands, has: a frame of a note at rest does neither. Hold reads Holding only
## while the simulation's order is Hold, or has just been asked for. This node decides and
## [member panel], a [DefeatNoteView] on the sharp layer over every window, draws. It moves only
## in [method advance], so a test can step it exactly.

## What the note can suggest, in the order it prefers them.
enum Help { TALENTS, TRAIN, UPGRADE, HOLD }

## The most suggestions shown at once.
const MOST: int = 3
## The party this many depths or more below its safe depth is too deep: that is the reason given.
const TOO_DEEP: int = 2
## The font multiple of the WIPED banner ([CombatEffects]) in the middle of the screen; it pops one
## larger as it appears. The note's bottom keeps [constant WIPED_GAP] world pixels above it.
const WIPED_SCALE: int = 3
const WIPED_GAP: float = 6.0
## Seconds the note stays after the heroes stand, while the mouse is not over it.
const LINGER_SECONDS: float = 8.0
## Then the text steps down through these colours, each for FADE_STEP seconds,
## and the note goes.
const FADE_COLOURS: Array[StringName] = [UiColours.BONE, UiColours.SOFT, UiColours.FAINT]
const FADE_STEP: float = 0.2
## Each suggestion's tooltip: one plain sentence.
const TIPS: Dictionary[Help, String] = {
	Help.TALENTS: "Opens the Talents tab of a hero with talent points: new abilities to take.",
	Help.TRAIN: "Opens this hero's Talents tab: paragon points make one hero stronger for good.",
	Help.UPGRADE: "Opens the Camp: upgrades make the whole party stronger.",
	Help.HOLD: "Orders the party to stay away from guardians and grow stronger first.",
}

## The note seen, on the sharp layer; the lines and buttons are its children.
var panel: DefeatNoteView
## One button per suggestion slot, left to right; a slot with no suggestion is hidden.
var buttons: Array[UiButton] = []
## How many times the suggestions have been worked out: a note at rest works out none.
var suggested: int = 0
## The defeats in a row the first line counts. A sleep with the game open keeps it ([Main]).
var streak: Streak = Streak.new()
## The windows on the UI layer, whose cover hides the note's tooltip, and the hero windows Spend
## and Train open; null without a UI layer. The [Hud] hands them on as the layer gives them.
var windows: UiWindows:
	set(value):
		windows = value
		if value != null:
			value.over = panel
var hero_windows: HeroWindows

var _simulation: Simulation
var _world: World
## The shop Upgrade opens; null for none.
var _shop: ShopWindow
## The frame of the screen the note is laid out on until [method lift] lifts it onto [member _ui].
var _frame: Control
var _ui: UiRoot
## True while the note is told (see [method is_shown]).
var _on_screen: bool = false
## The lines of the defeat being told, the first and maybe a second.
var _lines: Array[String] = []
## The suggestions showing, in order.
var _helps: Array[Help] = []
## The hero the Train suggestion opens, or -1.
var _trainee: int = -1
## True from a recent wipe until the heroes stand.
var _telling: bool = false
## Seconds the note still lingers after the heroes stood, or -1 when not lingering.
var _linger: float = -1.0
## Seconds into the fade once the linger is over, or -1 when not fading.
var _fade: float = -1.0
## Where the mouse is, in screen pixels.
var _mouse: Vector2 = UiTip.NOWHERE
## The suggestions the buttons show, as last laid out, and the heroes Train and Spend talent
## points showed then.
var _shown: Array[Help] = []
var _shown_trainee: int = -1
var _shown_spender: int = -1
## The hero the Spend talent points suggestion opens, or -1.
var _spender: int = -1
## The guardian of the defeat being told (or &""): Hold is offered against it.
var _guardian: StringName = &""
## True once Hold here was pressed for this defeat: the button stays, whatever the order.
var _held: bool = false
## The tick Hold was asked for at, or -1: until the simulation steps, it reads Holding.
var _hold_asked: int = -1
## What the suggestions were last worked out from, and the cheapest upgrade's price then.
var _read_from: ShownValues = ShownValues.new()
var _cheapest: int = 0
## What the note was last laid out from, and the fade's colour it was last shown in.
var _laid_from: ShownValues = ShownValues.new()
var _colour: StringName = &""
## The top of the WIPED banner at its largest, from the middle of the screen.
var _wiped_top: float = FxText.box("WIPED", PixelText.SIZE * (WIPED_SCALE + 1)).position.y
## The depth and the safe depth as the events have told them so far.
var _depth_now: int = 0
var _safe_now: int = 0
## The area those depths are stages of.
var _area_now: StringName = &""
## The chamber of the fight just lost, as Vector2i(depth, index) (index -1 when none), the names
## of the monsters alive in it and its guardian (or &"").
var _lost_at: Vector2i = Vector2i(0, -1)
var _lost_names: Array[String] = []
var _lost_guardian: StringName = &""
## How many monsters the fight last begun had; 0 when it was over before it was heard of.
var _met: int = 0
## The last wipe worked out: the event, its first line, its depth, the safe depth then and its
## guardian (or &"").
var _wipe: SimEvent = null
var _wipe_line: String = ""
var _wipe_depth: int = 0
var _wipe_area: StringName = &""
var _wipe_safe: int = 0
var _wipe_guardian: StringName = &""
## True when several monsters were in the fight it was lost in.
var _wipe_by_several: bool = false


func _init() -> void:
	name = "DefeatNote"


## Call once, before the first advance. [param world] may be null (then nothing is told, as
## nothing is recent); [param shop] may be null (Upgrade then opens nothing), [param tip] gives the
## buttons their tooltips (may be null), and [param frame] is the frame of the screen the note is
## laid out on (null: the screen itself).
func setup(
	simulation: Simulation,
	world: World,
	shop: ShopWindow = null,
	tip: UiTip = null,
	frame: Control = null
) -> void:
	_simulation = simulation
	_world = world
	_shop = shop
	_frame = frame
	_area_now = simulation.expedition.place
	_count_met()
	panel = DefeatNoteView.new()
	buttons = panel.buttons
	for i: int in buttons.size():
		buttons[i].pressed.connect(press.bind(i))
		if tip != null:
			tip.attach(buttons[i], _tip.bind(i))
	if world != null:
		world.listeners.hear(
			_on_sim_event,
			[
				SimEvent.Kind.DEPTH_CHANGED,
				SimEvent.Kind.AREA_CHANGED,
				SimEvent.Kind.STABLE_DEPTH_REACHED,
				SimEvent.Kind.ENCOUNTER_STARTED,
				SimEvent.Kind.ENCOUNTER_ENDED,
				SimEvent.Kind.GUARDIAN_SLAIN,
				SimEvent.Kind.PARTY_WIPED
			]
		)
	advance(0.0)


## Follows the heroes standing up, runs the fade on by [param delta] seconds, and brings the
## suggestions and the note up to date where something changed. Called every frame by the HUD,
## after the world has told every event of the frame; tests call it.
func advance(delta: float) -> void:
	if _simulation == null:
		return
	# The world has told every event so far: the expedition's depths are those the events reached.
	_depth_now = _simulation.expedition.depth
	_safe_now = _simulation.expedition.last_stable_depth
	_area_now = _simulation.expedition.place
	_update(delta)


## The work of [method advance], without reading the expedition's depths: also called while the
## world is telling a frame's events.
func _update(delta: float) -> void:
	if _telling and _stood():
		_telling = false
		_linger = LINGER_SECONDS
	elif _hovered() and (_linger >= 0.0 or _fade >= 0.0):
		_linger = maxf(_linger, 0.0)  # read while the mouse rests on it: it waits
		_fade = -1.0
	elif _linger >= 0.0:
		_linger -= delta
		if _linger < 0.0:
			_fade = 0.0
	elif _fade >= 0.0:
		_fade += delta
		if _fade >= FADE_STEP * FADE_COLOURS.size():
			_fade = -1.0
	var told: bool = _telling or _linger >= 0.0 or _fade >= 0.0
	if told and not _hovered() and _read_from_changed():
		_suggest()  # under the mouse, the row stays as it is
	_on_screen = told
	panel.visible = told
	if told:
		_show()


## The Hold suggestion's tooltip while the party already holds.
static func holding_tip() -> String:
	return (
		"The party stays away from guardians until Orders (%s) sends it in."
		% KeyBook.label(UiRoot.ORDERS)
	)


## [param thousandths] of the monsters' health as a share: [code]23%[/code], or
## [code]under 1%[/code] below one in a hundred.
static func share_text(thousandths: int) -> String:
	return "under 1%" if thousandths < 10 else "%d%%" % (thousandths / 10)


## True while the note is on screen.
func is_shown() -> bool:
	return _on_screen


## Moves the mouse to [param at], in the window's own coordinates (where input events are): while
## it is over the note, the note waits.
func point_at(at: Vector2) -> void:
	_mouse = at


## The note's first line, and its second when there is one.
func lines() -> Array[String]:
	return _lines.duplicate()


## The button texts showing, in order.
func suggestions() -> Array[String]:
	var texts: Array[String] = []
	for help: Help in _helps:
		texts.append(_text(help))
	return texts


## What clicking button [param index] does, by the suggestion that button showed: opens the
## Talents tab of a hero with talent points or of the hero it named, opens the shop, or
## sets the guardian order to Hold.
func press(index: int) -> void:
	if index < 0 or index >= _shown.size():
		return
	match _shown[index]:
		Help.TALENTS:
			if hero_windows != null:
				hero_windows.open(_shown_spender, HeroWindow.Page.TALENTS)
		Help.TRAIN:
			if hero_windows != null:
				hero_windows.open(_shown_trainee, HeroWindow.Page.TALENTS)
		Help.UPGRADE:
			if _shop != null:
				_shop.open()
		Help.HOLD:
			if not _holding():
				_held = true
				_hold_asked = _simulation.tick
				_simulation.set_guardian_order(Expedition.GuardianOrder.HOLD)
	_update(0.0)


## The first line for the wipe [param event] ([code]Beaten by the Slime King on Mossy Hollow
## 5[/code], or [code]Ran out of time against the Slime King on Mossy Hollow 5[/code]),
## worked out once per wipe from the fight lost and the depths the events had reached.
func wipe_line(event: SimEvent) -> String:
	if event == _wipe:
		return _wipe_line
	_wipe = event
	_wipe_depth = _depth_now
	_wipe_area = _area_now
	_wipe_safe = _safe_now
	_wipe_guardian = &""
	_wipe_by_several = false
	var names: Array[String] = []
	if _lost_at.y >= 0 and _lost_at.x == _wipe_depth:
		names = _lost_names
		_wipe_guardian = _lost_guardian
		_wipe_by_several = maxi(_met, names.size()) > 1
	_lost_at = Vector2i(0, -1)
	_lost_names = []
	_lost_guardian = &""
	streak.lost(_wipe_area, _wipe_depth if _wipe_guardian != &"" else 0)
	if _wipe_guardian != &"":
		var who: String = Content.monster(_wipe_guardian).display_name
		var how: String = "Ran out of time against" if event.flag else "Beaten by"
		_wipe_line = "%s the %s on %s" % [how, who, _place(_wipe_depth)]
		if streak.count > 1:
			_wipe_line += " (%d times)" % streak.count
	else:
		var how: String = "Ran out of time" if event.flag else "Beaten"
		_wipe_line = "%s on %s" % [how, _place(_wipe_depth)]
		if not event.flag and not names.is_empty():
			_wipe_line += " by " + crowd(names)
	return _wipe_line


## The journal's line for the wipe [param event]: the first line and
## where the party falls back to, [code]Beaten by the Slime King on Mossy Hollow 5; falling back
## to Mossy Hollow 4[/code], or [code]; regrouping there[/code] when it fell on its safe stage.
func journal_line(event: SimEvent) -> String:
	var line: String = wipe_line(event)
	if _wipe_safe == _wipe_depth:
		return line + "; regrouping there"
	return line + "; falling back to %s" % _place(_wipe_safe)


## Monster names as a crowd, grouped by name in the order met, lower case:
## [code]3 ogres[/code], [code]2 slimes and a cave bat[/code]; "" for none.
static func crowd(names: Array[String]) -> String:
	var order: Array[String] = []
	var counts: Dictionary[String, int] = {}
	for each: String in names:
		if not counts.has(each):
			order.append(each)
		counts[each] = counts.get(each, 0) + 1
	var parts: Array[String] = []
	for each: String in order:
		var lower: String = each.to_lower()
		if counts[each] == 1:
			parts.append(UiFormat.with_article(lower))
		else:
			parts.append("%d %ss" % [counts[each], lower])
	if parts.size() <= 1:
		return "" if parts.is_empty() else parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " and " + parts[parts.size() - 1]


# --- Reacting ------------------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.DEPTH_CHANGED:
			_depth_now = event.amount
		SimEvent.Kind.AREA_CHANGED:
			var ids: Array[StringName] = Content.area_ids()
			if event.amount >= 0 and event.amount < ids.size():
				_area_now = ids[event.amount]
				_safe_now = _simulation.expedition.travel.progress_of(_area_now).x
		SimEvent.Kind.STABLE_DEPTH_REACHED:
			_safe_now = event.amount
		SimEvent.Kind.ENCOUNTER_STARTED:
			_lost_at = Vector2i(0, -1)
			_count_met()
		SimEvent.Kind.ENCOUNTER_ENDED:
			_lost_at = Vector2i(0, -1)
			if not event.flag:
				_lost(event.amount)
		SimEvent.Kind.GUARDIAN_SLAIN:
			streak.won(_area_now, event.amount)
		SimEvent.Kind.PARTY_WIPED:
			wipe_line(event)
			if _world != null and _world.may_animate(event):
				_tell()


## Counts the monsters of the fight in hand, the dead among them.
func _count_met() -> void:
	var battle: Battle = _simulation.expedition.battle
	_met = battle.monsters.size() if battle != null else 0


## Remembers the fight just lost in chamber [param chamber_index] of the depth the events have
## reached: where, and the monsters alive in it.
func _lost(chamber_index: int) -> void:
	_lost_at = Vector2i(_depth_now, chamber_index)
	_lost_names = []
	_lost_guardian = &""
	for monster: Combatant in _simulation.expedition.chambers.monsters_in(_lost_at.x, _lost_at.y):
		var def: MonsterDef = Content.monster(monster.def_id)
		if def == null:
			continue
		if def.guardian:
			_lost_guardian = def.id
		_lost_names.append(def.display_name)


## Starts telling the wipe just worked out.
func _tell() -> void:
	_guardian = _wipe_guardian
	_lines = [_wipe_line]
	var reason: String = _reason()
	if not reason.is_empty():
		_lines.append(reason)
	_held = false
	_hold_asked = -1
	_telling = true
	_linger = -1.0
	_fade = -1.0
	_suggest()
	_update(0.0)


## The plainest true reason for the wipe just worked out, or "": what a fight that ran out of time
## still wanted, alone; else a guardian above the heroes'
## level, then talent points unspent against a guardian, then a depth too far below the safe one.
func _reason() -> String:
	var last: LastWipe = _simulation.expedition.last_wipe
	if last.is_out_of_time():
		var whose: String = "They had %s of their" if _wipe_by_several else "It had %s of its"
		return whose % share_text(last.left) + " health left: more damage wins this"
	if _wipe_guardian != &"":
		var lowest: int = PartyLevels.lowest(_simulation.party)
		var area: AreaDef = Content.area(_wipe_area)
		var wanted: int = Goals.guardian_level(area, _wipe_depth) if area != null else 0
		if lowest < wanted:
			return "Heroes are level %d; it is balanced for about %d" % [lowest, wanted]
		var points: int = PartyLevels.unspent(_simulation.party)
		if points > 0:
			var word: String = "point is" if points == 1 else "points are"
			return "Their level is enough, but %d talent %s not spent" % [points, word]
	if _wipe_depth - _wipe_safe >= TOO_DEEP:
		var below: int = _wipe_depth - _wipe_safe
		return "%s is %d past the safe stage" % [_place(_wipe_depth), below]
	return ""


## True while the guardian order is Hold, or Hold was asked for and the simulation has not stepped
## since.
func _holding() -> bool:
	if _hold_asked >= 0 and _hold_asked == _simulation.tick:
		return true
	return _simulation.expedition.guardian_order == Expedition.GuardianOrder.HOLD


## True when anything [method _suggest] reads has changed since this was last asked.
func _read_from_changed() -> bool:
	var party: Party = _simulation.party
	_read_from.begin()
	_read_from.see(_guardian)
	_read_from.see(_held)
	_read_from.see(_simulation.expedition.guardian_order)
	_read_from.see(_cheapest > 0 and _cheapest <= party.gold)
	for hero: Hero in party.heroes:
		_read_from.see(hero.id)
		_read_from.see(hero.talent_points())
		_read_from.see(hero.paragon.points())
	for id: StringName in Content.resource_ids():
		_read_from.see(party.resource(id))
	for id: StringName in Content.upgrade_ids():
		_read_from.see(_simulation.upgrades.rank(id))
		_read_from.see(_simulation.upgrades.is_open(id))
	return _read_from.changed()


## Reads which suggestions apply now, at most [constant MOST] in [enum Help] order; with four,
## Buy an upgrade is the one left out.
func _suggest() -> void:
	suggested += 1
	var e: Expedition = _simulation.expedition
	_helps.clear()
	_spender = -1
	for hero: Hero in _simulation.party.heroes:
		if _spender < 0 and hero.talent_points() > 0:
			_spender = hero.id
	if _spender >= 0:
		_helps.append(Help.TALENTS)  # ahead of the other advice
	var trainee: Hero = Goals.trainee(_simulation.party)
	_trainee = trainee.id if trainee != null else -1
	if _trainee >= 0:
		_helps.append(Help.TRAIN)
	_cheapest = Goals.cheapest_upgrade(_simulation)
	if _cheapest > 0 and _cheapest <= _simulation.party.gold:
		_helps.append(Help.UPGRADE)
	if _guardian != &"" and (_held or e.guardian_order == Expedition.GuardianOrder.CHALLENGE):
		_helps.append(Help.HOLD)
	# With talent points as well, the upgrade gives way, never Hold here.
	if _helps.size() > MOST:
		_helps.erase(Help.UPGRADE)
	_helps = _helps.slice(0, MOST)


func _text(help: Help) -> String:
	match help:
		Help.TRAIN:
			var hero: Hero = _simulation.party.hero(_trainee)
			return "Train %s" % (hero.def().display_name if hero != null else "a hero")
		Help.UPGRADE:
			return "Buy an upgrade"
		Help.TALENTS:
			return "Spend talent points"
	return "Holding" if _holding() else "Hold here"


func _tip(index: int) -> String:
	if index < 0 or index >= _shown.size():
		return ""
	if _shown[index] == Help.HOLD and _holding():
		return holding_tip()
	return TIPS[_shown[index]]


## True while the mouse is over the note's panel.
func _hovered() -> bool:
	return _on_screen and panel.is_inside_tree() and UiFormat.on_screen(panel).has_point(_mouse)


func _input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		# Under a window or the button bar is nowhere for the note, unless on the note itself,
		# which lies over every window.
		var at: Vector2 = motion.position
		var on_note: bool = _on_screen and UiFormat.on_screen(panel).has_point(at)
		var covered: bool = windows != null and windows.covers(at)
		point_at(UiTip.NOWHERE if covered and not on_note else at)


## True once the party is up and the heroes have stood, or the world tells nothing.
func _stood() -> bool:
	if _simulation.expedition.state == Expedition.State.REVIVING:
		return false
	return _world == null or not _world.fallen_party.is_telling()


# --- Showing -------------------------------------------------------------------


## Shows the note's colours as the fade has them, and lays it out, its lines over its buttons,
## centred across the room with its bottom just above WIPED, when what it says or its place has
## changed.
func _show() -> void:
	var colour: StringName = &""
	if _fade >= 0.0:
		colour = FADE_COLOURS[mini(floori(_fade / FADE_STEP), FADE_COLOURS.size() - 1)]
	var bottom: float = HudFrame.SCREEN.y / 2.0 + _wiped_top - WIPED_GAP
	var room_width: float = HudFrame.SCREEN.x
	if _frame != null:
		room_width = _room().x
		bottom = _view_to_note(Vector2(0.0, bottom)).y
	_laid_from.begin()
	_laid_from.see(room_width)
	_laid_from.see(bottom)
	_laid_from.see(_holding())
	_laid_from.see(_trainee)
	_laid_from.see(_spender)
	for line: String in _lines:
		_laid_from.see(line)
	for help: Help in _helps:
		_laid_from.see(help)
	if _laid_from.changed():
		var texts: Array[String] = []
		for help: Help in _helps:
			texts.append(_text(help))
		_shown = _helps.duplicate()
		_shown_trainee = _trainee
		_shown_spender = _spender
		panel.show_note(_lines, texts, colour, room_width, bottom)
	elif colour != _colour:
		panel.colour_as(colour)
	_colour = colour


## Puts the note over every window on [param ui]'s layer: from then on it is laid out in the
## layer's room.
func lift(ui: UiRoot) -> void:
	_ui = ui
	_laid_from = ShownValues.new()  # its texts and buttons take their size from the layer's theme
	panel.reparent(ui.frame, false)
	ui.frame.move_child(panel, -1)
	panel.scale = Vector2.ONE
	panel.z_index = 1  # with the stage list's line, which it comes after: drawn over it


## The room the note is laid out in, in its own UI pixels: the layer's room once it is lifted over
## the windows, else the frame of the screen's.
func _room() -> Vector2:
	return Vector2(_ui.room()) if _ui != null else Vector2(UiRoot.MIN_ROOM)


## [param view_px], a point in the world's 640x360 view, in the note's own UI pixels.
func _view_to_note(view_px: Vector2) -> Vector2:
	if _ui != null:
		return _ui.view_to_ui(view_px)
	return _frame.get_transform().affine_inverse() * view_px


## [param stage] of the area of the wipe, as the screen names it.
func _place(stage: int) -> String:
	return PlaceText.of(_wipe_area, stage)


## Defeats in a row by one guardian, told of each defeat and of each guardian slain.
class Streak:
	extends RefCounted

	## How many; 0 when the last defeat was by anything else, or the guardian has fallen since.
	var count: int = 0
	## The guardian's area and stage.
	var _area: StringName = &""
	var _stage: int = 0

	## The party lost to the guardian of [param stage] of [param area], or, for stage 0, to
	## anything else.
	func lost(area: StringName, stage: int) -> void:
		if stage == 0:
			count = 0
		elif area == _area and stage == _stage:
			count += 1
		else:
			count = 1
		_area = area
		_stage = stage

	## The guardian of [param stage] of [param area] fell.
	func won(area: StringName, stage: int) -> void:
		if area == _area and stage == _stage:
			count = 0
