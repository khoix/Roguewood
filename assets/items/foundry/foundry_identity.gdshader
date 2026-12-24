shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// W20-12 (E22-L06) and W20-15 (AV-FO2): Foundry's in-play looks, drawn from the Nano item art. Only the
// surface changes; object coordinates turn with the body. Pins stand 0 to 0.38 m.
// A ball's finger holes and roll spots are its own small meshes (lane_dressing.gd), not painted here.
uniform int identity = 0; // 0 Tempered Pin, 1 Detonator Pin, 2 Boiler Pin, 3 Crucible Pin, 4 Counterweight, 5 Wrecking Ball, 6 Cannonball, 7 Spark Ball, 8 Splitter Ball
varying vec3 local;
void vertex() { local = VERTEX; }
float band(float y, float a, float b) { return step(a,y) * (1.0-step(b,y)); }
float hash(vec3 q) { return fract(sin(dot(q, vec3(12.9898,78.233,37.719))) * 43758.5453); }
// The angle on a ball between a point and a direction.
float away(vec3 n, vec3 d) { return acos(clamp(dot(n, normalize(d)), -1.0, 1.0)); }
void fragment() {
	vec3 p = floor(local / 0.0015) * 0.0015;
	float grain = hash(floor(p * 1200.0));
	vec3 ivory = vec3(0.94,0.88,0.76);
	vec3 iron = vec3(0.20,0.20,0.22);
	vec3 steel = vec3(0.52,0.54,0.58);
	vec3 brass = vec3(0.86,0.66,0.30);
	vec3 molten = vec3(1.0,0.52,0.12);
	vec3 color = ivory;
	float metal = 0.05;
	float rough = 0.30;
	vec3 glow = vec3(0.0);
	float front = step(0.0, p.z);
	float angle = atan(p.z, p.x);
	if (identity == 0) { // Tempered: heat-tinted steel, straw at the head through bronze and violet to blue at the foot
		float h = clamp(p.y / 0.38, 0.0, 1.0);
		vec3 blue = vec3(0.22,0.34,0.78);
		vec3 violet = vec3(0.50,0.30,0.62);
		vec3 bronze = vec3(0.80,0.52,0.28);
		vec3 straw = vec3(0.96,0.86,0.56);
		color = h < 0.35 ? mix(blue, violet, h / 0.35) : (h < 0.65 ? mix(violet, bronze, (h - 0.35) / 0.3) : mix(bronze, straw, (h - 0.65) / 0.35));
		color *= 0.94 + grain * 0.08;
		metal = 0.85;
		rough = 0.22;
	} else if (identity == 1) { // Detonator: ivory, a yellow and black hazard band at the neck, a black fuse cap with a lit spark
		color = ivory * (0.97 + grain * 0.04);
		if (band(p.y, 0.225, 0.262) > 0.5) color = fract((angle / 6.2831853) * 10.0 + p.y * 24.0) < 0.5 ? vec3(0.95,0.78,0.12) : vec3(0.08,0.08,0.08);
		if (p.y > 0.352) { color = vec3(0.10,0.10,0.11); rough = 0.6; }
		if (p.y > 0.372) { color = vec3(1.0,0.62,0.18); glow = vec3(1.0,0.45,0.10) * 1.6; }
	} else if (identity == 2) { // Boiler: riveted copper, a cream gauge on the belly, a red valve wheel at the neck
		color = mix(vec3(0.74,0.42,0.24), vec3(0.62,0.34,0.20), grain * 0.5);
		metal = 0.7;
		rough = 0.35;
		float seam = band(p.y, 0.090, 0.098) + band(p.y, 0.200, 0.208);
		if (seam > 0.5) { color = vec3(0.46,0.26,0.16); if (fract(angle * 12.0 / 6.2831853) < 0.25) color = brass; }
		vec2 dial = vec2(p.x, p.y - 0.14);
		if (front > 0.5 && length(dial) < 0.028) { color = length(dial) > 0.023 ? brass : vec3(0.95,0.92,0.82); metal = 0.1; rough = 0.4; }
		if (front > 0.5 && length(dial) < 0.023 && abs(dial.x + dial.y) < 0.003 && dial.y > 0.0) color = vec3(0.1);
		if (front < 0.5 && abs(p.x) < 0.016 && band(p.y, 0.235, 0.265) > 0.5) { color = vec3(0.78,0.12,0.10); metal = 0.3; }
	} else if (identity == 3) { // Crucible: cast iron with two raised bands, a lip of molten iron at the head
		color = mix(vec3(0.34,0.34,0.36), vec3(0.26,0.26,0.28), grain * 0.6);
		metal = 0.6;
		rough = 0.55;
		if (band(p.y, 0.060, 0.072) > 0.5 || band(p.y, 0.250, 0.262) > 0.5) color = vec3(0.44,0.44,0.46);
		if (p.y > 0.335) { color = mix(molten, vec3(1.0,0.86,0.40), grain * 0.5); glow = molten * 1.4; metal = 0.0; rough = 0.8; }
	} else if (identity == 5) { // Wrecking Ball: battered iron, round dents, rust scrapes, a bolted lug and its three links of chain
		vec3 n = normalize(p);
		color = mix(vec3(0.42,0.43,0.46), vec3(0.34,0.35,0.38), grain * 0.6);
		metal = 0.55;
		rough = 0.5;
		vec3 dents[6] = vec3[](vec3(-0.8,0.35,0.45), vec3(0.35,-0.75,0.5), vec3(-0.3,-0.35,-0.85), vec3(0.7,0.45,-0.5), vec3(-0.6,-0.7,0.3), vec3(-0.1,0.6,-0.75));
		for (int i = 0; i < 6; i++) {
			float a = away(n, dents[i]);
			if (a < 0.26) color = vec3(0.21,0.21,0.24); else if (a < 0.31) color = vec3(0.60,0.62,0.65);
		}
		float scrape = sin(n.x * 9.0 + n.y * 14.0 - n.z * 6.0) + 0.55 * sin(n.y * 23.0 + n.z * 17.0);
		if (scrape > 1.12 && hash(floor(p * 400.0)) > 0.3) { color = mix(vec3(0.56,0.29,0.15), vec3(0.40,0.19,0.11), grain); metal = 0.1; rough = 0.85; }
		// The lug sits on the right side; the links hang from it round the ball.
		float side = atan(n.z, n.x);
		float drop = asin(clamp(n.y, -1.0, 1.0));
		if (abs(side - 0.75) < 0.24 && abs(drop - 0.12) < 0.22) {
			color = vec3(0.60,0.61,0.64);
			if (abs(side - 0.75) > 0.19 || abs(drop - 0.12) > 0.17) color = vec3(0.13,0.13,0.15);
		}
		for (int i = 0; i < 3; i++) {
			vec2 at = vec2((side - 0.75) * cos(drop), drop + 0.02 + float(i) * 0.30);
			float link = length(at * vec2(1.7, 1.0));
			if (link < 0.21 && link > 0.10) { color = link > 0.185 || link < 0.12 ? vec3(0.10,0.10,0.12) : vec3(0.70,0.71,0.74); metal = 0.75; rough = 0.3; }
		}
	} else if (identity == 6) { // Cannonball: soot-black cast iron, matte, one raised casting seam, a dull ember scorch low on a side
		vec3 n = normalize(p);
		color = mix(vec3(0.115,0.115,0.13), vec3(0.075,0.075,0.09), grain);
		metal = 0.25;
		rough = 0.8;
		float seam = abs(dot(n, normalize(vec3(0.92, 0.0, 0.39))) + 0.18);
		if (seam < 0.075) color = seam < 0.035 ? vec3(0.30,0.30,0.33) : vec3(0.04,0.04,0.05);
		float scorch = away(n, vec3(0.55, -0.45, 0.7)) + (hash(floor(p * 160.0)) - 0.5) * 0.16;
		if (scorch < 0.42) { color = scorch < 0.24 ? vec3(0.66,0.27,0.10) : vec3(0.34,0.12,0.06); glow = color * (scorch < 0.24 ? 0.55 : 0.25); }
	} else if (identity == 7) { // Spark Ball: petrol enamel, an ivory star round the grip, four kinked copper forks, a second star behind
		vec3 n = normalize(p);
		float swirl = sin(n.x * 7.0 + 2.0 * sin(n.y * 5.0 + n.z * 4.0)) + 0.6 * sin(n.y * 13.0 - n.z * 9.0 + n.x * 4.0);
		color = mix(vec3(0.030,0.150,0.190), vec3(0.050,0.260,0.310), smoothstep(-0.6, 0.9, swirl));
		if (swirl > 1.15) color = vec3(0.14,0.46,0.50);
		color *= 0.92 + grain * 0.12;
		metal = 0.25;
		rough = 0.18;
		float out_from = away(n, vec3(0.0, 0.03, 1.0)); // from the grip's middle, round to the back
		float turn = atan(n.y - 0.03, n.x);
		// Four forks on the diagonals, clear of the roll spots; each bends once, as on the card.
		float bend = 0.34 * (abs(out_from - 1.45) / 0.65 - 0.5);
		float fork = abs(mod(turn + bend, 1.5707963) - 0.7853982) * sin(out_from);
		if (out_from > 0.70 && out_from < 2.10 && fork < 0.29) {
			color = fork < 0.09 ? vec3(1.0,0.66,0.38) : vec3(0.90,0.46,0.21);
			if (fork > 0.235 || out_from < 0.75 || out_from > 2.04) color = vec3(0.30,0.12,0.06);
			metal = 0.55;
			rough = 0.3;
		}
		// The star: eight separate shards, long and short by turns, pointing away from the grip and
		// lying between the forks; the one behind streams past as the ball rolls.
		float centre = min(out_from, 3.1415927 - out_from);
		float ray = turn * 8.0 / 6.2831853;
		float tip = mod(floor(ray), 2.0) < 0.5 ? 1.00 : 0.80;
		float half_width = 0.27 * (tip - centre) / (tip - 0.50);
		if (centre > 0.50 && abs(fract(ray) - 0.5) < half_width) {
			color = abs(fract(ray) - 0.5) < half_width * 0.45 ? vec3(1.0,0.93,0.70) : vec3(0.86,0.70,0.40);
			metal = 0.2;
			rough = 0.35;
		}
	} else if (identity == 8) { // Splitter Ball: cream, a dark seam in brass rails beside the grip, brass arrows pointing away from it
		vec3 n = normalize(p);
		float cloud = sin(n.x * 8.0 + 2.0 * sin(n.y * 6.0)) * sin(n.z * 7.0 + n.y * 5.0);
		color = mix(vec3(0.90,0.83,0.70), vec3(0.97,0.92,0.82), smoothstep(-0.5, 0.5, cloud)) * (0.96 + grain * 0.05);
		rough = 0.28;
		vec3 across = normalize(vec3(0.68, 0.20, -0.70)); // the seam's plane keeps clear of the grip
		vec3 ahead = normalize(vec3(0.0, 1.0, 0.0) - across * across.y);
		float round_seam = atan(dot(n, cross(across, ahead)), dot(n, ahead));
		float from_seam = asin(clamp(dot(n, across), -1.0, 1.0));
		float jog = fract(round_seam * 6.0 / 6.2831853) < 0.5 ? 0.035 : -0.035;
		float seam = abs(from_seam - jog);
		float along = mod(round_seam + 0.6, 1.5707963) - 0.7853982;
		float arrow = abs(from_seam) + abs(along) * 0.9;
		if (abs(along) < 0.30 && abs(from_seam) > 0.24 && (abs(arrow - 0.60) < 0.045 || abs(arrow - 0.44) < 0.045)) { color = vec3(0.70,0.46,0.14); metal = 0.55; }
		if (seam < 0.185) { color = vec3(0.30,0.18,0.06); metal = 0.3; }
		if (seam < 0.165) { color = brass; metal = 0.6; rough = 0.25; }
		if (seam < 0.090) { color = vec3(0.07,0.13,0.15); metal = 0.3; rough = 0.4; }
		if (seam < 0.050 && abs(fract(round_seam * 12.0 / 6.2831853) - 0.5) < 0.12) { color = brass; metal = 0.6; }
	} else { // Counterweight: dark steel, an iron belt round it with a brass weight block
		vec3 n = normalize(p);
		color = mix(steel, steel * 0.86, grain * 0.4);
		metal = 0.65;
		rough = 0.3;
		if (abs(n.y) < 0.13) {
			color = iron * 1.4;
			rough = 0.45;
			if (abs(n.y) > 0.095 && fract(atan(n.z, n.x) * 10.0 / 6.2831853) < 0.12) color = vec3(0.62,0.62,0.66);
			if (n.x > 0.82) { color = brass; metal = 0.8; rough = 0.25; }
		}
	}
	ALBEDO = color;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
}
