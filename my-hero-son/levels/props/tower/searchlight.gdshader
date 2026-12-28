shader_type canvas_item;
render_mode blend_add, unshaded;

varying vec2 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	float height = clamp(-local_point.y / 556.0, 0.0, 1.0);
	float radius = mix(7.0, 101.0, height);
	float edge = abs(local_point.x) / radius;
	float fog = 1.0 - smoothstep(0.0, 1.0, height);
	float cone = 1.0 - smoothstep(0.04, 1.0, edge);
	COLOR = vec4(0.51, 0.84, 1.0, fog * cone * 0.23);
}
