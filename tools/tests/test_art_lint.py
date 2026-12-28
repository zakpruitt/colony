"""tools/art.py: what the lint holds a sheet to, by its category and by the folder it is in."""

from __future__ import annotations

import art
from tests.sheets import KNIGHT, Sheets, block, px

HAT = {"#": "fill", "o": "hat", "O": "hat_hot", "d": "hat_dim"}
HAT_ROWS = ["..o..", ".#O#.", "#ddd#"]
# A made-up class's sheet: a body, and a head with an eye and a crown.
BODY = ["......", "......", "......", "..##..", "..##..", "..##.."]
HEAD = ["..oo..", ".####.", ".#E#..", "......", "......", "......"]


def hero(body: list[str] = BODY, head: list[str] = HEAD, head_pivot: str = "2,3", **more: object) -> str:
    """The made-up class's sheet, with [more] of its header changed. A hero's by its folder, an
    `fx` by its category: a `hero` is 32x32."""
    told = {"colours": KNIGHT, "pivot": "2,5", "crown": "2,0", **more}
    return px({"body": body, f"head] pivot={head_pivot}": head}, **told)


class ThePng(Sheets):
    def baked_with(self, name: str, pixel: tuple[int, ...]) -> None:
        """A baked sheet whose image was changed after: its first pixel is [pixel]."""
        image = self.baked(f"{name}.px", px(["##", "##"])).with_suffix(".png")
        width, height, raw = art.decode_png(image.read_bytes())
        image.write_bytes(art.encode_png(width, height, bytes(pixel) + raw[4:]))

    def test_each_is_what_its_source_bakes(self) -> None:
        self.assertEqual(self.lint(), [], "no assets, no problems")
        self.baked("good.px", px(["##", "##"]))
        self.baked_with("odd", (1, 2, 3, 255))
        self.baked_with("ghost", (0x0B, 0x0A, 0x14, 128))
        self.baked("stale.px", px(["##", "##"])).write_text(px(["##", "#."]), encoding="utf-8")
        self.baked("moved.px", px(["##", "##"])).write_text(px(["##", "##"], pivot="0,0"), encoding="utf-8")
        self.baked("bad.px", px(["##", "##"])).with_suffix(".png").write_bytes(b"not a png at all")
        self.baked("orphan.px", px(["##", "##"])).unlink()
        self.source("new.px", px(["##", "##"]))
        self.assert_only(
            self.lint(),
            [
                ("odd.png", "1 colour(s) not in the deepglow list: #010203"),
                ("odd.png", "differs from what baking its .px source gives"),
                ("ghost.png", "half transparent"),
                ("stale.png", "differs from what baking its .px source gives"),
                ("moved.json", "differs from its .px source"),
                ("bad.png", "unreadable png: not a png file"),
                ("orphan.png", "no .px source beside it"),
                ("new.px", "not baked"),
                ("new.json", "missing or differs"),
            ],
        )


class Categories(Sheets):
    def test_each_category_s_size(self) -> None:
        fixed = {"hero": (32, 32), "pose": (32, 32), "item": (16, 16), "tile": (16, 16)}
        most = {
            **dict.fromkeys(("monster_small", "monster_large", "boss", "fx", "ui"), (64, 64)),
            "pet": (16, 16),
        }
        self.assertEqual({*fixed, *most, "hat", "font"}, set(art.CATEGORIES))
        wrong = []
        for category, (width, height) in {**fixed, **most}.items():
            self.baked(f"{category}.px", px(block(width, height), category))
            self.baked(f"wide_{category}.px", px(block(width + 1, height), category))
            self.baked(f"tall_{category}.px", px(block(width, height + 1), category))
            words = f"a `{category}` is" if category in fixed else f"is over {width}x{height}, the most a"
            wrong += [(f"wide_{category}.px", words), (f"tall_{category}.px", words)]
        self.baked("low.px", px(block(16, 15), "tile"))
        self.assert_only(self.lint(), [*wrong, ("low.px", "a `tile` is 16x16")])

    def test_a_font_is_white_and_of_any_size(self) -> None:
        glyphs = {"cap_h": ["j.j", "jjj", "j.j"], "i": ["j..", "...", "j.."]}
        self.baked("fonts/good.px", px(glyphs, "font"))
        self.baked("fonts/big.px", px(block(80, 70, "j"), "font"))
        self.baked("fonts/tinted.px", px({**glyphs, "i": ["j..", "...", "l.."]}, "font"))
        problems = self.lint()
        self.assert_only(problems, [("tinted.px", "drawn in `white` only")])
        self.assertIn("part `i`", problems[0])
        self.assertTrue(problems[0].endswith(": 0,2"), "names the pixel")

    def test_a_hat_is_one_small_part_in_the_stand_in_tone(self) -> None:
        def hat(name: str, parts: object = None, **more: object) -> None:
            told = {"colours": HAT, **more}
            self.baked(f"sprites/cosmetics/hats/{name}.px", px(parts or HAT_ROWS, "hat", **told))

        hat("good")
        hat("largest", block(16, 12, "o"))
        hat("wide", block(17, 3, "o"))
        hat("tall", block(3, 13, "o"))
        hat("two", {"a": HAT_ROWS, "b": HAT_ROWS})
        hat("aside", pivot="0,2")
        hat("raised", pivot="2,1")
        hat("knightly", colours={**HAT, "o": "knight"})
        hat("shaded", colours={**HAT, "#": "mid"})
        self.baked("sprites/cosmetics/hats/item.px", px(HAT_ROWS, colours=HAT))
        self.assert_only(
            self.lint(),
            [
                ("wide.px", "over 16x12"),
                ("tall.px", "over 16x12"),
                ("two.px", "2 parts: a hat is one"),
                ("aside.px", "not the middle of its base"),
                ("raised.px", "not the middle of its base"),
                ("knightly.px", "drawn in knight"),
                ("shaded.px", "drawn in mid"),
                ("item.px", "every sheet there is a `hat`"),
            ],
        )


class Folders(Sheets):
    def test_a_pet_is_in_its_own_tone(self) -> None:
        def pet(name: str, tone: str, category: str = "pet", **more: str) -> None:
            colours = {"#": "fill", "o": tone, "O": f"{tone}_hot", "d": f"{tone}_dim", **more}
            rows = ["..O..", ".#o#.", "#####", ".d.d."]
            self.baked(f"sprites/pets/{name}.px", px({"rest": rows}, category, colours))

        pet("gloop", "gloop")
        pet("wick", "wick", category="monster_small")
        pet("singe", "singe", o="knight")
        pet("other", "gloop")
        self.assert_only(
            self.lint(),
            [
                ("wick.px", "every sheet there is a `pet`"),
                ("singe.px", "drawn in knight"),
                ("other.px", "no other, other_hot, other_dim in the deepglow list"),
                ("other.px", "drawn in gloop"),
            ],
        )

    def test_a_hero_has_a_crown_over_its_head(self) -> None:
        self.baked("sprites/heroes/good.px", hero())
        self.baked("sprites/heroes/under.px", hero(crown="2,5"))
        self.baked("sprites/heroes/astray.px", hero(crown="5,0"))
        bare = hero().replace("crown = 2,0\n", "")
        self.assertNotIn("crown", self.described(self.baked("sprites/heroes/bare.px", bare)))
        self.baked("sprites/fx/bare.px", bare)
        self.baked("sprites/heroes/headless.px", px(BODY, colours=KNIGHT, crown="2,0"))
        self.assert_only(
            [problem for problem in self.lint() if "fx/bare" not in problem],
            [
                ("bare.px", "no `crown = x,y`"),
                ("astray.px", "outside the columns of its `head`"),
                ("headless.px", "a crown but no `head` part"),
            ],
        )
        self.assertFalse([problem for problem in self.lint() if "fx/bare" in problem])

    def test_a_class_s_poses_stand_in_for_its_figure_s_parts(self) -> None:
        # The made-up class's canvas is 6x6, the wrong size for a `hero` or a `pose` of the game's.
        size = "is wrong: a `"
        parts = {"body": BODY, "head] pivot=2,3": HEAD, "arm] pivot=3,3": BODY, "weapon": BODY}
        self.baked("sprites/heroes/knight.px", px(parts, colours=KNIGHT, pivot="2,5", crown="2,0"))

        def poses(name: str, parts: dict[str, list[str]], category: str = "pose", **more: object) -> None:
            told = {"colours": KNIGHT, "pivot": "2,5", **more}
            self.baked(f"sprites/heroes/{name}.px", px(parts, category, **told))

        def said_of(parts: dict[str, list[str]], **more: object) -> list[str]:
            """What is said of the knight's poses, but for the size."""
            poses("knight_poses", parts, **more)
            problems = [problem for problem in self.lint() if size not in problem]
            self.assertTrue(all("/knight_poses.px: " in problem for problem in problems), problems)
            return [problem.partition(": ")[2] for problem in problems]

        raised = {"up_arm] pivot=3,4": BODY, "up_weapon] pivot=4,4": BODY}
        self.assertEqual(said_of(raised), [])
        self.assertEqual(said_of({**raised, "laid_out_head] pivot=2,3": HEAD, "bare_arm": BODY}), [])
        self.assertEqual(said_of(raised, colours={**KNIGHT, "o": "knight_dim"}), [])
        strange = said_of({**raised, "up_tail": BODY, "arm": BODY, "_arm": BODY, "uparm": BODY})
        self.assertEqual(len(strange), 1, strange)
        self.assertTrue(strange[0].startswith("part `up_tail`, `arm`, `_arm`, `uparm`: "), strange)
        self.assertIn("`<pose>_<part>`", strange[0])
        self.assertIn("body, head, arm, weapon", strange[0])
        for more, words in (
            ({"pivot": "3,5"}, "pivot 3,5, its figure's is 2,5"),
            ({"parts": {"up_arm": block(7, 6)}}, "canvas 7x6, its figure's is 6x6"),
            ({"colours": {**KNIGHT, "o": "mage"}}, "drawn in mage: "),
            ({"category": "hero"}, "category `hero`: "),
        ):
            said = said_of(**{"parts": raised, **more})
            self.assertEqual(len(said), 1, said)
            self.assertIn(words, said[0])
        poses("knight_poses", raised)
        poses("jester_poses", raised)
        poses("tall", raised)
        self.assert_only(
            [problem for problem in self.lint() if size not in problem],
            [("jester_poses.px", "no figure at"), ("tall.px", "a `pose` sheet is `<class>_poses.px`")],
        )

    def test_a_skin_keeps_its_class_s_rig_and_colours(self) -> None:
        self.baked("sprites/heroes/knight.px", hero())
        redrawn = ["..O...", ".####.", ".#E#o.", "......", "......", "......"]

        def skin(name: str, **more: object) -> None:
            told = {"head": redrawn, "skin_of": "knight", **more}
            self.baked(f"sprites/cosmetics/skins/{name}.px", hero(**told))

        skin("good")
        skin("dim", colours={**KNIGHT, "o": "knight_dim"})
        skin("unknown", skin_of="jester")
        skin("other_kind", category="ui")
        skin("wider", head=[f"{row}." for row in redrawn], body=[f"{row}." for row in BODY])
        skin("moved", pivot="3,5")
        skin("turned", head_pivot="2,2")
        skin("crowned", crown="3,0")
        skin("blind", head=["..oo..", ".####.", ".###..", "......", "......", "......"])
        skin("squint", head=["..oo..", ".####.", ".##E..", "......", "......", "......"])
        skin("magely", colours={**KNIGHT, "o": "mage"})
        skin("shaded", colours={**KNIGHT, "#": "mid"})
        folder = "sprites/cosmetics/skins"
        self.baked(f"{folder}/classless.px", hero(head=redrawn))
        turned_round = {"head] pivot=2,3": redrawn, "body": BODY}
        told = {"colours": KNIGHT, "pivot": "2,5", "crown": "2,0", "skin_of": "knight"}
        self.baked(f"{folder}/reordered.px", px(turned_round, **told))
        self.assert_only(
            self.lint(),
            [
                ("classless.px", "no `class = <id>`"),
                ("unknown.px", "no sheet for class `jester`"),
                ("other_kind.px", "category `ui`"),
                ("wider.px", "canvas 7x6"),
                ("reordered.px", "parts head, body"),
                ("moved.px", "pivot 3,5"),
                ("turned.px", "part `head`'s pivot"),
                ("crowned.px", "crown 3,0"),
                ("blind.px", "eyes"),
                ("squint.px", "eyes"),
                ("magely.px", "drawn in mage"),
                ("shaded.px", "drawn in mid"),
            ],
        )

    def test_a_skin_s_class_is_its_cosmetic_s(self) -> None:
        for name in ("knight", "mage"):
            self.baked(f"sprites/heroes/{name}.px", hero())
        for name in ("kept", "crossed", "unlisted"):
            self.baked(f"sprites/cosmetics/skins/{name}.px", hero(skin_of="knight"))
        for name, of in (("kept", "knight"), ("crossed", "mage")):
            self.write(f"data/cosmetics/{name}.tres", f'[resource]\nid = &"{name}"\nhero_class = &"{of}"\n')
        self.assert_only(
            self.lint(),
            [
                ("crossed.px", "its cosmetic's hero_class is `mage`"),
                ("unlisted.px", "no cosmetic at"),
            ],
        )
