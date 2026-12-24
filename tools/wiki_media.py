#!/usr/bin/env python3
"""Retakes the wiki's pictures and clips from the game.

    python tools/wiki_media.py               every picture and clip, one after another
    python tools/wiki_media.py --only=NAME   one of them (a name --list shows, without its folder)
    python tools/wiki_media.py --list        the files it makes, as the wiki's pages name them
    python tools/wiki_media.py --probe[=NAME]
                                             for the staged fights: how long each should be
                                             and what to crop, read from a run with no window

Each picture is `docs/wiki/images/<name>.png`; each clip is `docs/wiki/clips/<name>.mp4` with
its first frame beside it as `<name>.png`. Every one is a scene of `tools/godot/wiki_scene.gd`
(the game with nothing added to the screen), written under `.shots/wiki/` and recorded by
`python tools/dev.py clip`, which needs a display and `ffmpeg` on PATH. A picture is a clip of
one frame, so it shows the same moment on any machine.

The heroes' and monsters' clips are listed from `data/`: a new class, ability or monster gets
its clip here by being added there. Their lengths and crops are the tables below; `--probe`
says what a new row should hold.

Standard library only.
"""

from __future__ import annotations

import argparse
import json
import math
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import dev  # noqa: E402

WIKI = ROOT / "docs" / "wiki"
SCENES = ROOT / ".shots" / "wiki"
DIRECTOR = "res://tools/godot/wiki_scene.gd"
FPS = 30
# A clip's bounds (the wiki stays light), and how much the wiki's folder may hold in all.
CLIP_SECONDS = (2.0, 8.0)
CLIP_BYTES = 400 * 1024
WINDOW = (1280, 720)

# A staged fight's clip: the part of the window kept round the fighters, in its pixels (two to
# one of the world's), how far under their feet it reaches, how many times each of those pixels
# is enlarged, and its length unless TIMES says.
FIGHT_CROP = (400, 224)
FIGHT_UNDER = 40
FIGHT_SCALE = 2
FIGHT_SECONDS = 4.0
# The ability skin's picture: the whole window, this many seconds in (its cast at its height).
SKIN_SECONDS = 1.5
# Each guardian's move: the left edge of what its clip keeps of the window, the top, width and
# height of that, and the second its picture is taken, late in the wind-up.
GUARDIAN_MOVES = {"royal_slam": 520, "quake": 480, "grave_chill": 500, "ember_breath": 390}
MOVE_CROP = (300, 480, 256)
MOVE_TOLD = 1.3
# The second a staged fight is at rest again is followed by this much stillness.
REST_SECONDS = 0.5

# What `--probe` found for each staged fight: its seconds, and where in the window the middle of
# the fighters and the floor under their feet are.
TIMES: dict[str, tuple[float, int, int]] = {
    "knight_strike": (3.5, 697, 528),
    "knight_cinder_cleave": (4.0, 697, 528),
    "knight_skyfall": (3.5, 697, 528),
    "knight_ember_guard": (5.0, 697, 528),
    "knight_whirl_of_coals": (3.0, 697, 528),
    "rogue_strike": (2.5, 697, 528),
    "rogue_crossed_fangs": (4.0, 697, 528),
    "rogue_fan_of_knives": (3.0, 697, 528),
    "rogue_shadowstep": (2.5, 697, 528),
    "rogue_red_thread": (4.0, 697, 528),
    "mage_strike": (4.5, 652, 528),
    "mage_star_lance": (2.5, 652, 528),
    "mage_comet_fall": (3.0, 652, 528),
    "mage_orbit_darts": (3.0, 652, 528),
    "mage_eventide_rift": (3.5, 652, 528),
    "cleric_strike": (3.5, 652, 528),
    "cleric_judgment": (2.5, 652, 528),
    "cleric_mend": (2.5, 652, 528),
    "cleric_consecrate": (4.5, 652, 528),
    "cleric_sunburst": (3.0, 652, 528),
    "bard_strike": (3.0, 652, 528),
    "bard_ballad": (3.0, 652, 528),
    "bard_crescendo": (3.0, 652, 528),
    "bard_earworm": (4.0, 652, 528),
    "bard_bassline": (2.5, 652, 528),
    "ranger_strike": (3.5, 652, 528),
    "ranger_longshot": (3.0, 652, 528),
    "ranger_skyward_volley": (4.0, 652, 528),
    "ranger_pounce": (2.5, 652, 528),
    "ranger_thornsnare": (3.5, 652, 528),
    "tinker_strike": (3.5, 652, 528),
    "tinker_gadget_lob": (2.5, 652, 528),
    "tinker_sentry": (4.0, 652, 528),
    "tinker_scan_beam": (5.0, 652, 528),
    "tinker_arc_welder": (3.0, 652, 528),
    "witch_doctor_strike": (3.5, 652, 528),
    "witch_doctor_hex_swarm": (5.0, 652, 528),
    "witch_doctor_pinprick": (3.0, 652, 528),
    "witch_doctor_soul_siphon": (3.0, 652, 528),
    "witch_doctor_big_juju": (3.0, 652, 528),
    "effect_prism": (8.0, 697, 528),
    "effect_neon": (8.0, 652, 528),
    "skin_knight_warden": (3.5, 697, 528),
    "skin_mage_stargazer": (4.5, 652, 528),
    "monster_slime": (3.5, 688, 456),
    "monster_cave_bat": (2.5, 688, 456),
    "monster_spider": (3.0, 624, 456),
    "monster_goblin": (2.5, 685, 456),
    "monster_slime_king": (4.0, 680, 528),
    "monster_mud_golem": (4.0, 600, 528),
    "monster_clay_hound": (2.5, 592, 528),
    "monster_ogre": (3.5, 600, 528),
    "monster_clay_colossus": (4.5, 666, 448),
    "monster_skeleton": (3.0, 595, 448),
    "monster_ghoul": (3.0, 595, 448),
    "monster_wraith": (3.0, 672, 448),
    "monster_bone_lord": (3.0, 685, 456),
    "monster_fire_imp": (3.0, 552, 456),
    "monster_crystal_beetle": (3.0, 624, 456),
    "monster_deep_horror": (3.5, 616, 456),
    "monster_deep_maw": (4.0, 610, 448),
}


@dataclass(frozen=True)
class Media:
    """One picture or clip: the scene that plays it and how it is recorded."""

    name: str
    kind: str
    subject: str = ""
    detail: str = ""
    still: bool = False
    # A clip's length; a picture has none.
    seconds: float = FIGHT_SECONDS
    # Game time played before the first frame.
    start: float = 0.0
    crop: str = ""
    scale: int = 1
    # True for a clip cropped to the fight: the UI layer is hidden.
    bare: bool = False

    def files(self) -> list[str]:
        """The files it makes, as a page names them."""
        if self.still:
            return [f"images/{self.name}.png"]
        return [f"clips/{self.name}.mp4", f"clips/{self.name}.png"]

    def staged(self) -> bool:
        """True for a fight staged with one hero, which `--probe` can read."""
        return self.kind in ("strike", "ability", "status", "monster")


def data_list(path: Path, field: str) -> list[str]:
    """The ids in an array field of a `.tres` file, in its order."""
    match = re.search(rf"^{field} = .*?\(\[(.*?)\]\)", path.read_text(encoding="utf-8"), re.M)
    return re.findall(r'&"(\w+)"', match.group(1)) if match else []


def data_value(path: Path, field: str) -> str:
    match = re.search(rf'^{field} = &?"?([\w ]+)"?$', path.read_text(encoding="utf-8"), re.M)
    return match.group(1) if match else ""


def hero_classes() -> dict[str, list[str]]:
    """Each class and its abilities, as `data/heroes` holds them, the starting four first."""
    found = {}
    for path in sorted((ROOT / "data" / "heroes").glob("*.tres")):
        found[data_value(path, "id")] = data_list(path, "abilities")
    first = ["knight", "rogue", "mage", "cleric"]
    return {name: found[name] for name in [*first, *sorted(set(found) - set(first))]}


def areas() -> dict[str, list[str]]:
    """Each area's monsters and then its guardian, as `data/areas` holds them, in the areas' order."""
    found = []
    for path in (ROOT / "data" / "areas").glob("*.tres"):
        monsters = [*data_list(path, "monsters"), data_value(path, "guardian")]
        found.append((int(data_value(path, "order")), data_value(path, "id"), monsters))
    return {name: monsters for _, name, monsters in sorted(found)}


def fight(name: str, kind: str, subject: str, detail: str = "") -> Media:
    """A staged fight's clip, cropped to the fighters and enlarged."""
    seconds, middle, feet = TIMES.get(name, (FIGHT_SECONDS, WINDOW[0] // 2, WINDOW[1] // 2))
    left = min(max(middle - FIGHT_CROP[0] // 2, 0), WINDOW[0] - FIGHT_CROP[0])
    top = min(max(feet + FIGHT_UNDER - FIGHT_CROP[1], 0), WINDOW[1] - FIGHT_CROP[1])
    crop = f"{left},{top},{FIGHT_CROP[0]},{FIGHT_CROP[1]}"
    return Media(name, kind, subject, detail, seconds=seconds, crop=crop, scale=FIGHT_SCALE, bare=True)


def moments() -> list[Media]:
    """The game's moments, each the whole window: the clips, then the pictures."""
    clips = [
        Media("fight", "fight", seconds=6.0),
        Media("crit", "crit", seconds=4.5, crop="360,224,640,360", bare=True),
        Media("guardian_arrival", "guardian_arrival", seconds=6.0),
        Media("guardian_death", "guardian_death", seconds=5.0),
        Media("climb", "climb", seconds=6.0),
        Media("journey", "journey", seconds=7.5),
        Media("rest", "rest", seconds=6.0),
        Media("wipe", "wipe", seconds=6.0),
        Media("quest", "quest", seconds=5.5),
        Media("upgrade", "upgrade", seconds=4.0),
        Media("recruit", "recruit", seconds=4.5),
        Media("level_up", "level_up", seconds=5.0),
        Media("talent", "talent", seconds=4.0),
        Media("hero_window", "hero", seconds=4.5, start=0.5),
    ]
    pictures = [
        Media("main", "play", detail="60", still=True),
        Media("fight", "fight", still=True, start=3.0),
        Media("look_window", "upgrade", still=True, start=2.0),
        Media("look_guardian", "guardian_arrival", still=True, start=4.0),
        Media("guardian", "guardian_death", still=True, start=2.0),
        Media("map", "map", still=True, start=0.5),
        Media("talents", "talent", still=True, start=3.0),
        Media("camp", "recruit", still=True, start=0.5),
        Media("looks", "looks", still=True, start=2.5),
    ]
    for move, reached in GUARDIAN_MOVES.items():
        crop = "%d,%d,%d,%d" % (reached, *MOVE_CROP)
        clips.append(
            Media(f"move_{move}", "guardian_move", detail=move, seconds=3.5, crop=crop, scale=2, bare=True)
        )
        pictures.append(
            Media(f"move_{move}", "guardian_move", detail=move, still=True, start=MOVE_TOLD)
        )
    return [*clips, *pictures]


def media() -> list[Media]:
    """Every picture and clip of the wiki."""
    found: list[Media] = []
    for hero, abilities in hero_classes().items():
        found.append(fight(f"{hero}_strike", "strike", hero))
        found.extend(fight(f"{hero}_{ability}", "ability", hero, ability) for ability in abilities)
    found.append(fight("effect_prism", "effect", "knight", "prism"))
    found.append(fight("effect_neon", "effect", "mage", "neon"))
    found.append(fight("skin_knight_warden", "effect", "knight", "knight_warden"))
    found.append(fight("skin_mage_stargazer", "effect", "mage", "mage_stargazer"))
    found.append(Media("ability_skins", "skin", "knight", "cinder_cleave", still=True, start=SKIN_SECONDS))
    for monsters in areas().values():
        found.extend(fight(f"monster_{monster}", "monster", monster) for monster in monsters)
    return [*found, *moments()]


def scene_text(item: Media, probe: bool = False) -> str:
    """The scene that plays `item`: the director with its settings."""
    lines = [
        "[gd_scene load_steps=2 format=3]",
        "",
        f'[ext_resource type="Script" path="{DIRECTOR}" id="1"]',
        "",
        '[node name="WikiScene" type="Node"]',
        'script = ExtResource("1")',
        f'kind = &"{item.kind}"',
        f'subject = &"{item.subject}"',
        f'detail = &"{item.detail}"',
        f"bare = {'true' if item.bare else 'false'}",
        f"probe = {'true' if probe else 'false'}",
    ]
    return "\n".join(lines) + "\n"


def write_scene(item: Media, probe: bool = False) -> str:
    """Writes `item`'s scene under `.shots/wiki/`; returns its res:// path."""
    SCENES.mkdir(parents=True, exist_ok=True)
    (ROOT / ".shots" / ".gdignore").touch()
    name = f"{shot_name(item)}_probe" if probe else shot_name(item)
    (SCENES / f"{name}.tscn").write_text(scene_text(item, probe), encoding="utf-8", newline="\n")
    return f"res://.shots/wiki/{name}.tscn"


def shot_name(item: Media) -> str:
    """The name its recording has under `.shots/`."""
    return f"wiki_{'picture' if item.still else 'clip'}_{item.name}"


def clip_options(item: Media, scene: str) -> list[str]:
    """What `dev.py clip` is told for `item`. A picture is one frame."""
    seconds = 1.0 / FPS if item.still else item.seconds
    options = [
        f"--name={shot_name(item)}",
        f"--scene={scene}",
        f"--seconds={seconds:.4f}",
        f"--fps={FPS}",
        f"--start={item.start}",
        f"--scale={item.scale}",
    ]
    if item.crop:
        options.append(f"--crop={item.crop}")
    return options


def retake(item: Media) -> None:
    """Records `item` and puts its files in the wiki."""
    options = clip_options(item, write_scene(item))
    args = dev.build_parser().parse_args(["clip", *options])
    if dev.command_clip(args) != 0:
        raise dev.StepFailed(f"{item.name}: not recorded")
    shots = ROOT / ".shots"
    for file in item.files():
        target = WIKI / file
        target.parent.mkdir(exist_ok=True)
        shutil.copyfile(shots / f"{shot_name(item)}{target.suffix}", target)
    if not item.still:
        size = (WIKI / item.files()[0]).stat().st_size
        if size > CLIP_BYTES:
            raise dev.StepFailed(f"{item.name}: {size // 1024} KB, over {CLIP_BYTES // 1024} KB")


def probe(item: Media) -> str:
    """Plays a staged fight with no window and says the TIMES row it should have."""
    scene = write_scene(item, probe=True)
    code, output = dev.godot(["--fixed-fps", str(FPS), "--quit-after", "600", scene], timeout=180)
    lines = [line for line in output.splitlines() if line.startswith("[wiki] ")]
    if code != 0 or not lines:
        raise dev.StepFailed(f"{item.name}: the probe said nothing\n{dev.tail(output, 30)}")
    read = json.loads(lines[-1][len("[wiki] ") :])
    quiet = read["quiet"] if read["quiet"] >= 0 else CLIP_SECONDS[1]
    seconds = min(max(math.ceil((quiet + REST_SECONDS) * 2.0) / 2.0, CLIP_SECONDS[0]), CLIP_SECONDS[1])
    # The box is in the world's pixels; the window shows each as two.
    middle = read["box"][0] + read["box"][2]
    feet = read["box"][3] * 2
    return f'    "{item.name}": ({seconds}, {middle}, {feet}),  # quiet at {read["quiet"]}'


def main() -> int:
    parser = argparse.ArgumentParser(description="Retake the wiki's pictures and clips.")
    parser.add_argument("--only", help="retake only this one (a name from --list)")
    parser.add_argument("--list", action="store_true", help="print the files it makes")
    parser.add_argument("--probe", nargs="?", const="", help="say how long a staged fight is")
    args = parser.parse_args()
    items = media()
    if args.list:
        for item in items:
            print("\n".join(item.files()))
        return 0
    wanted = args.only if args.probe is None else args.probe
    if wanted:
        items = [item for item in items if wanted in (item.name, item.files()[0])]
        if not items:
            print(f"nothing is named {wanted}: see --list")
            return 1
    try:
        dev.ensure_imported()
        for item in items:
            if args.probe is None:
                retake(item)
            elif item.staged():
                print(probe(item), flush=True)
    except dev.StepFailed as failure:
        print(failure)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
