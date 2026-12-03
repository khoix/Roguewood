shader_type spatial;
render_mode specular_schlick_ggx;
uniform int identity = 0;
uniform float carried_modifications = 0.0;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
 vec3 p=floor(local*700.0)/700.0;
 float grain=fract(sin(dot(floor(p*900.0),vec3(17.13,39.47,71.2)))*43758.5453);
 vec3 steel=mix(vec3(.12,.16,.18),vec3(.26,.30,.31),grain);
 vec3 copper=vec3(.64,.29,.095);
 float rough=.52;
 if(identity==0){
  // Staggered oval iron links on two belts, legible around the whole pin.
  float angle=atan(p.z,p.x)/6.2831853+.5;
  vec2 cell=vec2(fract(angle*10.0+floor(p.y*18.0)*.5)-.5,fract(p.y*18.0)-.5);
  float oval=length(cell*vec2(1.0,1.65));
  float link=(1.0-smoothstep(.06,.11,abs(oval-.36)))*step(.07,p.y)*step(p.y,.245);
  steel=mix(steel,vec3(.59,.58,.48),link);
  float band=step(.252,p.y)*step(p.y,.266)+step(.284,p.y)*step(p.y,.298);
  steel=mix(steel,copper,clamp(band,0.0,1.0));
 }else if(identity==1){
  steel=mix(vec3(.57,.65,.67),vec3(.82,.85,.78),grain*.3);
  float collar=step(.255,p.y)*step(p.y,.273);
  steel=mix(steel,vec3(.72,.44,.14),collar);
  rough=.2;
 }else{
  // Unequal salvaged plates and copper welds; fixed local coordinates rotate with ball.
  vec3 cells=fract(p*vec3(14.0,17.0,13.0)+vec3(.2,.37,.12));
  vec3 edge=min(cells,1.0-cells);
  float seam=1.0-smoothstep(.015,.045,min(edge.x,min(edge.y,edge.z)));
  float plate=fract(sin(dot(floor(p*vec3(14.,17.,13.)+vec3(.2,.37,.12)),vec3(7.,31.,57.)))*1367.);
  steel*=mix(.65,1.35,plate);
  steel=mix(steel,copper,seam);
  // One repaired orange stud per carried modification, capped visually at twelve.
  float angle=atan(p.z,p.x)/6.2831853+.5;
  float stud=step(floor(angle*12.0),min(carried_modifications,12.0)-1.0);
  stud*=1.0-smoothstep(.07,.14,abs(fract(angle*12.0)-.5));
  stud*=1.0-smoothstep(.008,.014,abs(p.y));
  steel=mix(steel,vec3(.88,.55,.20),stud);
 }
 ALBEDO=steel;METALLIC=identity==1 ? .35 : .72;ROUGHNESS=rough;
 // Stable satin reflection: Polished stays readable on Grimewell's dark rack.
 EMISSION=identity==1 ? steel*.22 : vec3(0.0);
}
