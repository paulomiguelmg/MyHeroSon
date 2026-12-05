shader_type canvas_item;

// Rifle se materializando a partir da mão (centro de cada quadro da faixa).
// progress 0 = invisível, 1 = inteiro. A borda que avança brilha em energia.

uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform float frame_count = 7.0;
uniform float frame_size = 128.0;
uniform float max_radius = 70.0;
uniform float edge_width = 4.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.85, 0.45, 1.0);

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	vec2 local = vec2(fract(UV.x * frame_count), UV.y) * frame_size;
	float dist = length(local - vec2(frame_size * 0.5));
	float reach = progress * (max_radius + edge_width);
	if (dist > reach) {
		color.a = 0.0;
	} else if (dist > reach - edge_width && progress < 1.0) {
		color.rgb = edge_color.rgb;
	}
	COLOR = color;
}
