extends ColonyTest
## Unit tests for the Talents tab's small pieces (spec 055): the text helpers it is built from.
## Since spec 139 no starter has a path, so a title names the class alone whatever it holds.


func test_wrap_words_keeps_every_line_inside_the_width() -> void:
	var text: String = "Bashes the nearest enemy for 1.5x damage and stuns it for 1.5 s. Every 8 s."
	var lines: Array[String] = WindowText.wrap(text, 120.0)
	assert_gt(lines.size(), 1, "a long text takes several lines")
	for line: String in lines:
		# The ink: the advance less the spacing after the last letter.
		assert_lte(UiText.width(line) - UiText.SPACING, 120, "'%s' fits" % line)
	assert_eq(" ".join(PackedStringArray(lines)), text, "no word lost or changed")
	assert_eq(WindowText.wrap("Skyfall", 120.0), ["Skyfall"] as Array[String], "a short text")
	assert_eq(WindowText.wrap("", 120.0), [] as Array[String], "nothing to wrap")


func test_title_and_kind_text() -> void:
	var sim := Simulation.new(7)
	var knight: Hero = sim.party.heroes[0]
	assert_eq(HeroAbilitiesTab.title(knight), "Knight", "nothing taken: the class alone")
	knight.level = 8
	knight.set_talents([&"skyfall", &"cinder_cleave.wide_arc"] as Array[StringName])
	assert_eq(HeroAbilitiesTab.title(knight), "Knight", "nodes taken: still the class alone")
	for id: StringName in Content.ability_ids():
		var ability: AbilityDef = Content.ability(id)
		var kind: String = HeroAbilitiesTab.kind_text(id)
		if ability.is_action():
			assert_string_starts_with(kind, "Action, ", "%s is an action" % id)
			assert_string_ends_with(kind, " s cooldown", "%s: its cooldown" % id)
		else:
			assert_eq(kind, "Passive", "%s is a passive" % id)
