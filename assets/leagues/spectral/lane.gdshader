shader_type spatial;
render_mode specular_schlick_ggx;
// E18-C34: Spectral's lane finishes, drawn in code over the House boards (the House
// lane shader's wood and oil, as Royal's are). World metres, +forward = -Z. The zones
// match LaneSpec: the Mirror Line across the lane at 42 ft, the back lane silvered past
// it (G13), and `mirror_flash` (0 to 1, tweened per lane) as the ball crosses; the Ghost
// Line's band from 20 to 45 ft with the match's previous line (one sample a foot) as a
// pale trail.
uniform int finish = 0; // 0: House Oil; 1: the Mirror Line; 2: the Ghost Line
uniform float oil_end_f = 12.192;
uniform float deck_start_f = 17.288;
uniform float mirror_f = 12.8016;
uniform float mirror_flash = 0.0;
uniform float ghost_start_f = 6.096;
uniform float ghost_end_f = 13.716;
uniform float ghost_step = 0.3048;
uniform int ghost_count = 0;
uniform float ghost_x[26];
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
 if(finish==1){
  // The Mirror Line: a bright silvered band across the lane with a dark edge before it,
  // and a chevron each side of the centre, readable by brightness alone. Past it the
  // back lane is silvered to the pin deck (G13): the reflected side of the lane.
  float d=f-mirror_f;
  float back=smoothstep(-.02,.35,d)*(deck ? 0.0 : 1.0);
  float shimmer=.5+.5*sin(p.y*40.0+p.x*6.0);
  wood=mix(wood,vec3(.70,.78,.90)*(.85+.15*shimmer),back*.6);
  rough=mix(rough,.08,back); metal=back*.55; spec=mix(spec,.85,back);
  glow=vec3(.45,.55,.75)*back*.12;
  float mline=1.0-smoothstep(.07,.10,abs(d));
  float edge=step(-.16,d)*step(d,-.10);
  float chev=0.0;
  for(int s=0;s<2;s++){
   float cx=s==0 ? -.24 : .24;
   float dx=abs(world_at.x-cx);
   float v=1.0-smoothstep(.008,.016,abs(dx*.8-(-d-.09)));
   chev=max(chev,v*step(dx,.12)*step(-.3,d)*step(d,-.09));
  }
  wood=mix(wood,vec3(.12,.14,.2),edge);
  wood=mix(wood,vec3(.9,.95,1.0),max(mline,chev*.85));
  glow+=vec3(.75,.85,1.0)*mline*.3;
  rough=mix(rough,.12,mline); metal=max(metal,mline*.5); spec=mix(spec,.7,mline);
  // The crossing flash (G13): a silver light spreading from the line, gone in half a second.
  if(mirror_flash>0.0){
   float r=exp(-abs(d)/.7)*mirror_flash;
   glow+=vec3(.8,.9,1.0)*r*1.6;
   wood=mix(wood,vec3(.9,.95,1.0),r*.6);
  }
 }
 if(finish==2 && f>=ghost_start_f && f<ghost_end_f){
  // The Ghost Line: a faint cold tint over the band and, when the match has one, the
  // previous roll's line as a soft pale trail that fades at both ends.
  float zone=smoothstep(ghost_start_f,ghost_start_f+.4,f)*(1.0-smoothstep(ghost_end_f-.4,ghost_end_f,f));
  wood=mix(wood,vec3(.55,.85,.82),zone*.1);
  if(ghost_count>1){
   float at=(f-ghost_start_f)/ghost_step;
   int i=clamp(int(floor(at)),0,ghost_count-2);
   float x=mix(ghost_x[i],ghost_x[i+1],clamp(at-float(i),0.0,1.0));
   float trail=(1.0-smoothstep(.03,.07,abs(world_at.x-x)))*zone*step(at,float(ghost_count-1));
   wood=mix(wood,vec3(.82,1.0,.97),trail*.55);
   glow=vec3(.55,1.0,.95)*trail*.28;
  }
 }
 ALBEDO=wood;
 ROUGHNESS=rough;
 SPECULAR=spec;
 METALLIC=metal;
 EMISSION=glow;
}
