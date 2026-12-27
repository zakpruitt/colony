"""What a script's text may not say: a row for each rule.

A rule holds the scripts under some folders, but for its homes: the scripts where the thing is
done, which the others ask. A line that breaks it is named with what to do instead. A new rule is
a row of RULES (or of SIM_RULES), and an example of it in `tests/test_rules.py`.
"""

from __future__ import annotations

import dataclasses
import re
from typing import Callable, Iterable

from .tree import Tree, without_strings, words_in


def code(tree: Tree, script: str) -> str:
    """A script without its comments: what most rules read."""
    return tree.code(script)


def bare_code(tree: Tree, script: str) -> str:
    """A script without its comments and with its strings emptied."""
    return without_strings(tree.code(script))


def words_shown(tree: Tree, script: str) -> str:
    """What a script or a resource says to the player."""
    return words_in(tree.code(script))


def whole_text(tree: Tree, script: str) -> str:
    """A script with its comments."""
    return tree.text(script)


@dataclasses.dataclass(frozen=True)
class Rule:
    """One thing the scripts and the resources [under] some folders do not say, but in its [homes]."""

    # The pattern of saying it, or what makes that pattern from the tree. `^` and `$` are a
    # line's ends.
    says: str | Callable[[Tree], str]
    # Where it holds: every script and resource whose path starts with one of these.
    under: tuple[str, ...]
    # What a line that says it is told: what it does, and what to do instead. {0} is what the
    # pattern's first group caught.
    told: str
    homes: tuple[str, ...] = ()
    reads: Callable[[Tree, str], str] = code

    def problems(self, tree: Tree) -> list[str]:
        """Each line of [tree] that breaks this rule, as "script:line: what it is told"."""
        says = self.says if isinstance(self.says, str) else self.says(tree)
        pattern = re.compile(says, re.MULTILINE)
        found: dict[tuple[str, int], str] = {}
        for script in tree.scripts_under(*self.under) + tree.content_under(*self.under):
            if script in self.homes:
                continue
            text = self.reads(tree, script)
            for match in pattern.finditer(text):
                line = text.count("\n", 0, match.start()) + 1
                found.setdefault((script, line), self.told.format(*match.groups()))
        return [f"{script}:{line}: {told}" for (script, line), told in found.items()]


def declares(names: Iterable[str]) -> str:
    """The pattern of declaring a function of one of [names], which it catches."""
    return r"^(?:static\s+)?func\s+(%s)\(" % "|".join(names)


# ------------------------------------------------------------ the game's pace

PACE_HOME = "game/game_pace.gd"


def pace_number(tree: Tree) -> str:
    """The game's pace as its home writes it, or "" where there is no such script."""
    if not tree.has(PACE_HOME):
        return ""
    found = re.search(r"^const RATE: float = ([\d.]+)$", tree.text(PACE_HOME), re.MULTILINE)
    return found[1] if found else ""


def says_a_pace(tree: Tree) -> str:
    """The pattern of a line that says the game's pace for itself: a constant that is a pace, or
    the pace's own number beside a time or a tick."""
    own = r"^\s*(?:static\s+)?(?:const|var)\s+(?i:game_pace|game_rate|game_speed)\b[^=\n]*=\s*[\d.]+\s*$"
    pace = pace_number(tree)
    if not pace:
        return own
    number = r"(?<![\w.])%s(?![\w.])" % re.escape(pace)
    timed = r"\b(?:delta|\w*tick\w*|\w*TICK\w*|\w*pace\w*|\w*PACE\w*)\b"
    return f"{own}|{number}.*{timed}|{timed}.*{number}"


# ------------------------------------------------------------ helpers with one home

DRAWERS = "game/effects/classes/"
# What the class drawers and their looks share, by the script of their folder that declares it: a
# drawer or a look that wants one calls it there.
DRAWER_HELPERS: dict[str, tuple[str, ...]] = {
    "drawer_canvas.gd": ("world", "rng", "floor_row", "dashes", "_run"),
    "drawer_fighters.gd": ("height_of", "middle_of", "head_of", "standing"),
    "drawer_math.gd": ("play_out", "ease_out", "blinked"),
    "drawer_effects.gd": ("last_landing", "added_by", "own_later", "floor_wave"),
    "class_drawer.gd": (
        "find",
        "keep",
        "shape_of",
        "reached",
        "reached_at",
        "_let_go",
        "_augment_of",
    ),
    "landing_book.gd": ("reached_at",),
}
# The names drawers and looks once gave their own keeping of what lands later, and what keeps it.
LANDING_COPIES: dict[str, str] = dict.fromkeys(
    ("_settle", "_reach", "_find_shots", "_drop_landings"), "the drawer's LandingBook"
)

MONSTERS = "game/entities/monsters/"
# The name a monster's script once gave its own copy of a shared helper, and what to call instead.
MONSTER_HELPERS: dict[str, str] = {
    "_rect": "MonsterMoves.rect",
    "_on_body": "MonsterMoves.on_body",
    "_row": "MonsterMoves.rect",
    "_mock": "MonsterMoves.mock",
    "_luck": "MonsterMoves.luck_of",
    "_length": "MonsterMoves.strand_length",
    "_cot": "MonsterMoves.cot",
    "_within": "MonsterMoves.angle_span",
    "_draw_strand": "MonsterPieces.strand",
    "_draw_wave": "MonsterPieces.wave (a slime's, column by column: MonsterPieces.ripple)",
    "_draw_ripple": "MonsterPieces.ripple",
    "_wave_runs": "MonsterPieces.wave",
    "_draw_smoke": "MonsterPieces.smoke",
    "_draw_halo": "MonsterPieces.halo",
    "_draw_bead": "MonsterPieces.bead",
    "_work_out_ring": "MonsterRing.new",
    "_work_out_trail": "MonsterBand.new",
    "_work_out_trails": "MonsterBand.new",
    "_draw_trail": "MonsterBand.draw",
}


def drawer_helper_rules() -> dict[str, Rule]:
    """A rule for each of DRAWER_HELPERS: declared in its home, or homes, and nowhere else."""
    homes: dict[str, tuple[str, ...]] = {}
    for home, names in DRAWER_HELPERS.items():
        for name in names:
            homes[name] = (*homes.get(name, ()), DRAWERS + home)
    return {
        f"a drawer's {name}": Rule(
            says=declares([name]),
            under=(DRAWERS,),
            homes=held,
            told=f"declares {name} again; call the one in {' or '.join(held)}, or name a function"
            " that differs for what it does",
        )
        for name, held in homes.items()
    }


def copy_rules(whose: str, home: str, instead: dict[str, str]) -> dict[str, Rule]:
    """A rule for each name of [instead], under which a script beside [home] once kept a copy of a
    shared helper: none declares it but [home]. It says what to call."""
    return {
        f"{whose} {name}": Rule(
            says=declares([name]),
            under=(home.rpartition("/")[0] + "/",),
            homes=(home,),
            told=f"declares {name}, a copy of a shared helper; call {shared}, or name one that"
            " differs for what it does",
        )
        for name, shared in instead.items()
    }


# ------------------------------------------------------------ the tables

RULES: dict[str, Rule] = {
    # Whether a press is fresh is KeyBook's to say, for every key.
    "a key's echo": Rule(
        says=r"\.echo\b|\bis_echo\(",
        under=("game/",),
        homes=("game/ui/key_book.gd",),
        told="reads a key event's echo; ask KeyBook.pressed(event, key) or"
        " KeyBook.fresh_key(event)",
    ),
    # A listener connects to World.listeners, saying the kinds it hears, and is called for no
    # other. Caught: the signal connected, named in a connect, made with Signal(), or held to
    # connect later.
    "the world's events": Rule(
        says=r'\bsim_event\.connect\(|\.connect\(\s*&?"sim_event"'
        r'|\bSignal\([^)\n]*"sim_event"|=[ \t]*[\w.]*\bsim_event[ \t]*$',
        under=("game/",),
        homes=("game/world/world.gd",),
        told="connects to the world's sim_event itself; call world.listeners.hear(listener, kinds),"
        " naming the kinds it hears",
    ),
    # An event heard late, or in a sync that catches up on a stall, starts nothing. The homes clear
    # what they have running as the world catches up.
    "a late event": Rule(
        says=r"\bis_recent\(|\.catching_up\(\)",
        under=("game/",),
        homes=(
            "game/world/world.gd",
            "game/effects/classes/class_drawer.gd",
            "game/effects/draught_motes.gd",
            "game/effects/quest_effects.gd",
            "game/entities/hero_cloth.gd",
            "game/entities/hero_life.gd",
            "game/entities/hero_sparks.gd",
            "game/entities/monsters/monster_life.gd",
            "game/ui/frame/milestones.gd",
            "game/ui/ui_moment.gd",
            "game/ui/ui_window.gd",
            "game/ui/windows/shop_window.gd",
            "game/world/camp_view.gd",
        ),
        told="asks for itself whether an event is late; ask World.may_animate(event) to start"
        " something, and name the script a home of this rule if it clears what is running",
    ),
    # The game has one pace and no speeds, in its comments too.
    "a game speed": Rule(
        says=r"(?i:(?<![a-z0-9])_?world\.speed\b|\bset_speed\b|\bcycle_speed\b)",
        under=("game/",),
        reads=whole_text,
        told="names a speed of the game, which has none; what follows the simulation asks GamePace",
    ),
    "the pace": Rule(
        says=says_a_pace,
        under=("game/",),
        homes=(PACE_HOME,),
        told="says the game's pace for itself; ask GamePace, the one place that says it",
    ),
    # A colour is a UiColours or a Deepglow name; the game has no palette.
    "a palette": Rule(
        says=r"\bPalette\.",
        under=("game/",),
        told="asks Palette, which is no class; ask UiColours.colour(name) for a UI colour, a"
        " class's or an area's light, or Deepglow",
    ),
    # A cosmetic changes how a hero looks and nothing it can do.
    "the wardrobe": Rule(
        says=r"(?i:wardrobe|cosmetic)",
        under=("sim/combat/", "sim/expedition/"),
        told="reads the wardrobe, which is looks and never power; a fight and the expedition play"
        " alike whatever a hero wears",
    ),
    # One answer to what colour a hero is drawn in, so a colourway reaches everything of a hero.
    "a class's colours": Rule(
        says=r"\bDeepglow\.of_class\b",
        under=("game/",),
        homes=("game/art/hero_looks.gd", "game/ui/ui_colours.gd"),
        told="asks Deepglow for a class's colours; ask HeroLooks.tone_of(class) for a hero, which"
        " wears its colourway, or HeroLooks.class_tone(class) for a class shown, not a hero",
    ),
    # One builder of a hero's sheet's path, so a skin reaches all of a hero. Any mention of its
    # folder is caught: kept in a variable it makes a path as surely as a format string does.
    # The folder's constant, on its own line, is let by.
    "a hero's sheet": Rule(
        says=r"^(?!\s*const\s+(?:HEROES|SKINS)_DIR\b).*"
        r"(?:\b(?:HEROES|SKINS)_DIR\b|\.skin_sheet\(|sprites/heroes\b|cosmetics/skins\b)",
        under=("game/",),
        homes=("game/art/hero_looks.gd",),
        told="builds a hero's sheet's path; ask HeroLooks.sheet_of(class) for a hero, which wears"
        " its skin, or HeroLooks.sheet_for(class, skin)",
    ),
    "a time's digits": Rule(
        says=r"%\d*d:%0\dd",
        under=("game/",),
        homes=("game/ui/ui_format.gd",),
        told="writes a time's digits by hand; ask UiFormat.duration(seconds, is_countdown) for"
        " minutes and hours, or UiFormat.clock(seconds) for a countdown of seconds",
    ),
    # What the party finds to do in a room is a quest, in every word. The home's is the label of a
    # random fork, which every labyrinth's rooms are drawn from.
    "a side quest": Rule(
        says=r"(?i:(?:\b|_)side[ _-]?quest)",
        under=("game/", "sim/"),
        homes=("sim/expedition/chamber_rules.gd",),
        reads=whole_text,
        told="says side quest; the game calls it a quest",
    ),
    # A stage's way on is a doorway at its side: to the player the party goes on and back, by stages.
    "a way down": Rule(
        says=r"(?i:\b(deeper|descend\w*|climb\w*|depths?|shafts?)\b)",
        under=("game/hud/", "game/effects/", "game/world/", "game/ui/", "game/dev/", "data/"),
        reads=words_shown,
        told="tells the player {0}; the party goes on and back, by stages",
    ),
    # A drawer's lists are made once: a landing builds nothing.
    "a drawer's list": Rule(
        says=r"\.resize\(0\)",
        under=(DRAWERS,),
        told="empties a list, which gives up its room; keep a count beside it, as LandingBook does",
    ),
    # The setter sets a colour only on a change. The call may be wrapped over two lines.
    "a label's colour": Rule(
        says=r'add_theme_color_override\(\s*&?"font_color"',
        under=("game/hud/", "game/ui/", "game/effects/", "game/save/", "game/main.gd"),
        homes=("game/ui/windows/window_text.gd",),
        told="sets a label's font colour by hand; call WindowText.set_colour(label, colour), which"
        " sets it only on a change",
    ),
    # A fight ends as a won fight ends, with the chamber, the state and the events it leaves.
    "a scroll box": Rule(
        says=r"\bScrollContainer\.new\(",
        under=("game/ui/",),
        homes=("game/ui/windows/window_content.gd",),
        told="makes its own scroll box: ask WindowContent.scroll_box, which every window's is",
    ),
    "a fight dropped": Rule(
        says=r"\.battle\s*=\s*null\b",
        under=("tests/",),
        told="ends a fight by setting its battle to null, which leaves the chamber thought fought"
        " in; call ColonyTest.end_fight(sim)",
    ),
    # A test that builds a kind's ids itself leaves them in another order for every script after
    # it in its process.
    "Content's lists": Rule(
        says=r"\bContent\._(?:ids|defs)\b",
        under=("tests/",),
        homes=("tests/colony_test.gd",),
        told="reaches into Content's lists, which every later script of the process reads; call"
        " ColonyTest._put_content(kind, id, def) and again with null when the test ends",
    ),
    # A number the game came to says nothing of what it should be, and a change meant to move it moves
    # every copy: on one record, a command takes them all again.
    "a number off the record": Rule(
        says=r"(?<![\w.\"])\d{7,}\b|\b[0-9a-f]{32,}\b",
        under=("tests/",),
        told="holds a number the game came to; call ColonyTest.assert_as_recorded(what, found) and"
        " `python tools/dev.py record` takes it (one that a person chose is written 1_000_000)",
    ),
    # What is shared has a name of its own, which says what it is for and outlives its file's path.
    "a base by its path": Rule(
        says=r'^extends\s+"',
        under=("tests/",),
        told="extends a script by its path; give that script a class_name and extend it by that",
    ),
    "another test's helper": Rule(
        says=r"res://tests/(?:unit|acceptance)/",
        under=("tests/",),
        told="reaches into a test script; move what the two share to a script under tests/support/",
    ),
    # GUT counts none of these as a failure, so the test would seem to hold something.
    "a test left out": Rule(
        says=r"(?<![\w.])(?:pending|pass_test)\s*\(|\b(?:should_)?skip_script\b",
        under=("tests/",),
        told="leaves a test out, which no run would show; give it an assert or delete it",
    ),
    **drawer_helper_rules(),
    **copy_rules("a drawer's", DRAWERS + "landing_book.gd", LANDING_COPIES),
    **copy_rules("a monster's", MONSTERS + "monster_moves.gd", MONSTER_HELPERS),
}

# What would tie the simulation to the scene tree, to real time or to the global random state, any
# of which breaks headless, repeatable runs (docs/architecture.md): names, calls and methods.
NOT_IN_SIM = "`{0}` is not allowed in sim/"
SIM_RULES: dict[str, Rule] = {
    "the engine": Rule(
        says=r"(?<![\w.])(Node|Node2D|Control|SceneTree|Engine|Time|OS|Input|DisplayServer|get_tree)\b",
        under=("sim/",),
        told=NOT_IN_SIM,
        reads=bare_code,
    ),
    "global random": Rule(
        says=r"(?<![\w.])(randi|randf|randfn|randi_range|randf_range|randomize|rand_from_seed)\s*\(",
        under=("sim/",),
        told=NOT_IN_SIM,
        reads=bare_code,
    ),
    "a random pick": Rule(
        says=r"\.(pick_random|shuffle)\s*\(",
        under=("sim/",),
        told=NOT_IN_SIM,
        reads=bare_code,
    ),
}


def problems(tree: Tree, rules: dict[str, Rule]) -> list[str]:
    """Each line of [tree] that breaks one of [rules]."""
    return [problem for rule in rules.values() for problem in rule.problems(tree)]


def text_problems(tree: Tree) -> list[str]:
    """Each line of [tree] that breaks one of RULES."""
    return problems(tree, RULES)
