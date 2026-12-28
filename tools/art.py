#!/usr/bin/env python3
"""Colony's sprite pipeline: bake `.px` text sprites into PNG sheets, and lint the art.

    python tools/art.py bake            bake every .px file under assets/
    python tools/art.py bake <path>     bake one .px file
    python tools/art.py lint            report every asset that breaks the style rules

A `.px` file is a header (`category`, `size`, `palette = deepglow`, optional `pivot`, and a
`colour <symbol> = <name>` line for each symbol it draws with) and one or more named parts,
each a grid of those symbols with `.` for transparent. A part header may name the pixel that
part turns around: `[arm] pivot=12,14`. Baking writes, next to the source, a PNG sheet (the
parts left to right, in file order) and a `.json` file that describes it. The rules are in
docs/style-bible.md.

Every sheet is a Deepglow sheet: its colours come from assets/style/deepglow.txt, every line of
its grid is a row (so a row may begin with `#`), and it has no outline. Its symbols `e` and `E`
are eyes: baking lists each part's eye pixels in the `.json` (`"eyes"`), so the game can find
them.

Standard library only: PNGs are written and read with zlib and struct.
"""

from __future__ import annotations

import json
import re
import struct
import sys
import zlib
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Iterable

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
DEEPGLOW_PATH = ASSETS / "style" / "deepglow.txt"
DEEPGLOW = "deepglow"

# A width and a height, or a pixel of a canvas.
Pair = tuple[int, int]
Rgb = tuple[int, int, int]
# The Deepglow list: each colour's name and its value.
Colours = dict[str, Rgb]

TRANSPARENT = "."
# The symbols for eyes.
EYE_SYMBOLS = ("e", "E")

KNOWN_FIELDS = ("category", "size", "palette", "pivot", "crown", "class")
PART_HEADER = re.compile(r"^\[([a-z0-9_]+)\](?:\s+pivot\s*=\s*(\S+))?$")
FIELD_LINE = re.compile(r"^([a-z_]+)\s*=\s*(.*)$")
COLOUR_LINE = re.compile(r"^colour\s+(\S)\s*=\s*(\S+)$")
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
BAKE = "run `python tools/art.py bake`"


class ArtError(Exception):
    """A colour list, source or PNG that cannot be used; the message says why."""


@dataclass
class Sprite:
    category: str
    width: int
    height: int
    pivot: Pair
    parts: list[tuple[str, list[str]]]
    # The pixel each part that declares one turns around, by the part's name.
    part_pivots: dict[str, Pair]
    # The colours its header names, by symbol.
    colours: dict[str, Rgb]
    # A hero's crown: the pixel of its head part a hat's base sits on.
    crown: Pair | None = None
    # A skin's class: the id of the hero sheet it redraws.
    skin_of: str | None = None

    @property
    def size(self) -> Pair:
        return (self.width, self.height)


def by(size: Pair) -> str:
    """A size in words."""
    return f"{size[0]}x{size[1]}"


def at(pixel: Pair | None) -> str:
    """A pixel in words."""
    return "none" if pixel is None else f"{pixel[0]},{pixel[1]}"


# ---------------------------------------------------------------- colours


def load_colour_list(path: Path) -> Colours:
    """A `<hex> <name>` list. Raises ArtError if it is malformed."""
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as error:
        raise ArtError(f"{display(path)}: cannot read the colour list ({error})") from None
    colours: Colours = {}
    for number, line in enumerate(text.splitlines(), 1):
        if not line.strip():
            continue
        match = re.fullmatch(r"([0-9a-f]{6}) ([a-z][a-z0-9_]*)", line.strip())
        if not match:
            raise ArtError(f"{display(path)}:{number}: expected `<hex> <name>`")
        hex_value, name = match.groups()
        rgb = (int(hex_value[0:2], 16), int(hex_value[2:4], 16), int(hex_value[4:6], 16))
        if name in colours:
            raise ArtError(f"{display(path)}:{number}: the name `{name}` is given twice")
        if rgb in colours.values():
            raise ArtError(f"{display(path)}:{number}: the colour {hex_value} is given twice")
        colours[name] = rgb
    return colours


# ----------------------------------------------------------------- source


def parse_px(text: str, deepglow: Colours | None = None) -> Sprite:
    """Read a .px source. Raises ArtError naming the first problem found.

    [deepglow] is the list the sheet names its colours from; None reads it from DEEPGLOW_PATH.
    """
    if deepglow is None:
        deepglow = load_colour_list(DEEPGLOW_PATH)
    lines = [(number, raw.strip()) for number, raw in enumerate(text.splitlines(), 1) if raw.strip()]
    heads = [i for i, (_, line) in enumerate(lines) if PART_HEADER.match(line)]
    first = heads[0] if heads else len(lines)
    fields, colours = parse_header(lines[:first], deepglow)
    parts, declared = parse_parts(lines[first:], colours)

    if fields.get("palette") != DEEPGLOW:
        raise ArtError(f"no `palette = {DEEPGLOW}` line: every sheet names its colours from it")
    for key in ("category", "size"):
        if key not in fields:
            raise ArtError(f"missing header field `{key}`")
    if fields["category"] not in CATEGORIES:
        raise ArtError(f"unknown category `{fields['category']}` (known: {', '.join(CATEGORIES)})")
    given = re.fullmatch(r"([1-9]\d*)x([1-9]\d*)", fields["size"])
    if not given:
        raise ArtError(f"size `{fields['size']}` is not `<width>x<height>`")
    size = (int(given[1]), int(given[2]))
    if not parts:
        raise ArtError("no parts: add a `[name]` header and its grid")
    for name, rows in parts:
        lengths = sorted({len(row) for row in rows})
        if len(lengths) > 1:
            raise ArtError(f"part `{name}`: ragged rows (lengths {lengths})")
        grid = (lengths[0] if lengths else 0, len(rows))
        if grid != size:
            raise ArtError(f"part `{name}`: grid is {by(grid)}, the header says {by(size)}")
    return Sprite(
        category=fields["category"],
        width=size[0],
        height=size[1],
        pivot=parse_pixel(fields.get("pivot", f"{size[0] // 2},{size[1] - 1}"), size, "pivot"),
        parts=parts,
        part_pivots={
            name: parse_pixel(value, size, f"part `{name}`: pivot")
            for name, value in declared.items()
        },
        colours=colours,
        crown=parse_pixel(fields["crown"], size, "crown") if "crown" in fields else None,
        skin_of=fields.get("class"),
    )


def parse_header(
    lines: list[tuple[int, str]], deepglow: Colours
) -> tuple[dict[str, str], dict[str, Rgb]]:
    """The fields and the symbols' colours that a header's numbered [lines] give."""
    fields: dict[str, str] = {}
    colours: dict[str, Rgb] = {}
    for number, line in lines:
        if line.startswith("#"):
            continue
        colour, given = COLOUR_LINE.match(line), FIELD_LINE.match(line)
        if colour:
            symbol, name = colour.groups()
            if symbol == TRANSPARENT:
                raise ArtError(f"line {number}: `{symbol}` is transparent and has no colour")
            if symbol in colours:
                raise ArtError(f"line {number}: the symbol `{symbol}` is given a colour twice")
            if name not in deepglow:
                raise ArtError(f"line {number}: `{name}` is not a colour of deepglow.txt")
            colours[symbol] = deepglow[name]
        elif given:
            key, value = given.groups()
            if key not in KNOWN_FIELDS:
                raise ArtError(f"line {number}: unknown header field `{key}`")
            if key in fields:
                raise ArtError(f"line {number}: header field `{key}` is given twice")
            fields[key] = value.strip()
        else:
            raise ArtError(f"line {number}: expected `key = value` or a `[part]` header")
    return fields, colours


def parse_parts(
    lines: list[tuple[int, str]], colours: dict[str, Rgb]
) -> tuple[list[tuple[str, list[str]]], dict[str, str]]:
    """Each part's name and rows, and the pivots declared, that the numbered [lines] from the first
    part's header on give."""
    parts: list[tuple[str, list[str]]] = []
    declared: dict[str, str] = {}
    for number, line in lines:
        header = PART_HEADER.match(line)
        if header:
            name, pivot = header.groups()
            if name in dict(parts):
                raise ArtError(f"line {number}: duplicate part name `{name}`")
            parts.append((name, []))
            if pivot is not None:
                declared[name] = pivot
            continue
        for column, symbol in enumerate(line, 1):
            if symbol != TRANSPARENT and symbol not in colours:
                raise ArtError(
                    f"line {number}: symbol `{symbol}` at column {column} has no `colour` line"
                )
        parts[-1][1].append(line)
    return parts, declared


def parse_pixel(value: str, size: Pair, what: str) -> Pair:
    """An `x,y` pixel of a canvas of [size]. Raises ArtError naming [what] otherwise."""
    given = re.fullmatch(r"(\d+)\s*,\s*(\d+)", value)
    if not given:
        raise ArtError(f"{what} `{value}` is not `<x>,<y>`")
    pixel = (int(given[1]), int(given[2]))
    if pixel[0] >= size[0] or pixel[1] >= size[1]:
        raise ArtError(f"{what} {at(pixel)} is outside the {by(size)} canvas")
    return pixel


# ------------------------------------------------- what a sheet is held to


def drawn_outside(
    sprite: Sprite, allowed: Iterable[Rgb], deepglow: Colours, rule: str
) -> list[str]:
    """The problem of a sheet with a colour that is not [allowed], and the [rule] it breaks."""
    names = {rgb: name for name, rgb in deepglow.items()}
    wrong = sorted(names.get(rgb, "?") for rgb in set(sprite.colours.values()) - set(allowed))
    return [f"drawn in {', '.join(wrong)}: {rule}"] if wrong else []


def tone(name: str, deepglow: Colours) -> Colours:
    """The colours of [name]'s tone that are listed: its own, the hot one and the dim one."""
    return {key: deepglow[key] for key in (name, f"{name}_hot", f"{name}_dim") if key in deepglow}


def font_problems(sprite: Sprite, deepglow: Colours) -> list[str]:
    """A font is drawn in white alone, so the game can tint its text to any colour."""
    problems: list[str] = []
    for name, rows in sprite.parts:
        wrong = [
            at((x, y))
            for y, row in enumerate(rows)
            for x, symbol in enumerate(row)
            if symbol != TRANSPARENT and sprite.colours[symbol] != deepglow.get("white")
        ]
        if wrong:
            more = f" and {len(wrong) - 8} more" if len(wrong) > 8 else ""
            problems.append(
                f"part `{name}`: a font is drawn in `white` only, these pixels are not:"
                f" {' '.join(wrong[:8])}{more}"
            )
    return problems


def hat_problems(sprite: Sprite, deepglow: Colours) -> list[str]:
    """A hat is one part that turns on the middle of its base, in black and in the stand-in tone
    its wearer's colours replace."""
    problems: list[str] = []
    if len(sprite.parts) != 1:
        problems.append(f"{len(sprite.parts)} parts: a hat is one")
    base = (sprite.width // 2, sprite.height - 1)
    if sprite.pivot != base:
        problems.append(f"pivot {at(sprite.pivot)} is not the middle of its base, {at(base)}")
    allowed = {"fill": deepglow.get("fill"), **tone("hat", deepglow)}
    rule = f"a hat is drawn in {', '.join(allowed)} only"
    return problems + drawn_outside(sprite, allowed.values(), deepglow, rule)


def crown_problems(sprite: Sprite) -> list[str]:
    """A crown is over a column its sheet's head part has pixels in."""
    if sprite.crown is None:
        return []
    head = dict(sprite.parts).get("head")
    if head is None:
        return ["a crown but no `head` part to wear it"]
    if all(row[sprite.crown[0]] == TRANSPARENT for row in head):
        return [f"crown {at(sprite.crown)} is outside the columns of its `head` part's pixels"]
    return []


@dataclass(frozen=True)
class Category:
    """What a sheet is held to by the category its header says."""

    # The one size it has, or else the most it may be; None for any.
    size: Pair | None = None
    most: Pair | None = (64, 64)
    # What else is wrong with it, by the colour list.
    problems: Callable[[Sprite, Colours], list[str]] = lambda _sprite, _deepglow: []


CATEGORIES: dict[str, Category] = {
    "hero": Category(size=(32, 32)),
    "pose": Category(size=(32, 32)),
    "monster_small": Category(),
    "monster_large": Category(),
    "boss": Category(),
    "item": Category(size=(16, 16)),
    "tile": Category(size=(16, 16)),
    "fx": Category(),
    "ui": Category(),
    "font": Category(most=None, problems=font_problems),
    "hat": Category(most=(16, 12), problems=hat_problems),
    "pet": Category(most=(16, 16)),
}


def style_problems(sprite: Sprite, deepglow: Colours) -> list[str]:
    """What a well-formed sheet still breaks of its category's rules, wherever it is."""
    category = CATEGORIES[sprite.category]
    problems = crown_problems(sprite)
    if category.size and sprite.size != category.size:
        problems.append(
            f"size {by(sprite.size)} is wrong: a `{sprite.category}` is {by(category.size)}"
        )
    elif category.most and (
        sprite.width > category.most[0] or sprite.height > category.most[1]
    ):
        problems.append(
            f"size {by(sprite.size)} is over {by(category.most)}, the most a"
            f" `{sprite.category}` may be"
        )
    return problems + category.problems(sprite, deepglow)


# What the file name of a class's sheet of poses adds to the class's id.
POSES = "_poses"


def hero_problems(sprite: Sprite, source: Path, assets: Path, deepglow: Colours) -> list[str]:
    """A hero's figure has a crown; the sheet beside it with the class's other poses
    (`<class>_poses.px`, a `pose`) is held to that figure."""
    if source.stem.endswith(POSES):
        if sprite.category != "pose":
            return [f"category `{sprite.category}`: the game takes a `*{POSES}.px` for a `pose` sheet"]
        return pose_problems(sprite, source, assets, deepglow)
    if sprite.category == "pose":
        return [f"a `pose` sheet is `<class>{POSES}.px`, beside the class's figure"]
    if sprite.crown is None:
        return ["no `crown = x,y`: a hero sheet names the pixel of its head a hat sits on"]
    return []


def pose_problems(sprite: Sprite, source: Path, assets: Path, deepglow: Colours) -> list[str]:
    """Each part of a class's poses, `<pose>_<part>`, stands in for the figure's own `<part>` while
    the pose is held: on the figure's canvas and pivot, in its colours, whose tone a colourway
    turns."""
    class_id = source.stem.removesuffix(POSES)
    path = source.with_name(f"{class_id}.px")
    own = own_sheet(path, deepglow)
    if own is None:
        return [f"no figure at {display(path)} for these poses to stand in"]
    problems: list[str] = []
    if sprite.size != own.size:
        problems.append(f"canvas {by(sprite.size)}, its figure's is {by(own.size)}")
    elif sprite.pivot != own.pivot:
        problems.append(f"pivot {at(sprite.pivot)}, its figure's is {at(own.pivot)}")
    parts = [name for name, _ in own.parts]
    strange = [
        f"`{name}`"
        for name, _ in sprite.parts
        if not any(re.fullmatch(rf"[a-z0-9]\w*_{part}", name) for part in parts)
    ]
    if strange:
        problems.append(
            f"part {', '.join(strange)}: a pose's part is `<pose>_<part>`, for a part of its"
            f" figure's ({', '.join(parts)})"
        )
    rule = "a pose is drawn in its class's colours and tone only"
    return problems + drawn_outside(sprite, class_colours(own, class_id, deepglow), deepglow, rule)


def own_sheet(path: Path, deepglow: Colours) -> Sprite | None:
    """The class's figure at [path]; None where there is none that can be read."""
    try:
        return parse_px(path.read_text(encoding="utf-8"), deepglow)
    except (OSError, ArtError):
        return None


def class_colours(own: Sprite, class_id: str, deepglow: Colours) -> list[Rgb]:
    """What another drawing of class [class_id]'s figure, [own], may be drawn in: the figure's
    colours and the class's tone."""
    return [*own.colours.values(), *tone(class_id, deepglow).values()]


def pet_problems(sprite: Sprite, source: Path, _assets: Path, deepglow: Colours) -> list[str]:
    """A pet is drawn in black and its own tone, which is listed: the names its file's gives."""
    own = tone(source.stem, deepglow)
    wanted = [f"{source.stem}{suffix}" for suffix in ("", "_hot", "_dim")]
    missing = [name for name in wanted if name not in own]
    problems: list[str] = []
    if missing:
        problems.append(f"no {', '.join(missing)} in the Deepglow list: a pet's tone is its id's")
    rule = f"a pet is drawn in fill and {', '.join(wanted)} only"
    return problems + drawn_outside(sprite, [*own.values(), deepglow.get("fill")], deepglow, rule)


def skin_problems(sprite: Sprite, source: Path, assets: Path, deepglow: Colours) -> list[str]:
    """A skin is another drawing of a class's sheet: it names the class, its cosmetic's
    (data/cosmetics/ beside [assets], where that folder is), and keeps the class's rig and its
    colours, whose tone a colourway turns."""
    if sprite.skin_of is None:
        return ["no `class = <id>`: a skin names the class whose sheet it redraws"]
    cosmetics = assets.parent / "data" / "cosmetics"
    if cosmetics.is_dir():
        cosmetic = cosmetics / f"{source.stem}.tres"
        if not cosmetic.is_file():
            return [f"no cosmetic at {display(cosmetic)}: a skin is one row of data and one sheet"]
        text = cosmetic.read_text(encoding="utf-8")
        named = re.search(r'^hero_class\s*=\s*&?"(\w*)"', text, re.MULTILINE)
        hero_class = named[1] if named else ""
        if hero_class != sprite.skin_of:
            return [f"class `{sprite.skin_of}`, but its cosmetic's hero_class is `{hero_class}`"]
    path = assets / "sprites" / "heroes" / f"{sprite.skin_of}.px"
    own = own_sheet(path, deepglow)
    if own is None:
        return [f"no sheet for class `{sprite.skin_of}` at {display(path)}"]
    mine, theirs = rig(sprite), rig(own)
    problems = [
        f"{what} {mine.get(what, 'none')}, its class's is {theirs[what]}"
        for what in theirs
        if mine.get(what, "none") != theirs[what]
    ]
    rule = "a skin is drawn in its class's colours and tone only"
    allowed = class_colours(own, sprite.skin_of, deepglow)
    return problems + drawn_outside(sprite, allowed, deepglow, rule)


def rig(sprite: Sprite) -> dict[str, str]:
    """What a skin keeps of its class's sheet, in words. A blink shuts the class's eyes on it."""
    pivots = {
        f"part `{name}`'s pivot": at(sprite.part_pivots.get(name)) for name, _ in sprite.parts
    }
    return {
        "category": f"`{sprite.category}`",
        "canvas": by(sprite.size),
        "parts": ", ".join(name for name, _ in sprite.parts),
        "pivot": at(sprite.pivot),
        "crown": at(sprite.crown),
        "eyes": str(eye_pixels(sprite)),
        **pivots,
    }


@dataclass(frozen=True)
class Folder:
    """What the sheets of a folder of assets/sprites/ are held to beside their category's rules."""

    # The category every sheet there is of; None for any.
    category: str | None = None
    # What else is wrong with one, given its file, the assets/ it is in and the colour list.
    problems: Callable[[Sprite, Path, Path, Colours], list[str]] = lambda *_args: []


FOLDERS: dict[str, Folder] = {
    "heroes": Folder(problems=hero_problems),
    "pets": Folder(category="pet", problems=pet_problems),
    "cosmetics/hats": Folder(category="hat"),
    "cosmetics/skins": Folder(problems=skin_problems),
}


def folder_problems(sprite: Sprite, source: Path, assets: Path, deepglow: Colours) -> list[str]:
    """What a sheet breaks of the rules of the folder it is in."""
    problems: list[str] = []
    for path, folder in FOLDERS.items():
        if not source.is_relative_to(assets / "sprites" / path):
            continue
        if folder.category and sprite.category != folder.category:
            problems.append(
                f"category `{sprite.category}` under {path}/: every sheet there is a"
                f" `{folder.category}`"
            )
        problems += folder.problems(sprite, source, assets, deepglow)
    return problems


# ------------------------------------------------------------------ bake


def render(sprite: Sprite) -> tuple[int, int, bytes]:
    """The sheet's pixels as 8-bit RGBA rows: parts left to right, in file order."""
    lookup = {symbol: (*rgb, 255) for symbol, rgb in sprite.colours.items()}
    lookup[TRANSPARENT] = (0, 0, 0, 0)
    width = sprite.width * len(sprite.parts)
    out = bytearray()
    for y in range(sprite.height):
        for _, rows in sprite.parts:
            for symbol in rows[y]:
                out += bytes(lookup[symbol])
    return width, sprite.height, bytes(out)


def describe(sprite: Sprite) -> str:
    """The baked JSON beside the sheet: what only some sheets have is there only for them."""
    described = {
        "category": sprite.category,
        "width": sprite.width,
        "height": sprite.height,
        "pivot": list(sprite.pivot),
        "parts": [name for name, _ in sprite.parts],
    }
    pivots = {name: list(sprite.part_pivots[name]) for name, _ in sprite.parts if name in sprite.part_pivots}
    if pivots:
        described["part_pivots"] = pivots
    described["palette"] = DEEPGLOW
    eyes = eye_pixels(sprite)
    if eyes:
        described["eyes"] = eyes
    if sprite.crown is not None:
        described["crown"] = list(sprite.crown)
    return json.dumps(described) + "\n"


def eye_pixels(sprite: Sprite) -> dict[str, list[list[int]]]:
    """Part name -> its eye pixels (canvas x, y, row by row), for the parts that have any."""
    eyes: dict[str, list[list[int]]] = {}
    for name, rows in sprite.parts:
        found = [
            [x, y] for y, row in enumerate(rows) for x, symbol in enumerate(row) if symbol in EYE_SYMBOLS
        ]
        if found:
            eyes[name] = found
    return eyes


def bake_file(source: Path, deepglow: Colours | None = None) -> None:
    """Write <source>.png and <source>.json next to a .px file. Raises ArtError if malformed."""
    try:
        sprite = parse_px(source.read_text(encoding="utf-8"), deepglow)
    except ArtError as error:
        raise ArtError(f"{display(source)}: {error}") from None
    width, height, raw = render(sprite)
    source.with_suffix(".png").write_bytes(encode_png(width, height, raw))
    source.with_suffix(".json").write_text(describe(sprite), encoding="utf-8", newline="\n")


def bake_all(assets: Path, deepglow_path: Path = DEEPGLOW_PATH) -> list[Path]:
    """Bake every .px file under a folder; return the sources baked."""
    deepglow = load_colour_list(deepglow_path)
    sources = sorted(assets.rglob("*.px"))
    for source in sources:
        bake_file(source, deepglow)
    return sources


# ------------------------------------------------------------------- PNG


def encode_png(width: int, height: int, raw: bytes) -> bytes:
    """An 8-bit RGBA, non-interlaced PNG. The same pixels always give the same bytes."""
    stride = width * 4
    rows = (raw[y * stride : (y + 1) * stride] for y in range(height))
    return pack_png(width, height, b"".join(b"\x00" + row for row in rows))


def pack_png(width: int, height: int, scanlines: bytes) -> bytes:
    """The PNG file of [scanlines]: each row's pixels after the byte that says how it is filtered."""

    def chunk(kind: bytes, data: bytes) -> bytes:
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    image = zlib.compress(scanlines, 9)
    return PNG_SIGNATURE + chunk(b"IHDR", header) + chunk(b"IDAT", image) + chunk(b"IEND", b"")


def decode_png(data: bytes) -> tuple[int, int, bytes]:
    """Width, height and RGBA rows of an 8-bit RGBA, non-interlaced PNG. Raises ArtError otherwise."""
    if not data.startswith(PNG_SIGNATURE):
        raise ArtError("not a PNG file")
    position = len(PNG_SIGNATURE)
    header = b""
    compressed = bytearray()
    try:
        while position < len(data):
            (length,) = struct.unpack(">I", data[position : position + 4])
            kind = data[position + 4 : position + 8]
            body = data[position + 8 : position + 8 + length]
            position += 12 + length
            if kind == b"IHDR":
                header = body
            elif kind == b"IDAT":
                compressed += body
            elif kind == b"IEND":
                break
        width, height, depth, colour_type, _, _, interlace = struct.unpack(">IIBBBBB", header)
    except struct.error:
        raise ArtError("the PNG is truncated or corrupt") from None
    if depth != 8 or colour_type != 6 or interlace != 0:
        raise ArtError("the PNG is not 8-bit RGBA without interlacing (bake it from its .px source)")
    try:
        scanlines = zlib.decompress(bytes(compressed))
    except zlib.error:
        raise ArtError("the PNG's image data is corrupt") from None
    stride = width * 4
    if len(scanlines) != height * (stride + 1):
        raise ArtError("the PNG's image data has the wrong length")
    return width, height, unfilter(scanlines, height, stride)


def unfilter(scanlines: bytes, height: int, stride: int) -> bytes:
    """Undo PNG row filters (4 bytes per pixel)."""
    out = bytearray()
    previous = bytearray(stride)
    for y in range(height):
        start = y * (stride + 1)
        kind = scanlines[start]
        row = bytearray(scanlines[start + 1 : start + 1 + stride])
        for i in range(stride):
            left = row[i - 4] if i >= 4 else 0
            up = previous[i]
            corner = previous[i - 4] if i >= 4 else 0
            if kind == 1:
                row[i] = (row[i] + left) & 0xFF
            elif kind == 2:
                row[i] = (row[i] + up) & 0xFF
            elif kind == 3:
                row[i] = (row[i] + (left + up) // 2) & 0xFF
            elif kind == 4:
                guess = left + up - corner
                pa, pb, pc = abs(guess - left), abs(guess - up), abs(guess - corner)
                nearest = left if pa <= pb and pa <= pc else (up if pb <= pc else corner)
                row[i] = (row[i] + nearest) & 0xFF
            elif kind != 0:
                raise ArtError(f"the PNG uses unknown row filter {kind}")
        out += row
        previous = row
    return bytes(out)


# ------------------------------------------------------------------ lint


def lint(assets: Path, deepglow_path: Path = DEEPGLOW_PATH) -> list[str]:
    """Every problem with the art under a folder, one line each, naming the file."""
    try:
        deepglow = load_colour_list(deepglow_path)
    except ArtError as error:
        return [str(error)]
    problems: list[str] = []
    sprites: dict[Path, Sprite] = {}
    for source in sorted(assets.rglob("*.px")):
        try:
            sprite = parse_px(source.read_text(encoding="utf-8"), deepglow)
        except ArtError as error:
            problems.append(f"{display(source)}: malformed: {error}")
            continue
        sprites[source] = sprite
        found = style_problems(sprite, deepglow)
        found += folder_problems(sprite, source, assets, deepglow)
        if not source.with_suffix(".png").exists():
            found.append(f"not baked: {BAKE}")
        problems += [f"{display(source)}: {problem}" for problem in found]
        described = source.with_suffix(".json")
        if not described.exists() or described.read_text(encoding="utf-8") != describe(sprite):
            problems.append(f"{display(described)}: missing or differs from its .px source: {BAKE}")
    for image in sorted(assets.rglob("*.png")):
        found = png_problems(image, sprites.get(image.with_suffix(".px")), deepglow)
        problems += [f"{display(image)}: {problem}" for problem in found]
    return problems


def png_problems(image: Path, sprite: Sprite | None, deepglow: Colours) -> list[str]:
    """What is wrong with one PNG: pixels that are not what baking its source, [sprite], gives (None
    when that cannot be read), colours outside the Deepglow list, and half transparency."""
    data = image.read_bytes()
    baked = render(sprite) if sprite else None
    if baked and data == encode_png(*baked):
        return []
    try:
        width, height, raw = decode_png(data)
    except ArtError as error:
        return [f"unreadable PNG: {error}"]
    problems: list[str] = []
    pixels = {raw[i : i + 4] for i in range(0, len(raw), 4)}
    allowed = {bytes(rgb) for rgb in deepglow.values()}
    strange = sorted({pixel[:3] for pixel in pixels if pixel[3] == 255} - allowed)
    if strange:
        shown = " ".join(f"#{rgb.hex()}" for rgb in strange[:8])
        problems.append(f"{len(strange)} colour(s) not in the {DEEPGLOW} list: {shown}")
    if any(pixel[3] not in (0, 255) for pixel in pixels):
        problems.append("half transparent pixels (alpha must be 0 or 255)")
    if not image.with_suffix(".px").exists():
        problems.append("no .px source beside it: every PNG under assets/ is baked from one")
    elif baked and (width, height, normalised(raw)) != baked:
        problems.append(f"differs from what baking its .px source gives: {BAKE}")
    return problems


def normalised(raw: bytes) -> bytes:
    """RGBA rows with every fully transparent pixel as 0,0,0,0 (its colour is invisible)."""
    out = bytearray(raw)
    for i in range(0, len(out), 4):
        if out[i + 3] == 0:
            out[i : i + 4] = b"\x00\x00\x00\x00"
    return bytes(out)


def display(path: Path) -> str:
    """A path relative to the project when it is inside it, with forward slashes."""
    try:
        return path.resolve().relative_to(ROOT).as_posix()
    except ValueError:
        return path.as_posix()


# --------------------------------------------------------------- commands


def main(argv: list[str]) -> int:
    if not argv or argv[0] not in ("bake", "lint") or (argv[0] == "lint" and len(argv) > 1):
        print(__doc__.strip())
        return 2
    if argv[0] == "lint":
        problems = lint(ASSETS)
        for problem in problems:
            print(problem)
        print(f"art lint: {len(problems)} problem(s)" if problems else "art lint: ok")
        return 1 if problems else 0
    try:
        if len(argv) > 1:
            deepglow = load_colour_list(DEEPGLOW_PATH)
            sources = [Path(arg).resolve() for arg in argv[1:]]
            for source in sources:
                if source.suffix != ".px" or not source.exists():
                    raise ArtError(f"{display(source)}: not a .px file")
                bake_file(source, deepglow)
        else:
            sources = bake_all(ASSETS)
    except ArtError as error:
        print(f"bake failed: {error}")
        return 1
    for source in sources:
        print(f"baked {display(source)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
