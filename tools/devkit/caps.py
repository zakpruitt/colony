"""How big a script may grow: gdlint's limits for every script, and a tighter one for each that a
part was once moved out of, so there stays room to add to it.

Where a new job goes instead is in docs/guides/caps.md.
"""

from __future__ import annotations

import dataclasses
import fnmatch
import re

from .tree import Tree

# gdlint's limits (its defaults), and how near to them the harness step starts to warn.
LINT_LINES = 1000
LINT_METHODS = 20
LINES_WARNING = 15
METHODS_WARNING = 1


@dataclasses.dataclass(frozen=True)
class Cap:
    """The most lines and the most public methods a script may have: unless told, as many as keep
    it clear of gdlint's limits."""

    lines: int = LINT_LINES - LINES_WARNING - 1
    methods: int = LINT_METHODS - METHODS_WARNING - 1


# What was moved out of a script that had grown too big: it has one job, and few methods.
ONE_JOB = Cap(methods=12)

# By script. A name with a * in it holds every script it fits (as fnmatch reads it) that has no row
# of its own and that no row above it fits.
CAPS: dict[str, Cap] = {
    "sim/simulation.gd": Cap(methods=17),
    "sim/party/hero.gd": Cap(methods=17),
    "sim/combat/battle.gd": Cap(methods=17),
    "sim/expedition/expedition.gd": Cap(lines=750, methods=13),
    "sim/expedition/chambers.gd": ONE_JOB,
    "sim/expedition/quest_work.gd": ONE_JOB,
    "game/world/world.gd": Cap(lines=800, methods=13),
    "game/world/world_cast.gd": ONE_JOB,
    "game/world/bolts.gd": ONE_JOB,
    "game/world/party_feet.gd": ONE_JOB,
    "game/world/quest_props.gd": Cap(lines=700, methods=13),
    "game/world/quest_prop.gd": ONE_JOB,
    "game/world/quest_work_bar.gd": ONE_JOB,
    "game/world/side_props.gd": Cap(methods=13),
    "game/world/side_prop.gd": ONE_JOB,
    "game/world/gate_work.gd": ONE_JOB,
    "game/entities/character_sprite.gd": Cap(lines=780, methods=14),
    "game/entities/sprite_look.gd": ONE_JOB,
    "game/entities/sprite_seat.gd": ONE_JOB,
    "game/entities/sheet_hulls.gd": ONE_JOB,
    "game/entities/monsters/monster_moves.gd": Cap(methods=15),
    "game/effects/combat_effects.gd": Cap(lines=700),
    "game/effects/classes/class_drawer.gd": Cap(methods=17),
    "game/effects/classes/*_drawer.gd": Cap(methods=12),
    "game/effects/classes/*.gd": Cap(),
    "game/hud/hud.gd": Cap(lines=800, methods=15),
    "game/hud/place_words.gd": ONE_JOB,
    "game/hud/goals.gd": Cap(lines=700, methods=15),
    "game/hud/stage_goals.gd": ONE_JOB,
    "game/hud/skill_goals.gd": ONE_JOB,
    "game/ambience/ambience_level.gd": Cap(lines=720, methods=13),
    "game/ambience/ambience_motion.gd": ONE_JOB,
    "game/ui/ui_choice.gd": ONE_JOB,
    "game/ui/windows/hero_window.gd": Cap(lines=650, methods=13),
    "game/ui/windows/hero_readout.gd": ONE_JOB,
    "game/ui/windows/tally_window.gd": Cap(lines=650, methods=13),
    "game/ui/windows/tally_text.gd": ONE_JOB,
    "game/ui/frame/hero_frame_view.gd": Cap(methods=13),
    "game/ui/frame/hero_frame_shown.gd": ONE_JOB,
    "game/ui/frame/stage_list.gd": Cap(lines=780, methods=13),
    "game/ui/frame/stage_scroll.gd": ONE_JOB,
    "game/ui/frame/stage_layout.gd": ONE_JOB,
    "game/dev/showcase.gd": Cap(lines=750),
    "game/dev/showcase_moments.gd": Cap(lines=880),
    "game/dev/showcase_cuts.gd": ONE_JOB,
    "tools/godot/run_sim.gd": Cap(lines=400),
    "tools/godot/run_player.gd": ONE_JOB,
    "tools/godot/run_book.gd": ONE_JOB,
    # A test script near gdlint's lines has no room for the next requirement.
    "tests/*.gd": Cap(methods=LINT_METHODS),
    # No linter counts Python's lines: a tool is a module for each job.
    "tools/*.py": Cap(lines=800),
}


def public_methods(text: str) -> int:
    """A GDScript's public methods as gdlint counts them: no leading _, not static."""
    return len(re.findall(r"^func\s+[A-Za-z]", text, re.MULTILINE))


def cap_of(path: str, caps: dict[str, Cap]) -> Cap | None:
    """The row of [caps] that holds the file at [path]: its own, else the first that fits it."""
    if path in caps:
        return caps[path]
    fitting = (cap for name, cap in caps.items() if "*" in name and fnmatch.fnmatch(path, name))
    return next(fitting, None)


def problems(tree: Tree, caps: dict[str, Cap] = CAPS) -> list[str]:
    """Each file of [tree] over its row of [caps], and each row that holds no file."""
    found: list[str] = []
    for path in tree.files:
        cap = cap_of(path, caps)
        if cap is None:
            continue
        lines = len(tree.text(path).splitlines())
        if lines > cap.lines:
            found.append(
                f"{path}: {lines} lines; it is held to {cap.lines}: move a part of it into a"
                " script of its own"
            )
        methods = public_methods(tree.text(path))
        if methods > cap.methods:
            found.append(
                f"{path}: {methods} public methods; it is held to {cap.methods}: move what others"
                " share from it into a class of its own"
            )
    found += [
        f"{name}: has a row in CAPS (tools/devkit/caps.py) and is not there; name where it went"
        for name in caps
        if "*" not in name and not tree.has(name)
    ]
    return found


def warnings(tree: Tree) -> list[str]:
    """Each script near one of gdlint's limits."""
    found: list[str] = []
    for script in tree.scripts:
        lines = len(tree.text(script).splitlines())
        if lines >= LINT_LINES - LINES_WARNING:
            found.append(f"{script}: {lines} lines; gdlint stops at {LINT_LINES}")
        methods = public_methods(tree.text(script))
        if methods >= LINT_METHODS - METHODS_WARNING:
            found.append(f"{script}: {methods} public methods; gdlint stops at {LINT_METHODS}")
    return found
