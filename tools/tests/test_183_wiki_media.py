"""Acceptance tests for spec 183 (the wiki shows the game moving): the `clip` command (R1), the
clips' sizes (R7), how a page holds them (R8) and the one script that retakes them (R9), with
the lists R3 to R6 are checked by.

Nothing here starts Godot or ffmpeg: the command lines are built and read. A real clip is taken
in tools/tests/godot/test_183_real_clip.py. R2 (a showcase without its caption) is a GUT test,
tests/acceptance/test_183_the_wiki_shows_the_game_moving.gd.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import contextlib
import io
import re
import sys
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent.parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))

import dev  # noqa: E402
import wiki_media  # noqa: E402

WIKI = ROOT / "docs" / "wiki"
# The pages spec 183 keeps (the roadmap is not its business).
PAGES = sorted(page for page in WIKI.glob("*.html") if page.name != "roadmap.html")
# What `docs/wiki/` weighed on dev before this spec, and how much it may have grown by.
WIKI_BYTES_BEFORE = 1_062_363
WIKI_GROWTH = 15 * 1024 * 1024
VIDEO = re.compile(r"<video\b([^>]*)>(.*?)</video>", re.S)


def clip_args(*options: str):
    return dev.build_parser().parse_args(["clip", *options])


def mp4_seconds(path: Path) -> float:
    """A video's length, read from its movie header (the `mvhd` box)."""
    data = path.read_bytes()
    at = data.index(b"mvhd") + 4
    if data[at] == 1:
        scale = int.from_bytes(data[at + 20 : at + 24], "big")
        length = int.from_bytes(data[at + 24 : at + 32], "big")
    else:
        scale = int.from_bytes(data[at + 12 : at + 16], "big")
        length = int.from_bytes(data[at + 16 : at + 20], "big")
    return length / scale


def png_size(path: Path) -> tuple[int, int]:
    header = path.read_bytes()[:24]
    return int.from_bytes(header[16:20], "big"), int.from_bytes(header[20:24], "big")


def page_media() -> dict[str, set[str]]:
    """Each page's pictures and clips of the game: every file an <img>, a <video>'s poster or a
    <source> names, but for the sprites' copies."""
    found: dict[str, set[str]] = {}
    for page in PAGES:
        text = page.read_text(encoding="utf-8")
        files = set(re.findall(r'<(?:img|source)\b[^>]*?\bsrc="([^"]+)"', text))
        files |= set(re.findall(r'<video\b[^>]*?\bposter="([^"]+)"', text))
        found[page.name] = {file for file in files if not file.startswith("sprites/")}
    return found


class R1ClipCommand(unittest.TestCase):
    def command(self, *options: str) -> list[str]:
        try:
            return dev.clip_command(clip_args(*options), "out/f")
        except dev.StepFailed as failure:  # no Godot on this machine: the test cannot say
            self.skipTest(str(failure))

    def test_r1_its_arguments(self) -> None:
        args = clip_args()
        self.assertEqual(
            (args.name, args.scene, args.seconds, args.fps, args.start, args.crop, args.scale),
            ("clip", None, 4.0, 30, 0.0, None, 1),
        )
        self.assertEqual(args.ui_room, "1280x720")
        args = clip_args(
            "--name=a",
            "--scene=res://x.tscn",
            "--seconds=2.5",
            "--fps=20",
            "--start=1.5",
            "--crop=2,4,640,360",
            "--scale=2",
            "--ui-room=960x540",
        )
        self.assertEqual(
            (args.name, args.scene, args.seconds, args.fps, args.start, args.crop, args.scale),
            ("a", "res://x.tscn", 2.5, 20, 1.5, "2,4,640,360", 2),
        )
        self.assertEqual(args.ui_room, "960x540")

    def test_r1_the_frames_are_a_count_of_game_time_not_of_the_clock(self) -> None:
        self.assertEqual(dev.clip_frames(clip_args()), 120)
        self.assertEqual(dev.clip_frames(clip_args("--seconds=2.5", "--fps=20")), 50)
        command = self.command("--fps=20")
        engine = command[: command.index("--")]
        self.assertEqual(engine[engine.index("--fixed-fps") + 1], "20", "a frame is a step of game time")
        self.assertIn("--fps=20", command[command.index("--") :])
        for bad in (["--fps=0"], ["--seconds=0"], ["--start=-1"], ["--scale=0"]):
            with self.assertRaises(dev.StepFailed, msg=str(bad)):
                dev.clip_frames(clip_args(*bad))

    def test_r1_it_runs_a_scene_as_shot_does(self) -> None:
        for options in ([], ["--ui-room=960x540"], ["--scene=res://game/dev/showcase.tscn"]):
            command = self.command(*options)
            told = command[command.index("--") + 1 :]
            shot = dev.shot_command(dev.build_parser().parse_args(["shot", *options]), "out/f")
            self.assertIn("--window-default", told, f"{options}: the window as the project opens it")
            self.assertIn("res://tools/godot/shot.gd", command, f"{options}: the script a shot runs")
            self.assertNotIn("--headless", command, f"{options}: in a real window")
            for option in shot[shot.index("--") + 1 :]:
                if option.startswith(("--scene=", "--window=")):
                    self.assertIn(option, told, f"{options}: as a shot is told")
        told = self.command("--start=1.5", "--seconds=2", "--crop=2,4,640,360")
        for option in ("--start=1.5", "--seconds=2.0", "--crop=2,4,640,360", "--out=out/f"):
            self.assertIn(option, told)
        self.assertIn("--crop=0,0,1920,1080", self.command("--ui-room=960x540"), "the whole window")

    def test_r1_the_crop_is_inside_the_window_and_the_sides_even(self) -> None:
        self.assertEqual(dev.clip_crop(None, (1280, 720)), (0, 0, 1280, 720))
        self.assertEqual(dev.clip_crop("10,20,300,200", (1280, 720)), (10, 20, 300, 200))
        for bad in ("10,20,300", "a,b,c,d", "1000,0,300,200", "0,600,300,200", "0,0,0,10"):
            with self.assertRaises(dev.StepFailed, msg=bad):
                dev.clip_crop(bad, (1280, 720))
        self.assertEqual(dev.clip_size(clip_args("--crop=0,0,300,200", "--scale=3")), (900, 600))
        with self.assertRaises(dev.StepFailed, msg="yuv420p halves each side"):
            dev.clip_size(clip_args("--crop=0,0,301,200"))

    def test_r1_the_ffmpeg_command_line(self) -> None:
        args = clip_args("--fps=20", "--scale=2", "--crop=0,0,320,180")
        video, poster = dev.ffmpeg_commands(args, "ffmpeg", "in/f", "out/clip")
        self.assertEqual(video[0], "ffmpeg")
        self.assertEqual(video[-1], "out/clip.mp4")
        self.assertEqual(poster[-1], "out/clip.png")
        for command in (video, poster):
            self.assertEqual(command[command.index("-i") + 1], "in/f_%05d.png", "the frames, in order")
            self.assertEqual(command[command.index("-framerate") + 1], "20")
            scaled = command[command.index("-vf") + 1]
            self.assertEqual(scaled, "scale=iw*2:ih*2:flags=neighbor", "whole pixels, kept sharp")
        self.assertEqual(video[video.index("-c:v") + 1], "libx264", "H.264")
        self.assertEqual(video[video.index("-pix_fmt") + 1], "yuv420p")
        self.assertIn("-an", video, "no sound")
        self.assertEqual(poster[poster.index("-frames:v") + 1], "1", "the poster is the first frame")

    def test_r1_with_no_ffmpeg_it_says_so_and_fails(self) -> None:
        said = io.StringIO()
        with (
            mock.patch.object(dev.shutil, "which", return_value=None),
            mock.patch.object(dev, "run", side_effect=AssertionError("nothing is run")),
            contextlib.redirect_stdout(said),
        ):
            code = dev.command_clip(clip_args("--name=test_183_no_ffmpeg"))
        self.assertNotEqual(code, 0)
        self.assertIn("ffmpeg", said.getvalue())
        self.assertIn("PATH", said.getvalue())

    def test_r1_it_is_not_part_of_check_and_claude_md_lists_it(self) -> None:
        self.assertNotIn("clip", dev.STEPS)
        table = (ROOT / "CLAUDE.md").read_text(encoding="utf-8")
        rows = [line for line in table.splitlines() if line.startswith("|") and "dev.py clip" in line]
        self.assertEqual(len(rows), 1, "one row of the command table")
        for option in ("--name", "--scene", "--seconds", "--fps", "--start", "--crop", "--scale", "--ui-room"):
            self.assertIn(option, rows[0])


class R9WikiMedia(unittest.TestCase):
    def test_r9_the_list_names_every_picture_and_clip_the_pages_use(self) -> None:
        listed = {file for item in wiki_media.media() for file in item.files()}
        used = set().union(*page_media().values())
        self.assertEqual(sorted(used - listed), [], "a page uses a file the script does not make")
        self.assertEqual(sorted(listed - used), [], "the script makes a file no page uses")

    def test_r3_no_picture_or_clip_is_left_that_no_page_uses(self) -> None:
        listed = {file for item in wiki_media.media() for file in item.files()}
        kept = {
            path.relative_to(WIKI).as_posix()
            for folder in ("images", "clips")
            for path in (WIKI / folder).iterdir()
        }
        self.assertEqual(sorted(kept - listed), [], "a file in the wiki that nothing retakes")
        self.assertEqual(sorted(listed - kept), [], "a listed file that is not there")

    def test_r9_list_prints_the_files_and_only_names_one(self) -> None:
        said = io.StringIO()
        with mock.patch.object(sys, "argv", ["wiki_media.py", "--list"]), contextlib.redirect_stdout(said):
            self.assertEqual(wiki_media.main(), 0)
        listed = [file for item in wiki_media.media() for file in item.files()]
        self.assertEqual(said.getvalue().split(), listed)
        self.assertEqual(len(listed), len(set(listed)), "each has a file of its own")
        with mock.patch.object(sys, "argv", ["wiki_media.py", "--only=no_such"]), contextlib.redirect_stdout(said):
            self.assertNotEqual(wiki_media.main(), 0)

    def test_r9_each_is_recorded_by_the_clip_command_from_a_scene_of_the_game(self) -> None:
        for item in wiki_media.media():
            options = wiki_media.clip_options(item, "res://x.tscn")
            args = clip_args(*options)
            frames = dev.clip_frames(args)
            if item.still:
                self.assertEqual(frames, 1, f"{item.name}: a picture is one frame")
                self.assertEqual(dev.clip_size(args), (1280, 720), f"{item.name}: the whole window")
            else:
                self.assertEqual(frames, round(item.seconds * wiki_media.FPS), item.name)
            scene = wiki_media.scene_text(item)
            self.assertIn(wiki_media.DIRECTOR, scene, item.name)
            self.assertIn(f'kind = &"{item.kind}"', scene, item.name)
        self.assertTrue((ROOT / "tools" / "godot" / "wiki_scene.gd").exists())

    def test_r9_the_technical_page_says_how(self) -> None:
        page = (WIKI / "technical.html").read_text(encoding="utf-8")
        self.assertIn("Retaking the wiki's pictures and clips", page)
        for said in ("tools/wiki_media.py", "--only=", "--list", "dev.py clip", "ffmpeg"):
            self.assertIn(said, page)

    def test_r3_every_picture_is_the_whole_window(self) -> None:
        stills = [item for item in wiki_media.media() if item.still]
        self.assertGreater(len(stills), 0)
        for item in stills:
            self.assertEqual(png_size(WIKI / item.files()[0]), (1280, 720), item.name)

    def test_r4_each_class_has_a_clip_of_it_striking_and_of_each_ability(self) -> None:
        used = page_media()["heroes.html"]
        classes = wiki_media.hero_classes()
        self.assertEqual(len(classes), 8)
        for hero, abilities in classes.items():
            self.assertEqual(len(abilities), 4, hero)
            for name in (f"{hero}_strike", *(f"{hero}_{ability}" for ability in abilities)):
                self.assertIn(f"clips/{name}.mp4", used, "heroes.html shows it")

    def test_r5_each_monster_and_guardian_has_a_clip_under_its_area(self) -> None:
        page = (WIKI / "monsters.html").read_text(encoding="utf-8")
        every = {path.stem for path in (ROOT / "data" / "monsters").glob("*.tres")}
        areas = wiki_media.areas()
        self.assertEqual({monster for monsters in areas.values() for monster in monsters}, every)
        last = -1
        for area, monsters in areas.items():
            heading = page.find(f'id="clips-{area}"')
            self.assertGreater(heading, last, f"{area}: its clips have a heading, in the areas' order")
            for monster in monsters:
                at = page.find(f"clips/monster_{monster}.mp4")
                self.assertGreater(at, heading, f"{monster}: under {area}")
                last = max(last, at)

    def test_r6_the_moments_are_on_their_pages(self) -> None:
        used = page_media()
        wanted = {
            "index.html": ["fight"],
            "combat.html": ["crit", "tinker_scan_beam", "guardian_arrival", "guardian_death"],
            "loop.html": ["climb", "rest", "wipe", "quest"],
            "camp.html": ["upgrade", "recruit"],
            "levels.html": ["level_up", "talent"],
        }
        for page, names in wanted.items():
            for name in names:
                self.assertIn(f"clips/{name}.mp4", used[page], f"{page} shows {name}")
        index = (WIKI / "index.html").read_text(encoding="utf-8")
        look = index[index.index('id="look"') :]
        self.assertLess(look.index("clips/fight.mp4"), look.index("<img"), "How it looks leads with it")
        self.assertIn('width="1280" height="720"', VIDEO.search(look).group(1), "at full size")


class R7ClipSizes(unittest.TestCase):
    def test_r7_each_clip_is_short_and_small(self) -> None:
        clips = [item for item in wiki_media.media() if not item.still]
        self.assertGreater(len(clips), 60)
        for item in clips:
            path = WIKI / item.files()[0]
            self.assertLessEqual(path.stat().st_size, 400 * 1024, f"{item.name}: at most 400 KB")
            seconds = mp4_seconds(path)
            self.assertGreaterEqual(seconds, 2.0, f"{item.name}: at least 2 seconds")
            self.assertLessEqual(seconds, 8.0, f"{item.name}: at most 8 seconds")
            self.assertAlmostEqual(seconds, item.seconds, delta=0.05, msg=f"{item.name}: as listed")
            self.assertEqual(png_size(WIKI / item.files()[1]), dev.clip_size(clip_args(
                *wiki_media.clip_options(item, "res://x.tscn"))), f"{item.name}: its poster's size")

    def test_r7_the_wiki_grew_by_no_more_than_15_mb(self) -> None:
        now = sum(path.stat().st_size for path in WIKI.rglob("*") if path.is_file())
        self.assertLessEqual(now - WIKI_BYTES_BEFORE, WIKI_GROWTH, f"docs/wiki holds {now} bytes")


class R8ThePage(unittest.TestCase):
    def test_r8_a_clip_is_a_quiet_looping_video_with_its_poster(self) -> None:
        count = 0
        for page in PAGES:
            text = page.read_text(encoding="utf-8")
            for attributes, inside in VIDEO.findall(text):
                count += 1
                source = re.search(r'<source src="(clips/\w+)\.mp4" type="video/mp4">', inside)
                self.assertIsNotNone(source, f"{page.name}: {inside}")
                for word in ("muted", "loop", "playsinline", 'preload="none"'):
                    self.assertRegex(attributes, rf"(^|\s){re.escape(word)}(\s|$)", f"{page.name}: {source.group(1)}")
                self.assertIn(f'poster="{source.group(1)}.png"', attributes, page.name)
                # With no script (or reduced motion, which the script leaves alone) it can be played.
                self.assertRegex(attributes, r"(^|\s)controls(\s|$)", f"{page.name}: {source.group(1)}")
                size = png_size(WIKI / f"{source.group(1)}.png")
                self.assertIn(f'width="{size[0]}" height="{size[1]}"', attributes, source.group(1))
            if VIDEO.search(text):
                self.assertEqual(text.count('<script src="wiki.js" defer></script>'), 1, page.name)
        self.assertGreater(count, 60)

    def test_r8_one_small_script_plays_a_clip_only_while_it_is_seen(self) -> None:
        scripts = sorted(path.name for path in WIKI.glob("*.js"))
        self.assertEqual(scripts, ["wiki.js"], "one script")
        script = (WIKI / "wiki.js").read_text(encoding="utf-8")
        self.assertLess(len(script), 2500, "small")
        for said in ("IntersectionObserver", ".play()", ".pause()", "prefers-reduced-motion"):
            self.assertIn(said, script)
        for page in PAGES:
            self.assertNotIn("autoplay", page.read_text(encoding="utf-8"), f"{page.name}: nothing plays by itself")

    def test_r8_the_pixels_stay_sharp(self) -> None:
        css = (WIKI / "wiki.css").read_text(encoding="utf-8")
        rule = re.search(r"figure\.clip video \{([^}]*)\}", css)
        self.assertIsNotNone(rule)
        self.assertIn("image-rendering: pixelated", rule.group(1))


if __name__ == "__main__":
    unittest.main()
