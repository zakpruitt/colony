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
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
DEEPGLOW_PATH = ASSETS / "style" / "deepglow.txt"
DEEPGLOW = "deepglow"

TRANSPARENT = "."
# The largest canvas a sheet of a category with no fixed size may have, in pixels on each side.
MAX_FREE_SIZE = 64

CATEGORIES = (
    "hero", "monster_small", "monster_large", "boss", "item", "tile", "fx", "ui", "font", "hat",
    "pet",
)
# The categories of a fixed size; any other is free up to MAX_FREE_SIZE, but a font.
SIZES: dict[str, tuple[int, int]] = {"hero": (32, 32), "item": (16, 16), "tile": (16, 16)}
# A font sheet (see docs/style-bible.md, "Text") may be any size, and is drawn in this one colour
# only, so the game can tint text to any colour.
FONT_CATEGORY = "font"
FONT_COLOUR_NAME = "white"
# A hero's sheet (one under this folder of assets/sprites/) names the pixel of its head part a
# hat's base sits on (`crown = x,y`).
HEROES_FOLDER = ("heroes",)
CROWN_PART = "head"
# A hat (docs/style-bible.md, "Hats") is one part at most this size, its pivot the middle of its
# base, drawn in black and in the stand-in tone the wearer's colours replace; its sources live
# under this folder of assets/sprites/, and every sheet there is a hat.
HAT_CATEGORY = "hat"
HAT_MOST = (16, 12)
HAT_COLOURS = ("fill", "hat", "hat_hot", "hat_dim")
HATS_FOLDER = ("cosmetics", "hats")
# A pet (docs/style-bible.md, "Pets") is a small figure, its canvas at most this size, drawn in
# black and its own tone (the names its id gives, from PET_TONE); its sources live under this
# folder of assets/sprites/, and every sheet there is a pet.
PET_CATEGORY = "pet"
PET_MOST = (16, 16)
PET_TONE = ("", "_hot", "_dim")
PETS_FOLDER = ("pets",)
# A skin (docs/style-bible.md, "Skins") is another drawing of a class's sheet with the class's
# rig: under this folder of assets/sprites/, it names its class (`class = <id>`), whose sheet is
# the one of that name under HEROES_FOLDER.
SKINS_FOLDER = ("cosmetics", "skins")

REQUIRED_FIELDS = ("category", "size")
KNOWN_FIELDS = ("category", "size", "pivot", "palette", "crown", "class")
PART_HEADER = re.compile(r"^\[([a-z0-9_]+)\](?:\s+pivot\s*=\s*(\S+))?$")
FIELD_LINE = re.compile(r"^([a-z_]+)\s*=\s*(.*)$")
COLOUR_LINE = re.compile(r"^colour\s+(\S)\s*=\s*(\S+)$")
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
# The symbols for eyes.
EYE_SYMBOLS = ("e", "E")


class ArtError(Exception):
    """A colour list, source or PNG that cannot be used; the message says why."""


@dataclass
class Sprite:
    category: str
    width: int
    height: int
    pivot: tuple[int, int]
    parts: list[tuple[str, list[str]]]
    # Part name -> the pixel that part turns around, for the parts that declare one.
    part_pivots: dict[str, tuple[int, int]]
    # The list its colours come from.
    palette: str = DEEPGLOW
    # Symbol -> rgb, the colours the sheet names in its header.
    colours: dict[str, tuple[int, int, int]] = field(default_factory=dict)
    # A hero's crown: the pixel of its head part a hat's base sits on; None when not given.
    crown: tuple[int, int] | None = None
    # A skin's class: the id of the hero sheet it redraws; None for any other sheet.
    skin_of: str | None = None


# ---------------------------------------------------------------- colours


def load_colour_list(path: Path) -> dict[str, tuple[int, int, int]]:
    """Name -> rgb for a `<hex> <name>` list. Raises ArtError if it is malformed."""
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as error:
        raise ArtError(f"{display(path)}: cannot read the colour list ({error})") from None
    colours: dict[str, tuple[int, int, int]] = {}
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


def parse_px(text: str, deepglow: dict[str, tuple[int, int, int]] | None = None) -> Sprite:
    """Read a .px source. Raises ArtError naming the first problem found.

    [deepglow] is the list the sheet names its colours from; when it is None, the list is read
    from DEEPGLOW_PATH.
    """
    lines = text.splitlines()
    if not is_deepglow(lines):
        raise ArtError(f"no `palette = {DEEPGLOW}` line: every sheet names its colours from it")
    colours: dict[str, tuple[int, int, int]] = {}
    if deepglow is None:
        deepglow = load_colour_list(DEEPGLOW_PATH)
    fields: dict[str, str] = {}
    parts: list[tuple[str, list[str]]] = []
    declared_pivots: dict[str, str] = {}
    for number, raw in enumerate(lines, 1):
        line = raw.strip()
        # A grid's rows may begin with `#`, the usual symbol for the black fill.
        if not line or (line.startswith("#") and not parts):
            continue
        header = PART_HEADER.match(line)
        if header:
            name = header.group(1)
            if any(existing == name for existing, _ in parts):
                raise ArtError(f"line {number}: duplicate part name `{name}`")
            parts.append((name, []))
            if header.group(2) is not None:
                declared_pivots[name] = header.group(2)
            continue
        if not parts:
            colour = COLOUR_LINE.match(line)
            if colour:
                colours[colour.group(1)] = named_colour(colour, colours, deepglow, number)
                continue
            given = FIELD_LINE.match(line)
            if not given:
                raise ArtError(f"line {number}: expected `key = value` or a `[part]` header")
            key, value = given.group(1), given.group(2).strip()
            if key not in KNOWN_FIELDS:
                raise ArtError(f"line {number}: unknown header field `{key}`")
            if key in fields:
                raise ArtError(f"line {number}: header field `{key}` is given twice")
            if key == "palette" and value != DEEPGLOW:
                raise ArtError(f"line {number}: unknown palette `{value}` (known: {DEEPGLOW})")
            fields[key] = value
            continue
        for column, symbol in enumerate(line):
            if symbol == TRANSPARENT:
                continue
            if symbol not in colours:
                raise ArtError(
                    f"line {number}: symbol `{symbol}` at column {column + 1} has no `colour` line"
                )
        parts[-1][1].append(line)

    for key in REQUIRED_FIELDS:
        if key not in fields:
            raise ArtError(f"missing header field `{key}`")
    category = fields["category"]
    if category not in CATEGORIES:
        raise ArtError(f"unknown category `{category}` (known: {', '.join(CATEGORIES)})")
    size = re.fullmatch(r"(\d+)x(\d+)", fields["size"])
    if not size or int(size.group(1)) == 0 or int(size.group(2)) == 0:
        raise ArtError(f"size `{fields['size']}` is not `<width>x<height>`")
    width, height = int(size.group(1)), int(size.group(2))
    pivot = (width // 2, height - 1)
    if "pivot" in fields:
        pivot = parse_pivot(fields["pivot"], width, height, "pivot")
    part_pivots = {
        name: parse_pivot(value, width, height, f"part `{name}`: pivot")
        for name, value in declared_pivots.items()
    }
    crown = parse_pivot(fields["crown"], width, height, "crown") if "crown" in fields else None
    if not parts:
        raise ArtError("no parts: add a `[name]` header and its grid")
    for name, rows in parts:
        if len({len(row) for row in rows}) > 1:
            raise ArtError(f"part `{name}`: ragged rows (lengths {sorted({len(r) for r in rows})})")
        if len(rows) != height or (rows and len(rows[0]) != width):
            got = f"{len(rows[0]) if rows else 0}x{len(rows)}"
            raise ArtError(f"part `{name}`: grid is {got}, the header says {width}x{height}")
    return Sprite(
        category, width, height, pivot, parts, part_pivots, DEEPGLOW, colours, crown,
        fields.get("class"),
    )


def is_deepglow(lines: list[str]) -> bool:
    """Whether a source's header, the lines before its first `[part]`, says `palette = deepglow`."""
    for raw in lines:
        line = raw.strip()
        if PART_HEADER.match(line):
            return False
        given = FIELD_LINE.match(line)
        if given and given.group(1) == "palette" and given.group(2).strip() == DEEPGLOW:
            return True
    return False


def named_colour(
    line: re.Match[str],
    colours: dict[str, tuple[int, int, int]],
    deepglow: dict[str, tuple[int, int, int]],
    number: int,
) -> tuple[int, int, int]:
    """The rgb a `colour <symbol> = <name>` line gives its symbol. Raises ArtError naming the line."""
    symbol, name = line.group(1), line.group(2)
    if symbol == TRANSPARENT:
        raise ArtError(f"line {number}: `{TRANSPARENT}` is transparent and cannot be given a colour")
    if symbol in colours:
        raise ArtError(f"line {number}: the symbol `{symbol}` is given a colour twice")
    if name not in deepglow:
        raise ArtError(f"line {number}: `{name}` is not a colour of deepglow.txt")
    return deepglow[name]


def parse_pivot(value: str, width: int, height: int, what: str) -> tuple[int, int]:
    """An `x,y` pixel inside the canvas. Raises ArtError naming [what] otherwise."""
    given = re.fullmatch(r"(\d+)\s*,\s*(\d+)", value)
    if not given:
        raise ArtError(f"{what} `{value}` is not `<x>,<y>`")
    x, y = int(given.group(1)), int(given.group(2))
    if x >= width or y >= height:
        raise ArtError(f"{what} {x},{y} is outside the {width}x{height} canvas")
    return (x, y)


def style_problems(sprite: Sprite, deepglow: dict[str, tuple[int, int, int]]) -> list[str]:
    """The rules a well-formed sprite can still break: its size, a font's one colour, a crown's
    place and a hat's shape and colours."""
    problems: list[str] = crown_problems(sprite) if sprite.crown is not None else []
    required = SIZES.get(sprite.category)
    if sprite.category == FONT_CATEGORY:
        problems += font_problems(sprite, deepglow)
    elif sprite.category == HAT_CATEGORY:
        problems += hat_problems(sprite, deepglow)
    elif sprite.category == PET_CATEGORY:
        most_w, most_h = PET_MOST
        if sprite.width > most_w or sprite.height > most_h:
            problems.append(
                f"size {sprite.width}x{sprite.height} is over {most_w}x{most_h}, "
                "the most a pet may be"
            )
    elif required is None:
        if sprite.width > MAX_FREE_SIZE or sprite.height > MAX_FREE_SIZE:
            problems.append(
                f"size {sprite.width}x{sprite.height} is over {MAX_FREE_SIZE}x{MAX_FREE_SIZE}, "
                f"the most a `{sprite.category}` may be"
            )
    elif (sprite.width, sprite.height) != required:
        problems.append(
            f"size {sprite.width}x{sprite.height} is wrong: a `{sprite.category}` is "
            f"{required[0]}x{required[1]}"
        )
    return problems


def crown_problems(sprite: Sprite) -> list[str]:
    """A hero's sheet has a crown, over a column its head part has pixels in."""
    if sprite.crown is None:
        return ["no `crown = x,y`: a hero sheet names the pixel of its head a hat sits on"]
    head = next((rows for name, rows in sprite.parts if name == CROWN_PART), None)
    if head is None:
        return [f"a crown but no `{CROWN_PART}` part to wear it"]
    x, y = sprite.crown
    columns = {column for row in head for column, symbol in enumerate(row) if symbol != TRANSPARENT}
    if x not in columns:
        return [f"crown {x},{y} is outside the columns of its `{CROWN_PART}` part's pixels"]
    return []


def hat_problems(sprite: Sprite, deepglow: dict[str, tuple[int, int, int]]) -> list[str]:
    """A hat is one part, at most HAT_MOST, pivoted at the middle of its base, and drawn in
    HAT_COLOURS only."""
    problems: list[str] = []
    most_w, most_h = HAT_MOST
    if sprite.width > most_w or sprite.height > most_h:
        problems.append(
            f"size {sprite.width}x{sprite.height} is over {most_w}x{most_h}, the most a hat may be"
        )
    if len(sprite.parts) != 1:
        problems.append(f"{len(sprite.parts)} parts: a hat is one")
    base = (sprite.width // 2, sprite.height - 1)
    if sprite.pivot != base:
        problems.append(
            f"pivot {sprite.pivot[0]},{sprite.pivot[1]} is not the middle of its base, {base[0]},{base[1]}"
        )
    allowed = {deepglow[name] for name in HAT_COLOURS if name in deepglow}
    named = {rgb: name for name, rgb in deepglow.items()}
    wrong = sorted(
        {named.get(rgb, "?") for rgb in sprite.colours.values() if rgb not in allowed}
    )
    if wrong:
        problems.append(
            f"drawn in {', '.join(wrong)}: a hat is drawn in {', '.join(HAT_COLOURS)} only"
        )
    return problems


def pet_problems(
    sprite: Sprite, pet_id: str, deepglow: dict[str, tuple[int, int, int]]
) -> list[str]:
    """A pet's sheet, [pet_id]'s, is a `pet` drawn in black and its own tone only: `fill`, and
    `<id>`, `<id>_hot` and `<id>_dim`, each of which deepglow.txt lists."""
    problems: list[str] = []
    if sprite.category != PET_CATEGORY:
        problems.append(
            f"category `{sprite.category}` under {'/'.join(PETS_FOLDER)}/: "
            f"every sheet there is a `{PET_CATEGORY}`"
        )
    tone = [pet_id + suffix for suffix in PET_TONE]
    missing = [name for name in tone if name not in deepglow]
    if missing:
        problems.append(f"no {', '.join(missing)} in the Deepglow list: a pet's tone is its id's")
    allowed = {deepglow[name] for name in ["fill", *tone] if name in deepglow}
    named = {rgb: name for name, rgb in deepglow.items()}
    wrong = sorted(
        {named.get(rgb, "?") for rgb in sprite.colours.values() if rgb not in allowed}
    )
    if wrong:
        problems.append(
            f"drawn in {', '.join(wrong)}: a pet is drawn in fill and {', '.join(tone)} only"
        )
    return problems


def skin_problems(
    sprite: Sprite, own: Sprite, class_id: str, deepglow: dict[str, tuple[int, int, int]]
) -> list[str]:
    """A skin keeps its class's sheet [own]'s rig: its category, canvas, parts in their order,
    pivot, part pivots, crown and eyes (a blink shuts the class's eyes on it); and it is drawn in
    the colours [own] is and the class's tone, no other (a colourway turns those three)."""
    problems: list[str] = []
    if sprite.category != own.category:
        problems.append(f"category `{sprite.category}`, its class's is `{own.category}`")
    if (sprite.width, sprite.height) != (own.width, own.height):
        problems.append(
            f"canvas {sprite.width}x{sprite.height}, its class's is {own.width}x{own.height}"
        )
    names = [name for name, _ in sprite.parts]
    own_names = [name for name, _ in own.parts]
    if names != own_names:
        problems.append(f"parts {', '.join(names)}, its class's are {', '.join(own_names)}")
    if sprite.pivot != own.pivot:
        problems.append(
            f"pivot {sprite.pivot[0]},{sprite.pivot[1]}, its class's is {own.pivot[0]},{own.pivot[1]}"
        )
    for name in own_names:
        mine, theirs = sprite.part_pivots.get(name), own.part_pivots.get(name)
        if mine != theirs:
            problems.append(f"part `{name}`'s pivot {mine}, its class's is {theirs}")
    if sprite.crown != own.crown:
        shown = "none" if sprite.crown is None else f"{sprite.crown[0]},{sprite.crown[1]}"
        problems.append(f"crown {shown}, its class's is {own.crown}")
    if eye_pixels(sprite) != eye_pixels(own):
        problems.append(f"eyes {eye_pixels(sprite)}, its class's are {eye_pixels(own)}")
    allowed = set(own.colours.values())
    allowed |= {deepglow[name] for name in (class_id, f"{class_id}_hot", f"{class_id}_dim") if name in deepglow}
    named = {rgb: name for name, rgb in deepglow.items()}
    wrong = sorted({named.get(rgb, "?") for rgb in sprite.colours.values() if rgb not in allowed})
    if wrong:
        problems.append(
            f"drawn in {', '.join(wrong)}: a skin is drawn in its class's colours and tone only"
        )
    return problems


def font_problems(sprite: Sprite, deepglow: dict[str, tuple[int, int, int]]) -> list[str]:
    """A font sheet's glyphs may use only the font colour of [deepglow] (and transparency)."""
    white = deepglow.get(FONT_COLOUR_NAME)
    problems: list[str] = []
    for name, rows in sprite.parts:
        wrong = [
            (x, y)
            for y, row in enumerate(rows)
            for x, symbol in enumerate(row)
            if symbol != TRANSPARENT and sprite.colours[symbol] != white
        ]
        if wrong:
            shown = " ".join(f"{x},{y}" for x, y in wrong[:8])
            more = f" and {len(wrong) - 8} more" if len(wrong) > 8 else ""
            problems.append(
                f"part `{name}`: a font is drawn in `{FONT_COLOUR_NAME}` only, "
                f"these pixels are not: {shown}{more}"
            )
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
    """The baked JSON beside the sheet."""
    described = {
        "category": sprite.category,
        "width": sprite.width,
        "height": sprite.height,
        "pivot": list(sprite.pivot),
        "parts": [name for name, _ in sprite.parts],
    }
    if sprite.part_pivots:
        # Only when declared, so a sheet without part pivots bakes with no pivots field at all.
        described["part_pivots"] = {
            name: list(sprite.part_pivots[name]) for name, _ in sprite.parts if name in sprite.part_pivots
        }
    described["palette"] = sprite.palette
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


def bake_file(source: Path, deepglow: dict[str, tuple[int, int, int]] | None = None) -> None:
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

    def chunk(kind: bytes, data: bytes) -> bytes:
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    stride = width * 4
    scanlines = b"".join(b"\x00" + raw[y * stride : (y + 1) * stride] for y in range(height))
    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        PNG_SIGNATURE
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(scanlines, 9))
        + chunk(b"IEND", b"")
    )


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
    problems: list[str] = []
    sprites: dict[Path, Sprite] = {}
    deepglow: dict[str, tuple[int, int, int]] = {}
    try:
        deepglow = load_colour_list(deepglow_path)
    except ArtError as error:
        problems.append(str(error))

    for source in sorted(assets.rglob("*.px")):
        try:
            sprite = parse_px(source.read_text(encoding="utf-8"), deepglow)
        except ArtError as error:
            problems.append(f"{display(source)}: malformed: {error}")
            continue
        sprites[source] = sprite
        problems += [f"{display(source)}: {p}" for p in style_problems(sprite, deepglow)]
        if is_under(source, assets, HEROES_FOLDER) and sprite.crown is None:
            problems += [f"{display(source)}: {p}" for p in crown_problems(sprite)]
        if is_under(source, assets, HATS_FOLDER) and sprite.category != HAT_CATEGORY:
            problems.append(
                f"{display(source)}: category `{sprite.category}` under "
                f"{'/'.join(HATS_FOLDER)}/: every sheet there is a `{HAT_CATEGORY}`"
            )
        if is_under(source, assets, PETS_FOLDER):
            problems += [
                f"{display(source)}: {p}" for p in pet_problems(sprite, source.stem, deepglow)
            ]
        if is_under(source, assets, SKINS_FOLDER):
            problems += [
                f"{display(source)}: {p}"
                for p in skin_sheet_problems(sprite, assets, deepglow, source.stem)
            ]
        if not source.with_suffix(".png").exists():
            problems.append(f"{display(source)}: not baked: run `python tools/art.py bake`")
        description = source.with_suffix(".json")
        if not description.exists() or description.read_text(encoding="utf-8") != describe(sprite):
            problems.append(
                f"{display(description)}: missing or differs from its .px source: "
                "run `python tools/art.py bake`"
            )

    for image in sorted(assets.rglob("*.png")):
        problems += [f"{display(image)}: {p}" for p in png_problems(image, sprites, deepglow)]
    return problems


def skin_sheet_problems(
    sprite: Sprite, assets: Path, deepglow: dict[str, tuple[int, int, int]], skin_id: str = ""
) -> list[str]:
    """What is wrong with [sprite], skin [skin_id] under [assets]: no class named, another class
    than its cosmetic's (data/cosmetics/<id>.tres beside [assets], where that folder is), no
    sheet for its class, or the rig or colours of that sheet not kept ([skin_problems])."""
    if sprite.skin_of is None:
        return ["no `class = <id>`: a skin names the class whose sheet it redraws"]
    cosmetics = assets.parent / "data" / "cosmetics"
    if skin_id and cosmetics.is_dir():
        cosmetic = cosmetics / f"{skin_id}.tres"
        if not cosmetic.is_file():
            return [f"no cosmetic at {display(cosmetic)}: a skin is one row of data and one sheet"]
        named = re.search(
            r'^hero_class\s*=\s*&?"(\w*)"', cosmetic.read_text(encoding="utf-8"), re.MULTILINE
        )
        hero_class = named.group(1) if named else ""
        if hero_class != sprite.skin_of:
            return [f"class `{sprite.skin_of}`, but its cosmetic's hero_class is `{hero_class}`"]
    own_path = assets.joinpath("sprites", *HEROES_FOLDER, f"{sprite.skin_of}.px")
    try:
        own = parse_px(own_path.read_text(encoding="utf-8"), deepglow)
    except (OSError, ArtError):
        return [f"no sheet for class `{sprite.skin_of}` at {display(own_path)}"]
    return skin_problems(sprite, own, sprite.skin_of, deepglow)


def is_under(source: Path, assets: Path, folder: tuple[str, ...]) -> bool:
    """Whether [source] is in [folder] (its names, in order) of [assets]' sprites."""
    try:
        relative = source.resolve().relative_to(assets.resolve()).parts
    except ValueError:
        return False
    return relative[:1] == ("sprites",) and relative[1 : 1 + len(folder)] == folder


def png_problems(
    image: Path, sprites: dict[Path, Sprite], deepglow: dict[str, tuple[int, int, int]]
) -> list[str]:
    """What is wrong with one PNG: colours outside the Deepglow list, half transparency, and
    pixels that differ from baking its source."""
    source = image.with_suffix(".px")
    allowed = set(deepglow.values())
    try:
        width, height, raw = decode_png(image.read_bytes())
    except ArtError as error:
        return [f"unreadable PNG: {error}"]
    problems: list[str] = []
    off_palette: set[tuple[int, int, int]] = set()
    partial = 0
    for i in range(0, len(raw), 4):
        alpha = raw[i + 3]
        if alpha == 255:
            rgb = (raw[i], raw[i + 1], raw[i + 2])
            if rgb not in allowed:
                off_palette.add(rgb)
        elif alpha != 0:
            partial += 1
    if off_palette:
        shown = " ".join(f"#{r:02x}{g:02x}{b:02x}" for r, g, b in sorted(off_palette)[:8])
        problems.append(f"{len(off_palette)} colour(s) not in the {DEEPGLOW} list: {shown}")
    if partial:
        problems.append(f"{partial} pixel(s) are half transparent (alpha must be 0 or 255)")

    if not source.exists():
        problems.append("no .px source beside it: every PNG under assets/ is baked from one")
    elif source in sprites:
        expected = render(sprites[source])
        if (width, height, normalised(raw)) != expected:
            problems.append("differs from what baking its .px source gives: run `python tools/art.py bake`")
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
