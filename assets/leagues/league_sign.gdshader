shader_type spatial;
// UI-54 (owner, 2026-12-01: "if you're going to have them, they need to be
// thematically stylized to fit each league"). The Division sign's board, drawn in
// code on a pixel grid so it reads as the game's pixel art. Static: the room's
// contract is no animated lighting (J22L02ENV), so bulbs and tubes are simply lit.
// style: 0 House marquee, 1 Neon tubes, 2 Salvage plate, 3 Royal velvet (E22-L04),
// 4 Spectral frost (E22-L05), 5 Foundry cast iron (E22-L06), 6 Nature oak (E22-L07).
render_mode unshaded, cull_disabled;

uniform int style = 0;
uniform vec2 grid = vec2(186.0, 66.0); // texels across and down
uniform bool championship = false;
uniform float subtitle_row = 0.67; // the Division line's height, as a share of the board
uniform float subtitle_half = 0.27; // half the Division line's width, as a share

vec3 lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 hex(int h) { return lin(vec3(float((h >> 16) & 255), float((h >> 8) & 255), float(h & 255)) / 255.0); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}
float rbox(vec2 p, vec2 c, vec2 h, float r) {
	vec2 q = abs(p - c) - h + r;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

// A bowling pin, 7 texels wide and 17 tall, its top at `top`: 0 outside, 1 body,
// 2 the red neck stripe, 3 the shaded side.
int pin_at(vec2 t, vec2 top) {
	vec2 d = t - top;
	if (d.y < 0.0 || d.y > 16.0) return 0;
	float hw = d.y < 4.0 ? 2.0 - (d.y < 1.0 ? 1.0 : 0.0) : d.y < 7.0 ? 1.0 : d.y < 9.0 ? 2.0 : d.y < 14.0 ? 3.0 : 2.0;
	if (abs(d.x) > hw) return 0;
	if (d.y >= 5.0 && d.y < 7.0) return 2;
	return d.x >= hw - 0.5 && hw > 1.0 ? 3 : 1;
}

vec4 house(vec2 t, vec2 g) {
	vec2 e = min(t, g - 1.0 - t);
	if (e.x + e.y < 4.0) return vec4(0.0); // stepped corners
	float edge = min(e.x, e.y);
	float frame = 8.0;
	vec3 col;
	if (edge < frame) {
		bool side = e.x < e.y;
		vec2 gp = side ? vec2(t.y * 0.10, t.x * 0.8) : vec2(t.x * 0.10, t.y * 0.8);
		float w = fbm(gp + vec2(0.0, fbm(gp * 0.5) * 3.0));
		col = w < 0.42 ? hex(0x4a2a14) : w < 0.62 ? hex(0x6b4020) : hex(0x8a5a2c); // walnut
		if (edge < 1.0) col = (t.y < 2.0 || t.x < 2.0) ? hex(0xa0703c) : hex(0x26140a);
		if (edge >= frame - 1.0) col = hex(0x2a170b);
		// marquee bulbs on the frame's centre line, every 12 texels
		float mid = 3.5;
		vec2 b;
		if (side) b = vec2(e.x == t.x ? mid : g.x - 1.0 - mid, clamp(floor((t.y - 6.0) / 12.0 + 0.5) * 12.0 + 6.0, mid, g.y - 1.0 - mid));
		else b = vec2(clamp(floor((t.x - 9.0) / 12.0 + 0.5) * 12.0 + 9.0, mid, g.x - 1.0 - mid), e.y == t.y ? mid : g.y - 1.0 - mid);
		float d = length(t - b);
		vec3 warm = championship ? hex(0xfff6dc) : hex(0xf6b84a);
		if (d < 1.2) col = hex(0xfff4d2);
		else if (d < 2.2) col = warm;
		else if (d < 3.6) col = mix(col, warm, 0.35);
	} else if (edge < frame + 2.0) {
		col = edge < frame + 1.0 ? hex(0xe3c27a) : hex(0x8a6a35); // brass bezel
		if ((t.y > g.y * 0.5 || t.x > g.x * 0.5) && edge < frame + 1.0) col = hex(0xc29a52);
	} else {
		col = championship ? hex(0x2c1610) : hex(0x10282e);
		if (mod(t.x, 6.0) < 1.0) col = championship ? hex(0x3a1d14) : hex(0x15333a);
		if (edge < frame + 4.0) col *= 0.62; // the bezel's shadow
		// brass rules either side of the Division line, with a diamond at the inner end
		float row = floor(g.y * subtitle_row);
		float gap = g.x * (subtitle_half + 0.03);
		float dx = abs(t.x + 0.5 - g.x * 0.5);
		if (dx > gap && dx < g.x * 0.5 - frame - 6.0 && abs(t.y - row) < 1.0) col = hex(0xd9b46a);
		if (abs(dx - gap) + abs(t.y - row) < 3.0) col = hex(0xf0d48c);
		// a pin either side of the League's name
		int p = pin_at(vec2(dx, t.y), vec2(g.x * 0.5 - frame - 14.0, floor(g.y * 0.17)));
		if (p == 1) col = hex(0xf4e6cd);
		else if (p == 2) col = hex(0xc0392b);
		else if (p == 3) col = hex(0xc9b48f);
	}
	return vec4(col, 1.0);
}

vec4 neon(vec2 t, vec2 g) {
	vec2 p = t + 0.5;
	vec2 c = g * 0.5;
	float board = rbox(p, c, c - 0.5, 9.0);
	if (board > 0.0) return vec4(0.0);
	vec3 col = hex(0x0b0c1c);
	if (mod(t.x, 8.0) < 1.0 || mod(t.y, 8.0) < 1.0) col = hex(0x15173a); // the grid
	if (board > -1.0) col = hex(0x34366a); // the board's rim
	vec3 pink = championship ? hex(0xffc94a) : hex(0xff4fd8);
	vec3 cyan = hex(0x3ff0ff);
	// the outer tube, all the way round
	float ta = abs(rbox(p, c, c - 5.0, 7.0));
	// the inner tube: top and bottom runs, each ending in electrodes
	float tb = abs(rbox(p, c, c - vec2(10.0, 9.5), 3.0));
	float reach = c.x - 24.0;
	bool run = abs(p.x - c.x) < reach && abs(p.y - c.y) > c.y - 12.0;
	col += pink * 0.55 * exp(-ta * 0.55);
	if (run) col += cyan * 0.40 * exp(-tb * 0.7);
	if (ta < 0.75) col = mix(pink, vec3(1.0), 0.55);
	else if (ta < 1.6) col = pink;
	if (run) {
		if (tb < 0.6) col = mix(cyan, vec3(1.0), 0.5);
		else if (tb < 1.3) col = cyan;
	}
	// electrode caps at the ends of the inner runs
	if (abs(abs(p.x - c.x) - reach - 1.5) < 1.5 && abs(abs(p.y - c.y) - (c.y - 9.5)) < 1.5) col = hex(0x8c8fa8);
	// four-point sparkles in the corners
	for (int i = 0; i < 2; i++) {
		vec2 s = vec2(i == 0 ? 16.0 : g.x - 17.0, i == 0 ? g.y - 17.0 : 16.0);
		vec2 d = abs(t - s);
		if ((d.x < 0.5 && d.y < 3.5) || (d.y < 0.5 && d.x < 3.5)) col = hex(0xffe66b);
		else if (d.x < 1.5 && d.y < 1.5) col = mix(col, hex(0xffe66b), 0.5);
	}
	return vec4(col, 1.0);
}

vec4 salvage(vec2 t, vec2 g) {
	vec2 e = min(t, g - 1.0 - t);
	float jag = floor(hash(floor(t / 3.0) + 7.0) * 2.0);
	if (min(e.x, e.y) < jag || e.x + e.y < 3.0) return vec4(0.0); // a torch-cut edge
	float band = 7.0;
	float n = fbm(t * 0.09);
	vec3 col = n < 0.45 ? hex(0x4d5458) : n < 0.6 ? hex(0x5c6468) : hex(0x6b7478); // steel
	if (mod(t.y, 9.0) < 1.0 && e.y >= band) col *= 0.8; // the plate's rolled ribs
	if (e.y >= 1.0 && e.y < band) {
		col = mod(t.x + t.y, 10.0) < 5.0 ? hex(0xe8a62c) : hex(0x1c1c1c); // hazard stripes
		if (e.y >= band - 1.0) col = hex(0x16181a);
	}
	// the weld seam between the two plates
	float seam = floor(g.x * 0.64);
	if (abs(t.x - seam) < 1.0 && e.y >= band) col = mod(t.y, 3.0) < 1.5 ? hex(0x7a5a3a) : hex(0x5a3f28);
	// the stamped Division tag
	float row = floor(g.y * subtitle_row);
	vec2 tag_half = vec2(g.x * (subtitle_half + 0.025), 8.0);
	float tag = rbox(t + 0.5, vec2(g.x * 0.5, row + 0.5), tag_half, 2.0);
	if (tag < 0.0) {
		col = championship ? hex(0xd9b25a) : hex(0xb3bcbf);
		if (fbm(t * 0.2 + 11.0) > 0.68) col = championship ? hex(0xb8903a) : hex(0x9aa3a6); // scuffs
		if (tag > -1.0) col = hex(0x23292c);
		float bolt = length(vec2(abs(t.x + 0.5 - g.x * 0.5) - tag_half.x + 4.0, t.y - row));
		if (bolt < 1.6) col = hex(0x2d3336);
	}
	// rust: more toward the edges and the bottom, with streaks below the rivets
	float edge_rust = 1.0 - smoothstep(0.0, 14.0, min(e.x, e.y));
	float r = fbm(t * 0.07 + 3.1) + 0.22 * (t.y / g.y) + 0.3 * edge_rust;
	if (tag >= 0.0 || r > 0.95) {
		if (r > 0.80) col = mix(col, hex(0x8a4a22), 0.85);
		if (r > 0.92) col = hex(0x5e2c12);
	}
	// rivets along the stripes' inner edges, every 16 texels
	for (int i = 0; i < 2; i++) {
		float ry = i == 0 ? band + 2.0 : g.y - 1.0 - band - 2.0;
		float rx = floor((t.x - 8.0) / 16.0 + 0.5) * 16.0 + 8.0;
		vec2 d = t - vec2(rx, ry);
		if (length(d) < 2.1) col = (d.x < 0.0 && d.y < 0.0) ? hex(0xd4dadc) : length(d) < 1.2 ? hex(0x8a9295) : hex(0x2a2f32);
		else if (i == 0 && d.y > 1.0 && d.y < 7.0 + hash(vec2(rx, 3.0)) * 8.0 && abs(d.x) < 0.5 && tag >= 0.0) col = mix(col, hex(0x7a3a18), 0.7);
	}
	return vec4(col, 1.0);
}

// E22-L04: Royal: plum velvet in a gilt frame, a ruby at each corner, a crown cut
// into the top edge; the Championship adds a second, inner gilt rule.
vec4 royal(vec2 t, vec2 g) {
	vec2 e = min(t, g - 1.0 - t);
	float edge = min(e.x, e.y);
	float cx = abs(t.x - g.x * 0.5);
	// the crown above the board's top edge: three points over a band
	if (e.y < 10.0 && t.y < g.y * 0.5) {
		float h = 10.0 - e.y; // height above the board
		bool point = (cx < 3.0 && h < 10.0) || (abs(cx - 9.0) < 2.5 && h < 7.0) || (cx < 12.0 && h < 3.0);
		if (e.y < 10.0 && e.y >= 0.0 && h > 0.0 && cx < 13.0) {
			if (!point) return vec4(0.0);
			return vec4(h > 8.5 && cx < 1.5 ? hex(0xd0243c) : hex(0xe6b84a), 1.0);
		}
	}
	if (e.y < 10.0 && t.y < g.y * 0.5 && cx >= 13.0) return vec4(0.0); // the crown's band sits proud of the board
	vec2 f = vec2(e.x, t.y < g.y * 0.5 ? e.y - 10.0 : e.y);
	if (f.y < 0.0) return vec4(0.0);
	float fe = min(f.x, f.y);
	if (f.x + f.y < 3.0) return vec4(0.0);
	vec3 col;
	if (fe < 6.0) {
		col = fe < 1.0 ? hex(0x5a3c10) : fe < 3.0 ? hex(0xe6b84a) : fe < 4.0 ? hex(0xfff0b8) : hex(0x8a6420);
		vec2 corner = vec2(min(t.x, g.x - 1.0 - t.x), f.y);
		if (length(corner - vec2(3.0)) < 2.2) col = hex(0xd0243c);
	} else {
		float nap = noise(t * vec2(0.35, 0.9)) * 0.25 + hash(t) * 0.06;
		col = mix(hex(0x4a1430), hex(0x6d2147), nap);
		vec2 l = mod(t, vec2(14.0)) - 7.0; // damask lozenges
		if (abs(l.x) + abs(l.y) < 2.0) col = mix(col, hex(0x8a3060), 0.5);
		if (championship && fe >= 8.0 && fe < 9.0) col = hex(0xe6b84a);
	}
	return vec4(col, 1.0);
}

// E22-L05: Spectral: a tarnished-silver frame over midnight-indigo velvet, frost creeping
// in from the corners, a small silver bell hung from the top edge's centre; icicles hang
// from the bottom edge. The Championship adds an inner rule of pale teal light.
vec4 spectral(vec2 t, vec2 g) {
	vec2 e = min(t, g - 1.0 - t);
	float cx = abs(t.x - g.x * 0.5);
	// icicles below the board's bottom edge (the board's own lowest 8 texels)
	if (t.y > g.y - 9.0) {
		float h = t.y - (g.y - 9.0);
		float len = 2.0 + floor(hash(vec2(floor(t.x / 4.0), 5.0)) * 7.0);
		if (h > len || mod(t.x, 4.0) > 2.0 || e.x < 6.0) return vec4(0.0);
		return vec4(h > len - 1.0 ? hex(0xe8f6ff) : hex(0x9fd8f0), 1.0);
	}
	vec2 f = vec2(e.x, min(e.y, g.y - 9.0 - t.y));
	float fe = min(f.x, f.y);
	if (f.x + f.y < 3.0) return vec4(0.0);
	vec3 col;
	if (fe < 6.0) {
		col = fe < 1.0 ? hex(0x1a1e26) : fe < 3.0 ? hex(0x9aa4b0) : fe < 4.0 ? hex(0xe0e8ee) : hex(0x5a6270);
		if (fbm(t * 0.3) > 0.62) col = mix(col, hex(0x3a4048), 0.6); // tarnish
	} else {
		float nap = noise(t * vec2(0.35, 0.9)) * 0.25 + hash(t) * 0.06;
		col = mix(hex(0x0c1230), hex(0x1a2450), nap);
		// frost creeping in from the four corners
		vec2 corner = vec2(min(t.x, g.x - 1.0 - t.x), min(t.y, g.y - 10.0 - t.y));
		float reach = length(corner) - fbm(t * 0.25) * 10.0;
		if (reach < 12.0) col = mix(col, hex(0xb8e4f0), reach < 7.0 ? 0.75 : 0.35);
		if (championship && fe >= 8.0 && fe < 9.0) col = hex(0x8ff0dc);
	}
	// the bell, hung from the top edge on a short ribbon
	vec2 b = vec2(t.x - g.x * 0.5, t.y - 7.0);
	if (abs(b.x) < 0.6 && b.y < 0.0 && t.y > 1.0) col = hex(0x5a2a70);
	if (b.y >= 0.0 && b.y < 6.0 && abs(b.x) < 1.5 + b.y * 0.5) col = b.x < 0.0 ? hex(0xe0e8ee) : hex(0x8a94a0);
	if (b.y >= 6.0 && b.y < 7.0 && abs(b.x) < 1.0) col = hex(0x6a7480);
	return vec4(col, 1.0);
}

// E22-L06 (W20-12): Foundry: a cast-iron plaque with a raised, bolted rim, the casting's
// sand grain, a brass plate for the Division and the mould's heat still glowing along the
// foot; the Championship rims it in molten orange.
vec4 foundry(vec2 t, vec2 g) {
	vec2 e = min(t, g - 1.0 - t);
	float fe = min(e.x, e.y);
	if (e.x + e.y < 4.0) return vec4(0.0); // the casting's rounded corners
	float n = fbm(t * 0.12);
	vec3 col = mix(hex(0x1c1a1a), hex(0x2c2828), n) * (0.92 + 0.12 * hash(t)); // iron, sand-cast
	if (fe < 6.0) {
		col = fe < 1.0 ? hex(0x0c0a0a) : fe < 2.0 ? hex(0x6a6466) : fe < 4.0 ? hex(0x3e3a3a) : hex(0x161414); // the raised rim
		if (championship && fe >= 4.0) col = hex(0xff7a1a);
	}
	// bolts at the corners and halfway along the long sides
	for (int i = 0; i < 6; i++) {
		vec2 at = vec2(i % 3 == 0 ? 9.0 : i % 3 == 1 ? g.x * 0.5 : g.x - 10.0, i < 3 ? 9.0 : g.y - 10.0);
		vec2 d = t - at;
		if (length(d) < 2.2) col = (d.x < 0.0 && d.y < 0.0) ? hex(0x9a9496) : length(d) < 1.2 ? hex(0x5a5456) : hex(0x0c0a0a);
	}
	// the brass Division plate
	float row = floor(g.y * subtitle_row);
	vec2 plate_half = vec2(g.x * (subtitle_half + 0.03), 8.0);
	float plate = rbox(t + 0.5, vec2(g.x * 0.5, row + 0.5), plate_half, 2.0);
	if (plate < 0.0) {
		col = championship ? hex(0xf0c060) : hex(0xc89a48);
		if (fbm(t * 0.25 + 5.0) > 0.66) col = hex(0x9a7430); // worn
		if (plate > -1.0) col = hex(0x3a2810);
	}
	// heat still in the foot of the casting: a molten seam under the rim
	if (e.y >= 6.0 && t.y > g.y - 10.0 && t.y <= g.y - 8.0) col = mix(hex(0xff7a1a), hex(0xffd27a), step(0.7, hash(vec2(floor(t.x / 2.0), 9.0))));
	return vec4(col, 1.0);
}

// E22-L07 (W21-15): Nature: a slab of oak with its bark still on, the edge uneven; ivy over
// the top left corner, honeycomb in the bottom right, and a planed strip for the Division.
// The Championship's honeycomb runs along the whole foot and the bark is edged in gold.
vec4 nature(vec2 t, vec2 g) {
	vec2 e = min(t, g - 1.0 - t);
	float fe = min(e.x, e.y) - floor(noise(t * 0.16 + 3.0) * 3.0); // the bark's uneven edge
	if (fe < 0.0 || e.x + e.y < 6.0) return vec4(0.0);
	vec2 gp = vec2(t.x * 0.035, t.y * 0.42);
	float w = fbm(gp + vec2(0.0, fbm(gp * 0.7) * 2.2));
	vec3 col = w < 0.40 ? hex(0x644424) : w < 0.58 ? hex(0x7a5630) : hex(0x906a3e); // oak grain
	vec2 knot = (t - vec2(g.x * 0.83, g.y * 0.30)) * vec2(0.6, 1.0);
	float ring = length(knot);
	if (ring < 7.0) col = mod(ring, 2.4) < 1.0 ? hex(0x4a3018) : hex(0x82592e);
	if (fe < 5.0) {
		col = fbm(t * 0.4) < 0.5 ? hex(0x38281a) : hex(0x523c26); // bark
		if (fe < 1.0) col = hex(0x140c06);
		if (championship && fe >= 4.0) col = hex(0xf0c040);
	}
	// honeycomb in the lower right corner (the whole foot at the Championship)
	vec2 h = vec2(g.x - 1.0 - t.x, g.y - 1.0 - t.y);
	bool comb = fe >= 1.0 && (h.x + h.y * 1.5 < 34.0 || (championship && h.y < 9.0 + hash(vec2(floor(t.x / 6.0), 4.0)) * 4.0));
	if (comb) {
		float row = floor(t.y / 5.0);
		vec2 cell = vec2(mod(t.x + mod(row, 2.0) * 3.0, 6.0) - 2.5, mod(t.y, 5.0) - 2.0);
		bool wall = abs(cell.x) + abs(cell.y) * 0.7 > 2.9;
		col = wall ? hex(0xf0b430) : hash(floor(vec2((t.x + mod(row, 2.0) * 3.0) / 6.0, row))) < 0.35 ? hex(0xffd878) : hex(0xb8701a);
	}
	// the planed strip the Division is carved on
	float line = floor(g.y * subtitle_row);
	float strip = rbox(t + 0.5, vec2(g.x * 0.5, line + 0.5), vec2(g.x * (subtitle_half + 0.03), 8.0), 3.0);
	if (strip < 0.0) {
		col = fbm(vec2(t.x * 0.05, t.y * 0.6) + 9.0) < 0.5 ? hex(0xc8a468) : hex(0xd8b87c);
		if (strip > -1.0) col = hex(0x3a2410);
	}
	// ivy over the upper left corner and along the top edge, thinning out
	float reach = t.x * 0.55 + t.y * 1.3;
	if (strip >= 0.0 && reach < 40.0 + noise(vec2(t.x * 0.2, 1.0)) * 10.0 && t.x < g.x * 0.42) {
		vec2 id = floor(t / 5.0);
		vec2 q = t - id * 5.0 - vec2(2.0);
		float leaf = hash(id + 21.0);
		if (leaf < 0.72 && abs(q.x) + abs(q.y) < 3.1) col = q.x == 0.0 ? hex(0x9ccc5a) : leaf < 0.3 ? hex(0x5a8a34) : leaf < 0.55 ? hex(0x3e6a28) : hex(0x2e5220);
	}
	return vec4(col, 1.0);
}

void fragment() {
	vec2 t = floor(UV * grid);
	vec4 c = style == 1 ? neon(t, grid) : style == 2 ? salvage(t, grid) : style == 3 ? royal(t, grid) : style == 4 ? spectral(t, grid) : style == 5 ? foundry(t, grid) : style == 6 ? nature(t, grid) : house(t, grid);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5; // cut, not blended: the lettering sorts cleanly in front
}
