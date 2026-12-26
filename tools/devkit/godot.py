"""Running Godot: headless, with the project imported once, and its errors read from its output."""

from __future__ import annotations

import argparse
import os
import shutil

from . import shell

# Lines Godot prints when a script or the engine reports an error, and those of a script alone.
ERRORS = ("SCRIPT ERROR", "Parse Error", "ERROR:")
SCRIPT_ERRORS = ("SCRIPT ERROR", "Parse Error")

# Set once a process has imported the project; a dev.py started under it skips its own import.
IMPORTED = "COLONY_PROJECT_IMPORTED"


def binary() -> str:
    """The Godot to run: the GODOT environment variable's, else the one on PATH."""
    override = os.environ.get("GODOT")
    if override:
        return override
    # On Windows the console build is the one that writes to stdout.
    for name in ("godot_console", "godot"):
        found = shutil.which(name)
        if found:
            return found
    raise shell.StepFailed("Godot not found: put it on PATH or set GODOT")


def headless(args: list[str], timeout: float) -> tuple[int, str]:
    """Run Godot on the project with no window; return its exit code and output."""
    return shell.run([binary(), "--headless", "--path", str(shell.ROOT), *args], timeout)


def script(name: str, timeout: float, *options: str) -> str:
    """Run [name].gd of tools/godot headless, once the project is imported, with [options]; return
    its output. Raise StepFailed if it fails or prints an error."""
    ensure_imported()
    told = ["--", *options] if options else []
    code, output = headless(["-s", f"res://tools/godot/{name}.gd", *told], timeout)
    require_clean(code, output, name)
    return output


def import_project() -> None:
    """Build Godot's import cache; raise StepFailed if scripts do not parse.

    Anything that runs Godot from a fresh checkout calls this first.
    """
    code, output = headless(["--import"], timeout=600)
    if code == 0 and error_lines(output):
        # On a fresh checkout Godot loads the project (its theme, for one) before it has imported
        # the assets that depends on, and reports errors that a second pass does not have. Judge
        # the second pass.
        code, output = headless(["--import"], timeout=600)
    if code != 0 or error_lines(output, SCRIPT_ERRORS):
        shown = "\n".join(error_lines(output)[:40]) or shell.tail(output)
        raise shell.StepFailed(f"import failed (exit {code})\n{shown}")


def ensure_imported() -> None:
    """Import the project unless this process, or the dev.py that started it, already has.

    Whatever runs Godot calls this, so a check imports once and a step run alone still imports for
    itself.
    """
    if os.environ.get(IMPORTED) == "1":
        return
    import_project()
    os.environ[IMPORTED] = "1"


def error_lines(output: str, markers: tuple[str, ...] = ERRORS) -> list[str]:
    """The lines of [output] that hold one of [markers]."""
    return [line for line in output.splitlines() if any(marker in line for marker in markers)]


def require_clean(code: int, output: str, what: str) -> None:
    """Raise StepFailed, naming [what] ran, unless it exited with 0 and printed no error."""
    errors = error_lines(output)
    if code != 0 or errors:
        shown = "\n".join(errors[:40]) if errors else shell.tail(output)
        raise shell.StepFailed(f"{what} failed (exit {code})\n{shown}")


def said(output: str, prefix: str) -> list[str]:
    """What the lines of [output] that start with [prefix] say after it, in order; raise StepFailed
    if none does."""
    lines = [line.removeprefix(prefix) for line in output.splitlines() if line.startswith(prefix)]
    if not lines:
        raise shell.StepFailed(f"the run printed no {prefix.strip()} line\n{shell.tail(output)}")
    return [line.strip() for line in lines]


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `import` command."""
    command = commands.add_parser("import", help="rebuild Godot's import cache")
    command.set_defaults(handler=lambda _args: import_project())
