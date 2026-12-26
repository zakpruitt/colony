"""tools/sfx.py: a recipe bakes to a sound, and the lint holds each to its recipe and its limits."""

from __future__ import annotations

import sfx
from tests.support import TempFolder

BLIP = """
# a short blip
[blip]
wave = square
duty = 0.25
pitch = 880
slide = 1320
length = 0.1
volume = 0.4
"""


class Sounds(TempFolder):
    def baked(self, name: str, text: str = BLIP) -> None:
        sfx.bake_file(self.write(f"{name}.sfx", text))

    def test_the_same_recipe_gives_the_same_sound(self) -> None:
        source = self.write("a.sfx", BLIP)
        first = sfx.bake_file(source).read_bytes()
        self.assertEqual(first, sfx.bake_file(source).read_bytes())
        rate, samples = sfx.decode_wav(first)
        self.assertEqual(rate, sfx.SAMPLE_RATE)
        self.assertAlmostEqual(len(samples) / rate, 0.1, places=3)

    def test_it_starts_and_ends_at_silence(self) -> None:
        samples = sfx.render(sfx.parse_sfx(BLIP))
        self.assertLess(abs(samples[0]), 0.01)
        self.assertEqual(samples[-1], 0.0)

    def test_the_lint_names_what_is_wrong(self) -> None:
        self.baked("good")
        self.baked("long", BLIP.replace("length = 0.1", "length = 1.5"))
        self.baked("loud", BLIP.replace("volume = 0.4", "volume = 1.0"))
        self.baked("stale")
        self.write("stale.sfx", BLIP.replace("880", "660"))
        self.write("missing.sfx", BLIP)
        self.write("bad.sfx", BLIP.replace("square", "kazoo"))
        problems = sfx.lint(self.root)
        self.assertEqual(len(problems), 5, problems)
        for name, words in (
            ("long.wav", "too long"),
            ("loud.wav", "too loud"),
            ("stale.wav", "stale"),
            ("missing.wav", "missing"),
            ("bad.sfx", "malformed"),
        ):
            said = [problem for problem in problems if name in problem]
            self.assertEqual(len(said), 1, problems)
            self.assertIn(words, said[0].partition(name)[2])
