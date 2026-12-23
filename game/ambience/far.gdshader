// What is seen through the holes in a back wall: the area's square of far.png, repeated both ways
// and laid on the world's pixels, moved by shift (AmbienceBackdrop.look_from) as the camera moves,
// so it slides behind the wall. The hole drawn is the mask: only its alpha is read.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D far : filter_nearest, repeat_disable;
// The square's side in pixels, and which of the sheet's squares is the area's.
uniform float side = 64.0;
uniform float square = 0.0;
uniform vec2 shift = vec2(0.0);

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 at = mod(floor(world) + shift, side) + 0.5;
	at.x += square * side;
	COLOR = vec4(texture(far, at / vec2(textureSize(far, 0))).rgb, COLOR.a);
}
