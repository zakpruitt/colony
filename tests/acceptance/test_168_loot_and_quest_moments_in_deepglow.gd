extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/168-loot-and-quest-moments-in-deepglow/spec.md, one per requirement:
## the coin, the resource icons and the quests' moments in Deepglow colours. The sheets are read as
## `.px` text, so a colour is checked by its name; the moments are watched in stepped runs.

const COIN_PX: String = "res://assets/sprites/fx/coin.px"
const COIN_PNG: String = "res://assets/sprites/fx/coin.png"
const ICONS_PX: String = "res://assets/sprites/ui/resource_icons.px"
const ICONS_PNG: String = "res://assets/sprites/ui/resource_icons.png"
const DEEPGLOW_LIST: String = "res://assets/style/deepglow.txt"
const COIN_NAMES: Array[String] = ["gold", "gold_hot", "gold_dim", "fill"]
const GOLD_NAMES: Array[String] = ["gold", "gold_hot", "gold_dim"]
## Each icon and the light it is drawn in: an area's, or embers' own.
const ICON_LIGHT: Dictionary[String, String] = {
	"glowcaps": "mossy_hollow_light",
	"clay": "claypits_light",
	"old_bones": "old_crypt_light",
	"embers": "ember",
}
const AREAS: Array[String] = ["mossy_hollow", "claypits", "old_crypt", "ember_deep"]
const QUESTS: Array[StringName] = [
	&"locked_chest", &"stuck_door", &"rune_stone", &"tripwire", &"hurt_wanderer"
]
## A level at which every hero can do every quest and open every gate of its class.
const ABLE: int = 12
## The particles QuestEffects makes, by kind (a mended wanderer's heal sparkles are QuestStory's).
const QUEST_KINDS: Array[StringName] = [
	&"door_dust", &"rune_flare", &"snip", &"quest_burst", &"quest_puff", &"cache_spark"
]
const FLASH_FRAMES: int = 7
## An area other than Mossy Hollow, where quests are played in their own light.
const ELSEWHERE: StringName = &"claypits"

# --- Helpers -------------------------------------------------------------------


## A `.px` source read as text: "palette", "colours" (symbol to name) and "parts" (rows by name).
static func _px_of(path: String) -> Dictionary:
	var colours: Dictionary[String, String] = {}
	var parts: Dictionary[String, PackedStringArray] = {}
	var palette: String = ""
	var current: String = ""
	for raw: String in FileAccess.get_file_as_string(path).split("\n"):
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("["):
			current = line.substr(1, line.find("]") - 1)
			parts[current] = PackedStringArray()
		elif current != "":
			parts[current].append(line)
		elif line.begins_with("palette"):
			palette = line.get_slice("=", 1).strip_edges()
		elif line.begins_with("colour "):
			var sides: PackedStringArray = line.substr(7).split("=")
			colours[sides[0].strip_edges()] = sides[1].strip_edges()
	return {"palette": palette, "colours": colours, "parts": parts}


## The colour names [param part] of [param px] draws with.
static func _names_in(px: Dictionary, part: String) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var colours: Dictionary[String, String] = px["colours"]
	for row: String in (px["parts"] as Dictionary)[part]:
		for symbol: String in row:
			if symbol != ".":
				found[colours.get(symbol, "?" + symbol)] = true
	return found


## Every Deepglow colour, by its hex, to its name.
static func _deepglow_names() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for line: String in FileAccess.get_file_as_string(DEEPGLOW_LIST).split("\n", false):
		var fields: PackedStringArray = line.strip_edges().split(" ", false)
		if fields.size() == 2:
			found[Color.html(fields[0]).to_html(false)] = fields[1]
	return found


## A flat simulation whose able party stands a step outside a room holding [param quest] on its
## first visit, walking in; in [param area] when one is given (arrived there first).
func _party_short_of(quest: StringName, area: StringName = &"") -> Simulation:
	for seed_value: int in range(1, 1000):
		var sim := Simulation.new(seed_value)
		var e: Expedition = sim.expedition
		if area != &"":
			e.travel.open[area] = true
			sim.set_destination(area, 1)
			for i: int in 400:
				sim.step()
				if e.area == area and e.state != Expedition.State.JOURNEYING:
					break
			sim.drain_events()
			if e.place != area:
				continue
		for depth: int in range(1, 4):
			for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
				if e.quest_in(depth, room.index) != quest:
					continue
				sim.set_auto_push(false)
				e.depth = depth
				e.target_depth = depth
				e.deepest_depth = depth
				e.x = room.rect.position.x - 0.1
				e.facing = 1
				raise_party(sim, ABLE)
				return sim
	fail_test("no seed has a %s on stages 1 to 3" % quest)
	return null


## Every particle under the quest budget now, by its instance id, into [param seen] as
## [kind, colour].
func _note_particles(seen: Dictionary[int, Array]) -> void:
	for node: Node2D in _world.fx.nodes(&"quest"):
		var bit := node as FxParticle
		if bit != null and not seen.has(bit.get_instance_id()):
			seen[bit.get_instance_id()] = [bit.kind, bit.color]


## The callouts showing now, checked for their colour.
func _check_callouts() -> void:
	for node: Node2D in _world.fx.nodes(QuestEffects.CALLOUT_BUDGET):
		assert_eq((node as FxText).color, Palette.color(&"orange"), "QUEST! keeps its orange")


## Plays [param quest] (in [param area], when one is given) from before its room to a second
## after it is done, noting its particles. True when it was done.
func _play_quest(quest: StringName, seen: Dictionary[int, Array], area: StringName = &"") -> bool:
	var sim: Simulation = _party_short_of(quest, area)
	if sim == null:
		return false
	_show(sim, 1, true)
	var done: bool = false
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		done = _has(_play_frame(), SimEvent.Kind.QUEST_DONE)
		_note_particles(seen)
		_check_callouts()
		if done:
			break
	for i: int in 60:
		_play_frame()
		_note_particles(seen)
	return done


## Stands an able party before the first side path of stage 2 and plays until its cache opens:
## true when it did. The frame it opens is the last played.
func _open_cache() -> bool:
	_sim = winding_simulation(1)
	_sim.set_auto_push(false)
	set_party_level(_sim, ABLE)
	_stand_before(_sim, 2, 0, 1)
	_show(_sim, 1, true)
	_world.side_props.follows_mouse = false
	for i: int in 3000:
		if _has(_play_frame(), SimEvent.Kind.CACHE_OPENED):
			return true
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_a_gold_coin() -> void:
	var px: Dictionary = _px_of(COIN_PX)
	var palette: String = px["palette"]
	assert_eq(palette, PixelSheet.DEEPGLOW, "the coin is a Deepglow source")
	var parts: Dictionary = px["parts"]
	for part: StringName in FxCoin.SPIN:
		assert_true(parts.has(String(part)), "the coin has its %s" % part)
	var gold: bool = false
	for part: String in parts:
		var rows: PackedStringArray = parts[part]
		assert_eq(rows.size(), 8, "%s: 8 rows" % part)
		for row: String in rows:
			assert_eq(row.length(), 8, "%s: 8 wide" % part)
		for colour_name: String in _names_in(px, part):
			assert_has(COIN_NAMES, colour_name, "%s: only gold names (and fill)" % part)
			gold = gold or colour_name == "gold"
	assert_true(gold, "it is gold")
	var sheet: PixelSheet = PixelSheet.load_sheet(COIN_PNG)
	assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "baked as Deepglow")


# --- R2 ------------------------------------------------------------------------


func test_r2_resource_icons_in_their_areas_light() -> void:
	var px: Dictionary = _px_of(ICONS_PX)
	var palette: String = px["palette"]
	assert_eq(palette, PixelSheet.DEEPGLOW, "the icons are a Deepglow source")
	var sheet: PixelSheet = PixelSheet.load_sheet(ICONS_PNG)
	assert_eq(sheet.palette, PixelSheet.DEEPGLOW, "baked as Deepglow")
	var parts: Dictionary = px["parts"]
	for icon: String in ICON_LIGHT:
		assert_true(parts.has(icon), "an icon for %s" % icon)
		if not parts.has(icon):
			continue
		assert_eq(Vector2(sheet.part(StringName(icon)).get_size()), Vector2(8, 8), "%s: 8x8" % icon)
		var light: String = ICON_LIGHT[icon]
		var names: Dictionary[String, bool] = _names_in(px, icon)
		var lit: bool = false
		for colour_name: String in names:
			lit = lit or colour_name == light or colour_name.begins_with(light + "_")
			if icon != "embers":
				var ember: bool = colour_name == "ember" or colour_name.begins_with("ember_")
				assert_false(ember, "%s: no ember colour (%s)" % [icon, colour_name])
			for area: String in AREAS:
				if not light.begins_with(area + "_"):
					assert_false(
						colour_name.begins_with(area + "_"),
						"%s: no %s colour (%s)" % [icon, area, colour_name]
					)
		assert_true(lit, "%s: in %s" % [icon, light])


# --- R3 ------------------------------------------------------------------------


func test_r3_quest_moments_in_deepglow() -> void:
	var deepglow: Dictionary[String, String] = _deepglow_names()
	var seen: Dictionary[int, Array] = {}
	for quest: StringName in QUESTS:
		assert_true(_play_quest(quest, seen), "%s is done" % quest)
	assert_true(_open_cache(), "a cache opens")
	var sparks: int = 0
	for i: int in 30:
		_note_particles(seen)
		_play_frame()
	var kinds: Dictionary[StringName, bool] = {}
	var wrong: Dictionary[String, bool] = {}
	for id: int in seen:
		var kind: StringName = seen[id][0]
		var colour: Color = seen[id][1]
		var key: String = colour.to_html(false)
		if not QUEST_KINDS.has(kind):
			continue
		kinds[kind] = true
		if not deepglow.has(key):
			wrong["%s: %s is no Deepglow colour" % [kind, key]] = true
		if kind == &"cache_spark":
			sparks += 1
			if not GOLD_NAMES.has(deepglow.get(key, key)):
				wrong["a cache's spark in %s, not gold" % deepglow.get(key, key)] = true
	assert_eq(wrong.keys(), [], "every particle in Deepglow, a cache's in gold")
	for kind: StringName in QUEST_KINDS:
		assert_true(kinds.has(kind), "%s seen" % kind)
	assert_gt(sparks, 8, "the cache's sparks seen")
	assert_eq(QuestEffects.CALLOUT_COLOUR, &"orange", "the callout keeps its colour")
	assert_eq(QuestEffects.MISS_COLOUR, &"steel", "a miss's words keep theirs")
	assert_eq(QuestEffects.SPRUNG_COLOUR, &"red", "a sprung trap's too")
	assert_eq(QuestEffects.LEARNED_COLOUR, &"yellow", "and a lesson's")
	assert_eq(QuestEffects.REWARD_COLOURS[QuestDef.Reward.GOLD], &"yellow", "gold's words")
	assert_eq(QuestEffects.REWARD_COLOURS[QuestDef.Reward.XP], &"cyan", "XP's words")
	_check_another_area(deepglow)


## A door forced and runes read in [constant ELSEWHERE]: the dust and the flare in its light, and
## no burst holding Mossy Hollow's.
func _check_another_area(deepglow: Dictionary[String, String]) -> void:
	var seen: Dictionary[int, Array] = {}
	for quest: StringName in [&"stuck_door", &"rune_stone"]:
		assert_true(_play_quest(quest, seen, ELSEWHERE), "%s is done in %s" % [quest, ELSEWHERE])
		assert_eq(_sim.expedition.place, ELSEWHERE, "%s: played in %s" % [quest, ELSEWHERE])
	var light: String = "%s_light" % ELSEWHERE
	var home: String = "%s_light" % PropLight.HOME
	var counts: Dictionary[StringName, int] = {}
	var wrong: Dictionary[String, bool] = {}
	for id: int in seen:
		var kind: StringName = seen[id][0]
		var colour: String = deepglow.get((seen[id][1] as Color).to_html(false), "?")
		var before: int = counts.get(kind, 0)
		counts[kind] = before + 1
		var lit: bool = colour == light or colour.begins_with(light + "_")
		if (kind == &"door_dust" or kind == &"rune_flare") and not lit:
			wrong["%s in %s, not %s" % [kind, colour, light]] = true
		if kind == &"quest_burst" and (colour == home or colour.begins_with(home + "_")):
			wrong["a burst holds %s" % colour] = true
	assert_eq(
		wrong.keys(), [], "the dust and flare in %s's light, no burst in %s" % [ELSEWHERE, home]
	)
	for kind: StringName in [&"door_dust", &"rune_flare", &"quest_burst"]:
		var count: int = counts.get(kind, 0)
		assert_gt(count, 0, "%s seen in %s" % [kind, ELSEWHERE])


# --- R4 ------------------------------------------------------------------------


func test_r4_coins_leave_in_the_monsters_light() -> void:
	var sim := Simulation.new(1)
	_show(sim, 1, true)
	var paid: bool = false
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		for event: SimEvent in _play_frame():
			paid = (
				paid
				or (
					event.kind == SimEvent.Kind.GOLD_GAINED
					and event.source_id >= Expedition.FIRST_MONSTER_ID
				)
			)
		if paid:
			break
	assert_true(paid, "a kill pays gold")
	var coins: Array[FxCoin] = _fx.coins()
	assert_gt(coins.size(), 0, "its coins spill")
	var hot: Color = Deepglow.of_area(sim.expedition.place).hot
	for coin: FxCoin in coins:
		assert_true(coin.flashing(), "a kill's coin leaves flashing")
		assert_eq(coin.flash, hot, "in the area's hot light")
	for i: int in FLASH_FRAMES:
		_play_frame(false)
	for coin: FxCoin in coins:
		assert_true(is_instance_valid(coin), "still on its way")
		if is_instance_valid(coin):
			assert_false(coin.flashing(), "gold after 0.1 s")
	# A cache's coins, and a chest's, are gold from the start.
	assert_true(_open_cache(), "a cache opens")
	assert_gt(_fx.coins().size(), 0, "the cache pays coins")
	for coin: FxCoin in _fx.coins():
		assert_false(coin.flashing(), "a cache's coin is gold from its first frame")
	var chest: Simulation = _party_short_of(&"locked_chest")
	_show(chest, 1, true)
	assert_true(_play_until(SimEvent.Kind.QUEST_DONE), "the chest opens")
	var spilled: int = 0
	for node: Node2D in _world.fx.nodes(&"quest") + _world.fx.nodes(&"coin"):
		var coin := node as FxCoin
		if coin != null:
			spilled += 1
			assert_false(coin.flashing(), "a chest's coin is gold from its first frame")
	assert_gt(spilled, 0, "the chest spills coins")
