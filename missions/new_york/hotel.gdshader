shader_type canvas_item;
render_mode unshaded;

uniform vec4 lamps[18];
uniform int damage;
uniform float canopy;
uniform float hand;
uniform float lightning;
uniform float clock;
uniform float mains = 1.;
varying vec2 facade;
varying float inked;

void vertex(){
 // Additional unprojected position in UV. Halos use texture coordinates.
 inked=step(1.5,UV.x);
 facade=UV-vec2(160.,0.);
 vec2 p=facade;
 vec3 ink=COLOR.rgb;
 float val=dot(ink,vec3(.29,.60,.11));
 float raised=smoothstep(.07,.48,val);
 if(inked>.5){
  if(p.y<433. && p.x>39. && p.x<900.){
   vec2 cell=vec2((p.x-100.)/140.,(p.y-86.)/142.);
   vec2 i=clamp(floor(cell+.5),vec2(0.),vec2(5.,2.));
   vec3 warmth=lamps[int(i.x)+6*int(i.y)].rgb;
   vec2 d=(cell-i)*vec2(140.,142.);
   float edge=1.-smoothstep(41.,52.,abs(d.x));
   float sill=1.-smoothstep(.0,5.,abs(d.y-48.));
   // Jamb bounce falls off towards the face of the stone. Each room
   // supplies its own colour. Cutting a single lamp also cools its reveal.
   float return_wall = smoothstep(-54.,-42.,d.x)*(1.-smoothstep(-41.,-39.,d.x));
   float height = smoothstep(-48.,-21.,d.y)*(1.-smoothstep(42.,48.,d.y));
   float back = 1.-smoothstep(.9,3.,abs(d.x-41.));
   ink += warmth*(return_wall*.62+back*.46)*height;
   float head=1.-smoothstep(2.,11.,abs(d.y+49.));
   ink+=warmth*edge*(sill*(.16+.34*raised)+head*.084);
   ink+=vec3(.18,.32,.53)*raised*sill*smoothstep(.61,.96,sin(p.x*.083-p.y*.87+clock*1.8));
  }
  if(p.y>437.){
    vec3 cold=vec3(.032,.032,.108)+vec3(.12,.163,.32)*val;
    ink=mix(cold,ink,mains);
  }else{
    ink*=mix(vec3(.54,.71,1.),vec3(1.),mains);
  }
  float beam=1.-smoothstep(27.,152.,abs(VERTEX.x-hand+.24*(VERTEX.y-450.)));
  ink+=vec3(.43,.56,1.)*(lightning*.79+beam*.24)*(.06+raised*.64);
  if(p.x>901.)ink*=mix(vec3(.56,.57,.75),vec3(.98,.9,.88),smoothstep(.4,.82,ink.r));
  COLOR.rgb=ink;
 }
}

float graze(vec2 p){
 return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));
}
// The source of every warm wash is an individual, breakable bulb.
// A single test in architectural coordinates selects the nearest fixture
// rather than evaluating all fifteen light cones at every fragment.
float alive(int i) {
 return ((damage & (1 << i)) == 0) ? mains : 0.;
}

vec3 ashlar(vec2 p, vec3 ink) {
 float v = dot(ink,vec3(.28,.46,.26));
 float bounce = .24 + .85*smoothstep(.03,.56,v);
 float grain = .5+.5*sin(p.x*.044+2.1*sin(.062*p.y)+1.2*sin(p.x*.14-.02*p.y));
 float varied = .5+.5*sin(.021*p.y-.041*p.x+sin(.071*p.x+grain));
 float evening = 1.-smoothstep(3.,29.,mod(p.y-2.,142.));
 vec3 tint = mix(vec3(.86,.745,.84),vec3(1.01,.875,.944),varied);
 ink *= tint*(1.-.095*evening);
 ink += vec3(.028,.008,.022)*(grain-.3)*bounce;
 // The high lintels return very little light to a viewer at pavement level.
 float level = mod(p.y,142.);
 float brow = smoothstep(4.,13.,level)*(1.-smoothstep(28.,43.,level));
 float around = abs(mod(p.x-30.,140.)-70.);
 ink *= 1.-.38*brow*(1.-smoothstep(46.,58.,around));
 // Bands of iron shadow from the elevated line break across several bays.
 float slant = p.y + p.x*.26;
 float girder = smoothstep(29.,42.,slant)*(1.-smoothstep(88.,108.,slant));
 ink=mix(ink,ink*vec3(.56,.67,.88),girder);
 if (p.x>105. && p.x<795.) {
  vec2 bay = clamp(floor(vec2((p.x-100.)/140.,p.y/142.)),vec2(0.),vec2(4.,2.));
  vec2 off = p - (vec2(170.,115.)+bay*vec2(140.,142.));
  float dx = abs(off.x);
  float dy = max(0.,-off.y);
  float fall = 1.-smoothstep(0.,95.,dy);
  float hood = 1.-smoothstep(1.,6.,off.y);
  float aperture = 8.+dy*.25;
  float wedge = (1.-smoothstep(.13,1.,dx/aperture))*hood*fall;
  vec2 q = off * vec2(.044,.032);
  float back = 1./(1.+dot(q,q)*1.9);
  float spec = (1.-smoothstep(.1,4.,abs(dx-11.))) * fall * hood;
  float drive = alive(5+int(bay.x)+5*int(bay.y));
  vec3 glow = vec3(1.,.28,.052)*(.27*wedge + .14*back + .09*spec);
  glow += vec3(.28,.25,.12)*smoothstep(.66,.98,back);
  ink += glow*drive*(.29+.81*bounce)*(1.-.64*ink);
 }
 return ink;
}

// Falloff along the columns and the light reflected back from the marble
// threshold. Doors and plants keep their dark, crisp modelling.
vec3 vestibule(vec2 p, vec3 ink) {
 float luma = dot(ink,vec3(.24,.59,.17));
 float reflectance = smoothstep(.058,.29,luma);
 int id = (p.x<161.)?0:((p.x<450.)?1:((p.x<732.5)?2:3));
 float column = (id==0)?28.:((id==1)?294.:((id==2)?606.:859.));
 vec2 lamp = p-vec2(column,547.);
 vec2 q = lamp*vec2(.024,.015);
 float pool = 1./(1.+dot(q,q)*1.74);
 float tail = (1.-smoothstep(5.,34.,abs(lamp.x))) * (1.-smoothstep(30.,152.,abs(lamp.y)));
 float enabled = alive(id);
 float foyer = 1.-smoothstep(118.,258.,abs(p.x-450.));
 float can = smoothstep(470.,502.,p.y)*(1.-smoothstep(500.,626.,p.y));
 float floor_light = smoothstep(592.,670.,p.y);
 float reveal = 1.-smoothstep(49.,70.,abs(lamp.x));
 float ceiling = 1.-smoothstep(434.,490.,p.y);
 float wall = (1.-smoothstep(.31,.65,luma))*.34;
 vec3 bounce = vec3(1.,.321,.065)*(pool*.29+tail*.136)*enabled;
 bounce += vec3(1.,.305,.042)*foyer*can*canopy*.32;
 bounce += vec3(1.,.45,.14)*.27*(.57*foyer*canopy+.58*reveal*enabled)*floor_light;
 ink *= mix(vec3(.99,.93,.94),vec3(.82,.79,.86),ceiling*wall);
 ink += bounce*(.074+reflectance*.84)*(1.-ink);
 // Slate catches the air at street level in the unlit corners.
 ink += vec3(.026,.038,.09)*wall*(.72+floor_light);
 return ink;
}
void fragment(){
 vec3 c=COLOR.rgb;
 if(inked>.5){
  vec2 p=facade;
  if(p.x>=0. && p.x<=900.) {
   if (p.y<434.) c=ashlar(p,c);
   else c=vestibule(p,c);
  }
  float relief=.65*graze(floor(p*1.32))+.35*graze(floor(p*vec2(.41,.87)));
  float stretch=graze(floor(p*vec2(2.9,.23)));
  float amount=.64+.36*(1.-smoothstep(.17,.66,fwidth(p.x)));
  c+=amount*((relief-.5)*.063+(stretch-.5)*.013)*(.59+max(c.r,c.b));
  // A wash of cool air over the river end of the facade.
  float mist=1.-smoothstep(0.,320.,p.x);
  c+=vec3(.055,.078,.17)*mist*.63;
  // Gloss on the upper courses catches the train of low clouds.
  float rooftop=1.-smoothstep(2.,390.,p.y+p.x*.12);
  c+=vec3(.034,.054,.128)*rooftop*(.2+1.8*c.r);
  // Wrought iron outside the western rooms sinks into the bridge shadow.
  float shadow=1.-smoothstep(80.,97.,p.x+.39*p.y);
  c*=1.-vec3(.43,.32,.16)*shadow;
  // A reflected band sweeps slowly across the curved doors.
  if(p.y>511. && p.y<655. && abs(p.x-450.)<106.){
   float dx=p.x+.33*p.y+clock*8.;
   float patina=pow(.5+.5*sin(.108*dx),11.);
   float gold=1.-smoothstep(.0,57.,abs(mod(dx,130.)-75.));
   c+=vec3(.11,.135,.17)*patina*gold*(.2+c.r)*(.18+.82*mains);
   c *= vec3(.99,.9,.77) + .13*smoothstep(.54,.97,c.g);
   c *= mix(vec3(.78,.74,.80),vec3(1.),smoothstep(.14,.54,c.r));

  }
 }
 COLOR.rgb=c;
}
