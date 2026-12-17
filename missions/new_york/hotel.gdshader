shader_type canvas_item;
render_mode unshaded;

uniform vec4 lamps[18];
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
  if(p.x>901.)ink*=vec3(.57,.59,.82);
  COLOR.rgb=ink;
 }
}

float graze(vec2 p){
 return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));
}
void fragment(){
 vec3 c=COLOR.rgb;
 if(inked>.5){
  vec2 p=facade;
  float relief=.65*graze(floor(p*1.32))+.35*graze(floor(p*vec2(.41,.87)));
  float stretch=graze(floor(p*vec2(2.9,.23)));
  float amount=.64+.36*(1.-smoothstep(.17,.66,fwidth(p.x)));
  c+=amount*((relief-.5)*.063+(stretch-.5)*.013)*(.38+max(c.r,c.b));
  // A wash of cool air over the river end of the facade.
  float mist=1.-smoothstep(0.,320.,p.x);
  c+=vec3(.049,.078,.165)*mist*.57;
  // Gloss on the upper courses catches the train of low clouds.
  float rooftop=1.-smoothstep(2.,390.,p.y+p.x*.12);
  c+=vec3(.034,.068,.174)*rooftop*(.2+1.8*c.r);
  // Wrought iron outside the western rooms sinks into the bridge shadow.
  float shadow=1.-smoothstep(80.,97.,p.x+.39*p.y);
  c*=1.-vec3(.43,.32,.16)*shadow;
  // A reflected band sweeps slowly across the curved doors.
  if(p.y>511. && p.y<655. && abs(p.x-450.)<106.){
   float dx=p.x+.33*p.y+clock*8.;
   float patina=pow(.5+.5*sin(.108*dx),11.);
   float gold=1.-smoothstep(.0,57.,abs(mod(dx,130.)-75.));
   c+=vec3(.11,.135,.17)*patina*gold*(.2+c.r);
  }
 }
 COLOR.rgb=c;
}
