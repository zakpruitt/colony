"""`sim`: the simulation played headless for some game time, told as a JSON summary or a table."""

from __future__ import annotations

import argparse
import dataclasses
import json
from pathlib import Path
from typing import Callable

from . import godot, shell


def above_zero(text: str) -> float:
    """A number above 0."""
    value = float(text)
    if value <= 0:
        raise argparse.ArgumentTypeError(f"must be above 0, not {text}")
    return value


def file_path(text: str) -> str:
    """A file as Godot, which runs in the project's folder, finds it: by its whole path."""
    return str(Path(text).resolve())


@dataclasses.dataclass(frozen=True)
class Option:
    """Something a run can be told, that tools/godot/run_sim.gd reads by the same name."""

    help: str
    # How its value is read; None for a thing that is asked for or not.
    reads: Callable[[str], object] | None = None
    default: object = None
    metavar: str | None = None
    # The option it is part of, which must be given too.
    of: str | None = None


OPTIONS: dict[str, Option] = {
    "seed": Option("the simulation's seed", int, default=1),
    "minutes": Option("game time to run", float, default=10.0),
    "target-depth": Option("set this target depth at the start", int, metavar="D"),
    "stable-seconds": Option("seconds for a depth to become stable", float, metavar="S"),
    "area": Option(
        "send the party to this area (an id, e.g. claypits) at the start, opening it", str
    ),
    "winding": Option("play on winding stages: three floors, ladders, a route that doubles back"),
    "travel": Option("send the party to each area's stage 1 as the area opens"),
    "farm": Option(
        "once the Deep Maw falls (with --area: from the start) stay in this area at its safe stage",
        str,
        metavar="AREA",
    ),
    "stop-beaten": Option("end the run once this area's guardian first falls", str, metavar="AREA"),
    "buy-upgrades": Option("buy the cheapest affordable camp upgrade whenever the party can"),
    "buy-looks": Option("buy the cheapest look not owned with gold no upgrade rank is saved for"),
    "spend-talents": Option("spend talent points (the first node open) and paragon points (Power)"),
    "recruit": Option(
        "recruit each waiting class as soon as the party can pay; list the bench"
    ),
    "rotate": Option(
        "once a hero going down is at the level cap, send one of its role below it down for it"
    ),
    "gather": Option(
        "go back to an area for the resource a waiting recruit or the next Colony rank lacks"
    ),
    "pet": Option(
        "give the colony this pet at the start and send it down with the party", str, metavar="ID"
    ),
    "works": Option(
        "play the camp works: trips, the kiln and the Beacon, at a look every two real hours"
    ),
    "works-look": Option(
        "look every H real hours instead of every two", above_zero, metavar="H", of="works"
    ),
    "no-knacks": Option(
        "give no class a knack (each hero still goes where its knack would be)", of="works"
    ),
    "no-round": Option(
        "play none of the second round: no knack, find, apothecary, draught or hand-in", of="works"
    ),
    "no-trader": Option("trade nothing with the camp's trader", of="works"),
    "no-tree": Option("give the Elder Tree no tonics", of="works"),
    "save": Option("start from this save (JSON) instead", file_path, metavar="FILE"),
    "write-save": Option("write the save of the run's end here", file_path, metavar="FILE"),
    "timeline": Option(
        "add the game time in seconds of each first (level 2, depth 5, first guardian ...)"
    ),
    "series": Option(
        'add a row of numbers every E game minutes ("series")', above_zero, metavar="E"
    ),
}


def given(args: argparse.Namespace, name: str) -> object:
    """What option [name] was given as, or None."""
    value = getattr(args, name.replace("-", "_"))
    return None if value is False else value


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `sim` command."""
    sim = commands.add_parser("sim", help="run the simulation headless and print a JSON summary")
    for name, option in OPTIONS.items():
        told = f"with --{option.of}, {option.help}" if option.of else option.help
        if option.reads is None:
            sim.add_argument(f"--{name}", action="store_true", help=told)
        else:
            sim.add_argument(
                f"--{name}",
                type=option.reads,
                default=option.default,
                metavar=option.metavar,
                help=told,
            )
    sim.add_argument(
        "--table",
        action="store_true",
        help="print the --series rows and the milestones as text instead of the JSON",
    )
    sim.set_defaults(handler=command)


def options_of(args: argparse.Namespace) -> list[str]:
    """What run_sim.gd is given: each option that was, as --name=value."""
    said: list[str] = []
    for name, option in OPTIONS.items():
        value = given(args, name)
        if value is None:
            continue
        if option.of and given(args, option.of) is None:
            raise shell.StepFailed(f"--{name} is part of --{option.of}: give --{option.of} too")
        said.append(f"--{name}={'true' if value is True else value}")
    if args.table and given(args, "series") is None:
        raise shell.StepFailed("--table prints the rows of --series: give --series=E too")
    return said


def command(args: argparse.Namespace) -> None:
    options = options_of(args)
    # About a minute of real time per ten hours of game time, plus start-up.
    output = godot.script("run_sim", 120 + args.minutes * 2, *options)
    summary = godot.said(output, "[sim] ")[-1]
    print(table(json.loads(summary)) if args.table else summary)


# ------------------------------------------------------------------ --table


@dataclasses.dataclass(frozen=True)
class Column:
    """A column of the rows: its header, how a row's cell is written, and the key the rows hold
    only in the runs that show it (None: every run shows it)."""

    header: str
    cell: Callable[[dict], str]
    only_with: str | None = None


COLUMNS: tuple[Column, ...] = (
    Column("real h", lambda row: f"{row['real_hours']:.2f}"),
    Column("area", lambda row: row["area"]),
    Column("stage", lambda row: f"{row['stage']} (safe {row['safe']})"),
    Column("levels", lambda row: f"{row['level_lowest']}-{row['level_highest']}"),
    Column(
        "bench",
        lambda row: "/".join(str(level) for level in row["bench_levels"]) or "none",
        only_with="bench_levels",
    ),
    Column("gold", lambda row: str(row["gold"])),
    Column("gold/h", lambda row: str(row["gold_an_hour"])),
    Column("xp/h", lambda row: str(row["xp_an_hour"])),
    Column("wipes", lambda row: str(row["wipes"])),
    Column("mastery", lambda row: "/".join(str(rank) for rank in row["mastery"])),
    Column("firebrick", lambda row: str(row["firebrick"]), only_with="firebrick"),
    Column("beacon", lambda row: str(row["beacon"]), only_with="beacon"),
    Column("tonics", lambda row: str(row["tonics"]), only_with="tonics"),
    Column("draught", lambda row: row["draught"] or "none", only_with="draught"),
)


def table(summary: dict) -> str:
    """A run's rows as an aligned table under a header, then its milestones, one a line, and what
    it did of the works and of their second round."""
    lines = [*rows_table(summary["series"]), "", *milestone_lines(summary)]
    if "kiln_levels" in summary:
        lines += works_lines(summary)
    if "apothecary_levels" in summary:
        lines += round_lines(summary)
    return "\n".join(lines)


def rows_table(rows: list[dict], shown: tuple[Column, ...] = COLUMNS) -> list[str]:
    """[rows] in those of the columns [shown] that they hold, under a header, each cell to the right
    of its column."""
    held = rows[0] if rows else {}
    columns = [column for column in shown if column.only_with is None or column.only_with in held]
    cells = [[column.header for column in columns]]
    cells += [[column.cell(row) for column in columns] for row in rows]
    widths = [max(len(line[i]) for line in cells) for i in range(len(columns))]
    return ["  ".join(text.rjust(width) for text, width in zip(line, widths)) for line in cells]


def milestone_lines(summary: dict) -> list[str]:
    """When each milestone first held, its parts in the order they did and those that never did
    last; then the hours each skill reached its ranks."""
    lines: list[str] = []
    for name, value in summary["milestones"].items():
        if isinstance(value, dict):
            parts = sorted(value.items(), key=milestone_order)
            lines += [f"{name} {key} {hours_text(hours)}" for key, hours in parts]
        else:
            lines.append(f"{name} {hours_text(value)}")
    for skill, ranks in summary.get("skill_ranks", {}).items():
        reached = " ".join(f"{rank} {hours_text(hours)}" for rank, hours in ranks.items())
        lines.append(f"skill_rank {skill} {reached}")
    return lines


def milestone_order(part: tuple[str, float | None]) -> tuple:
    """Where a milestone's part goes in the table: by its hours, then a level by its number."""
    key, hours = part
    return (hours is None, hours or 0.0, int(key) if key.isdigit() else 0, key)


def works_lines(summary: dict) -> list[str]:
    """What `--works` did: each kiln level and Beacon stage, then the counts."""
    return [
        *numbered("kiln_level", summary["kiln_levels"]),
        *numbered("beacon_stage", summary["beacon_stages"]),
        f"trips {summary['trips']} (hauled {listed(summary['hauled'])})",
        f"batches {summary['batches']}, firebrick held {summary['firebrick']}",
    ]


def round_lines(summary: dict) -> list[str]:
    """What the camp's second round came to."""
    return [
        *numbered("apothecary_level", summary["apothecary_levels"]),
        f"tonics {summary['tonics']}",
        f"draughts {listed(summary['draughts'])}",
        f"draught_hours {summary['draught_hours']:.2f}",
        f"finds {listed(summary['finds'])}, find_gold {summary['find_gold']}",
        f"requests {listed(summary['requests'])}, request_gold {summary['request_gold']}",
        f"requests_dismissed {summary['requests_dismissed']},"
        f" request_materials {listed(summary['request_materials'])}",
    ]


def numbered(name: str, hours: list[float | None]) -> list[str]:
    """A line for each of [hours], [name] with its number from 1 before it."""
    return [f"{name} {number} {hours_text(each)}" for number, each in enumerate(hours, 1)]


def listed(counts: dict[str, int]) -> str:
    return ", ".join(f"{name} {count}" for name, count in counts.items())


def hours_text(hours: float | None) -> str:
    """Real hours as the table writes them: two decimals, or "never"."""
    return "never" if hours is None else f"{hours:.2f}"
