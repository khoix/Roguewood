shader_type spatial;
render_mode unshaded;
// UI-A6 standard, Royal (Claude, 2026-12-08): plum velvet panels on the existing
// kickbacks and cushion, framed in gilt moulding, with a gold fleur at each panel's
// centre and a band of gold braid along the top. Static: no lighting, displacement,
// geometry or collision changes.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
 vec2 p = floor(UV * 128.0) / 128.0;
 float edge = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
 vec3 ink = vec3(0.05, 0.03, 0.04);
 vec3 velvet = vec3(0.30, 0.07, 0.17);
 vec3 gold = vec3(0.86, 0.66, 0.26);
 vec3 gold_dark = vec3(0.50, 0.36, 0.12);
 vec3 c = velvet * (0.88 + 0.12 * hash(floor(p * 64.0)));
 // Panels, each framed in gilt moulding.
 vec2 cell = fract(p * vec2(3.0, 1.0));
 float frame = min(min(cell.x, 1.0 - cell.x) * 3.0, min(cell.y, 1.0 - cell.y));
 if (frame < 0.06) c = gold_dark;
 if (frame < 0.04 && frame > 0.02) c = gold;
 // A small gold lozenge at each panel's centre.
 vec2 d = abs(cell - vec2(0.5, 0.55));
 if (d.x * 3.0 + d.y < 0.12) c = gold;
 // Braid along the top.
 if (p.y < 0.085 && p.y > 0.03) c = mod(floor((p.x - p.y) * 40.0), 2.0) < 1.0 ? gold : gold_dark;
 if (edge < 0.025) c = ink;
 ALBEDO = c;
}
