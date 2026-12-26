shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// W21-15 (E22-L07): Nature's in-play looks. The first four are drawn from the Nano item art,
// the Acorn and Homing Balls from their descriptions. Only the surface changes; object
// coordinates turn with the body. Pins stand 0 to 0.38 m. A ball's finger holes and roll
// spots are its own small meshes (lane_dressing.gd), not painted here.
uniform int identity = 0; // 0 Goose Pin, 1 Mushroom Pin, 2 Hive Ball, 3 Heartwood Ball, 4 Acorn Ball, 5 Homing Ball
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
			color = mix(vec3(0.90,0.63,0.38), vec3(0.74,0.40,0.21), step(0.5, fract(ring * 9.0 + 0.10 * sin(atan(n.y, n.z) * 5.0))));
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
		color = mix(vec3(0.72,0.45,0.18), vec3(0.57,0.32,0.11), 0.5 + 0.5 * sin(turn * 14.0)) * (0.95 + grain * 0.08);
		rough = 0.16;
		if (down > 2.86) color = vec3(0.33,0.19,0.09); // the point
		if (down < 1.18) {
			float row = floor(down * 9.0);
			float scale_ = abs(fract(turn * 14.0 / 6.2831853 + mod(row, 2.0) * 0.5) - 0.5);
			color = mix(vec3(0.42,0.29,0.17), vec3(0.55,0.40,0.24), fract(down * 9.0)) * (0.94 + grain * 0.12);
			if (fract(down * 9.0) > 0.98 - scale_ * 0.7) color = vec3(0.23,0.15,0.09);
			if (down > 1.12) color = vec3(0.19,0.12,0.07);
			if (down < 0.13) color = vec3(0.28,0.19,0.10);
			rough = 0.8;
		}
	} else { // Homing Ball: a homing pigeon's slate blue, a green and violet collar, two dark wing bars and a cream arrow turning home
		vec3 n = normalize(p);
		vec3 up = normalize(vec3(0.25, 0.85, -0.45));
		float down = away(n, up);
		color = mix(vec3(0.44,0.52,0.62), vec3(0.56,0.63,0.71), 0.5 + 0.5 * sin(n.x * 6.0 + n.y * 9.0 + 2.0 * sin(n.z * 5.0))) * (0.95 + grain * 0.08);
		if (down < 0.62) color = vec3(0.31,0.38,0.48);
		if (down > 0.62 && down < 0.96) { color = mix(vec3(0.16,0.55,0.42), vec3(0.47,0.30,0.62), smoothstep(0.66, 0.92, down + 0.05 * sin(n.x * 14.0))); metal = 0.45; rough = 0.2; }
		if (abs(down - 1.98) < 0.09 || abs(down - 2.32) < 0.09) color = vec3(0.13,0.15,0.20);
		vec3 ref = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
		float turn = atan(dot(n, cross(up, ref)), dot(n, ref));
		if (abs(down - 1.47) < 0.24) { // the arrow curls round and comes back to where it left
			float along = mod(turn + 3.1415927, 3.1415927);
			if (along > 0.45 && along < 2.25 && abs(down - 1.47) < 0.075) color = vec3(0.96,0.91,0.78);
			if (along >= 2.25 && along < 2.75 && abs(down - 1.47) < 0.22 * (2.75 - along) / 0.5) color = vec3(0.96,0.91,0.78);
		}
	}
	ALBEDO = color;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
}
