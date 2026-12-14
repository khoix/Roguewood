shader_type spatial;
render_mode unshaded;
// UI-A6 standard, Spectral (Claude, W19-11): midnight-indigo velvet panels on the
// existing kickbacks and cushion, framed in tarnished-silver moulding, a small frost
// snowflake at each panel's centre and a band of frost along the top. Static: no
// lighting, displacement, geometry or collision changes.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
 vec2 p = floor(UV * 128.0) / 128.0;
 float edge = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
 vec3 ink = vec3(0.02, 0.03, 0.06);
 vec3 velvet = vec3(0.08, 0.10, 0.24);
 vec3 silver = vec3(0.72, 0.78, 0.84);
 vec3 silver_dark = vec3(0.36, 0.40, 0.46);
 vec3 frost = vec3(0.70, 0.92, 0.90);
 vec3 c = velvet * (0.86 + 0.14 * hash(floor(p * 64.0)));
 // Panels, each framed in silver moulding.
 vec2 cell = fract(p * vec2(3.0, 1.0));
 float frame = min(min(cell.x, 1.0 - cell.x) * 3.0, min(cell.y, 1.0 - cell.y));
 if (frame < 0.06) c = silver_dark;
 if (frame < 0.04 && frame > 0.02) c = silver;
 // A six-armed snowflake at each panel's centre.
 vec2 d = (cell - vec2(0.5, 0.55)) * vec2(3.0, 1.0);
 float r = length(d);
 float arm = abs(sin(atan(d.y, d.x) * 3.0));
 if (r < 0.16 && arm < 0.22) c = frost;
 if (r < 0.04) c = frost;
 // Frost along the top: an icicle fringe.
 float drip = 0.03 + 0.05 * hash(vec2(floor(p.x * 48.0), 1.0));
 if (p.y < drip + 0.03 && p.y > 0.02) c = mix(frost, silver, step(0.5, hash(vec2(floor(p.x * 96.0), 2.0))));
 if (edge < 0.025) c = ink;
 ALBEDO = c;
}
