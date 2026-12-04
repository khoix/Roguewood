shader_type spatial;
render_mode specular_schlick_ggx;
// Object-space wood grain and riveted repair plate move with the original body.
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 p=floor(local*800.0)/800.0;
 float grain=fract(sin(dot(floor(p*vec3(1500.0,95.0,1500.0)),vec3(17.13,39.47,71.2)))*43758.5453);
 vec3 wood=mix(vec3(.26,.12,.045),vec3(.70,.43,.19),grain*.7+.2);
 float neck=step(.254,p.y)*step(p.y,.274);
 wood=mix(wood,vec3(.43,.12,.065),neck);
 float plate=step(abs(p.x),.046)*step(abs(p.y-.135),.048)*step(.028,p.z);
 vec3 tin=mix(vec3(.30,.36,.38),vec3(.58,.62,.62),grain*.4);
 vec2 rivet=vec2(abs(p.x)-.033,abs(p.y-.135)-.034);
 float head=(1.0-smoothstep(.003,.006,length(rivet)))*plate;
 ALBEDO=mix(mix(wood,tin,plate),vec3(.76,.41,.17),head);
 METALLIC=plate*.65;ROUGHNESS=mix(.78,.43,plate);
}
