shader_type canvas_item;
render_mode unshaded;

void fragment() {
	// Faixas verticais de espuma restritas às duas quedas da pintura.
	float dx = min(abs(UV.x - 0.266), abs(UV.x - 0.730));
	float water = (1.0 - smoothstep(0.006, 0.012, dx))
		* smoothstep(0.434, 0.452, UV.y) * (1.0 - smoothstep(0.62, 0.725, UV.y));
	float streak = sin(UV.y * 100.0 - TIME * 12.0 + sin(UV.x * 1370.0) * 4.0);
	COLOR.rgb *= 1.0 + water * streak * 0.22;
	vec2 eye = vec2(abs(UV.x - 0.503) - 0.047, (UV.y - 0.297) * 0.85);
	COLOR.rgb += vec3(0.32, 0.18, 0.035) * (0.67 + 0.33 * sin(TIME * 2.4))
		* (1.0 - smoothstep(0.0, 0.018, length(eye)));
	COLOR.rgb *= 0.89 - 0.29 * smoothstep(0.31, 0.75, UV.y);
}
