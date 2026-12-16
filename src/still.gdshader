shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D cloth:source_color,filter_linear_mipmap,repeat_disable;
uniform float dusk;
uniform float shelter;
void fragment() {
    vec4 fabric=texture(cloth,UV);
    float lamp=smoothstep(.74,.86,UV.x)*smoothstep(.20,.47,UV.y);
    float d=length((UV-vec2(.903,.468))*vec2(.69,1.));
    vec3 c=OUTPUT_IS_SRGB ? fabric.rgb : sqrt(max(fabric.rgb,vec3(0.)));
    float gold = smoothstep(.13,.4,c.r-c.b);
    float edge = 1.-texture(cloth,UV+vec2(-.012,-.011)).a;
    c *= mix(vec3(1.),vec3(.5,.68,1.3),dusk*(1.-gold));
    c += edge*mix(vec3(.33,.19,.09),vec3(.17,.32,.6),dusk);
    c += vec3(1.,.53,.085)*.68*dusk*exp(-14.*d);
    c += lamp*vec3(.18,.13,.081);
    c *= 1.-shelter*.32*(1.-lamp);
    ALBEDO = OUTPUT_IS_SRGB ? c : c*c;
    ALPHA = smoothstep(.28,.77,fabric.a);
}
