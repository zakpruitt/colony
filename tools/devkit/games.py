"""`record-games`: the recorded games (tests/support/recorded_games.gd) played and recorded again."""

from __future__ import annotations

import argparse

from . import godot


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `record-games` command."""
    record = commands.add_parser(
        "record-games",
        help="play the recorded games again, for a change meant to alter how the game plays: say"
        " which moved and write tests/recorded_games.json",
    )
    record.set_defaults(handler=command)


def command(_args: argparse.Namespace) -> None:
    print("\n".join(godot.said(godot.script("record_games", timeout=300), "[games] ")))
