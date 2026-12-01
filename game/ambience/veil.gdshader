// The black over what the party has not seen: drawn over the darkness and the glow, it covers
// every world pixel by how far that pixel is from anything seen (AmbienceSeen's map, a tile a
// pixel, blended between tiles and cut into steps). The party's own light is not covered: its
// curve, dithered, is light.gdshaderinc's. The same formula is AmbienceMood.unveiled in
// GDScript; change both together.
shader_type canvas_item;
render_mode unshaded;

#include "res://game/ambience/light.gdshaderinc"

// How near each tile is to something seen (red), from world tile seen_origin, seen_size tiles.
uniform sampler2D seen : filter_linear, repeat_disable;
uniform vec2 seen_origin = vec2(0.0);
uniform vec2 seen_size = vec2(1.0);
uniform float steps = 3.0;
// The party's light: x, y in world pixels; z: how far it reaches; w: its full-strength core.
uniform vec4 party = vec4(0.0);

void fragment() {
	vec2 p = floor(world) + 0.5;
	vec2 cell = (p / tile_size - seen_origin) / seen_size;
	float near = 0.0;
	if (cell.x >= 0.0 && cell.y >= 0.0 && cell.x <= 1.0 && cell.y <= 1.0) {
		near = texture(seen, cell).r;
	}
	float shown = floor(near * steps + 0.5) / steps;
	float lit = dither(falloff(distance(p, party.xy), party.z, party.w), dither_threshold(p));
	COLOR = vec4(0.0, 0.0, 0.0, (1.0 - shown) * (1.0 - lit));
}
