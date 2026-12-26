"""The guide every agent loads stays small, and what it and the tools' own table point to is there."""

from __future__ import annotations

import re
import unittest

from devkit import shell, steps
from tests.support import command

GUIDE = (shell.ROOT / "CLAUDE.md").read_text(encoding="utf-8")
ROWS = [line for line in GUIDE.splitlines() if line.startswith("|")]
OPTION = re.compile(r"--[a-z][a-z-]*")
# Code in a row that is about dev.py, and not about git beside it.
OURS = re.compile(r"python tools/dev\.py|--")
# Every agent loads CLAUDE.md whole, whatever its work: past this most of it is about other parts.
MOST_BYTES = 16 * 1024


class TheGuide(unittest.TestCase):
    def test_it_is_small(self) -> None:
        size = len(GUIDE.encode("utf-8"))
        self.assertLessEqual(size, MOST_BYTES, "move a part's lessons to its guide in docs/guides/")

    def test_every_guide_has_a_row_and_every_row_its_guide(self) -> None:
        named = set(re.findall(r"docs/guides/([a-z]+\.md)", "\n".join(ROWS)))
        self.assertEqual(named, {path.name for path in (shell.ROOT / "docs/guides").glob("*.md")})

    def test_the_sections_its_rows_name_are_in_the_architecture(self) -> None:
        text = (shell.ROOT / "docs" / "architecture.md").read_text(encoding="utf-8")
        headings = re.findall(r"^## (.*)$", text, re.MULTILINE)
        rows = [row.split("|")[3] for row in ROWS if "docs/guides/" in row]
        for name in re.findall(r'"([^"]+)"', "\n".join(rows)):
            self.assertTrue(any(heading.startswith(name) for heading in headings), name)

    def test_its_table_tells_each_command_and_step(self) -> None:
        for name in re.search(r"\{([\w,-]+)\}", command("--help")[1])[1].split(","):
            rows = "".join(row for row in ROWS if f"tools/dev.py {name}" in row)
            self.assertTrue(rows, f"{name} has a row")
            known = set(OPTION.findall(command(name, "--help")[1])) - {"--help"}
            said = [code for code in re.findall(r"`([^`]+)`", rows) if OURS.match(code)]
            told = set(OPTION.findall(" ".join(said)))
            self.assertEqual(told - known - {"--help"}, set(), f"{name} has no such option")
            if f"{name} --help" not in rows:
                self.assertEqual(known - told, set(), f"{name}'s row leaves these out")
        told = next(row for row in ROWS if "tools/dev.py check" in row)
        named = [word for word in re.findall(r"`(\w+)`", told) if word in steps.STEPS]
        self.assertEqual(named, list(steps.STEPS), "each step is named, in order")
