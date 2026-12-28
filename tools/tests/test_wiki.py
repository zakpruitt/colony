"""docs/wiki/ and tools/wiki_media.py: the pages' pictures and clips, and the one tool that retakes
them. Nothing is recorded here: a real clip is in runs/."""

from __future__ import annotations

import argparse
import contextlib
import io
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import dev
import wiki_media
from devkit import shell, shots
from tests.support import png_size

WIKI = wiki_media.WIKI
PAGES = {page.name: page.read_text(encoding="utf-8") for page in sorted(WIKI.glob("*.html"))}
EVERY = wiki_media.media()
CLIPS = [item for item in EVERY if not item.still]
# The most all of docs/wiki/ may weigh: it is fetched with the repository.
WIKI_BYTES = 16 * 1024 * 1024
VIDEO = re.compile(r"<video\b([^>]*)>(.*?)</video>", re.S)
# What the game does not have, as a page would say it: a class, two roles, a pull on the monsters, a
# clock on a fight, and a swap that is not of one role.
GONE = (
    "rangers?",
    "strikers?",
    "casters?",
    "taunt(?:s|ed|ing)?",
    "time limits?",
    "out of time",
    "swap (?:in|out)",
    "for any of the four",
)


def clip_args(item: wiki_media.Media) -> argparse.Namespace:
    options = wiki_media.clip_options(item, "res://x.tscn")
    return dev.build_parser().parse_args(["clip", *options])


def mp4_seconds(path: Path) -> float:
    """A video's length, read from its movie header (the `mvhd` box)."""
    data = path.read_bytes()
    at = data.index(b"mvhd") + 4
    wide = data[at] == 1
    scale_at, bytes_long = (at + 20, 8) if wide else (at + 12, 4)
    scale = int.from_bytes(data[scale_at : scale_at + 4], "big")
    length = int.from_bytes(data[scale_at + 4 : scale_at + 4 + bytes_long], "big")
    return length / scale


def media_of(text: str) -> set[str]:
    """A page's pictures and clips of the game: every file an <img>, a <video>'s poster or a
    <source> names, but for the sprites' copies."""
    files = set(re.findall(r'<(?:img|source)\b[^>]*?\bsrc="([^"]+)"', text))
    files |= set(re.findall(r'<video\b[^>]*?\bposter="([^"]+)"', text))
    return {file for file in files if not file.startswith("sprites/")}


def words_of(text: str) -> str:
    """A page as it is read: no tags, and each run of space one space."""
    return " ".join(re.sub(r"<[^>]+>", " ", text).split())


def gone_words(text: str) -> list[str]:
    """Each of GONE a page holds, in what is read, in its pictures' words and in its files' names,
    by whole words: "strangers" holds none."""
    held = f"{words_of(text)} {' '.join(text.split())}"
    found = re.findall(rf"(?<![a-z])(?:{'|'.join(GONE)})(?![a-z])", held, re.IGNORECASE)
    return sorted({word.lower() for word in found})


class TheMedia(unittest.TestCase):
    def test_the_pages_the_tool_and_the_folder_hold_the_same_files(self) -> None:
        listed = [file for item in EVERY for file in item.files()]
        self.assertEqual(len(listed), len(set(listed)), "each has a file of its own")
        used = set().union(*(media_of(text) for text in PAGES.values()))
        kept = {
            path.relative_to(WIKI).as_posix()
            for folder in ("images", "clips")
            for path in (WIKI / folder).iterdir()
        }
        self.assertEqual(used, set(listed), "what the pages use is what the tool makes")
        self.assertEqual(kept, set(listed), "and what is in the wiki's folder")

    def test_each_is_a_clip_of_a_scene_of_the_game(self) -> None:
        self.assertTrue((shell.ROOT / wiki_media.DIRECTOR.removeprefix("res://")).exists())
        for item in EVERY:
            args = clip_args(item)
            frames = 1 if item.still else round(item.seconds * wiki_media.FPS)
            self.assertEqual(shots.clip_frames(args), frames, item.name)
            scene = wiki_media.scene_text(item)
            self.assertIn(wiki_media.DIRECTOR, scene, item.name)
            self.assertIn(f'kind = &"{item.kind}"', scene, item.name)
            size = (1280, 720) if item.still else shots.clip_size(args)
            self.assertEqual(shots.clip_size(args), size, f"{item.name}: the whole window")
            self.assertEqual(png_size(WIKI / item.files()[-1]), size, f"{item.name}: as saved")

    def test_each_clip_is_short_and_small(self) -> None:
        self.assertGreater(len(CLIPS), 60)
        for item in CLIPS:
            path = WIKI / item.files()[0]
            self.assertLessEqual(path.stat().st_size, wiki_media.CLIP_BYTES, item.name)
            seconds = mp4_seconds(path)
            self.assertGreaterEqual(seconds, wiki_media.CLIP_SECONDS[0], item.name)
            self.assertLessEqual(seconds, wiki_media.CLIP_SECONDS[1], item.name)
            self.assertAlmostEqual(seconds, item.seconds, delta=0.05, msg=f"{item.name}: as listed")
        weighs = sum(path.stat().st_size for path in WIKI.rglob("*") if path.is_file())
        self.assertLessEqual(weighs, WIKI_BYTES, "all of docs/wiki/")


class TheTool(unittest.TestCase):
    def run_it(self, *options: str) -> tuple[int, str]:
        said = io.StringIO()
        with (
            mock.patch.object(sys, "argv", ["wiki_media.py", *options]),
            contextlib.redirect_stdout(said),
        ):
            return wiki_media.main(), said.getvalue()

    def test_it_lists_the_files_and_refuses_a_name_it_does_not_know(self) -> None:
        self.assertEqual(self.run_it("--list")[1].split(), [f for item in EVERY for f in item.files()])
        self.assertEqual(self.run_it("--only=no_such")[0], 1)

    def test_402_it_takes_the_classes_in_play(self) -> None:
        starters = ["knight", "rogue", "bard", "cleric"]
        chances = {**{name: "" for name in starters}, "found": "0.05", "to_come": "0.0"}
        with tempfile.TemporaryDirectory() as folder:
            heroes = Path(folder) / "data" / "heroes"
            heroes.mkdir(parents=True)
            for name, chance in chances.items():
                lines = [f'id = &"{name}"', f'abilities = Array[StringName]([&"{name}_blow"])']
                lines += [f"artifact_chance = {chance}"] if chance else []
                (heroes / f"{name}.tres").write_text("\n".join(lines) + "\n", encoding="utf-8")
            with mock.patch.object(wiki_media, "ROOT", Path(folder)):
                classes = wiki_media.hero_classes()
        self.assertEqual(list(classes), [*starters, "found"], "not one that no cache holds")
        self.assertEqual(classes["found"], ["found_blow"])

    def test_the_technical_page_says_how(self) -> None:
        for said in (
            "Retaking the wiki's pictures and clips",
            "tools/wiki_media.py",
            "--only=",
            "--list",
            "dev.py clip",
            "ffmpeg",
        ):
            self.assertIn(said, PAGES["technical.html"])


class ThePages(unittest.TestCase):
    def test_397_what_left_the_game_is_on_no_page(self) -> None:
        for said in ("the Ranger", "time <em>limit</em>", "ran out\nof time", "heroes/ranger.png"):
            self.assertEqual(len(gone_words(said)), 1, said)
        self.assertEqual(gone_words("strangers, broadcasters and the striking hero"), [])
        for page, text in PAGES.items():
            self.assertEqual(gone_words(text), [], page)

    def test_397_a_new_game_starts_with_the_games_own_four(self) -> None:
        party = (shell.ROOT / "sim" / "party" / "party.gd").read_text(encoding="utf-8")
        listed = re.search(r"STARTING_CLASSES: Array\[StringName\] = \[([^\]]*)\]", party)[1]
        first = set(re.findall(r'&"(\w+)"', listed))
        self.assertEqual(len(first), 4)
        page = PAGES["heroes.html"]
        for hero in wiki_media.hero_classes():
            row = re.search(rf'<tr><td><a href="#{hero}">.*?</tr>', page)[0]
            self.assertEqual(row.endswith("<td>start</td></tr>"), hero in first, row)
            part = page.partition(f'<span id="{hero}"></span>')[2].partition('<span id="')[0]
            self.assertEqual("A new game starts with one" in part, hero in first, hero)

    def test_397_the_front_page_counts_what_the_data_holds(self) -> None:
        said = words_of(PAGES["index.html"].partition("What the game holds today")[2])
        data = shell.ROOT / "data"
        held = {folder.name: len(list(folder.glob("*.tres"))) for folder in data.iterdir()}
        classes = wiki_media.hero_classes()
        shelves = [wiki_media.data_value(u, "shelf") for u in (data / "upgrades").glob("*.tres")]
        guardians = len(wiki_media.areas())
        for words in (
            f"{len(classes)} hero classes",
            f"{sum(map(len, classes.values()))} abilities",
            f"{held['areas']} areas with {held['monsters'] - guardians} kinds of monster"
            f" and {guardians} guardians",
            f"{held['resources']} resources",
            f"{len(shelves) - shelves.count('1')} camp upgrades",
            f"{shelves.count('1')} of the Colony's",
            f"{held['cosmetics']} looks",
            f"{held['pets']} pets",
            f"{held['microskills']} microskills",
            f"{held['quests']} kinds of quest",
            f"{held['gates']} kinds of gate",
        ):
            self.assertRegex(said, rf"\b{re.escape(words)}\b")

    def test_397_every_sprite_is_the_games_sheet_drawn_whole(self) -> None:
        folder = WIKI / "sprites"
        copies = {path.relative_to(WIKI).as_posix(): path for path in folder.rglob("*.png")}
        for name, copy in copies.items():
            sheet = shell.ROOT / "assets" / name
            if sheet.exists():
                same = copy.read_bytes() == sheet.read_bytes()
                self.assertTrue(same, f"copy assets/{name} over docs/wiki/{name}, which is older")
        sizes = {name: png_size(copy) for name, copy in copies.items()}
        for page, text in PAGES.items():
            for style in re.findall(r'<span class="spr\b[^>]*? style="([^"]*)"', text):
                sheets = re.findall(r"url\(([^)]+)\)", style)
                drawn = re.findall(r"(\d+)px (\d+)px", style.partition("background-size:")[2])
                self.assertEqual(len(drawn), len(sheets), f"{page}: a size for each sheet: {style}")
                for name, size in zip(sheets, drawn):
                    times = int(size[0]) // sizes[name][0]
                    whole = tuple(f"{times * side}" for side in sizes[name])
                    self.assertEqual(size, whole, f"{page} stretches {name}")

    def test_each_class_strikes_and_plays_each_ability(self) -> None:
        shown = media_of(PAGES["heroes.html"])
        classes = wiki_media.hero_classes()
        parts = re.findall(r'<span id="(\w+)"></span>\n<h3>', PAGES["heroes.html"])
        self.assertEqual(sorted(parts), sorted(classes), "a part of the page for each, and no other")
        for hero, abilities in classes.items():
            self.assertEqual(len(abilities), 4, hero)
            for name in ("strike", *abilities):
                self.assertIn(f"clips/{hero}_{name}.mp4", shown)

    def test_each_monster_is_under_its_area(self) -> None:
        areas = wiki_media.areas()
        data = (shell.ROOT / "data" / "monsters").glob("*.tres")
        self.assertEqual({m for held in areas.values() for m in held}, {path.stem for path in data})
        page = PAGES["monsters.html"]
        last = -1
        for area, monsters in areas.items():
            heading = page.find(f'id="clips-{area}"')
            self.assertGreater(heading, last, f"{area}: a heading, in the areas' order")
            for monster in monsters:
                at = page.find(f"clips/monster_{monster}.mp4")
                self.assertGreater(at, heading, f"{monster}: under {area}")
                last = max(last, at)

    def test_the_moments_are_on_their_pages(self) -> None:
        for page, names in {
            "index.html": ["fight"],
            "combat.html": ["crit", "tinker_scan_beam", "guardian_arrival", "guardian_death"],
            "loop.html": ["climb", "rest", "wipe", "quest"],
            "camp.html": ["upgrade", "recruit"],
            "levels.html": ["level_up", "talent"],
        }.items():
            shown = media_of(PAGES[page])
            for name in names:
                self.assertIn(f"clips/{name}.mp4", shown, page)
        look = PAGES["index.html"].partition('id="look"')[2]
        self.assertLess(look.index("clips/fight.mp4"), look.index("<img"), "it leads with the clip")
        self.assertIn('width="1280" height="720"', VIDEO.search(look)[1], "at full size")

    def test_a_clip_is_a_quiet_looping_video_with_its_poster(self) -> None:
        found = [(page, *video) for page, text in PAGES.items() for video in VIDEO.findall(text)]
        self.assertGreater(len(found), 60)
        for page, attributes, inside in found:
            source = re.search(r'<source src="(clips/\w+)\.mp4" type="video/mp4">', inside)
            self.assertIsNotNone(source, f"{page}: {inside}")
            clip = source[1]
            words = attributes.split()
            # With no script, or reduced motion, which the script leaves alone, it has controls.
            for word in ("muted", "loop", "playsinline", 'preload="none"', "controls"):
                self.assertIn(word, words, f"{page}: {clip}")
            self.assertIn(f'poster="{clip}.png"', words, page)
            width, height = png_size(WIKI / f"{clip}.png")
            self.assertIn(f'width="{width}" height="{height}"', attributes, clip)
            self.assertEqual(PAGES[page].count('<script src="wiki.js" defer></script>'), 1, page)

    def test_one_small_script_plays_a_clip_only_while_it_is_seen(self) -> None:
        self.assertEqual([path.name for path in WIKI.glob("*.js")], ["wiki.js"])
        script = (WIKI / "wiki.js").read_text(encoding="utf-8")
        self.assertLess(len(script), 2500, "small")
        for said in ("IntersectionObserver", ".play()", ".pause()", "prefers-reduced-motion"):
            self.assertIn(said, script)
        for page, text in PAGES.items():
            self.assertNotIn("autoplay", text, f"{page}: nothing plays by itself")

    def test_the_pixels_stay_sharp(self) -> None:
        css = (WIKI / "wiki.css").read_text(encoding="utf-8")
        self.assertRegex(css, r"figure\.clip video \{[^}]*image-rendering: pixelated")
