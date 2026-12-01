// The light of the labyrinth, shared by darkness.gdshader (which multiplies the world by it),
// glow.gdshader (which adds a little of the lamps' colour on top, so dark back walls look lit)
// and veil.gdshader (which leaves the party's light uncovered). The same formula is
// AmbienceMood.falloff, dithered and light_at in GDScript; change both together.

const int MAX_LIGHTS = 32;

// x, y: where the light is in world pixels; z: how far it reaches; w: its full-strength core.
uniform vec4 light_shape[MAX_LIGHTS];
// rgb: the light's colour times its strength.
uniform vec4 light_color[MAX_LIGHTS];
uniform int light_count = 0;
// How many even levels a light's strength is drawn in (AmbienceMood.LEVELS).
uniform float levels = 16.0;
// How much light reaches each tile of the built levels (red, one pixel per tile), from tile row
// exposure_origin.y down, exposure_size tiles; earth_exposure outside it. Read per tile.
uniform sampler2D exposure : filter_nearest, repeat_disable;
uniform vec2 exposure_origin = vec2(0.0);
uniform vec2 exposure_size = vec2(1.0);
uniform float earth_exposure = 0.0;
uniform float tile_size = 16.0;
uniform float level_pixels = 256.0;
uniform float levels_per_stratum = 5.0;
// Spec 054: a stage shown as its own place has one stratum (its area's look), or -1 for the
// stratum by depth; and no sky: rows above sky_line are open sky.
uniform int zone_band = -1;
uniform float sky_line = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// The 4x4 ordered dither, row by row, in sixteenths (AmbienceMood.DITHER).
const float DITHER[16] = {
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
};

// How much of a light reaches distance d from it: all within core, then the smooth curve
// a * a * (3 - 2a), a the share of the way in from reach, to none at reach.
float falloff(float d, float reach, float core) {
	if (reach <= core || d >= reach) {
		return 0.0;
	}
	float a = 1.0 - max(d - core, 0.0) / (reach - core);
	return a * a * (3.0 - 2.0 * a);
}

// The dither's threshold at pixel centre p, 0 to 1. Laid on world pixels, so the pattern stays
// on the wall as the camera moves.
float dither_threshold(vec2 p) {
	vec2 cell = mod(floor(p), 4.0);
	return (DITHER[int(cell.y) * 4 + int(cell.x)] + 0.5) / 16.0;
}

// strength cut to one of the even levels: the one below, or above where the share past it is
// over the pixel's threshold (dither_threshold).
float dither(float strength, float threshold) {
	float scaled = clamp(strength, 0.0, 1.0) * levels;
	float lower = floor(scaled);
	return (lower + (scaled - lower > threshold ? 1.0 : 0.0)) / levels;
}

// The earth stratum (0 loam, 1 clay, 2 stone, 3 deep) at world row y, as the earth is drawn.
int stratum_at(float y) {
	if (zone_band >= 0) {
		return zone_band;
	}
	return int(mod(floor(floor(y / level_pixels) / levels_per_stratum), 4.0));
}

// The share of the lamps' light that reaches pixel centre p: its tile's.
float share_at(vec2 p) {
	vec2 cell = (floor(p / tile_size) - exposure_origin + 0.5) / exposure_size;
	if (cell.x >= 0.0 && cell.y >= 0.0 && cell.x <= 1.0 && cell.y <= 1.0) {
		return texture(exposure, cell).r;
	}
	return earth_exposure;
}

// The lamps' light at pixel centre p, whose tile takes share of it: each light's curve raised to
// power, dithered. Where pools overlap the strongest wins, channel by channel. A light with a
// core (the party's) lights open space only, and only when with_core is set.
vec3 lamps(vec2 p, float power, float share, bool with_core) {
	vec3 total = vec3(0.0);
	float threshold = dither_threshold(p);
	for (int i = 0; i < MAX_LIGHTS; i++) {
		if (i >= light_count) {
			break;
		}
		float reach = light_shape[i].z;
		float core = light_shape[i].w;
		float taken = share;
		if (core > 0.0) {
			taken = (with_core && share >= 1.0) ? 1.0 : 0.0;
		}
		float d = distance(p, light_shape[i].xy);
		if (d < reach) {
			float strength = dither(pow(falloff(d, reach, core), power), threshold);
			total = max(total, light_color[i].rgb * strength * taken);
		}
	}
	return total;
}
