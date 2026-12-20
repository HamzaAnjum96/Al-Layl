shader_type canvas_item;
render_mode unshaded;

uniform vec4 lamps[18];
uniform int damage;
uniform float canopy;
uniform vec2 wings;
uniform vec2 hinge_0;
uniform vec2 hinge_1;
uniform vec2 hinge_2;
uniform float hand;
uniform float lightning;
uniform float clock;
uniform vec2 draft;
uniform float mains = 1.;
uniform vec2 rotor;
// Front axle, tail, headlamp circuit, service alley light.
uniform vec4 express;
varying vec2 avenue;
varying vec3 facade;
varying float masonry;
varying float coat;
varying float inked;
// The fire escape on the alley return, in wall units (fire_escape.gd).
uniform vec4 escape_span;
uniform vec4 escape_flight;
uniform vec4 escape_hatch;
uniform vec3 escape_decks;
uniform vec3 escape_brackets;
uniform vec3 alley_shade;
uniform vec4 exit_bulb;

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
 masonry = (part == 1. || part == 10. || part == 11.) ? part : 0.;
 coat = (part == 12. || part == 13.) ? part : 0.;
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
  float push = mix(draft.x,draft.y,smoothstep(510.,1190.,VERTEX.x));
  p.x -= flex*flex*(.45+3.5*push+1.2*sin(clock*2.4+p.x*.053)+.62*sin(clock*4.75+.04*p.y));
 } else if(part == 6. || part == 7.) {
  // A narrow wave of reflected light rolls down the marquee, with the
  // fringe bulbs sharing the circuit and the phase of the lettering.
  float x = p.x - mod(clock*128.,1060.) + 185.;
  float drive = p.x<380.?wings.x:(p.x>475.?wings.y:1.);
  float gleam = (1.-smoothstep(0.,76.,abs(x))) * canopy * drive;
  if(part == 7.) COLOR.a *= .18+.82*gleam;
  else COLOR.rgb += vec3(.65,.52,.44)*gleam;
 } else if(part>=14. && part<=16.) {
  // Rotation in the sign plane about a single surviving top bolt.
  vec2 hit=part==14.?hinge_0:(part==15.?hinge_1:hinge_2);
  float t=clamp(clock-hit.y,0.,2.);
  float side=hit.x<425.?1.:-1.;
  vec2 pivot=vec2(1.015*hit.x-4.-side*7.,461.);
  float a=side*.76*(1.-exp(-2.9*t)*cos(16.*t));
  float c=cos(a), s=sin(a);
  p=pivot+mat2(vec2(c,s),vec2(-s,c))*(p-pivot);
  COLOR.rgb+=vec3(.28,.25,.19)*max(0.,sin(a*3.*side))*exp(-1.4*t);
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
  if(p.x>901. && masonry<.5 && coat<.5)ink*=mix(vec3(.56,.57,.75),vec3(.98,.9,.88),smoothstep(.4,.82,ink.r));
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
 float push = mix(draft.x,draft.y,smoothstep(510.,1190.,avenue.x));
 float lean = h*h*(1.2*gust-2.1*push)+.72*sin(h*5.);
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
 float shadow = 0.;
 // A wide diagonal of moonlight crosses several bays. As clouds
 // pass, its boundary travels over the projecting piers first.
 float air=sin(clock*.264+.006*p.x)*22.+sin(clock*.56-.006*p.y)*9.;
 float raked=p.x*.58+p.y-(17.*pier+air);
 float sunken=smoothstep(40.,49.,edge)*(1.-smoothstep(52.,63.,edge));
 float beam_band=smoothstep(143.,158.,raked)*(1.-smoothstep(299.,313.,raked));
 float break_up=smoothstep(214.,218.,raked)*(1.-smoothstep(233.,238.,raked));
 beam_band*=1.-.83*break_up;
 float veil=(1.-smoothstep(350.,845.,p.x))*beam_band*(1.-shadow);
 veil*=1.-.89*pier*smoothstep(42.,71.,h);
 ink *= mix(vec3(.81,.84,.93),vec3(.95,1.07,1.24),veil);
 ink += vec3(.045,.104,.179)*veil*(.16+1.31*value+.35*sunken);
 // The east wall catches a deep triangular shadow from across the
 // alley. Light from the rooms falls over it on the inner stone stops.
 float cross_street = smoothstep(829.,859.,p.x+p.y*.53);
 float ledge = (1.-smoothstep(5.,26.,h))*(.29+.71*(1.-pier));
 float jamb = smoothstep(46.,49.,bay)*(1.-smoothstep(53.,62.,bay));
 float pocket = (1.-smoothstep(38.,48.,edge))*smoothstep(24.,30.,h)*(1.-smoothstep(38.,53.,h));
 float cast = max(pocket*.68,max(.53*ledge,.72*shadow));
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
 float wing = p.x<425.?wings.x:wings.y;
 foyer *= mix(1.,wing,smoothstep(22.,101.,abs(p.x-425.)));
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
// Soft coverage of [lo, hi] with a penumbra of half-width s.
float cover(float x, float lo, float hi, float s) {
 return smoothstep(lo-s,lo+s,x)-smoothstep(hi-s,hi+s,x);
}

// Distance from q to the nearest of a row of bars spaced `pitch` apart.
float row(float q, float start, float pitch) {
 return abs(fract((q-start)/pitch+.5)-.5)*pitch;
}

// Coverage of a bar that runs from a to b in a band [lo, hi] measured
// square to its length, held between the planes n0 and n1 off the brick.
// Sweeping the ray through the bar's depth widens the band exactly.
float bar(vec2 w, vec3 to, vec2 a, vec2 b, float n0, float n1, float lo, float hi) {
 const vec2 K = vec2(.914,1.);
 vec2 run = (b-a)*K;
 float len = length(run);
 vec2 dir = run/len;
 vec2 side = vec2(-dir.y,dir.x);
 if(side.y<0.) side = -side;
 float t0 = n0/to.z;
 float t1 = n1/to.z;
 float tm = (t0+t1)*.5;
 vec2 h = (w+tm*to.xy-a)*K;
 vec2 ray = to.xy*K*(t1-t0)*.5;
 float sweep = abs(dot(ray,side));
 float reach = abs(dot(ray,dir));
 float s = .25+4.*tm;
 return cover(dot(h,dir),-reach,len+reach,s)*cover(dot(h,side),lo-sweep,hi+sweep,s);
}

// How much of the alley shade a point on the return cannot see past the
// fire escape. Each part is tested where the ray crosses its own plane,
// with a penumbra that widens the further the steel stands off the brick.
float escape_shadow(vec2 w) {
 vec3 to = alley_shade-vec3(w,0.);
 if(to.x<=0.) return 0.;
 float u0 = escape_span.x;
 float u1 = escape_span.y;
 float deep = escape_span.z;
 float crown = escape_decks.x-escape_hatch.z;
 float sole = escape_decks.z+34.;
 // The ray leaves the brick at w and clears the ironwork at the outer
 // railing. Brick whose ray never crosses the steel's box needs no test.
 vec2 reach = w+deep/to.z*to.xy;
 vec2 lo = min(w,reach);
 vec2 hi = max(w,reach);
 if(hi.x<u0-3. || lo.x>u1+9. || hi.y<crown-4. || lo.y>sole+2.) return 0.;
 float shade = 0.;
 // Outer railing: one plane for the rails and balusters of all three.
 float t = (deep-1.)/to.z;
 vec2 q = w+t*to.xy;
 float soft = .25+4.*t;
 float along = cover(q.x,u0,u1,soft);
 if(along>0. && q.y>crown-4. && q.y<escape_decks.z+2.) {
  float baluster = 1.-smoothstep(.5-soft,.5+soft,row(q.x,u0+2.,escape_span.w));
  for(int k=0;k<3;k++) {
   float deck = escape_decks[k];
   float top = deck-escape_hatch.z;
   float rails = max(cover(q.y,top-1.6,top+.4,soft),cover(q.y,deck-6.,deck-4.6,soft));
   float bars = cover(q.y,top,deck,soft)*baluster;
   shade = max(shade,along*max(rails,bars));
  }
 }
 // The decks: a solid frame round flat bars on edge. Between the bars
 // the shade shows through when it is steep enough to see past them.
 float slope = abs(to.z/to.y);
 float gap = clamp(2.3-2.6*slope,0.,2.3);
 float sway = abs(to.x/to.y)*2.6;
 for(int k=0;k<3;k++) {
  float deck = escape_decks[k];
  float td = (deck-w.y)/to.y;
  if(td<=0. || td>=1.) continue;
  vec2 hit = vec2(w.x+td*to.x,td*to.z);
  float s = .25+4.*td;
  float area = cover(hit.x,u0,u1,s)*cover(hit.y,0.,deep,s);
  if(area<=0.) continue;
  float f = mod(hit.y-3.4,3.2);
  float open = smoothstep(.9-s,.9+s,f)*(1.-smoothstep(.9+gap-s,.9+gap+s,f));
  open *= step(3.4,hit.y)*step(hit.y,deep-2.2);
  float bearer = 1.-smoothstep(1.+.5*sway-s,1.+.5*sway+s,row(hit.x+.5*sway*sign(to.x),30.,35.5));
  float frame = 1.-cover(hit.x,u0+2.,u1-2.,s);
  float grate = max(max(frame,bearer),1.-open);
  if(k<2) {
   float hatch = cover(hit.x,escape_hatch.x,escape_hatch.y,s)
                *cover(hit.y,escape_flight.z-1.5,escape_flight.w+1.,s);
   grate *= 1.-hatch;
  }
  shade = max(shade,area*grate);
 }
 // Diagonal braces from the anchor plates to the outer bearer.
 for(int j=0;j<3;j++) {
  float tb = (escape_brackets[j]-w.x)/to.x;
  if(tb<=0. || tb>=1.) continue;
  vec2 b = vec2(w.y+tb*to.y,tb*to.z);
  if(b.y>deep-3.) continue;
  float s = .25+4.*tb;
  float depth = cover(b.y,0.,deep-5.,s);
  for(int k=0;k<3;k++) {
   float d = ((b.x-escape_decks[k]-33.)*33.+b.y*28.6)/43.67;
   shade = max(shade,cover(d,0.,2.6,s)*depth);
  }
 }
 // End railings stand square to the brick at each end of the landings.
 for(int e=0;e<2;e++) {
  float plane = e==0 ? u0+1. : u1-1.;
  float te = (plane-w.x)/to.x;
  if(te<=0. || te>=1.) continue;
  vec2 h = vec2(w.y+te*to.y,te*to.z);
  if(h.y>deep+2. || h.x<crown-4. || h.x>escape_decks.z+2.) continue;
  float s = .25+4.*te;
  float span = cover(h.y,0.,deep,s);
  float pickets = 1.-smoothstep(.5-s,.5+s,row(h.y,1.,escape_hatch.w));
  for(int k=0;k<3;k++) {
   float deck = escape_decks[k];
   float top = deck-escape_hatch.z;
   float rails = max(cover(h.x,top-1.6,top+.4,s),cover(h.x,deck-6.,deck-4.6,s));
   shade = max(shade,span*max(rails,cover(h.x,top,deck,s)*pickets));
  }
 }
 // Each flight: two channel stringers, the treads between them and a
 // handrail on posts along the open side. Their bands widen through the
 // steel's depth, so the shade runs a little past the flight's own box.
 float inner = escape_flight.z;
 float outer = escape_flight.w;
 vec2 near = w+inner/to.z*to.xy;
 vec2 far = w+(outer+2.)/to.z*to.xy;
 vec2 low = min(near,far);
 vec2 high = max(near,far);
 if(high.x<escape_flight.y-12. || low.x>escape_flight.x+30.) return shade;
 for(int k=0;k<2;k++) {
  vec2 head = vec2(escape_flight.x,escape_decks[k]);
  vec2 foot = vec2(escape_flight.y,escape_decks[k+1]);
  if(high.y<head.y-40. || low.y>foot.y+18.) continue;
  vec2 ha = head+vec2(0.,1.);
  vec2 fb = foot-vec2(0.,1.);
  shade = max(shade,bar(w,to,ha,fb,inner,inner+1.,0.,7.));
  shade = max(shade,bar(w,to,ha,fb,outer-1.,outer,0.,7.));
  shade = max(shade,bar(w,to,head,foot,inner+1.,outer-1.,-2.6,2.7));
  vec2 rail = vec2(0.,-31.);
  shade = max(shade,bar(w,to,head+vec2(4.,0.)+rail,foot-vec2(2.,0.)+rail,outer+.4,outer+1.8,0.,1.6));
  float tp = (outer+.4)/to.z;
  vec2 at = w+tp*to.xy;
  float s = .25+4.*tp;
  for(int j=0;j<3;j++) {
   float f = j==0 ? .08 : j==1 ? .5 : .92;
   vec2 post = mix(head,foot,f);
   shade = max(shade,cover(at.x,post.x-.6,post.x+.6,s)*cover(at.y,post.y-31.,post.y+1.,s));
  }
 }
 return shade;
}

// The enamel reflector over the caged bulb throws its light down. The
// brick above the shade stays dark beyond a sharp curved edge.
float reflector_shadow(vec2 w, vec3 bulb) {
 float rise = bulb.y-w.y;
 if(rise<4.7) return 0.;
 float s = 4.7/rise;
 float spread = s*abs(w.x-bulb.x);
 return (1.-smoothstep(3.8,5.4,spread))*(1.-smoothstep(.38,.5,s));
}

void fragment(){
 vec3 c=COLOR.rgb;
 if(inked>.5){
  vec2 p=facade.xy/facade.z;
  float footprint = max(fwidth(p.x),fwidth(p.y));
  vec2 dx=dFdx(p);
  vec2 dy=dFdy(p);
  if(masonry>.5) {
   c=stone_surface(p,c,masonry,dx,dy);
  } else if(coat>.5) {
   // Paint and stains lie in the brick. The old sign lifts first along
   // the joints and in broad flakes. Stains run down the courses.
   vec2 uv=(p-vec2(corner,0.))*COURSE_SCALE;
   vec2 gx=dx*COURSE_SCALE;
   vec2 gy=dy*COURSE_SCALE;
   vec4 relief=textureGrad(clay,uv,gx,gy);
   float keep;
   if(coat<12.5) {
    vec2 k=vec2(.41,.63);
    float flake=textureGrad(clay,uv*k+vec2(.37,.11),gx*k,gy*k).a;
    float joint=.5+.5*smoothstep(.34,.6,relief.b);
    keep=joint*smoothstep(.13,.27,flake+.22*(relief.a-.5))*(.72+.28*smoothstep(.2,.8,relief.a));
   } else {
    vec2 k=vec2(1.7,.16);
    float streak=textureGrad(clay,uv*k+vec2(.6,.2),gx*k,gy*k).a;
    keep=.3+.7*smoothstep(.3,.72,streak);
   }
   c=stone_surface(p,c,1.,dx,dy);
   COLOR.a*=keep;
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
  if(p.x>corner) {
   // The alley shade washes the return and throws the fire escape's
   // shadow up the brick. Decks block the sky for the courses below.
   vec2 w=vec2(p.x-corner,p.y);
   if(express.w>.01) {
    vec3 to=alley_shade-vec3(w,0.);
    vec3 d=to*vec3(.914,1.,1.);
    float r2=dot(d,d);
    float facing=pow(max(0.,d.z*inversesqrt(r2)),.6);
    float wash=facing/(1.+r2/84100.)*1.16*express.w;
    wash*=1.-escape_shadow(w);
    c+=vec3(.55,.246,.052)*wash*(.13+1.45*c.r);
   }
   float under=0.;
   for(int k=0;k<3;k++) {
    float below=w.y-escape_decks[k];
    under=max(under,smoothstep(0.,5.,below)*(1.-smoothstep(8.,56.,below)));
   }
   c*=1.-.28*under*cover(w.x,escape_span.x,escape_span.y,5.);
   // The caged bulb over the kitchen door, on the hotel circuit.
   vec3 e=exit_bulb.xyz-vec3(w,0.);
   e.x*=.914;
   float b2=dot(e,e);
   float bulb=(.35+.65*sqrt(max(0.,e.z*inversesqrt(b2))))/(1.+b2/2500.);
   bulb*=1.-reflector_shadow(w,exit_bulb.xyz);
   c+=vec3(1.,.55,.22)*bulb*exit_bulb.w*(.12+2.2*c.r);
  }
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
