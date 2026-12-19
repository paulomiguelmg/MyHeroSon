shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

// A idade percorre o arco. O raio mede a distância entre emissor e ponta.
void fragment() {
	float t = UV.x;
	float r = UV.y;
	float intensity;
	float white;
	if (COLOR.r > 0.5) {
		float y = abs(r - 0.5);
		float d = y - 0.32 * pow(t, 0.72);
		white = exp(-abs(d)*82.0) + exp(-abs(d+0.095*t)*130.0);
		intensity = (white + 0.75*exp(-abs(d)*19.0)) * (1.0-smoothstep(0.26,1.0,t));
	} else {
		float fade = 1.0-smoothstep(0.08,1.0,t);
		float rim = 0.99 - 0.065*t*t;
		float width = 0.61 * pow(fade,0.7) * (0.15+0.85*COLOR.a);
		float inside = smoothstep(rim-width-0.03,rim,r);
		float band = inside * (1.0-smoothstep(rim-0.01,rim+0.008,r));
		float line = exp(-abs(r-rim-0.043)*150.0);
		float silk = exp(-abs(r-rim+width*0.71)*110.0);
		white = smoothstep(0.53,0.97,inside) * band + line*0.82 + silk*0.39;
		intensity = fade*(1.38*band + line + 0.65*silk + 0.52*exp(-abs(r-rim)*27.0));
	}
	ALBEDO = mix(vec3(0.005,0.76,1.0),vec3(0.94,1.0,1.0),clamp(white*1.32,0.,1.));
	ALPHA = clamp(intensity,0.,1.)*COLOR.a;
}
