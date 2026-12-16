shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform sampler2D cloth:filter_linear_mipmap,repeat_disable;
uniform float dusk;
uniform float light;
#include "res://src/sand_contact.gdshaderinc"
void fragment(){
    vec2 up = mix(vec2(1.315,-.526),vec2(1.,.286),dusk);
    vec2 right=vec2(.624,.782);
    // Screen-aligned width and world-aligned shadow reach.
    vec2 s = inverse(mat2(right,up))*ground;
    vec2 uv = vec2(.54+s.x/1.34,.911-s.y/2.03);
    float mark = smoothstep(.18,.86,textureLod(cloth,uv,2.35).a);
    float contact=1.-smoothstep(.055,.51,length(vec2(ground.x,1.52*ground.y)));
    ALBEDO=OUTPUT_IS_SRGB ? vec3(.135,.09,.224) : vec3(.017,.009,.051);
    ALPHA=max(.58*contact, mark*mix(.095+.43*light,.37,dusk));
}
