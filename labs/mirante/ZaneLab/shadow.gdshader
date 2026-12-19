shader_type spatial;
render_mode unshaded,depth_draw_never;
void fragment(){
 ALBEDO=vec3(.02,.04,.14);
 ALPHA=.76*(1.-smoothstep(.07,.5,distance(UV,vec2(.5))));
}
