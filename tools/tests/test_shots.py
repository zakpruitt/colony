"""devkit/shots.py: the command lines of `shot` and `clip`. The real ones are taken in runs/."""

from __future__ import annotations

import argparse
import unittest
from unittest import mock

import dev
from devkit import godot, shell, shots, steps
from tests.support import command


def told(*words: str) -> argparse.Namespace:
    return dev.build_parser().parse_args(words)


class WithoutGodot(unittest.TestCase):
    def setUp(self) -> None:
        patch = mock.patch.object(godot, "binary", return_value="godot")
        patch.start()
        self.addCleanup(patch.stop)

    def line(self, kind: str, *options: str) -> tuple[list[str], list[str]]:
        """What a `shot` or a `clip` tells the engine, and what it tells shot.gd."""
        made = shots.shot_command if kind == "shot" else shots.clip_command
        words = made(told(kind, *options), "out/x")
        at = words.index("--")
        return words[:at], words[at + 1 :]


class TheWindow(WithoutGodot):
    def test_the_room_the_ui_has_in_each_window(self) -> None:
        # As UiRoot.room_for works it out.
        for window, room in (
            ((1280, 720), (1280, 720)),
            ((1920, 1080), (960, 540)),
            ((2560, 1440), (1280, 720)),
            ((3840, 2160), (960, 540)),
            ((800, 450), (800, 450)),
            ((1600, 900), (1600, 900)),
            ((2560, 1080), (1280, 540)),
            ((3440, 1440), (1720, 720)),
            ((1000, 1000), (1000, 1000)),
        ):
            self.assertEqual(shots.ui_room_for(window), room, window)

    def test_both_commands_take_any_window_or_a_room(self) -> None:
        for kind in ("shot", "clip"):
            for options, size in (
                ([], "1280x720"),
                (["--ui-room=960x540"], "1920x1080"),
                (["--window=1600x900"], "1600x900"),
                (["--window=1000x1000"], "1000x1000"),
            ):
                engine, game = self.line(kind, *options, "--scene=res://a.tscn")
                self.assertIn(f"--window={size}", game, f"{kind} {options}")
                self.assertIn("--scene=res://a.tscn", game)
                self.assertIn("--window-default", game, "never as the player left it")
                self.assertIn("res://tools/godot/shot.gd", engine)
                self.assertNotIn("--headless", engine, "in a real window")
        self.assertIn("--crop=0,0,1600,900", self.line("clip", "--window=1600x900")[1], "all of it")

    def test_a_size_that_cannot_be_is_refused(self) -> None:
        for bad in ("--window=1600", "--window=big", "--window=639x360", "--window=640x359"):
            with self.assertRaises(shell.StepFailed, msg=bad):
                self.line("shot", bad)
        for bad in ("--ui-room=960", "--ui-room=960x", "--ui-room=big", "--ui-room=100x100"):
            with self.assertRaises(shell.StepFailed, msg=bad):
                self.line("shot", bad)
        for kind in ("shot", "clip"):
            for room in ("960x540", "1280x720"):
                both = command(kind, f"--ui-room={room}", "--window=1600x900")
                self.assertEqual(both[0], 2, "one or the other")


class Clip(WithoutGodot):
    def test_its_frames_are_a_count_of_game_time(self) -> None:
        self.assertEqual(shots.clip_frames(told("clip")), 120)
        self.assertEqual(shots.clip_frames(told("clip", "--seconds=2.5", "--fps=20")), 50)
        engine, game = self.line("clip", "--fps=20", "--start=1.5", "--seconds=2", "--crop=2,4,640,360")
        self.assertEqual(engine[engine.index("--fixed-fps") + 1], "20", "a frame is a step of it")
        for option in ("--fps=20", "--start=1.5", "--seconds=2.0", "--crop=2,4,640,360", "--out=out/x"):
            self.assertIn(option, game)
        for bad in ("--fps=0", "--seconds=0", "--start=-1", "--scale=0"):
            with self.assertRaises(shell.StepFailed, msg=bad):
                shots.clip_frames(told("clip", bad))

    def test_its_crop_is_inside_the_window_and_its_sides_are_even(self) -> None:
        window = (1280, 720)
        self.assertEqual(shots.clip_crop(None, window), (0, 0, 1280, 720))
        self.assertEqual(shots.clip_crop("10,20,300,200", window), (10, 20, 300, 200))
        for bad in ("10,20,300", "a,b,c,d", "1000,0,300,200", "0,600,300,200", "0,0,0,10"):
            with self.assertRaises(shell.StepFailed, msg=bad):
                shots.clip_crop(bad, window)
        self.assertEqual(shots.clip_size(told("clip", "--crop=0,0,300,200", "--scale=3")), (900, 600))
        with self.assertRaises(shell.StepFailed, msg="yuv420p halves each side"):
            shots.clip_size(told("clip", "--crop=0,0,301,200"))

    def test_ffmpeg_makes_the_video_and_its_poster(self) -> None:
        args = told("clip", "--fps=20", "--scale=2", "--crop=0,0,320,180")
        video, poster = shots.ffmpeg_commands(args, "ffmpeg", "in/f", "out/clip")
        self.assertEqual((video[-1], poster[-1]), ("out/clip.mp4", "out/clip.png"))

        def value(words: list[str], option: str) -> str:
            return words[words.index(option) + 1]

        for words in (video, poster):
            self.assertEqual(words[0], "ffmpeg")
            self.assertEqual(value(words, "-i"), "in/f_%05d.png", "the frames, in order")
            self.assertEqual(value(words, "-framerate"), "20")
            self.assertEqual(value(words, "-vf"), "scale=iw*2:ih*2:flags=neighbor", "whole pixels")
        self.assertEqual(value(video, "-c:v"), "libx264")
        self.assertEqual(value(video, "-pix_fmt"), "yuv420p")
        self.assertIn("-an", video, "no sound")
        self.assertEqual(value(poster, "-frames:v"), "1", "the first frame")

    def test_with_no_ffmpeg_it_says_so_and_runs_nothing(self) -> None:
        with (
            mock.patch.object(shots.shutil, "which", return_value=None),
            mock.patch.object(shell, "run", side_effect=AssertionError("nothing is run")),
        ):
            code, text = command("clip", "--name=no_ffmpeg")
        self.assertEqual(code, 1)
        self.assertIn("ffmpeg", text)
        self.assertIn("PATH", text)

    def test_it_is_no_part_of_check(self) -> None:
        self.assertFalse({"clip", "shot"} & set(steps.STEPS))
