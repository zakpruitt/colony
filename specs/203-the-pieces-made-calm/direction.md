# The UI pass: critique and direction (2026-12-14)

Zak's brief: the whole interface a lot sleeker; calm, readable, part of Deepglow; lively without
slowing play. The lead's critique and direction, which specs 203 on build. The mock-up is
`mock/ui-direction.html` (a page in markup over a shot of the cave; its letters stand in for the
game's font).

## Why the first pass reads as a debug overlay

1. Everything has the same box: panels, buttons, goal rows, key caps, the level tag and the stage
   rows wear the same one-pixel border, often one inside another.
2. Everything has the same voice: one size, mostly bold.
3. Gold has stopped meaning anything: title, open tab, a button that is on, a price, a count, a
   level, a marker, the party's diamond.
4. The loudest thing is the least urgent: four saturated health bars with stripes sliding for ever.
5. The edges do not line up: six pieces of the frame with six widths.
6. Windows are flat and sudden, open over the goals or the stage list, and spend their title bar
   on "U or Esc to close".
7. Nothing answers the mouse.

## The rules

- **A box is for a thing you can take hold of.** A plate has one border; what is inside is parted
  by space or a hairline. Buttons in a row share their plate; only the thing to press (Buy,
  Recruit, Learn) keeps a border.
- **Gold means "yours to take" and nothing else:** a gain that just arrived, a thing you can
  afford, a point to spend. What is chosen or on (the open tab, Auto, the order in force) is bone
  with a line under it. Titles are bone.
- **Three voices:** bold bone for a name or a number that matters, plain bone for what you read,
  soft for captions. Bold is rare.
- **Bars are thin and still.** They move when the value moves and glint once on a gain.
- **The frame lines up:** one 8-pixel margin; the countdown is the place plate's bottom line; the
  purse is one line; the stage list is narrower with no heading; the button bar is one plate.
- **Windows stand off the world:** a black outline and a hard shadow, a lit corner on the one in
  front, the key in a cap beside the title, default places clear of the frame.
- **The world stays in charge:** nothing on the UI glows, and at rest nothing moves but a marker
  that wants a click.

## Motion

| Thing | What it does | Time |
|---|---|---|
| A button under the mouse | plate and text ease to the lit look and back | 0.08 s |
| A button pressed | sinks one pixel while held | at once |
| A window opening | rises 6 pixels into place as it fades in | 0.12 s |
| A window closing | sinks 4 pixels and fades | 0.08 s |
| A tab changing | the underline slides to the new tab | 0.10 s |
| A tooltip | fades in after its rest | 0.08 s |
| Gold and resources | the number counts up; the icon lifts a pixel | 0.4 s |
| A bar | eases to its value; lost health lingers behind it | 0.3 s |
| A level gained | the frame's edge flashes, a glint crosses the bar, the level steps up | 0.6 s |
| A node, a rank, a recruit bought | the burst there is now | 0.6 s |
| A goal met | its row flashes, ticks, and the next slides up | 0.5 s |

Play never waits on any of these, and an idle screen draws nothing.

## Calls that undo the first pass (specs 177 to 179), for Zak to judge

1. Gold only for what you can take or have gained; chosen or on is bone with an underline.
2. Window titles bone; "U or Esc to close" leaves the title bar (the key stays, in a cap).
3. The bars' sliding stripes go; a bar glints once when it gains.
4. Hero frames show health as a thin line with the number under it.
5. The countdown is the place plate's bottom line and a short caption.
6. The stage list has no heading and is narrower.
7. Windows and tooltips may fade as they open and close; nothing else is see-through.
8. Corner marks on windows only.
9. Goal rows, tabs and bar buttons lose their own borders.
10. New default places for windows, clear of the frame; chosen places are kept.

## Order

203 the pieces; 204 windows' dressing and motion; 205 the world's words (LEVEL UP, numbers); then
the frame (left side; right side and foot; the middle), the windows a few at a time, the moments,
and the wiki, style bible and summary.
