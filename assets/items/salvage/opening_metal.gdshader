shader_type spatial;
render_mode specular_schlick_ggx;
// AV-S2: only the visible surface changes. Object coordinates turn with the body.
uniform int identity = 0; // 0 Gold Ball, 1 Iron Pin
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
 vec3 p=floor(local*700.0)/700.0;
 float grain=fract(sin(dot(floor(p*1100.0),vec3(17.13,39.47,71.2)))*43758.5453);
 vec3 color;
 float roughness;
 if(identity==0){
  vec3 n=normalize(p);
  float row=floor(n.y*4.0);
  float panels=abs(sin(atan(n.x,n.z)*6.0+row*.4));
  float rows=abs(sin(n.y*13.0));
  float seam=1.0-smoothstep(.045,.11,min(panels,rows));
  color=mix(vec3(.70,.40,.10),vec3(.88,.60,.22),grain*.4);
  color=mix(color,vec3(.19,.12,.045),seam);
  // The slot and three coin pips echo the retained D01 painted identity.
  float front=step(.04,p.z);
  float slot=step(abs(p.x),.029)*step(abs(p.y+.062),.004)*front;
  color=mix(color,vec3(.055,.045,.025),slot);
  float pip=step(abs(fract((p.x+.027)/.018)-.5),.24);
  pip*=step(abs(p.x),.027)*step(abs(p.y+.082),.004)*front;
  color=mix(color,vec3(.98,.85,.51),pip);
  roughness=.32;
 }else{
  float angle=atan(p.z,p.x)/6.2831853+.5;
  color=mix(vec3(.16,.19,.20),vec3(.29,.31,.30),grain*.5);
  // Narrow hammered plate seams and copper rivet heads around the pin.
  float seam=1.0-smoothstep(.012,.035,abs(fract(angle*6.0)-.5));
  color=mix(color,vec3(.075,.085,.09),seam*.7);
  vec2 rivet=vec2((fract(angle*6.0)-.5)*.10,fract((p.y-.05)/.065)*.065-.0325);
  float head=1.0-smoothstep(.003,.005,length(rivet));
  head*=step(.055,p.y)*step(p.y,.23);
  float collar=step(.254,p.y)*step(p.y,.274);
  color=mix(color,vec3(.65,.32,.12),max(head,collar));
  roughness=.57;
 }
 ALBEDO=color;METALLIC=.65;ROUGHNESS=roughness;
}
