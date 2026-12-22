shader_type spatial;
render_mode unshaded;
// UI-A6 standard, Foundry (Claude, W20-12): sooty riveted steel plates on the existing
// kickbacks and cushion, a rivet at each plate's corners, a hazard band of yellow and
// black along the top and a line of ember glow at the foot. Static: no lighting,
// displacement, geometry or collision changes.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
 vec2 p = floor(UV * 128.0) / 128.0;
 float edge = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
 vec3 ink = vec3(0.04, 0.03, 0.03);
 vec3 steel = vec3(0.22, 0.21, 0.22);
 vec3 steel_light = vec3(0.46, 0.45, 0.46);
 vec3 soot = vec3(0.10, 0.09, 0.09);
 vec3 hazard = vec3(0.95, 0.72, 0.10);
 vec3 ember = vec3(1.0, 0.45, 0.12);
 vec3 c = mix(steel, soot, 0.35 * hash(floor(p * 48.0)));
 // Plates, each riveted at its corners.
 vec2 cell = fract(p * vec2(4.0, 2.0));
 float seam = min(min(cell.x, 1.0 - cell.x) * 4.0, min(cell.y, 1.0 - cell.y) * 2.0);
 if (seam < 0.05) c = soot;
 vec2 corner = abs(cell - 0.5) * vec2(4.0, 2.0);
 if (length(corner - vec2(1.7, 0.84)) < 0.09) c = steel_light;
 // The hazard band along the top.
 if (p.y < 0.12 && p.y > 0.02) c = fract((p.x * 12.0) + p.y * 6.0) < 0.5 ? hazard : ink;
 // Ember glow along the foot.
 if (p.y > 0.93 && p.y < 0.98) c = mix(ember, soot, 0.5 * hash(vec2(floor(p.x * 64.0), 3.0)));
 if (edge < 0.025) c = ink;
 ALBEDO = c;
}
