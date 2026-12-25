shader_type spatial;
render_mode specular_schlick_ggx;
// E18-C49: Nature's lane finishes, drawn in code over the House boards (the House lane
// shader's wood and oil, as Foundry's are). World metres, +forward = -Z. The zones match
// LaneSpec: the Thorns' weathered boards from 8 to 45 ft with a shadow under each clump
// (`thorn_x`, `thorn_f`, `thorn_r`, `thorn_count`, set per lane; the brambles themselves
// stand on it, NatureLane), the Wind's sun-bleached boards, and the Moss's strips
// (`moss_map`, painted per lane from the match's earlier lines: lane across, 10 to 45 ft up).
uniform int finish = 0; // 0: House Oil; 1: Thorns; 2: Wind; 3: Moss
uniform float oil_end_f = 12.192;
uniform float deck_start_f = 17.288;
uniform float thorn_start_f = 2.4384;
uniform float thorn_end_f = 13.716;
uniform int thorn_count = 0;
uniform float thorn_x[8];
uniform float thorn_f[8];
uniform float thorn_r[8];
uniform float moss_start_f = 3.048;
uniform float moss_end_f = 13.716;
uniform sampler2D moss_map : hint_default_black, filter_linear, repeat_disable;
varying vec3 world_at;
float hash(float x){return fract(sin(x*127.1)*43758.5453);}
void vertex(){world_at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=floor(world_at.xz*vec2(384.0,64.0))/vec2(384.0,64.0);
 float board=floor((p.x+0.52705)*24.0);
 float seam=step(.94,fract((p.x+0.52705)*24.0));
 float joint=step(.983,fract(p.y*.54+hash(board)*3.0));
 float grain=sin(p.y*9.0+sin(p.x*240.0)*1.2+board)*.025;
 vec3 wood=mix(vec3(.43,.235,.105),vec3(.69,.43,.21),hash(board+4.0));
 wood=(wood+grain)*(1.0-max(seam*.42,joint*.27));
 float f=-world_at.z;
 bool backend=f>=oil_end_f && f<deck_start_f;
 bool deck=f>=deck_start_f;
 float oil=1.0-smoothstep(oil_end_f-.12,oil_end_f+.12,f);
 float band=step(.75,cos(p.x*15.0+sin(p.y*.85)*.18))*step(.16,fract(p.y*.75));
 float sheen=oil*.14+(backend ? .065 : .0);
 wood=mix(wood,vec3(.40,.57,.53),band*sheen);
 float rough=deck ? .60 : (backend ? .57 : .30);
 float spec=deck ? .20 : .35;
 if(finish==1){
  // Thorns: the boards grey and stained where the brambles took hold, a dark shadow under
  // each clump so it stands off the wood.
  float zone=smoothstep(thorn_start_f-.6,thorn_start_f,f)*(1.0-smoothstep(thorn_end_f,thorn_end_f+.6,f));
  float stain=hash(floor(p.x*60.0)+floor(p.y*22.0)*17.0);
  wood=mix(wood,wood*vec3(.60,.62,.52)+stain*.03,zone*.8);
  rough=mix(rough,.7,zone*.6);
  for(int i=0;i<8;i++){
   if(i>=thorn_count) break;
   vec2 q=vec2((world_at.x-thorn_x[i])/(thorn_r[i]*1.35),(f-thorn_f[i])/(thorn_r[i]*2.4));
   float under=1.0-smoothstep(.55,1.15,length(q));
   wood=mix(wood,vec3(.05,.06,.03),under*.8);
   spec=mix(spec,.05,under);
  }
 }
 if(finish==2){
  // Wind: boards bleached by the sun and swept dry, with faint streaks across them.
  float streak=step(.86,hash(floor(p.y*5.0)*3.0))*step(.35,fract(p.x*1.7+hash(floor(p.y*5.0))));
  wood=mix(wood,wood*1.08+vec3(.05,.05,.04),.55);
  wood=mix(wood,vec3(.86,.80,.66),streak*.12);
 }
 if(finish==3){
  // Moss: a soft green strip on every line already rolled, tufted at its edges.
  float up=(f-moss_start_f)/(moss_end_f-moss_start_f);
  float damp=smoothstep(moss_start_f-.5,moss_start_f+.3,f)*(1.0-smoothstep(moss_end_f-.3,moss_end_f+.5,f));
  wood=mix(wood,wood*vec3(.80,.90,.70),damp*.6);
  if(up>=0.0 && up<=1.0){
   float grown=texture(moss_map,vec2(world_at.x/1.0541+.5,up)).r;
   float tuft=hash(floor(world_at.x*150.0)+floor(f*34.0)*57.0);
   float on=smoothstep(.34,.52,grown+(tuft-.5)*.34);
   vec3 moss=mix(vec3(.13,.29,.07),vec3(.42,.66,.16),tuft*.75+grown*.25);
   wood=mix(wood,moss,on);
   rough=mix(rough,.95,on); spec=mix(spec,.03,on);
  }
 }
 ALBEDO=wood;
 ROUGHNESS=rough;
 SPECULAR=spec;
 METALLIC=0.0;
}
