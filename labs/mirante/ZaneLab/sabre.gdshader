shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.18, 0.9) + vec2(0.76, 0.0);
	float t = clamp(p.x/1.59, 0., 1.);
	float d = length(p - vec2(1.59*t, 0.));
	float aura = exp(-d * (10. + 16.*t*t));
	float flare = exp(-length(p)*9.);
	ALBEDO = vec3(0.06, 0.75, 1.0);
	ALPHA = aura + flare * 0.92;
}
