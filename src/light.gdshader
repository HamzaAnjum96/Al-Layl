shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D sun : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D moon : source_color, filter_linear_mipmap, repeat_disable;
uniform float dusk : hint_range(0.0, 1.0);
uniform vec2 traveller;

float noise(vec2 p) {
    vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y)*q.z);
}
float luma(vec3 c){return dot(c,vec3(.30,.57,.13));}
vec3 ink(vec3 c) { return OUTPUT_IS_SRGB ? c : sqrt(max(c,vec3(.0))); }
vec3 print_colour(vec3 c) {return OUTPUT_IS_SRGB ? c : c*c;}
void fragment(){
    vec3 a = ink(texture(sun,UV).rgb);
    vec3 b = ink(texture(moon,UV).rgb);
    float t = smoothstep(0.,1.,dusk);
    vec2 world = (UV-.5)*vec2(26.4,-52.8);
    vec2 delta = world-traveller;
    vec2 tx = 1./vec2(textureSize(moon,0));
    // Suppress path tracing grain without blurring the tilework.
    vec3 avg = vec3(0.);
    float weight = 0.;
    for (int i=0; i<4; i++) {
        vec2 stp = vec2(i<2 ? 1. : -1., (i==0 || i==3) ? -1. : 1.);
        vec3 tap = ink(texture(moon,UV+tx*stp*1.18).rgb);
        float w = 1.-smoothstep(.084,.305,abs(luma(tap)-luma(b)));
        avg+=tap*w;
        weight+=w;
    }
    b=(avg+b*1.38)/(weight+1.38);
    float intensity = luma(a);
    float bright = smoothstep(.41,.84,intensity);
    vec3 day = mix(a*vec3(.86,.75,.86)+vec3(.031,.037,.114),a*vec3(1.03,1.006,.84),bright);
    day += smoothstep(.56,.8,intensity)*vec3(.019,.026,.017);
    float shimmer = .019*sin(TIME*4.4+world.y)+.015*sin(TIME*7.7+world.x);
    float fire = smoothstep(.18,.48,b.r - b.b+.4*(b.r-a.r*.45));
    float mid = max(.0,luma(b)-.05);
    vec3 night = mix(vec3(.039,.047,.135),vec3(.27,.455,.762),smoothstep(.064,.65,mid));
    night += vec3(.21,.34,.30)*smoothstep(.366,.80,mid)+.16*(b-b.rrr);
    night = mix(night,vec3(1.08*b.r,1.04*b.g+.065,.57*b.b+.033)*(1.+shimmer),fire);
    vec3 shade = mix(day,night,t);
    float pool = length((delta-vec2(.40,.046))*vec2(.81,1.46));
    float spill = t*(.71*exp(-pool*pool*1.16)+.29*exp(-pool*pool*.265))*(1.+shimmer);
    shade = mix(shade,day*vec3(1.2,.79,.49)+vec3(.15,.04,.0),spill*.95);
    vec2 wind = world + vec2(-TIME*.23,.05*TIME);
    float plane = wind.y-.32*wind.x-.13*sin(2.*wind.x+.11*TIME)-.11*sin(wind.x*1.32+wind.y);
    float sweep = pow(.5+.5*sin(plane*2.2+.11*wind.x),43.);
    float grit = pow(.5+.5*sin(plane*18.+.85*sin(wind.x+plane)),12.);
    float edge = smoothstep(3.1,7.4,length(delta*vec2(1.34,1.)));
    float haze = sweep*edge*(.032+.068*grit)*smoothstep(-.37,.85,sin(wind.x+plane));
    vec3 air = mix(vec3(1.,.85,.57),vec3(.50,.76,1.),t);
    shade += haze*air;
    float grain = noise(floor(UV*vec2(2294.,4588.)))-.5;
    shade += grain*vec3(.032,.032,.036);
    shade *= (1.-.17*smoothstep(.24,.734,length(SCREEN_UV-.5)));
    ALBEDO = print_colour(max(shade,vec3(.001)));
}
