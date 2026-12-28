"""`parties`: every party of one hero for each role that the classes in play can make, against the
guardians; or, with --heroes, what each hero does in a party. --hero asks either of one hero alone,
beside the starter of its role, and --pairs plays a few of the parties that stand for all.
tools/godot/parties.gd plays the fights, in several Godot processes at once, and prints a row for each
thing asked; here they become one object or tables.
"""

from __future__ import annotations

import argparse
import functools
import json

from . import godot, shares, shell, sim

# The longest one process may take over its share of the fights.
SHARE_SECONDS = 1800


def whole(text: str) -> int:
    """A whole number above 0."""
    value = int(text)
    if value < 1:
        raise argparse.ArgumentTypeError(f"must be above 0, not {text}")
    return value


def add_to(commands: argparse._SubParsersAction) -> None:
    """The `parties` command."""
    parties = commands.add_parser(
        "parties", help="the level at which each party of one hero for each role beats each guardian"
    )
    parties.add_argument(
        "--guardian", metavar="AREA", help="only the guardian of this area (an id, e.g. claypits)"
    )
    parties.add_argument(
        "--without",
        action="store_true",
        help="each party again with one of its four left out, once for each role",
    )
    parties.add_argument(
        "--pairs",
        action="store_true",
        help="only a few of those parties, in which every two heroes of different roles meet at least"
        " once: what the checks play. Ask for all, without it, before a hero comes into play and after"
        " the last number of a fit",
    )
    parties.add_argument(
        "--heroes",
        action="store_true",
        help="instead, what each hero does in a second: among the first heroes of the other roles,"
        " against one guardian (--guardian's, or the last one meant for --level or lower) and against"
        " three of its area's monsters, none of whom falls",
    )
    parties.add_argument("--level", type=whole, metavar="N", help="with --heroes, all four's level")
    parties.add_argument(
        "--hero",
        metavar="ID",
        help="only two parties: the four a new game starts with, and those four with this hero (an id"
        " in data/heroes, in play or not yet) in its role's place; with --heroes, this hero and the"
        " starter of its role",
    )
    parties.add_argument(
        "--camp",
        type=int,
        choices=(0, 1),
        default=1,
        help="0 leaves out the Camp's ranks the measured player holds at that guardian",
    )
    parties.add_argument(
        "--seeds",
        type=whole,
        default=3,
        metavar="N",
        help="fights at a level, each in a room and on dice of its own; two of three win it",
    )
    parties.add_argument(
        "--jobs",
        type=shares.parse_jobs,
        metavar="N",
        help="share the fights over N Godot processes at once (left out: a number from the"
        " machine's cores and free memory)",
    )
    parties.add_argument("--json", action="store_true", help="one JSON object instead of tables")
    parties.set_defaults(handler=command)


def command(args: argparse.Namespace) -> None:
    rows = rows_of(options_of(args), args.jobs or shares.machine_jobs())
    told = {"seeds": args.seeds, "camp": bool(args.camp)}
    if args.heroes:
        told |= {"level": args.level, **heroes_told(rows)}
    else:
        told |= parties_told(rows)
    if args.json:
        print(json.dumps(told))
        return
    tables = hero_tables(told) if args.heroes else party_tables(told)
    if args.pairs:
        tables.insert(0, pairs_text(told))
    print("\n\n".join(tables))


def options_of(args: argparse.Namespace) -> list[str]:
    """What parties.gd is given; raise StepFailed for options that do not go together."""
    if args.pairs and (args.hero or args.heroes):
        raise shell.StepFailed("--hero and --heroes choose their own parties: not with --pairs")
    if args.heroes and args.level is None:
        raise shell.StepFailed("--heroes needs --level=N, the level of all four")
    if args.level is not None and not args.heroes:
        raise shell.StepFailed("--level is part of --heroes: a party's level is what is looked for")
    if args.heroes and args.without:
        raise shell.StepFailed("--without leaves out one of a party's four: it is not for --heroes")
    said = [f"--camp={args.camp}", f"--seeds={args.seeds}"]
    if args.guardian:
        said.append(f"--guardian={args.guardian}")
    if args.hero:
        said.append(f"--hero={args.hero}")
    if args.pairs:
        said.append("--pairs=true")
    if args.without:
        said.append("--without=true")
    if args.heroes:
        said += ["--heroes=true", f"--level={args.level}"]
    return said


def rows_of(options: list[str], jobs: int) -> list[dict]:
    """The rows parties.gd prints for [options], its work shared over [jobs] processes."""
    godot.ensure_imported()
    works = [
        functools.partial(
            godot.script, "parties", SHARE_SECONDS, *options, f"--shard={number}/{jobs}"
        )
        for number in range(1, jobs + 1)
    ]
    ends = shell.at_once(works, jobs, stop_on_failure=True)
    failures = [end for end in ends if isinstance(end, shell.StepFailed)]
    if failures:
        # One that failed by itself, before any stopped with it.
        raise min(failures, key=lambda failure: str(failure).startswith(shell.STOPPED))
    return [row for end in ends for row in json.loads(godot.said(str(end), "[parties] ")[-1])]


def in_order(rows: list[dict]) -> list[dict]:
    """[rows] as one process would print them, whichever printed each."""
    return sorted(rows, key=lambda row: row["at"])


# ------------------------------------------------------------------ every party


def parties_told(rows: list[dict]) -> dict:
    """How many parties were played ("played") and how many there are without --pairs ("of"), and
    each by guardian: the level it wins at and how, what leaving each of its four out costs if that
    was asked, and of each guardian the easiest party, the hardest and the levels between."""
    guardians: dict[str, dict] = {}
    roles: list[str] = []
    played: set[tuple[str, ...]] = set()
    of = 0
    for row in in_order(rows):
        roles, of = row["roles"], row["of"]
        played.add(tuple(row["classes"]))
        about = {name: row[name] for name in ("area", "guardian", "stage", "guardian_level")}
        parties = guardians.setdefault(row["area"], {**about, "parties": []})["parties"]
        # A party's own row comes first, and those with one left out after it.
        if row["fought"] == row["classes"]:
            parties.append(party_told(row))
        else:
            left_out = left_out_told(row, parties[-1]["level"])
            parties[-1].setdefault("without", []).append(left_out)
    for guardian in guardians.values():
        ranked = easiest_first(guardian["parties"])
        for name, party in (("easiest", ranked[0]), ("hardest", ranked[-1])):
            guardian[name] = {"classes": party["classes"], "level": party["level"]}
        guardian["levels_between"] = levels_more(ranked[-1]["level"], ranked[0]["level"])
    return {"played": len(played), "of": of, "roles": roles, "guardians": list(guardians.values())}


def party_told(row: dict) -> dict:
    """A party by its row: its level (None when none up to the cap is enough), the fights won there
    and a level lower (at the cap for None), and of those it won at its level the mean length, the
    mean share of its health left and in how many of them each hero had fallen."""
    wins = row["wins"]
    return {
        "classes": row["fought"],
        "level": row["level"] or None,
        "wins": wins,
        "wins_a_level_lower": row["wins_a_level_lower"],
        "seconds": round(row["ticks"] / row["ticks_per_second"] / wins, 1) if wins else None,
        "health_left": round(row["health"] / row["max_health"], 3) if wins else None,
        "fallen": row["fallen"],
    }


def left_out_told(row: dict, whole_party: int | None) -> dict:
    """The other three of a party that wins at level [whole_party], by their row: which of its
    classes did not fight, the level the three win at and how many more that is."""
    level = row["level"] or None
    left_out = next(name for name in row["classes"] if name not in row["fought"])
    return {
        "role": row["roles"][row["classes"].index(left_out)],
        "class": left_out,
        "level": level,
        "more": levels_more(level, whole_party),
    }


def levels_more(level: int | None, than: int | None) -> int | None:
    """How many levels [level] is above [than]; None when either is a party's that never wins."""
    return None if level is None or than is None else level - than


def easiest_first(parties: list[dict]) -> list[dict]:
    """[parties] by the level they win at, those that never do last."""
    return sorted(parties, key=lambda party: (party["level"] is None, party["level"]))


def pairs_text(told: dict) -> str:
    """What the parties of --pairs are, and of how many."""
    how_many = f"{told['played']} of {told['of']} parties"
    return f"{how_many}: every two heroes of different roles meet in one of them"


def party_tables(told: dict) -> list[str]:
    """A table for each guardian: its parties, the easiest first, and the levels between them."""
    return ["\n".join(party_table(told, guardian)) for guardian in told["guardians"]]


def party_table(told: dict, guardian: dict) -> list[str]:
    roles = list(enumerate(told["roles"]))
    columns = [sim.Column(role, lambda party, at=at: party["classes"][at]) for at, role in roles]
    columns += [
        sim.Column("level", lambda party: level_text(party["level"])),
        sim.Column("won", lambda party: f"{party['wins']}/{told['seeds']}"),
        sim.Column("fight", lambda party: f"{party['seconds']:.0f} s" if party["wins"] else "-"),
        sim.Column("left", lambda party: f"{party['health_left']:.0%}" if party["wins"] else "-"),
        sim.Column("fallen", lambda party: fallen_text(party["fallen"])),
    ]
    columns += [
        sim.Column(f"no {role}", lambda party, at=at: more_text(party["without"][at]), "without")
        for at, role in roles
    ]
    easiest, hardest = (
        f"{' '.join(guardian[name]['classes'])} at {level_text(guardian[name]['level'])}"
        for name in ("easiest", "hardest")
    )
    between = guardian["levels_between"]
    return [
        f"{guardian['area']}: {guardian['guardian']} at stage {guardian['stage']},"
        f" meant for level {guardian['guardian_level']}",
        *sim.rows_table(easiest_first(guardian["parties"]), tuple(columns)),
        f"easiest {easiest}, hardest {hardest}"
        + ("" if between is None else f": {between} levels between them"),
    ]


def level_text(level: int | None) -> str:
    return "never" if level is None else str(level)


def more_text(left_out: dict) -> str:
    """What leaving a hero out costs: the levels more, or the level itself for a party that never
    wins whole."""
    if left_out["more"] is None:
        return level_text(left_out["level"])
    return f"{left_out['more']:+d}"


def fallen_text(fallen: dict[str, int]) -> str:
    """Who had fallen, and in how many of the fights."""
    return sim.listed(fallen) or "-"


# ------------------------------------------------------------------ --heroes


def heroes_told(rows: list[dict]) -> dict:
    """Every class, the four it was watched in ("classes"), the other three as they fought without
    it ("others") and what it does in a second of play against the guardian and against the monsters
    ("against"); with who those are ("foes") and how long each fight was watched ("seconds")."""
    about: dict = {}
    foes: dict[str, list[str]] = {}
    heroes: dict[str, dict] = {}
    for row in in_order(rows):
        about = {name: row[name] for name in ("area", "guardian", "stage")}
        about["seconds"] = row["ticks"] / row["ticks_per_second"] / row["fights"]
        foes[row["against"]] = row["foes"]
        hero = heroes.setdefault(
            row["class"],
            {
                "class": row["class"],
                "role": row["roles"][row["classes"].index(row["class"])],
                "classes": row["classes"],
                "others": row["others"],
                "against": {},
            },
        )
        hero["against"][row["against"]] = a_second_of(row)
    return {**about, "foes": foes, "heroes": list(heroes.values())}


def a_second_of(row: dict) -> dict:
    """What a hero did in its fights as so much a second. "adds" is what the other three deal beyond
    what they deal without it, so its own damage, "others_without" and "adds" make up what the party
    deals."""

    def each(total: int) -> float:
        return round(total * row["ticks_per_second"] / row["ticks"], 2) + 0.0  # never a -0.0

    return {
        **{name: each(row[name]) for name in ("deals", "heals", "shields", "takes")},
        "adds": each(row["others_beside"] - row["others_without"]),
        "others_without": each(row["others_without"]),
        "party_deals": each(row["party_deals"]),
        "fallen": row["fallen"],
        "fallen_without": row["fallen_without"],
    }


def hero_tables(told: dict) -> list[str]:
    """A table for each of the foes: what every class does against them in a second."""
    return ["\n".join(hero_table(told, against)) for against in told["foes"]]


def hero_table(told: dict, against: str) -> list[str]:
    numbers = ("deals", "heals", "shields", "takes", "adds")
    columns = (
        sim.Column("class", lambda hero: hero["class"]),
        sim.Column("role", lambda hero: hero["role"]),
        *(
            sim.Column(name, lambda hero, name=name: f"{hero['against'][against][name]:,.1f}")
            for name in numbers
        ),
        sim.Column("fallen", lambda hero: fallen_text(hero["against"][against]["fallen"])),
        sim.Column(
            "fallen without it",
            lambda hero: fallen_text(hero["against"][against]["fallen_without"]),
        ),
    )
    return [
        f"{told['area']}: a second at level {told['level']} against {', '.join(told['foes'][against])}",
        *sim.rows_table(told["heroes"], columns),
    ]
