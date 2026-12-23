class_name HeroStatsTab
extends Control
## The top of the Hero page's left column ([HeroPage]): each stat on a line of its own from the
## column's left, its name in [code]soft[/code] with dots leading to its value in plain
## [code]bone[/code], and beside it in gold what raises it and by how much, in words
## ([code]Damage 14   +15% Sharp Blades, +6% Power[/code]): each camp upgrade that raises it, by
## its name, and the paragon stat that does. What raises a stat and will not fit beside its value
## in the column's width goes under the value, one reason a line (a reason wider than the room
## wrapped), and the rows below it move down. Every value is read from the simulation at each
## [method refresh].

## The stats, top to bottom.
const KEYS: Array[StringName] = [
	&"stat_health",
	&"stat_damage",
	&"stat_healing",
	&"stat_armor",
	&"stat_attack_speed",
	&"stat_crit",
	&"stat_range",
]
const STAT_NAMES: Dictionary[StringName, String] = {
	&"stat_health": "Health",
	&"stat_damage": "Damage",
	&"stat_armor": "Armor",
	&"stat_healing": "Healing",
	&"stat_attack_speed": "Attack speed",
	&"stat_crit": "Crit chance",
	&"stat_range": "Range",
}
## Where the values and the reasons beside them start, and a line's height, in UI pixels: no box
## round a stat, its lines kept apart by four pixels of space.
const NAME_WIDTH: float = 84.0
const VALUE_WIDTH: float = 60.0
const ROW: float = UiText.LINE_HEIGHT + 4.0

## Each stat's name, value and reasons, by key.
var name_labels: Dictionary[StringName, Label] = {}
var value_labels: Dictionary[StringName, Label] = {}
var reason_labels: Dictionary[StringName, Label] = {}
## The stats whose value the last [method refresh] changed from one shown before.
var changed: Array[StringName] = []

var _simulation: Simulation
var _hero_id: int = -1
var _width: float = 0.0
var _value: float = NAME_WIDTH
## What raises each stat, unwrapped, and whether it stands under the value.
var _reasons_said: Dictionary[StringName, String] = {}
var _under: Dictionary[StringName, bool] = {}
## What the stats were last worked out from: the hero's level, health and the multipliers of its
## camp upgrades and paragon points. Only a change builds the hero's fighter again.
var _shown: ShownValues = ShownValues.new()


## The column of hero [param hero_id], [param width] UI pixels wide.
func _init(simulation: Simulation, hero_id: int, width: float) -> void:
	name = "Stats"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simulation = simulation
	_hero_id = hero_id
	_width = width
	var y: float = 0.0
	for key: StringName in KEYS:
		var stem: String = STAT_NAMES[key].replace(" ", "")
		var named: Label = WindowText.label(stem, STAT_NAMES[key], UiColours.SOFT)
		name_labels[key] = _add(named, 0.0, y)
		var value: Label = WindowText.label(stem + "Value", "", UiColours.BONE)
		value_labels[key] = _add(value, _value, y)
		var reasons: Label = WindowText.label(stem + "Reasons", "", UiColours.GOLD)
		reason_labels[key] = _add(reasons, _value + VALUE_WIDTH, y)
		y += ROW
	size = Vector2(width, y - (ROW - UiText.LINE_HEIGHT))
	custom_minimum_size = size


## Brings every line up to date with the hero. The page calls it on every advance.
func refresh() -> void:
	if not changed.is_empty():
		changed.clear()
	var hero: Hero = _simulation.party.hero(_hero_id) if _simulation != null else null
	if hero == null:
		return
	_shown.begin()
	_shown.see(hero.level)
	_shown.see(hero.max_health())
	_shown.see(_simulation.upgrades.multiplier(UpgradeDef.Stat.DAMAGE))
	_shown.see(_simulation.upgrades.multiplier(UpgradeDef.Stat.HEALTH))
	_shown.see(_simulation.draughts.running())
	_shown.see(hero.paragon.rank(TrainingDef.Stat.POWER))
	_shown.see(hero.paragon.rank(TrainingDef.Stat.TOUGHNESS))
	_shown.see(hero.paragon.rank(TrainingDef.Stat.QUICKNESS))
	if not _shown.changed():
		return
	var def: HeroClassDef = hero.def()
	var fighter: Combatant = hero.combatant()
	var power: Array[String] = _reasons(UpgradeDef.Stat.DAMAGE, hero, TrainingDef.Stat.POWER)
	var tough: Array[String] = _reasons(UpgradeDef.Stat.HEALTH, hero, TrainingDef.Stat.TOUGHNESS)
	var quick: Array[String] = _reasons(-1, hero, TrainingDef.Stat.QUICKNESS)
	var none: Array[String] = []
	_show(&"stat_health", UiFormat.group_thousands(hero.max_health()), tough)
	_show(&"stat_damage", UiFormat.group_thousands(fighter.damage), power)
	_show(&"stat_armor", str(fighter.armor), none)
	var quickness: float = hero.paragon.multiplier(TrainingDef.Stat.QUICKNESS)
	var strikes: float = GamePace.a_second(quickness / maxf(def.attack_interval, 0.01))
	_show(&"stat_attack_speed", "%.1f/s" % strikes, quick)
	_show(&"stat_crit", "%d%%" % roundi(def.crit_chance * 100.0), none)
	var reach: String = "Melee"
	if def.attack_range > Battle.MELEE_REACH:
		reach = "%s tiles" % HeroWindow.tiles(def.attack_range)
	_show(&"stat_range", reach, none)
	var heals: bool = def.heal_power > 0
	_show(&"stat_healing", UiFormat.group_thousands(fighter.heal_power), power)
	for label: Label in [
		name_labels[&"stat_healing"], value_labels[&"stat_healing"], reason_labels[&"stat_healing"]
	]:
		label.visible = heals
	var y: float = 0.0
	for key: StringName in KEYS:
		if not name_labels[key].visible:
			continue
		name_labels[key].position.y = y
		value_labels[key].position.y = y
		var reasons: Label = reason_labels[key]
		if _under.get(key, false):
			reasons.position = Vector2(_value, y + UiText.LINE_HEIGHT)
			y += reasons.size.y
		else:
			reasons.position = Vector2(_value + VALUE_WIDTH, y)
		y += ROW
	size = Vector2(_width, y - (ROW - UiText.LINE_HEIGHT))
	custom_minimum_size = size
	queue_redraw()


func _draw() -> void:
	for key: StringName in KEYS:
		var caption: Label = name_labels[key]
		if caption.visible:
			var x: float = caption.size.x + 5
			while x < _value - 5:
				draw_rect(Rect2(x, caption.position.y + 7, 1, 1), UiColours.colour(UiColours.EDGE))
				x += 4


## The line of stat [param key] as it reads: its name, its value and what raises it
## ([code]Damage 14 +15% Sharp Blades, +6% Power[/code]); "" for a stat not shown.
func line(key: StringName) -> String:
	if not name_labels.has(key) or not name_labels[key].visible:
		return ""
	var text: String = "%s %s" % [name_labels[key].text, value_labels[key].text]
	var reasons: String = _reasons_said.get(key, "")
	if not reasons.is_empty():
		text += " " + reasons
	return text


## What raises a stat, each as [code]+15% Sharp Blades[/code]: every camp upgrade of
## [param upgrade_stat] (-1 for none) the party has a rank of, the draught running if it raises that
## stat, then [param hero]'s paragon points in [param paragon].
func _reasons(upgrade_stat: int, hero: Hero, paragon: TrainingDef.Stat) -> Array[String]:
	var found: Array[String] = []
	if upgrade_stat >= 0:
		for id: StringName in Content.upgrade_ids():
			var def: UpgradeDef = Content.upgrade(id)
			var rank: int = _simulation.upgrades.rank(id)
			if def != null and def.stat == upgrade_stat and rank > 0:
				found.append("+%d%% %s" % [roundi(rank * def.per_rank * 100.0), def.display_name])
	var draught: DraughtDef = Content.draught(_simulation.draughts.running())
	if draught != null and draught.stat == upgrade_stat:
		found.append("+%d%% %s" % [roundi(draught.amount * 100.0), draught.display_name])
	for id: StringName in Content.training_ids():
		var training: TrainingDef = Content.training(id)
		var points: int = hero.paragon.rank(paragon)
		if training != null and training.stat == paragon and points > 0:
			var bonus: int = roundi(points * training.per_rank * 100.0)
			found.append("+%d%% %s" % [bonus, training.display_name])
	return found


## Shows [param value] for stat [param key], noting a change from one shown, and what raises it
## beside the value, or under it wrapped to the column when it will not fit beside it.
func _show(key: StringName, value: String, reasons: Array[String]) -> void:
	var shown: Label = value_labels[key]
	if not shown.text.is_empty() and shown.text != value:
		changed.append(key)
	WindowText.set_text(shown, value)
	var said: String = ", ".join(PackedStringArray(reasons))
	if _reasons_said.has(key) and _reasons_said[key] == said:
		return
	_reasons_said[key] = said
	var text: String = said
	_under[key] = UiText.width(said) - UiText.SPACING > _width - _value - VALUE_WIDTH
	if _under[key]:
		var lines: Array[String] = []
		for reason: String in reasons:
			lines.append_array(WindowText.wrap(reason, _width - _value))
		text = "\n".join(PackedStringArray(lines))
	WindowText.set_text(reason_labels[key], text)


func _add(label: Label, x: float, y: float) -> Label:
	label.position = Vector2(x, y)
	add_child(label)
	return label
