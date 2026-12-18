shader_type canvas_item;
render_mode unshaded;

uniform vec4 lamps[18];
uniform int damage;
uniform float canopy;
uniform float hand;
uniform float lightning;
uniform float clock;
uniform float mains = 1.;
uniform float exit_light = 1.;
uniform vec2 exit_bulb;
uniform vec2 rotor;
// Front axle, tail, headlamp circuit, service alley light.
uniform vec4 express;
varying vec2 avenue;
varying vec3 facade;
varying float masonry;
varying float inked;

#include "res://missions/new_york/depth.gdshaderinc"
uniform mat3 front_camera;
uniform mat3 side_camera;
uniform float corner;
#include "res://missions/new_york/masonry.gdshaderinc"

void vertex(){
 // Surface ink carries architectural coordinates in UV. The preprojected
 // bounds are retained for canvas culling and picking. Haloes and cracks
 // already use world positions and only take the lateral camera offset.
 inked=step(1.5,UV.x);
 float part = floor((UV.y+64.)/1024.);
 masonry = (part == 1. || part >= 10.) ? part : 0.;
 vec2 p = UV-vec2(160.,part*1024.);
 if(part >= 2. && part <= 5.) {
  // The revolving wings project from the centre post of the cylinder.
  // Draw the receding pair first and let the street show in the enamel.
  vec2 axis = part<2.5 ? -rotor : part<3.5 ? vec2(rotor.y,-rotor.x) :
              part<4.5 ? vec2(-rotor.y,rotor.x) : rotor;
  float radius = p.x-450.;
  p.x = 450.+axis.x*radius;
  p.y += axis.y*radius*(p.y-576.)*.00365;
  COLOR.a *= smoothstep(-.03,.36,abs(axis.x)) * (.40+.60*smoothstep(-.22,.22,axis.y));
  float sheen = max(0.,1.-abs(axis.x-.53)*3.8);
  COLOR.rgb += vec3(.51,.36,.13)*sheen*sheen;
 }
 if(part == 9.) {
  // A cool sky reflection crosses the salon glass with the passing beam.
  float shine = 1.-smoothstep(0.,165.,abs(VERTEX.x-hand));
  COLOR.a *= .7+1.7*shine;
  COLOR.rgb = mix(COLOR.rgb,vec3(.65,.82,1.),shine);
 } else if(part == 8.) {
  // The planters shelter the root of each palm from the river wind.
  float flex = clamp((618.-p.y)*.024,0.,1.);
  p.x -= flex*flex*(1.3+1.7*sin(clock*2.4+p.x*.053)+.62*sin(clock*4.75+.04*p.y));
 } else if(part == 6. || part == 7.) {
  // A narrow wave of reflected light rolls down the marquee, with the
  // fringe bulbs sharing the circuit and the phase of the lettering.
  float x = p.x - mod(clock*128.,1060.) + 185.;
  float gleam = (1.-smoothstep(0.,76.,abs(x))) * canopy;
  if(part == 7.) COLOR.a *= .18+.82*gleam;
  else COLOR.rgb += vec3(.65,.52,.44)*gleam;
 }
 facade = vec3(p,1.);
 if(inked>.5){
  vec3 h = p.x>corner ? side_camera*vec3(p.x-corner,p.y,1.) : front_camera*vec3(p,1.);
  VERTEX = h.xy/h.z;
  facade /= h.z;
 }
 VERTEX += depth_offset(VERTEX);
 avenue = VERTEX;
 vec3 ink=COLOR.rgb;
 float val=dot(ink,vec3(.29,.60,.11));
 float raised=smoothstep(.07,.48,val);
 if(inked>.5){
  if(p.y>437.){
    vec3 cold=vec3(.032,.032,.108)+vec3(.12,.163,.32)*val;
    ink=mix(cold,ink,mains);
  }else{
    ink*=mix(vec3(.54,.71,1.),vec3(1.),mains);
  }
  float beam=1.-smoothstep(27.,152.,abs(VERTEX.x-hand+.24*(VERTEX.y-450.)));
  ink+=vec3(.43,.56,1.)*(lightning*.79+beam*.24)*(.06+raised*.64);
  if(p.x>901. && masonry<.5)ink*=mix(vec3(.56,.57,.75),vec3(.98,.9,.88),smoothstep(.4,.82,ink.r));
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

// Only the polished inner stop sees the room. Sampling in facade space
// keeps the return dark even when a whole jamb is a single triangle.
vec3 window_return(vec2 p, vec3 ink) {
 vec2 cell=clamp(floor(vec2((p.x-30.)/140.,p.y/142.)),vec2(0.),vec2(5.,2.));
 vec2 d=p-vec2(100.,86.)-cell*vec2(140.,142.);
 if (abs(d.x)<39. && d.y<44.) return ink;
 float jamb = (1.-smoothstep(.35,2.,abs(abs(d.x)-40.)))
             *smoothstep(-46.,-18.,d.y)*(1.-smoothstep(44.,46.,d.y));
 float sill = (1.-smoothstep(40.,49.,abs(d.x)))*(1.-smoothstep(.45,3.,abs(d.y-47.)));
 vec3 warmth=lamps[int(cell.x)+6*int(cell.y)].rgb;
 float recess = (1.-smoothstep(2.,10.,abs(d.x+42.))) *
                smoothstep(-42.,25.,d.y)*(1.-smoothstep(44.,49.,d.y));
 ink+=warmth*(.39*jamb+.35*sill+.18*recess);
 float wet = smoothstep(.61,.96,sin(p.x*.083-p.y*.87+clock*1.8));
 return ink+vec3(.08,.15,.24)*sill*wet;
}

// Tip and core move together. Each wick bends in the same breeze with
// a slight delay across the building. The brass cup stays at y = 115.
vec3 flame(vec2 off, float seed, vec3 ink, float aa) {
 float gust = sin(clock*4.7+seed)+.44*sin(clock*9.1-seed);
 float h = clamp(-off.y/(10.18+gust*.27),0.,1.);
 float lean = h*h*(1.2*gust-.7)+.72*sin(h*5.);
 float x = abs(off.x-lean);
 float w = min(2.+5.5*h,4.3*(1.-h));
 float mask = (1.-smoothstep(w-aa,w+aa,x))*(1.-smoothstep(.88,1.,h));
 float core = 1.-smoothstep(.2,.94,x*.29+h);
 vec3 fire = mix(vec3(1.,.32,.035),vec3(1.,.99,.72),core);
 return mix(ink,fire,mask);
}

// Light from the river hits the west edges of the masonry. Separate
// that grazing light from the room and lamp contributions underneath.
vec3 relief_light(vec2 p, vec3 ink, float value) {
 float h = mod(p.y,142.);
 float bay = mod(p.x-30.,140.)-70.;
 float edge = abs(bay);
 float web = 70.-edge;
 float moon = 1.-smoothstep(76.,843.,p.x);
 float pier = 1.-smoothstep(14.,19.,web);
 // A wide diagonal of moonlight crosses several bays. As clouds
 // pass, its boundary travels over the projecting piers first.
 float air=sin(clock*.264+.006*p.x)*22.+sin(clock*.56-.006*p.y)*9.;
 float raked=p.x*.58+p.y-(17.*pier+air);
 float sunken=smoothstep(40.,49.,edge)*(1.-smoothstep(52.,63.,edge));
 float beam_band=smoothstep(143.,158.,raked)*(1.-smoothstep(299.,313.,raked));
 float break_up=smoothstep(214.,218.,raked)*(1.-smoothstep(233.,238.,raked));
 beam_band*=1.-.83*break_up;
 float veil=(1.-smoothstep(350.,845.,p.x))*beam_band;
 veil*=1.-.89*pier*smoothstep(42.,71.,h);
 ink *= mix(vec3(.81,.84,.93),vec3(.95,1.07,1.24),veil);
 ink += vec3(.045,.104,.179)*veil*(.16+1.31*value+.35*sunken);
 // The east wall catches a deep triangular shadow from across the
 // alley. Light from the rooms falls over it on the inner stone stops.
 float cross_street = smoothstep(829.,859.,p.x+p.y*.53);
 float ledge = (1.-smoothstep(5.,26.,h))*(.29+.71*(1.-pier));
 float jamb = smoothstep(46.,49.,bay)*(1.-smoothstep(53.,62.,bay));
 float pocket = (1.-smoothstep(38.,48.,edge))*smoothstep(24.,30.,h)*(1.-smoothstep(38.,53.,h));
 float cast = max(pocket*.68,.53*ledge);
 ink *= 1.-vec3(.74,.71,.54)*cast;
 ink *= mix(vec3(1.),vec3(.56,.66,.91),cross_street);
 ink *= 1.-.48*jamb*smoothstep(40.,66.,h);
 // A low blue moon and a narrower moving searchlight catch the
 // rain-polished corners. Keep the face in the half-tone.
 float lip=1.-smoothstep(.65,3.,abs(bay-54.));
 float coping=1.-smoothstep(.7,2.2,abs(h-2.));
 float top=smoothstep(12.,32.,h)*(1.-smoothstep(28.,43.,h));
 float wash=(.19+.81*moon)*(1.-.91*cast);
 float wave=1.-smoothstep(15.,90.,abs(avenue.x-hand+.25*(avenue.y-450.)));
 float gloss=(.42*coping+.71*lip+.48*top+.43*max(0.,bay*.017)*pier);
 float sheen=(.18+.86*value)*wash*(.27+.58*gloss)+wave*(.16+.53*gloss)*value;
 ink+=vec3(.129,.296,.61)*sheen;
 // Behind each lamp the bronze backplate is sheltered from the sky.
 float bronze=(1.-smoothstep(6.,14.,web))*smoothstep(41.,73.,h)*(1.-smoothstep(107.,136.,h));
 float base_shadow = smoothstep(14.,18.,web)*(1.-smoothstep(18.,33.,web));
 float flank = smoothstep(30.,61.,h)*(1.-smoothstep(109.,124.,h));
 return ink*(1.-bronze*.51)*(1.-.46*base_shadow*flank*step(0.,-bay));
}

vec3 ashlar(vec2 p, vec3 ink, float footprint) {
 float v = dot(ink,vec3(.28,.46,.26));
 ink=relief_light(p,ink,v);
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
 if (around<50.) ink=window_return(p,ink);
 if (p.x>140. && p.x<760.) {
  vec2 bay = clamp(floor(vec2((p.x-100.)/140.,p.y/142.)),vec2(0.),vec2(4.,2.));
  vec2 off = p - (vec2(170.,115.)+bay*vec2(140.,142.));
  float dx = abs(off.x);
  int bulb = 5+int(bay.x)+5*int(bay.y);
  float drive = alive(bulb);
  vec2 q = (off+vec2(0.,5.))*vec2(.09,.081);
  float back = (1.-smoothstep(14.,23.,dx))/(1.+dot(q,q));
  float flicker=.985+.035*sin(7.1*clock+2.73*float(bulb))+.05*sin(4.3*clock+float(bulb));
  float cheek=(1.-smoothstep(1.,5.,abs(dx-11.)))*smoothstep(-41.,-12.,off.y);
  ink+=vec3(1.,.36,.083)*back*drive*(.153+.239*bounce+cheek*.21)*flicker*(1.-ink);
  // Grazing reflection on the three faces of each flute. The
  // sheltered side stays in ink. The cutouts between brass ribs cast
  // tapering shadows into the pool as it climbs through the drizzle.
  float rise = -off.y;
  float shaft = smoothstep(-4.,11.,rise)*(1.-smoothstep(18.,89.,rise));
  float taper = 1.-smoothstep(7.+.07*rise,14.+.18*rise,dx);
  float flute = smoothstep(.0,2.7,abs(dx-4.-rise*.066));
  float wet = .67+.21*sin(p.x*2.15)+.12*cos(p.x*.86-p.y*.068);
  vec3 ember = vec3(1.,.375,.07)*shaft*taper*drive*flicker;
  ink+=ember*(.118+.167*flute+.14*wet)*(.31+.64*bounce)*(.12+.88*smoothstep(2.,9.,dx))*(1.-ink);
  if (drive>.5 && dx<6. && off.y<0. && off.y>-13.)
   ink=flame(off,float(bulb)*.73,ink,max(.18,.56*footprint));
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
// The alley lamp projects the two flights upward and toward the corner.
// Recover the stair coordinates before cutting the treads out of the light.
float escape_shadow(vec2 p) {
 vec2 q=vec2(p.x+50.-p.y*.04,(p.y+26.)/1.045);
 float rise=abs(q.y-275.);
 float flight=1144.-rise*(140./142.);
 float width=abs(q.x-flight);
 float tread=abs(mod(q.y-133.+71./15.,142./15.)-71./15.);
 float rail=abs(q.x-1144.+abs(q.y-243.)*(140./142.));
 float slope=(1.-smoothstep(141.,145.,rise))*(1.-smoothstep(8.,16.,width));
 float iron=(1.-smoothstep(2.,5.,rail))*(1.-smoothstep(136.,147.,abs(q.y-243.)));
 float edge=abs(mod(q.y+80.,142.)-71.);
 float end=q.y<204.?1.-smoothstep(1016.,1021.,q.x):q.y<346.?smoothstep(1048.,1052.,q.x):1.;
 float landing=(1.-smoothstep(3.,9.,edge))*end;
 float deck=landing*smoothstep(943.,950.,q.x)*(1.-smoothstep(1204.,1212.,q.x));
 return max(deck,max(.73*iron,slope*(1.-.59*smoothstep(1.9,4.8,tread))));
}

vec3 alley_light(vec2 p, vec3 ink) {
 // A soft, amber rake over blue stone, occluded by the projected ironwork.
 if(express.w>.0){
  float blocked=p.y<431.?escape_shadow(p):0.;
  vec2 d=(p-vec2(1120.,536.))/vec2(244.,413.);
  float pool=max(0.,1.-dot(d,d)*.62);
  float light=(.12+.88*pool*pool)*(1.-blocked);
  ink+=vec3(.52,.235,.088)*light*(.135+ink.r);
  ink*=1.-vec3(.54,.46,.28)*blocked;
 }
 // The local bulb grazes only the exit. No pass on the transformers.
 if(exit_light>0. && p.y>415. && p.x<1094.) {
  vec2 q=p-exit_bulb;
  float cone=smoothstep(0.,24.,q.y)*(1.-smoothstep(35.,162.,q.y));
  float drop=max(0.,q.y);
  float edge=1.-smoothstep(22.+drop*.17,27.+drop*.31,abs(q.x));
  float fall=1.-smoothstep(31.,59.,max(abs(q.x),-q.y));
  vec2 d=q*vec2(.029,.038);
  float pool=fall/(1.+dot(d,d));
  float intensity=(.75*pool+.38*cone*edge)*(.2+ink.r);
  ink+=vec3(1.,.419,.098)*intensity;
 }
 return ink;
}

void fragment(){
 vec3 c=COLOR.rgb;
 if(inked>.5){
  vec2 p=facade.xy/facade.z;
  float footprint = max(fwidth(p.x),fwidth(p.y));
  vec2 dx=dFdx(p);
  vec2 dy=dFdy(p);
  if(masonry>11.5) {
   // Old cream paint breaks where mortar has flaked beneath it.
   vec2 uv=(p-vec2(corner,0.))*COURSE_SCALE;
   vec4 clay_ink=textureGrad(clay,uv,dx*COURSE_SCALE,dy*COURSE_SCALE);
   float polish=.62*clay_ink.a+.38*clay_ink.b;
   COLOR.a*=.54*smoothstep(.21,.63,polish);
  }else if(masonry>.5) {
   c=stone_surface(p,c,masonry,dx,dy);
  }
  if(p.x>=0. && p.x<=900.) {
   if (p.y<434.) c=ashlar(p,c,footprint);
   else c=vestibule(p,c);
  }
  float relief=.65*graze(floor(p*1.32))+.35*graze(floor(p*vec2(.41,.87)));
  float stretch=graze(floor(p*vec2(2.9,.23)));
  float amount=.64+.36*(1.-smoothstep(.17,.66,fwidth(p.x)));
  c+=amount*((relief-.5)*.063+(stretch-.5)*.013)*(.59+max(c.r,c.b));
  // The passing light skims the piers ahead of the train. Passenger
  // windows make a softer traveling ribbon below the ironwork.
  if(express.y>express.x && avenue.y>308. && avenue.y<595.) {
   float lead=avenue.x-express.x;
   float falloff=1.-smoothstep(0.,132.,abs(avenue.y-445.));
   float beam=express.z*(1.-smoothstep(-23.,38.,lead))*smoothstep(-254.,-24.,lead);
   float ribbon=smoothstep(0.,62.,lead)*smoothstep(0.,58.,express.y-avenue.x);
   ribbon*=.62+.38*cos(lead*.143);
   c+=vec3(1.,.62,.27)*(beam*falloff*.65+ribbon*.136*falloff)*(.17+c.r*1.4);
  }
  if(p.x>corner) c=alley_light(p,c);
  // A wash of cool air over the river end of the facade.
  float mist=1.-smoothstep(0.,320.,p.x);
  c+=vec3(.055,.078,.17)*mist*.63;
  // Gloss on the upper courses catches the train of low clouds.
  float rooftop=1.-smoothstep(2.,390.,p.y+p.x*.12);
  c+=vec3(.034,.054,.128)*rooftop*(.2+1.8*c.r);
  // The river corner sinks into the shadow of the bridge.
  float shadow=1.-smoothstep(80.,97.,p.x+.39*p.y);
  c*=1.-vec3(.43,.32,.16)*shadow;
  // A reflected band sweeps slowly across the curved doors.
  if(p.y>511. && p.y<655. && abs(p.x-450.)<106.){
   // The same rotating vanes interrupt the light as it crosses the
   // threshold. Project their two edges out over the polished floor.
   float apron=smoothstep(622.,645.,p.y)*(1.-smoothstep(658.,665.,p.y));
   float broaden=.777+.031*max(0.,p.y-649.);
   float shadow_x=(p.x-450.)/broaden;
   vec2 blade=abs(shadow_x+44.*vec2(rotor.y,-rotor.x));
   vec2 shade=(1.-smoothstep(vec2(.8),vec2(4.),blade))*smoothstep(vec2(0.),vec2(.54),rotor);
   c*=1.-.54*apron*max(shade.x,shade.y)*mains;
   float streak=p.x+.33*p.y+clock*8.;
   float patina=pow(.5+.5*sin(.108*streak),11.);
   float gold=1.-smoothstep(.0,57.,abs(mod(streak,130.)-75.));
   c+=vec3(.11,.135,.17)*patina*gold*(.2+c.r)*(.18+.82*mains);
   c *= vec3(.99,.9,.77) + .13*smoothstep(.54,.97,c.g);
   c *= mix(vec3(.78,.74,.80),vec3(1.),smoothstep(.14,.54,c.r));

  }
 }
 COLOR.rgb=c;
}
