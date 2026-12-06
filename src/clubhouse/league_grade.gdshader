shader_type canvas_item;
// Owner, 2026-12-06: the Clubhouse's colours follow the League highlighted on the
// carousel. Its dark, quiet tones (the room, the panels, their borders) take the
// League's room colour by a per-channel gain; text, brass, art and anything
// colourful keep their own, and so do the League cards (their rounded rects, inside
// the carousel's visible area), which wear their own League's dress.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec3 gain = vec3(1.0);
uniform vec2 size = vec2(1.0); // the grade's own size, in pixels
uniform vec4 clip = vec4(0.0); // the cards' visible area: x0, y0, x1, y1
uniform vec4 cards[4]; // each card: x0, y0, x1, y1 (unused ones are empty)
uniform float radii[4];

float card(vec2 p, vec4 r, float radius) {
	vec2 half_size = (r.zw - r.xy) * 0.5;
	if (half_size.x <= 0.0) return 0.0;
	vec2 q = abs(p - (r.xy + r.zw) * 0.5) - half_size + radius;
	return step(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius, 0.0);
}

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	vec2 p = UV * size;
	float keep = 0.0;
	for (int i = 0; i < 4; i++) keep = max(keep, card(p, cards[i], radii[i]));
	keep *= step(clip.x, p.x) * step(p.x, clip.z) * step(clip.y, p.y) * step(p.y, clip.w);
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float dark = 1.0 - smoothstep(0.24, 0.44, hi);
	float quiet = 1.0 - smoothstep(0.10, 0.22, hi - lo);
	COLOR = vec4(mix(c, clamp(c * gain, 0.0, 1.0), dark * quiet * (1.0 - keep)), 1.0);
}
