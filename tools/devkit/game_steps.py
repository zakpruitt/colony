"""The steps of `check` that look at the game itself: its art and sounds, scripts, data, a start."""

from __future__ import annotations

import sys

from . import godot, shell


def step_art() -> str:
    """The `art` step: the lints of the sprites and the sounds, both baked from text."""
    return f"{lint('art')}, {lint('sfx')}"


def lint(tool: str) -> str:
    """Run the lint of tools/[tool].py; return its last line."""
    command = [sys.executable or "python", f"tools/{tool}.py", "lint"]
    code, output = shell.run(command, timeout=300)
    if code != 0:
        told = f"fix these, then `python tools/{tool}.py bake`"
        raise shell.StepFailed(f"{told}\n{shell.tail(output)}")
    return output.strip().splitlines()[-1]


def step_compile() -> str:
    """The `compile` step: every script loads."""
    return godot.said(godot.script("compile_all", 300), "[compile]")[-1]


def step_data() -> str:
    """The `data` step: every resource under data/ says it is valid."""
    return godot.said(godot.script("validate_data", 300), "[data]")[-1]


def step_boot() -> str:
    """The `boot` step: the game starts, plays two seconds and quits with no error."""
    godot.ensure_imported()
    code, output = godot.headless(["--quit-after", "120"], 120)
    godot.require_clean(code, output, "boot")
    return "120 frames, no errors"
