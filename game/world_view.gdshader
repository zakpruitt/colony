shader_type canvas_item;
// Shows a picture enlarged by any amount with crisp pixels: each of its pixels is flat, and a screen
// pixel that one of their edges crosses mixes the two by how much of each it covers. The picture is
// read with linear filtering, which does the mixing: the point read is held to the middle of a pixel
// except within half a screen pixel of an edge.

// How many screen pixels one pixel of the picture is, across and down; at least 1.
uniform vec2 shown_scale = vec2(1.0);

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	vec2 edge = floor(at + 0.5);
	vec2 past = clamp((at - edge) * shown_scale, -0.5, 0.5);
	COLOR = texture(TEXTURE, (edge + past) * TEXTURE_PIXEL_SIZE);
}
