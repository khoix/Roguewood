shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// W21-15 (E22-L07), W21-17 (AV-NA2): Nature's in-play looks, drawn from the Nano item art. Only the surface changes; object
// coordinates turn with the body. Pins stand 0 to 0.38 m. A ball's finger holes and roll
// spots are its own small meshes (lane_dressing.gd), not painted here.
uniform int identity = 0; // 0 Goose Pin, 1 Mushroom Pin, 2 Hive Ball, 3 Heartwood Ball, 4 Acorn Ball, 5 Homing Ball, 6 Honeycomb Pin, 7 Orchard Pin, 8 Clover Pin, 9 Cicada Pin
uniform float grown = -1.0; // W21-18: how far this one has come (NatureGrowth.look); -1: as its card is drawn. Heartwood: Years. Acorn: its mass, 0 to 1. Orchard: the season. Cicada: falls counted.
varying vec3 local;
void vertex() { local = VERTEX; }
float band(float y, float a, float b) { return step(a,y) * (1.0-step(b,y)); }
float hash(vec3 q) { return fract(sin(dot(q, vec3(12.9898,78.233,37.719))) * 43758.5453); }
// The angle on a ball between a point and a direction.
float away(vec3 n, vec3 d) { return acos(clamp(dot(n, normalize(d)), -1.0, 1.0)); }
// The distance to a honeycomb cell's edge at `p`, cells one unit across.
float comb(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return 0.5 - max(g.x, dot(g, s * 0.5));
}
// A pin's two neck stripes.
float stripes(float y) { return max(band(y, 0.246, 0.254), band(y, 0.262, 0.270)); }
// Where a point on a pin is from a spot at height `y` and angle `a`, along the surface (m).
vec2 from(vec3 q, float angle, float a, float y) {
	float turn = mod(angle - a + 3.1415927, 6.2831853) - 3.1415927;
	return vec2(turn * length(q.xz), q.y - y);
}
// 1 inside a leaf `len` long and `wide` across, pointing along `a`; its rib is 2.
float leaf(vec2 q, float a, float len, float wide) {
	vec2 d = vec2(cos(a), sin(a));
	float along = dot(q, d) / len;
	float across = abs(dot(q, vec2(-d.y, d.x)));
	if (along < 0.0 || along > 1.0 || across > wide * sin(along * 3.1415927)) return 0.0;
	return across < 0.0012 ? 2.0 : 1.0;
}
void fragment() {
	vec3 p = floor(local / 0.0015) * 0.0015;
	float grain = hash(floor(p * 1200.0));
	vec3 ivory = vec3(0.94,0.88,0.76);
	vec3 color = ivory;
	float rough = 0.32;
	float metal = 0.03;
	vec3 glow = vec3(0.0);
	float angle = atan(p.z, p.x);
	float front = step(0.0, p.z);
	if (identity == 0) { // Goose Pin: grey neck and head, a cream cheek, an orange beak to the bowler, grey-brown wings along the sides
		color = ivory * (0.97 + grain * 0.04);
		if (p.y > 0.232 + 0.006 * sin(angle * 7.0)) color = vec3(0.36,0.35,0.35) * (0.95 + grain * 0.1);
		if (p.y > 0.262 && p.y < 0.292 && front < 0.5) color = vec3(0.30,0.29,0.30);
		vec2 beak = vec2(p.x, p.y - 0.334);
		if (front > 0.5 && abs(beak.x) < 0.016 && abs(beak.y) < 0.010) { color = abs(beak.y) < 0.002 ? vec3(0.60,0.25,0.06) : vec3(0.97,0.55,0.13); }
		if (front > 0.5 && length(vec2(abs(p.x) - 0.021, p.y - 0.349)) < 0.0042) color = vec3(0.05);
		// A wing on each side: a long drop with scalloped feathers, its tip toward the foot.
		float side = abs(p.x);
		float reach = 0.030 * sqrt(clamp((p.y - 0.045) / 0.10, 0.0, 1.0)) * (1.0 - smoothstep(0.165, 0.205, p.y)) + 0.002;
		if (side > 0.022 && abs(p.z) < reach && p.y > 0.045 && p.y < 0.205) {
			float row = floor(p.y * 90.0);
			float scallop = abs(fract((p.z + mod(row, 2.0) * 0.006) * 80.0) - 0.5);
			color = mix(vec3(0.47,0.41,0.36), vec3(0.36,0.31,0.28), fract(p.y * 90.0));
			if (fract(p.y * 90.0) < 0.22 + scallop * 0.35) color = vec3(0.24,0.20,0.18);
			if (abs(p.z) > reach - 0.004) color = vec3(0.17,0.14,0.13);
		}
		rough = 0.55;
	} else if (identity == 1) { // Mushroom Pin: a cream stem with faint gills under a rust-red cap with cream spots
		color = mix(vec3(0.93,0.86,0.72), vec3(0.86,0.77,0.62), 0.5 + 0.5 * sin(angle * 18.0 + p.y * 14.0)) * (0.97 + grain * 0.04);
		if (band(p.y, 0.252, 0.268) > 0.5) color = fract(angle * 5.0) < 0.35 ? vec3(0.55,0.42,0.30) : vec3(0.80,0.69,0.52);
		if (p.y >= 0.268) {
			color = mix(vec3(0.70,0.19,0.10), vec3(0.82,0.28,0.14), smoothstep(0.27, 0.37, p.y)) * (0.95 + grain * 0.08);
			vec3 n = normalize(vec3(p.x, (p.y - 0.325) * 0.8, p.z));
			vec3 spots[7] = vec3[](vec3(0.55,0.15,0.8), vec3(-0.7,0.35,0.6), vec3(0.05,0.95,0.3), vec3(0.95,0.30,-0.2), vec3(-0.9,-0.1,-0.35), vec3(-0.15,0.35,-0.95), vec3(0.5,-0.15,-0.85));
			for (int i = 0; i < 7; i++) if (away(n, spots[i]) < 0.27) color = vec3(0.95,0.89,0.76);
		}
		if (p.y < 0.026) color = mix(vec3(0.36,0.45,0.20), vec3(0.24,0.33,0.14), grain); // moss at its foot
		rough = 0.5;
	} else if (identity == 2) { // Hive Ball: amber honeycomb with honey run down it
		vec3 n = normalize(p);
		vec3 w = abs(n);
		vec2 face = w.z > w.x && w.z > w.y ? n.xy : (w.x > w.y ? n.zy : n.xz);
		float edge = comb(face * 4.6);
		color = mix(vec3(0.95,0.63,0.15), vec3(0.85,0.46,0.08), smoothstep(0.10, 0.42, edge)) * (0.95 + grain * 0.08);
		if (edge < 0.10) color = vec3(1.0,0.80,0.34);
		if (edge < 0.035) color = vec3(0.60,0.31,0.06);
		float turn = atan(n.z, n.x);
		float run = 0.30 + 0.34 * sin(turn * 3.0 + 1.0) + 0.16 * sin(turn * 7.0);
		if (n.y > run) { color = n.y > run + 0.10 ? vec3(0.99,0.67,0.14) : vec3(0.80,0.40,0.05); rough = 0.12; if (hash(floor(vec3(turn * 9.0, n.y * 7.0, 1.0))) > 0.88) color = vec3(1.0,0.86,0.45); }
		else rough = 0.38;
		glow = color * 0.10;
	} else if (identity == 3) { // Heartwood Ball: polished red-brown oak, its yearly rings round one side, the figure running over the rest
		vec3 n = normalize(p);
		float ring = away(n, vec3(-0.78, -0.10, 0.62));
		float figure = sin(n.x * 5.0 + n.y * 26.0 + 2.2 * sin(n.z * 4.0 + n.x * 3.0));
		color = mix(vec3(0.47,0.15,0.08), vec3(0.66,0.25,0.13), smoothstep(-0.7, 0.8, figure)) * (0.94 + grain * 0.10);
		if (figure > 0.93) color = vec3(0.33,0.10,0.05);
		if (ring < 0.74) {
			color = mix(vec3(0.90,0.63,0.38), vec3(0.74,0.40,0.21), step(0.5, fract(ring * (grown < 0.0 ? 9.0 : (1.5 + grown) / 0.69) + 0.10 * sin(atan(n.y, n.z) * 5.0))));
			if (ring > 0.69) color = vec3(0.38,0.13,0.07);
		}
		if (away(n, vec3(0.62, 0.72, 0.32)) < 0.26) { // the one green leaf, its rib along the middle
			vec3 at = n - normalize(vec3(0.62, 0.72, 0.32));
			float along = dot(at, normalize(vec3(-0.6, 0.6, 0.0)));
			float across = length(at - along * normalize(vec3(-0.6, 0.6, 0.0)));
			if (across < 0.125 * (1.0 - pow(abs(along) / 0.26, 2.0))) color = across < 0.018 ? vec3(0.62,0.80,0.36) : vec3(0.30,0.56,0.17);
		}
		rough = 0.18;
	} else if (identity == 4) { // Acorn Ball: a glossy nut below, its scaled cup above
		vec3 n = normalize(p);
		vec3 up = normalize(vec3(0.32, 0.80, -0.50)); // the cup sits up and behind the grip
		float down = away(n, up);
		vec3 ref = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
		float turn = atan(dot(n, cross(up, ref)), dot(n, ref));
		color = mix(vec3(0.62,0.29,0.11), vec3(0.50,0.21,0.08), 0.5 + 0.5 * sin(turn * 14.0)) * (0.95 + grain * 0.08);
		if (grown > 0.0) color = mix(color, vec3(0.20,0.09,0.05), 0.75 * grown); // toward old oak as it gains mass
		rough = 0.16;
		if (down > 2.86) color = vec3(0.33,0.19,0.09); // the point
		if (down < 1.18) {
			float row = floor(down * 9.0);
			float scale_ = abs(fract(turn * 14.0 / 6.2831853 + mod(row, 2.0) * 0.5) - 0.5);
			color = mix(vec3(0.38,0.32,0.25), vec3(0.55,0.47,0.37), fract(down * 9.0)) * (0.94 + grain * 0.12);
			if (fract(down * 9.0) > 0.98 - scale_ * 0.7) color = vec3(0.23,0.15,0.09);
			if (down > 1.12) color = vec3(0.19,0.12,0.07);
			if (down < 0.13) color = vec3(0.28,0.19,0.10);
			rough = 0.8;
		}
	} else if (identity == 5) { // Homing Ball: a homing pigeon's slate blue, a green collar, two dark wing bars and a cream arrow turning home
		vec3 n = normalize(p);
		vec3 up = normalize(vec3(0.25, 0.85, -0.45));
		float down = away(n, up);
		color = mix(vec3(0.27,0.37,0.51), vec3(0.36,0.46,0.60), 0.5 + 0.5 * sin(n.x * 6.0 + n.y * 9.0 + 2.0 * sin(n.z * 5.0))) * (0.95 + grain * 0.08);
		if (down < 0.62) color = vec3(0.21,0.29,0.42);
		if (down > 0.62 && down < 0.96) { color = mix(vec3(0.22,0.62,0.34), vec3(0.12,0.42,0.24), smoothstep(0.66, 0.92, down + 0.05 * sin(n.x * 14.0))); metal = 0.2; rough = 0.2; }
		if (abs(down - 1.98) < 0.09 || abs(down - 2.32) < 0.09) color = vec3(0.13,0.15,0.20);
		vec3 ref = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
		float turn = atan(dot(n, cross(up, ref)), dot(n, ref));
		if (abs(down - 1.47) < 0.24) { // the arrow curls round and comes back to where it left
			float along = mod(turn + 3.1415927, 3.1415927);
			if (along > 0.45 && along < 2.25 && abs(down - 1.47) < 0.075) color = vec3(0.96,0.91,0.78);
			if (along >= 2.25 && along < 2.75 && abs(down - 1.47) < 0.22 * (2.75 - along) / 0.5) color = vec3(0.96,0.91,0.78);
		}
	} else if (identity == 6) { // Honeycomb Pin: an ivory neck and head over a body of comb, honey running down to its foot
		color = ivory * (0.97 + grain * 0.04);
		if (stripes(p.y) > 0.5) color = vec3(0.72,0.13,0.14);
		float top = 0.196 + 0.010 * sin(angle * 5.0 + 1.0);
		if (p.y < top) {
			float edge = comb(vec2(angle * 12.0 / 6.2831853, p.y * 32.0));
			vec2 cell = floor(vec2(angle * 12.0 / 6.2831853, p.y * 18.5));
			color = mix(vec3(0.96,0.66,0.18), vec3(0.86,0.47,0.09), smoothstep(0.10, 0.42, edge));
			if (hash(vec3(cell, 3.0)) > 0.86 && edge > 0.14) color = vec3(0.42,0.20,0.05); // an open cell
			if (edge < 0.10) color = vec3(1.0,0.80,0.34);
			if (edge < 0.04) color = vec3(0.62,0.33,0.07);
			if (p.y > top - 0.004) color = vec3(0.62,0.33,0.07);
			rough = 0.38;
		}
		float drip = pow(max(0.0, sin(angle * 3.0 + 0.9)), 5.0);
		float run = 0.160 - 0.120 * drip - 0.010 * sin(angle * 8.0);
		if (p.y > run && p.y < 0.172 + 0.006 * sin(angle * 6.0)) { color = p.y < run + 0.006 ? vec3(0.80,0.40,0.05) : vec3(0.99,0.67,0.14); rough = 0.12; }
		if (p.y < 0.016) { color = vec3(0.97,0.62,0.12); rough = 0.12; }
		if (p.y < top) glow = color * 0.08;
	} else if (identity == 7) { // Orchard Pin: an apple branch wound round an ivory pin, five red apples and their leaves
		color = ivory * (0.97 + grain * 0.04);
		if (stripes(p.y) > 0.5) color = vec3(0.24,0.50,0.18);
		float round_ = (angle + 3.1415927) / 6.2831853;
		for (int k = 0; k < 2; k++) {
			float d = abs(p.y - (0.040 + (round_ + float(k)) * 0.085 + 0.006 * sin(angle * 4.0)));
			if (d < 0.0055) color = d < 0.0020 ? vec3(0.52,0.33,0.18) : vec3(0.32,0.19,0.10);
		}
		vec2 spots[6] = vec2[](vec2(1.25, 0.150), vec2(2.35, 0.088), vec2(0.35, 0.080), vec2(-0.75, 0.140), vec2(-1.85, 0.075), vec2(-2.75, 0.165));
		for (int i = 0; i < 6; i++) {
			vec2 at = from(p, angle, spots[i].x, spots[i].y);
			bool ripe = grown < 0.0 || (grown > 1.5 && grown < 2.5); // Autumn, as its card is drawn
			if (grown > -0.5 && grown < 0.5) { // Spring: five pink petals round a yellow heart
				float size = length(at);
				float petal = 0.0235 * (0.62 + 0.38 * abs(cos(atan(at.y, at.x) * 2.5)));
				if (size < petal) color = size < 0.0050 ? vec3(0.98,0.80,0.25) : (size > petal - 0.0028 ? vec3(0.78,0.27,0.45) : vec3(0.98,0.64,0.78));
				continue;
			}
			if (grown > 2.5) continue; // Winter: the bare branch
			for (int k = 0; k < 2; k++) {
				float l = leaf(at - vec2(0.0, 0.016), k == 0 ? 0.5 : 2.5, ripe ? 0.034 : 0.046, ripe ? 0.008 : 0.013);
				if (l > 0.5) color = l > 1.5 ? vec3(0.62,0.80,0.36) : vec3(0.28,0.55,0.17);
			}
			if (!ripe) continue; // Summer: the leaves alone
			float size = length(at);
			if (size < 0.0225) {
				color = mix(vec3(0.90,0.18,0.12), vec3(0.62,0.06,0.09), smoothstep(0.006, 0.022, length(at - vec2(-0.006, 0.006))));
				if (length(at - vec2(-0.008, 0.009)) < 0.0035) color = vec3(1.0,0.72,0.62);
				if (size > 0.0205) color = vec3(0.34,0.04,0.06);
				rough = 0.16;
			}
			if (abs(at.x) < 0.0015 && at.y > 0.014 && at.y < 0.026) color = vec3(0.30,0.18,0.10);
		}
	} else if (identity == 8) { // Clover Pin: a green neck, a big four-leaf clover to the bowler and behind, clover round its foot
		color = ivory * (0.97 + grain * 0.04);
		if (stripes(p.y) > 0.5) color = vec3(0.24,0.56,0.20);
		for (int side = 0; side < 2; side++) {
			vec2 at = from(p, angle, side == 0 ? 1.5707963 : -1.5707963, 0.128);
			if (at.y < 0.0 && at.y > -0.052 && abs(at.x + at.y * at.y * 5.0) < 0.0030) color = vec3(0.17,0.42,0.14); // its stalk
			for (int k = 0; k < 4; k++) { // four hearts, two lobes each
				float a = 0.7853982 + float(k) * 1.5707963;
				vec2 d = vec2(cos(a), sin(a));
				vec2 q = vec2(dot(at, d), abs(dot(at, vec2(-d.y, d.x))));
				float lobe = min(length(q - vec2(0.0270, 0.0095)) - 0.0125, max(q.y - q.x * 0.62, q.x - 0.0270));
				if (lobe < 0.0) color = lobe > -0.0018 ? vec3(0.12,0.33,0.10) : (q.y < 0.0014 ? vec3(0.56,0.80,0.36) : mix(vec3(0.33,0.66,0.22), vec3(0.20,0.50,0.15), smoothstep(0.006, 0.036, q.x)));
			}
		}
		float blades = 0.018 + 0.016 * abs(fract(angle * 5.0927) - 0.5) + 0.008 * sin(angle * 3.0);
		if (p.y < blades) color = mix(vec3(0.16,0.40,0.12), vec3(0.38,0.68,0.24), p.y / blades) * (0.9 + grain * 0.2);
		for (int k = 0; k < 4; k++) if (length(from(p, angle, 0.75 + float(k) * 1.5707963, 0.042)) < 0.0095) color = hash(floor(p * 420.0)) > 0.35 ? vec3(0.97,0.97,0.90) : vec3(0.72,0.78,0.62); // white flowers
	} else if (identity == 9) { // Cicada Pin: a dried husk, split down its back, a cicada climbing its front
		float figure = sin(angle * 9.0 + 1.6 * sin(p.y * 22.0));
		color = mix(vec3(0.58,0.44,0.29), vec3(0.74,0.60,0.43), smoothstep(-0.8, 0.7, figure)) * (0.94 + grain * 0.1);
		if (figure > 0.965) color = vec3(0.38,0.27,0.17);
		rough = 0.75;
		float gap = (p.y - 0.225) * (grown < 0.0 ? 0.075 : 0.035 + 0.075 * grown); // the split, widest at the crown, wider with each fall
		if (p.y > 0.235 && min(abs(from(p, angle, 1.5707963, 0.0).x), abs(from(p, angle, -1.5707963, 0.0).x)) < gap) color = vec3(0.13,0.08,0.05);
		vec2 at = from(p, angle, 1.5707963, 0.128) * 0.8;
		float body = length(at / vec2(0.0150, 0.0420));
		if (body < 1.0) { color = fract(at.y * 95.0) < 0.32 ? vec3(0.20,0.13,0.07) : vec3(0.33,0.42,0.16); if (at.y > 0.016) color = vec3(0.26,0.46,0.18); if (body > 0.86) color = vec3(0.10,0.09,0.05); }
		if (length(vec2(abs(at.x) - 0.0115, at.y - 0.0360)) < 0.0046) color = vec3(0.45,0.07,0.06); // its eyes
		for (int k = 0; k < 2; k++) { // folded wings, solid cream with brown veins
			vec2 q = vec2(k == 0 ? at.x : -at.x, at.y) - vec2(0.0075, 0.0140);
			float along = dot(q, vec2(0.196, -0.981)) / 0.088;
			float across = dot(q, vec2(0.981, 0.196)) / (0.0125 * pow(clamp(sin(clamp(along, 0.0, 1.0) * 2.75 + 0.2), 0.0, 1.0), 0.6) + 0.0001);
			if (along > 0.0 && along < 1.0 && abs(across) < 1.0) color = abs(across) > 0.84 || abs(across) < 0.09 || abs(fract(along * 5.0 + abs(across) * 0.5) - 0.5) < 0.05 ? vec3(0.42,0.31,0.17) : vec3(0.95,0.91,0.72);
		}
	}
	ALBEDO = color;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
}
