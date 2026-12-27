"""devkit/rules.py: each rule on an example of what it catches and of what it lets by.

A new rule wants a row of EXAMPLES. Every test here goes over all of them.
"""

from __future__ import annotations

import dataclasses
import unittest

from devkit import rules
from devkit.tree import Tree

EVERY = {**rules.RULES, **rules.SIM_RULES}
# The game's pace in the made-up trees.
PACE = "## Seconds of game time in a second.\nconst RATE: float = 2.5\n"


@dataclasses.dataclass(frozen=True)
class Example:
    """Pieces of a script: a rule names the first line of each of [catches], in the order they
    stand, with a message that holds [told], and no line of [passes]."""

    catches: tuple[str, ...]
    passes: tuple[str, ...]
    told: str


EXAMPLES: dict[str, Example] = {
    "a key's echo": Example(
        catches=(
            "\tif key != null and key.pressed and not key.echo and key.keycode == KEY_G:",
            '\tif event.is_pressed() and not event.is_echo() and event.is_action(&"ui_cancel"):',
        ),
        passes=("\tif KeyBook.pressed(event, KEY_G):", "\tvar echoes: int = _echo + key.echoes"),
        told="KeyBook.pressed",
    ),
    "the world's events": Example(
        catches=(
            "\t\tworld.sim_event.connect(_on_sim_event)",
            '\tworld.connect(&"sim_event", _on_sim_event)',
            '\tSignal(world, "sim_event").connect(_on_sim_event)',
            "\tvar held: Signal = world.sim_event",
        ),
        passes=(
            "\tworld.listeners.hear(_on_sim_event, [SimEvent.Kind.HIT])",
            "\tif not world.sim_event.is_connected(_on_sim_event):",
            "\tworld.sim_event.emit(SimEvent.new())",
        ),
        told="listeners.hear",
    ),
    "a late event": Example(
        catches=(
            "\tif world.is_recent(event) and not _still:",
            "\tif _world.catching_up():",
        ),
        passes=(
            "\tif world.may_animate(event):",
            "\tvar catching_up: bool = _behind > 0",
        ),
        told="World.may_animate",
    ),
    "a game speed": Example(
        catches=(
            "\tposition.x += delta * maxi(world.speed, 1)",
            "\tposition.y += delta * self._world.speed",
            "\tmain.set_speed(2)",
            "\tmain.cycle_speed()",
            "\tpass  # as World.speed was",
        ),
        passes=("\tposition.y += underworld.speed * WALK_SPEED", "\tworld.speedy = true"),
        told="GamePace",
    ),
    "the pace": Example(
        catches=(
            "\tposition.x += delta * 2.5",
            "\tvar beat: float = 2.5 * TICK_SECONDS",
            "const GAME_PACE: float = 2.0",
            "static var game_rate := 3",
        ),
        passes=(
            "\tposition.x += WALK_SPEED * delta * GamePace.RATE",
            "const BOB: float = 2.5",
            "\tposition.y = sin(position.x * 2.5)",
            "\tposition.x += delta * 12.5",
            "const GAME_PACE: float = GamePace.RATE",
        ),
        told="ask GamePace",
    ),
    "a palette": Example(
        catches=(
            '\tdraw_rect(Rect2(), Palette.color(&"yellow"))',
            "\tvar all: PackedColorArray = Palette.all()",
        ),
        passes=(
            '\tdraw_rect(Rect2(), UiColours.colour(&"gold"))',
            "\tvar mine: Color = MyPalette.color()",
        ),
        told="UiColours.colour",
    ),
    "the wardrobe": Example(
        catches=(
            "\tvar worn: StringName = sim.wardrobe.worn(hero.class_id)",
            "\tvar kept: Wardrobe = _mine",
            "\tvar price: int = Content.cosmetic(worn).price",
        ),
        passes=("\treturn hero.damage()",),
        told="reads the wardrobe",
    ),
    "a class's colours": Example(
        catches=("\tvar tone: DeepglowTone = Deepglow.of_class(class_id)",),
        passes=(
            "\treturn looks.tone_of(class_id).colour",
            "\treturn Deepglow.of_classes()",
        ),
        told="HeroLooks.tone_of",
    ),
    "a hero's sheet": Example(
        catches=(
            '\tvar path: String = HEROES_DIR + "%s.png" % id',
            "\tvar folder: String = HeroLooks.SKINS_DIR",
            "\treturn def.skin_sheet()",
            '\treturn load("res://assets/sprites/heroes/knight.png")',
            '\treturn load("res://assets/sprites/cosmetics/skins/warden.png")',
        ),
        passes=(
            'const HEROES_DIR: String = "res://assets/sprites/heroes/"',
            "\treturn HeroLooks.sheet_of(class_id)",
            '\treturn load("res://assets/sprites/heroes_hall.png")',
        ),
        told="HeroLooks.sheet_of",
    ),
    "a time's digits": Example(
        catches=(
            '\treturn "%d:%02d" % [minutes / 60, minutes % 60]',
            '\treturn "%d:%02d:%02d" % [hours, minutes, seconds]',
        ),
        passes=("\treturn UiFormat.duration(seconds, true)", '\treturn "%d: %d" % [a, b]'),
        told="UiFormat.duration",
    ),
    "a side quest": Example(
        catches=(
            "## The side quest a room holds.",
            "var _side_quest: StringName = &\"\"",
            "\tvar props: SideQuestProps = null",
            '\tlabel.text = "Side-quests done"',
        ),
        passes=("## Made beside QuestProps.", "\tvar quests_done: int = 0"),
        told="calls it a quest",
    ),
    "a way down": Example(
        catches=(
            '\tlabel.text = "Depth %d" % stage',
            '\treturn "Going deeper" if on else "Going back"',
            '\t[&"climb_up", "THE CLIMB BACK", 1.0],',
        ),
        passes=(
            '\t[&"climb_up", "BACK A STAGE", 1.0],',
            '\tvar row: String = "depth/%s/%d" % [area, stage]',
            '\tnode.name = "Depth%d" % depth',
            '\tpush_error("no depth %d" % depth)',
            "\tvar depth: int = run.depth",
        ),
        told="the party goes on and back",
    ),
    "a drawer's list": Example(
        catches=("\t_told.resize(0)",),
        passes=("\t_told.resize(ROOM)", "\t_told_count = 0"),
        told="keep a count",
    ),
    "a label's colour": Example(
        catches=(
            '\tlabel.add_theme_color_override("font_color", colour)',
            '\tlabel.add_theme_color_override(\n\t\t&"font_color", bright if on else dim\n\t)',
        ),
        passes=(
            "\tWindowText.set_colour(label, colour)",
            '\tlabel.add_theme_color_override("font_outline_color", colour)',
        ),
        told="WindowText.set_colour",
    ),
    "a scroll box": Example(
        catches=("\tscroll = ScrollContainer.new()",),
        passes=(
            '\tscroll = WindowContent.scroll_box("Scroll")',
            "\tvar scroll := get_parent() as ScrollContainer",
        ),
        told="WindowContent.scroll_box",
    ),
    "a fight dropped": Example(
        catches=("\t_sim.expedition.battle = null", "\trun.battle=null"),
        passes=("\tend_fight(_sim)", "\tvar battle_seen: Battle = null", "\tbattle_seen = null"),
        told="ColonyTest.end_fight",
    ),
    "Content's lists": Example(
        catches=(
            "\tContent._ids[Content.Kind.TRIPS] = ids",
            '\tContent._defs[Content.Kind.GATES].erase(&"rubble")',
            "\tvar kept: Array = Content._ids.duplicate()",
        ),
        passes=(
            '\t_put_content(Content.Kind.TRIPS, &"quick", null)',
            "\tassert_eq(Content._ids_of(Content.Kind.TRIPS).size(), 4)",
        ),
        told="ColonyTest._put_content",
    ),
    "a number off the record": Example(
        catches=(
            "const TODAY_HASHES: Array[int] = [2501038626, 1534072825]",
            "\tassert_eq(sim.state_hash(), 2501038626)",
            '\tassert_eq(picture.md5_text(), "cd95b2894d51b5cfd748c1c8a0681398")',
        ),
        passes=(
            "const HASH_EVERY: int = 600",
            "\tsim.party.gold = 1_000_000",
            "\tassert_almost_eq(share, 0.33333333, 0.001)",
            '\tfor digit: String in "0123456789":',
            "\tassert_as_recorded(game, sim.state_hash())",
        ),
        told="assert_as_recorded",
    ),
    "a base by its path": Example(
        catches=('extends "res://tests/support/hud_fixture.gd"',),
        passes=("extends HudFixture", '## extends "a fixture"'),
        told="class_name",
    ),
    "another test's helper": Example(
        catches=(
            'const HATS := preload("res://tests/acceptance/test_233_hats.gd")',
            '\tvar hats: GDScript = load("res://tests/unit/test_hats.gd")',
        ),
        passes=('const SAVE: String = "res://tests/support/old_save.json"',),
        told="tests/support/",
    ),
    "a test left out": Example(
        catches=(
            '\tpending("not written yet")',
            '\tpass_test("it did not crash")',
            "func should_skip_script() -> Variant:",
        ),
        passes=("\tassert_eq(orders.pending(), 2)", "\tvar pending: int = 2"),
        told="give it an assert",
    ),
    "the engine": Example(
        catches=(
            "\tvar now: int = Time.get_ticks_msec()",
            "extends Node2D",
            "\tawait get_tree().process_frame",
        ),
        passes=(
            '\tvar told: String = "Node"',
            "\tvar left: int = run.Time",
            "\tvar TimeLeft: int = 1",
        ),
        told="not allowed in sim/",
    ),
    "global random": Example(
        catches=("\tvar roll: int = randi()", "\tvar roll: float = randf_range(0.0, 1.0)"),
        passes=("\tvar roll: int = _rng.randi()", "\tvar randi_seen: int = 1"),
        told="not allowed in sim/",
    ),
    "a random pick": Example(
        catches=("\tvar one: int = ids.pick_random()", "\tids.shuffle()"),
        passes=("\tvar one: int = _rng.pick(ids)", "\tshuffled = true"),
        told="not allowed in sim/",
    ),
}


def helper(name: str, told: str) -> Example:
    """The example of a helper with one home: declared, and called, commented on or all but named."""
    return Example(
        catches=(
            f"func {name}(at: Vector2) -> void:",
            f"static func {name}() -> float:",
        ),
        passes=(
            f"\t{name}(at)",
            f"func {name}s(at: Vector2) -> void:",
            f"func its{name}(at: Vector2) -> void:",
        ),
        told=told,
    )


for helpers in rules.DRAWER_HELPERS.values():
    EXAMPLES.update({f"a drawer's {name}": helper(name, name) for name in helpers})
for whose, copies in (("drawer", rules.LANDING_COPIES), ("monster", rules.MONSTER_HELPERS)):
    EXAMPLES.update({f"a {whose}'s {name}": helper(name, f"call {copies[name]}") for name in copies})


def script_in(folder: str) -> str:
    """A script made up in [folder], or the script [folder] is itself."""
    return folder + "deeper/a_made_up_script.gd" if folder.endswith("/") else folder


class EachRule(unittest.TestCase):
    def found(self, rule: rules.Rule, script: str, text: str) -> list[str]:
        """What [rule] finds with [text] in [script], and the pace in its home."""
        return rule.problems(Tree({rules.PACE_HOME: PACE, script: text}))

    def test_every_rule_has_an_example(self) -> None:
        self.assertEqual(sorted(EXAMPLES), sorted(EVERY))

    def test_it_names_each_line_that_breaks_it(self) -> None:
        for name, example in EXAMPLES.items():
            text = "\n".join([*example.passes, *example.catches]) + "\n"
            line = len(example.passes) + 1
            lines = []
            for piece in example.catches:
                lines.append(line)
                line += piece.count("\n") + 1
            for script in map(script_in, EVERY[name].under):
                with self.subTest(rule=name, script=script):
                    problems = self.found(EVERY[name], script, text)
                    where = [f"{script}:{line}" for line in lines]
                    self.assertEqual([p[: p.index(": ")] for p in problems], where)
                    for problem in problems:
                        self.assertIn(example.told, problem, "it says what to do instead")

    def test_it_holds_no_comment_but_a_speeds(self) -> None:
        for name, example in EXAMPLES.items():
            rule = EVERY[name]
            if rule.reads is rules.whole_text:
                continue
            text = "\n".join("# " + piece.replace("\n", "\n# ") for piece in example.catches)
            with self.subTest(rule=name):
                self.assertEqual(self.found(rule, script_in(rule.under[0]), text), [])

    def test_it_holds_neither_its_homes_nor_other_folders(self) -> None:
        for name, example in EXAMPLES.items():
            rule = EVERY[name]
            text = "\n".join(example.catches) + "\n"
            others = ("sim/party/a.gd", "game/dev/a.gd", "tests/unit/test_a.gd", "tools/godot/a.gd")
            outside = [script for script in others if not script.startswith(rule.under)]
            self.assertTrue(outside, name)
            for script in (*rule.homes, *outside):
                if script == rules.PACE_HOME:
                    text = PACE + text
                with self.subTest(rule=name, script=script):
                    self.assertEqual(self.found(rule, script, text), [])

    def test_a_line_that_breaks_it_twice_is_named_once(self) -> None:
        text = '\tvar two: Array = [Palette.color(&"a"), Palette.color(&"b")]\n'
        self.assertEqual(len(self.found(EVERY["a palette"], "game/a.gd", text)), 1)


class Resources(unittest.TestCase):
    def test_one_is_held_to_the_rules_of_its_folder(self) -> None:
        text = 'description = "Loots a shaft."\ndisplay_name = "Split Shaft"\nid = &"shaft"\n'
        problems = rules.RULES["a way down"].problems(Tree({"data/abilities/a.tres": text}))
        self.assertEqual([problem.split(": ")[0] for problem in problems], ["data/abilities/a.tres:1"])


class ThePace(unittest.TestCase):
    def test_with_no_pace_only_a_pace_of_ones_own_is_caught(self) -> None:
        text = "\tposition.x += delta * 2.5\nconst GAME_PACE: float = 2.0\n"
        problems = rules.RULES["the pace"].problems(Tree({"game/a.gd": text}))
        self.assertEqual([problem.split(": ")[0] for problem in problems], ["game/a.gd:2"])


class TheTables(unittest.TestCase):
    def test_every_rule_is_looked_for(self) -> None:
        text = 'extends Node\n\tvar a: Color = Palette.color(&"a")\n\tif key.echo:\n'
        problems = rules.text_problems(Tree({"game/a.gd": text}))
        self.assertEqual(sorted(problem.split(": ")[0] for problem in problems), ["game/a.gd:2", "game/a.gd:3"])
