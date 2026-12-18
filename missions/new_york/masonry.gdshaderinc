// Packed, tileable slope and albedo data in building units. One packed field
// for relief. The courses align across the corner.
uniform sampler2D clay : repeat_enable, filter_linear_mipmap;
uniform int glowing_bays;
const vec2 COURSE_SCALE = vec2(1./240.,14./2840.);
const vec3 SKY_KEY = vec3(.55,.72,1.);
const vec3 TUNGSTEN = vec3(1.,.435,.19);

// Coordinates relative to the nearest closed side window. Zero Z
// means its curtains are unlit. Glass and spill use the same circuit.
vec4 side_bay(vec2 p) {
 vec2 id = clamp(floor(vec2((p.x-932.5)/101.,p.y/142.)),vec2(0.),vec2(2.,3.));
 vec2 d = p-vec2(983.+id.x*101.,id.y==3.?549.:86.+142.*id.y);
 int bit = 1 << (int(id.x) + 3*int(id.y));
 float power = (bit & glowing_bays) == 0 ? 0. : mains;
 return vec4(d,power,id.y==3.?52.:42.);
}

vec3 stone_surface(vec2 p, vec3 ink, float material_id, vec2 dx, vec2 dy, vec4 bay) {
 bool bricks = material_id == 1.;
 bool trim = material_id == 10.;
 bool side = p.x>corner;
 // Broad rusticated blocks around the corner and dressed trim share the
 // grain of the clay, but the joints follow the actual cuts of the stone.
 vec2 scale = COURSE_SCALE * (bricks ? vec2(1.) : vec2(.68,.63));
 vec2 uv = (p-vec2(corner,0.))*scale;
 vec4 relief = textureGrad(clay,uv,dx*scale,dy*scale);
 vec2 n = (relief.rg-.5)*2.;
 float grit = relief.a-.5;
 vec2 light_dir = side ? vec2(.92,-.39) : vec2(-.7,-.72);
 float pitch = dot(n,light_dir);
 float sheen = smoothstep(.18,.76,pitch);
 float value = clamp(dot(ink,vec3(.32,.49,.19))*3.7,0.,1.);
 // Rain has washed the joints clean. Moisture below a course darkens
 // the recessed edge while the upper arris catches the blue skylight.
 float bed = relief.b-.56;
 if (bricks) {
  ink *= clamp(1.+bed*1.28+pitch*.64,.32,1.54);
  ink += vec3(.082,.008,-.025)*bed;
  ink += SKY_KEY*((.19+.16*lightning)*sheen+.099*max(0.,pitch));
  // Streaks below the drip edge terminate at different courses. In
  // the damp patches chipped edges catch shorter, brighter glints.
  float wet = textureGrad(clay,uv*vec2(.57,.12),dx*scale*vec2(.57,.12),dy*scale*vec2(.57,.12)).a;
  float drip = smoothstep(.37,.84,wet)*(1.-smoothstep(11.,87.,mod(p.y,142.)));
  ink *= 1.-.32*drip;
  ink += SKY_KEY*sheen*drip*.23;
 } else {
  vec4 broad = textureGrad(clay,uv*.29+vec2(.39,.51),dx*scale*.29,dy*scale*.29);
  float mineral = broad.a-.5;
  float cut = smoothstep(.58,.78,relief.a+.36*mineral);
  float pits = smoothstep(.60,.78,1.-relief.a-.38*mineral);
  float polish = trim ? .43 : .59;
  ink *= 1.+(.37*grit+.29*mineral+.085*cut-.2*pits)*polish;
  ink += (.088*cut-.048*pits)*value*polish*SKY_KEY;
  ink += vec3(.065,.027,.015)*mineral*value;
  if(!trim && !side) {
   // Damp soot on the face of the projecting blocks. Light grazes
   // the bevel and falls away into the rough centre of each block.
   float edge = smoothstep(895.,899.5,p.x);
   float wash = .5+.5*sin(p.y*.051-2.6+mineral*.36);
   ink *= mix(vec3(.81,.82,.92)+.14*wash,vec3(1.),edge);
   ink += SKY_KEY*edge*value*(.03+.034*wash);
  }
 }
 if (side) {
  // Low, raking blue light from the cross street. The higher cornice
  // shields the top of each storey. A broad cast shadow cuts the bays.
  float height = mod(p.y,142.);
  float skyline = smoothstep(42.,85.,p.y-.74*(p.x-corner));
  float low = smoothstep(365.,668.,p.y);
  float occlusion = smoothstep(3.,33.,height);
  if(p.y>463.) occlusion = 1.;
  vec3 reflected = vec3(.048,.081,.183)*(.26+.74*skyline)*(1.-.68*low);
  ink += reflected*(.33+.55*value+grit*.24);
  ink *= (.69+.31*occlusion)*(.86+.14*skyline);
  // Light leaks from the warm edge of a closed bay onto its reveal,
  // neighboring brick ends and projecting sill. Cut off by the header.
  vec2 to_glass = vec2(abs(bay.x)-29.,bay.y-bay.w*.49);
  float along = 1.-smoothstep(8.,bay.w*.96,abs(to_glass.y));
  float cheek = (1.-smoothstep(1.,26.,abs(to_glass.x)))*along;
  float sill = (1.-smoothstep(24.,44.,abs(bay.x))) *
               (1.-smoothstep(.4,10.,abs(bay.y-bay.w)));
  float face = bricks ? 1.-.74*n.x*sign(bay.x) : .35+.68*value;
  ink += TUNGSTEN*(.275*cheek+.29*sill)*face*bay.z;
  ink += vec3(.055,.047,.138)*low*(.32+.68*value);
 }
 return ink;
}
