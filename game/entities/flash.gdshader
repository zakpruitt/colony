// A character's colours: a hero's moving material (HeroMaterial) on its lit pixels, a champion's
// gold lines, then a status's tint, a wind-up's glow and a hit's white over it all.
//
// `flash` turns it solid white while 1, keeping its shape. `tint` washes it toward a status's
// colour by `tint_share` (burning, bleeding, chilled), and `glow` lights it toward `glow_color`
// while it winds up an action. On a Deepglow figure (`keep_dark`) the tint and the glow wash only
// its lit pixels; its dark ones (`fill`, `mid`, a `_dim`, the rim) take their hue at their own
// brightness, so a black figure stays black and its rim takes their colour, and a flash moves
// them only DARK_FLASH of the way to white, so a struck black figure is dark grey, not a white
// blot over whatever is drawn on it.
//
// The material is worked out per pixel from where the pixel is in the world, in whole world
// pixels, and from the engine's TIME, so its pattern stays put as the hero walks through it, is
// never mirrored, and moves in real time, not the game's. Each material's patterns,
// speeds and tones are the constants under it; `tone` keeps a pixel's brightest channel as it
// colours it, scaled by the target's own, so a dim pixel stays dim.
//
// A hero in a colourway (`material_turn`, in turns of the colour wheel) has its lit pixels in the
// colourway's colours: the material is worked out on them turned back to the class's hue, and
// every colour it paints is turned on again, its brightness kept; a pixel it leaves alone stays
// exactly as drawn.
//
// A hero in an effect (HeroEffects: `hero_effect`, on its `effect_beat`) has it worn over the
// colours the material leaves, on every pixel brighter than the figure's black: Prism turns them
// through the colour wheel, their saturation and brightness kept; Neon saturates and brightens its
// lit lines, lifts its dark coloured ones (the rim, a _dim) further, and flickers it all. Both
// run on the engine's TIME; the numbers they share with HeroEffects are its constants of the same
// names.
shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_share : hint_range(0.0, 1.0) = 0.0;
// True on a Deepglow figure: a status's tint, a glow and a flash keep its dark pixels dark.
uniform bool keep_dark = false;
uniform vec4 glow_color : source_color = vec4(1.0);
uniform float glow : hint_range(0.0, 1.0) = 0.0;
// HeroMaterial.Kind: 0 draws the colours as they are.
uniform int hero_material = 0;
// True on a ribbon: its pixels are lit from OVERLAY_LIT up, as the sheet's overlay is.
uniform bool material_overlay = false;
// Canvas units to a world pixel: more than 1 only where a figure is shown bigger than the world.
uniform float material_pixel = 1.0;
// How far round the colour wheel the material's colours are turned, in turns: 0 for none.
uniform float material_turn = 0.0;
// HeroEffects.Kind: 0 wears none. A hero's beat, in cycles of its effect.
uniform int hero_effect = 0;
uniform float effect_beat = 0.0;
// A champion's lit lines, taken `champion_share` of the way to `champion_gold` (its crown's gold):
// 0 for any other figure. Its dark lines, and so its shading, are left as drawn.
uniform vec4 champion_gold : source_color = vec4(1.0);
uniform float champion_share : hint_range(0.0, 1.0) = 0.0;

// A pixel wears the material when its brightest channel is above this (a figure's) or
// OVERLAY_LIT (a ribbon's), unless it is near white: its darkest channel above NEAR_WHITE of its
// brightest.
const float ACTOR_LIT = 0.5;
const float OVERLAY_LIT = 0.2;
const float NEAR_WHITE = 0.86;
// The share of a flash a dark pixel of a Deepglow figure takes.
const float DARK_FLASH = 0.08;

// Molten: tongues of heat rise; red where it cools, yellow to white where it is hottest.
const vec2 MOLTEN_SCALE = vec2(0.45, 0.28);
const float MOLTEN_RISE = 16.0;
const float MOLTEN_FLICKER = 0.16;
const vec3 MOLTEN_WHITE = vec3(1.0, 0.97, 0.72);
const vec3 MOLTEN_YELLOW = vec3(1.0, 0.8, 0.22);
const vec3 MOLTEN_RED = vec3(0.95, 0.2, 0.08);
// Starlight: a slow drift between violet and cyan, with stars that twinkle in it.
const float STAR_SHARE = 0.17;
const float STAR_SCALE = 0.17;
const vec2 STAR_DRIFT = vec2(2.0, -1.2);
const vec3 STAR_CYAN = vec3(0.42, 0.95, 1.0);
const vec3 STAR_VIOLET = vec3(0.56, 0.4, 1.0);
// Blood: it beats twice like a heart, and drops run down it.
const float BLOOD_BEAT = 1.3;
const float BLOOD_FALL = 13.0;
const float BLOOD_GAP = 11.0;
const vec3 BLOOD_DROP = vec3(1.0, 0.5, 0.56);
const vec3 BLOOD_DARK = vec3(0.6, 0.03, 0.15);
const vec3 BLOOD_PULSE = vec3(1.0, 0.62, 0.66);
// Gilt: polished gold over amber, and a diagonal shine that sweeps across it.
const float GILT_EVERY = 64.0;
const float GILT_SWEEP = 34.0;
const vec3 GILT_SHINE = vec3(1.0, 0.98, 0.84);
const vec3 GILT_AMBER = vec3(1.0, 0.62, 0.2);
// Leaf: light through leaves, dappled and stirring in a breeze, drifting sideways.
const float LEAF_SCALE = 0.34;
const float LEAF_DRIFT = 3.0;
const vec3 LEAF_LIME = vec3(0.9, 1.0, 0.3);
const vec3 LEAF_GREEN = vec3(0.1, 0.72, 0.36);
// Sound: a wave travels through it in steps, and it all jumps on the beat.
const float SOUND_STEPS = 9.0;
const float SOUND_BEATS = 2.2;
const vec3 SOUND_PEACH = vec3(1.0, 0.82, 0.62);
const vec3 SOUND_VIOLET = vec3(0.7, 0.36, 1.0);
// Data: cells of ones and zeros scroll up through it; the rest of its colour is darker.
const vec2 DATA_CELL = vec2(4.0, 6.0);
const float DATA_RISE = 9.0;
const float DATA_LIT = 0.45;
const float DATA_DIM = 0.62;
// Spirit smoke: slow curls rise through it, pale where they are thick.
const vec3 SPIRIT_PALE = vec3(0.93, 0.86, 1.0);
const vec3 SPIRIT_DEEP = vec3(0.4, 0.16, 0.86);
// The effects' numbers, HeroEffects' own (its comments say what each is).
const float EFFECT_DARK = 0.2;
const float PRISM_SECONDS = 8.0;
const float NEON_CYCLE = 4.0;
const float NEON_DIPS_FROM = 2.4;
const float NEON_DIPS_SPREAD = 0.5;
const float NEON_SHIFT = 0.618034;
const float NEON_DIP_EVERY = 0.4;
const float NEON_DIP = 0.1;
const float NEON_LOW = 0.45;
const float NEON_GREY = 0.1;
const float NEON_SATURATE = 0.6;
const float NEON_BRIGHTEN = 1.25;
const float NEON_RIM = 1.8;
// Moves a whole pixel's coordinates clear of zero before they are hashed as unsigned numbers.
const int HASH_SHIFT = 1048576;

varying vec2 world_spot;

void vertex() {
	world_spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// A whole pixel's hash, from 0 up to 1.
float hash2(float x, float y) {
	uint n = uint(int(x) + HASH_SHIFT) * 374761393u + uint(int(y) + HASH_SHIFT) * 668265263u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	n = n ^ (n >> 16u);
	return float(n >> 8u) / 16777216.0;
}

// Value noise over hash2, blended smoothly between whole points.
float vnoise(vec2 at) {
	vec2 whole = floor(at);
	vec2 part = at - whole;
	part = part * part * (3.0 - 2.0 * part);
	float low = mix(hash2(whole.x, whole.y), hash2(whole.x + 1.0, whole.y), part.x);
	float high = mix(hash2(whole.x, whole.y + 1.0), hash2(whole.x + 1.0, whole.y + 1.0), part.x);
	return mix(low, high, part.y);
}

vec3 tone(vec3 colour, vec3 to, float share) {
	return mix(colour, to * max(colour.r, max(colour.g, colour.b)), share);
}

vec3 molten(vec3 c, vec2 p, float t) {
	float n = vnoise(vec2(p.x, p.y + t * MOLTEN_RISE) * MOLTEN_SCALE);
	n += MOLTEN_FLICKER * sin(t * 11.0 + p.x * 1.3);
	if (n > 0.8) {
		return tone(c, MOLTEN_WHITE, 0.85);
	} else if (n > 0.56) {
		return tone(c, MOLTEN_YELLOW, 0.75);
	} else if (n < 0.32) {
		return tone(c, MOLTEN_RED, 0.8);
	}
	return c;
}

vec3 starlight(vec3 c, vec2 p, float t) {
	float s = hash2(p.x, p.y);
	if (s < STAR_SHARE && sin(t * (2.0 + s * 28.0) + s * 90.0) > 0.7) {
		return tone(c, vec3(1.0), 0.9);
	}
	float n = vnoise((p + t * STAR_DRIFT) * STAR_SCALE);
	if (n > 0.58) {
		return tone(c, STAR_CYAN, 0.75);
	} else if (n < 0.42) {
		return tone(c, STAR_VIOLET, 0.8);
	}
	return c;
}

vec3 blood(vec3 c, vec2 p, float t) {
	float b = mod(t, BLOOD_BEAT) / BLOOD_BEAT;
	float first = exp(-pow((b - 0.08) / 0.045, 2.0));
	float second = 0.7 * exp(-pow((b - 0.27) / 0.055, 2.0));
	float beat = max(first, second);
	float d = mod(p.y - t * BLOOD_FALL + hash2(p.x, 17.0) * 31.0, BLOOD_GAP);
	if (d < 1.2) {
		c = tone(c, BLOOD_DROP, 0.85);
	} else if (d >= 4.5) {
		c = tone(c, BLOOD_DARK, 0.6);
	}
	return beat > 0.05 ? mix(c, BLOOD_PULSE, beat * 0.55) : c;
}

vec3 gilt(vec3 c, vec2 p, float t) {
	float s = mod(p.x + p.y * 0.6 - t * GILT_SWEEP, GILT_EVERY);
	if (s < 2.0) {
		return tone(c, vec3(1.0), 0.95);
	} else if (s < 5.0) {
		return tone(c, GILT_SHINE, 0.6);
	}
	return vnoise(vec2(p.x * 0.3, p.y * 0.3 + t * 0.4)) < 0.4 ? tone(c, GILT_AMBER, 0.7) : c;
}

vec3 leaf(vec3 c, vec2 p, float t) {
	float n = vnoise(vec2(p.x - t * LEAF_DRIFT, p.y + sin(t * 0.8 + p.x * 0.2)) * LEAF_SCALE);
	if (n > 0.6) {
		return tone(c, LEAF_LIME, 0.8);
	} else if (n < 0.4) {
		return tone(c, LEAF_GREEN, 0.75);
	}
	return c;
}

vec3 sound(vec3 c, vec2 p, float t) {
	float pulse = pow(1.0 - fract(t * SOUND_BEATS), 3.0);
	float w = sin(p.x * 0.8 - floor(t * SOUND_STEPS) * 0.9 + sin(p.y * 0.5));
	if (w > 0.7) {
		c = tone(c, SOUND_PEACH, 0.8);
	} else if (w < -0.75) {
		c = tone(c, SOUND_VIOLET, 0.8);
	}
	return pulse > 0.05 ? mix(c, vec3(1.0), pulse * 0.3) : c;
}

// True where a digit's pixel is lit: a cell is a 1 or a 0, its column offset and wobbling.
bool data_on(vec2 p, float t) {
	float xx = p.x + round(sin(p.y * 0.35 + t * 2.2));
	float cx = floor(xx / DATA_CELL.x);
	float lx = mod(xx, DATA_CELL.x);
	float yy = floor(p.y + t * DATA_RISE + hash2(cx, 91.0) * 40.0);
	float cy = floor(yy / DATA_CELL.y);
	float ly = mod(yy, DATA_CELL.y);
	if (lx == 3.0 || ly == 5.0) {
		return false;
	}
	if (hash2(cx, cy) < 0.5) {
		return lx == 1.0 || (lx == 0.0 && ly == 1.0);
	}
	return lx != 1.0 || ly == 0.0 || ly == 4.0;
}

vec3 data(vec3 c, vec2 p, float t) {
	return data_on(p, t) ? mix(c, vec3(1.0), DATA_LIT) : c * DATA_DIM;
}

vec3 spirit(vec3 c, vec2 p, float t) {
	float n = sin(p.y * 0.55 + t * 1.6 + sin(p.x * 0.5 + t * 0.7) * 1.8);
	n += 0.5 * (vnoise(vec2(p.x, p.y + t * 5.0) * 0.3) - 0.5);
	if (n > 0.62) {
		return tone(c, SPIRIT_PALE, 0.8);
	} else if (n < -0.68) {
		return tone(c, SPIRIT_DEEP, 0.75);
	}
	return c;
}

// `c` as hue, saturation and brightness (its brightest channel), each from 0 up to 1.
vec3 hsv_of(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

// The colour of hue, saturation and brightness `hsv`.
vec3 rgb_of(vec3 hsv) {
	vec3 wheel = abs(fract(hsv.x + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	vec3 back = clamp(wheel - 1.0, 0.0, 1.0);
	return hsv.z * mix(vec3(1.0), back, hsv.y);
}

// `c` turned `turns` round the colour wheel, its brightest channel and its saturation kept.
vec3 turned(vec3 c, float turns) {
	vec3 hsv = hsv_of(c);
	hsv.x = fract(hsv.x + turns);
	return rgb_of(hsv);
}

// True where `c` is one of the figure's lit pixels (a ribbon's, lit from lower down), not its
// black, its dim colours or its rim.
bool is_lit(vec3 c) {
	return max(c.r, max(c.g, c.b)) > (material_overlay ? OVERLAY_LIT : ACTOR_LIT);
}

// The colour `c` of the whole world pixel `p` shows at `t` seconds, in the material worn.
vec3 worn(vec3 c, vec2 p, float t) {
	float bright = max(c.r, max(c.g, c.b));
	if (!is_lit(c) || min(c.r, min(c.g, c.b)) > NEAR_WHITE * bright) {
		return c;
	}
	switch (hero_material) {
		case 1:
			return molten(c, p, t);
		case 2:
			return starlight(c, p, t);
		case 3:
			return blood(c, p, t);
		case 4:
			return gilt(c, p, t);
		case 5:
			return leaf(c, p, t);
		case 6:
			return sound(c, p, t);
		case 7:
			return data(c, p, t);
		case 8:
			return spirit(c, p, t);
	}
	return c;
}

// How bright Neon leaves the figure at `t` seconds: steady, but for two or three quick dips late
// in each cycle (two, then three), where they begin moving on from cycle to cycle.
float neon_light(float t) {
	float at = t / NEON_CYCLE + effect_beat;
	float cycle = floor(at);
	float dips_from = NEON_DIPS_FROM + NEON_DIPS_SPREAD * fract(cycle * NEON_SHIFT);
	float into = (at - cycle) * NEON_CYCLE - dips_from;
	float dips = 2.0 + mod(cycle, 2.0);
	if (into < 0.0 || into >= dips * NEON_DIP_EVERY) {
		return 1.0;
	}
	return mod(into, NEON_DIP_EVERY) < NEON_DIP ? NEON_LOW : 1.0;
}

// The colour `c` shows at `t` seconds in the effect worn; the figure's black as it is.
vec3 effected(vec3 c, float t) {
	float bright = max(c.r, max(c.g, c.b));
	if (bright <= EFFECT_DARK) {
		return c;
	}
	if (hero_effect == 1) {
		return turned(c, t / PRISM_SECONDS + effect_beat);
	}
	vec3 hsv = hsv_of(c);
	float push = smoothstep(NEON_GREY, NEON_GREY * 3.0, hsv.y) * NEON_SATURATE;
	hsv.y = mix(hsv.y, 1.0, push);
	hsv.z = min(hsv.z * (is_lit(c) ? NEON_BRIGHTEN : NEON_RIM), 1.0) * neon_light(t);
	return rgb_of(hsv);
}

void fragment() {
	// COLOR already holds the texture's colour (times modulate); sampling TEXTURE again would
	// square every colour and push the sprite off the palette.
	vec3 shade = COLOR.rgb;
	// Whether the sheet's pixel is lit, before a material brightens or darkens it.
	bool lit = is_lit(shade);
	if (hero_material != 0 && material_turn == 0.0) {
		shade = worn(shade, floor(world_spot / material_pixel), TIME);
	} else if (hero_material != 0) {
		vec3 own = turned(shade, -material_turn);
		vec3 painted = worn(own, floor(world_spot / material_pixel), TIME);
		shade = painted == own ? shade : turned(painted, material_turn);
	}
	if (hero_effect != 0) {
		shade = effected(shade, TIME);
	}
	if (lit) {
		shade = mix(shade, champion_gold.rgb, champion_share);
	}
	float white = flash;
	if (keep_dark && !lit) {
		shade = tone(shade, tint.rgb, tint_share);
		shade = tone(shade, glow_color.rgb, glow);
		white *= DARK_FLASH;
	} else {
		shade = mix(shade, tint.rgb, tint_share);
		shade = mix(shade, glow_color.rgb, glow);
	}
	COLOR = vec4(mix(shade, vec3(1.0), white), COLOR.a);
}
