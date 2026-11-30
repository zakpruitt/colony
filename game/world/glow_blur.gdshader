// One direction of a separable gaussian blur of the picture of what glows, drawn by a Sprite2D
// that fills one pass's SubViewport (WorldGlow). Taps are one texel of the source apart, so no
// lit pixel is ever stepped over, however small the pass it writes.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D source : filter_linear, repeat_disable;
// The way it blurs, one texel of the source per unit.
uniform vec2 direction = vec2(1.0, 0.0);
// The gaussian's sigma, in texels of the source.
uniform float sigma = 2.0;
// True for the first pass, which reads the picture itself: each texel's colour is weighed by its
// alpha, so a transparent pixel adds no haze whatever colour it holds.
uniform bool by_alpha = false;
// True when the pass writes a quarter of the source's size: each tap is the mean of two taps a
// texel either side across the blur, which between them cover the four source rows (or columns)
// that make one written pixel.
uniform bool quarter = false;

vec3 tap(vec2 uv) {
	vec4 c = texture(source, uv);
	return by_alpha ? c.rgb * c.a : c.rgb;
}

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(source, 0));
	vec2 along = direction * texel;
	vec2 across = vec2(direction.y, direction.x) * texel;
	int reach = int(ceil(sigma * 2.5));
	vec3 sum = vec3(0.0);
	float total = 0.0;
	for (int i = -reach; i <= reach; i++) {
		float d = float(i);
		float g = exp(-d * d / (2.0 * sigma * sigma));
		vec2 at = UV + along * d;
		vec3 c = quarter ? 0.5 * (tap(at - across) + tap(at + across)) : tap(at);
		sum += c * g;
		total += g;
	}
	COLOR = vec4(sum / total, 1.0);
}
