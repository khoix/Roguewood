shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Wave 18: Royal's in-play looks, drawn from the Nano item art. Only the surface
// changes; object coordinates turn with the body. Pins stand 0 to 0.38 m.
uniform int identity = 0; // 0 Page, 1 Throne, 2 Marble, 3 Coffer, 4 Regent Ball, 5 Scepter Ball, 6 Orb Ball, 7 Signet Pin
varying vec3 local;
void vertex() { local = VERTEX; }
float band(float y, float a, float b) { return step(a,y) * (1.0-step(b,y)); }
float hash(vec3 q) { return fract(sin(dot(q, vec3(12.9898,78.233,37.719))) * 43758.5453); }
void fragment() {
	vec3 p = floor(local / 0.0015) * 0.0015;
	float grain = hash(floor(p * 1200.0));
	vec3 ivory = vec3(0.94,0.86,0.70);
	vec3 gold = vec3(0.86,0.62,0.18);
	vec3 plum = vec3(0.36,0.06,0.16);
	vec3 royal_blue = vec3(0.10,0.20,0.52);
	vec3 color = ivory;
	float metal = 0.05;
	float rough = 0.30;
	float front = step(0.0, p.z);
	if (identity == 0) { // Page: a blue-and-gold tabard on the belly
		color = mix(ivory, plum, max(band(p.y,0.250,0.262),band(p.y,0.280,0.292)));
		if (front > 0.5 && p.y > 0.06 && p.y < 0.19) {
			float check = mod(floor(p.x/0.022) + floor(p.y/0.03), 2.0);
			color = mix(royal_blue, gold, check);
			if (abs(p.x) > 0.045 || abs(p.y-0.06) < 0.004 || abs(p.y-0.19) < 0.004) color = gold;
		}
	} else if (identity == 1) { // Throne: a gilt crown band at the neck on a plum collar
		color = mix(ivory, plum, band(p.y,0.235,0.255));
		float crown = band(p.y,0.255,0.272) + band(p.y,0.272,0.290) * step(0.55, abs(sin(atan(p.z,p.x)*5.0)));
		if (crown > 0.5) { color = gold; metal = 0.7; rough = 0.22; }
		color = mix(color, gold, band(p.y,0.004,0.012));
	} else if (identity == 2) { // Marble: grey veins, a gold neck ring
		float vein = abs(sin(p.y*90.0 + sin(p.x*140.0)*1.6 + sin(p.z*120.0)*1.3));
		color = mix(vec3(0.93,0.93,0.94), vec3(0.52,0.53,0.58), (1.0-smoothstep(0.0,0.08,vein))*0.8);
		color *= 0.96 + grain*0.06;
		rough = 0.14;
		if (band(p.y,0.262,0.280) > 0.5) { color = gold; metal = 0.7; }
	} else if (identity == 3) { // Coffer: barrel staves, iron hoops, a brass lock
		float angle = atan(p.z,p.x);
		float stave = step(0.92, fract(angle*12.0/6.2831853));
		color = mix(vec3(0.36,0.20,0.09), vec3(0.50,0.30,0.14), grain*0.5) * (1.0-stave*0.45);
		rough = 0.6;
		float hoop = max(band(p.y,0.040,0.055), max(band(p.y,0.205,0.220), band(p.y,0.290,0.302)));
		if (hoop > 0.5) { color = vec3(0.20,0.21,0.22); metal = 0.7; rough = 0.4; }
		if (front > 0.5 && abs(p.x) < 0.018 && abs(p.y-0.13) < 0.022) { color = gold; metal = 0.75; rough = 0.25; }
		if (p.y > 0.31) color = vec3(0.30,0.17,0.08);
	} else if (identity == 7) { // Signet: white marble, a gold signet seal for a head, a crown on its face
		float vein = abs(sin(p.y*80.0 + sin(p.x*120.0)*1.4 + sin(p.z*110.0)*1.2));
		color = mix(vec3(0.95,0.94,0.93), vec3(0.62,0.62,0.66), (1.0-smoothstep(0.0,0.07,vein))*0.6);
		rough = 0.18;
		if (band(p.y,0.250,0.262) > 0.5 || band(p.y,0.274,0.282) > 0.5) { color = gold; metal = 0.7; rough = 0.25; }
		if (p.y > 0.300) {
			color = vec3(0.95,0.72,0.24); metal = 0.35; rough = 0.3;
			// the seal's face: a small crown pressed into the top
			vec2 q = vec2(p.x, p.z) / 0.03;
			float crown = step(abs(q.x), 0.6) * step(-0.35, q.y) * step(q.y, 0.05) + step(abs(q.x), 0.6) * step(0.05, q.y) * step(q.y, 0.45) * step(0.5, abs(sin(q.x * 7.85)));
			if (p.y > 0.365 && crown > 0.5) color = vec3(0.55,0.36,0.08);
		}
	} else { // the balls
		vec3 n = normalize(p);
		if (identity == 4) { // Regent: plum with a gold crown band at the equator
			color = mix(plum, vec3(0.46,0.10,0.22), grain*0.3);
			rough = 0.22;
			if (abs(n.y) < 0.13) { color = gold; metal = 0.75; rough = 0.2; }
			if (abs(n.y) < 0.13 && n.z > 0.9 && abs(n.x) < 0.2) color = vec3(0.98,0.84,0.40);
		} else if (identity == 6) { // Orb: polished gold, a jewelled cross-strap (red and blue stones)
			color = mix(vec3(0.95,0.72,0.24), vec3(1.0,0.86,0.40), grain*0.3);
			metal = 0.35; rough = 0.3; // a lower metal than the trim: a whole gold ball goes dark without reflections
			float strap_a = abs(n.y), strap_b = abs(n.x);
			if (strap_a < 0.10 || strap_b < 0.10) {
				color = vec3(0.78,0.54,0.14); metal = 0.4;
				float along = (strap_a < 0.10) ? atan(n.z, n.x) : atan(n.z, n.y);
				if (fract(along * 7.0 / 3.14159) < 0.28 && min(strap_a, strap_b) < 0.05) {
					color = (mod(floor(along * 7.0 / 3.14159), 2.0) < 1.0) ? vec3(0.72,0.06,0.12) : vec3(0.10,0.22,0.70);
					metal = 0.1; rough = 0.1;
				}
			}
		} else { // Scepter: deep blue with a gilt scepter across the face
			color = mix(royal_blue, vec3(0.06,0.13,0.36), grain*0.4);
			rough = 0.2;
			float rod = abs(n.x - n.y) / 1.414;
			if (n.z > 0.0 && rod < 0.035 && abs(n.x + n.y) < 1.1) { color = gold; metal = 0.75; }
			if (n.z > 0.0 && length(vec2(n.x - 0.42, n.y - 0.42)) < 0.08) { color = vec3(0.98,0.80,0.32); metal = 0.8; }
		}
	}
	ALBEDO = color;
	METALLIC = metal;
	ROUGHNESS = rough;
}
