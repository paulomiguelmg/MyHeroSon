shader_type canvas_item;

// O limite físico acima da sala não faz parte do cenário visível.
uniform float room_top;
varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	if (world_y < room_top) {
		discard;
	}
}
