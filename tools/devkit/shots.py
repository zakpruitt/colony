"""`shot` and `clip`: the game played in a real window and saved under .shots/, as pictures of the
whole window or as a short video."""

from __future__ import annotations

import argparse
import re
import shutil
from pathlib import Path

from . import godot, shell

# A width and a height, in pixels.
Size = tuple[int, int]

FOLDER = shell.ROOT / ".shots"
# The world's own size, and the least room the UI layer is given (game/ui/ui_root.gd).
WORLD_SIZE: Size = (640, 360)
MIN_ROOM: Size = (960, 540)
# The most times over a UI room is looked for a window of.
MOST_TIMES = 4
# How hard a clip is squeezed (x264's constant rate factor: lower is sharper and bigger).
CLIP_QUALITY = 26


# ------------------------------------------------------------------ the window


def add_window_options(parser: argparse.ArgumentParser) -> None:
    """The scene to play, and the two ways to say which window it is seen in: one or the other."""
    parser.add_argument("--scene", help="res:// scene to run instead of the main scene")
    window = parser.add_mutually_exclusive_group()
    window.add_argument(
        "--ui-room",
        default="1280x720",
        metavar="WxH",
        help="the UI layer's room: 1280x720 (a 1280x720 window) or 960x540 (1920x1080)",
    )
    window.add_argument(
        "--window",
        metavar="WxH",
        help="the window's size in screen pixels, any from 640x360 up (1600x900)",
    )


def window_of(args: argparse.Namespace) -> Size:
    """The window a shot or a clip is of: --window's, or the one for --ui-room."""
    if args.window is None:
        return window_for_room(args.ui_room)
    window = sides("--window", args.window)
    if window[0] < WORLD_SIZE[0] or window[1] < WORLD_SIZE[1]:
        raise shell.StepFailed(f"--window={args.window}: the game's window is never under 640x360")
    return window


def window_for_room(ui_room: str) -> Size:
    """The smallest window that shows the world at a whole scale and whose UI room is [ui_room]
    ("960x540" is a 1920x1080 window)."""
    room = sides("--ui-room", ui_room)
    for times in range(1, MOST_TIMES + 1):
        window = (room[0] * times, room[1] * times)
        whole = window[0] % WORLD_SIZE[0] == 0 and window[1] % WORLD_SIZE[1] == 0
        if min(window) > 0 and whole and ui_room_for(window) == room:
            return window
    raise shell.StepFailed(f"no window at a whole scale gives the UI a room of {ui_room}: try --window")


def ui_room_for(window: Size) -> Size:
    """The UI layer's room in a window of this size, as UiRoot.room_for works it out."""
    ui = max(1, min(window[0] // MIN_ROOM[0], window[1] // MIN_ROOM[1]))
    return (window[0] // ui, window[1] // ui)


def sides(option: str, text: str) -> Size:
    """The width and height that [text], given to [option], says ("1600x900")."""
    match = re.fullmatch(r"(\d+)x(\d+)", text.strip())
    if not match:
        raise shell.StepFailed(f"{option} wants WIDTHxHEIGHT, not {text!r}")
    return (int(match[1]), int(match[2]))


def play_command(
    args: argparse.Namespace, out: str, options: list[str], engine: list[str] | None = None
) -> list[str]:
    """The Godot command that plays a scene in its window and saves what shot.gd is told by
    [options] to [out], a path without its extension. [engine]: options of Godot's own."""
    window = window_of(args)
    return [
        godot.binary(),
        "--path",
        str(shell.ROOT),
        *(engine or []),
        "-s",
        "res://tools/godot/shot.gd",
        "--",
        f"--out={out}",
        *options,
        # The window as the project opens it, never maximized or as the player left it.
        "--window-default",
        f"--window={window[0]}x{window[1]}",
        *([f"--scene={args.scene}"] if args.scene else []),
    ]


def make_folder() -> None:
    """Make FOLDER, and keep Godot from importing what is in it as the game's assets."""
    FOLDER.mkdir(exist_ok=True)
    (FOLDER / ".gdignore").touch()


# ------------------------------------------------------------------ shot


def shot_command(args: argparse.Namespace, out: str) -> list[str]:
    """The Godot command of a shot."""
    return play_command(args, out, [f"--seconds={args.seconds}", f"--count={args.count}"])


def shot(args: argparse.Namespace) -> None:
    """Play the game in a window and save a picture of it every --seconds, --count of them."""
    make_folder()
    command = shot_command(args, (FOLDER / args.name).as_posix())
    code, output = shell.run(command, timeout=args.seconds * args.count + 60)
    if code != 0:
        raise shell.StepFailed(output)
    print("\n".join(f"[shot] {saved}" for saved in godot.said(output, "[shot]")))


# ------------------------------------------------------------------ clip


def clip_crop(text: str | None, window: Size) -> tuple[int, int, int, int]:
    """The part of a [window] a clip keeps, as x, y, width, height: [text], or all of it."""
    if not text:
        return (0, 0, window[0], window[1])
    match = re.fullmatch(r"(\d+),(\d+),(\d+),(\d+)", text.strip())
    if not match:
        raise shell.StepFailed(f"--crop wants x,y,w,h in the window's pixels, not {text!r}")
    x, y, width, height = (int(part) for part in match.groups())
    if width < 1 or height < 1 or x + width > window[0] or y + height > window[1]:
        raise shell.StepFailed(f"--crop={text} is not inside the {window[0]}x{window[1]} window")
    return (x, y, width, height)


def clip_frames(args: argparse.Namespace) -> int:
    """How many frames a clip holds: its seconds at its frame rate, whatever the machine does."""
    if args.fps < 1 or args.seconds <= 0 or args.start < 0 or args.scale < 1:
        raise shell.StepFailed(
            "a clip wants --fps and --scale of 1 or more, --seconds above 0, --start 0 or more"
        )
    return round(args.seconds * args.fps)


def clip_size(args: argparse.Namespace) -> Size:
    """A clip's width and height in pixels. Both even: yuv420p halves them."""
    crop = clip_crop(args.crop, window_of(args))
    size = (crop[2] * args.scale, crop[3] * args.scale)
    if size[0] % 2 or size[1] % 2:
        raise shell.StepFailed(f"a clip's sides must be even, and {size[0]}x{size[1]} is not")
    return size


def clip_command(args: argparse.Namespace, out: str) -> list[str]:
    """The Godot command that saves a clip's frames as [out]_00001.png and on."""
    crop = clip_crop(args.crop, window_of(args))
    options = [
        f"--seconds={args.seconds}",
        f"--fps={args.fps}",
        f"--start={args.start}",
        "--crop=" + ",".join(str(side) for side in crop),
    ]
    # One frame is one step of the scene's clock, however long the machine takes to draw it.
    return play_command(args, out, options, ["--fixed-fps", str(args.fps), "--disable-vsync"])


def ffmpeg_binary() -> str:
    found = shutil.which("ffmpeg")
    if not found:
        raise shell.StepFailed("clip needs ffmpeg, and there is none on PATH: install it and try again")
    return found


def ffmpeg_commands(args: argparse.Namespace, ffmpeg: str, frames: str, out: str) -> list[list[str]]:
    """The two ffmpeg commands of a clip: [out].mp4 from the frames [frames]_00001.png and on, and
    [out].png, the first of them. Both scaled a whole number of times, nearest neighbour."""
    clip_size(args)
    source = [ffmpeg, "-y", "-hide_banner", "-loglevel", "error"]
    source += ["-framerate", str(args.fps), "-i", f"{frames}_%05d.png"]
    source += ["-vf", f"scale=iw*{args.scale}:ih*{args.scale}:flags=neighbor"]
    coded = ["-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", str(CLIP_QUALITY)]
    coded += ["-preset", "veryslow", "-an", "-movflags", "+faststart"]
    return [
        [*source, *coded, f"{out}.mp4"],
        [*source, "-frames:v", "1", "-update", "1", f"{out}.png"],
    ]


def clip(args: argparse.Namespace) -> None:
    """Record the game in a window, a steady step of its clock a frame, as a short video."""
    ffmpeg = ffmpeg_binary()
    wanted = clip_frames(args)
    clip_size(args)
    make_folder()
    out = (FOLDER / args.name).as_posix()
    held = Path(f"{out}_frames")
    shutil.rmtree(held, ignore_errors=True)
    held.mkdir()
    try:
        frames = (held / "f").as_posix()
        timeout = (args.start + args.seconds) * 20 + 120
        code, output = shell.run(clip_command(args, frames), timeout)
        saved = len(list(held.glob("f_*.png")))
        if code != 0 or saved != wanted:
            told = f"clip saved {saved} of {wanted} frames (exit {code})"
            raise shell.StepFailed(f"{told}\n{shell.tail(output)}")
        for command in ffmpeg_commands(args, ffmpeg, frames, out):
            code, output = shell.run(command, timeout=300)
            if code != 0:
                raise shell.StepFailed(f"ffmpeg failed (exit {code})\n{shell.tail(output)}")
    finally:
        shutil.rmtree(held, ignore_errors=True)
    size = Path(f"{out}.mp4").stat().st_size
    print(f"[clip] saved {out}.mp4 ({wanted} frames, {size // 1024} KB) and {out}.png")


# ------------------------------------------------------------------ the commands


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `shot` and `clip` commands."""
    shots = commands.add_parser("shot", help="play the game in a window and save pictures of it")
    shots.add_argument("--name", default="shot", help="file name without extension")
    shots.add_argument("--seconds", type=float, default=2.0, help="run time before each shot")
    shots.add_argument("--count", type=int, default=1, help="number of shots")
    add_window_options(shots)
    shots.set_defaults(handler=shot)

    clips = commands.add_parser("clip", help="record the game in a window as a short video")
    clips.add_argument("--name", default="clip", help="file name without extension")
    clips.add_argument(
        "--seconds", type=float, default=4.0, help="the clip's length, in seconds as the game plays them"
    )
    clips.add_argument("--fps", type=int, default=30, help="frames to a second as the game plays it")
    clips.add_argument("--start", type=float, default=0.0, help="seconds played before it starts")
    clips.add_argument("--crop", help="x,y,w,h: the part of the window to keep, in its pixels")
    clips.add_argument("--scale", type=int, default=1, help="enlarge each pixel this many times")
    add_window_options(clips)
    clips.set_defaults(handler=clip)
