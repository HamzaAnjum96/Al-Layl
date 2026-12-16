shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform sampler2D cloth:filter_linear_mipmap,repeat_disable;
uniform float dusk;
uniform float light;
#include "res://src/sand_contact.gdshaderinc"
void fragment(){
    vec2 up = mix(vec2(1.36,-.482),vec2(1.17,.28),dusk);
    vec2 right=vec2(.624,.782);
    // Screen-aligned width and world-aligned shadow reach.
    vec2 s = inverse(mat2(right,up))*ground;
    vec2 uv = vec2(.597+s.x/1.34,.945-s.y/1.879);
    float mark = smoothstep(.025,1.,textureLod(cloth,uv,3.25+1.04*clamp(s.y*.5,0.,1.)).a);
    vec2 uv_edge=min(uv,vec2(1.)-uv);
    mark*=smoothstep(0.,.04,min(uv_edge.x,uv_edge.y));
    float contact=1.-smoothstep(.052,.46,length(vec2(ground.x,1.48*ground.y)));
    ALBEDO=OUTPUT_IS_SRGB ? vec3(.135,.09,.224) : vec3(.017,.009,.051);
    ALPHA=max(.58*contact, mark*mix(.085+.395*light,.28,dusk));
}
