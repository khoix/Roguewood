shader_type spatial;
render_mode specular_schlick_ggx;
// E18-C29: Royal's lane finishes, drawn in code over the House boards (the House lane
// shader's wood and oil, so House Oil looks the same). World metres, +forward = -Z.
// The zones match LaneSpec: Brass Inlay's strip, five boards down the middle to 40 ft;
// the Crowned Lane from 15 to 45 ft, higher along its centre.
uniform int finish = 0; // 0: House Oil; 1: Brass Inlay; 2: the Crowned Lane
uniform float oil_end_f = 12.192;
uniform float deck_start_f = 17.288;
uniform float inlay_half_width = 0.06757;
uniform float inlay_end_f = 12.192;
uniform float crown_start_f = 4.572;
uniform float crown_end_f = 13.716;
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
 float metal=.0;
 vec3 glow=vec3(0.0);
 float spec=deck ? .20 : .35;
 if(finish==1 && f<inlay_end_f+.03){
  float x=abs(world_at.x);
  if(x<=inlay_half_width && f<inlay_end_f){
   // Brass Inlay: a bright polished strip with fine lengthwise brushing and a darker
   // rim at its edges, so it reads by brightness alone.
   float brush=sin(world_at.x*900.0+hash(floor(f*3.0))*6.0)*.04;
   float rim=smoothstep(inlay_half_width-.008,inlay_half_width,x);
   wood=mix(vec3(1.0,.8,.36)+brush,vec3(.45,.32,.12),rim*.8);
   glow=wood*.22*(1.0-rim);
   rough=.22; metal=.3; spec=.6;
  }
  // The strip ends at a clear dark line across the lane at 40 ft.
  float end_line=step(inlay_end_f-.03,f)*step(f,inlay_end_f+.03);
  wood=mix(wood,vec3(.18,.12,.06),end_line);
 }
 if(finish==2 && f>=crown_start_f && f<crown_end_f){
  // The Crowned Lane: boards lit higher along the centre and darkening toward both
  // gutters, with a thin gold line down the crown.
  float zone=smoothstep(crown_start_f,crown_start_f+.5,f)*(1.0-smoothstep(crown_end_f-.5,crown_end_f,f));
  float out_=clamp(abs(world_at.x)/0.53,0.0,1.0);
  wood*=1.0+zone*(.24-out_*out_*.75);
  float crest=1.0-smoothstep(.004,.008,abs(world_at.x));
  wood=mix(wood,vec3(1.0,.82,.38),crest*zone);
  glow=vec3(1.0,.82,.38)*crest*zone*.2;
 }
 ALBEDO=wood;
 ROUGHNESS=rough;
 SPECULAR=spec;
 METALLIC=metal;
 EMISSION=glow;
}
