shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,fog_disabled,depth_draw_never,shadows_disabled;
uniform float dusk;
void fragment() {
    float r = length(UV-.5);
    float plume = exp(-r*r*27.)*.205+exp(-r*r*110.)*.47+exp(-r*r*720.)*.58;
    ALBEDO = vec3(1.,.56,.12);
    ALPHA = (.1+.9*dusk)*plume*(1.+.042*sin(TIME*9.1));
}
