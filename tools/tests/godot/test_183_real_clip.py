"""Acceptance test for spec 183 (the wiki shows the game moving), requirement R1: a real clip.

Records a second of the main scene and reads the video and its poster back. A clip needs a
display (it opens a window) and ffmpeg, so it is skipped where either is missing, as on CI. The
command lines are checked without Godot in tools/tests/test_183_wiki_media.py.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[2]
ROOT = TOOLS.parent
SHOTS = ROOT / ".shots"


def has_display() -> bool:
    """True where Godot can open a real window."""
    if sys.platform in ("win32", "darwin"):
        return True
    return bool(os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY"))


@unittest.skipUnless(has_display(), "a real clip needs a display")
@unittest.skipUnless(shutil.which("ffmpeg"), "a real clip needs ffmpeg")
class RealClip(unittest.TestCase):
    def test_r1_a_second_of_the_game_cropped_and_enlarged(self) -> None:
        name = f"test_183_clip_{os.getpid()}"
        video = SHOTS / f"{name}.mp4"
        poster = SHOTS / f"{name}.png"
        options = ["--seconds=1", "--fps=10", "--start=0.5", "--crop=320,180,160,90", "--scale=2"]
        try:
            done = subprocess.run(
                [sys.executable, str(TOOLS / "dev.py"), "clip", f"--name={name}", *options],
                cwd=ROOT,
                capture_output=True,
                text=True,
                timeout=300,
                check=False,
            )
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertIn("10 frames", done.stdout, "a second at ten frames a second, whatever the clock did")
            header = poster.read_bytes()[:24]
            size = (int.from_bytes(header[16:20], "big"), int.from_bytes(header[20:24], "big"))
            self.assertEqual(size, (320, 180), "the crop, each pixel twice")
            data = video.read_bytes()
            self.assertIn(b"avc1", data, "H.264")
            self.assertNotIn(b"mp4a", data, "no sound")
            self.assertFalse((SHOTS / f"{name}_frames").exists(), "the frames are cleared away")
        finally:
            video.unlink(missing_ok=True)
            poster.unlink(missing_ok=True)


if __name__ == "__main__":
    unittest.main()
