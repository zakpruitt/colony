# 230 — A wardrobe in the simulation

- **Status:** landed
- **Milestone:** Economy pass (cosmetics)
- **Depends on:** 189
- **Pull request:** [#224](https://github.com/zakpruitt/colony/pull/224)

## Intent

Zak wants cosmetics as the endgame's sink, as in Path of Exile: skins for a character and for an
ability, hats, and colour and effect overhauls, bought with gold, changing nothing about power.
This spec is their ground floor and shows nothing yet: what a cosmetic is as data, what the colony
owns, what each hero wears, the commands to buy and wear, and the save. The specs after it (231
on) each make one kind visible. It also brings the first set's colourways as data, so the next
spec has something to draw.

## Requirements

- **R1. A cosmetic is data.** `data/cosmetics/<id>.tres`, a `CosmeticDef`: `id`, `display_name`,
  `description`, `kind` (`COLOURWAY`, `EFFECT`, `HAT`, `SKIN`, `ABILITY_SKIN`), `hero_class` (the
  one class it fits, or empty for any), `ability` (for an `ABILITY_SKIN`, the ability it dresses,
  else empty), `price` in gold and `order`. `validate()` refuses: a bad name or description (as
  other definitions), a price below 1, an unknown class, an `ABILITY_SKIN` with no or an unknown
  ability or with a class that does not list it, any other kind with an ability. Cosmetics are a
  kind of content (`Content.Kind.COSMETICS`, ids by `order` then id).
- **R2. The first colourways.** Sixteen `COLOURWAY` definitions, two a class, the first of each
  at 300,000 gold and the second at 900,000 (placeholders until 237 fits prices): `knight_verdigris`
  Verdigris, `knight_frostforged` Frostforged; `mage_sunfire` Sunfire, `mage_blood_moon` Blood
  Moon; `rogue_nightshade` Nightshade, `rogue_viper` Viper; `cleric_moonlit` Moonlit,
  `cleric_rosewater` Rosewater; `ranger_autumn` Autumn, `ranger_frostpine` Frostpine;
  `bard_goldenvoice` Goldenvoice, `bard_seafoam` Seafoam; `tinker_brasswork` Brasswork,
  `tinker_redline` Redline; `witch_doctor_bonefire` Bonefire, `witch_doctor_bloodhex` Bloodhex.
  Each has a one-line description of the colour it turns the class.
- **R3. Buying.** `Simulation.wardrobe.buy(id)` applies on the next step: if the id is known, not
  owned and the party holds its price, the gold is taken, the colony owns it, and
  `COSMETIC_BOUGHT` is reported (target: its place in `Content.cosmetic_ids()`; amount: the
  price). Otherwise nothing happens. A cosmetic is owned once, by the colony, for good.
- **R4. Wearing.** `wardrobe.wear(class_id, id)` applies on the next step: if the colony owns the
  cosmetic and it fits that class (its `hero_class` is empty or that class; an `ABILITY_SKIN`'s
  ability is one of the class's), the class's hero wears it in its slot, in place of whatever was
  there: one `COLOURWAY`, one `EFFECT`, one `HAT`, one `SKIN`, and one `ABILITY_SKIN` for each
  ability. `wardrobe.take_off(class_id, id)` empties that slot if it holds that cosmetic. Events
  `COSMETIC_WORN` and `COSMETIC_TAKEN_OFF` (source: the class's place in
  `Content.hero_class_ids()`; target: the cosmetic's place). What is worn is kept by class, so it
  holds for a hero on the bench and for a class not yet recruited, and any number of heroes may
  wear one owned cosmetic that fits them. Reads: `owns(id)`, `worn(class_id, kind)`,
  `worn_on(class_id, ability_id)`, `fits(class_id, id)`.
- **R5. No power.** Two games of one seed stepped for ten game minutes, one of which is given
  gold for it and buys and wears a colourway for each of the four going down at the start, agree
  at the end on every hero's level, XP and health, on the stage and on `expedition.hash_parts()`;
  they differ in gold only by the gift less the prices. Nothing under `sim/combat/` or
  `sim/expedition/` reads the wardrobe (a `harness` rule, tried on a made-up tree).
- **R6. Saved, and old saves load.** The save gains `wardrobe`: `{"owned": [ids in
  Content.cosmetic_ids() order], "worn": {class id: {slot: id}}}`, a slot being the kind's name in
  lower case or, for an ability's skin, the ability's id. The version stays 13: a save with no
  `wardrobe` key loads with nothing owned or worn. Refused by name, as other fields are: an unknown
  id (`wardrobe.owned[2]`), one listed twice, a worn cosmetic that is not owned, does not fit its
  class or sits in the wrong slot (`wardrobe.worn.knight.hat`). With nothing owned the state hash
  is what it was; owning or wearing adds a part.

## Interfaces

```gdscript
# sim/defs/cosmetic_def.gd
class_name CosmeticDef  extends ContentDef
enum Kind { COLOURWAY, EFFECT, HAT, SKIN, ABILITY_SKIN }

# sim/defs/content.gd
static func cosmetic(id: StringName) -> CosmeticDef
static func cosmetic_ids() -> Array[StringName]

# sim/party/wardrobe.gd: a field of Simulation with its own queue, as Camp is
class_name Wardrobe
func buy(id: StringName) -> void
func wear(class_id: StringName, id: StringName) -> void
func take_off(class_id: StringName, id: StringName) -> void
func owns(id: StringName) -> bool
func worn(class_id: StringName, kind: CosmeticDef.Kind) -> StringName        # &"" for none
func worn_on(class_id: StringName, ability_id: StringName) -> StringName     # &"" for none
func fits(class_id: StringName, id: StringName) -> bool
func apply(tick: int) -> Array[SimEvent]   # in Simulation.step after roster.apply

# sim/wardrobe_save.gd: write, read, check, as RosterSave
# SimEvent.Kind gains COSMETIC_BOUGHT, COSMETIC_WORN, COSMETIC_TAKEN_OFF (at the end of the enum)
```

## Acceptance

`tests/acceptance/test_230_a_wardrobe_in_the_simulation.gd`, a test a requirement, named for it
(`test_r1_a_cosmetic_is_data` ... `test_r6_saved_and_old_saves_load`), each with its refusals: R1
tries each bad definition on a copy; R3 a buy with too little gold, of an unknown id and of one
owned; R4 a cosmetic not owned, one of another class, a second colourway replacing the first, a
benched hero; R6 a round trip, a save without the key, and each refusal's wording. R5's rule about
source text is a `harness` check with its test in `tools/tests/`.

## Out of scope

- Anything on screen: no window, no colour, no sheet (231 on). No listener hears the new events yet.
- Hats, effects, skins and ability skins as data (their specs bring them).
- Selling, gifting, a second currency, a random box.

## Paths

- `sim/defs/cosmetic_def.gd`, `sim/defs/content.gd`, `sim/party/wardrobe.gd`,
  `sim/wardrobe_save.gd`, `sim/simulation.gd`, `sim/sim_event.gd`
- `data/cosmetics/`
- `tools/dev.py` (the rule of R5), `tools/tests/test_230_no_power_in_the_wardrobe.py`
- `tests/acceptance/test_230_a_wardrobe_in_the_simulation.gd`, `tests/unit/test_save_progress.gd`
- Existing tests that list every kind of content, every event kind or every key of a save
  (`test_072`, `test_078`, `test_140` among them), changed only to hold the new ones and named in
  the pull request; `tools/godot/validate_data.gd` if it lists kinds
- `docs/architecture.md`, `docs/standards.md` (a row: to add a cosmetic), `docs/wiki/`

## Open questions

None.
