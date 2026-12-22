shader_type canvas_item;
// Shows what is under this rect in square blocks: the shop behind the lane pick.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 area = vec2(100.0); // the rect's size
uniform float block = 18.0;
const int TAPS = 4; // each block averages 4 x 4 samples

void fragment() {
	vec2 at = UV * area;
	vec2 per = vec2(dFdx(SCREEN_UV.x) / dFdx(at.x), dFdy(SCREEN_UV.y) / dFdy(at.y));
	vec2 corner = floor(at / block) * block;
	vec3 sum = vec3(0.0);
	for (int y = 0; y < TAPS; y++) {
		for (int x = 0; x < TAPS; x++) {
			vec2 tap = min(corner + (vec2(float(x), float(y)) + 0.5) / float(TAPS) * block, area - 0.5);
			sum += texture(screen, SCREEN_UV + (tap - at) * per).rgb;
		}
	}
	COLOR = vec4(sum / float(TAPS * TAPS), 1.0);
}
