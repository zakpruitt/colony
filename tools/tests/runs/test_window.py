"""`dev.py shot` and `clip` for real: their pictures and the video are read back. They open a window,
so they are skipped where there is no display, as on CI."""

from __future__ import annotations

import os
import shutil
import sys
import unittest
from pathlib import Path

from devkit import shots
from tests.runs.playing import dev
from tests.support import png_size

# True where Godot can open a real window.
HAS_DISPLAY = sys.platform in ("win32", "darwin") or bool(
    os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")
)


@unittest.skipUnless(HAS_DISPLAY, "a real window needs a display")
class TheWindow(unittest.TestCase):
    def take(self, kind: str, *options: str) -> tuple[str, Path]:
        """What the command says and the files it saves, named as this without their endings."""
        saved = shots.FOLDER / f"test_{kind}_{os.getpid()}"
        for ending in (".png", ".mp4"):
            self.addCleanup(saved.with_suffix(ending).unlink, missing_ok=True)
        done = dev(kind, f"--name={saved.name}", "--seconds=1", *options, timeout=300)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        return done.stdout, saved

    def test_a_shot_is_the_whole_window_of_any_size(self) -> None:
        for options, size in (
            ([], (1280, 720)),
            (["--ui-room=960x540"], (1920, 1080)),
            (["--window=1600x900"], (1600, 900)),
        ):
            _, saved = self.take("shot", *options)
            self.assertEqual(png_size(saved.with_suffix(".png")), size, options)

    @unittest.skipUnless(shutil.which("ffmpeg"), "a clip needs ffmpeg")
    def test_a_clip_is_a_second_of_the_game_cropped_and_enlarged(self) -> None:
        said, saved = self.take("clip", "--fps=10", "--start=0.5", "--crop=320,180,160,90", "--scale=2")
        self.assertIn("10 frames", said, "whatever the clock did")
        self.assertEqual(png_size(saved.with_suffix(".png")), (320, 180), "each pixel twice")
        video = saved.with_suffix(".mp4").read_bytes()
        self.assertIn(b"avc1", video, "H.264")
        self.assertNotIn(b"mp4a", video, "no sound")
        self.assertFalse(Path(f"{saved}_frames").exists(), "the frames are cleared away")
