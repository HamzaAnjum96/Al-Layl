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
    // Estimate the lamp colour on a coarser mip so individual noisy pixels
    // cannot switch the surrounding sand between blue and amber.
    vec3 wide = ink(textureLod(moon,UV,3.25).rgb);
    vec3 near_light = ink(textureLod(moon,UV,1.72).rgb);
    vec3 diffuse = mix(wide,near_light,.29);
    float strong = smoothstep(.46,.81,b.r-b.b);
    float fire = max(strong, smoothstep(.132,.586,1.32*diffuse.r-diffuse.b-.075));
    float mid = max(.0,luma(b)-.052);
    vec3 night = mix(vec3(.032,.052,.133),vec3(.24,.454,.762),smoothstep(.064,.64,mid));
    night += vec3(.21,.34,.30)*smoothstep(.366,.80,mid)+.13*(b-b.rrr);
    vec3 amber = vec3(1.06*b.r,1.03*b.g+.05,.67*b.b+.024);
    night = mix(night,amber*(1.+shimmer),fire);
    float aura = smoothstep(.43,.84,wide.r)*smoothstep(.22,.68,wide.r-wide.b);
    night += vec3(.071,.025,.003)*aura;
    vec3 shade = mix(day,night,t);
    float pool = length((delta-vec2(.44,.067))*vec2(.78,1.33));
    float spill = t*(.59*exp(-pool*pool*1.12)+.41*exp(-pool*pool*.23))*(1.+shimmer);
    shade = mix(shade,day*vec3(1.18,.83,.41)+vec3(.15,.04,.0),spill*.98);
    vec2 wind = world + vec2(-TIME*.23,.05*TIME);
    float plane = wind.y-.32*wind.x-.13*sin(2.*wind.x+.11*TIME)-.11*sin(wind.x*1.32+wind.y);
    float sweep = pow(.5+.5*sin(plane*2.2+.11*wind.x),43.);
    float grit = pow(.5+.5*sin(plane*18.+.85*sin(wind.x+plane)),12.);
    float edge = smoothstep(3.1,7.4,length(delta*vec2(1.34,1.)));
    float haze = sweep*edge*(.032+.068*grit)*smoothstep(-.37,.85,sin(wind.x+plane));
    vec3 air = mix(vec3(1.,.85,.57),vec3(.50,.76,1.),t);
    shade += haze*air;
    float grain = noise(floor(UV*vec2(2294.,4588.)))-.5;
    shade += grain*vec3(.024,.024,.025);
    shade *= (1.-.17*smoothstep(.24,.734,length(SCREEN_UV-.5)));
    ALBEDO = print_colour(max(shade,vec3(.001)));
}
