shader_type spatial;
render_mode specular_schlick_ggx;
// E18-C41: Foundry's lane finishes, drawn in code over the House boards (the House lane
// shader's wood and oil, as Spectral's are). World metres, +forward = -Z. The zones match
// LaneSpec: the Rolling Mill's rolled steel from 15 to 45 ft with a groove every four
// boards (a dark channel with a bright lip, so the lines read by brightness from the
// bowler's view), and the Slag Heap's ash band from 20 to 40 ft with this match's lumps
// (`slag_x`, `slag_f`, `slag_count`, set per lane): dark crusts with a glowing rim and a
// hot halo, drawn long down the lane so they read at a distance.
uniform int finish = 0; // 0: House Oil; 1: the Rolling Mill; 2: the Slag Heap
uniform float oil_end_f = 12.192;
uniform float deck_start_f = 17.288;
uniform float mill_start_f = 4.572;
uniform float mill_end_f = 13.716;
uniform float groove_offset = 0.004;
uniform float groove_spacing = 0.1081;
uniform float slag_start_f = 6.096;
uniform float slag_end_f = 12.192;
uniform float slag_radius = 0.07;
uniform int slag_count = 0;
uniform float slag_x[3];
uniform float slag_f[3];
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
 if(finish==1 && f>=mill_start_f && f<mill_end_f){
  // The Rolling Mill: blue-grey rolled steel with faint mill scale and roller marks,
  // fading in and out at its ends; each groove a dark channel with a bright lip.
  float zone=smoothstep(mill_start_f,mill_start_f+.15,f)*(1.0-smoothstep(mill_end_f-.15,mill_end_f,f));
  float scale=hash(floor(p.y*6.0)+floor(p.x*20.0)*7.0)*.06;
  float roller=.5+.5*sin(f*26.0);
  vec3 steel=vec3(.42,.46,.52)+scale+roller*.025;
  float u=(world_at.x-groove_offset)/groove_spacing;
  float d=abs(fract(u+.5)-.5)*groove_spacing; // metres to the nearest groove's centre
  float channel=1.0-smoothstep(.009,.014,d);
  float lip=(1.0-smoothstep(.0,.004,abs(d-.016)));
  steel=mix(steel,vec3(.07,.08,.10),channel);
  steel=mix(steel,vec3(.92,.94,.98),lip*.8);
  wood=mix(wood,steel,zone);
  rough=mix(rough,mix(.22,.6,channel),zone); metal=zone*(.75-channel*.5); spec=mix(spec,.7,zone);
  glow=vec3(.9,.95,1.0)*lip*zone*.06;
 }
 if(finish==2){
  if(f>=slag_start_f && f<slag_end_f){
   // The Slag Heap: an ash-grey dusting over the band.
   float zone=smoothstep(slag_start_f,slag_start_f+.3,f)*(1.0-smoothstep(slag_end_f-.3,slag_end_f,f));
   float ash=hash(floor(p.x*90.0)+floor(p.y*30.0)*13.0);
   wood=mix(wood,vec3(.30,.27,.26)+ash*.1,zone*.5);
   rough=mix(rough,.7,zone*.5);
  }
  for(int i=0;i<3;i++){
   if(i>=slag_count) break;
   // Drawn a little wider than the stretch that knocks a ball and long down the lane,
   // since the bowler sees the lane foreshortened about six to one at 30 ft (G13).
   vec2 q=vec2((world_at.x-slag_x[i])/(slag_radius*1.3),(f-slag_f[i])/(slag_radius*9.0));
   float r=length(q);
   float crust=1.0-smoothstep(.78,.92,r);
   float rim=(1.0-smoothstep(.0,.2,abs(r-.95)));
   float halo=(1.0-smoothstep(.95,1.9,r))*(1.0-crust);
   float crack=step(.8,hash(floor(q.x*4.0)+floor(q.y*4.0)*9.0+float(i)*31.0))*crust;
   wood=mix(wood,vec3(.55,.24,.08),halo*.55);
   wood=mix(wood,vec3(.10,.08,.07)+hash(floor(q.x*7.0)+floor(q.y*7.0)*5.0)*.05,crust);
   wood=mix(wood,vec3(1.0,.6,.22),max(rim,crack*.85));
   glow+=vec3(1.0,.42,.1)*(rim*1.2+crack*.8+halo*.35);
   rough=mix(rough,.85,crust); spec=mix(spec,.1,crust);
  }
 }
 ALBEDO=wood;
 ROUGHNESS=rough;
 SPECULAR=spec;
 METALLIC=metal;
 EMISSION=glow;
}
