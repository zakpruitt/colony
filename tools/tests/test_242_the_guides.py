"""The guide every agent loads stays small, and what it points to is there."""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# Every agent loads CLAUDE.md whole, whatever its work: at 39 KB most of it was about other parts.
MOST_BYTES = 16 * 1024


class TheGuides(unittest.TestCase):
    def test_claude_md_is_small(self) -> None:
        size = len((ROOT / "CLAUDE.md").read_bytes().replace(b"\r\n", b"\n"))
        self.assertLessEqual(size, MOST_BYTES, "move a part's lessons to its guide in docs/guides/")

    def test_every_guide_is_in_the_table_and_every_row_has_its_guide(self) -> None:
        text = (ROOT / "CLAUDE.md").read_text(encoding="utf-8")
        table = [line for line in text.splitlines() if line.startswith("|")]
        named = set(re.findall(r"docs/guides/([a-z]+\.md)", "\n".join(table)))
        there = {path.name for path in (ROOT / "docs" / "guides").glob("*.md")}
        self.assertEqual(named, there)

    def test_the_sections_the_table_names_are_in_the_architecture(self) -> None:
        text = (ROOT / "CLAUDE.md").read_text(encoding="utf-8")
        headings = [
            line.removeprefix("## ")
            for line in (ROOT / "docs" / "architecture.md").read_text(encoding="utf-8").splitlines()
            if line.startswith("## ")
        ]
        rows = [line for line in text.splitlines() if line.startswith("|") and "docs/guides/" in line]
        for name in re.findall(r'"([^"]+)"', "\n".join(row.split("|")[3] for row in rows)):
            self.assertTrue(any(h.startswith(name) for h in headings), f"no section '{name}'")


if __name__ == "__main__":
    unittest.main()
