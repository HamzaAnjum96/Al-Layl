shader_type canvas_item;
render_mode unshaded;

// The corner, brick relief, glass and tubes share the projected mesh.
// Broad strokes survive the phone view. Pits and grit emerge in the lens.
uniform sampler2D clay : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float flash;
uniform float alley;
uniform float neon;
uniform vec3 carriage;
uniform vec4 shop;
uniform vec2 reaction; // Lamp intensity and the pull on the loose edge.
varying vec3 facade;
varying float band;
varying vec2 local;

void vertex(){
 local=VERTEX;
 band=floor(UV.y/1024.);
 vec2 xy=UV-vec2(100.,band*1024.+160.);
 float w=1.+xy.x*(xy.x<0.?-.005:.000258531);
 facade=vec3(xy,1.)/w;
}

// In architectural space the two screens share a vertical and a lamp.
// The pleats gather under the hand, leaving the top of the cloth pinned.
vec3 behind_blind(vec2 p) {
 vec2 uv = p.x<0. ? (p-vec2(-35.,148.))/vec2(15.,72.) :
                     (p-vec2(96.,140.))/vec2(57.,86.);
 float y = uv.y;
 float fall = smoothstep(.0,.53,y)*(1.-.8*smoothstep(.6,1.,y));
 float pull = reaction.y*(.1*min(y,1.)+.9*fall);
 float seam = .37-.045*y*y;
 float left = seam-.09*pull;
 float hem = seam+.46*pull;
 float fold = uv.x<left ? (left-uv.x)/left : (uv.x-hem)/(1.-hem);
 float roll = abs(fract(3.4*fold)-.41);
 vec3 silk = mix(vec3(.39,.13,.22),vec3(.84,.38,.21),smoothstep(.1,.49,roll));
 float edge = 1.-smoothstep(.01,.046,min(abs(uv.x-hem),abs(uv.x-left)));
 float gap = smoothstep(left-.01,left+.024,uv.x)*(1.-smoothstep(hem-.024,hem+.01,uv.x));
 vec2 d = (uv-vec2(.47,.68))*vec2(1.2,1.);
 vec3 light = mix(vec3(1.,.79,.43),vec3(.79,.25,.105),smoothstep(.14,.91,length(d)));
 return mix(silk*(.49+.51*uv.y),light,gap)+vec3(.27,.124,.04)*edge;
}

void fragment(){
 vec2 p=facade.xy/facade.z;
 vec2 u=p*vec2(.00418,.0049);
 vec2 du=dFdx(u),dv=dFdy(u);
 vec3 c=COLOR.rgb;
 if (band>1.5 && band<2.5 && reaction.x>0.) {
  c=mix(c,behind_blind(p),reaction.x);
 }
 float side=step(p.x,-.05);
 float shine=clamp(dot(c,vec3(1.1,1.3,.8)),.12,1.);
 vec2 normal=vec2(0.);
 if (band>.5 && band<1.5){
  vec4 data=textureGrad(clay,u,du,dv);
  normal=data.rg*2.-1.;
  float bevel=dot(normal,vec2(-.84,-.54));
  c*=clamp(1.+1.46*(data.b-.56)+bevel*.79,.31,1.54);
  c+=vec3(.075,.121,.22)*smoothstep(.03,.71,bevel);
  c+=vec3(.094,.032,.08)*(data.a-.5);
  // Rain has blackened the courses under each ledge.
  float under=mod(p.y+21.,143.);
  c*=.67+.33*smoothstep(2.,37.,under);
 }
 float distance_to_sign=length(vec2((p.x-35.)*.026,max(0.,abs(p.y-239.)-111.)*.024));
 float fuel=neon*(.94+.06*sin(clock*7.5));
 vec3 flood=vec3(.97,.13,.134)*fuel/(1.+distance_to_sign*distance_to_sign);
 // Recess the tube bed, throw warm light back onto the jambs, leave
 // neon lettering in its own high-contrast range.
 if(band<2.5){
  vec2 lamp=(p-vec2(-31.,583.))*vec2(.021,.0108);
  vec3 sodium=alley*vec3(.91,.36,.088)/(1.+dot(lamp,lamp));
  vec3 bounce=flood*(.56-.21*side)+sodium*(.14+.67*side);
  float planes=clamp(1.-normal.x*.77+normal.y*.28,.4,1.8);
  c+=bounce*(.09+.67*shine)*planes;
  float glow=1.-smoothstep(53.,107.,abs(p.y-670.));
  float feed=(p.x<82.?shop.r:(p.x<213.?shop.g:(p.x<311.?shop.b:shop.a)));
  c+=vec3(.28,.109,.04)*glow*feed*shine;
  c+=vec3(.027,.063,.11)*shine*(.35+.65*side);
 }
 if(band>3.5) {
  // Tube and fitting are separate from the reflective enamel.
  c=mix(vec3(.04,.055,.145)+c*.082,c,fuel);
 } else {
  // Sunken light at the rail, moving bands from each coach window and
  // a sharp headlamp graze on the approach. All keyed to the moving train.
  float x=local.x;
  float crossing=1.-smoothstep(34.,154.,abs(local.y-429.));
  float train=smoothstep(carriage.x-8.,carriage.x+4.,x)*(1.-smoothstep(carriage.y-10.,carriage.y+6.,x));
  float coach=fract((x-carriage.x)/440.);
  float streak=1.-smoothstep(0.,.14,abs(fract(coach*2.)-.54));
  float head=carriage.z*(1.-smoothstep(0.,145.,abs(x-carriage.x+32.)));
  c*=1.-.40*train*crossing;
  c+=vec3(.98,.46,.14)*crossing*shine*(.18*train*streak+.52*head);
  c+=vec3(.48,.62,1.)*flash*(.12+.44*shine);
 }
 float dust=fract(52.982*fract(dot(floor(p*1.59),vec2(.06711056,.00583715))));
 c+=.026*(dust-.5);
 COLOR.rgb=c;
}
