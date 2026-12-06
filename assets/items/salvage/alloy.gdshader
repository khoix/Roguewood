shader_type spatial;
render_mode specular_schlick_ggx;
// AV-S5 (Claude, 2026-12-06): the Alloy Pin on the lane, like its card: welded bands of
// four metals from foot to head (iron, copper, brass, steel) with a bright weld bead
// at each seam. Object-local and static (no TIME), so it reads the same at rest and in flight.
varying vec3 local;
void vertex(){ local=VERTEX; }
const float SEAMS[3]=float[3](.075,.155,.235);
void fragment(){
 vec3 p=floor(local*700.0)/700.0;
 float grain=fract(sin(dot(floor(p*900.0),vec3(17.13,39.47,71.2)))*43758.5453);
 vec3 iron=mix(vec3(.10,.11,.12),vec3(.20,.21,.22),grain);
 vec3 copper=mix(vec3(.52,.22,.08),vec3(.70,.34,.13),grain);
 vec3 brass=mix(vec3(.55,.42,.14),vec3(.74,.60,.25),grain);
 vec3 steel=mix(vec3(.50,.55,.57),vec3(.72,.76,.76),grain);
 vec3 albedo=p.y<SEAMS[0]?iron:(p.y<SEAMS[1]?copper:(p.y<SEAMS[2]?brass:steel));
 float rough=p.y<SEAMS[0]?.62:(p.y<SEAMS[2]?.40:.28);
 // Weld beads: a stippled bright ring on each seam, legible from the bowler's view.
 float angle=atan(p.z,p.x)/6.2831853+.5;
 float bead=0.0;
 for(int i=0;i<3;i++){
  float d=abs(p.y-SEAMS[i]);
  bead=max(bead,(1.0-smoothstep(.0035,.0075,d))*(.75+.25*step(.5,fract(angle*36.0))));
 }
 albedo=mix(albedo,vec3(.86,.80,.66),bead);
 ALBEDO=albedo;METALLIC=.78;ROUGHNESS=mix(rough,.22,bead);
}
