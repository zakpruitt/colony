# Knight combat checklist

Each check covers an ability or talent in `data/abilities`. Timings are in game seconds. The class drawer uses the loadout at encounter start. Burning, slowing and weakening flourishes ride the fighters that received the status, including airborne targets.

## Cinder Cleave

- [x] **Cinder Cleave** (`cinder_cleave`) winds a glowing blade behind the head. The swing cuts a double-edged crescent down to the floor, flashes at its leading edge and cools from the tail. The target catches fire.
- [x] **Wide Arc** (`wide_arc`) extends the sweep and its preparation from 1.5 to 2 tiles. Later cuts and the ground patch use their widened radii too.
- [x] **Searing Edge** (`searing_edge`) lights the second edge, tears flames off the blade and ignites both sides of each burning victim.
- [x] **Backswing** (`backswing`) sweeps a smaller crescent the other way at the second hit.
- [x] **Third Cut** (`third_cut`) drives a vertical blade through the returning crescent on the heavier third hit.
- [x] **Scorched Floor** (`scorched_floor`) fixes the scorch at the target's original position and spans its full ground radius. A row of flames leaps from it on each of three landings.

## Skyfall

- [x] **Skyfall** (`skyfall`) lifts embers with the leap and drives a sword of fire into the impact point. Shards fly, six columns rise from the centre out, the stunned target sees stars and a crack cools on the floor.
- [x] **Crater** (`crater`) spreads the wave, columns and crack over the larger hit radius.
- [x] **Flame Columns** (`flame_columns`) raises two tall forked pillars over the low flames on each returning hit. A miss leaves the crack quiet.
- [x] **Heavy Landing** (`heavy_landing`) closes heavy clamps around each slowed fighter.
- [x] **Afterburn** (`afterburn`) sends curling flames up both sides of each burning fighter.
- [x] **Shockwave** (`shockwave`) carries a second, taller floor wave beyond the first as the enemies slide away.

## Ember Guard

- [x] **Ember Guard** (`ember_guard`) raises three heated plates into a curved shield with a diamond boss. A hit flares the wall and sends a ring out from its face. The shield and taunt marks carry the longer statuses.
- [x] **Banked Coals** (`banked_coals`) lifts paired healing crosses in alternating columns around the Knight for the mending duration.
- [x] **Bash Back** (`bash_back`) thrusts a second sheet of flame forward to the push radius.
- [x] **Kindle** (`kindle`) curls fire around each burning enemy as the shield strikes.
- [x] **Stagger** (`stagger`) breaks a sword at the hilt on each weakened enemy, tracking the push.
- [x] **Shared Wall** (`shared_wall`) fits a smaller shield to every living ally, facing the nearest enemy and following the ally.

## Whirl of Coals

- [x] **Whirl of Coals** (`whirl_of_coals`) draws coals inward before the spin. A hot point leads the spinning crescents over a dashed ellipse. Contact sparks pick out each blow and the heavy hit sends a floor wave both ways.
- [x] **Second Wind** (`second_wind`) reverses the rotation and extends paired blades through the three extra spins.
- [x] **Wave** (`wave`) carries the heavy blow to 3.5 tiles in a taller band.
- [x] **Bloodheat** (`bloodheat`) weaves healing crosses up through the spinning centre for the mending duration.
- [x] **Ring of Fire** (`ring_of_fire`) leaves a flickering ellipse with rising flame tips across the burning wave's radius.
- [x] **Last Ember** (`last_ember`) drives five white-tipped jets up over a final white-edged wave.

See `test_melee_choreography` for spark-free geometry and cancellation checks, and acceptance tests 143 and 146 for reach, timing, landings and cleanup.
