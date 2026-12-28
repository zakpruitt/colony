// A character's colours: a hero's moving material (HeroMaterial) on its lit pixels, a champion's
// gold lines, then a status's tint, a wind-up's glow and a hit's white over it all.
//
// `flash` turns it solid white while 1, keeping its shape. `tint` washes it toward a status's
// colour by `tint_share` (burning, bleeding), and `glow` lights it toward `glow_color`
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
//
// A hero that stands in mist (ReaperCompanion: `mist`) has it worked out here too, about its feet
// and by the companion's clock: a bank behind the figure, on a quad of its own, and a lower one
// before it, over the figure's dark pixels and beside it on the same quad. The robe's last rows
// and the end of its ribbon come apart into it. A flash whitens it as thinly as it stands.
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
// How thick the mist is, 0 for none; the corner of the pixel its hero's feet are on; its own
// seconds; and its colour.
uniform float mist : hint_range(0.0, 1.0) = 0.0;
uniform vec2 mist_feet = vec2(0.0);
uniform float mist_clock = 0.0;
uniform vec4 mist_colour : source_color = vec4(1.0);

// A pixel wears the material when its brightest channel is above this (a figure's) or
// OVERLAY_LIT (a ribbon's), unless it is near white: its darkest channel above NEAR_WHITE of its
// brightest. The Enforcer's ice is near white itself, so ICE_NEAR_WHITE lets its colour through and
// spares bone and its hot.
const float ACTOR_LIT = 0.5;
const float OVERLAY_LIT = 0.2;
const float NEAR_WHITE = 0.86;
const float ICE_NEAR_WHITE = 0.88;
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
// Horn: broad bands of light turn round the shell.
const float HORN_BAND = 19.0;
const float HORN_TURN = 6.0;
const vec3 HORN_SHINE = vec3(1.0, 1.0, 0.86);
const vec3 HORN_GOLD = vec3(1.0, 0.86, 0.4);
const vec3 HORN_DEEP = vec3(1.0, 0.4, 0.06);
// Scales: rows of them, each row set between those of the next, and a slow shine slides over them.
const float SCALE_ROW = 2.0;
const float SCALE_WIDTH = 4.0;
const float SCALES_EVERY = 23.0;
const float SCALES_SLIDE = 9.0;
const vec3 SCALES_SHINE = vec3(1.0, 1.0, 0.78);
const vec3 SCALES_EDGE = vec3(0.42, 0.6, 0.04);
// Moonlight: thin cloud goes slowly over it.
const float MOON_DRIFT = 0.35;
const float MOON_BRIGHT = 0.66;
const vec3 MOON_WHITE = vec3(0.95, 0.97, 1.0);
const vec3 MOON_PALE = vec3(0.72, 0.78, 1.0);
const vec3 MOON_DEEP = vec3(0.3, 0.34, 1.0);
// Ice: a hard shine slides over it, blue in the depths.
const float ICE_EVERY = 31.0;
const float ICE_SLIDE = 11.0;
const vec3 ICE_SHINE = vec3(0.8, 0.95, 1.0);
const vec3 ICE_DEEP = vec3(0.42, 0.74, 1.0);
// Wisp fire: it gutters like a lamp in a draught.
const float WISP_GUTTER = 7.0;
const float WISP_RISE = 4.2;
const vec3 WISP_WHITE = vec3(0.94, 1.0, 1.0);
const vec3 WISP_PALE = vec3(0.5, 1.0, 0.84);
const vec3 WISP_DEEP = vec3(0.04, 0.5, 0.78);
// Clockwork: its shine does not slide, it ticks.
const float CLOCK_EVERY = 23.0;
const float CLOCK_TICKS = 3.0;
const float CLOCK_STEP = 4.0;
const vec3 CLOCK_ROSE = vec3(1.0, 0.86, 0.94);
const vec3 CLOCK_DEEP = vec3(0.98, 0.42, 0.74);
// Leaf: light through leaves, drifting sideways.
const float LEAF_SCALE = 0.34;
const float LEAF_DRIFT = 3.0;
const vec3 LEAF_SUN = vec3(0.9, 1.0, 0.3);
const vec3 LEAF_SHADE = vec3(0.1, 0.72, 0.36);
// Wool: soft curls that stir.
const float WOOL_CURL = 0.42;
const float WOOL_RISE = 0.22;
const vec3 WOOL_WHITE = vec3(1.0, 0.98, 1.0);
const vec3 WOOL_PALE = vec3(0.9, 0.82, 1.0);
const vec3 WOOL_DEEP = vec3(0.56, 0.4, 1.0);
// Mist: how far each bank reaches to a side and up, where its middle is from the feet, and how
// thick it is; the front one drifts faster.
const vec2 MIST_BACK = vec2(22.0, 12.0);
const float MIST_BACK_AT = -1.0;
const float MIST_BACK_THICK = 1.05;
const vec2 MIST_FRONT = vec2(17.0, 6.0);
const float MIST_FRONT_AT = 1.0;
const float MIST_FRONT_THICK = 0.85;
const float MIST_FRONT_PACE = 1.3;
const float MIST_FRONT_FROM = 40.0;
// How bright mist is at its thinnest, as bright as a lit cave wall, on which it would show as holes
// if it were darker; and how much brighter where it is thick.
const vec2 MIST_LIT = vec2(0.32, 0.62);
// The share of a flash that mist takes where it is thickest; less where it is thinner.
const float MIST_FLASH = 0.6;
// The rows over the floor in which the robe comes apart, more and more; a pixel brighter than
// MIST_SPARES (an eye, the blade) shows through it all. The ribbon frays from MIST_RIBBON.x pixels
// behind the feet, all of the way at MIST_RIBBON.y more.
const float MIST_HEM = 11.0;
const float MIST_SPARES = 0.7;
const vec2 MIST_RIBBON = vec2(5.0, 24.0);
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

// The world's ordered dither (AmbienceMood.DITHER) at whole pixel `p`, between 0 and 1.
float dither(vec2 p) {
	int y = int(p.y) & 3;
	int across = (int(p.x) & 3) ^ y;
	int sixteenths = ((across & 1) << 3) | ((y & 1) << 2) | (across & 2) | (y >> 1);
	return (float(sixteenths) + 0.5) / 16.0;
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

vec3 horn(vec3 c, vec2 p, float t) {
	float s = mod(p.x * 0.8 + p.y * 0.5 - t * HORN_TURN, HORN_BAND);
	if (s < 1.8) {
		return tone(c, HORN_SHINE, 0.85);
	} else if (s < 5.0) {
		return tone(c, HORN_GOLD, 0.6);
	} else if (s > 13.0) {
		return tone(c, HORN_DEEP, 0.6);
	}
	return c;
}

vec3 scales(vec3 c, vec2 p, float t) {
	float s = mod(p.x * 0.6 + p.y - t * SCALES_SLIDE, SCALES_EVERY);
	float e = mod(p.x + SCALE_ROW * mod(floor(p.y / SCALE_ROW), 2.0), SCALE_WIDTH);
	if (s < 2.0) {
		return tone(c, SCALES_SHINE, 0.8);
	} else if (e < 1.0) {
		return tone(c, SCALES_EDGE, 0.65);
	}
	return c;
}

vec3 moonlight(vec3 c, vec2 p, float t) {
	float n = vnoise(vec2(p.x * 0.09 + t * MOON_DRIFT, p.y * 0.16 + 7.0));
	if (n > 0.68 && max(c.r, max(c.g, c.b)) > MOON_BRIGHT) {
		return tone(c, MOON_WHITE, 0.85);
	} else if (n > 0.55) {
		return tone(c, MOON_PALE, 0.6);
	} else if (n < 0.34) {
		return tone(c, MOON_DEEP, 0.7);
	}
	return c;
}

vec3 ice(vec3 c, vec2 p, float t) {
	float s = mod(p.x * 0.7 + p.y - t * ICE_SLIDE, ICE_EVERY);
	float n = vnoise(vec2(p.x * 0.16, p.y * 0.2 + 3.0));
	if (s < 2.2) {
		return tone(c, vec3(1.0), 0.95);
	} else if (s < 5.0) {
		return tone(c, ICE_SHINE, 0.7);
	} else if (n < 0.36) {
		return tone(c, ICE_DEEP, 0.6);
	}
	return c;
}

vec3 wisp_fire(vec3 c, vec2 p, float t) {
	float g = vnoise(vec2(t * WISP_GUTTER, 3.0)) * 0.5
			+ vnoise(vec2(p.x * 0.3 + 9.0, p.y * 0.34 + t * WISP_RISE));
	if (g > 0.92) {
		return tone(c, WISP_WHITE, 0.85);
	} else if (g > 0.72) {
		return c;
	} else if (g < 0.5) {
		return tone(c, WISP_DEEP, 0.75);
	}
	return tone(c, WISP_PALE, 0.55);
}

vec3 clockwork(vec3 c, vec2 p, float t) {
	float s = mod(p.x + p.y - floor(t * CLOCK_TICKS) * CLOCK_STEP, CLOCK_EVERY);
	if (s < 2.0) {
		return tone(c, vec3(1.0), 0.9);
	} else if (s < 6.0) {
		return tone(c, CLOCK_ROSE, 0.6);
	} else if (s > 16.0) {
		return tone(c, CLOCK_DEEP, 0.55);
	}
	return c;
}

vec3 leaf(vec3 c, vec2 p, float t) {
	float n = vnoise(vec2(p.x - t * LEAF_DRIFT, p.y + sin(t * 0.8 + p.x * 0.2)) * LEAF_SCALE);
	if (n > 0.6) {
		return tone(c, LEAF_SUN, 0.8);
	} else if (n < 0.4) {
		return tone(c, LEAF_SHADE, 0.75);
	}
	return c;
}

vec3 wool(vec3 c, vec2 p, float t) {
	float n = vnoise(vec2(p.x * WOOL_CURL + sin(t * 0.8) * 0.4, p.y * WOOL_CURL + t * WOOL_RISE));
	if (n > 0.7) {
		return tone(c, WOOL_WHITE, 0.85);
	} else if (n > 0.52) {
		return tone(c, WOOL_PALE, 0.6);
	} else if (n < 0.32) {
		return tone(c, WOOL_DEEP, 0.6);
	}
	return c;
}

// How thick a bank of mist that reaches `size` to a side and up is at `t` seconds, `off` pixels
// from its middle and `high` over the floor's first row, in the world's column `x`; 0 where it
// shows nothing.
float bank(float x, float off, float high, vec2 size, float thick, float t) {
	float ends = 1.0 - pow(abs(off) / size.x, 2.4);
	float top = size.y * (0.42 + 0.75 * vnoise(vec2(x * 0.07 - t * 0.5, 31.0 + t * 0.2)));
	if (ends <= 0.0 || high < 0.0 || high >= top) {
		return 0.0;
	}
	float n = 0.8 * vnoise(vec2(x * 0.09 - t * 0.6, high * 0.26 + t * 0.14))
			+ 0.4 * vnoise(vec2(x * 0.23 + t * 0.35, high * 0.42 + 9.0));
	float here = n * ends * thick * (1.0 - high / top);
	return here < 0.12 + 0.34 * dither(vec2(x, high)) ? 0.0 : here;
}

// The colour of mist that is `thick`.
vec3 mist_at(float thick) {
	return mist_colour.rgb * (MIST_LIT.x + MIST_LIT.y * thick);
}

// The colour `c` in the mist, `at` whole pixels from the one its hero's feet are on, or no colour
// (w of 0) where the mist has taken the pixel; `behind` on the quad behind the figure. `veil` is
// how thick the mist is that shows in its place, 0 where none does.
vec4 in_mist(vec3 c, vec2 at, bool behind, out float veil) {
	veil = 0.0;
	float x = at.x + floor(mist_feet.x / material_pixel);
	float high = -at.y;
	float t = mist_clock;
	if (material_overlay) {
		float along = clamp((abs(at.x) - MIST_RIBBON.x) / MIST_RIBBON.y, 0.0, 1.0);
		float whole = 0.6 * vnoise(vec2(x * 0.5 + t * 2.0, high * 0.5)) + 0.4 * dither(vec2(x, high));
		return vec4(c, whole < (along - 0.2) * 0.9 * mist ? 0.0 : 1.0);
	}
	float front = bank(x, at.x - MIST_FRONT_AT, high, MIST_FRONT, MIST_FRONT_THICK * mist,
			t * MIST_FRONT_PACE + MIST_FRONT_FROM);
	if (behind) {
		float back = bank(x, at.x - MIST_BACK_AT, high, MIST_BACK, MIST_BACK_THICK * mist, t);
		veil = front > 0.0 ? front : back;
		return vec4(mist_at(veil), veil > 0.0 ? 1.0 : 0.0);
	}
	if (max(c.r, max(c.g, c.b)) > MIST_SPARES) {
		return vec4(c, 1.0);
	}
	float down = clamp((MIST_HEM - 1.0 - high) / MIST_HEM, 0.0, 1.0);
	if (vnoise(vec2(x * 0.4 + t * 0.8, -high * 0.3 - t * 1.3)) < down * down * 1.05 * mist) {
		return vec4(c, 0.0);
	}
	veil = front;
	return vec4(front > 0.0 ? mist_at(front) : c, 1.0);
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
	float white = hero_material == 11 ? ICE_NEAR_WHITE : NEAR_WHITE;
	if (!is_lit(c) || min(c.r, min(c.g, c.b)) > white * bright) {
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
			return sound(c, p, t);
		case 6:
			return data(c, p, t);
		case 7:
			return spirit(c, p, t);
		case 8:
			return horn(c, p, t);
		case 9:
			return scales(c, p, t);
		case 10:
			return moonlight(c, p, t);
		case 11:
			return ice(c, p, t);
		case 12:
			return wisp_fire(c, p, t);
		case 13:
			return clockwork(c, p, t);
		case 14:
			return leaf(c, p, t);
		case 15:
			return wool(c, p, t);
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
	// The quad behind a hero in mist is drawn in a colour no pixel has.
	bool behind = shade.r < 0.0;
	if (hero_material != 0 && material_turn == 0.0) {
		shade = worn(shade, floor(world_spot / material_pixel), TIME);
	} else if (hero_material != 0) {
		vec3 own = turned(shade, -material_turn);
		vec3 painted = worn(own, floor(world_spot / material_pixel), TIME);
		shade = painted == own ? shade : turned(painted, material_turn);
	}
	float veil = 0.0;
	if (behind || mist > 0.0) {
		vec4 seen = in_mist(shade, floor((world_spot - mist_feet) / material_pixel), behind, veil);
		lit = shade == seen.rgb ? lit : is_lit(seen.rgb);
		shade = seen.rgb;
		COLOR.a *= seen.a;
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
	if (veil > 0.0) {
		white = flash * min(veil, 1.0) * MIST_FLASH;
	}
	COLOR = vec4(mix(shade, vec3(1.0), white), COLOR.a);
}
