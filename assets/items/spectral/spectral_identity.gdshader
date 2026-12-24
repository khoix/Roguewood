shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// W19-11 (E22-L05): Spectral's in-play looks, drawn from the Nano item art. Only the
// surface changes; object coordinates turn with the body. Pins stand 0 to 0.38 m.
uniform int identity = 0; // 0 Frost Pin, 1 Phantom Pin, 2 Bell Pin, 3 Revenant Ball, 4 Spectre Ball, 5 Wraith Ball (W19-13), 6 Ghost Ball
varying vec3 local;
void vertex() { local = VERTEX; }
float band(float y, float a, float b) { return step(a,y) * (1.0-step(b,y)); }
float hash(vec3 q) { return fract(sin(dot(q, vec3(12.9898,78.233,37.719))) * 43758.5453); }
void fragment() {
	vec3 p = floor(local / 0.0015) * 0.0015;
	float grain = hash(floor(p * 1200.0));
	vec3 ivory = vec3(0.94,0.88,0.76);
	vec3 silver = vec3(0.70,0.74,0.80);
	vec3 frost = vec3(0.82,0.93,0.98);
	vec3 ice = vec3(0.55,0.78,0.95);
	vec3 teal = vec3(0.55,0.88,0.84);
	vec3 violet = vec3(0.34,0.16,0.42);
	vec3 color = ivory;
	float metal = 0.05;
	float rough = 0.30;
	vec3 glow = vec3(0.0);
	float front = step(0.0, p.z);
	float angle = atan(p.z, p.x);
	if (identity == 0) { // Frost: rimed white, icicles from the neck stripe, crystals at the foot
		color = mix(frost, vec3(1.0), grain * 0.5);
		rough = 0.18;
		float icicle = band(p.y, 0.20 + 0.05 * hash(vec3(floor(angle * 6.0), 1.0, 1.0)), 0.262);
		if (band(p.y, 0.250, 0.262) > 0.5) color = ice;
		else if (icicle > 0.5 && fract(angle * 12.0 / 6.2831853) < 0.35) color = ice;
		if (p.y < 0.035 && fract(angle * 7.0 / 6.2831853) < 0.5) { color = ice; rough = 0.1; }
	} else if (identity == 1) { // Phantom: a pale sheet-ghost, two dark eyes, a ragged hem
		color = mix(teal, vec3(0.90,0.98,0.96), 0.55 + grain * 0.15);
		rough = 0.65;
		float fold = abs(sin(angle * 5.0 + p.y * 30.0));
		color *= 0.9 + 0.1 * fold;
		if (front > 0.5 && p.y > 0.30 && p.y < 0.33 && abs(abs(p.x) - 0.012) < 0.006) color = vec3(0.06,0.08,0.12);
		if (p.y < 0.02 + 0.015 * abs(sin(angle * 9.0))) color *= 0.7;
	} else if (identity == 2) { // Bell: ivory, two silver bands, a silver bell on a violet ribbon
		color = ivory * (0.97 + grain * 0.04);
		rough = 0.25;
		if (band(p.y,0.236,0.246) > 0.5 || band(p.y,0.272,0.282) > 0.5) { color = silver; metal = 0.7; rough = 0.25; }
		if (band(p.y,0.252,0.266) > 0.5) color = violet;
		if (front > 0.5 && abs(p.x) < 0.016 && p.y > 0.205 && p.y < 0.252) { color = silver; metal = 0.75; rough = 0.2; }
	} else { // the balls
		vec3 n = normalize(p);
		if (identity == 3) { // Revenant: grey-violet, a silver spiral, a curl of teal mist round the equator
			color = mix(vec3(0.58,0.54,0.66), vec3(0.46,0.42,0.56), grain * 0.4);
			rough = 0.3;
			float spiral = abs(sin(atan(n.y, n.x) * 1.0 + length(n.xy) * 9.0));
			if (n.z > 0.3 && spiral < 0.12) { color = silver; metal = 0.5; }
			if (abs(n.y + 0.15 * sin(atan(n.z, n.x) * 2.0)) < 0.14) { color = teal; rough = 0.5; }
		} else if (identity == 5) { // Wraith: midnight indigo, a faint violet swirl, its outline lit frost white
			color = mix(vec3(0.10,0.11,0.24), vec3(0.16,0.15,0.32), grain * 0.5);
			rough = 0.22;
			float swirl = abs(sin(atan(n.y, n.x) * 2.0 + length(n.xy) * 6.0));
			if (n.z > 0.2 && swirl < 0.1) color = vec3(0.30,0.24,0.46);
			float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
			color = mix(color, vec3(0.86,0.94,1.0), rim * 0.8);
			glow = vec3(0.55,0.68,0.9) * rim * 0.35;
		} else if (identity == 6) { // Ghost: grey mist in a dither, cream ribbons edged in brass, dark hollows between them
			vec3 axis = normalize(vec3(0.45, 0.80, 0.25));
			vec3 side = normalize(cross(axis, vec3(0.0, 0.0, 1.0)));
			float turn = atan(dot(n, cross(axis, side)), dot(n, side));
			float height = asin(clamp(dot(n, axis), -1.0, 1.0));
			float mist = sin(n.x * 5.0 + 2.0 * sin(n.y * 4.0 + n.z * 3.0));
			float checker = mod(floor(p.x / 0.0045) + floor(p.y / 0.0045) + floor(p.z / 0.0045), 2.0);
			color = mix(vec3(0.60,0.64,0.62), vec3(0.80,0.79,0.72), smoothstep(-0.7, 0.7, mist + (checker - 0.5) * 0.9));
			rough = 0.25;
			float upper = 0.50 + 0.30 * sin(turn * 2.0);
			float lower = -0.42 + 0.30 * sin(turn * 2.0 + 2.4);
			float gap = upper - lower; // a hollow narrows to a point where the ribbons near each other
			float hollow = min(gap * 0.5, (gap - 0.72) * 1.2) - abs(height - (upper + lower) * 0.5);
			if (hollow > 0.0) { color = vec3(0.56,0.36,0.13); metal = 0.45; }
			if (hollow > 0.045) { color = mix(vec3(0.10,0.19,0.21), vec3(0.24,0.36,0.37), smoothstep(-0.8, 0.8, mist)); metal = 0.05; rough = 0.12; }
			float ribbon = min(abs(height - upper), abs(height - lower));
			if (ribbon < 0.165) { color = vec3(0.56,0.36,0.13); metal = 0.45; }
			if (ribbon < 0.125) { color = vec3(0.95,0.90,0.78) * (0.95 + grain * 0.06); metal = 0.05; rough = 0.3; }
		} else { // Spectre: frosted pale teal, a white swirl inside, a tarnished-silver band
			color = mix(teal, vec3(0.70,0.92,0.90), grain * 0.3);
			rough = 0.15;
			float swirl = abs(sin(atan(n.y, n.x) * 2.0 + length(n.xy) * 7.0));
			if (n.z > 0.0 && swirl < 0.2) color = vec3(0.95,1.0,1.0);
			if (abs(n.z) < 0.08) { color = vec3(0.50,0.52,0.56); metal = 0.6; rough = 0.3; }
		}
	}
	ALBEDO = color;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
}
