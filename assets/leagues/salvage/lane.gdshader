shader_type spatial;
render_mode specular_schlick_ggx;
// E22-L03: Salvage's lane finishes, drawn in code over the House boards (the House
// lane shader's wood and oil, so House Oil looks the same). World metres, +forward =
// -Z. The zones match LaneSpec: Grit on the front 30 ft; Warped Boards from 20 to
// 40 ft, pushing toward +x (the bowler's right).
uniform int finish = 0; // 0: House Oil; 1: Grit; 2: Warped Boards
uniform float oil_end_f = 12.192;
uniform float deck_start_f = 17.288;
uniform float grit_end_f = 9.144;
uniform float warp_start_f = 6.096;
uniform float warp_end_f = 12.192;
varying vec3 world_at;
float hash(float x){return fract(sin(x*127.1)*43758.5453);}
float hash2(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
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
 if(finish==1 && f<grit_end_f){
  // Grit: a dusting of grey-brown grains, thinning toward 30 ft, and a matte lane.
  vec2 cell=floor(world_at.xz*vec2(160.0,40.0));
  float fade=1.0-smoothstep(grit_end_f-1.5,grit_end_f,f);
  float grain_dot=step(1.0-.22*fade,hash2(cell));
  vec3 grit=mix(vec3(.36,.33,.29),vec3(.55,.50,.43),hash2(cell+7.0));
  wood=mix(mix(wood,vec3(.47,.40,.32),.18*fade),grit,grain_dot);
  rough=mix(rough,.9,fade);
 }
 if(finish==2 && f>=warp_start_f && f<warp_end_f){
  // Warped Boards: each board cups and rises in a slow wave, lit stronger toward the
  // right gutter, so the lane reads as tilting that way.
  float zone=smoothstep(warp_start_f,warp_start_f+.6,f)*(1.0-smoothstep(warp_end_f-.6,warp_end_f,f));
  float cup=sin((p.x+0.52705)*24.0*6.2832)*.5+.5;
  float wave=sin(f*2.2+board*.7)*.5+.5;
  float tilt=clamp(world_at.x/0.53+.5,0.0,1.0);
  wood*=1.0+zone*((cup-.5)*.22+(wave-.5)*.12-tilt*.16);
 }
 ALBEDO=wood;
 ROUGHNESS=rough;
 SPECULAR=deck ? .20 : .35;
 METALLIC=.0;
}
