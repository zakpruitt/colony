#!/usr/bin/env python3
"""Colony's one entry point for checks.

    python tools/dev.py check            every step, in order
    python tools/dev.py check --only=tests,boot
    python tools/dev.py check --skip=tests     every step but these
    python tools/dev.py check --only=tools --shard=I/N
                                         the I-th of N parts of the tool tests that start Godot
    python tools/dev.py test [--only=NAME] [--shard=I/N] [--jobs=N] [--times]
                                         the GUT tests, split over several Godot processes
                                         at once (--jobs=N; left out, a number from the
                                         cores and the free memory); --shard=I/N runs the
                                         I-th of N parts in one; --times lists the slowest
    python tools/dev.py test --record-times
                                         the whole suite, then write each script's
                                         seconds into tests/test_times.json
    python tools/dev.py tool-times LOG...
                                         write tools/tests/godot/tool_times.json from the
                                         tables the tools step printed in CI's logs
                                         (gh run view RUN --log > LOG)
    python tools/dev.py format           rewrite scripts with gdformat
    python tools/dev.py import           rebuild Godot's import cache
    python tools/dev.py shot [--name=N] [--seconds=S] [--count=C] [--scene=res://...]
                             [--ui-room=WxH | --window=WxH]
                                         run the game in a window, save PNGs to .shots/:
                                         the whole window, 1280x720 (--ui-room=960x540:
                                         as a 1920x1080 window shows it; --window=1600x900:
                                         as a window of that size does)
    python tools/dev.py clip [--name=N] [--scene=res://...] [--seconds=S] [--fps=F]
                             [--start=S] [--crop=x,y,w,h] [--scale=N]
                             [--ui-room=WxH | --window=WxH]
                                         record the game to .shots/N.mp4 and its first
                                         frame to .shots/N.png (needs ffmpeg on PATH)
    python tools/dev.py sim --seed=N --minutes=M [--target-depth=D] [--stable-seconds=S]
                            [--buy-upgrades] [--timeline] [--spend-talents] [--winding]
                            [--travel] [--recruit] [--farm=AREA] [--rotate] [--gather]
                            [--save=FILE] [--write-save=FILE] [--stop-beaten=AREA]
                            [--pet=ID] [--works] [--works-look=H] [--no-knacks] [--no-round]
                            [--no-trader] [--no-tree]
                            [--series=E] [--table]
                                         run the simulation headless, print a JSON summary
                                         (--table: its rows every E minutes as text)

Standard library only. Godot is found through the GODOT environment
variable, else on PATH. Every Godot run has a timeout.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import ctypes
import dataclasses
import fnmatch
import io
import json
import os
import re
import shutil
import statistics
import subprocess
import sys
import tempfile
import threading
import time
import tokenize
from pathlib import Path
from typing import Callable

ROOT = Path(__file__).resolve().parent.parent

# Pinned so a formatter release cannot change what "formatted" means.
GDTOOLKIT = "gdtoolkit==4.5.0"
# The longest command its tools are given. Windows stops at 32,767 characters, and a launcher
# such as uvx starts a longer one than it was given.
COMMAND_CHARS = 16_000

# Folders whose .gd files are ours to format and lint (never addons/).
SOURCE_DIRS = ("sim", "game", "data", "tests", "tools")

# A run that prints more than this is stopped (a test that errors every frame never ends by
# itself), and a stopped run reports only this much of its end.
MAX_OUTPUT_BYTES = 64 * 1024 * 1024
TAIL_BYTES = 20_000

# Lines Godot prints when a script or the engine reports an error.
ERROR_MARKERS = ("SCRIPT ERROR", "Parse Error", "ERROR:")

# The shared test base, the one test script that may name a user:// path.
SHARED_TEST_BASE = "tests/colony_test.gd"
# The fixtures tests extend or make, held to the comment rule as the base is.
TEST_FIXTURES = "tests/support"
# Where monsters are listed, and where the script that moves each one lives.
MONSTER_DATA = "data/monsters"
MONSTER_SCRIPTS = "game/entities/monsters"

# A helper defined in more test scripts than this belongs in a fixture or the base.
MAX_HELPER_COPIES = 2
# The helper names allowed in more test scripts than that, each with its reason: {name: reason}.
LOCAL_TEST_HELPERS = "tools/local_test_helpers.json"
# Functions every test script may define: GUT's hooks.
GUT_HOOKS = ("before_all", "after_all", "before_each", "after_each")

# Set once a process has imported the project; a dev.py started under it skips its own import.
IMPORTED = "COLONY_PROJECT_IMPORTED"

# The tool tests that start Godot, run by the `tools` step after `compile` instead of by `art`.
GODOT_TOOL_TESTS = "tools/tests/godot"
# How long each of its modules takes, in seconds as CI printed them, so its shards come out even.
TOOL_TIMES = ROOT / GODOT_TOOL_TESTS / "tool_times.json"
# The most seconds the step's modules may take between them: all of them, and one shard's. The
# shard's ends inside its CI job's 25 minutes, so the step still says where the time went.
TOOLS_SECONDS = 2500
TOOLS_SHARD_SECONDS = 1200
# The first line of the table of each module's seconds, which `tool-times` looks for in a log.
TOOL_TIMES_HEADER = "tool test modules (seconds, class set-up included)"

# Where GUT finds the test scripts, as .gutconfig.json says (its dirs with subfolders, prefix,
# suffix): a shard lists its scripts itself, and must find the ones a whole run finds.
TEST_DIR = "tests"
TEST_PREFIX = "test_"
TEST_SUFFIX = ".gd"

# How long each GUT script takes, in seconds, so the shards come out even. It names every test
# script, so it lives under tests/, which no test of banned words reads (tools/ is read).
TEST_TIMES = ROOT / TEST_DIR / "test_times.json"

# The most Godot processes a test run starts unasked: a machine other lanes share has cores left.
MAX_JOBS = 8
# What one Godot running a part of the suite is reckoned to need, so a machine short of memory
# (other lanes run their suites on it too) starts few unasked. Of eight, the largest reaches
# 1.6 GB by its end.
JOB_MEMORY_BYTES = 3 * 1024**3 // 2

# Set to stop every command this process is running: each run_capped() sees it and stops its own.
STOP_RUNS = threading.Event()
# How a command stopped that way says so.
STOPPED = "stopped with the run it was part of"
# How many rows each table of `test --times` shows.
TIMES_SHOWN = 30

# Comment text that names a spec or a requirement, or tells history.
HISTORY = (
    r"(?i)\bspec \d",
    r"(?i)\bsince spec",
    r"(?i)\bthe old\b",
    r"(?i)\bas it was\b",
    r"(?i)\bas it did before\b",
    r"\bR\d+\b",
)
# game/ is held to more: a comment pointing at "the spec" tells a reader no more than its number.
GAME_HISTORY = (r"(?i)\bspecs?\b",)

# A commit carries none of these: Zak's rule in CLAUDE.md.
ATTRIBUTION = (
    (r"(?im)^\s*co-authored-by:", "a Co-Authored-By line"),
    (r"(?m)^\W*Generated with\b", 'a "Generated with" line'),
    (r"claude\.ai/code/session", "a session link"),
)

# gdlint's limits (its defaults), and how near to them the harness step starts to warn.
MAX_FILE_LINES = 1000
FILE_LINES_WARNING = 15
MAX_PUBLIC_METHODS = 20
PUBLIC_METHODS_WARNING = 1

# Caps tighter than gdlint's, a row each: the script, what is counted in it, the most allowed.
# A row whose script has a * holds every script of that pattern (as fnmatch reads it) that no
# other row names itself.
LINES = "lines"
PUBLIC_METHODS = "public methods"
CAPS: tuple[tuple[str, str, int], ...] = (
    ("sim/expedition/expedition.gd", LINES, 800),
    ("sim/expedition/expedition.gd", PUBLIC_METHODS, 16),
    ("game/effects/combat_effects.gd", LINES, 700),
    ("game/dev/showcase.gd", LINES, 750),
    ("game/hud/hud.gd", PUBLIC_METHODS, 15),
    ("sim/simulation.gd", PUBLIC_METHODS, 17),
    ("sim/party/hero.gd", PUBLIC_METHODS, 17),
    ("sim/combat/battle.gd", PUBLIC_METHODS, 17),
    ("game/effects/classes/class_drawer.gd", PUBLIC_METHODS, 17),
    ("game/effects/classes/*_drawer.gd", PUBLIC_METHODS, 12),
    ("game/entities/monsters/monster_moves.gd", PUBLIC_METHODS, 15),
    ("game/world/quest_props.gd", PUBLIC_METHODS, 17),
    ("game/world/side_props.gd", PUBLIC_METHODS, 17),
    ("game/ui/windows/hero_window.gd", PUBLIC_METHODS, 17),
    ("game/ui/windows/tally_window.gd", PUBLIC_METHODS, 17),
    ("game/ui/frame/hero_frame_view.gd", PUBLIC_METHODS, 17),
    ("game/ui/frame/stage_list.gd", PUBLIC_METHODS, 17),
    ("game/world/world.gd", LINES, 850),
    ("game/world/world.gd", PUBLIC_METHODS, 17),
    ("game/entities/character_sprite.gd", LINES, 850),
    ("game/entities/character_sprite.gd", PUBLIC_METHODS, 17),
)
# What to do about a script over its cap, by what is counted.
CAP_ADVICE = {
    LINES: "move a part of it into a script of its own",
    PUBLIC_METHODS: "move what others share from it into a class of its own",
}

# The one script that reads a key event's echo: every other asks it whether a press is fresh.
KEY_GUARD = "game/ui/key_book.gd"
# The UI's code, where a label's colour goes through one setter, and the setter's own script.
LABEL_CODE = ("game/hud/", "game/ui/", "game/effects/", "game/save/", "game/main.gd")
LABEL_SETTER = "game/ui/windows/window_text.gd"
# The game's code, where a colour is a UiColours or Deepglow name: nothing in it asks a
# `Palette` class, which the game has not got.
NO_PALETTE_FOLDER = "game/"
# The game's one pace: the script that says how fast game time runs, and its constant. Nothing
# else under game/ names a speed of the game, holds the pace's number where a time or a tick is
# worked on, or declares a pace of its own.
PACE_HOME = "game/game_pace.gd"
# The one script under game/ that connects to the world's events signal: every listener under
# game/ connects to World.listeners, saying the kinds it hears, and is called for no other.
LISTENER_HOME = "game/world/world.gd"
PACE_CONSTANT = "RATE"
# The rules of a fight and of the expedition: a cosmetic changes how a hero looks and nothing it
# can do, so no script under them reads the wardrobe or a cosmetic.
NO_WARDROBE_FOLDERS = ("sim/combat/", "sim/expedition/")
# The one answer to what colour a hero is drawn in, and what shows a class rather than a hero: no
# other script under game/ asks Deepglow for a class's colours, so a colourway reaches everything
# of a hero.
CLASS_COLOUR_ASKERS = ("game/art/hero_looks.gd", "game/ui/ui_colours.gd")
# The one script under game/ that builds the path of a hero's sheet, a class's own or a skin's
# (HeroLooks.sheet_of): whatever draws or measures a hero asks it, so a skin reaches all of it.
SHEET_HOME = "game/art/hero_looks.gd"
# The one script under game/ that writes a time's digits.
TIME_HOME = "game/ui/ui_format.gd"
# The folders whose scripts are tests or their bases, and the class each one reaches.
TEST_FOLDERS = ("tests/unit/", "tests/acceptance/")
TEST_BASE_CLASS = "ColonyTest"
# Where a fight is ended only through the test base's helper, which leaves the chamber, the
# state and the events as the simulation would: no script under it sets a battle to null.
FIGHT_ENDS_FOLDER = "tests/"
FIGHT_ENDER = "ColonyTest.end_fight"
# The tests, and the one script among them that changes Content's lists, through CONTENT_PUTTER,
# which lists a kind again as Content does on loading: a test elsewhere that builds a kind's ids
# itself leaves them in another order for every script after it in its process.
CONTENT_TESTS_FOLDER = "tests/"
CONTENT_PUTTER_HOME = "tests/colony_test.gd"
CONTENT_PUTTER = "ColonyTest._put_content"
# The class drawers' folder, the one script in it that keeps their landings, and the functions
# that keep them, which no other drawer declares again.
DRAWERS_FOLDER = "game/effects/classes/"
LANDING_BOOK = "game/effects/classes/landing_book.gd"
LANDING_FUNCTIONS = ("_settle", "_reach", "_find_shots", "_drop_landings")
# The helpers the drawers and their looks share, each with the one script under DRAWERS_FOLDER
# that declares it: a look or drawer that wants one calls it there.
DRAWER_HELPERS = {
    "last_landing": DRAWERS_FOLDER + "drawer_effects.gd",
    "added_by": DRAWERS_FOLDER + "drawer_effects.gd",
    "own_later": DRAWERS_FOLDER + "drawer_effects.gd",
    "play_out": DRAWERS_FOLDER + "drawer_math.gd",
    "ease_out": DRAWERS_FOLDER + "drawer_math.gd",
    "blinked": DRAWERS_FOLDER + "drawer_math.gd",
    "floor_wave": DRAWERS_FOLDER + "drawer_effects.gd",
    "_run": DRAWERS_FOLDER + "class_drawer.gd",
    "_let_go": DRAWERS_FOLDER + "class_drawer.gd",
    "_augment_of": DRAWERS_FOLDER + "class_drawer.gd",
    "world": DRAWERS_FOLDER + "drawer_canvas.gd",
    "rng": DRAWERS_FOLDER + "drawer_canvas.gd",
    "floor_row": DRAWERS_FOLDER + "drawer_canvas.gd",
    "height_of": DRAWERS_FOLDER + "drawer_fighters.gd",
    "middle_of": DRAWERS_FOLDER + "drawer_fighters.gd",
    "head_of": DRAWERS_FOLDER + "drawer_fighters.gd",
    "standing": DRAWERS_FOLDER + "drawer_fighters.gd",
    "find": DRAWERS_FOLDER + "class_drawer.gd",
    "keep": DRAWERS_FOLDER + "class_drawer.gd",
    "shape_of": DRAWERS_FOLDER + "class_drawer.gd",
    "reached": DRAWERS_FOLDER + "class_drawer.gd",
    "reached_at": DRAWERS_FOLDER + "class_drawer.gd",
}
# The helpers LANDING_BOOK answers under the same name, which the drawer's asks it.
LANDING_BOOK_ANSWERS = ("reached_at",)
# The one monster script that holds the helpers every monster's script shares, and the names a
# script gave its own copy of one, each with the home to call instead. A script whose helper
# differs names it for what it does.
MONSTER_BASE = MONSTER_SCRIPTS + "/monster_moves.gd"
MONSTER_HELPERS = {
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
}

# Names the simulation may not use: they tie it to the scene tree, to real
# time, or to the global random state, any of which breaks headless,
# repeatable runs. See docs/architecture.md.
SIM_FORBIDDEN_NAMES = (
    "Node",
    "Node2D",
    "Control",
    "SceneTree",
    "Engine",
    "Time",
    "OS",
    "Input",
    "DisplayServer",
    "get_tree",
)
SIM_FORBIDDEN_GLOBAL_CALLS = (
    "randi",
    "randf",
    "randfn",
    "randi_range",
    "randf_range",
    "randomize",
    "rand_from_seed",
)
# Array methods that draw from the global random state.
SIM_FORBIDDEN_METHODS = ("pick_random", "shuffle")


class StepFailed(Exception):
    """A check step did not pass; the message says why."""


# ---------------------------------------------------------------- running


def godot_binary() -> str:
    override = os.environ.get("GODOT")
    if override:
        return override
    # On Windows the console build is the one that writes to stdout.
    for name in ("godot_console", "godot"):
        found = shutil.which(name)
        if found:
            return found
    raise StepFailed("Godot not found: put it on PATH or set GODOT")


def run(command: list[str], timeout: int, env: dict[str, str] | None = None) -> tuple[int, str]:
    """Run a command from the project root, with [env] set over this process's environment;
    return its exit code and output."""
    return run_capped(command, timeout, MAX_OUTPUT_BYTES, env)


def run_capped(
    command: list[str], timeout: int, max_bytes: int, env: dict[str, str] | None = None
) -> tuple[int, str]:
    """As run(), with the output kept in a file and the run stopped if it grows past max_bytes.

    A test that prints an error every frame once wrote gigabytes into this process's memory and
    starved every other lane on the machine, so the output goes to disk and has a limit.
    """
    with tempfile.TemporaryFile() as sink:
        process = subprocess.Popen(
            command,
            cwd=ROOT,
            stdout=sink,
            stderr=subprocess.STDOUT,
            env={**os.environ, **env} if env else None,
        )
        deadline = time.monotonic() + timeout
        problem = ""
        try:
            while process.poll() is None:
                time.sleep(0.2)
                if os.fstat(sink.fileno()).st_size > max_bytes:
                    problem = f"stopped: more than {max_bytes // (1024 * 1024)} MB of output"
                elif time.monotonic() > deadline:
                    problem = f"timed out after {timeout}s"
                elif STOP_RUNS.is_set():
                    problem = STOPPED
                if problem:
                    break
        finally:
            # Also on Ctrl-C or any error here: the command is never left running.
            if process.poll() is None:
                stop_tree(process)
        size = os.fstat(sink.fileno()).st_size
        sink.seek(max(0, size - TAIL_BYTES) if problem else 0)
        output = sink.read().decode("utf-8", errors="replace").replace("\r\n", "\n")
    if problem:
        raise StepFailed(f"{problem}\n{output}")
    return process.returncode, output


def stop_tree(process: subprocess.Popen) -> None:
    """Stop this one process and the children it started (Godot's console build starts another)."""
    if os.name == "nt":
        subprocess.run(
            ["taskkill", "/PID", str(process.pid), "/T", "/F"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
    else:
        process.kill()
    try:
        process.wait(timeout=10)
    except subprocess.TimeoutExpired:
        process.kill()


def godot(args: list[str], timeout: int) -> tuple[int, str]:
    return run([godot_binary(), "--headless", "--path", str(ROOT), *args], timeout)


def gdtool(tool: str, options: list[str], files: list[str]) -> tuple[int, str]:
    """Run gdformat or gdlint on [files]: from PATH if installed, else through uvx.

    The files go in batches, so that no command is longer than COMMAND_CHARS. Every batch is run;
    return the first exit code that is not 0 (0 if all are) and every batch's output.
    """
    if shutil.which(tool):
        command, timeout = [tool, *options], 120
    elif shutil.which("uvx"):
        command, timeout = ["uvx", "--from", GDTOOLKIT, tool, *options], 300
    else:
        raise StepFailed(f"{tool} not found: `pip install {GDTOOLKIT}` or install uv")
    room = COMMAND_CHARS - len(subprocess.list2cmdline(command))
    batches: list[list[str]] = []
    used = room
    for file in files:
        size = len(subprocess.list2cmdline([file])) + 1
        if used + size > room:
            batches.append([])
            used = 0
        batches[-1].append(file)
        used += size
    results = [run([*command, *batch], timeout) for batch in batches]
    code = next((code for code, _output in results if code != 0), 0)
    return code, "\n".join(output.strip() for _code, output in results)


def error_lines(output: str, markers: tuple[str, ...] = ERROR_MARKERS) -> list[str]:
    return [line for line in output.splitlines() if any(m in line for m in markers)]


def tail(output: str, limit: int = 150) -> str:
    """The end of a long output, so a failure never floods the terminal."""
    lines = output.splitlines()
    if len(lines) <= limit:
        return output
    return f"... ({len(lines) - limit} earlier lines not shown)\n" + "\n".join(lines[-limit:])


def require_clean(code: int, output: str, what: str) -> None:
    errors = error_lines(output)
    if code != 0 or errors:
        shown = "\n".join(errors[:40]) if errors else tail(output)
        raise StepFailed(f"{what} failed (exit {code})\n{shown}")


def source_files() -> list[str]:
    files: list[str] = []
    for folder in SOURCE_DIRS:
        files += sorted(str(p.relative_to(ROOT)) for p in (ROOT / folder).rglob("*.gd"))
    return files


# ------------------------------------------------------------------ steps


def step_format() -> str:
    files = source_files()
    if not files:
        return "no scripts"
    code, output = gdtool("gdformat", ["--check"], files)
    if code != 0:
        raise StepFailed(f"gdformat: run `python tools/dev.py format`\n{output}")
    code, output = gdtool("gdlint", [], files)
    if code != 0:
        raise StepFailed(f"gdlint\n{output}")
    return f"{len(files)} scripts"


def strip_comments_and_strings(line: str) -> str:
    """Drop string literals and the trailing comment from one GDScript line."""
    line = re.sub(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', '""', line)
    return line.split("#", 1)[0]


def step_boundary() -> str:
    names = re.compile(r"(?<![\w.])(" + "|".join(SIM_FORBIDDEN_NAMES) + r")\b")
    calls = re.compile(r"(?<![\w.])(" + "|".join(SIM_FORBIDDEN_GLOBAL_CALLS) + r")\s*\(")
    methods = re.compile(r"\.(" + "|".join(SIM_FORBIDDEN_METHODS) + r")\s*\(")
    problems: list[str] = []
    files = sorted((ROOT / "sim").rglob("*.gd"))
    for path in files:
        for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            line = strip_comments_and_strings(raw)
            for pattern in (names, calls, methods):
                for match in pattern.finditer(line):
                    where = f"{path.relative_to(ROOT).as_posix()}:{number}"
                    problems.append(f"{where}: `{match.group(1)}` is not allowed in sim/")
    if problems:
        raise StepFailed("\n".join(problems))
    return f"{len(files)} sim scripts"


def tracked_files(pattern: str, root: Path = ROOT) -> list[str]:
    """The files git tracks under [root] matching [pattern], as posix paths relative to it."""
    code, output = run(["git", "-C", str(root), "ls-files", "--", pattern], timeout=60)
    if code != 0:
        raise StepFailed(f"git ls-files failed (exit {code})\n{tail(output)}")
    return sorted(line.strip() for line in output.splitlines() if line.strip())


def script_parent(text: str, scripts: dict[str, str]) -> str | None:
    """The script (a res:// relative path) that a GDScript's `extends` names, if it is one of ours."""
    match = re.search(r"^extends\s+(\S+)", text, re.MULTILINE)
    if not match:
        return None
    parent = match.group(1)
    if parent.startswith('"res://'):
        return parent.strip('"')[len("res://") :]
    return scripts.get(parent)


def harness_problems(root: Path = ROOT) -> list[str]:
    """Two of the written rules as checks, on the files git tracks under [root].

    A test script names no user:// path of its own (ColonyTest.save_path hands them out and
    deletes them), except in an assertion about a game class's DEFAULT_PATH. A test script that
    mentions user:// cleans up in after_all, itself or in a base it extends (a Main freed by GUT
    saves again after after_each). Every tracked .gd has its .gd.uid.
    """
    problems: list[str] = []
    scripts = tracked_files("*.gd", root)
    uids = set(tracked_files("*.gd.uid", root))
    for script in scripts:
        if script + ".uid" not in uids:
            name = Path(script).name
            problems.append(f"{script}: no {name}.uid beside it; commit the one Godot made")
    texts = {
        script: (root / script).read_text(encoding="utf-8")
        for script in scripts
        if (root / script).is_file()
    }
    class_names: dict[str, str] = {}
    for script, text in texts.items():
        match = re.search(r"^class_name\s+(\w+)", text, re.MULTILINE)
        if match:
            class_names[match.group(1)] = script
    for script, text in texts.items():
        if not script.startswith("tests/") or script == SHARED_TEST_BASE:
            continue
        for number, line in enumerate(text.splitlines(), 1):
            literals = re.findall(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', line)
            if not any("user://" in literal for literal in literals):
                continue
            # The one kind of line allowed: an assertion about the game's own default path.
            if re.match(r"\s*assert_\w+\(", line) and "DEFAULT_PATH" in line:
                continue
            problems.append(
                f"{script}:{number}: a user:// path of its own; take one from"
                " ColonyTest.save_path(), which deletes it"
            )
    for script, text in texts.items():
        if not script.startswith("tests/") or "user://" not in text:
            continue
        current: str | None = script
        seen: set[str] = set()
        cleans = False
        while current is not None and current in texts and current not in seen:
            seen.add(current)
            if re.search(r"^func after_all\(", texts[current], re.MULTILINE):
                cleans = True
                break
            current = script_parent(texts[current], class_names)
        if not cleans:
            problems.append(
                f"{script}: mentions user:// but neither it nor a base it extends defines after_all"
            )
    return problems + helper_copy_problems(texts, root)


def helper_copy_problems(texts: dict[str, str], root: Path = ROOT) -> list[str]:
    """Each helper defined in more than MAX_HELPER_COPIES test scripts, unless LOCAL_TEST_HELPERS
    lists its name with every script that defines it ({name: {"reason", "scripts"}}): a script
    the entry does not name is a copy like any other. GUT's hooks and test_ functions are every
    script's own.
    """
    allowed_path = root / LOCAL_TEST_HELPERS
    allowed: dict[str, set[str]] = {}
    if allowed_path.is_file():
        for name, entry in json.loads(allowed_path.read_text(encoding="utf-8")).items():
            allowed[name] = set(entry.get("scripts", [])) if isinstance(entry, dict) else set()
    defined: dict[str, list[str]] = {}
    for script, text in texts.items():
        if not script.startswith("tests/"):
            continue
        names = set(re.findall(r"^(?:static\s+)?func\s+(\w+)", text, re.MULTILINE))
        for name in names:
            if name in GUT_HOOKS or name.startswith("test_"):
                continue
            defined.setdefault(name, []).append(script)
    problems: list[str] = []
    for name, scripts in sorted(defined.items()):
        if len(scripts) <= MAX_HELPER_COPIES:
            continue
        if name in allowed:
            unlisted = sorted(set(scripts) - allowed[name])
            if unlisted:
                problems.append(
                    f"{name} is also defined in {', '.join(unlisted)}, which {LOCAL_TEST_HELPERS}"
                    " does not list for it; share it, or add the script to its entry if it is"
                    " another helper again"
                )
            continue
        problems.append(
            f"{name} is defined in {len(scripts)} test scripts ({', '.join(sorted(scripts))});"
            f" share it from a fixture under {TEST_FIXTURES}/ or ColonyTest, or list it with"
            f" its reason and scripts in {LOCAL_TEST_HELPERS}"
        )
    return problems


def reaches_test_base(script: str, texts: dict[str, str], class_names: dict[str, str]) -> bool:
    """Whether [script]'s chain of `extends` reaches TEST_BASE_CLASS, by name or through bases."""
    current: str | None = script
    seen: set[str] = set()
    while current is not None and current in texts and current not in seen:
        seen.add(current)
        named = re.search(r"^extends\s+(\S+)", texts[current], re.MULTILINE)
        if current == SHARED_TEST_BASE or (named and named.group(1) == TEST_BASE_CLASS):
            return True
        current = script_parent(texts[current], class_names)
    return False


def rule_problems(root: Path = ROOT) -> list[str]:
    """Fourteen rules about what a script's text may say, on the scripts git tracks under [root];
    each problem names its file and line, and what to do instead.

    Under game/ only KEY_GUARD reads a key event's echo (`.echo` or `is_echo(`). In LABEL_CODE
    only LABEL_SETTER overrides a label's font colour. A script under TEST_FOLDERS extends
    TEST_BASE_CLASS, itself or through its bases. Under DRAWERS_FOLDER only LANDING_BOOK
    declares one of LANDING_FUNCTIONS, and each of DRAWER_HELPERS is declared only in the script
    it names (LANDING_BOOK_ANSWERS apart, in LANDING_BOOK). Under MONSTER_SCRIPTS only MONSTER_BASE declares one of
    MONSTER_HELPERS. No script under NO_PALETTE_FOLDER asks a `Palette.`. No script under
    FIGHT_ENDS_FOLDER sets a `.battle` to null: it calls FIGHT_ENDER. Under CONTENT_TESTS_FOLDER
    only CONTENT_PUTTER_HOME names `Content._ids` or `Content._defs`. Under game/ no line
    (its comment too) names a speed of the game, and outside PACE_HOME none holds the pace's
    number beside a time or a tick, nor declares a pace of its own. Under game/ only LISTENER_HOME
    connects to `sim_event`. No script under NO_WARDROBE_FOLDERS names the wardrobe or a
    cosmetic. Under game/ only CLASS_COLOUR_ASKERS ask `Deepglow.of_class`, and only SHEET_HOME
    names a hero sheet's folder or asks a skin's sheet (a folder's constant on its own line
    apart). Under game/ only TIME_HOME writes a time's digits (`%d:%02d`). Other comments are not read.
    """
    speed = re.compile(r"(?i)(?<![a-z0-9])_?world\.speed\b|\bset_speed\b|\bcycle_speed\b")
    pace = pace_number(root)
    pace_meant = re.compile(
        r"(?<![\w.])%s(?![\w.]).*\b(delta|\w*tick\w*|\w*TICK\w*|\w*pace\w*|\w*PACE\w*)\b"
        r"|\b(delta|\w*tick\w*|\w*TICK\w*|\w*pace\w*|\w*PACE\w*)\b.*(?<![\w.])%s(?![\w.])"
        % (re.escape(pace), re.escape(pace))
    )
    own_pace = re.compile(
        r"^\s*(?:static\s+)?(?:const|var)\s+(?i:game_pace|game_rate|game_speed)\b"
        r"[^=]*=\s*[\d.]+\s*$"
    )
    palette = re.compile(r"\bPalette\.")
    wardrobe = re.compile(r"(?i)wardrobe|cosmetic")
    class_colour = re.compile(r"\bDeepglow\.of_class\b")
    # Any mention: a folder kept in a variable, or a skin's sheet asked of its definition, makes
    # a sheet's address as surely as a format string does.
    sheet_path = re.compile(
        r"\b(?:HEROES|SKINS)_DIR\b|\.skin_sheet\(|sprites/heroes\b|cosmetics/skins\b"
    )
    sheet_constant = re.compile(r"^\s*const\s+(?:HEROES|SKINS)_DIR\b")
    time_digits = re.compile(r"%\d*d:%0\dd")
    battle_dropped = re.compile(r"\.battle\s*=\s*null\b")
    content_lists = re.compile(r"\bContent\._(?:ids|defs)\b")
    echo = re.compile(r"\.echo\b|\bis_echo\(")
    landing_function = re.compile(r"^(?:static\s+)?func\s+(%s)\b" % "|".join(LANDING_FUNCTIONS))
    monster_helper = re.compile(r"^(?:static\s+)?func\s+(%s)\(" % "|".join(MONSTER_HELPERS))
    drawer_helper = re.compile(r"^(?:static\s+)?func\s+(%s)\(" % "|".join(DRAWER_HELPERS))
    font_colour = re.compile(r'add_theme_color_override\(\s*&?"font_color"')
    # The signal connected, named in a connect, made with Signal(), or held to connect later.
    hears_signal = re.compile(
        r'\bsim_event\.connect\(|\.connect\(\s*&?"sim_event"'
        r'|\bSignal\([^)]*"sim_event"|=\s*[\w.]*\bsim_event\s*$'
    )
    texts = {
        script: (root / script).read_text(encoding="utf-8")
        for script in tracked_files("*.gd", root)
        if (root / script).is_file()
    }
    class_names: dict[str, str] = {}
    for script, text in texts.items():
        match = re.search(r"^class_name\s+(\w+)", text, re.MULTILINE)
        if match:
            class_names[match.group(1)] = script
    problems: list[str] = []
    for script, text in texts.items():
        code = [line[: len(line) - len(gd_comment(line))] for line in text.splitlines()]
        if script.startswith("game/") and script != KEY_GUARD:
            for number, line in enumerate(code, 1):
                if echo.search(line):
                    problems.append(
                        f"{script}:{number}: reads a key event's echo; ask"
                        " KeyBook.pressed(event, key) or KeyBook.fresh_key(event)"
                    )
        if script.startswith("game/") and script != LISTENER_HOME:
            for number, line in enumerate(code, 1):
                if hears_signal.search(line):
                    problems.append(
                        f"{script}:{number}: connects to the world's sim_event itself; call"
                        " world.listeners.hear(listener, kinds), naming the kinds it hears"
                    )
        if script.startswith("game/"):
            for number, line in enumerate(text.splitlines(), 1):
                if speed.search(line):
                    problems.append(
                        f"{script}:{number}: names a speed of the game, which has none; what"
                        " follows the simulation asks GamePace"
                    )
        if script.startswith("game/") and script != PACE_HOME:
            for number, line in enumerate(code, 1):
                if pace and pace_meant.search(line):
                    problems.append(
                        f"{script}:{number}: holds the pace's number ({pace}) beside a time or"
                        " a tick; ask GamePace, the one place that says it"
                    )
                elif own_pace.match(line):
                    problems.append(
                        f"{script}:{number}: declares a pace of its own; ask GamePace, the one"
                        " place that says it"
                    )
        if script.startswith(NO_PALETTE_FOLDER):
            for number, line in enumerate(code, 1):
                if palette.search(line):
                    problems.append(
                        f"{script}:{number}: asks Palette, which is no class; ask"
                        " UiColours.colour(name) for a UI colour, a class's or an area's light,"
                        " or Deepglow"
                    )
        if script.startswith(NO_WARDROBE_FOLDERS):
            for number, line in enumerate(code, 1):
                if wardrobe.search(line):
                    problems.append(
                        f"{script}:{number}: reads the wardrobe, which is looks and never power;"
                        " a fight and the expedition play alike whatever a hero wears"
                    )
        if script.startswith("game/") and script not in CLASS_COLOUR_ASKERS:
            for number, line in enumerate(code, 1):
                if class_colour.search(line):
                    problems.append(
                        f"{script}:{number}: asks Deepglow for a class's colours; ask"
                        " HeroLooks.tone_of(class) for a hero, which wears its colourway, or"
                        " HeroLooks.class_tone(class) for a class shown, not a hero"
                    )
        if script.startswith("game/") and script != SHEET_HOME:
            for number, line in enumerate(code, 1):
                if sheet_path.search(line) and not sheet_constant.match(line):
                    problems.append(
                        f"{script}:{number}: builds a hero's sheet's path; ask"
                        " HeroLooks.sheet_of(class) for a hero, which wears its skin, or"
                        " HeroLooks.sheet_for(class, skin)"
                    )
        if script.startswith("game/") and script != TIME_HOME:
            for number, line in enumerate(code, 1):
                if time_digits.search(line):
                    problems.append(
                        f"{script}:{number}: writes a time's digits by hand; ask"
                        " UiFormat.duration(seconds, is_countdown) for minutes and hours, or"
                        " UiFormat.clock(seconds) for a countdown of seconds"
                    )
        if script.startswith(FIGHT_ENDS_FOLDER):
            for number, line in enumerate(code, 1):
                if battle_dropped.search(line):
                    problems.append(
                        f"{script}:{number}: ends a fight by setting its battle to null, which"
                        f" leaves the chamber thought fought in; call {FIGHT_ENDER}(sim)"
                    )
        if script.startswith(CONTENT_TESTS_FOLDER) and script != CONTENT_PUTTER_HOME:
            for number, line in enumerate(code, 1):
                if content_lists.search(line):
                    problems.append(
                        f"{script}:{number}: reaches into Content's lists, which every later"
                        f" script of the process reads; call {CONTENT_PUTTER}(kind, id, def) and"
                        " again with null when the test ends"
                    )
        if script.startswith(LABEL_CODE) and script != LABEL_SETTER:
            joined = "\n".join(code)
            for found in font_colour.finditer(joined):
                number = joined.count("\n", 0, found.start()) + 1
                problems.append(
                    f"{script}:{number}: sets a label's font colour by hand; call"
                    " WindowText.set_colour(label, colour), which sets it only on a change"
                )
        if script.startswith(DRAWERS_FOLDER) and script != LANDING_BOOK:
            for number, line in enumerate(code, 1):
                found = landing_function.match(line)
                if found:
                    problems.append(
                        f"{script}:{number}: declares {found.group(1)}, the landings' own;"
                        " hold a LandingBook and let it keep them"
                    )
        if script.startswith(DRAWERS_FOLDER):
            for number, line in enumerate(code, 1):
                found = drawer_helper.match(line)
                if found and script == LANDING_BOOK and found.group(1) in LANDING_BOOK_ANSWERS:
                    continue
                if found and DRAWER_HELPERS[found.group(1)] != script:
                    home = DRAWER_HELPERS[found.group(1)]
                    problems.append(
                        f"{script}:{number}: declares {found.group(1)} again; call the one in"
                        f" {home}, or name a function that differs for what it does"
                    )
        if script.startswith(MONSTER_SCRIPTS + "/") and script != MONSTER_BASE:
            for number, line in enumerate(code, 1):
                found = monster_helper.match(line)
                if found:
                    problems.append(
                        f"{script}:{number}: declares {found.group(1)}, a copy of a shared"
                        f" helper; call {MONSTER_HELPERS[found.group(1)]}, or name one that"
                        " differs for what it does"
                    )
        if script.startswith(TEST_FOLDERS) and not reaches_test_base(script, texts, class_names):
            extends = [n for n, line in enumerate(code, 1) if line.startswith("extends")]
            problems.append(
                f"{script}:{extends[0] if extends else 1}: does not extend {TEST_BASE_CLASS};"
                f" extend it, a fixture under {TEST_FIXTURES}/ or a base built on one"
            )
    return problems


def pace_number(root: Path = ROOT) -> str:
    """The game's pace as PACE_HOME under [root] writes it, or "" where there is no such script."""
    home = root / PACE_HOME
    if not home.is_file():
        return ""
    found = re.search(
        r"^const %s: float = ([\d.]+)$" % PACE_CONSTANT, home.read_text(encoding="utf-8"), re.MULTILINE
    )
    return found.group(1) if found else ""


def public_methods(text: str) -> int:
    """A script's public methods as gdlint counts them: no leading _, not static."""
    return len(re.findall(r"^func\s+[A-Za-z]", text, re.MULTILINE))


def cap_problems(root: Path = ROOT) -> list[str]:
    """Each script of CAPS under [root] that is over its cap."""
    problems: list[str] = []
    named = {script for script, _, _ in CAPS if "*" not in script}
    for row, counted, most in CAPS:
        scripts = [row]
        if "*" in row:
            folder, _, pattern = row.rpartition("/")
            found = sorted(path.name for path in (root / folder).glob("*.gd"))
            scripts = [f"{folder}/{name}" for name in fnmatch.filter(found, pattern)]
        for script in scripts:
            path = root / script
            if not path.is_file() or (script in named and script != row):
                continue
            text = path.read_text(encoding="utf-8")
            count = public_methods(text) if counted == PUBLIC_METHODS else len(text.splitlines())
            if count > most:
                problems.append(
                    f"{script}: {count} {counted}; it is held to {most}: {CAP_ADVICE[counted]}"
                )
    return problems


def gd_comment(line: str) -> str:
    """The comment on one GDScript line, from its # to the end, or "" if it has none."""
    quote = ""
    i = 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == "\\":
                i += 1
            elif c == quote:
                quote = ""
        elif c in "\"'":
            quote = c
        elif c == "#":
            return line[i:]
        i += 1
    return ""


def py_comments(text: str) -> list[tuple[int, str, bool]]:
    """Each comment in Python source as (line, text, whether it stands on a line of its own).

    Raises tokenize.TokenError or SyntaxError on source that does not tokenize.
    """
    found: list[tuple[int, str, bool]] = []
    for token in tokenize.generate_tokens(io.StringIO(text).readline):
        if token.type == tokenize.COMMENT:
            whole = token.line.strip().startswith("#")
            found.append((token.start[0], token.string, whole))
    return found


def comments(path: Path) -> list[tuple[int, str]]:
    """The comments in a script as (first line, text): a run of whole-line comments joined into
    one text, so a reference wrapped over two lines is read whole, and a comment after code alone.
    """
    text = path.read_text(encoding="utf-8")
    if path.suffix == ".py":
        each = py_comments(text)
    else:
        each = []
        for number, line in enumerate(text.splitlines(), 1):
            comment = gd_comment(line)
            if comment:
                each.append((number, comment, line.strip().startswith("#")))
    found: list[tuple[int, str]] = []
    run_start = 0
    run: list[str] = []
    last = 0
    for number, comment, whole in each:
        words = comment.lstrip("#").strip()
        if whole and run and number == last + 1:
            run.append(words)
        else:
            if run:
                found.append((run_start, " ".join(run)))
                run = []
            if whole:
                run_start, run = number, [words]
            else:
                found.append((number, words))
        last = number
    if run:
        found.append((run_start, " ".join(run)))
    return found


def comment_scripts(root: Path) -> list[Path]:
    """The scripts held to the comment rule: sim/, game/, tools/ but its tests, the test base."""
    found: list[Path] = []
    for folder in ("sim", "game", "tools"):
        for path in sorted((root / folder).rglob("*")):
            relative = path.relative_to(root).as_posix()
            if path.suffix in (".gd", ".py") and not relative.startswith("tools/tests/"):
                found.append(path)
    if (root / SHARED_TEST_BASE).is_file():
        found.append(root / SHARED_TEST_BASE)
    found.extend(sorted((root / TEST_FIXTURES).rglob("*.gd")))
    return found


def comment_problems(root: Path = ROOT) -> list[str]:
    """Every comment that names a spec or requirement or tells history (CLAUDE.md's rule)."""
    history = [re.compile(pattern) for pattern in HISTORY]
    game = history + [re.compile(pattern) for pattern in GAME_HISTORY]
    problems: list[str] = []
    for path in comment_scripts(root):
        relative = path.relative_to(root).as_posix()
        patterns = game if relative.startswith("game/") else history
        try:
            found = comments(path)
        except (tokenize.TokenError, SyntaxError) as failure:
            problems.append(f"{relative}: its comments cannot be read, as it does not tokenize: {failure}")
            continue
        for number, text in found:
            if any(pattern.search(text) for pattern in patterns):
                problems.append(
                    f"{relative}:{number}: a comment that names a spec or tells history: {text}"
                )
    return problems


def git_in(root: Path, args: list[str]) -> tuple[int, str]:
    return run(["git", "-C", str(root), *args], timeout=60)


def commit_range(root: Path = ROOT) -> list[str]:
    """The commits on this branch as `git log` arguments: origin/dev..HEAD, or HEAD alone with no
    origin/dev to compare with (a shallow checkout), or none in a repository with no commit.
    """
    code, _ = git_in(root, ["rev-parse", "--verify", "-q", "HEAD"])
    if code != 0:
        return []
    code, _ = git_in(root, ["rev-parse", "--verify", "-q", "origin/dev"])
    return ["origin/dev..HEAD"] if code == 0 else ["-1", "HEAD"]


def attribution_problems(root: Path = ROOT) -> list[str]:
    """Each commit in commit_range whose message carries an attribution line or a session link."""
    commits = commit_range(root)
    if not commits:
        return []
    code, output = git_in(root, ["log", "--format=%h %s%x00%B%x1e", *commits])
    if code != 0:
        raise StepFailed(f"git log failed (exit {code})\n{tail(output)}")
    problems: list[str] = []
    for entry in output.split("\x1e"):
        if "\x00" not in entry:
            continue
        name, message = entry.strip("\n").split("\x00", 1)
        for pattern, what in ATTRIBUTION:
            if re.search(pattern, message):
                problems.append(f"commit {name}: {what}; reword it out (CLAUDE.md, Commits)")
    return problems


def cap_warnings(root: Path = ROOT) -> list[str]:
    """Each script near gdlint's limit on lines or on a class's public methods."""
    warnings: list[str] = []
    for folder in SOURCE_DIRS:
        for path in sorted((root / folder).rglob("*.gd")):
            text = path.read_text(encoding="utf-8")
            relative = path.relative_to(root).as_posix()
            lines = len(text.splitlines())
            if lines >= MAX_FILE_LINES - FILE_LINES_WARNING:
                warnings.append(f"{relative}: {lines} lines; gdlint stops at {MAX_FILE_LINES}")
            public = public_methods(text)
            if public >= MAX_PUBLIC_METHODS - PUBLIC_METHODS_WARNING:
                warnings.append(
                    f"{relative}: {public} public methods; gdlint stops at {MAX_PUBLIC_METHODS}"
                )
    return warnings


def step_harness(root: Path = ROOT) -> str:
    commits = commit_range(root)
    shown = " ".join(commits).replace("-1 HEAD", "HEAD alone (no origin/dev)") or "none"
    print(f"[harness] commits read for attribution lines: {shown}")
    problems = harness_problems(root) + comment_problems(root) + attribution_problems(root)
    problems += rule_problems(root) + cap_problems(root)
    if problems:
        raise StepFailed("\n".join(problems))
    warnings = cap_warnings(root)
    for warning in warnings:
        print(f"[harness] near a cap: {warning}")
    return (
        "tests clean up, every script has its uid, comments and commits are clean,"
        f" the text rules and {len(CAPS)} file caps hold, {len(warnings)} near a lint cap"
    )


def tool_tests(
    folder: str, timeout: int, env: dict[str, str] | None = None, module: str | None = None
) -> str:
    """Run the Python tests in one folder (not the folders under it), or in its one [module],
    with [env] set; return how many ran."""
    python = sys.executable or "python"
    command = [python, "-m", "unittest", "discover", "-s", folder, "-t", folder]
    if module:
        command += ["-p", module]
    code, output = run(command, timeout=timeout, env=env)
    if code != 0:
        raise StepFailed(f"{folder} failed (exit {code})\n{tail(output)}")
    tests = re.search(r"^Ran (\d+) tests?", output, re.MULTILINE)
    return tests.group(1) if tests else "0"


def step_art() -> str:
    """The tool tests that need no Godot, then the art and sound lints."""
    python = sys.executable or "python"
    # GODOT is Python here, which exits with an error on Godot's arguments: a tool test that
    # starts Godot belongs in GODOT_TOOL_TESTS, and one left here fails instead.
    count = tool_tests("tools/tests", timeout=300, env={"GODOT": python})
    code, output = run([python, "tools/art.py", "lint"], timeout=300)
    if code != 0:
        raise StepFailed(f"fix these, then `python tools/art.py bake`\n{tail(output)}")
    art = output.strip().splitlines()[-1]
    # The sound lint belongs here too: sounds are baked from recipes like sprites.
    code, output = run([python, "tools/sfx.py", "lint"], timeout=300)
    if code != 0:
        raise StepFailed(f"fix these, then `python tools/sfx.py bake`\n{tail(output)}")
    return f"{count} tool tests, {art}, {output.strip().splitlines()[-1]}"


def import_project() -> None:
    """Build Godot's import cache; raise StepFailed if scripts do not parse.

    Anything that runs Godot from a fresh checkout calls this first.
    """
    code, output = godot(["--import"], timeout=600)
    if code == 0 and error_lines(output):
        # On a fresh checkout Godot loads the project (its theme, for one)
        # before it has imported the assets that depends on, and reports
        # errors that a second pass does not have. Judge the second pass.
        code, output = godot(["--import"], timeout=600)
    if code != 0 or error_lines(output, ("SCRIPT ERROR", "Parse Error")):
        shown = "\n".join(error_lines(output)[:40]) or tail(output)
        raise StepFailed(f"import failed (exit {code})\n{shown}")


def ensure_imported() -> None:
    """Import the project unless this process, or the dev.py that started it, already has.

    Every step that runs Godot calls this, so a check imports once and a step run alone still
    imports for itself.
    """
    if os.environ.get(IMPORTED) == "1":
        return
    import_project()
    os.environ[IMPORTED] = "1"


def step_compile() -> str:
    ensure_imported()
    code, output = godot(["-s", "res://tools/godot/compile_all.gd"], timeout=300)
    require_clean(code, output, "compile")
    return last_line(output, "[compile]")


def tool_modules() -> list[str]:
    """The file name of each module in GODOT_TOOL_TESTS, as unittest finds them."""
    return sorted(path.name for path in (ROOT / GODOT_TOOL_TESTS).glob("test*.py"))


def tool_times_table(seconds: dict[str, float]) -> str:
    """Each module's [seconds], slowest first, then their sum. `tool-times` reads it back."""
    slowest = sorted(seconds.items(), key=lambda item: (-item[1], item[0]))
    lines = [TOOL_TIMES_HEADER]
    lines += [f"{taken:8.1f}  {module}" for module, taken in slowest]
    lines.append(f"{sum(seconds.values()):8.1f}  in all, {len(seconds)} modules")
    return "\n".join(lines)


def step_tools(shard: tuple[int, int] | None = None) -> str:
    """The tool tests that start Godot: the headless sim runs and the real shots.

    Each module (of [shard]: those of that part) is run by a Python of its own, one after
    another, so its seconds are all it cost. One that fails does not stop the rest.
    """
    modules = tool_modules()
    which = ""
    if shard:
        index, count = shard
        every = len(modules)
        modules = split_tool_modules(modules, count)[index - 1]
        if not modules:
            raise StepFailed(f"shard {index}/{count} holds no module: there are {every}")
        which = f", shard {index}/{count}: {len(modules)} of {every} modules"
    ensure_imported()
    seconds: dict[str, float] = {}
    failures: list[str] = []
    ran = 0
    deadline = time.monotonic() + (TOOLS_SHARD_SECONDS if shard else TOOLS_SECONDS)
    for module in modules:
        started = time.monotonic()
        try:
            left = max(1, int(deadline - started))
            ran += int(tool_tests(GODOT_TOOL_TESTS, timeout=left, module=module))
        except StepFailed as failure:
            failures.append(f"{module}: {failure}")
        seconds[module] = time.monotonic() - started
    print(tool_times_table(seconds))
    if failures:
        raise StepFailed("\n\n".join(failures))
    return f"{ran} tool tests that run Godot{which}"


def test_scripts(root: Path = ROOT) -> list[str]:
    """Every GUT test script, as a path relative to [root], found as .gutconfig.json finds them."""
    found = (root / TEST_DIR).rglob(f"{TEST_PREFIX}*{TEST_SUFFIX}")
    return sorted(path.relative_to(root).as_posix() for path in found)


def parse_shard(text: str) -> tuple[int, int]:
    """`I/N` as (I, N), refusing anything but 1 <= I <= N."""
    match = re.fullmatch(r"(\d+)/(\d+)", text.strip())
    if not match or not 1 <= int(match.group(1)) <= int(match.group(2)):
        raise argparse.ArgumentTypeError(f"a shard is I/N with 1 <= I <= N, not {text!r}")
    return int(match.group(1)), int(match.group(2))


def split_evenly(names: list[str], times: dict[str, float], count: int) -> list[list[str]]:
    """[names] in [count] parts of about the same time, the same whatever order they come in.

    The slowest go first, each to the part with the least time so far (the lower part on a tie),
    by the seconds in [times]; a name it does not list counts as the middle one of those it lists.
    """
    usual = statistics.median_low(times.values()) if times else 1.0
    parts: list[list[str]] = [[] for _ in range(count)]
    loads = [0.0] * count
    for name in sorted(names, key=lambda n: (-times.get(n, usual), n)):
        lightest = loads.index(min(loads))
        parts[lightest].append(name)
        loads[lightest] += times.get(name, usual)
    return [sorted(part) for part in parts]


def split_scripts(scripts: list[str], count: int) -> list[list[str]]:
    """The GUT [scripts] in [count] even parts by the times in TEST_TIMES."""
    times: dict[str, float] = json.loads(TEST_TIMES.read_text(encoding="utf-8"))
    return split_evenly(scripts, times, count)


def split_tool_modules(modules: list[str], count: int) -> list[list[str]]:
    """The tool test [modules] in [count] even parts by the times in TOOL_TIMES."""
    times: dict[str, float] = json.loads(TOOL_TIMES.read_text(encoding="utf-8"))
    return split_evenly(modules, times, count)


def shard_scripts(scripts: list[str], index: int, count: int) -> list[str]:
    """The [index]-th of the [count] parts split_scripts makes of [scripts]."""
    return split_scripts(scripts, count)[index - 1]


def free_memory_bytes() -> int | None:
    """The memory free for new processes, or None where this cannot tell."""
    if os.name == "nt":

        class MemoryStatus(ctypes.Structure):
            _fields_ = [("length", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [
                (name, ctypes.c_ulonglong)
                for name in ("total", "free", "page", "free_page", "virtual", "free_virtual", "x")
            ]

        status = MemoryStatus()
        status.length = ctypes.sizeof(status)
        if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):
            return int(status.free)
        return None
    try:
        text = Path("/proc/meminfo").read_text(encoding="utf-8")
    except OSError:
        return None
    found = re.search(r"^MemAvailable:\s+(\d+) kB", text, re.MULTILINE)
    return int(found.group(1)) * 1024 if found else None


def default_jobs(cores: int | None = None, free_bytes: int | None = -1) -> int:
    """How many Godot processes a test run starts when --jobs does not say: one for every two
    cores (each Godot keeps threads of its own busy), no more than the free memory holds at
    JOB_MEMORY_BYTES each, at most MAX_JOBS and at least one. [free_bytes] None is "unknown";
    left out, both are this machine's."""
    if cores is None:
        cores = os.cpu_count() or 1
    if free_bytes == -1:
        free_bytes = free_memory_bytes()
    jobs = min(MAX_JOBS, cores // 2)
    if free_bytes is not None:
        jobs = min(jobs, free_bytes // JOB_MEMORY_BYTES)
    return max(1, jobs)


def parse_jobs(text: str) -> int:
    """`N` as a count of processes, refusing anything under 1."""
    if not re.fullmatch(r"\d+", text.strip()) or int(text) < 1:
        raise argparse.ArgumentTypeError(f"--jobs is a count of processes, 1 or more, not {text!r}")
    return int(text)


def unasserted_tests(output: str) -> list[str]:
    """The tests GUT's [output] reports as risky (no assert) or pending, as "script::test".

    GUT counts such a test as neither passing nor failing, so it would pass the step unseen. While
    it runs, GUT prints each script's path, then "* <test>" for each test and a "[Risky]" or
    "[Pending]" line under one that is either; its totals give "Risky/Pending <count>".
    """
    found: list[str] = []
    script = test = ""
    for raw in output.splitlines():
        line = re.sub(r"\x1b\[[0-9;]*m", "", raw).strip()
        if line.startswith("= Run Summary"):
            break
        if re.fullmatch(r"res://\S+\.gd", line):
            script, test = line, ""
        elif line.startswith("* "):
            test = line[2:].strip()
        elif line.startswith(("[Risky]", "[Pending]")):
            named = f"{script}::{test or '(the script)'}"
            if named not in found:
                found.append(named)
    totals = re.search(r"^\s*Risky/Pending\s+(\d+)", output, re.MULTILINE)
    if totals and int(totals.group(1)) > 0 and not found:
        found.append(f"{totals.group(1)} risky or pending tests (GUT did not name them)")
    return found


def parse_times(junit: str) -> list[tuple[str, str, float]]:
    """(script, test, seconds) for each test in the JUnit file GUT wrote, in its order.

    Read by its tags, not as XML: a failure's text may hold anything, and sits in CDATA.
    """
    plain = re.sub(r"<!\[CDATA\[.*?\]\]>", "", junit, flags=re.DOTALL)
    case = r'<testcase name="([^"]*)"[^>]*? classname="([^"]*)" time="([^"]*)" >'
    return [(found[1], found[0], float(found[2])) for found in re.findall(case, plain)]


def script_seconds(rows: list[tuple[str, str, float]]) -> dict[str, float]:
    """Each script's seconds: the sum of its tests' in [rows]."""
    scripts: dict[str, float] = {}
    for script, _test, seconds in rows:
        scripts[script] = scripts.get(script, 0.0) + seconds
    return scripts


def write_times(path: Path, seconds: dict[str, float]) -> None:
    """Write [seconds] to [path] by name, to a tenth and never 0: what they hold and no more."""
    listed = {name: max(0.1, round(seconds[name], 1)) for name in sorted(seconds)}
    path.write_text(json.dumps(listed, indent=1) + "\n", encoding="utf-8", newline="\n")


def logged_tool_times(logs: list[str]) -> dict[str, float]:
    """Each module's seconds from the tables step_tools printed in [logs], each line of which may
    follow CI's own job, step and time; raise ValueError if a log has none, a module is told twice,
    or the step failed: a module that ran out of time took longer than its table says."""
    seconds: dict[str, float] = {}
    for number, log in enumerate(logs, 1):
        in_table = found = False
        for line in log.splitlines():
            if re.search(r"(?:^| )\[tools\] FAIL$", line):
                raise ValueError(f"the tools step failed in log {number}: give a passing run's")
            if line.endswith(TOOL_TIMES_HEADER):
                in_table = found = True
                continue
            row = re.search(r"(?:^| )(\d+\.\d)  (\S+\.py)$", line) if in_table else None
            if row is None:
                in_table = False
            elif row[2] in seconds:
                raise ValueError(f"{row[2]} is listed twice: give the logs of one run")
            else:
                seconds[row[2]] = float(row[1])
        if not found:
            raise ValueError(f"log {number} has no table of tool test modules")
    return seconds


def times_table(rows: list[tuple[str, str, float]], wall_seconds: float) -> str:
    """The slowest TIMES_SHOWN scripts and tests of [rows] with their seconds, then the total.

    A script's seconds are those of its tests (GUT times each test with its before_each and
    after_each): loading it and its before_all are in the wall time only.
    """
    scripts = script_seconds(rows)
    slowest_scripts = sorted(scripts.items(), key=lambda item: (-item[1], item[0]))
    slowest_tests = sorted(rows, key=lambda row: (-row[2], row[0], row[1]))
    lines = ["slowest test scripts (seconds in their tests)"]
    lines += [f"{seconds:8.1f}  {script}" for script, seconds in slowest_scripts[:TIMES_SHOWN]]
    lines.append("slowest tests")
    lines += [f"{secs:8.1f}  {script}::{name}" for script, name, secs in slowest_tests[:TIMES_SHOWN]]
    in_tests = sum(scripts.values())
    lines.append(
        f"total: {len(rows)} tests in {len(scripts)} scripts, {in_tests:.1f}s in tests,"
        f" {wall_seconds:.1f}s wall"
    )
    return "\n".join(lines)


def test_function_count(root: Path = ROOT) -> int:
    """How many test functions the scripts under tests/ define, bases and fixtures included."""
    return sum(
        len(re.findall(r"^func test_\w+", path.read_text(encoding="utf-8"), re.MULTILINE))
        for path in (root / TEST_DIR).rglob("*.gd")
    )


@dataclasses.dataclass
class TestRun:
    """A finished, passing run of the GUT tests."""

    # What ran and how many passed, for the step's line.
    summary: str
    # (script, test, seconds) for each test, when the run was asked for times.
    times: list[tuple[str, str, float]]
    # Wall time of the Godot processes, from the first start to the last end.
    seconds: float


def passing_tests(code: int, output: str) -> int:
    """How many tests one Godot's GUT [output] reports passing; raise StepFailed, with why and
    the end of the output, unless every test passed and asserted something."""
    if code != 0 or error_lines(output, ("SCRIPT ERROR", "Parse Error")):
        raise StepFailed(f"tests failed (exit {code})\n{tail(output, 400)}")
    unasserted = unasserted_tests(output)
    if unasserted:
        raise StepFailed(
            "these tests asserted nothing (GUT's risky) or are pending: give each an assert that"
            " always runs, or delete it\n" + "\n".join(unasserted)
        )
    passing = re.search(r"^\s*Passing(?: Tests)?\s+(\d+)", output, re.MULTILINE)
    if not passing or int(passing.group(1)) == 0:
        raise StepFailed(f"no passing tests were reported\n{output}")
    return int(passing.group(1))


def run_tests(
    only: str | None = None,
    shard: tuple[int, int] | None = None,
    jobs: int | None = None,
    times: bool = False,
) -> TestRun:
    """Run the GUT tests and return what passed; raise StepFailed if anything did not.

    The scripts ([only]: those whose name holds it; [shard]: those of that part) are split into
    [jobs] parts, and each part is run by a Godot of its own, all at the same time. [jobs] None
    is default_jobs(), but one for a [shard]: a shard is run the same on every machine unless
    told otherwise. Each Godot's output is kept apart and only a failing one's is reported, under
    its number. One job with neither [only] nor [shard] is one Godot on the whole suite, which
    GUT finds from its config.
    """
    every = test_scripts()
    if shard and not shard_scripts(every, *shard):
        raise StepFailed(f"shard {shard[0]}/{shard[1]} holds no script: there are {len(every)}")
    if only and not any(only in Path(script).name for script in every):
        raise StepFailed(f"--only={only} matches no test script")
    matching = [script for script in every if not only or only in Path(script).name]
    # Each part's scripts (None: whatever GUT's config finds) and the name its failure goes by.
    parts: list[list[str] | None] = [None]
    names = [""]
    which = ""
    if shard:
        index, count = shard
        scripts = [script for script in shard_scripts(every, index, count) if script in matching]
        if not scripts:
            summary = f"no script in shard {index}/{count} matches {only!r}; other shards hold them"
            return TestRun(summary, [], 0.0)
        which = f", shard {index}/{count}: {len(scripts)} script{'' if len(scripts) == 1 else 's'}"
        parts = [scripts]
        split = min(jobs or 1, len(scripts))
        if split > 1:
            parts = list(split_scripts(scripts, split))
            names = [f"[shard {index}/{count}, process {i}/{split}] " for i in range(1, split + 1)]
            which += f", in {split} processes"
    else:
        count = min(jobs or default_jobs(), len(matching))
        if count > 1:
            parts = list(split_scripts(matching, count))
            # With every script, a part is the shard of that number: say how to run it alone.
            alone = "" if only else " (alone: `test --shard={0}/{1}`)"
            names = [f"[process {i}/{count}{alone.format(i, count)}] " for i in range(1, count + 1)]
            which = f", in {count} processes"

    def run_part(number: int, folder: str) -> tuple[int, str]:
        args = ["-s", "res://addons/gut/gut_cmdln.gd", "-gexit"]
        part = parts[number]
        if part is not None:
            # Without the config file, whose folder would add every script back.
            listed = ",".join(f"res://{script}" for script in part)
            args += ["-gconfig=", "-glog=1", f"-gtest={listed}"]
        elif only:
            args.append(f"-gselect={only}")
        if times:
            args.append(f"-gjunit_xml_file={(Path(folder) / f'{number}.xml').as_posix()}")
        # The longest a part can be is the whole suite in one Godot (--jobs=1): 15 to 18
        # minutes on a quiet machine, and it has taken 30 beside another lane's.
        return godot(args, timeout=2700)

    ensure_imported()
    with tempfile.TemporaryDirectory() as folder:
        started = time.monotonic()
        with concurrent.futures.ThreadPoolExecutor(max_workers=len(parts)) as pool:
            futures = [pool.submit(run_part, number, folder) for number in range(len(parts))]
            try:
                # A part whose tests fail returns; one that raises (a timeout, a flood of output,
                # no Godot) ends the run, and so does Ctrl-C: the other Godots are stopped then,
                # each by the handle of the run that started it.
                first = concurrent.futures.FIRST_EXCEPTION
                done, _running = concurrent.futures.wait(futures, return_when=first)
                if any(future.exception() for future in done):
                    STOP_RUNS.set()
            except BaseException:
                STOP_RUNS.set()
                raise
            finally:
                concurrent.futures.wait(futures)
                STOP_RUNS.clear()
        seconds = time.monotonic() - started
        rows: list[tuple[str, str, float]] = []
        for path in sorted(Path(folder).glob("*.xml")):
            rows += parse_times(path.read_text(encoding="utf-8"))

    passed = stopped = 0
    failures: list[str] = []
    for name, future in zip(names, futures):
        try:
            passed += passing_tests(*future.result())
        except StepFailed as failure:
            if str(failure).startswith(STOPPED):
                stopped += 1
            else:
                failures.append(f"{name}{failure}")
    if stopped:
        failures.append(f"{stopped} other process{'es were' if stopped > 1 else ' was'} stopped")
    if failures:
        raise StepFailed("\n\n".join(failures))
    return TestRun(f"{passed} passing{which}", rows, seconds)


def step_tests(only: str | None = None, shard: tuple[int, int] | None = None) -> str:
    return run_tests(only, shard).summary


def unscripted_monsters(root: Path = ROOT) -> list[str]:
    """One line for each monster under data/monsters with no script of its own to move it
    (`<id>_moves.gd` among the monster scripts), naming it and the file to write."""
    problems = []
    for path in sorted((root / MONSTER_DATA).glob("*.tres")):
        found = re.search(r'^id = &"([^"]+)"', path.read_text(encoding="utf-8"), re.MULTILINE)
        monster_id = found.group(1) if found else path.stem
        script = f"{MONSTER_SCRIPTS}/{monster_id}_moves.gd"
        if not (root / script).is_file():
            where = path.relative_to(root).as_posix()
            problems.append(f"{where}: monster {monster_id} has no script: write {script}")
    return problems


def step_data() -> str:
    ensure_imported()
    code, output = godot(["-s", "res://tools/godot/validate_data.gd"], timeout=300)
    require_clean(code, output, "data validation")
    unscripted = unscripted_monsters()
    if unscripted:
        raise StepFailed("\n".join(unscripted))
    return last_line(output, "[data]")


def step_boot() -> str:
    ensure_imported()
    code, output = godot(["--quit-after", "120"], timeout=120)
    require_clean(code, output, "boot")
    return "120 frames, no errors"


def last_line(output: str, prefix: str) -> str:
    lines = [line for line in output.splitlines() if line.startswith(prefix)]
    return lines[-1][len(prefix) :].strip() if lines else "ok"


STEPS: dict[str, Callable[..., str]] = {
    "format": step_format,
    "boundary": step_boundary,
    "harness": step_harness,
    "art": step_art,
    "compile": step_compile,
    "tools": step_tools,
    "tests": step_tests,
    "data": step_data,
    "boot": step_boot,
}


# --------------------------------------------------------------- commands


def tree_state() -> str:
    """The commit checked and whether the tree differs from it, for the first line of a run."""
    code, head = run(["git", "rev-parse", "--short", "HEAD"], timeout=60)
    if code != 0:
        return "not in a git repository"
    code, status = run(["git", "status", "--porcelain"], timeout=60)
    changed = "with uncommitted changes" if code != 0 or status.strip() else "clean"
    return f"on {head.strip()}, {changed}"


def run_steps(names: list[str], shard: tuple[int, int] | None = None) -> int:
    """Run the steps [names] in order until one fails; [shard] is given to each."""
    print(f"[tree] {tree_state()}")
    for name in names:
        started = time.monotonic()
        try:
            summary = STEPS[name](shard) if shard else STEPS[name]()
        except StepFailed as failure:
            print(f"[{name}] FAIL\n{failure}")
            print(f"\ncheck: FAIL at `{name}`")
            return 1
        print(f"[{name}] ok ({summary}, {time.monotonic() - started:.1f}s)")
    print("\ncheck: PASS")
    return 0


def step_names(listed: str | None) -> list[str]:
    """The steps named in a comma-separated list; raise ValueError naming any unknown one."""
    names = [name.strip() for name in (listed or "").split(",") if name.strip()]
    unknown = [name for name in names if name not in STEPS]
    if unknown:
        raise ValueError(f"unknown step(s): {', '.join(unknown)}; steps are {', '.join(STEPS)}")
    return names


def command_check(args: argparse.Namespace) -> int:
    try:
        only = step_names(args.only)
        skip = step_names(getattr(args, "skip", None))
    except ValueError as failure:
        print(failure)
        return 2
    names = [name for name in (only or list(STEPS)) if name not in skip]
    shard = getattr(args, "shard", None)
    if shard and names != ["tools"]:
        print(
            "--shard splits the tools step and no other: use it with --only=tools"
            " (a part of the GUT tests is `test --shard=I/N`)"
        )
        return 2
    return run_steps(names, shard)


def command_test(args: argparse.Namespace) -> int:
    if args.record_times and (args.only or args.shard):
        print("--record-times writes what ran and nothing else: use it on the whole suite")
        return 2
    print(f"[tree] {tree_state()}")
    try:
        done = run_tests(args.only, args.shard, args.jobs, args.times or args.record_times)
        if args.times:
            print(times_table(done.times, done.seconds))
        if args.record_times:
            seconds = script_seconds(done.times)
            write_times(TEST_TIMES, seconds)
            print(f"{len(seconds)} scripts' seconds written to {TEST_TIMES}")
        print(f"[tests] ok ({done.summary})")
    except StepFailed as failure:
        print(f"[tests] FAIL\n{failure}")
        return 1
    return 0


def command_tool_times(args: argparse.Namespace) -> int:
    try:
        texts = [Path(log).read_text(encoding="utf-8", errors="replace") for log in args.logs]
        seconds = logged_tool_times(texts)
    except (OSError, ValueError) as failure:
        print(failure)
        return 1
    write_times(TOOL_TIMES, seconds)
    print(f"{len(seconds)} modules' seconds written to {TOOL_TIMES}")
    unlisted = [module for module in tool_modules() if module not in seconds]
    if unlisted:
        print(f"not in these logs, so not in the file: {', '.join(unlisted)}")
    return 0


def command_format(_args: argparse.Namespace) -> int:
    try:
        code, output = gdtool("gdformat", [], source_files())
    except StepFailed as failure:
        print(failure)
        return 1
    print(output.strip())
    return code


def command_import(_args: argparse.Namespace) -> int:
    try:
        import_project()
    except StepFailed as failure:
        print(failure)
        return 1
    return 0


# The world's own size, and the least room the UI layer is given (game/ui/ui_root.gd).
WORLD_SIZE = (640, 360)
MIN_ROOM = (960, 540)


def ui_room_for(window: tuple[int, int]) -> tuple[int, int]:
    """The UI layer's room in a window of this size, as UiRoot.room_for works it out."""
    ui = max(1, min(window[0] // MIN_ROOM[0], window[1] // MIN_ROOM[1]))
    return (window[0] // ui, window[1] // ui)


def sides(option: str, text: str) -> tuple[int, int]:
    """The width and height that `text`, given to `option`, says ("1600x900")."""
    match = re.fullmatch(r"(\d+)x(\d+)", text.strip())
    if not match:
        raise StepFailed(f"{option} wants WIDTHxHEIGHT, not {text!r}")
    return (int(match.group(1)), int(match.group(2)))


def shot_window(ui_room: str) -> tuple[int, int]:
    """The smallest window that shows the world at a whole scale and whose UI room is `ui_room`
    ("960x540" is a 1920x1080 window)."""
    room = sides("--ui-room", ui_room)
    for times in range(1, 5):
        window = (room[0] * times, room[1] * times)
        whole = window[0] % WORLD_SIZE[0] == 0 and window[1] % WORLD_SIZE[1] == 0
        if min(window) > 0 and whole and ui_room_for(window) == room:
            return window
    raise StepFailed(f"no window at a whole scale gives the UI a room of {ui_room}: try --window")


def window_of(args: argparse.Namespace) -> tuple[int, int]:
    """The window a shot or a clip is of: --window's, or the one for --ui-room."""
    if args.window is None:
        return shot_window(args.ui_room)
    window = sides("--window", args.window)
    if window[0] < WORLD_SIZE[0] or window[1] < WORLD_SIZE[1]:
        raise StepFailed(f"--window={args.window}: the game's window is never under 640x360")
    return window


def shot_command(args: argparse.Namespace, out: str) -> list[str]:
    """The Godot command a shot runs, saving to `out` (a path without its extension)."""
    command = [
        godot_binary(),
        "--path",
        str(ROOT),
        "-s",
        "res://tools/godot/shot.gd",
        "--",
        f"--out={out}",
        f"--seconds={args.seconds}",
        f"--count={args.count}",
        # The window as the project opens it, never maximized or as the player left it.
        "--window-default",
    ]
    if args.scene:
        command.append(f"--scene={args.scene}")
    window = window_of(args)
    command.append(f"--window={window[0]}x{window[1]}")
    return command


def command_shot(args: argparse.Namespace) -> int:
    """Run the game in a real window (not headless) and save screenshots of the whole window."""
    folder = ROOT / ".shots"
    folder.mkdir(exist_ok=True)
    # Keeps Godot from importing the screenshots as game assets.
    (folder / ".gdignore").touch()
    try:
        command = shot_command(args, (folder / args.name).as_posix())
        code, output = run(command, timeout=int(args.seconds * args.count) + 60)
    except StepFailed as failure:
        print(failure)
        return 1
    saved = [line for line in output.splitlines() if line.startswith("[shot]")]
    print("\n".join(saved) if saved and code == 0 else output)
    return code


# How hard a clip is squeezed (x264's constant rate factor: lower is sharper and bigger).
CLIP_QUALITY = 26


def clip_crop(text: str | None, window: tuple[int, int]) -> tuple[int, int, int, int]:
    """The part of a `window` a clip keeps, as x, y, width, height: `text`, or all of it."""
    if not text:
        return (0, 0, window[0], window[1])
    match = re.fullmatch(r"(\d+),(\d+),(\d+),(\d+)", text.strip())
    if not match:
        raise StepFailed(f"--crop wants x,y,w,h in the window's pixels, not {text!r}")
    x, y, width, height = (int(part) for part in match.groups())
    if width < 1 or height < 1 or x + width > window[0] or y + height > window[1]:
        raise StepFailed(f"--crop={text} is not inside the {window[0]}x{window[1]} window")
    return (x, y, width, height)


def clip_frames(args: argparse.Namespace) -> int:
    """How many frames a clip holds: its seconds at its frame rate, whatever the machine does."""
    if args.fps < 1 or args.seconds <= 0 or args.start < 0 or args.scale < 1:
        raise StepFailed("a clip wants --fps and --scale of 1 or more, --seconds above 0, --start 0 or more")
    return round(args.seconds * args.fps)


def clip_size(args: argparse.Namespace) -> tuple[int, int]:
    """A clip's width and height in pixels. Both even: yuv420p halves them."""
    crop = clip_crop(args.crop, window_of(args))
    size = (crop[2] * args.scale, crop[3] * args.scale)
    if size[0] % 2 or size[1] % 2:
        raise StepFailed(f"a clip's sides must be even, and {size[0]}x{size[1]} is not")
    return size


def clip_command(args: argparse.Namespace, out: str) -> list[str]:
    """The Godot command that saves a clip's frames as `out`_00001.png and on."""
    window = window_of(args)
    crop = clip_crop(args.crop, window)
    command = [
        godot_binary(),
        "--path",
        str(ROOT),
        # One frame is one step of the scene's clock, however long the machine takes to draw it.
        "--fixed-fps",
        str(args.fps),
        "--disable-vsync",
        "-s",
        "res://tools/godot/shot.gd",
        "--",
        f"--out={out}",
        f"--seconds={args.seconds}",
        f"--fps={args.fps}",
        f"--start={args.start}",
        f"--crop={crop[0]},{crop[1]},{crop[2]},{crop[3]}",
        "--window-default",
    ]
    if args.scene:
        command.append(f"--scene={args.scene}")
    command.append(f"--window={window[0]}x{window[1]}")
    return command


def ffmpeg_binary() -> str:
    found = shutil.which("ffmpeg")
    if not found:
        raise StepFailed("clip needs ffmpeg, and there is none on PATH: install it and try again")
    return found


def ffmpeg_commands(
    args: argparse.Namespace, ffmpeg: str, frames: str, out: str
) -> list[list[str]]:
    """The two ffmpeg commands of a clip: `out`.mp4 from the frames `frames`_00001.png and on,
    and `out`.png, the first of them. Both scaled a whole number of times, nearest neighbour."""
    clip_size(args)
    scaled = f"scale=iw*{args.scale}:ih*{args.scale}:flags=neighbor"
    source = ["-framerate", str(args.fps), "-i", f"{frames}_%05d.png"]
    start = [ffmpeg, "-y", "-hide_banner", "-loglevel", "error"]
    video = [
        *start,
        *source,
        "-vf",
        scaled,
        "-c:v",
        "libx264",
        "-pix_fmt",
        "yuv420p",
        "-crf",
        str(CLIP_QUALITY),
        "-preset",
        "veryslow",
        "-an",
        "-movflags",
        "+faststart",
        f"{out}.mp4",
    ]
    poster = [*start, *source, "-vf", scaled, "-frames:v", "1", "-update", "1", f"{out}.png"]
    return [video, poster]


def command_clip(args: argparse.Namespace) -> int:
    """Record the game in a real window, a steady step of its clock a frame, as a short video."""
    folder = ROOT / ".shots"
    held = folder / f"{args.name}_frames"
    try:
        ffmpeg = ffmpeg_binary()
        wanted = clip_frames(args)
        clip_size(args)
        folder.mkdir(exist_ok=True)
        (folder / ".gdignore").touch()
        shutil.rmtree(held, ignore_errors=True)
        held.mkdir()
        frames = (held / "f").as_posix()
        played = args.start + args.seconds
        code, output = run(clip_command(args, frames), timeout=int(played * 20) + 120)
        saved = len(list(held.glob("f_*.png")))
        if code != 0 or saved != wanted:
            raise StepFailed(f"clip saved {saved} of {wanted} frames (exit {code})\n{tail(output)}")
        out = (folder / args.name).as_posix()
        for command in ffmpeg_commands(args, ffmpeg, frames, out):
            code, output = run(command, timeout=300)
            if code != 0:
                raise StepFailed(f"ffmpeg failed (exit {code})\n{tail(output)}")
    except StepFailed as failure:
        print(failure)
        return 1
    finally:
        shutil.rmtree(held, ignore_errors=True)
    size = (folder / f"{args.name}.mp4").stat().st_size
    print(f"[clip] saved {out}.mp4 ({wanted} frames, {size // 1024} KB) and {out}.png")
    return 0


def command_sim(args: argparse.Namespace) -> int:
    """Run the simulation headless for some game time and print its JSON summary."""
    options = [f"--seed={args.seed}", f"--minutes={args.minutes}"]
    if args.target_depth is not None:
        options.append(f"--target-depth={args.target_depth}")
    if args.stable_seconds is not None:
        options.append(f"--stable-seconds={args.stable_seconds}")
    if args.buy_upgrades:
        options.append("--buy-upgrades=true")
    if args.timeline:
        options.append("--timeline=true")
    if args.area is not None:
        options.append(f"--area={args.area}")
    if args.spend_talents:
        options.append("--spend-talents=true")
    if args.winding:
        options.append("--winding=true")
    if args.travel:
        options.append("--travel=true")
    if args.recruit:
        options.append("--recruit=true")
    if args.farm is not None:
        options.append(f"--farm={args.farm}")
    if args.rotate:
        options.append("--rotate=true")
    if args.gather:
        options.append("--gather=true")
    if args.stop_beaten is not None:
        options.append(f"--stop-beaten={args.stop_beaten}")
    if args.pet is not None:
        options.append(f"--pet={args.pet}")
    if args.buy_looks:
        options.append("--buy-looks=true")
    if args.works_look is not None and not args.works:
        print("--works-look is the look of --works: give --works too")
        return 1
    if args.works:
        options.append("--works=true")
        if args.works_look is not None:
            if args.works_look <= 0:
                print(f"--works-look must be above 0 real hours, not {args.works_look:g}")
                return 1
            options.append(f"--works-look={args.works_look:g}")
    for name, given in (
        ("--no-knacks", args.no_knacks),
        ("--no-round", args.no_round),
        ("--no-trader", args.no_trader),
        ("--no-tree", args.no_tree),
    ):
        if given and not args.works:
            print(f"{name} leaves out part of the round --works plays: give --works too")
            return 1
        if given:
            options.append(f"{name}=true")
    if args.save is not None:
        options.append(f"--save={Path(args.save).resolve()}")
    if args.write_save is not None:
        options.append(f"--write-save={Path(args.write_save).resolve()}")
    if args.series is not None:
        if args.series <= 0:
            print(f"--series must be above 0 game minutes, not {args.series:g}")
            return 1
        options.append(f"--series={args.series:g}")
    if args.table and args.series is None:
        print("--table prints the rows of --series: give --series=E too")
        return 1
    try:
        # The script needs every class_name registered; a fresh checkout has no cache yet.
        ensure_imported()
        # About a minute of real time per ten hours of game time, plus start-up.
        timeout = 120 + int(args.minutes * 2)
        code, output = godot(["-s", "res://tools/godot/run_sim.gd", "--", *options], timeout)
        require_clean(code, output, "sim")
    except StepFailed as failure:
        print(failure)
        return 1
    summaries = [line for line in output.splitlines() if line.startswith("[sim] ")]
    if not summaries:
        print(f"the run printed no summary\n{tail(output)}")
        return 1
    if args.table:
        print(sim_table(json.loads(summaries[-1][len("[sim] ") :])))
        return 0
    print(summaries[-1][len("[sim] ") :])
    return 0


# The columns of `sim --table`: a header and how each row's cell is written.
SIM_TABLE_COLUMNS: list[tuple[str, Callable[[dict], str]]] = [
    ("real h", lambda row: f"{row['real_hours']:.2f}"),
    ("area", lambda row: row["area"]),
    ("stage", lambda row: f"{row['stage']} (safe {row['safe']})"),
    ("levels", lambda row: f"{row['level_lowest']}-{row['level_highest']}"),
    ("gold", lambda row: str(row["gold"])),
    ("gold/h", lambda row: str(row["gold_an_hour"])),
    ("xp/h", lambda row: str(row["xp_an_hour"])),
    ("wipes", lambda row: str(row["wipes"])),
    ("mastery", lambda row: "/".join(str(rank) for rank in row["mastery"])),
]


# The columns `sim --table` adds at the end when the rows hold the works (`--works`).
SIM_TABLE_WORKS: list[tuple[str, Callable[[dict], str]]] = [
    ("firebrick", lambda row: str(row["firebrick"])),
    ("beacon", lambda row: str(row["beacon"])),
]


# And after those, when the rows hold the second round.
SIM_TABLE_ROUND: list[tuple[str, Callable[[dict], str]]] = [
    ("tonics", lambda row: str(row["tonics"])),
    ("draught", lambda row: row["draught"] or "none"),
]


# The column `sim --table` adds after the levels when the rows list the bench (`--recruit`).
SIM_TABLE_BENCH: tuple[str, Callable[[dict], str]] = (
    "bench",
    lambda row: "/".join(str(level) for level in row["bench_levels"]) or "none",
)


def sim_table(summary: dict) -> str:
    """A run's rows as an aligned table under a header, then its milestones one a line."""
    columns = list(SIM_TABLE_COLUMNS)
    if summary["series"] and "bench_levels" in summary["series"][0]:
        columns.insert(4, SIM_TABLE_BENCH)
    if summary["series"] and "firebrick" in summary["series"][0]:
        columns += SIM_TABLE_WORKS
    if summary["series"] and "tonics" in summary["series"][0]:
        columns += SIM_TABLE_ROUND
    cells = [[name for name, _ in columns]]
    cells += [[cell(row) for _, cell in columns] for row in summary["series"]]
    widths = [max(len(line[i]) for line in cells) for i in range(len(columns))]
    lines = ["  ".join(text.rjust(width) for text, width in zip(line, widths)) for line in cells]
    lines.append("")
    for name, value in summary["milestones"].items():
        if isinstance(value, dict):
            # The parts in the order they first held, those that never did last.
            for key, hours in sorted(value.items(), key=sim_milestone_order):
                lines.append(f"{name} {key} {sim_hours(hours)}")
        else:
            lines.append(f"{name} {sim_hours(value)}")
    for skill, ranks in summary.get("skill_ranks", {}).items():
        reached = " ".join(f"{rank} {sim_hours(hours)}" for rank, hours in ranks.items())
        lines.append(f"skill_rank {skill} {reached}")
    if "kiln_levels" in summary:
        lines += sim_works_lines(summary)
    if "apothecary_levels" in summary:
        lines += sim_round_lines(summary)
    return "\n".join(lines)


def sim_works_lines(summary: dict) -> list[str]:
    """What `--works` did, as `sim --table` ends with it: each kiln level and Beacon stage, then
    the counts."""
    lines = [f"kiln_level {i} {sim_hours(h)}" for i, h in enumerate(summary["kiln_levels"], 1)]
    lines += [f"beacon_stage {i} {sim_hours(h)}" for i, h in enumerate(summary["beacon_stages"], 1)]
    hauled = ", ".join(f"{name} {count}" for name, count in summary["hauled"].items())
    lines.append(f"trips {summary['trips']} (hauled {hauled})")
    lines.append(f"batches {summary['batches']}, firebrick held {summary['firebrick']}")
    return lines


def sim_round_lines(summary: dict) -> list[str]:
    """What the camp's second round came to, after the works' lines."""
    lines = [
        f"apothecary_level {i} {sim_hours(h)}" for i, h in enumerate(summary["apothecary_levels"], 1)
    ]
    lines.append(f"tonics {summary['tonics']}")
    poured = ", ".join(f"{name} {count}" for name, count in summary["draughts"].items())
    lines.append(f"draughts {poured}")
    lines.append(f"draught_hours {summary['draught_hours']:.2f}")
    found = ", ".join(f"{name} {count}" for name, count in summary["finds"].items())
    lines.append(f"finds {found}, find_gold {summary['find_gold']}")
    handed = ", ".join(f"{name} {count}" for name, count in summary["requests"].items())
    lines.append(f"requests {handed}, request_gold {summary['request_gold']}")
    given = ", ".join(f"{name} {count}" for name, count in summary["request_materials"].items())
    lines.append(f"requests_dismissed {summary['requests_dismissed']}, request_materials {given}")
    return lines


def sim_milestone_order(part: tuple[str, float | None]) -> tuple:
    """Where a milestone's part goes in the table: by its hours, then a level by its number."""
    key, hours = part
    return (hours is None, hours or 0.0, int(key) if key.isdigit() else 0, key)


def sim_hours(hours: float | None) -> str:
    """A milestone's real hours as the table writes them: two decimals, or "never"."""
    return "never" if hours is None else f"{hours:.2f}"


# How long `perf` may run past its --seconds: Godot's start, the import check and the report.
PERF_SPARE_SECONDS = 180


def perf_command(args: argparse.Namespace) -> list[str]:
    """The Godot command a perf run is: headless, through tools/godot/perf.gd."""
    options = [
        f"--seconds={args.seconds}",
        f"--slow={args.slow}",
        f"--seed={args.seed}",
        f"--level={args.level}",
    ]
    if args.save:
        options.append(f"--save={Path(args.save).resolve().as_posix()}")
    return [
        godot_binary(),
        "--headless",
        "--path",
        str(ROOT),
        "-s",
        "res://tools/godot/perf.gd",
        "--",
        *options,
    ]


def perf_table(summary: dict, top: int) -> str:
    """The `top` largest parts of a perf summary, by their average a frame, as lines a person
    reads: a heading (with the blows and heals numbered and those shown in no number, when the
    run counted them), then one row a part."""
    parts = sorted(summary["parts"].items(), key=lambda item: -item[1]["avg_ms"])[:top]
    width = max([len("part"), *(len(name) for name, _ in parts)])
    lines = [
        f"{summary['frames']} frames, script {summary['script_ms']:.3f} ms a frame"
        f" (worst {summary['worst_script_ms']:.2f} ms){numbers_line(summary)}",
        f"{'part':<{width}}  {'avg ms':>8}  {'worst ms':>8}  {'calls':>6}",
    ]
    for name, row in parts:
        calls = f"{row['calls']:.2f}" if "calls" in row else ""
        lines.append(
            f"{name:<{width}}  {row['avg_ms']:>8.3f}  {row['worst_ms']:>8.2f}  {calls:>6}"
        )
    return "\n".join(lines)


def numbers_line(summary: dict) -> str:
    """The end of a perf table's heading that says how many blows and heals the run asked to be
    numbered and the share of them shown in no number, or nothing when the run did not count."""
    numbers = summary.get("numbers")
    if not numbers:
        return ""
    asked, lost = numbers["asked"], numbers["lost"]
    share = 100.0 * lost / asked if asked else 0.0
    return f", numbers {asked} asked, {lost} lost ({share:.1f}%)"


EXIT_LEAK = "resources still in use at exit"


def without_exit_leak(output: str) -> tuple[str, list[str]]:
    """A Godot run's output without the engine's count of resources it had not let go of as it
    quit, and those lines. On Linux a perf run now and then ends with one, after the measure
    is printed: it says nothing about a frame's cost, and the `boot` step holds the game itself
    to a clean exit."""
    lines = output.splitlines()
    leaks = [line for line in lines if EXIT_LEAK in line]
    return "\n".join(line for line in lines if EXIT_LEAK not in line), leaks


def command_perf(args: argparse.Namespace) -> int:
    """Play the main scene headless and print where each frame's script time went."""
    try:
        ensure_imported()
        code, output = run(perf_command(args), timeout=int(args.seconds) + PERF_SPARE_SECONDS)
        output, leaks = without_exit_leak(output)
        for leak in leaks:
            print(f"[perf] at exit: {leak.strip()}", file=sys.stderr)
        require_clean(code, output, "perf")
    except StepFailed as failure:
        print(failure)
        return 1
    lines = [line[len("[perf] ") :] for line in output.splitlines() if line.startswith("[perf] ")]
    if code != 0 or not lines or lines[-1].startswith("FAIL"):
        print(f"the run printed no measure (exit {code})\n{tail(output)}")
        return 1
    for line in lines:
        if line.startswith("stale:"):
            print(f"[perf] {line}", file=sys.stderr)
    summary = json.loads(lines[-1])
    print(perf_table(summary, args.top) if args.top else json.dumps(summary))
    return 0


def add_window_options(parser: argparse.ArgumentParser) -> None:
    """The two ways to say which window a shot or a clip is of: one or the other."""
    window = parser.add_mutually_exclusive_group()
    window.add_argument(
        "--ui-room",
        default="1280x720",
        help="the UI layer's room: 1280x720 (a 1280x720 window) or 960x540 (1920x1080)",
    )
    window.add_argument(
        "--window", help="the window's size in screen pixels, any from 640x360 up (1600x900)"
    )


def build_parser() -> argparse.ArgumentParser:
    """The command line: a sub-command per thing dev.py does."""
    parser = argparse.ArgumentParser(description="Colony checks and dev commands.")
    commands = parser.add_subparsers(dest="command", required=True)

    check = commands.add_parser("check", help="run every check step (what CI runs)")
    check.add_argument("--only", help=f"comma-separated steps: {', '.join(STEPS)}")
    check.add_argument("--skip", help="comma-separated steps to leave out of the rest")
    check.add_argument(
        "--shard",
        type=parse_shard,
        metavar="I/N",
        help="with --only=tools: run only the I-th of N parts of the tool tests that start Godot",
    )
    check.set_defaults(handler=command_check)

    test = commands.add_parser("test", help="run the GUT tests")
    test.add_argument("--only", help="run only test scripts whose name contains this")
    test.add_argument(
        "--shard",
        type=parse_shard,
        metavar="I/N",
        help="run only the I-th of N parts of the test scripts (with --only: of those it names)",
    )
    test.add_argument(
        "--jobs",
        type=parse_jobs,
        metavar="N",
        help="split the scripts over N Godot processes at once (left out: a number from the"
        " machine's cores and free memory, and one for a --shard)",
    )
    test.add_argument(
        "--times",
        action="store_true",
        help="after the run, list the slowest 30 test scripts and tests with their seconds",
    )
    test.add_argument(
        "--record-times",
        action="store_true",
        help="run the whole suite, then write each script's seconds into tests/test_times.json",
    )
    test.set_defaults(handler=command_test)

    tool_times = commands.add_parser(
        "tool-times", help="write tool_times.json from the tables the tools step printed in CI"
    )
    tool_times.add_argument(
        "logs", nargs="+", metavar="LOG", help="a log of the run (gh run view RUN --log > LOG)"
    )
    tool_times.set_defaults(handler=command_tool_times)

    commands.add_parser("format", help="format scripts in place").set_defaults(
        handler=command_format
    )
    commands.add_parser("import", help="rebuild Godot's import cache").set_defaults(
        handler=command_import
    )

    shot = commands.add_parser("shot", help="run the game windowed and save screenshots")
    shot.add_argument("--name", default="shot", help="file name without extension")
    shot.add_argument("--seconds", type=float, default=2.0, help="run time before each shot")
    shot.add_argument("--count", type=int, default=1, help="number of shots")
    shot.add_argument("--scene", help="res:// scene to run instead of the main scene")
    add_window_options(shot)
    shot.set_defaults(handler=command_shot)

    clip = commands.add_parser("clip", help="record the game windowed as a short video")
    clip.add_argument("--name", default="clip", help="file name without extension")
    clip.add_argument("--scene", help="res:// scene to run instead of the main scene")
    clip.add_argument("--seconds", type=float, default=4.0, help="the clip's length, in seconds as the game plays them")
    clip.add_argument("--fps", type=int, default=30, help="frames to a second as the game plays it")
    clip.add_argument("--start", type=float, default=0.0, help="seconds played before it starts")
    clip.add_argument("--crop", help="x,y,w,h: the part of the window to keep, in its pixels")
    clip.add_argument("--scale", type=int, default=1, help="enlarge each pixel this many times")
    add_window_options(clip)
    clip.set_defaults(handler=command_clip)

    sim = commands.add_parser("sim", help="run the simulation headless and print a JSON summary")
    sim.add_argument("--seed", type=int, default=1, help="the simulation's seed")
    sim.add_argument("--minutes", type=float, default=10.0, help="game time to run")
    sim.add_argument("--target-depth", type=int, help="set this target depth at the start")
    sim.add_argument("--stable-seconds", type=float, help="seconds for a depth to become stable")
    sim.add_argument(
        "--buy-upgrades",
        action="store_true",
        help="buy the cheapest affordable camp upgrade whenever the party can",
    )
    sim.add_argument(
        "--timeline",
        action="store_true",
        help="add the game time in seconds of each first (level 2, depth 5, first guardian ...)",
    )
    sim.add_argument(
        "--spend-talents",
        action="store_true",
        help="spend talent points (the first node open) and paragon points (Power)",
    )
    sim.add_argument(
        "--area",
        help="send the party to this area (an id, e.g. claypits) at the start, opening it",
    )
    sim.add_argument(
        "--winding",
        action="store_true",
        help="play on winding stages: three floors, ladders, a route that doubles back",
    )
    sim.add_argument(
        "--travel",
        action="store_true",
        help="send the party to each area's stage 1 as the area opens",
    )
    sim.add_argument(
        "--recruit",
        action="store_true",
        help="recruit each waiting class as soon as the party can pay; list the bench",
    )
    sim.add_argument(
        "--farm",
        metavar="AREA",
        help="once the Deep Maw falls (with --area: from the start) stay in this area at its safe"
        " stage",
    )
    sim.add_argument(
        "--rotate",
        action="store_true",
        help="once the four going down are at the level cap, send the benched heroes below it down",
    )
    sim.add_argument(
        "--gather",
        action="store_true",
        help="go back to an area for the resource a waiting recruit or the next Colony rank lacks",
    )
    sim.add_argument(
        "--stop-beaten",
        metavar="AREA",
        help="end the run once this area's guardian first falls",
    )
    sim.add_argument(
        "--pet",
        metavar="ID",
        help="give the colony this pet at the start and send it down with the party",
    )
    sim.add_argument(
        "--buy-looks",
        action="store_true",
        help="buy the cheapest look not owned with gold no upgrade rank is saved for",
    )
    sim.add_argument(
        "--works",
        action="store_true",
        help="play the camp works: trips, the kiln and the Beacon, at a look every two real hours",
    )
    sim.add_argument(
        "--works-look",
        type=float,
        metavar="H",
        help="with --works, look every H real hours instead of every two",
    )
    sim.add_argument(
        "--no-knacks",
        action="store_true",
        help="with --works, give no class a knack (each hero still goes where its knack would be)",
    )
    sim.add_argument(
        "--no-round",
        action="store_true",
        help="with --works, play none of the second round: no knack, find, apothecary, draught or"
        " hand-in",
    )
    sim.add_argument(
        "--no-trader",
        action="store_true",
        help="with --works, trade nothing with the camp's trader",
    )
    sim.add_argument(
        "--no-tree",
        action="store_true",
        help="with --works, give the Elder Tree no tonics",
    )
    sim.add_argument("--save", metavar="FILE", help="start from this save (JSON) instead")
    sim.add_argument("--write-save", metavar="FILE", help="write the save of the run's end here")
    sim.add_argument(
        "--series",
        type=float,
        metavar="E",
        help="add a row of numbers every E game minutes (\"series\")",
    )
    sim.add_argument(
        "--table",
        action="store_true",
        help="print the --series rows and the milestones as text instead of the JSON",
    )
    sim.set_defaults(handler=command_sim)

    perf = commands.add_parser(
        "perf", help="play the game headless and print where each frame's script time goes"
    )
    perf.add_argument("--save", help="a save file to start from (read, never written)")
    perf.add_argument("--seed", type=int, default=7, help="a new game's seed (without --save)")
    perf.add_argument(
        "--level", type=int, default=60, help="a new game's party level, every node taken"
    )
    perf.add_argument("--seconds", type=float, default=60.0, help="real time to play")
    perf.add_argument(
        "--slow", type=float, default=8.0, help="list frames whose script time is over this (ms)"
    )
    perf.add_argument(
        "--top", type=int, metavar="N", help="print the N largest parts as a table, not JSON"
    )
    perf.set_defaults(handler=command_perf)
    return parser


def main() -> int:
    parser = build_parser()

    # Godot's output can hold characters a Windows console cannot encode.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")

    args = parser.parse_args()
    return args.handler(args)


if __name__ == "__main__":
    sys.exit(main())
