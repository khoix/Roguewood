shader_type spatial;
render_mode unshaded;
// UI-A6 standard, Salvage (Claude, 2026-11-30): rusted steel plate on the existing
// kickbacks and cushion: riveted panels, rust streaks running down from the seams, and
// a hazard-striped band along the top. Static (nothing animates): no lighting, displacement,
// geometry or collision changes.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
 vec2 p = floor(UV * 128.0) / 128.0;
 float edge = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
 vec3 ink = vec3(0.06, 0.06, 0.06);
 vec3 steel = vec3(0.26, 0.27, 0.28);
 vec3 rust = vec3(0.42, 0.19, 0.08);
 vec3 hazard = vec3(0.86, 0.66, 0.14);
 // Plate tone varies panel to panel; a fine grain within.
 float panel = floor(p.x * 3.0);
 vec3 c = steel * (0.85 + 0.25 * hash(vec2(panel, 1.0))) * (0.94 + 0.06 * hash(floor(p * 64.0)));
 // Rust streaks running down from the panel seams and rivets.
 float seam_x = abs(fract(p.x * 3.0) - 0.5);
 float streak = hash(vec2(floor(p.x * 48.0), panel));
 if (streak > 0.72 && p.y > 0.2) c = mix(c, rust, 0.35 + 0.35 * (1.0 - p.y));
 if (hash(floor(p * 10.0) + panel) > 0.86) c = mix(c, rust, 0.6);
 // Panel joins, riveted.
 if (seam_x > 0.485) c = ink;
 if (seam_x > 0.43 && seam_x < 0.46 && abs(fract(p.y * 8.0) - 0.5) < 0.06) c = steel * 1.6;
 // The hazard band along the top: yellow and black diagonals.
 if (p.y < 0.085 && p.y > 0.03) c = mod(floor((p.x + p.y) * 32.0), 2.0) < 1.0 ? hazard : ink;
 if (edge < 0.025) c = ink;
 ALBEDO = c;
}
