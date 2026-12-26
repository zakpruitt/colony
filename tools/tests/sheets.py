"""A made-up assets/ folder, and the `.px` sources of sheets for it: for the tests of tools/art.py."""

from __future__ import annotations

import json
import shutil
from pathlib import Path

import art
from tests.support import TempFolder

# The symbols the made-up sheets are drawn with, each a colour of the Deepglow list.
INK = {"#": "fill", "+": "mid", "l": "soft", "j": "white"}
KNIGHT = {"#": "fill", "o": "knight", "O": "knight_hot", "m": "knight_dim", "e": "knight", "E": "knight_hot"}


def block(width: int, height: int, symbol: str = "#") -> list[str]:
    """A grid of one symbol."""
    return [symbol * width for _ in range(height)]


def px(
    parts: list[str] | dict[str, list[str]],
    category: str = "fx",
    colours: dict[str, str] | None = None,
    size: str = "",
    **fields: str,
) -> str:
    """A sheet's source: its [parts] by their headers ("arm" or "arm] pivot=1,2"), or one grid. Its
    size is its first grid's unless told; [fields] are any other lines of its header (`skin_of` is
    its `class`)."""
    grids = parts if isinstance(parts, dict) else {"body": parts}
    first = next(iter(grids.values()))
    lines = [f"category = {category}", f"size = {size or f'{len(first[0])}x{len(first)}'}"]
    lines.append("palette = deepglow")
    lines += [f"{'class' if name == 'skin_of' else name} = {told}" for name, told in fields.items()]
    lines += [f"colour {symbol} = {name}" for symbol, name in (colours or INK).items()]
    for name, rows in grids.items():
        lines += ["", f"[{name}]" if "]" not in name else f"[{name}", *rows]
    return "\n".join(lines) + "\n"


class Sheets(TempFolder):
    """A test with an assets/ of its own and a copy of the game's colour list."""

    def setUp(self) -> None:
        super().setUp()
        self.assets = self.root / "assets"
        self.assets.mkdir()
        self.list_path = self.root / "style" / "deepglow.txt"
        self.list_path.parent.mkdir()
        shutil.copyfile(art.DEEPGLOW_PATH, self.list_path)
        self.deepglow = art.load_colour_list(self.list_path)

    def source(self, path: str, text: str) -> Path:
        return self.write(f"assets/{path}", text)

    def baked(self, path: str, text: str) -> Path:
        source = self.source(path, text)
        art.bake_file(source, self.deepglow)
        return source

    def described(self, source: Path) -> dict:
        return json.loads(source.with_suffix(".json").read_text(encoding="utf-8"))

    def lint(self) -> list[str]:
        return art.lint(self.assets, self.list_path)

    def assert_only(self, problems: list[str], wanted: list[tuple[str, str]]) -> None:
        """Hold [problems] to those [wanted], each a file's name and words of what is said of it,
        and to no other file."""
        for name, words in wanted:
            said = [problem for problem in problems if f"/{name}:" in problem]
            self.assertTrue([p for p in said if words in p.lower()], f"{name}: {words}: {said}")
        names = {name for name, _ in wanted}
        rest = [p for p in problems if not any(f"/{name}:" in p for name in names)]
        self.assertEqual(rest, [])
