shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never;
uniform vec4 tint : source_color;
void fragment(){
 ALBEDO=tint.rgb;
 ALPHA=pow(max(0.,1.-2.*distance(UV,vec2(.5))),3.)*.8;
}
