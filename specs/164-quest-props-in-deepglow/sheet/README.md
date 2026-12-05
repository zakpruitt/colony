# The world mock-up's props, camp and resource icons

Pulled out of the approved world mock-up (`world-2.html`, sources `base.js`, `pass7.js`, `pass8.js`
under `.shots/art_poc/world/` on Zak's machine, not in git) by `extract.js`:
`node extract.js <that folder> <out folder>`. Rows are pasted at their mock-up offsets; nothing is
redrawn. `o`/`O`/`m` are the light of the area the mock-up showed it in, `r`/`R`/`d` are gold (ember
for the camp's and the ember icon's code-drawn flames). What the mock-up draws in code rather than in
rows (the rune seal's six runes, the camp's fire and pennant, the ember's flames, every glint, mote and
spark) is described in each file's comment and in the spec that uses it.

| File | Mock-up card | Used by |
|---|---|---|
| `chest.px`, `wanderer.px`, `rune_seal.px` | Things in the caves | 164 (quest props) |
| `locked_gate.px`, `rubble.px`, `rune_seal.px` | Things in the caves | 165 (side paths) |
| `campfire.px` | Things in the caves, "Camp" | the camp's spec |
| `gold.px`, `glowcap.px`, `clay.px`, `bone.px`, `ember.px` | Gold and resources | the loot spec |
