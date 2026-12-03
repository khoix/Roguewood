shader_type spatial;
render_mode blend_mix;
uniform bool active = true;
uniform bool effects_enabled = true;
varying vec3 local;
void vertex(){ local=VERTEX; VERTEX += NORMAL * .0008; }
void fragment(){
 float scratch=fract(sin(dot(floor(local*850.0),vec3(12.1,57.4,31.7)))*43758.5);
 vec3 copper=mix(vec3(.46,.16,.055),vec3(.87,.47,.22),scratch*.45);
 ALBEDO=active ? copper : vec3(.16,.18,.19);
 METALLIC=.55;ROUGHNESS=active ? .36 : .85;ALPHA=active ? .82 : .88;
 EMISSION=(active && effects_enabled) ? copper*.12 : vec3(0.0);
}
