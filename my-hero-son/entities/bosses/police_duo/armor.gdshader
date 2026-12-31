shader_type canvas_item;

// Preserva o desenho de cada quadro. Suaviza só cantos que têm dois
// vizinhos da mesma cor e dá um reflexo frio à borda superior do metal.
varying vec4 tint;
void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 pixel = TEXTURE_PIXEL_SIZE;
	vec2 side = sign(fract(UV / pixel) - 0.5) * pixel;
	vec4 c = texture(TEXTURE, UV);
	vec4 x = texture(TEXTURE, UV + vec2(side.x, 0.0));
	vec4 y = texture(TEXTURE, UV + vec2(0.0, side.y));
	vec4 ox = texture(TEXTURE, UV - vec2(side.x, 0.0));
	vec4 oy = texture(TEXTURE, UV - vec2(0.0, side.y));
	if (distance(x, y) < 0.18 && distance(x, ox) > 0.32 && distance(y, oy) > 0.32) {
		c = mix(c, (x + y) * 0.5, 0.68);
	}
	float rim = 1.0 - texture(TEXTURE, UV - pixel * vec2(1.0, 1.5)).a;
	float steel = 1.0 - smoothstep(0.04, 0.28, c.r - c.b);
	c.rgb += vec3(0.16, 0.31, 0.48) * steel * (rim + 0.14);
	COLOR = c * tint;
}
