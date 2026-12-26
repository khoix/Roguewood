shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// W21-18 (AV-NA3): the skins Nature's modifications lay over their pin or ball
// (nature_mark.gd). Object coordinates turn with the body, so they roll with a ball.
uniform int kind = 0; // 0 Ivy, 1 Moss Wrap, 2 Beeswax, 3 Harvest Edge, 4 a Graft's binding
uniform float amount = 1.0; // Ivy: how high it has climbed. Harvest Edge: 1 in Autumn.
varying vec3 at;
void vertex() { at = VERTEX; }
float hash(vec3 q) { return fract(sin(dot(q, vec3(12.9898,78.233,37.719))) * 43758.5453); }
float soft(vec3 q) { // smooth noise, 0 to 1
	vec3 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 p = floor(at / 0.0018) * 0.0018;
	vec3 color = vec3(1.0);
	float rough = 0.8;
	float shine = 0.0;
	if (kind == 0) { // two dark stems winding up from the deck, a pointed leaf at each step
		float top = 0.045 + 0.245 * amount;
		float turn = atan(p.z, p.x) / 6.2831853;
		if (p.y > top) discard;
		float stem = 1.0;
		for (int k = 0; k < 2; k++) stem = min(stem, abs(fract(p.y / 0.16 - turn + float(k) * 0.5 + 0.03 * sin(p.y * 90.0)) - 0.5));
		vec2 cell = vec2((turn + 0.5) * 9.0, p.y / 0.030);
		cell.x += mod(floor(cell.y), 2.0) * 0.5;
		vec2 q = fract(cell) - 0.5;
		float pick = hash(vec3(floor(cell), 7.0));
		q *= 0.85 + 0.4 * pick;
		float leaf = max(abs(q.x) * 1.25 + max(q.y, -q.y * 0.5) * 0.9, 0.0); // broad below, pointed above
		bool leafy = leaf < 0.40 && pick > 0.28;
		if (!leafy && stem > 0.035) discard;
		color = leafy ? (abs(q.x) < 0.04 ? vec3(0.66,0.82,0.52) : mix(vec3(0.07,0.27,0.13), vec3(0.15,0.42,0.19), pick)) : vec3(0.30,0.20,0.12);
		if (leafy && leaf > 0.33) color = vec3(0.42,0.62,0.36);
	} else if (kind == 1) { // soft moss in patches, the ball showing between them
		vec3 n = normalize(at);
		float patch = soft(n * 4.2) * 0.65 + soft(n * 10.0) * 0.35;
		if (patch < 0.46) discard;
		color = mix(vec3(0.16,0.36,0.10), vec3(0.52,0.74,0.25), hash(floor(p * 620.0)) * 0.75 + 0.2 * patch);
		if (patch < 0.485) color = vec3(0.12,0.26,0.08);
		rough = 1.0;
	} else if (kind == 2) { // clear pale wax, thicker where it ran, with one bright rub
		vec3 n = normalize(at);
		float run = smoothstep(0.35, 0.75, soft(vec3(n.x * 9.0, n.y * 2.2, n.z * 9.0)));
		color = mix(vec3(1.0,0.90,0.52), vec3(1.0,0.80,0.30), run);
		ALPHA = 0.20 + 0.42 * run;
		rough = 0.08;
		shine = 0.12;
	} else if (kind == 3) { // a copper band round the middle, brighter at its edges, aglow in Autumn
		vec3 n = normalize(at);
		float off = abs(dot(n, normalize(vec3(0.35, 0.90, 0.25))));
		if (off > 0.115) discard;
		color = off > 0.085 ? vec3(1.0,0.72,0.42) : mix(vec3(0.72,0.34,0.15), vec3(0.88,0.48,0.22), hash(floor(p * 300.0)));
		color = mix(color * 0.72, mix(color, vec3(1.0,0.62,0.18), 0.45), amount);
		rough = 0.25;
		shine = 0.75 * amount;
	} else { // twine wound close round the neck
		if (p.y < 0.226 || p.y > 0.252) discard;
		float wind = fract((p.y - 0.226) / 0.0065 + atan(p.z, p.x) * 0.16);
		color = mix(vec3(0.50,0.36,0.20), vec3(0.86,0.71,0.46), sin(wind * 3.1415927));
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	EMISSION = color * shine;
}
