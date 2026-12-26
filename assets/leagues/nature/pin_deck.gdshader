shader_type spatial;
render_mode unshaded;
// UI-A6 standard, Nature (Claude, W21-15): weathered planks on the existing kickbacks and
// cushion, moss creeping up from the foot and a line of ivy leaves along the top. Static:
// no lighting, displacement, geometry or collision changes.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
 vec2 p = floor(UV * 128.0) / 128.0;
 float edge = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
 vec3 ink = vec3(0.05, 0.04, 0.03);
 float plank = floor(p.x * 7.0);
 vec3 c = mix(vec3(0.30, 0.22, 0.15), vec3(0.39, 0.30, 0.21), hash(vec2(plank, 1.0)));
 c *= 0.93 + 0.12 * hash(vec2(plank * 3.0 + floor(p.x * 60.0), floor(p.y * 9.0)));
 if (fract(p.x * 7.0) < 0.07) c = ink;
 // Moss from the foot, higher in some planks than others.
 float reach = 0.74 + 0.16 * hash(vec2(plank, 2.0)) - 0.05 * sin(p.x * 40.0);
 if (p.y > reach) c = mix(vec3(0.24, 0.36, 0.14), vec3(0.42, 0.56, 0.22), hash(floor(p * 64.0)));
 // Ivy along the top: a stem and its leaves, each with a light edge.
 float stem = 0.085 + 0.02 * sin(p.x * 31.0);
 if (abs(p.y - stem) < 0.010) c = vec3(0.23, 0.17, 0.10);
 vec2 cell = vec2(fract(p.x * 15.0) - 0.5, (p.y - stem - (mod(floor(p.x * 15.0), 2.0) < 0.5 ? 0.028 : -0.028)) * 15.0);
 float leaf = abs(cell.x) * 1.15 + abs(cell.y);
 if (leaf < 0.44) c = leaf > 0.33 ? vec3(0.10, 0.18, 0.07) : (cell.y < 0.0 ? vec3(0.50, 0.68, 0.28) : vec3(0.29, 0.46, 0.18));
 if (edge < 0.025) c = ink;
 ALBEDO = c;
}
